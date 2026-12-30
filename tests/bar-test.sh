#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/config/plugins" "$TMP/home"
printf 'export FG="0xfffffff0"\nexport MAGENTA="0xffff00ff"\nexport BG="0xff000000"\nexport BLUE="0xff0000ff"\n' > "$TMP/config/colors.sh"
cp "$ROOT/sketchybar/plugins/displays.sh" "$TMP/config/plugins/"
export CONFIG_DIR="$TMP/config" HOME="$TMP/home" LOG="$TMP/log"

mkdir -p "$TMP/q"
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/sketchybar" <<'STUB'
if [[ "$1" == "--query" ]]; then
  [[ "$2" == displays ]] && { echo '[{"arrangement-id": 1, "DirectDisplayID": 0}]'; exit 0; }
  cat "$(dirname "$0")/../q/$2.json"; exit 0
fi
echo "sketchybar $*" >> "$LOG"
STUB
for tool in aerospace open; do printf '#!/bin/bash\necho "%s $*" >> "$LOG"\n' "$tool" > "$TMP/bin/$tool"; done
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH" DISPLAYS_BUILTIN_IDS=""
if ! date -r 0 >/dev/null 2>&1; then
  { printf '#!/bin/bash\nREAL=%q\n' "$(command -v date)"; cat; } > "$TMP/bin/date" <<'STUB'
