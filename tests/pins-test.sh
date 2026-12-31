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
check "agents.sh pins ccusage to one exact version" \
  grep -qE 'bunx ccusage@[0-9]+\.[0-9]+\.[0-9]+ daily' "$ROOT/sketchybar/plugins/agents.sh"
check "no unpinned ccusage run in the bar" \
  bash -c "! grep -nE 'bunx ccusage( |\$)' '$ROOT/sketchybar/plugins/agents.sh' '$ROOT/sketchybar/sketchybarrc'"
check "the Claude click script pins the same ccusage version" \
  bash -c "a=\$(grep -oE 'ccusage@[0-9]+\.[0-9]+\.[0-9]+' '$ROOT/sketchybar/plugins/agents.sh' | head -1); b=\$(grep -oE 'ccusage@[0-9]+\.[0-9]+\.[0-9]+' '$ROOT/sketchybar/sketchybarrc' | head -1); [ -n \"\$a\" ] && [ \"\$a\" = \"\$b\" ]"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
