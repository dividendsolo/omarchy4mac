#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

starts_with_usage() {
  case "$1" in
    "usage: $2"*) echo yes ;;
    *) echo no ;;
  esac
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STUBS="$TMP/stubs"
HOME_DIR="$TMP/home"
LOG="$TMP/calls.log"
mkdir -p "$STUBS" "$HOME_DIR"
for tool in osascript defaults sketchybar aerospace open pbcopy curl brew duti plutil pmset screencapture ttfx hs tailscale qlmanage system_profiler networksetup ipconfig blueutil sysctl ollama; do
  {
    printf '#!/bin/bash\n'
    printf 'printf "%%s\\n" "$0 $*" >> "$CALL_LOG"\n'
  } > "$STUBS/$tool"
  chmod +x "$STUBS/$tool"
done

count=0
for f in "$ROOT"/bin/omarchy-*; do
  [ -f "$f" ] || continue
  case "$f" in *.swift) continue ;; esac
  [ -x "$f" ] || continue
  count=$((count + 1))
done
check "the glob covers 33 executable commands" 33 "$count"

for f in "$ROOT"/bin/omarchy-*; do
  [ -f "$f" ] || continue
  case "$f" in *.swift) continue ;; esac
  [ -x "$f" ] || continue
  name="${f##*/}"
  : > "$LOG"
  env -i HOME="$HOME_DIR" PATH="$STUBS:/usr/bin:/bin" CALL_LOG="$LOG" "$f" --help >"$TMP/out" 2>"$TMP/err"
  status=$?
  check "$name --help exits 0" 0 "$status"
  check "$name --help prints nothing on stderr" "" "$(cat "$TMP/err")"
  check "$name --help prints one line" 1 "$(wc -l < "$TMP/out" | tr -d ' ')"
  check "$name --help prints usage for the command" yes "$(starts_with_usage "$(cat "$TMP/out")" "$name")"
  check "$name --help calls no external tool" "" "$(cat "$LOG" 2>/dev/null || true)"
  : > "$LOG"
  env -i HOME="$HOME_DIR" PATH="$STUBS:/usr/bin:/bin" CALL_LOG="$LOG" "$f" --not-a-real-flag >"$TMP/out" 2>"$TMP/err"
  status=$?
  check "$name refuses an unknown argument with exit 1" 1 "$status"
  check "$name names itself on stderr" yes "$(grep -qF -- "$name" "$TMP/err" && echo yes || echo no)"
  check "$name names the bad argument or prints usage on stderr" yes "$(grep -qE -- 'usage|--not-a-real-flag' "$TMP/err" && echo yes || echo no)"
  check "$name prints nothing on stdout for an unknown argument" "" "$(cat "$TMP/out")"
  check "$name calls no external tool for an unknown argument" "" "$(cat "$LOG" 2>/dev/null || true)"
done

if (( fails > 0 )); then
  echo "FAIL: $fails check(s) failed"
  exit 1
fi
echo "PASS"
