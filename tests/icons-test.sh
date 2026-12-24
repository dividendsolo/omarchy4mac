#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
ICONS="$ROOT/bin/omarchy-icons"
FAILED=0

check() {
  if [ "$2" = "$3" ]; then echo "  ok    $1"
  else echo "  FAIL  $1"$'\n'"        expected: $2"$'\n'"        got:      $3"; FAILED=$((FAILED + 1)); fi
}

under() {
  case "$1" in "$2"/*.png) return 0 ;; esac
  return 1
}

[ -x "$ICONS" ] || { echo "FAIL: bin/omarchy-icons is not executable"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
HOME="$TMP/home"
export HOME
CONF="$HOME/.config"
CACHE="$HOME/.cache/omarchy4mac/icons"
STUBS="$TMP/stubs"
mkdir -p "$CONF/theme-switcher/cache/jade" "$CONF/theme-switcher/cache/latte" \
  "$CONF/omarchy/icons/papercraft" "$STUBS"
cp "$HERE/fixtures/icons/dark.toml" "$CONF/theme-switcher/cache/jade/colors.toml"
cp "$HERE/fixtures/icons/light.toml" "$CONF/theme-switcher/cache/latte/colors.toml"
printf 'jade\n' > "$CONF/theme-switcher/current"

cat > "$CONF/omarchy/icons/papercraft/slack.svg.tpl" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><rect width="8" height="8" fill="{{ icon_main }}"/><circle cx="4" cy="4" r="2" fill="{{ icon_mark }}"/></svg>
SVG
cat > "$CONF/omarchy/icons/papercraft/com.mitchellh.ghostty.svg.tpl" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><rect width="8" height="8" fill="{{ icon_paper }}"/></svg>
SVG

export CONVERT_LOG="$STUBS/convert.log"
: > "$CONVERT_LOG"
printf '%s\n' '#!/bin/bash' \
  'out=""; while [ $# -gt 0 ]; do if [ "$1" = "-o" ]; then out="$2"; shift; fi; shift; done' \
  'printf "draw\n" >> "$CONVERT_LOG"' \
  'printf PNG > "$out"' > "$STUBS/rsvg-convert"
chmod +x "$STUBS/rsvg-convert"

python3 - "$TMP" <<'PY'
import os, plistlib, sys
root = sys.argv[1]
apps = {
  "Slack": {"CFBundleIdentifier": "com.tinyspeck.slackmacgap", "CFBundleName": "Slack"},
  "Ghostty": {"CFBundleIdentifier": "com.mitchellh.ghostty", "CFBundleName": "Ghostty"},
  "Calendar": {"CFBundleIdentifier": "com.apple.iCal", "CFBundleName": "Calendar"},
}
for name, info in apps.items():
  folder = os.path.join(root, "apps", name + ".app", "Contents")
  os.makedirs(folder, exist_ok=True)
  with open(os.path.join(folder, "Info.plist"), "wb") as handle:
    plistlib.dump(info, handle)
PY
SLACK="$TMP/apps/Slack.app"
GHOSTTY="$TMP/apps/Ghostty.app"
CALENDAR="$TMP/apps/Calendar.app"

echo "the set list:"
check "list names the three sets" $'Arcade\nOriginal\nPapercraft' "$("$ICONS" list)"
check "the set in use starts as Papercraft" "Papercraft" "$("$ICONS" current)"
check "no state file before the first pick" "no" "$([ -e "$HOME/.local/state/omarchy4mac/icons" ] && echo yes || echo no)"

echo "the palette roles:"
DARK=$'icon_body=#111c18\nicon_contrast=#090f0d\nicon_edge=#53685B\nicon_ink=#81B8A8\nicon_main=#509475\nicon_main_end=#82ad87\nicon_mark=#E5C736\nicon_orange=#a2734b\nicon_paper=#F7E8B2\nicon_red=#FF5345\nicon_shadow=#090f0d'
check "the roles of a dark theme" "$DARK" "$("$ICONS" palette jade | LC_ALL=C sort)"
LIGHT=$'icon_body=#dce0e8\nicon_contrast=#4c4f69\nicon_edge=#acb0be\nicon_ink=#9ca0b0\nicon_main=#1e66f5\nicon_main_end=#5d90f5\nicon_mark=#8839ef\nicon_orange=#d84e2b\nicon_paper=#eff1f5\nicon_red=#d20f39\nicon_shadow=#aeb0bc'
check "the roles of a light theme" "$LIGHT" "$("$ICONS" palette latte | LC_ALL=C sort)"
check "a theme with no colors.toml is refused" "2" \
  "$(PATH="$STUBS" "$ICONS" palette nowhere >/dev/null 2>&1; echo $?)"

echo "drawing an app's icon:"
export PATH="$STUBS:$PATH"
SLACK_PNG="$("$ICONS" render "$SLACK")"
check "Slack draws a PNG in the cache" "yes" \
  "$([ -f "$SLACK_PNG" ] && under "$SLACK_PNG" "$CACHE/jade/papercraft" && echo yes || echo no)"
check "the icon is filled with the theme's roles" "yes" \
  "$(grep -q 'fill="#509475"' "$CACHE/jade/papercraft/slack.svg" && grep -q 'fill="#E5C736"' "$CACHE/jade/papercraft/slack.svg" && echo yes || echo no)"
check "no role is left unfilled" "no" "$(grep -q '{{' "$CACHE/jade/papercraft/slack.svg" && echo yes || echo no)"
check "a second render reuses the drawn PNG" "1" "$(wc -l < "$CONVERT_LOG" | tr -d ' ')"
check "and prints the same path" "$SLACK_PNG" "$("$ICONS" render "$SLACK")"
check "an app named after its icon draws it" "yes" \
  "$([ -f "$("$ICONS" render "$GHOSTTY")" ] && echo yes || echo no)"
check "an app with no template keeps its own icon" "-" "$("$ICONS" render "$CALENDAR")"
check "one line per bundle" $'-\n-' "$("$ICONS" render "$CALENDAR" "$CALENDAR")"

echo "a theme switch redraws in the new colours:"
printf 'latte\n' > "$CONF/theme-switcher/current"
LATTE_PNG="$("$ICONS" render "$SLACK")"
check "the new theme draws its own PNG" "yes" \
  "$([ -f "$LATTE_PNG" ] && under "$LATTE_PNG" "$CACHE/latte/papercraft" && echo yes || echo no)"
check "the icon follows the accent of the new theme" "yes" \
  "$(grep -q 'fill="#1e66f5"' "$CACHE/latte/papercraft/slack.svg" && echo yes || echo no)"
check "the old theme's PNG is kept" "yes" "$([ -f "$SLACK_PNG" ] && echo yes || echo no)"

echo "no rasteriser:"
mkdir -p "$CONF/theme-switcher/cache/bare"
cp "$CONF/theme-switcher/cache/latte/colors.toml" "$CONF/theme-switcher/cache/bare/colors.toml"
printf 'bare\n' > "$CONF/theme-switcher/current"
check "an app falls back to its own icon" "-" "$(OMARCHY_PATH_ONLY=1 PATH="$TMP/empty" "$ICONS" render "$SLACK")"
printf 'jade\n' > "$CONF/theme-switcher/current"

echo "picking a set:"
check "a picked set is printed" "Papercraft" "$("$ICONS" set Papercraft)"
check "and kept in the state file" "papercraft" "$(cat "$HOME/.local/state/omarchy4mac/icons")"
check "the pick is reported as current" "Papercraft" "$("$ICONS" current)"
mkdir -p "$CONF/omarchy/icons/arcade"
check "a set on disk is picked" "Arcade" "$("$ICONS" set Arcade)"
check "and current follows it" "Arcade" "$("$ICONS" current)"
rm -rf "$CONF/omarchy/icons/arcade"
check "a set that cannot be fetched is still picked" "Arcade" "$(PATH="$TMP/empty" "$ICONS" set Arcade 2>/dev/null)"
check "the refusals exit 2" "2 2 2" \
  "$("$ICONS" set ../evil >/dev/null 2>&1; echo -n "$? "; "$ICONS" set Nope >/dev/null 2>&1; echo -n "$? "; "$ICONS" set '' >/dev/null 2>&1; echo -n "$?")"
check "a refused name leaves the pick alone" "arcade" "$(cat "$HOME/.local/state/omarchy4mac/icons")"

echo "the launcher's rows:"
if ! command -v luajit >/dev/null 2>&1; then
  echo "  FAIL  luajit is not installed (brew install luajit)"
  FAILED=$((FAILED + 1))
else
  HARNESS="$TMP/rows.lua"
  {
    cat <<'LUA'
local calls = {}
hs = {
  execute = function(command) calls[#calls + 1] = command; return "a.png\n-\n" end,
  image = {
    imageFromPath = function(path) return { from = path } end,
    iconForFile = function(bundle) return { bundle = bundle } end,
  },
}
ICONS = "/nowhere/omarchy-icons"
function shellQuote(text) return "'" .. text .. "'" end
LUA
    sed -n '/^local BREW_PATH/p;/^local function withBrew/p' "$ROOT/hammerspoon/init.lua"
    sed -n '/^local function rowImage/,/^end$/p' "$ROOT/hammerspoon/init.lua" | sed 's/^local function/function/'
    sed -n '/^local function appIcons/,/^end$/p' "$ROOT/hammerspoon/init.lua" | sed 's/^local function/function/'
    cat <<'LUA'
local function ok(name, good) if good then print("ok " .. name) else print("FAIL " .. name) end end
local rows = { { bundle = "/Applications/A.app" }, { name = "Figma" }, { bundle = "/B.app" } }
local icons = appIcons(rows)
ok("one call draws every row's icon", calls[1]:find(ICONS .. " render '/Applications/A.app' '/B.app'", 1, true) ~= nil)
ok("the render call finds Homebrew's rsvg-convert", calls[1]:find("export PATH=$PATH:/opt/homebrew/bin:/usr/local/bin;", 1, true) == 1)
ok("one icon per app that has a bundle", icons[1] == "a.png" and icons[2] == "-")
ok("a drawn icon is read from its PNG", (rowImage(icons[1], "/Applications/A.app") or {}).from == "a.png")
ok("an app with no template keeps its own icon", (rowImage(icons[2], "/B.app") or {}).bundle == "/B.app")
ok("a row with neither has no icon", rowImage(nil, nil) == nil)
LUA
  } > "$HARNESS"
  luajit "$HARNESS" > "$TMP/rows.out" 2>&1
  while IFS= read -r line; do
    case "$line" in
      "ok "*) echo "  ok    ${line#ok }" ;;
      "FAIL "*) echo "  FAIL  ${line#FAIL }"; FAILED=$((FAILED + 1)) ;;
      *) echo "  FAIL  the row harness printed: $line"; FAILED=$((FAILED + 1)) ;;
    esac
  done < "$TMP/rows.out"
fi

echo "the Original set:"
check "is picked" "Original" "$("$ICONS" set Original)"
check "and keeps every app's own icon" "-" "$("$ICONS" render "$SLACK")"
"$ICONS" set Papercraft >/dev/null

echo "a theme name that leaves the cache:"
printf '../../evil\n' > "$CONF/theme-switcher/current"
check "is refused by palette" "2" "$("$ICONS" palette >/dev/null 2>&1; echo $?)"
check "and draws nothing" "-" "$("$ICONS" render "$SLACK")"
printf 'jade\n' > "$CONF/theme-switcher/current"

if [ "$FAILED" -ne 0 ]; then
  echo "FAIL: $FAILED check(s) failed"
  exit 1
fi
echo "PASS: icons"
