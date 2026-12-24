#!/bin/bash
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${SWEEP_ROOT:-$(cd "$HERE/.." && pwd)}"
. "$ROOT/tests/related-tests.sh"

macos_only() {
  local s
  for s in "${MACOS_ONLY[@]}"; do
    if [ "$s" = "$1" ]; then return 0; fi
  done
  return 1
}

main() {
  local host total=0 skipped=0 fails=0 failed="" f
  host="$(uname -s)"
  cd "$ROOT" || exit 1
  for f in tests/*-test.sh; do
    [ -f "$f" ] || continue
    total=$((total + 1))
    if [ "$host" != "Darwin" ] && macos_only "$f"; then
      skipped=$((skipped + 1))
      echo "SKIP $f (macOS-only)"
      continue
    fi
    echo "== $f"
    if ! bash "$ROOT/$f"; then
      fails=$((fails + 1))
      failed="$failed $f"
    fi
  done
  for f in $failed; do
    echo "FAILED: $f"
  done
  if [ "$fails" -ne 0 ]; then
    echo "$total tests, $skipped skipped (macOS-only), $fails failed:${failed}"
    exit 1
  fi
  echo "$total tests, $skipped skipped (macOS-only), 0 failed"
}

main "$@"
