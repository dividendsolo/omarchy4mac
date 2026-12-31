#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
WORK="$(mktemp -d)"
LOG="$(mktemp)"
trap 'rm -rf "$WORK" "$LOG"' EXIT
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

WRAP="$WORK/repo/tests/check-changed.sh"
mkdir -p "$WORK/repo/tests"
cp "$ROOT/tests/check-changed.sh" "$WRAP"
chmod +x "$WRAP"

printf '#!/bin/bash\nprintf "%%s\\n" "$*" >> "$RUN_LOG"\nexit "${STUB_STATUS:-0}"\n' > "$WORK/repo/tests/related-tests.sh"

status=0
outcome() {
  : > "$LOG"
  RUN_LOG="$LOG" STUB_STATUS="${STUB_STATUS:-0}" bash "$WRAP" "$@" >/dev/null 2>&1
  status=$?
  printf '%s|%s' "$status" "$(<"$LOG")"
}

git init -q "$WORK/repo"
git -C "$WORK/repo" config user.email test@example.com
git -C "$WORK/repo" config user.name test
printf 'one\n' > "$WORK/repo/one.txt"
printf 'two\n' > "$WORK/repo/two.txt"
git -C "$WORK/repo" add one.txt two.txt tests/check-changed.sh tests/related-tests.sh
git -C "$WORK/repo" commit -qm init
printf 'one changed\n' > "$WORK/repo/one.txt"
git -C "$WORK/repo" mv two.txt moved.txt
printf 'new\n' > "$WORK/repo/new.txt"

echo "tests/check-changed.sh:"
check "check-changed.sh is executable" "yes" "$([ -x "$HERE/check-changed.sh" ] && echo yes || echo no)"
check "named paths are passed through" "0|alpha beta" "$(outcome alpha beta)"
check "related-tests.sh runs once for named paths" "1" "$(wc -l < "$LOG" | tr -d ' ')"
check "no arguments passes the git status paths with status columns stripped" "0|two.txt moved.txt one.txt new.txt" "$(outcome)"
check "related-tests.sh runs once with no arguments" "1" "$(wc -l < "$LOG" | tr -d ' ')"
STUB_STATUS=3
check "the wrapper exits with related-tests.sh's status" "3|alpha" "$(outcome alpha)"
STUB_STATUS=0

mutate() {
  sed "$1" "$ROOT/tests/check-changed.sh" > "$WRAP"
  chmod +x "$WRAP"
}

mutate 's|bash "$ROOT/tests/related-tests.sh" "$@"|bash "$ROOT/tests/related-tests.sh"|'
check "a wrapper that drops the paths is caught" "caught" "$([ "$(outcome alpha beta)" = "0|alpha beta" ] && echo missed || echo caught)"

mutate 's|bash "$ROOT/tests/related-tests.sh" "$@"|bash "$ROOT/tests/related-tests.sh" "$@"\nexit 0|'
STUB_STATUS=3
check "a wrapper that drops the exit status is caught" "caught" "$([ "$(outcome alpha)" = "3|alpha" ] && echo missed || echo caught)"
STUB_STATUS=0

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
