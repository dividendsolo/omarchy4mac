#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
USAGE="$HERE/../bin/omarchy-agent-usage"
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/repo/sketchybar" "$TMP/repo/bin"
printf 'export ACCENT="0xff00ff00"\nexport FG="0xffffffff"\n' > "$TMP/repo/sketchybar/colors.sh"
mkdir -p "$TMP/repo/sketchybar/plugins"
echo 'BUILTIN=-; OTHERS=1; DISPLAYS_OK=1' > "$TMP/repo/sketchybar/plugins/displays.sh"
ln -s "$USAGE" "$TMP/repo/bin/omarchy-agent-usage"
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/sketchybar" <<'STUB'
echo "$*" >> "$AGENTS_TEST_LOG"
STUB
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/security" <<'STUB'
[ -n "${CLAUDE_TEST_TOKEN:-}" ] || exit 44
echo "{\"claudeAiOauth\": {\"accessToken\": \"$CLAUDE_TEST_TOKEN\"}}"
STUB
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/codex" <<'STUB'
while read -r line; do
  case "$line" in
    *'"id": 1,'*) echo '{"method": "note", "params": {}}'; echo '{"id": 1, "result": {}}' ;;
    *'"id": 2,'*) echo "{\"id\": 2, \"result\": $CODEX_TEST_LIMITS}"; exit 0 ;;
  esac
done
STUB
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"

