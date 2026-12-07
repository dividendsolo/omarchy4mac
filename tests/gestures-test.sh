#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
LUA_FILE="${HAMMERSPOON_LUA:-$ROOT/hammerspoon/init.lua}"
BIN="$ROOT/bin/omarchy-gestures"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

LUA_BIN="$(command -v luajit || command -v lua || command -v lua5.4)" ||
  { echo "FAIL: luajit is not installed (brew install luajit)"; exit 1; }

TRACKER="$(sed -n '/^local function makeSwipeTracker(/,/^end$/p' "$LUA_FILE")"
ACTION="$(sed -n '/^local function gestureAction(/,/^end$/p' "$LUA_FILE")"
EVENT="$(sed -n '/^local function gestureEvent(/,/^end$/p' "$LUA_FILE")"
RUN="$(sed -n '/^local function runGesture(/,/^end$/p' "$LUA_FILE")"
ARMED="$(sed -n '/^local function gesturesArmed(/,/^end$/p' "$LUA_FILE")"

{
  cat <<'LUA'
local count = 0
local last = "-"
local function record(text)
  count = count + 1
  last = text
end
function sh(cmd) return function() record(cmd) end end
function toggleConsole(n) record("console " .. n) end
function showOmarchyMenu() record("menu") end

LUA
  printf '%s\n' "$TRACKER"
  printf '%s\n' "$ACTION"
  printf '%s\n' "local trackSwipe = makeSwipeTracker()"
  printf '%s\n' "$EVENT"
  printf '%s\n' "$ARMED"
  printf '%s\n' "$RUN"
  cat <<'LUA'

local function touches(phase, x, y, n, dx, dy)
  local out = {}
  for identity = 1, n do
    out[#out + 1] = { identity = identity, phase = phase,
      normalizedPosition = { x = x + dx, y = y + dy } }
  end
  return out
end

local function fire(label, n, x, y, dx, dy)
  gestureEvent(touches("began", x, y, n, 0, 0))
  local action = gestureEvent(touches("moved", x, y, n, dx, dy))
  local before = count
  if action then runGesture(action) end
  local out = count > before and last or "-"
  local after = count
  print(label .. "=" .. out)
  local repeatAction = gestureEvent(touches("moved", x, y, n, dx * 2, dy * 2))
  print(label .. "-repeat=" .. tostring(repeatAction == nil and count == after))
end

fire("three-left", 3, 0.7, 0.5, -0.3, 0)
fire("three-right", 3, 0.3, 0.5, 0.3, 0)
fire("three-up", 3, 0.5, 0.3, 0, 0.3)
fire("three-down", 3, 0.5, 0.7, 0, -0.3)
fire("four-left", 4, 0.7, 0.5, -0.3, 0)
fire("four-right", 4, 0.3, 0.5, 0.3, 0)
fire("four-down", 4, 0.5, 0.7, 0, -0.3)
fire("four-up", 4, 0.5, 0.3, 0, 0.3)
fire("small", 3, 0.5, 0.5, 0.05, 0.05)
os.remove(os.getenv("HOME") .. "/.local/state/omarchy4mac/gestures")
fire("unarmed", 3, 0.7, 0.5, -0.3, 0)
LUA
} >"$TMP/gestures.lua"

mkdir -p "$TMP/armed/.local/state/omarchy4mac"
: >"$TMP/armed/.local/state/omarchy4mac/gestures"
OUT="$(HOME="$TMP/armed" XDG_STATE_HOME="$TMP/elsewhere" "$LUA_BIN" "$TMP/gestures.lua" 2>&1)"
value() { printf '%s\n' "$OUT" | sed -n "s/^$1=//p"; }

echo "the gesture handler (hammerspoon/init.lua):"
check "3 fingers left: previous workspace" "aerospace workspace --wrap-around prev" "$(value three-left)"
check "3 fingers right: next workspace" "aerospace workspace --wrap-around next" "$(value three-right)"
check "3 fingers up: the console" "console 1" "$(value three-up)"
check "3 fingers down: the menu" "menu" "$(value three-down)"
check "4 fingers left: window to the previous workspace" \
  "aerospace move-node-to-workspace --wrap-around prev" "$(value four-left)"