args=()
while (($#)); do
  if [[ "$1" == -r ]]; then args+=(-d "@$2"); shift 2; else args+=("$1"); shift; fi
done
exec "$REAL" "${args[@]}"
STUB
  chmod +x "$TMP/bin/date"
fi

check() {
  if [[ "$3" == *"$2"* ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2' in '$3')"; fails=$((fails + 1)); fi
}
check_not() {
  if [[ "$3" != *"$2"* ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (did not expect '$2' in '$3')"; fails=$((fails + 1)); fi
}
log() { cat "$LOG" 2>/dev/null; }

echo "workspace scroll:"
rc="$(cat "$ROOT/sketchybar/sketchybarrc")"
check "workspace items listen for the wheel" "--subscribe space.\"\$sid\" aerospace_workspace_change mouse.scrolled" "$rc"
: > "$LOG"; NAME=space.2 SENDER=mouse.scrolled SCROLL_DELTA=3 bash "$ROOT/sketchybar/plugins/aerospace.sh"
check "wheel up goes to the workspace before" "aerospace workspace prev" "$(log)"
: > "$LOG"; NAME=space.2 SENDER=mouse.scrolled SCROLL_DELTA=-3 bash "$ROOT/sketchybar/plugins/aerospace.sh"
check "wheel down goes to the workspace after" "aerospace workspace next" "$(log)"
check_not "a scroll does not repaint the item" "sketchybar" "$(log)"

echo "clock seconds:"
SEC="$HOME/.config/omarchy/clock-seconds"
clock() { : > "$LOG"; NAME=clock "$@" bash "$ROOT/sketchybar/plugins/clock.sh" 2> "$TMP/err"; log; }
NOON=1794423600
out="$(clock env TZ=America/New_York SENDER=forced CLOCK_NOW=$NOON)"
check "seconds off: hours and minutes" 'label=Wed  2:00 PM' "$out"
check "seconds off: a tick every 10 s" "update_freq=10" "$out"
out="$(clock env TZ=America/New_York SENDER=mouse.clicked BUTTON=right CLOCK_NOW=$NOON)"
check "right-click turns seconds on" 'label=Wed  2:00:00 PM' "$out"
check "seconds on: a tick every second" "update_freq=1" "$out"
[[ -e "$SEC" ]] && echo "  ok    the choice is saved" || { echo "  FAIL  the choice is saved"; fails=$((fails + 1)); }
out="$(clock env TZ=America/New_York SENDER=routine CLOCK_NOW=$((NOON + 7)))"
check "seconds on: the time moves every second" 'label=Wed  2:00:07 PM' "$out"
out="$(clock env TZ=America/New_York SENDER=mouse.clicked BUTTON=right CLOCK_NOW=$NOON)"
check "right-click again turns seconds off" 'label=Wed  2:00 PM' "$out"
[[ ! -e "$SEC" ]] && echo "  ok    the choice is cleared" || { echo "  FAIL  the choice is cleared"; fails=$((fails + 1)); }
out="$(clock env TZ=America/New_York SENDER=mouse.clicked BUTTON=left CLOCK_NOW=$NOON)"
check "left-click still opens Date & Time" "open x-apple.systempreferences:com.apple.Date-Time-Settings.extension" "$out"
check "both clocks take the clicks" "--subscribe clock display_change mouse.clicked" "$rc"
check "the right clock runs the same script" "--subscribe clock_right mouse.clicked" "$rc"

echo "clock across the end of daylight saving (2026-11-01, New York):"
touch "$SEC"
for t in 1793512799:'1:59:59 AM' 1793512800:'1:00:00 AM' 1793514600:'1:30:00 AM' 1793516400:'2:00:00 AM'; do
  for sender in routine forced; do
    out="$(clock env TZ=America/New_York SENDER=$sender CLOCK_NOW="${t%%:*}")"
    check "$sender at ${t#*:}: the right time" "label=Sun  ${t#*:}" "$out"
    [[ ! -s "$TMP/err" ]] || { echo "  FAIL  $sender at ${t#*:}: stderr: $(cat "$TMP/err")"; fails=$((fails + 1)); }
    n="$(grep -c . "$LOG")"; (( n <= 3 )) && echo "  ok    $sender at ${t#*:}: $n bar call(s)" \
      || { echo "  FAIL  $sender at ${t#*:}: $n bar calls"; fails=$((fails + 1)); }
  done
done
rm -f "$SEC"

echo "omarchy-bar-remove:"
REMOVE="$ROOT/bin/omarchy-bar-remove"
LIST="$HOME/.config/omarchy/bar-removed"
item_json() {
  printf '{"name":"%s","geometry":{"drawing":"%s","position":"%s"},"bounding_rects":{"display-1":{"origin":[%s,0.0],"size":[%s,32.0]},"display-2":{"origin":[-9999.0,-9999.0],"size":[24.0,32.0]}}}' "$@"
}
bar_json() { printf '{"hidden":"%s","items":["logo","clock","weather","bar_removed","media"]}' "$1"; }
bar_json off > "$TMP/q/bar.json"
item_json logo on left 0 40 > "$TMP/q/logo.json"
item_json clock on center 790 129 > "$TMP/q/clock.json"
item_json weather off center 920 60 > "$TMP/q/weather.json"
item_json bar_removed off left 0 0 > "$TMP/q/bar_removed.json"
item_json media on popup.bar_removed 790 129 > "$TMP/q/media.json"
: > "$LOG"; bash "$REMOVE" 800.5 10
check "the item under the drag goes into the hidden popup" "sketchybar --set clock position=popup.bar_removed" "$(log)"
check "the item is remembered" "clock" "$(cat "$LIST" 2>/dev/null)"
: > "$LOG"; bash "$REMOVE" 950 10
check_not "a hidden item is not removed" "--set" "$(log)"
: > "$LOG"; bash "$REMOVE" 1500 10
check_not "empty bar: nothing is removed" "--set" "$(log)"
bar_json on > "$TMP/q/bar.json"
: > "$LOG"; bash "$REMOVE" 5 10
check_not "bar hidden: nothing is removed" "--set" "$(log)"
bash "$REMOVE" 'x;rm' 10 2>/dev/null && { echo "  FAIL  a bad point is refused"; fails=$((fails + 1)); } || echo "  ok    a bad point is refused"
check "sketchybarrc keeps the removed items off after a reload" 'position=popup.bar_removed' "$rc"
: > "$LOG"; bash "$REMOVE" --reset
check "--reset reloads the bar" "sketchybar --reload" "$(log)"
[[ ! -e "$LIST" ]] && echo "  ok    --reset forgets the removed items" || { echo "  FAIL  --reset forgets the removed items"; fails=$((fails + 1)); }

echo "drag off the bar (hammerspoon/init.lua):"
if ! command -v luajit >/dev/null; then echo "  FAIL  luajit is not installed (brew install luajit)"; fails=$((fails + 1))
else
cat > "$TMP/drag.lua" <<'LUAEOF'
local function stub()
  return setmetatable({}, { __index = function() return stub() end, __call = function() return stub() end })
end
local mt = { __index = function() return stub() end }
hs = stub()
hs.execute = function() return "" end
require = function() return stub() end
local taps, tasks = {}, {}
local T = { leftMouseDown = "down", leftMouseUp = "up" }
hs.eventtap = setmetatable({
  event = setmetatable({ types = setmetatable(T, mt) }, mt),
  new = function(types, fn)
    if types[1] == T.leftMouseDown then taps[#taps + 1] = fn end
    return setmetatable({ start = function(self) return self end }, mt)
  end,
}, mt)
local screens = { { x = 0, y = 0, w = 1512, h = 982 }, { x = 1512, y = -200, w = 2560, h = 1440 } }
hs.screen = setmetatable({ allScreens = function()
  local out = {}
  for _, f in ipairs(screens) do out[#out + 1] = { fullFrame = function() return f end } end
  return out
end }, mt)
hs.task = { new = function(path, _, args) tasks[#tasks + 1] = path .. " " .. table.concat(args, " "); return stub() end }
local bars = {
  { kCGWindowOwnerName = "sketchybar", kCGWindowAlpha = 1, kCGWindowBounds = { X = 0, Y = 0, Width = 1512, Height = 32 } },
  { kCGWindowOwnerName = "sketchybar", kCGWindowAlpha = 1, kCGWindowBounds = { X = 1512, Y = -200, Width = 2560, Height = 32 } },
}
local menubar = { kCGWindowOwnerName = "Window Server", kCGWindowName = "Menubar", kCGWindowAlpha = 1,
  kCGWindowBounds = { X = 0, Y = 0, Width = 1512, Height = 24 } }
local hiddenMenubar = { kCGWindowOwnerName = "Window Server", kCGWindowAlpha = 0, kCGWindowBounds = { X = 0, Y = 0, Width = 1512, Height = 24 } }
local onScreen = bars
hs.window = setmetatable({ list = function() return onScreen end }, mt)
dofile(arg[1])
local function drag(x1, y1, x2, y2)
  for _, fn in ipairs(taps) do
    fn({ getType = function() return "down" end, location = function() return { x = x1, y = y1 } end })
    fn({ getType = function() return "up" end, location = function() return { x = x2, y = y2 } end })
  end
  local t = tasks[#tasks] or "nothing"; tasks = {}; return t
end
print("taps=" .. (#taps))
print("off=" .. drag(800, 10, 820, 200))
print("short=" .. drag(800, 10, 800, 60))
print("below=" .. drag(800, 100, 800, 400))
print("second=" .. drag(2000, -190, 2000, -100))
onScreen = { menubar, bars[1], bars[2] }
print("menu=" .. drag(30, 10, 30, 120))
onScreen = { hiddenMenubar, bars[1], bars[2] }
print("hiddenmenu=" .. drag(800, 10, 820, 200))
LUAEOF
out="$(luajit "$TMP/drag.lua" "$ROOT/hammerspoon/init.lua")"
check "init.lua watches mouse down and up" "taps=1" "$out"
check "a drag well below the bar removes the item it started on" "off=$HOME/.local/bin/omarchy-bar-remove 800 10" "$out"
check "a short pull removes nothing" "short=nothing" "$out"
check "a drag that starts below the bar removes nothing" "below=nothing" "$out"
check "the bar on a second screen counts from that screen's top" "second=$HOME/.local/bin/omarchy-bar-remove 2000 -190" "$out"
check "a press on the macOS menu bar (a menu pick) removes nothing" "menu=nothing" "$out"
check "the hidden macOS menu bar does not block a drag off SketchyBar" "hiddenmenu=$HOME/.local/bin/omarchy-bar-remove 800 10" "$out"
fi

echo "the bar catches up when the network returns:"
check "the weather item runs again on a reconnect" "--subscribe weather system_woke display_change wifi_change" "$rc"
check "the update badge runs again on a reconnect" "--subscribe updates system_woke display_change brew_upgraded wifi_change" "$rc"

NET="$TMP/net"
net_config() {
  local dir="$1" displays="$2"
  mkdir -p "$dir/plugins"
  printf 'export FG="0xfffffff0"\nexport ORANGE="0xffff6a3d"\n' > "$dir/colors.sh"
  { echo "$displays"
    sed -n '/^center_item()/,/^}/p' "$ROOT/sketchybar/plugins/displays.sh"; } > "$dir/plugins/displays.sh"
}
net_config "$NET" 'BUILTIN=1; OTHERS=1; DISPLAYS_OK=1'
net_config "$TMP/net-unread" 'BUILTIN=-; OTHERS=0; DISPLAYS_OK=0'
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/curl" <<'STUB'
[ "${CURL_OK:-0}" = 1 ] || exit 6
printf '%s' "${CURL_BODY:-}"
STUB
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/brew" <<'STUB'
[ "${BREW_OK:-0}" = 1 ] || exit 1
[ "$1 $2" = "outdated --quiet" ] && printf '%s' "${BREW_OUTDATED:-}"
STUB
chmod +x "$TMP/bin/curl" "$TMP/bin/brew"
plugin() { : > "$LOG"; CONFIG_DIR="${PLUGIN_CONFIG:-$NET}" NAME="$1" bash "$ROOT/sketchybar/plugins/$1.sh"; log; }

out="$(CURL_OK=0 plugin weather)"
check "weather, network down: hidden" "--set weather drawing=off" "$out"
out="$(CURL_OK=1 CURL_BODY='Sunny +12°C' plugin weather)"
check "weather, network back: drawn again with the reading" "--set weather drawing=on associated_display=1 drawing=on label=Sunny 12°C" "$out"
out="$(PLUGIN_CONFIG="$TMP/net-unread" CURL_OK=1 CURL_BODY='Sunny +12°C' plugin weather)"
check "weather, the screens cannot be read: drawn again anyway" "--set weather drawing=on label=Sunny 12°C" "$out"
out="$(CURL_OK=1 CURL_BODY='Unknown location; please try again.' plugin weather)"
check "weather, an answer with no reading: hidden" "--set weather drawing=off" "$out"
out="$(CURL_OK=0 plugin updates)"
check "updates, brew cannot read: failure badge, not hidden" '--set updates drawing=on icon=󰚰 icon.color=0xfffffff0 label=! label.color=0xfffffff0' "$out"
out="$(BREW_OK=1 BREW_OUTDATED=$'git\njq\nzsh\n' plugin updates)"
check "updates, network back: the count returns" '--set updates drawing=on associated_display=1 drawing=on icon=󰚰 icon.color=0xffff6a3d label=3' "$out"
out="$(BREW_OK=1 BREW_OUTDATED='' plugin updates)"
check "updates, nothing outdated: hidden" "--set updates drawing=off" "$out"
out="$(CURL_OK=0 plugin updates >/dev/null; BREW_OK=1 BREW_OUTDATED='' plugin updates)"
check_not "updates, a failed check clears on the next good one" "label=!" "$out"
check "updates, recovery shows hidden" "--set updates drawing=off" "$out"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