check() {
  if [[ "$3" =~ $2 ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected /$2/, got '$3')"; fails=$((fails + 1)); fi
}

fresh_home() { rm -rf "$TMP/home"; mkdir -p "$TMP/home"; export HOME="$TMP/home"; unset CODEX_HOME GROK_HOME CLAUDE_TEST_TOKEN; }

plugin() {
  : > "$TMP/log"
  AGENTS_TEST_LOG="$TMP/log" CONFIG_DIR="$TMP/repo/sketchybar" NAME="agents.$1" \
    bash "$HERE/../sketchybar/plugins/agents.sh"
  cat "$TMP/log"
}

inproc() {
  python3 - "$USAGE" "$1" "$2" <<'PY'
import importlib.machinery, importlib.util, io, json, sys, urllib.error
sys.dont_write_bytecode = True
path, provider, answers = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
loader = importlib.machinery.SourceFileLoader("usage", path)
module = importlib.util.module_from_spec(importlib.util.spec_from_loader("usage", loader))
loader.exec_module(module)
def urlopen(request, timeout=None):
  for part, answer in answers.items():
    if part in request.full_url:
      if isinstance(answer, int):
        raise urllib.error.HTTPError(request.full_url, answer, "no", {}, None)
      return io.BytesIO(json.dumps(answer).encode())
  raise urllib.error.URLError("offline")
module.urllib.request.urlopen = urlopen
sys.argv = ["omarchy-agent-usage", provider]
try:
  module.main()
except SystemExit as stop:
  print("exit %s" % stop.code)
PY
}

iso() { python3 -c "import datetime as d,sys; print((d.datetime.now(d.timezone.utc)+d.timedelta(hours=float(sys.argv[1]))).isoformat())" "$1"; }
epoch() { python3 -c "import time,sys; print(int(time.time()+float(sys.argv[1])*3600))" "$1"; }
TIME='[0-9]{1,2}:[0-9]{2}[ap]m|[A-Z][a-z]{2}'

echo "no login: every provider hidden"
fresh_home
for p in claude codex grok; do
  check "$p collector exits 1" '^$' "$("$USAGE" "$p"; [ $? -eq 1 ] || echo "exit not 1")"
  check "$p item hidden" "^--set agents.$p drawing=off --set agents_notch.$p drawing=off$" "$(plugin "$p")"
done
mkdir -p "$HOME/.codex"; echo '{"auth_mode": "apikey", "OPENAI_API_KEY": "sk-test"}' > "$HOME/.codex/auth.json"
check "codex API key login (no plan limits) hidden" "^--set agents.codex drawing=off --set agents_notch.codex drawing=off$" "$(plugin codex)"
mkdir -p "$HOME/.grok"; echo "{\"x\": {\"key\": \"k\", \"expires_at\": \"$(iso -800)\", \"refresh_token\": \"r\"}}" > "$HOME/.grok/auth.json"
check "grok sign-in past its 30 days hidden" "^exit 1$" "$(inproc grok '{}')"

echo "claude"
fresh_home; export CLAUDE_TEST_TOKEN=t
answer="{\"oauth/usage\": {\"five_hour\": {\"utilization\": 42, \"resets_at\": \"$(iso 2)\"}, \"seven_day\": {\"utilization\": 18, \"resets_at\": \"$(iso 72)\"}}}"
check "5h and 7d meters with reset times" "^5h ▰▰▱▱▱ 42% ($TIME) · 7d ▰▱▱▱▱ 18% ($TIME)$" "$(inproc claude "$answer")"
check "offline: the cached answer stands" "^5h ▰▰▱▱▱ 42% ($TIME) · 7d" "$(python3 -c '
import json,sys,time; p=sys.argv[1]; d=json.load(open(p)); d["checkedAt"]=0; json.dump(d,open(p,"w"))' "$HOME/.cache/omarchy/agent-usage/claude-limits.json"; inproc claude '{}')"
answer="{\"oauth/usage\": {\"five_hour\": {\"utilization\": 90, \"resets_at\": \"$(iso -1)\"}}}"
check "an ended window shows 0% and no time" "^5h ▱▱▱▱▱ 0%$" "$(rm -rf "$HOME/.cache"; inproc claude "$answer")"
check "logged out after an answer: hidden, cache ignored" "^exit 1$" "$(unset CLAUDE_TEST_TOKEN; inproc claude '{}')"

echo "codex"
fresh_home; mkdir -p "$HOME/.codex"; echo '{"tokens": {"access_token": "a"}}' > "$HOME/.codex/auth.json"
export CODEX_TEST_LIMITS="{\"rateLimits\": {\"primary\": {\"usedPercent\": 42, \"windowDurationMins\": 300, \"resetsAt\": $(epoch 2)}, \"secondary\": {\"usedPercent\": 18, \"windowDurationMins\": 10080, \"resetsAt\": $(epoch 72)}}}"
check "5h and 7d meters with reset times, from the app-server" "^5h ▰▰▱▱▱ 42% ($TIME) · 7d ▰▱▱▱▱ 18% ($TIME)$" "$("$USAGE" codex)"
check "item shows them" "drawing=on associated_display=1 icon.color=0xff00ff00 label=5h ▰▰▱▱▱ 42%" "$(plugin codex)"
rm -rf "$HOME/.cache"
export CODEX_TEST_LIMITS="{\"rateLimitsByLimitId\": {\"codex\": {\"individualLimit\": {\"limit\": 200, \"used\": 150, \"resetsAt\": $(epoch 100)}}}}"
check "a Business spend cap alone" "^\\$ ▰▰▰▰▱ 75% ($TIME)$" "$("$USAGE" codex)"

echo "grok"
fresh_home; mkdir -p "$HOME/.grok"; echo "{\"https://x.ai\": {\"key\": \"k\", \"expires_at\": \"$(iso 5)\"}}" > "$HOME/.grok/auth.json"
answer="{\"format=credits\": {\"config\": {\"creditUsagePercent\": 60, \"currentPeriod\": {\"type\": \"BILLING_PERIOD_TYPE_WEEKLY\", \"end\": \"$(iso 50)\"}}}}"
check "weekly credits meter with reset time" "^7d ▰▰▰▱▱ 60% ($TIME)$" "$(inproc grok "$answer")"
rm -rf "$HOME/.cache"
answer="{\"format=credits\": {\"config\": {\"currentPeriod\": {\"type\": \"BILLING_PERIOD_TYPE_WEEKLY\", \"end\": \"$(iso 50)\"}}}}"
check "a fresh week (no percentage) reads 0%" "^7d ▱▱▱▱▱ 0% ($TIME)$" "$(inproc grok "$answer")"
rm -rf "$HOME/.cache"
answer="{\"format=credits\": {\"config\": {\"isUnifiedBillingUser\": true, \"currentPeriod\": {\"end\": \"$(iso 50)\"}}}, \"v1/billing\": {\"config\": {\"monthlyLimit\": {\"val\": 10}, \"used\": {\"val\": 10}, \"billingPeriodEnd\": \"$(iso 300)\"}}}"
check "unified billing: the monthly quota" "^mo ▰▰▰▰▰ 100% ($TIME)$" "$(inproc grok "$answer")"

rm -rf "$HOME/.cache"
check "a refused sign-in is hidden" "^exit 1$" "$(inproc grok '{"format=credits": 401}')"

echo "the panel's list build (bin/omarchy-agents):"
same() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}
PANEL="$TMP/panel"; TOOLS="$TMP/tools"
mkdir -p "$PANEL/bin" "$TOOLS"
ln -s "$HERE/../lib" "$PANEL/lib"
ln "$HERE/../bin/omarchy-agents" "$PANEL/bin/omarchy-agents"
ln "$HERE/../bin/omarchy-ollama" "$PANEL/bin/omarchy-ollama"
printf '#!/bin/bash\necho 17179869184\n' > "$TOOLS/sysctl"
printf 'qwen3:8b	Qwen3 8B	5.2\n' > "$TMP/models.tsv"
{ printf '#!/bin/bash\n'; cat; } > "$PANEL/bin/omarchy-default-agent" <<'STUB'
printf 'claude	Claude Code\ncodex	Codex\nopenclaw	OpenClaw\n'
STUB
{ printf '#!/bin/bash\n'; cat; } > "$PANEL/bin/omarchy-agent-usage" <<'STUB'
case "$1" in
  claude) echo "5h ▰▰▱▱▱ 42% 3:10pm · 7d ▰▱▱▱▱ 18% Thu" ;;
  *) exit 1 ;;
