#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
PAGE="$ROOT/docs-site/content/docs/omarchy-on-mac.md"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

ROWS="$(grep -E '^\| \[\*\*' "$PAGE")"
BODY="$(grep -vE '^\|' "$PAGE")"

echo "the route table:"
check "the table has a row per route" "8" "$(printf '%s\n' "$ROWS" | grep -c .)"
check "every row has seven cells" "" "$(printf '%s\n' "$ROWS" | sed 's/\\|//g' | awk -F' \\| ' 'NF != 7')"
check "no Install cell holds a command" "" "$(printf '%s\n' "$ROWS" | sed 's/\\|//g' | awk -F' \\| ' '$6 ~ /`/')"

echo "each full install command is in the page body, under its route:"
for cmd in \
  'curl -fsSL https://raw.githubusercontent.com/dividendsolo/omarchy4mac/main/install.sh | bash' \
  'brew tap PeachlifeAB/tap && brew install --cask hyprspace && hyprspace init' \
  'brew install --cask hyprmac' \
  'brew install omacom/mac/omarchy' \
  'curl https://asahi-alarm.org/installer-bootstrap.sh | sh' \
  'brew install --cask utm'; do
  check "$cmd" "1" "$(printf '%s\n' "$BODY" | grep -cxF "$cmd")"
done

echo "the route claims:"
check "Hyprspace and HyprMac are not said to bring Omarchy's desktop" "" \
  "$(grep -n "keep macOS and put Omarchy's desktop" "$PAGE")"
check "the three macOS routes are named as a Hyprland-style tiling desktop" "1" \
  "$(tr '\n' ' ' < "$PAGE" | grep -c "keep macOS and put a Hyprland-style tiling desktop on it")"

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
