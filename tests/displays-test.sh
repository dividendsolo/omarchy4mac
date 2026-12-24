#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
PLUGIN="$ROOT/sketchybar/plugins/displays.sh"
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/home/.cache"
export HOME="$TMP/home" LOG="$TMP/log"
CACHE="$TMP/home/.cache/sketchybar-displays"
LOGFILE="$TMP/home/.cache/sketchybar-displays.log"
REAL_PY="$(command -v python3)"
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/sketchybar" <<'STUB'
stub=${DISPLAYS_STUB-}
[ -n "$stub" ] || stub='[{"arrangement-id": 1, "DirectDisplayID": 0}]'
[[ "$1 $2" == "--query displays" ]] && echo "$stub"
STUB
printf '#!/bin/bash\necho read >> "$LOG"\nexec "%s" "$@"\n' "$REAL_PY" > "$TMP/bin/python3"
printf '#!/bin/bash\nexit 0\n' > "$TMP/bin/sleep"
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"
export DISPLAYS_BUILTIN_IDS=""

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}
reads() { local n; n="$(grep -c read "$LOG" 2>/dev/null)"; echo "${n:-0}"; }
cached() { cat "$CACHE" 2>/dev/null; }
caches() { if [ -e "$CACHE" ]; then echo 1; else echo 0; fi; }
run() { SENDER="${1:-routine}" NAME=clock bash -c "source '$PLUGIN'; echo \"\$BUILTIN \$OTHERS \$DISPLAYS_OK\""; }

echo "screen detection:"
: > "$LOG"
check "the first run reads the screens" "- 1 1" "$(run)"
check "the first run opened one WindowServer client" "1" "$(reads)"
check "the first run remembers the screens, and that it saw no panel" "- 1 0" "$(cached)"
for _ in 1 2 3 4 5; do run >/dev/null; done
check "five routine runs reuse the cached screens, so no new WindowServer client" "1" "$(reads)"
run display_change >/dev/null
check "a display change reads the screens again" "2" "$(reads)"
run system_woke >/dev/null
check "a wake reads the screens again" "3" "$(reads)"
touch -t 202001010000 "$CACHE"
run >/dev/null
check "a cache older than ten minutes is read again" "4" "$(reads)"
echo "garbage" > "$CACHE"
check "a broken cache is read again" "- 1 1" "$(run)"

echo "the built-in screen:"
export DISPLAYS_STUB='[{"arrangement-id": 1, "DirectDisplayID": 1}, {"arrangement-id": 2, "DirectDisplayID": 7}]'
export DISPLAYS_BUILTIN_IDS=7
rm -f "$CACHE"
check "the built-in is found among the online displays" "2 1 1" "$(run display_change)"
check "the built-in read is remembered" "2 1 1" "$(cached)"
check "the built-in comes from the online displays, not only the active ones" "1" "$(grep -c CGGetOnlineDisplayList "$PLUGIN")"
check "the active display list no longer answers the built-in question" "0" "$(grep -c CGGetActiveDisplayList "$PLUGIN")"

echo "a read that cannot be trusted:"
export DISPLAYS_STUB='[]'
export DISPLAYS_BUILTIN_IDS=""
rm -f "$CACHE" "$LOGFILE"
: > "$LOG"
check "an empty display list leaves the centre items alone" "- 0 0" "$(run display_change)"
check "an empty display list is tried three times" "3" "$(reads)"
check "an empty display list writes no cache" "0" "$(caches)"
check "an empty display list is logged" "1" "$(grep -c 'detection failed' "$LOGFILE")"

export DISPLAYS_STUB='[{"arrangement-id": 1, "DirectDisplayID": 1}]'
export DISPLAYS_BUILTIN_IDS=7
rm -f "$CACHE"
: > "$LOG"
check "a built-in-less read on a Mac with a built-in leaves the centre items alone" "- 0 0" "$(run display_change)"
check "that read is tried three times" "3" "$(reads)"
check "that read writes no cache" "0" "$(caches)"

export DISPLAYS_STUB='[{"arrangement-id": "1 drawing=on", "DirectDisplayID": 1}]'
export DISPLAYS_BUILTIN_IDS=""
rm -f "$CACHE"
: > "$LOG"
check "a read whose fields are not arrangement ids is not trusted" "- 0 0" "$(run display_change)"
check "that read writes no cache" "0" "$(caches)"

export DISPLAYS_STUB=
export DISPLAYS_BUILTIN_IDS=""
printf '%s\n' '- 1' > "$CACHE"
: > "$LOG"
check "a cached read with no built-in is not reused" "- 1 1" "$(run)"
check "a cached read with no built-in is read again" "1" "$(reads)"
check "the good read replaces it" "- 1 0" "$(cached)"

[[ $fails -eq 0 ]] && echo "displays: all passed" || { echo "displays: $fails failed"; exit 1; }
