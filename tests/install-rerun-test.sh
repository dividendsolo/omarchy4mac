#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

func() { sed -n "/^$1() {/,/^}/p" "$ROOT/install.sh"; }

PERM="$(sed -n '/^if accessibility_granted; then$/,/^fi$/p' "$ROOT/install.sh")"
[[ -n "$PERM" ]] || { echo "FAIL: no Accessibility step in install.sh"; exit 1; }
SERVICES="$(sed -n '/^say "Starting services"$/,/^HEX=/p' "$ROOT/install.sh" | sed '$d')"
[[ -n "$SERVICES" ]] || { echo "FAIL: no Starting services step in install.sh"; exit 1; }
DOCK="$(sed -n '/^say "Hiding the Dock/,/^say "Setting up the Chromium/p' "$ROOT/install.sh" | sed '$d')"
[[ -n "$DOCK" ]] || { echo "FAIL: no Dock step in install.sh"; exit 1; }
HEX_STEP="$(func configure_hex)"
HEX_BODY="$(printf '%s\nconfigure_hex\n' "$HEX_STEP")"
[[ -n "$HEX_STEP" ]] || { echo "FAIL: install.sh has no configure_hex"; exit 1; }
GRANT="$(func accessibility_granted)"
[[ -n "$GRANT" ]] || { echo "FAIL: install.sh has no accessibility_granted"; exit 1; }
START="$(func start_hammerspoon)"
[[ -n "$START" ]] || { echo "FAIL: install.sh has no start_hammerspoon"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STUBS="$TMP/bin"
LOG="$TMP/calls"
RUNNING="$TMP/running"
mkdir -p "$STUBS"

stub() { printf '#!/bin/bash\n%s\n' "$2" >"$STUBS/$1"; chmod +x "$STUBS/$1"; }
stub pgrep "echo \"pgrep \$*\" >>\"$LOG\"
[ \"\${@: -1}\" = Hammerspoon ] || [ \"\${@: -1}\" = AeroSpace ] || exit 1
grep -qx -- \"\${@: -1}\" \"$RUNNING\""
stub open "echo \"open \$*\" >>\"$LOG\""
stub defaults "echo \"defaults \$*\" >>\"$LOG\""
stub killall "echo \"killall \$*\" >>\"$LOG\""
stub osascript "echo \"osascript \$*\" >>\"$LOG\""
stub brew "echo \"brew \$*\" >>\"$LOG\""
stub aerospace "echo \"aerospace \$*\" >>\"$LOG\""
stub hs "echo \"hs \$*\" >>\"$LOG\"
case \"\$*\" in *accessibilityState*) echo \"\${AX:-true}\" ;; esac"
printf '#!/bin/bash\necho "hex $*" >>"%s"\n' "$LOG" >"$TMP/hex"
chmod +x "$TMP/hex"

running_only() { printf '%s\n' "$@" >"$RUNNING"; }

harness() {
  {
    echo 'say() { echo "==> $*"; }'
    echo 'warn() { echo "  ! $*"; }'
    echo 'run() { if [ "${DRY:-0}" = 1 ]; then echo "    would: $*"; else "$@"; fi; }'
    printf '%s\n' "$GRANT" "$START" "$HEX_STEP"
    echo "CONFIGURED=$1 DRY=$2 HEX=$TMP/hex"
    printf '%s\n' "$3"
  } >"$TMP/run.sh"
  : >"$LOG"
  PATH="$STUBS:/usr/bin:/bin" HOME="$TMP" AX="${AX:-true}" bash "$TMP/run.sh" 2>&1
}

echo "A rerun with both Accessibility switches on skips the System Settings step:"
running_only AeroSpace Hammerspoon
AX=true
out="$(harness 1 0 "$PERM")"
check "the step says the switches are already on" 1 "$(printf '%s\n' "$out" | grep -c 'already have it')"
check "System Settings is not opened" 0 "$(grep -c 'x-apple.systempreferences' "$LOG")"
check "it waits for nothing" 0 "$(printf '%s\n' "$out" | grep -c 'Press Return')"

echo "A rerun where Hammerspoon reports the permission is off shows the step again:"
AX=false
out="$(harness 1 0 "$PERM")"
check "System Settings opens once" 1 "$(grep -c 'x-apple.systempreferences' "$LOG")"
check "the step says what to turn on" 1 "$(printf '%s\n' "$out" | grep -c 'Turn on AeroSpace and Hammerspoon')"
check "it makes no claim that neither app has run" 0 "$(printf '%s\n' "$out" | grep -c 'Neither has run yet')"

echo "A first install asks for the permission:"
AX=true
out="$(harness 0 0 "$PERM")"
check "System Settings opens once" 1 "$(grep -c 'x-apple.systempreferences' "$LOG")"

echo "A rerun with Hammerspoon running reloads its config and opens no window:"
running_only AeroSpace Hammerspoon
out="$(harness 1 0 "$SERVICES")"
check "the config reloads" 1 "$(grep -c '^hs -t 2 -c hs.reload()$' "$LOG")"
check "Hammerspoon is not opened again" 0 "$(grep -c '^open -a Hammerspoon$' "$LOG")"

echo "A Mac where Hammerspoon does not run gets it opened, and nothing is reloaded:"
running_only AeroSpace
out="$(harness 1 0 "$SERVICES")"
check "Hammerspoon is opened" 1 "$(grep -c '^open -a Hammerspoon$' "$LOG")"
check "no reload is sent" 0 "$(grep -c 'reload()' "$LOG")"

echo "A rerun leaves Hex's shortcut as it is:"
out="$(harness 1 0 "$HEX_BODY")"
check "Hex is called for nothing" 0 "$(grep -c '^hex ' "$LOG")"
check "the step says the shortcut stays" 1 "$(printf '%s\n' "$out" | grep -c 'keeps the shortcut you chose')"

echo "A first install sets Hex's shortcut:"
out="$(harness 0 0 "$HEX_BODY")"
check "it sets the dictation hotkey" 1 "$(grep -c '^hex settings set dictation_hotkey right-option$' "$LOG")"
check "it sets the hold mode" 1 "$(grep -c '^hex settings set shortcut_mode hold$' "$LOG")"

echo "A rerun leaves the Dock, the menu bar and the widgets alone:"
out="$(harness 1 0 "$DOCK")"
check "no default is written" 0 "$(grep -c '^defaults write' "$LOG")"
check "the Dock is not restarted" 0 "$(grep -c '^killall' "$LOG")"
check "the step says they stay" 1 "$(printf '%s\n' "$out" | grep -c 'leaves the Dock')"

echo "A first install hides the Dock, the menu bar and the widgets:"
out="$(harness 0 0 "$DOCK")"
check "five defaults are written" 5 "$(grep -c '^defaults write' "$LOG")"
check "the Dock is restarted" 1 "$(grep -c '^killall Dock WindowManager$' "$LOG")"

echo "The install wiring:"
check "the Hex step runs through configure_hex" 1 "$(grep -cE '^ +configure_hex$' "$ROOT/install.sh")"
check "Hammerspoon is started through start_hammerspoon" 2 "$(grep -cE '^ +start_hammerspoon$' "$ROOT/install.sh")"
check "the Chromium setup keeps the settings on a rerun" 1 \
  "$(grep -c 'omarchy-chromium-setup" --keep-settings' "$ROOT/install.sh")"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