esac
STUB
chmod +x "$PANEL/bin/omarchy-default-agent" "$PANEL/bin/omarchy-agent-usage" "$TOOLS/sysctl"
panel() { env -i HOME="$HOME" PATH="$TOOLS:/usr/bin:/bin" HOMEBREW_PREFIX="$TMP/brew" OMARCHY_MODEL_LIST="$TMP/models.tsv" "$PANEL/bin/omarchy-agents"; }

fresh_home
for agent in claude codex openclaw; do printf '#!/bin/bash\n' > "$TOOLS/$agent"; done
chmod +x "$TOOLS/claude" "$TOOLS/codex" "$TOOLS/openclaw"
same "each installed agent, each with its usage, then the local models" \
  $'claude	Claude Code	5h ▰▰▱▱▱ 42% 3:10pm · 7d ▰▱▱▱▱ 18% Thu\ncodex	Codex	not signed in\nopenclaw	OpenClaw	no limits seen\nollama:qwen3:8b	Qwen3 8B	5.2 GB · recommended' "$(panel)"
rm -f "$TOOLS/openclaw"
same "an agent that is not installed is left out" \
  $'claude	Claude Code	5h ▰▰▱▱▱ 42% 3:10pm · 7d ▰▱▱▱▱ 18% Thu\ncodex	Codex	not signed in\nollama:qwen3:8b	Qwen3 8B	5.2 GB · recommended' "$(panel)"
rm -f "$TOOLS/claude" "$TOOLS/codex"
same "no agent installed leaves the local models" \
  $'ollama:qwen3:8b	Qwen3 8B	5.2 GB · recommended' "$(panel)"

echo "the launcher (bin/omarchy-agent):"
LAUNCH="$TMP/launch"
mkdir -p "$LAUNCH/bin" "$TMP/home/code"
ln -s "$HERE/../lib" "$LAUNCH/lib"
ln "$HERE/../bin/omarchy-agent" "$LAUNCH/bin/omarchy-agent"
{ printf '#!/bin/bash\n'; cat; } > "$LAUNCH/bin/omarchy-default-agent" <<'STUB'
case "${1:-}" in
  --list) printf 'claude\tClaude Code\ngrok\tGrok\n' ;;
  *) echo claude ;;
esac
STUB
{ printf '#!/bin/bash\n'; cat; } > "$LAUNCH/bin/zsh" <<'STUB'
echo "$*" >> "$LAUNCH_LOG"
STUB
chmod +x "$LAUNCH/bin/"*
launch() { env -i HOME="$HOME" PATH="$LAUNCH/bin:/usr/bin:/bin" LAUNCH_LOG="$TMP/launch.log" "$LAUNCH/bin/omarchy-agent" "$@"; }
fresh_home; mkdir -p "$HOME/code"
: > "$TMP/launch.log"
launch grok
same "opens the agent that was picked" "-lic exec grok" "$(cat "$TMP/launch.log")"
: > "$TMP/launch.log"
launch
same "with no argument, opens the default agent" "-lic exec claude" "$(cat "$TMP/launch.log")"
: > "$TMP/launch.log"
launch 'grok; touch /tmp/omarchy-agents-pwned' >/dev/null 2>&1
check "an agent name it does not know is refused" '^$' "$(cat "$TMP/launch.log")"
same "and nothing was run" 1 "$(test -e /tmp/omarchy-agents-pwned && echo 0 || echo 1)"

