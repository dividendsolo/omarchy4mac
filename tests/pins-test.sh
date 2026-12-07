#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0

check() {
  local d="$1"; shift
  if "$@"; then echo "  ok    $d"; else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}

INSTALL_DOC="$ROOT/docs-site/content/docs/install.mdx"
echo "pins:"
check "OMARCHY_COMMIT holds one full commit SHA" grep -qxE '[0-9a-f]{40}' "$ROOT/OMARCHY_COMMIT"
check "OMARCHY_INTROS_COMMIT holds one full commit SHA" grep -qxE '[0-9a-f]{40}' "$ROOT/OMARCHY_INTROS_COMMIT"
check "OMARCHY_LOOPS_COMMIT holds one full commit SHA (#203)" grep -qxE '[0-9a-f]{40}' "$ROOT/OMARCHY_LOOPS_COMMIT"
check "the docs install page pins ttfx too" \
  grep -qE 'cargo install --git https://github.com/omacom/ttfx --rev [0-9a-f]{40}( |$)' "$INSTALL_DOC"
check "no unpinned ttfx install anywhere" \
  bash -c "! grep -rnE 'cargo install --git https://github.com/omacom/ttfx( *$| *&&)' '$ROOT/install.sh' '$ROOT/docs-site/content/docs'"
check "install.sh pins ttfx with cargo install --rev <sha>" \
  grep -qE 'cargo install --git https://github.com/omacom/ttfx --rev [0-9a-f]{40}( |$)' "$ROOT/install.sh"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
