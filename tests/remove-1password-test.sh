#!/bin/bash
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REMOVER="$ROOT/bin/omarchy-remove-1password"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

[[ -f "$REMOVER" ]] || { echo "  FAIL  bin/omarchy-remove-1password is missing"; exit 1; }
[[ -x "$REMOVER" ]] || { echo "  FAIL  bin/omarchy-remove-1password is not executable"; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
STUBS="$TMP/stubs"
LOG="$TMP/calls.log"
mkdir -p "$STUBS"

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/brew" <<'BREW'
printf 'brew %s\n' "$*" >> "$STUB_LOG"
if [[ "$1" == list && "$*" == *1password-cli* ]]; then
  [[ "${CLI_INSTALLED:-0}" == 1 ]] && exit 0
  exit 1
fi
if [[ "$1" == list && "$*" == *"--cask 1password" ]]; then
  [[ "${CASK_INSTALLED:-1}" == 1 ]] && exit 0
  exit 1
fi
if [[ "$1" == uninstall && "$*" == *"--cask 1password" ]]; then
  [[ "${CASK_INSTALLED:-1}" == 1 ]] || exit 1
  [[ -n "${OMARCHY_APPLICATIONS:-}" ]] && /bin/rm -rf "$OMARCHY_APPLICATIONS/1Password.app"
fi
exit 0
BREW

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<'OSA'
printf 'osascript %s\n' "$*" >> "$STUB_LOG"
OSA

STUCK="$TMP/stuck"
mkdir -p "$STUCK"
cp "$STUBS/brew" "$STUBS/osascript" "$STUCK/"
{ printf '#!/bin/bash\n'; cat; } > "$STUCK/rm" <<'RM'
[[ "${*: -1}" == *"Group Containers/2BUA8C4S2C.com.1password" ]] && exit 1
exec /bin/rm "$@"
RM

chmod +x "$STUBS/brew" "$STUBS/osascript" "$STUCK/brew" "$STUCK/osascript" "$STUCK/rm"

DATA="Library/Group Containers/2BUA8C4S2C.com.1password
Library/Containers/com.1password.1password-launcher
Library/Containers/com.1password.browser-support
Library/Containers/2BUA8C4S2C.com.1password.browser-helper
Library/Application Support/1Password
Library/Caches/com.1password.1password
.config/op
.1password
Library/Preferences/com.1password.1password.plist"

seed() {
  local home="$1" rel
  rm -rf "$home"
  mkdir -p "$home"
  while IFS= read -r rel; do
    mkdir -p "$home/$(dirname "$rel")"
    printf 'kept\n' > "$home/$(dirname "$rel")/keep.txt"
    if [[ "$rel" == *.plist ]]; then printf 'plist\n' > "$home/$rel"
    else mkdir -p "$home/$rel"; printf 'vault\n' > "$home/$rel/data.json"; fi
  done <<< "$DATA"
}

listed() {
  local home="$1" rel
  while IFS= read -r rel; do printf '%s\n' "$home/$rel"; done <<< "$DATA"
}

kept() {
  local home="$1" rel
  while IFS= read -r rel; do printf '%s\n' "$home/$(dirname "$rel")/keep.txt"; done <<< "$DATA"
}

missing() {
  local count=0 rel
  while IFS= read -r rel; do [[ -e "$1/$rel" ]] || count=$((count + 1)); done <<< "$DATA"
  echo "$count"
}

kept_count() {
  local held=0 rel
  while IFS= read -r rel; do [[ -f "$1/$(dirname "$rel")/keep.txt" ]] && held=$((held + 1)); done <<< "$DATA"
  echo "$held"
}

run_remover() {
  local home="$1" answer="$2"
  shift 2
  printf '%s\n' "$answer" | HOME="$home" PATH="${STUB_PATH:-$STUBS}:$PATH" STUB_LOG="$LOG" \
    CLI_INSTALLED="${CLI_INSTALLED:-0}" CASK_INSTALLED="${CASK_INSTALLED:-1}" \
    OMARCHY_APPLICATIONS="${OMARCHY_APPLICATIONS:-$TMP/no-apps}" "$REMOVER" "$@"
}

echo "the list, and no deletion:"
home="$TMP/home-list"
seed "$home"
out="$(HOME="$home" PATH="$STUBS:$PATH" STUB_LOG="$LOG" "$REMOVER" --list)"
check "--list exits 0" "0" "$?"
check "--list names every path it deletes, and nothing else" "$(listed "$home" | sort)" "$(printf '%s\n' "$out" | sort)"
check "--list deletes nothing" "0" "$(missing "$home")"
check "--list runs no brew and no osascript" "no" "$([[ -s "$LOG" ]] && echo yes || echo no)"

echo "an empty Mac lists nothing:"
home="$TMP/home-empty"
mkdir -p "$home"
out="$(HOME="$home" PATH="$STUBS:$PATH" STUB_LOG="$LOG" "$REMOVER" --list)"
check "an empty Mac prints no path" "" "$out"
check "an empty Mac still exits 0" "0" "$?"

echo "y removes the app and every listed path:"
home="$TMP/home-yes"
seed "$home"
CLI_INSTALLED=1
export CLI_INSTALLED
run_remover "$home" y >"$TMP/yes.out" 2>&1
check "y exits 0" "0" "$?"
check "y prints every path before it deletes" "$(listed "$home" | sort)" "$(grep -Fxf <(listed "$home") "$TMP/yes.out" | sort)"
check "every listed path is gone" "9" "$(missing "$home")"
check "the unrelated file in each parent folder stays" "9" "$(kept_count "$home")"
check "the app is uninstalled" "yes" "$(grep -qxF 'brew uninstall --cask 1password' "$LOG" && echo yes || echo no)"
check "an installed 1password-cli is uninstalled too" "yes" \
  "$(grep -qxF 'brew uninstall --cask 1password-cli' "$LOG" && echo yes || echo no)"
check "1Password is quit first" "yes" "$(grep -qF 'osascript -e quit app "1Password"' "$LOG" && echo yes || echo no)"

CLI_INSTALLED=0
export CLI_INSTALLED

echo "n removes nothing:"
home="$TMP/home-no"
seed "$home"
: > "$LOG"
run_remover "$home" n >"$TMP/no.out" 2>&1
check "n exits 0" "0" "$?"
check "n leaves every listed path" "0" "$(missing "$home")"
check "n keeps every unrelated file" "9" "$(kept_count "$home")"
check "n runs no brew and no osascript" "no" "$([[ -s "$LOG" ]] && echo yes || echo no)"

echo "a plain Enter removes nothing:"
home="$TMP/home-enter"
seed "$home"
: > "$LOG"
run_remover "$home" "" >"$TMP/enter.out" 2>&1
check "Enter leaves every listed path" "0" "$(missing "$home")"
check "Enter runs no brew and no osascript" "no" "$([[ -s "$LOG" ]] && echo yes || echo no)"

echo "a 1Password the CLI does not have:"
home="$TMP/home-no-cli"
seed "$home"
: > "$LOG"
run_remover "$home" y >"$TMP/nocli.out" 2>&1
check "the app is still uninstalled" "yes" "$(grep -qxF 'brew uninstall --cask 1password' "$LOG" && echo yes || echo no)"
check "an absent 1password-cli is left alone" "no" \
  "$(grep -qF 'uninstall --cask 1password-cli' "$LOG" && echo yes || echo no)"

echo "a 1Password Homebrew does not hold (the 1password.com download):"
home="$TMP/home-direct"
seed "$home"
apps="$TMP/apps-direct"
mkdir -p "$apps/1Password.app/Contents"
: > "$LOG"
CASK_INSTALLED=0 OMARCHY_APPLICATIONS="$apps" run_remover "$home" y >"$TMP/direct.out" 2>&1
check "a direct install exits 0" "0" "$?"
check "the app folder is gone" "no" "$([[ -e "$apps/1Password.app" ]] && echo yes || echo no)"
check "the prompt names the app folder" "yes" "$(grep -qF "$apps/1Password.app" "$TMP/direct.out" && echo yes || echo no)"
check "brew uninstall is not run for a cask it does not hold" "no" \
  "$(grep -qxF 'brew uninstall --cask 1password' "$LOG" && echo yes || echo no)"
check "the gone line prints" "yes" "$(grep -qF 'are gone' "$TMP/direct.out" && echo yes || echo no)"

echo "a path that cannot be deleted:"
home="$TMP/home-stuck"
seed "$home"
: > "$LOG"
STUB_PATH="$STUCK" run_remover "$home" y >"$TMP/stuck.out" 2>&1
status=$?
check "a stuck path exits non-zero" "yes" "$([[ "$status" -ne 0 ]] && echo yes || echo no)"
check "the output names the stuck path as left" "yes" \
  "$(grep -qxF "left $home/Library/Group Containers/2BUA8C4S2C.com.1password" "$TMP/stuck.out" && echo yes || echo no)"
check "no gone line prints" "no" "$(grep -qF 'are gone' "$TMP/stuck.out" && echo yes || echo no)"
check "every other listed path is still deleted" "8" "$(missing "$home")"

[[ "$fails" -eq 0 ]] && echo PASS || { echo "FAIL: $fails check(s)"; exit 1; }
