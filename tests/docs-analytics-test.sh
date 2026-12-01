#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
LAYOUT="$ROOT/docs-site/app/layout.tsx"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

echo "docs analytics:"
check "the layout loads our own analytics tracker" 1 \
  "$(grep -cF 'src="https://analytics.dividendsolo.com/a/script.js"' "$LAYOUT")"
check "the tracker names this site" 1 \
  "$(grep -cF 'data-site="omarchy4mac.dividendsolo.com"' "$LAYOUT")"
check "the tracker is deferred" 1 \
  "$(grep -cE '<script[^>]*defer[^>]*analytics\.dividendsolo\.com|<script[^>]*analytics\.dividendsolo\.com[^>]*defer' "$LAYOUT")"

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
