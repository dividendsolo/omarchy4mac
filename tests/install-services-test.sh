#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

STEP="$(sed -n '/^say "Starting services"$/,/^HEX=/p' "$ROOT/install.sh" | sed '$d')"
HELPERS="$(sed -n '/^start_hammerspoon() {/,/^}/p' "$ROOT/install.sh")"
[[ -n "$STEP" ]] || { echo "FAIL: no Starting services step in install.sh"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STUBS="$TMP/bin"
LOG="$TMP/calls"
mkdir -p "$STUBS"

stub() { printf '#!/bin/bash\n%s\n' "$2" >"$STUBS/$1"; chmod +x "$STUBS/$1"; }
stub brew "echo \"brew \$*\" >>\"$LOG\""
stub open "echo \"open \$*\" >>\"$LOG\""

running() { stub pgrep "[ \"\$*\" = \"-x AeroSpace\" ] && exit $1; exit 1"; }
server() {
  if [[ "$1" == up ]]; then stub aerospace "echo \"aerospace \$*\" >>\"$LOG\""
  else stub aerospace "echo \"aerospace \$*\" >>\"$LOG\"
echo \"Can't connect to AeroSpace server. Is AeroSpace.app running?\" >&2
echo \"The operation couldn't be completed. (Network.NWError error 2 - No such file or directory)\" >&2
exit 1"
  fi
}

run_step() {
  : >"$LOG"
  PATH="$STUBS:/usr/bin:/bin" HOME="$TMP" DRY="$1" bash -c "
say() { echo \"==> \$*\"; }
warn() { echo \"  ! \$*\"; }
run() { if [ \"\$DRY\" = 1 ]; then echo \"    would: \$*\"; else \"\$@\"; fi; }
$HELPERS
$STEP" 2>&1
}

echo "First install: AeroSpace runs, its server does not answer yet (#105):"
running 0; server down
out="$(run_step 0)"
check "Starting services prints no error" "==> Starting services" "$out"
check "no reload is sent to a server that is not there" 0 "$(grep -c 'reload-config' "$LOG")"

echo "Rerun: AeroSpace runs and its server answers:"
running 0; server up
out="$(run_step 0)"
check "Starting services prints no error" "==> Starting services" "$out"
check "the config is reloaded" 1 "$(grep -c '^aerospace reload-config$' "$LOG")"
check "AeroSpace is not opened again" 0 "$(grep -c '^open -a AeroSpace$' "$LOG")"

echo "AeroSpace does not run:"
running 1; server down
out="$(run_step 0)"
check "Starting services prints no error" "==> Starting services" "$out"
check "AeroSpace is opened" 1 "$(grep -c '^open -a AeroSpace$' "$LOG")"
check "no reload is sent" 0 "$(grep -c 'reload-config' "$LOG")"

echo "Dry run:"
out="$(run_step 1)"
check "the dry run says what it would do" "==> Starting services
    would: brew services restart sketchybar
    would: brew services restart borders
    would: reload Hammerspoon if it is running, otherwise launch it
    would: reload AeroSpace if it is running, otherwise launch it" "$out"
check "the dry run calls nothing" "" "$(cat "$LOG")"

echo "The daily update agent:"
PLIST="$ROOT/launchd/com.omarchy-mac.update.plist"
field() { plutil -extract "$1" raw -o - "$PLIST" 2>/dev/null || true; }
LOG_FILE="/Users/YOU/Library/Logs/omarchy4mac-update.log"
check "launchd/com.omarchy-mac.update.plist exists" yes "$([ -f "$PLIST" ] && echo yes || echo no)"
check "the plist passes plutil -lint" OK "$(plutil -lint "$PLIST" >/dev/null 2>&1 && echo OK || echo broken)"
check "it runs omarchy4mac-update" "/Users/YOU/.local/bin/omarchy4mac-update" "$(field ProgramArguments.0)"
check "its schedule runs every day" 4 "$(field StartCalendarInterval.Hour)"
check "at 04:00" 0 "$(field StartCalendarInterval.Minute)"
check "it runs at load too" true "$(field RunAtLoad)"
check "it has no KeepAlive" "" "$(field KeepAlive)"
check "its output goes to the log" "$LOG_FILE" "$(field StandardOutPath)"
check "a refused run's reason goes to the same log" "$LOG_FILE" "$(field StandardErrorPath)"

echo "Install loads the agent:"
H="$TMP/home"; AGENT="$H/Library/LaunchAgents/com.omarchy-mac.update.plist"
mkdir -p "$H"
stub launchctl "echo \"launchctl \$*\" >>\"$LOG\""
: >"$LOG"
(
  PATH="$STUBS:/usr/bin:/bin"; export PATH
  HOME="$H"; TILDE="~"; DRY=0; LISTENER=0; PLAYER=0
  say() { :; }
  run() { "$@"; }
  . "$ROOT/lib/omarchy4mac-steps.sh"
  omarchy_load_launchd "$ROOT"
) >/dev/null 2>&1
check "install writes the agent" yes "$([ -f "$AGENT" ] && echo yes || echo no)"
check "install loads the agent" 1 "$(grep -c "^launchctl load $AGENT\$" "$LOG")"
check "the installed copy names this home" 1 "$(grep -cF "$H/.local/bin/omarchy4mac-update" "$AGENT" 2>/dev/null)"
check "no /Users/YOU is left in it" 0 "$(grep -cF '/Users/YOU' "$AGENT" 2>/dev/null)"

echo "Uninstall unloads and deletes the agent:"
UNLOAD="$TMP/unload.sh"
sed -n '/^say "Unloading launchd agents"$/,/^say "Ending AeroSpace and Hammerspoon"$/p' "$ROOT/uninstall.sh" | sed '$d' >"$UNLOAD"
check "uninstall.sh has the unload step" yes "$([ -s "$UNLOAD" ] && echo yes || echo no)"
check "the installed agent is there to remove" yes "$([ -f "$AGENT" ] && echo yes || echo no)"
: >"$LOG"
(
  PATH="$STUBS:/usr/bin:/bin"; export PATH
  HOME="$H"; TILDE="~"; DRY=0
  say() { :; }
  run() { "$@"; }
  . "$UNLOAD"
) >/dev/null 2>&1
check "uninstall unloads the agent" 1 "$(grep -c "^launchctl unload $AGENT\$" "$LOG")"
check "uninstall deletes the agent file" no "$([ -e "$H/Library/LaunchAgents/com.omarchy-mac.update.plist" ] && echo yes || echo no)"
check "uninstall deletes every agent the install loaded" 0 "$(ls "$H/Library/LaunchAgents"/*.plist 2>/dev/null | wc -l | tr -d ' ')"

LABELS="$(sed -n '/^for label in .*; do$/p' "$ROOT/uninstall.sh" | head -n1)"
for plist in "$ROOT"/launchd/*.plist; do
  label="$(plutil -extract Label raw -o - "$plist" 2>/dev/null || true)"
  check "uninstall names $label" 1 "$(printf '%s\n' "$LABELS" | tr ' ;' '\n\n' | grep -cxF "$label")"
done

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
