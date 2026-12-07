#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
LUA_FILE="${HAMMERSPOON_LUA:-$ROOT/hammerspoon/init.lua}"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

LUA_BIN="$(command -v luajit || command -v lua || command -v lua5.4)" ||
  { echo "FAIL: luajit is not installed (brew install luajit)"; exit 1; }

BLOCK="$(sed -n '/^local FOCUS_MARK = /,/^end)$/p' "$LUA_FILE")"
[[ -n "$BLOCK" ]] || { echo "FAIL: no fullscreen Focus block in $LUA_FILE"; exit 1; }

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

drive() {
  local home="$T/$1"; shift
  mkdir -p "$home"
  printf '%s\n' "local steps = { ... }
local fullscreen, focus, aerospaceCode = 'false', '', 0
local calls = {}
local tick
local function shellQuote(s) return \"'\" .. tostring(s):gsub(\"'\", \"'\\\\''\") .. \"'\" end
local function withBrew(cmd) return cmd end
hs = {
  fs = { attributes = function(p) local f = io.open(p, 'r'); if f then f:close(); return {} end end },
  timer = { doEvery = function(_, fn) tick = fn; return {} end },
  task = { new = function(path, done, args) return { start = function()
    if path == '/usr/bin/shortcuts' then
      table.insert(calls, args[2])
      done(0, args[2] == 'Get Current Focus' and (focus ~= '' and focus .. '\n' or '') or '', '')
    elseif path == '/bin/bash' and args[2]:find('aerospace list%-windows %-%-workspace visible') then
      done(aerospaceCode, fullscreen, '')
    else
      error('unexpected task ' .. path)
    end
  end } end },
}
$BLOCK
for _, step in ipairs(steps) do
  local k, v = step:match('^(%w+)=(.*)$')
  if k == 'focus' then focus = v
  elseif k == 'aerospace' then aerospaceCode = tonumber(v)
  elseif step == 'tick' then tick()
  else fullscreen = step:gsub(',', '\n') end
end
print(table.concat(calls, ','))" > "$T/drive.lua"
  HOME="$home" "$LUA_BIN" "$T/drive.lua" "$@" 2>&1
}
mark() { [[ -e "$T/$1/.local/state/omarchy4mac/fullscreen-focus" ]] && echo held || echo none; }

echo "Focus off, then fullscreen on and off:"
check "entering reads the Focus, then turns Do Not Disturb on" \
  "Get Current Focus,Turn On Do Not Disturb" "$(drive a false tick false,true tick)"
check "the port records that it turned Do Not Disturb on" held "$(mark a)"
check "staying fullscreen runs nothing more" "" "$(drive a false,true tick tick)"
check "leaving turns Do Not Disturb off" "Turn Off Do Not Disturb" "$(drive a false,true tick false tick)"
check "the record is gone after leaving" none "$(mark a)"

echo "A Focus turned on by hand:"
check "entering only reads the Focus, leaving writes nothing" "Get Current Focus" \
  "$(drive b focus=Work false tick true tick tick false tick)"
check "nothing is recorded" none "$(mark b)"

echo "Leaving with no record:"
check "a start outside fullscreen with no record writes nothing" "" "$(drive c false tick tick)"

echo "A record left by a reload during fullscreen:"
mkdir -p "$T/d/.local/state/omarchy4mac"; : > "$T/d/.local/state/omarchy4mac/fullscreen-focus"
check "the next leave turns Do Not Disturb off" "Turn Off Do Not Disturb" "$(drive d false tick)"
check "and drops the record" none "$(mark d)"

echo "AeroSpace not answering:"
check "nothing runs" "" "$(drive e aerospace=1 true tick)"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
