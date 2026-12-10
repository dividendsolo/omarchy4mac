#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/home/.cache"
export HOME="$TMP/home" LOG="$TMP/log"
REAL_PY="$(command -v python3)"
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/sketchybar" <<'STUB'
[[ "$1 $2" == "--query displays" ]] && echo '[{"arrangement-id": 1, "DirectDisplayID": 0}]'
STUB
printf '#!/bin/bash\necho read >> "$LOG"\nexec "%s" "$@"\n' "$REAL_PY" > "$TMP/bin/python3"
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}
reads() { grep -c read "$LOG" 2>/dev/null || echo 0; }
run() { SENDER="${1:-routine}" NAME=clock bash -c "source '$ROOT/sketchybar/plugins/displays.sh'; echo \"\$BUILTIN \$OTHERS \$DISPLAYS_OK\""; }

echo "screen detection:"
: > "$LOG"
check "the first run reads the screens" "- 1 1" "$(run)"
check "the first run opened one WindowServer client" "1" "$(reads)"
for _ in 1 2 3 4 5; do run >/dev/null; done
check "five routine runs reuse the cached screens, so no new WindowServer client" "1" "$(reads)"
run display_change >/dev/null
check "a display change reads the screens again" "2" "$(reads)"
run system_woke >/dev/null
check "a wake reads the screens again" "3" "$(reads)"
touch -t 202001010000 "$HOME/.cache/sketchybar-displays"
run >/dev/null
check "a cache older than ten minutes is read again" "4" "$(reads)"
echo "garbage" > "$HOME/.cache/sketchybar-displays"
check "a broken cache is read again" "- 1 1" "$(run)"

[[ $fails -eq 0 ]] && echo "displays: all passed" || { echo "displays: $fails failed"; exit 1; }