check "4 fingers right: window to the next workspace" \
  "aerospace move-node-to-workspace --wrap-around next" "$(value four-right)"
check "4 fingers down: fullscreen" "aerospace fullscreen" "$(value four-down)"
check "4 fingers up: nothing" "-" "$(value four-up)"
check "a short move fires nothing" "-" "$(value small)"
check "a swipe does nothing while macOS owns the swipes" "-" "$(value unarmed)"
check "one action per swipe" true "$(value three-left-repeat)"
check "the tap watches gesture events" 1 \
  "$(grep -c 'GestureTap = hs.eventtap.new({ hs.eventtap.event.types.gesture }' "$LUA_FILE")"

mkdir -p "$TMP/fake" "$TMP/values"
{
  printf '#!/bin/bash\n'
  cat <<'SH'
echo "$*" >>"$FAKE/log"
if [[ "$1" == read ]]; then cat "$FAKE/values/$3" 2>/dev/null; fi
SH
} >"$TMP/fake/defaults"
chmod +x "$TMP/fake/defaults"
export FAKE="$TMP" DEFAULTS="$TMP/fake/defaults" HOME="$TMP/home" XDG_STATE_HOME="$TMP/xdg"
STATE="$TMP/home/.local/state/omarchy4mac/gestures"
KEYS="TrackpadThreeFingerHorizSwipeGesture TrackpadThreeFingerVertSwipeGesture TrackpadFourFingerHorizSwipeGesture TrackpadFourFingerVertSwipeGesture"

for key in $KEYS; do echo 2 >"$TMP/values/$key"; done

writes() { grep '^write ' "$TMP/log" 2>/dev/null | sed 's/^write //' | tr '\n' ';'; }
runs() { : >"$TMP/log"; "$BIN" "$@" >"$TMP/out" 2>&1; echo $?; }
says() { : >"$TMP/log"; "$BIN" "$@" 2>&1; }

echo "omarchy-gestures (stubbed defaults):"
check "on exits clean" 0 "$(runs on)"
check "on takes the first key off macOS" \
  "com.apple.AppleMultitouchTrackpad TrackpadThreeFingerHorizSwipeGesture -int 0;" \
  "$(writes | cut -d';' -f1 | sed 's/$/;/')"
check "on writes all four keys" 4 "$(grep -c ' -int 0$' "$TMP/log")"
check "on keeps the Mac's values" 4 "$(grep -c ' 2$' "$STATE")"
check "status says AeroSpace" "AeroSpace" "$(says status)"
check "on ignores XDG_STATE_HOME, as Hammerspoon and uninstall do" absent \
  "$([[ -e $TMP/xdg ]] && echo present || echo absent)"

for key in $KEYS; do echo 9 >"$TMP/values/$key"; done
runs on >/dev/null
check "a second on keeps the first snapshot" 4 "$(grep -c ' 2$' "$STATE")"

check "off exits clean" 0 "$(runs off)"
check "off puts the saved values back" 4 "$(grep -c ' -int 2$' "$TMP/log")"
check "off forgets the snapshot" absent \
  "$([[ -f $STATE ]] && echo present || echo absent)"
check "status says macOS" "macOS" "$(says status)"
runs off >/dev/null
check "off again changes nothing" "" "$(writes)"

echo 2 >"$TMP/values/TrackpadFourFingerVertSwipeGesture"
rm -f "$TMP/values/TrackpadThreeFingerHorizSwipeGesture"
runs on >/dev/null
check "a key with no value is saved as absent" 1 "$(grep -c 'TrackpadThreeFingerHorizSwipeGesture -$' "$STATE")"
runs off >/dev/null
check "off deletes a key that had no value" 1 "$(grep -c '^delete com.apple.AppleMultitouchTrackpad TrackpadThreeFingerHorizSwipeGesture$' "$TMP/log")"

mkdir -p "$(dirname "$STATE")"
printf 'TrackpadBogusKey 2\n' >"$STATE"
runs off >/dev/null
check "off ignores a key it never saved" 0 "$(grep -c 'TrackpadBogusKey' "$TMP/log")"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
