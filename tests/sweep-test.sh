#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

contains() {
  case "$1" in
    *"$2"*) echo yes ;;
    *) echo no ;;
  esac
}

mkdir -p "$WORK/tests" "$WORK/linux" "$WORK/darwin"
printf '#!/bin/bash\necho Linux\n' > "$WORK/linux/uname"
printf '#!/bin/bash\necho Darwin\n' > "$WORK/darwin/uname"
chmod +x "$WORK/linux/uname" "$WORK/darwin/uname"

cat > "$WORK/tests/related-tests.sh" <<'SH'
MACOS_ONLY=(
  tests/mac-only-test.sh
)
SH
printf '#!/bin/bash\necho aaa >> "$RUN_LOG"\n' > "$WORK/tests/aaa-test.sh"
printf '#!/bin/bash\necho mac >> "$RUN_LOG"\n' > "$WORK/tests/mac-only-test.sh"
chmod +x "$WORK/tests/aaa-test.sh" "$WORK/tests/mac-only-test.sh"

run_sweep() {
  PATH="$1:$PATH" SWEEP_ROOT="$WORK" RUN_LOG="$WORK/ran" bash "$ROOT/tests/sweep.sh" 2>&1
}

ran() {
  if [ -f "$WORK/ran" ]; then tr '\n' ' ' < "$WORK/ran"; fi
}

echo "tests/sweep.sh:"
check "sweep.sh is executable" "yes" "$([ -x "$HERE/sweep.sh" ] && echo yes || echo no)"

out="$(run_sweep "$WORK/linux")"
status=$?
check "a Linux sweep passes when every script it runs passes" "0" "$status"
check "a MACOS_ONLY script is skipped" "yes" "$(contains "$out" "SKIP tests/mac-only-test.sh (macOS-only)")"
check "the skipped script does not run" "aaa " "$(ran)"
check "the unnamed script runs" "yes" "$(contains "$out" "== tests/aaa-test.sh")"
check "the verdict line counts the skipped script" "2 tests, 1 skipped (macOS-only), 0 failed" "$(printf '%s\n' "$out" | tail -1)"

printf '#!/bin/bash\nexit 1\n' > "$WORK/tests/zzz-fail-test.sh"
chmod +x "$WORK/tests/zzz-fail-test.sh"
out="$(run_sweep "$WORK/linux")"
status=$?
check "a failing script fails the sweep" "1" "$status"
check "the failing script gets one line" "yes" "$(contains "$out" "FAILED: tests/zzz-fail-test.sh")"
check "the verdict line names the failing script" "3 tests, 1 skipped (macOS-only), 1 failed: tests/zzz-fail-test.sh" "$(printf '%s\n' "$out" | tail -1)"

rm -f "$WORK/tests/zzz-fail-test.sh" "$WORK/ran"
out="$(run_sweep "$WORK/darwin")"
status=$?
check "a Darwin sweep skips none" "0" "$status"
check "no skip line on Darwin" "no" "$(contains "$out" "SKIP ")"
check "the MACOS_ONLY script runs on Darwin" "aaa mac " "$(ran)"
check "the Darwin verdict line shows no skips" "2 tests, 0 skipped (macOS-only), 0 failed" "$(printf '%s\n' "$out" | tail -1)"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