command -v luajit >/dev/null || { echo "  FAIL  luajit is not installed (brew install luajit)"; exit 1; }
LUA="${HAMMERSPOON_LUA:-$HERE/../hammerspoon/init.lua}"
LUA_HOME="$TMP/lua"
mkdir -p "$LUA_HOME/.config/sketchybar" "$LUA_HOME/code/omarchy4mac/bin"
printf 'export BG="0xff101010"\nexport FG="0xffdddddd"\nexport ACCENT="0xffabcdef"\nexport COMMENT="0xff777777"\n' \
  > "$LUA_HOME/.config/sketchybar/colors.sh"
{ printf '#!/bin/bash\n'; cat; } > "$LUA_HOME/code/omarchy4mac/bin/omarchy-agents" <<'STUB'
printf 'claude\tClaude Code\t5h ▰▰▱▱▱ 42%% 3:10pm\n'
printf 'grok\tGrok\tno limits seen\n'
STUB
chmod +x "$LUA_HOME/code/omarchy4mac/bin/omarchy-agents"

echo "the panel chooser:"
HOME="$LUA_HOME" luajit - "$LUA" <<'LUAEOF' || fails=$((fails + 1))
local fails = 0
local function check(desc, ok, detail)
  if ok then print("  ok    " .. desc)
  else print("  FAIL  " .. desc .. (detail and (" (" .. tostring(detail) .. ")") or "")); fails = fails + 1 end
end

local ran, choosers, notices, binds = {}, {}, {}, {}
local function stub()
  return setmetatable({}, { __index = function() return stub() end, __call = function() return stub() end })
end
hs = stub()
require = function() return stub() end
hs.execute = function(cmd) ran[#ran + 1] = cmd; return "" end
hs.task = { new = function(path, cb, args)
  if cb and path:find("omarchy%-agents$") then
    local handle = io.popen(path)
    local output = handle:read("*a")
    handle:close()
    cb(0, output, "")
    return stub()
  end
  if args then ran[#ran + 1] = args[#args] end
  return stub()
end }
hs.chooser = { new = function(cb)
  local c = { cb = cb, shown = {} }
  function c:choices(list) self.shown = list end
  function c:fgColor(color) self.fg = color end
  function c:subTextColor(color) self.sub = color end
  function c:bgDark(dark) self.dark = dark end
  function c:placeholderText(text) self.text = text end
  function c:isVisible() return false end
  choosers[#choosers + 1] = c
  return setmetatable(c, { __index = function() return function() end end })
end }
hs.notify = { new = function(opts)
  return { send = function() notices[#notices + 1] = opts.informativeText end }
end }
hs.hotkey = {
  bind = function(mods, key, fn)
    table.sort(mods)
    binds[table.concat(mods, "+") .. "+" .. key] = fn
    return stub()
  end,
  new = function() return { enable = function() end, delete = function() end } end,
}
dofile(arg[1])

local function press(chord)
  local fn = binds[chord]
  if fn then return fn() end
end

press("cmd+ctrl+x")
local c = choosers[#choosers]
check("⌘⌃X opens the agents panel", c ~= nil and c.text == "Launch an agent…", c and c.text)
local names, usage = {}, {}
for _, row in ipairs(c.shown or {}) do
  names[#names + 1] = row.text
  usage[row.text] = row.subText
end
check("the panel lists the installed agents in order", table.concat(names, ", ") == "Claude Code, Grok", table.concat(names, ", "))
check("a row carries that agent's usage", usage["Claude Code"] == "5h ▰▰▱▱▱ 42% 3:10pm", usage["Claude Code"])
check("an agent with no limits says so", usage["Grok"] == "no limits seen", usage["Grok"])
check("the panel draws in the theme colours", c.fg and c.fg.hex == "#abcdef" and c.sub and c.sub.hex == "#dddddd",
  c.fg and c.fg.hex)
check("a dark theme gets the dark panel", c.dark == true, tostring(c.dark))

c.cb(c.shown[2])
local launched = ran[#ran]
check("picking a row opens that agent",
  launched ~= nil and launched:find("omarchy-agent", 1, true) ~= nil and launched:find("'grok'", 1, true) ~= nil, launched)

local empty = io.open(os.getenv("HOME") .. "/code/omarchy4mac/bin/omarchy-agents", "w")
empty:write("#!/bin/bash\nexit 0\n"); empty:close()
press("cmd+ctrl+x")
local opened = 0
for _ in pairs(choosers) do opened = opened + 1 end
check("no agent installed: a note, no panel",
  opened == 1 and notices[1] == "No coding agent is installed here.", notices[1])

if fails > 0 then print(fails .. " failed"); os.exit(1) end
LUAEOF

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
