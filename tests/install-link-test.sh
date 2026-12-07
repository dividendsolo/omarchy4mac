#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

[[ -f "$ROOT/lib/omarchy4mac-steps.sh" ]] || { echo "FAIL: no lib/omarchy4mac-steps.sh"; exit 1; }
STEP="$(sed -n '/^link() {$/,/^}$/p' "$ROOT/lib/omarchy4mac-steps.sh")"
[[ -n "$STEP" ]] || { echo "FAIL: no link step in lib/omarchy4mac-steps.sh"; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home"

run_link() {
  HOME="$TMP/home" DIR="$ROOT" SRC="$ROOT" DRY=0 STAMP=test TILDE="~" \
    bash -c '
set -euo pipefail
say() { printf "==> %s\n" "$*"; }
warn() { printf "  ! %s\n" "$*"; }
run() { if [ "$DRY" = 1 ]; then echo "    would: $*"; else "$@"; fi; }
source "$DIR/lib/omarchy4mac-steps.sh"
link aerospace/aerospace.toml "$HOME/.aerospace.toml"
omarchy_link_bin "$SRC"
' 2>&1
}

echo "A second install run links over what is already linked (omarchy4mac#109):"

first="$(run_link)"; first_status=$?
check "the first run exits 0" "0" "$first_status"
check "the first run links the config" "yes" "$([ -L "$TMP/home/.aerospace.toml" ] && echo yes || echo no)"
check "the first run links the bin scripts" "yes" "$([ -L "$TMP/home/.local/bin/omarchy4mac-update" ] && echo yes || echo no)"

second="$(run_link)"; second_status=$?
check "the second run exits 0" "0" "$second_status"
check "the second run keeps the config link" "yes" "$([ -L "$TMP/home/.aerospace.toml" ] && echo yes || echo no)"
check "the second run keeps the bin link" "yes" "$([ -L "$TMP/home/.local/bin/omarchy4mac-update" ] && echo yes || echo no)"
check "the update is linked, its binary is not" "no" "$([ -L "$TMP/home/.local/bin/omarchy-video-wallpaper" ] && echo yes || echo no)"

[[ "$fails" -eq 0 ]] && echo PASS || { echo "FAIL: $fails check(s)"; exit 1; }
