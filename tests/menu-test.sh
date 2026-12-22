#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
LUA="${HAMMERSPOON_LUA:-$HERE/../hammerspoon/init.lua}"
command -v luajit >/dev/null || { echo "  FAIL  luajit is not installed (brew install luajit)"; exit 1; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/.config/theme-switcher/cache/tokyo-night"
mkdir -p "$TMP/.hammerspoon" "$TMP/.config/sketchybar"
CLONE="$TMP/code/omarchy4mac"
mkdir -p "$CLONE/bin"
printf '#!/bin/bash\nprintf "Amazon Music\\t9.4.1\\t/Applications/Amazon Music.app\\nYoutube\\t23.1\\t/Applications/YouTube.app\\nZed\\t0.150.0\\t/Applications/Zed.app\\n"\n' > "$CLONE/bin/omarchy-apps"
chmod +x "$CLONE/bin/omarchy-apps"
printf '#!/usr/bin/env bash\nexport BG="0xff101010"\nexport FG="0xffabcdef"\nexport ACCENT="0xff123456"\n' > "$TMP/.config/sketchybar/colors.sh"
printf '#!/bin/bash\ncase "$1" in timezones) printf "America/New_York\\nAsia/Tokyo\\n" ;; esac\n' > "$CLONE/bin/omarchy-region"
chmod +x "$CLONE/bin/omarchy-region"
printf '#!/bin/bash\ncase "$1" in --list) printf "com.apple.TextEdit\\tTextEdit\\ncom.microsoft.VSCode\\tVisual Studio Code\\tcurrent\\n" ;; esac\n' > "$CLONE/bin/omarchy-editor"
chmod +x "$CLONE/bin/omarchy-editor"
mkdir -p "$TMP/.local/bin"
printf '#!/bin/bash\ncase "$1" in\n  list) printf "Arcade\\nOriginal\\nPapercraft\\n" ;;\n  current) printf "Papercraft\\n" ;;\n  set) printf "%%s\\n" "$2" ;;\nesac\n' > "$TMP/.local/bin/omarchy-icons"
chmod +x "$TMP/.local/bin/omarchy-icons"

BREW_PATH="$(sed -n 's/^local BREW_PATH = "\(.*\)"$/\1/p' "$LUA")"
HOME="$TMP" CLONE="$CLONE" BREW="export PATH=$BREW_PATH:\$PATH; " luajit - "$LUA" <<'LUAEOF'
local fails = 0
local function check(desc, ok, detail)
  if ok then print("  ok    " .. desc)
  else print("  FAIL  " .. desc .. (detail and (" (" .. detail .. ")") or "")); fails = fails + 1 end
end

local ran, choosers = {}, {}
local BREW = os.getenv("BREW")
local function stub()
  return setmetatable({}, { __index = function() return stub() end, __call = function() return stub() end })
end
hs = stub()
require = function() return stub() end
local SAVED = { transparency = "glassy", corners = "sharp" }
local ghAuthToken = 1
local REGION_SAVED = { measurement = "metric", weekday = "monday", date = "iso", timezone = "America/New_York" }
local DEVICE_SAVED = "fnkeys"
hs.execute = function(cmd)
  if cmd:find("readlink ") then return os.getenv("CLONE") .. "/hammerspoon/init.lua\n" end
  if cmd:find("omarchy%-apps") then
    appsCommand = cmd
    local shell = io.popen(cmd .. " 2>/dev/null"); local out = shell:read("*a"); shell:close(); return out
  end
  local what = cmd:match("omarchy%-appearance (%a+)$")
  if what then return (SAVED[what] or "") .. "\n" end
  if cmd:find("gh auth token --hostname github.com", 1, true) then return ghAuthToken == 0 and "signed-in\n" or "" end
  if cmd:find("uname %-n") then return "studio\n" end
  if cmd:match("omarchy%-icons list$") or cmd:match("omarchy%-icons current$") then
    local shell = io.popen(cmd .. " 2>/dev/null"); local out = shell:read("*a"); shell:close(); return out
  end
  local asked = cmd:match("omarchy%-region%s+(.+)$")
  if asked and not asked:find(" ") then return (REGION_SAVED[asked] or "") .. "\n" end
  if cmd:find("omarchy%-device keyboard toprow$") then return DEVICE_SAVED .. "\n" end
  ran[#ran + 1] = cmd; return ""
end
local tasks = {}
hs.task = { new = function(path, _, args)
  ran[#ran + 1] = args[#args]; tasks[#tasks + 1] = { path = path, args = args }
  return stub()
end }
hs.chooser = { new = function(cb)
  local c = { cb = cb, shown = {} }
  function c:choices(list) self.shown = list end
  function c:fgColor(v) self.fg = v end
  function c:subTextColor(v) self.sub = v end
  function c:queryChangedCallback(f) self.query = f end
  function c:placeholderText(p) self.placeholder = p end
  function c:rows(n) self.nrows = n end
  function c:isVisible() return self.open == true end
  function c:hide() self.open = false; self.hidden = true end
  choosers[#choosers + 1] = c
  return setmetatable(c, { __index = function() return function() end end })
end }
local styled = {}
hs.styledtext = { new = function(s, attrs) styled[s] = attrs; return s end }
local hotkeys = {}
hs.hotkey = {
  bind = function(mods, key, fn) hotkeys[table.concat(mods, "+") .. "+" .. key] = fn end,
  new = function() return { enable = function() end, delete = function() end } end,
}
local reloads = 0
hs.reload = function() reloads = reloads + 1 end
dofile(arg[1])

local function texts(rows)
  local t = {}
  for _, r in ipairs(rows) do if not r.back then t[#t + 1] = r.text end end
  return table.concat(t, ", ")
end
local function pick(c, row)
  local nRan, nChoosers = (#ran), (#choosers)
  c.cb(row)
  if (#choosers) > nChoosers then return "chooser:" .. (choosers[#choosers].placeholder or "") end
  return "ran:" .. (ran[nRan + 1] or "nothing")
end

omarchyMenu()
local root = choosers[#choosers]
local rootText = texts(root.shown)
check("root shows Appearance", (", " .. rootText .. ","):find(", Appearance,", 1, true) ~= nil, rootText)
check("root has no Style", (", " .. rootText .. ","):find(", Style,", 1, true) == nil, rootText)

local EXPECT = {
  { "Theme",            "chooser:Pick a theme…" },
  { "Icons",            "chooser:Appearance › Icons › ", {
      { "Arcade",         "omarchy-icons set 'Arcade'" },
      { "Original",       "omarchy-icons set 'Original'" },
      { "Papercraft",     "omarchy-icons set 'Papercraft'" } } },
{ "Background",       "ran:" .. BREW .. "~/.local/bin/omarchy-cycle-wallpaper" },
  { "Font",             "com.mitchellh.ghostty/config" },
  { "Menu Bar",         "chooser:Appearance › Menu Bar › ", {
      { "Hide or Show",   "sketchybar --bar hidden=toggle" },
      { "Config",         "sketchybar/sketchybarrc" },
      { "macOS Menu Bar", "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension" } } },
  { "Windows",          "chooser:Appearance › Windows › ", {
      { "Gaps",           "aerospace/aerospace.toml" },
      { "Borders",        "borders/bordersrc" } } },
  { "Window Transparency", "chooser:Appearance › Window Transparency › ", {
      { "Opaque Windows",      "omarchy-appearance transparency opaque" },
      { "Transparent Windows", "omarchy-appearance transparency transparent" },
      { "Glassy Windows",      "omarchy-appearance transparency glassy" } } },
  { "Window Corners",   "chooser:Appearance › Window Corners › ", {
      { "Theme Corners",       "omarchy-appearance corners theme" },
      { "Sharp Corners",       "omarchy-appearance corners sharp" },
      { "Rounded Corners",     "omarchy-appearance corners rounded" } } },
  { "Branding",         "chooser:Appearance › Branding › ", {
      { "Screensaver",    "branding/screensaver.txt" },
      { "About",          "fastfetch" } } },
  { "Dock",             "x-apple.systempreferences:com.apple.Desktop-Settings.extension" },
  { "Workspace Layout", "chooser:Appearance › Workspace Layout › ", {
      { "Tiles / Accordion", "aerospace layout accordion tiles" },
      { "Split Direction",   "aerospace layout tiles horizontal vertical" },
      { "Float / Tile",      "aerospace layout floating tiling" } } },
  { "Animations",       "chooser:Appearance › Animations › ", {
      { "Theme Intros",   "omarchy-toggle-intros" },
      { "Reduce Motion",  "x-apple.systempreferences:com.apple.Accessibility-Settings.extension" } } },
  { "Unlock",           "x-apple.systempreferences:com.apple.Lock-Screen-Settings.extension" },
  { "Light / Dark",     "x-apple.systempreferences:com.apple.Appearance-Settings.extension" },
  { "Random Theme",     "theme random" },
  { "Sync Themes",      "theme --sync" },
}

local function walk(items, path)
  local names = {}
  for _, e in ipairs(items) do names[#names + 1] = e[1] end
  omarchyMenu(path[1])
  local c = choosers[#choosers]
  for i = 2, (#path) do
    for _, r in ipairs(c.shown) do if r.text == path[i] then pick(c, r); break end end
    c = choosers[#choosers]
  end
  local where = table.concat(path, " › ")
  check(where .. " lists " .. table.concat(names, ", "), texts(c.shown) == table.concat(names, ", "), texts(c.shown))
  for _, e in ipairs(items) do
    local row
    for _, r in ipairs(c.shown) do if r.text == e[1] then row = r end end
    if row then
      local did = pick(c, row)
      check(where .. " › " .. e[1] .. " opens " .. e[2], did:find(e[2], 1, true) ~= nil, did)
      if e[3] then
        local sub = { unpack(path) }; sub[#sub + 1] = e[1]
        walk(e[3], sub)
      end
    end
  end
end
walk(EXPECT, { "Appearance" })

local function searchAll(items, path)
  for _, e in ipairs(items) do
    local here = path .. " › " .. e[1]
    if e[3] then searchAll(e[3], here) else
      omarchyMenu()
      local c = choosers[#choosers]
      c.query(e[1]:lower())
      local hit
      for _, r in ipairs(c.shown) do if r.subText == here then hit = r end end
      check("search '" .. e[1]:lower() .. "' finds " .. here, hit ~= nil)
      if hit then
        local did = pick(c, hit)
        check("search hit " .. here .. " opens " .. e[2], did:find(e[2], 1, true) ~= nil, did)
      end
    end
  end
end
searchAll(EXPECT, "Appearance")

local function marks(path)
  omarchyMenu(path[1])
  local c = choosers[#choosers]
  for _, r in ipairs(c.shown) do if r.text == path[2] then pick(c, r); break end end
  local m = {}
  for _, r in ipairs(choosers[#choosers].shown) do
    if not r.back and r.subText:sub(1, (#"✓ ")) == "✓ " then m[#m + 1] = r.text end
  end
  return table.concat(m, ", ")
end
local tm = marks({ "Appearance", "Window Transparency" })
check("Window Transparency checks only the saved Glassy Windows", tm == "Glassy Windows", tm)
local cm = marks({ "Appearance", "Window Corners" })
check("Window Corners checks only the saved Sharp Corners", cm == "Sharp Corners", cm)

local function row(c, name)
  for _, r in ipairs(c.shown) do if r.text == name then return r end end
end
local function descend(path)
  omarchyMenu(path[1])
  local c = choosers[#choosers]
  for i = 2, (#path) do
    for _, r in ipairs(c.shown) do if r.text == path[i] then pick(c, r); break end end
    c = choosers[#choosers]
  end
  return c
end
local function marked(path)
  local names = {}
  for _, r in ipairs(descend(path).shown) do
    if not r.back and r.subText:sub(1, (#"\226\156\147 ")) == "\226\156\147 " then names[#names + 1] = r.text end
  end
  return table.concat(names, ", ")
end
omarchyMenu("Setup")
local setup = choosers[#choosers]
local regionRow = row(setup, "Region")
check("Setup lists Region", regionRow ~= nil, texts(setup.shown))
local atRegion = pick(setup, regionRow)
check("Setup > Region opens its own level", atRegion == "chooser:Setup \226\128\186 Region \226\128\186 ", atRegion)
local region = choosers[#choosers]
check("Region lists its five rows",
  texts(region.shown) == "Language & Region, Timezone, Measurement, First Day of Week, Date Format", texts(region.shown))
check("Region names the current timezone", row(region, "Timezone").subText == "America/New_York", row(region, "Timezone").subText)
local pane = pick(region, row(region, "Language & Region"))
check("Language & Region opens the macOS pane",
  pane:find("x-apple.systempreferences:com.apple.Localization-Settings.extension", 1, true) ~= nil, pane)
local opened = pick(region, row(region, "Timezone"))
check("Timezone opens a chooser", opened == "chooser:Timezone\226\128\166", opened)
local tz = choosers[#choosers]
check("the timezone chooser lists the zones", texts(tz.shown) == "America/New_York, Asia/Tokyo", texts(tz.shown))
check("the timezone chooser marks the current zone", row(tz, "America/New_York").subText == "\226\151\143 current", row(tz, "America/New_York").subText)
tz.cb({ zone = "Asia/Tokyo" })
local t = tasks[#tasks]
check("the timezone chooser runs in a login shell", t.path == "/bin/bash" and t.args[1] == "-lc", t.path .. " " .. tostring(t.args[1]))
check("the timezone chooser keeps the zone out of the script",
  t.args[2] == BREW .. os.getenv("HOME") .. '/code/omarchy4mac/bin/omarchy-region timezone "$1"', tostring(t.args[2]))
check("the timezone chooser passes the zone as one argument",
  (#t.args) == 4 and t.args[4] == "Asia/Tokyo", table.concat(t.args, " | "))

local m = descend({ "Setup", "Region", "Measurement" })
check("Measurement lists Metric and US", texts(m.shown) == "Metric, US", texts(m.shown))
local picked = pick(m, row(m, "Metric"))
check("Metric runs the region tool", picked == "ran:" .. BREW .. os.getenv("HOME") .. "/code/omarchy4mac/bin/omarchy-region measurement metric", picked)
check("Measurement checks only Metric", marked({ "Setup", "Region", "Measurement" }) == "Metric", marked({ "Setup", "Region", "Measurement" }))
check("First Day of Week checks only Monday", marked({ "Setup", "Region", "First Day of Week" }) == "Monday",
  marked({ "Setup", "Region", "First Day of Week" }))
check("Date Format checks only the ISO date", marked({ "Setup", "Region", "Date Format" }) == "ISO (2025-01-31)",
  marked({ "Setup", "Region", "Date Format" }))
local w = descend({ "Setup", "Region", "First Day of Week" })
check("the week starts on seven named days", texts(w.shown) == "Sunday, Monday, Tuesday, Wednesday, Thursday, Friday, Saturday", texts(w.shown))
local d = descend({ "Setup", "Region", "Date Format" })
check("Date Format offers four choices", texts(d.shown) == "ISO (2025-01-31), US (1/31/2025), Day first (31/1/2025), Region default", texts(d.shown))
searchAll({ { "Metric", "omarchy-region measurement metric" } }, "Setup \226\128\186 Region \226\128\186 Measurement")
searchAll({ { "Monday", "omarchy-region weekday monday" } }, "Setup \226\128\186 Region \226\128\186 First Day of Week")

local inputRow = row(setup, "Input")
check("Setup lists Input", inputRow ~= nil, texts(setup.shown))
local atInput = pick(setup, inputRow)
check("Setup > Input opens its own level", atInput == "chooser:Setup \226\128\186 Input \226\128\186 ", atInput)
local input = choosers[#choosers]
check("Input lists the two top rows and the keyboard pane",
  texts(input.shown) == "Top row: function keys, Top row: media keys, Keyboard settings", texts(input.shown))
check("Input checks the top row macOS has now", marked({ "Setup", "Input" }) == "Top row: function keys",
  marked({ "Setup", "Input" }))
local topText = row(input, "Top row: media keys").subText
check("a top row row names what it puts there",
  topText:find("Brightness, volume, playback", 1, true) ~= nil, topText)
searchAll({ { "Top row: media keys", "omarchy-device keyboard toprow media" } }, "Setup \226\128\186 Input")
local pickedTop = pick(input, row(input, "Top row: media keys"))
check("a top row row runs the device tool",
  pickedTop == "ran:" .. BREW .. os.getenv("HOME") .. "/code/omarchy4mac/bin/omarchy-device keyboard toprow media", pickedTop)
local paneInput = pick(input, row(input, "Keyboard settings"))
check("Keyboard settings opens the macOS pane",
  paneInput:find("x-apple.systempreferences:com.apple.Keyboard-Settings.extension", 1, true) ~= nil, paneInput)
DEVICE_SAVED = "media"
check("Input moves the check to the media row", marked({ "Setup", "Input" }) == "Top row: media keys",
  marked({ "Setup", "Input" }))
DEVICE_SAVED = "fnkeys"

local defaults = descend({ "Setup", "Defaults" })
check("Defaults lists Agent and Editor", texts(defaults.shown) == "Agent, Editor", texts(defaults.shown))
check("Editor names the handler macOS holds", row(defaults, "Editor").subText == "Visual Studio Code",
  row(defaults, "Editor").subText)
local editorLevel = pick(defaults, row(defaults, "Editor"))
check("Editor opens a chooser", editorLevel == "chooser:Editor\226\128\166", editorLevel)
local ed = choosers[#choosers]
check("the editor chooser lists the installed editors", texts(ed.shown) == "TextEdit, Visual Studio Code",
  texts(ed.shown))
check("the editor chooser marks the handler macOS holds", row(ed, "Visual Studio Code").subText == "\226\151\143 current",
  row(ed, "Visual Studio Code").subText)
ed.cb({ bundle = "com.apple.TextEdit" })
local edTask = tasks[#tasks]
check("the editor chooser runs in a login shell",
  edTask.path == "/bin/bash" and edTask.args[1] == "-lc", edTask.path .. " " .. tostring(edTask.args[1]))
check("the editor chooser keeps the bundle id out of the script",
  edTask.args[2] == BREW .. os.getenv("HOME") .. '/code/omarchy4mac/bin/omarchy-editor "$1"', tostring(edTask.args[2]))
check("the editor chooser passes the bundle id as one argument",
  (#edTask.args) == 4 and edTask.args[4] == "com.apple.TextEdit", table.concat(edTask.args, " | "))

local slackThere = false
hs.application = stub()
hs.application.launchOrFocus = function(name)
  if name == "Slack" and slackThere then ran[#ran + 1] = "launchOrFocus Slack"; return true end
  return false
end
local SLACK = "brew install --cask slack && open -a Slack"
local NOTION = "brew install --cask notion && open -a Notion"
local WECHAT = "brew install --cask wechat && open -a WeChat"
local SERVICE = {
  { "Microsoft", "chooser:Install › Service › Microsoft › " },
  { "Slack", SLACK },
  { "Notion", NOTION },
  { "WeChat", WECHAT },
}
omarchyMenu("Install")
local inst = texts(choosers[#choosers].shown)
check("Install lists Service", (", " .. inst .. ","):find(", Service,", 1, true) ~= nil, inst)
walk(SERVICE, { "Install", "Service" })
searchAll({ { "Slack", SLACK } }, "Install › Service")
searchAll({ { "Notion", NOTION } }, "Install › Service")
searchAll({ { "WeChat", WECHAT } }, "Install › Service")
slackThere = true
SERVICE[2] = { "Slack", "ran:launchOrFocus Slack" }
walk(SERVICE, { "Install", "Service" })

omarchyMenu("Trigger")
local trig = texts(choosers[#choosers].shown)
check("Trigger has no Appearance", (", " .. trig .. ","):find(", Appearance,", 1, true) == nil, trig)

omarchyMenu("Appearance")
for _, r in ipairs(choosers[#choosers].shown) do if r.text == "Theme" then pick(choosers[#choosers], r); break end end
local evil = "x; touch /tmp/pwned $(id)"
choosers[#choosers].cb({ themeName = evil })
local t = tasks[#tasks]
check("theme chooser runs in a login shell",
  t.path == "/bin/bash" and t.args[1] == "-lc", t.path .. " " .. tostring(t.args[1]))
check("theme chooser script holds no theme name",
  t.args[2] == BREW .. '~/.local/bin/theme "$1"', tostring(t.args[2]))
check("theme chooser passes the name as one argument ($1)",
  (#t.args) == 4 and t.args[4] == evil, table.concat(t.args, " | "))

local M365 = {
  { "Outlook",    "omarchy-launch-browser --app=https://outlook.cloud.microsoft/mail/" },
  { "Word",       "omarchy-launch-browser --app=https://word.cloud.microsoft/" },
  { "Excel",      "omarchy-launch-browser --app=https://excel.cloud.microsoft/" },
  { "PowerPoint", "omarchy-launch-browser --app=https://powerpoint.cloud.microsoft/" },
  { "Teams",      "omarchy-launch-browser --app=https://teams.cloud.microsoft/" },
  { "OneDrive",   "omarchy-launch-browser --app=https://onedrive.cloud.microsoft/" },
}
omarchyMenu("Install")
local inst = texts(choosers[#choosers].shown)
check("Install has Service", (", " .. inst .. ","):find(", Service,", 1, true) ~= nil, inst)
slackThere = true
walk({ { "Microsoft", "chooser:Install › Service › Microsoft › ", M365 }, { "Slack", "ran:launchOrFocus Slack" },
  { "Notion", NOTION }, { "WeChat", WECHAT } },
  { "Install", "Service" })
searchAll(M365, "Install › Service › Microsoft")

local CASK_ROWS = {
  { "Antigravity", "antigravity", "com.google.antigravity", { "Install", "AI" } },
  { "Notion",      "notion",      "notion.id",              { "Install", "Service" } },
  { "WeChat",      "wechat",      "com.tencent.xinWeChat",  { "Install", "Service" } },
}
local caskInstalled, caskLaunches = {}, 0
local plainPath, plainLaunch = hs.application.pathForBundleID, hs.application.launchOrFocus
hs.application.pathForBundleID = function(id)
  for name, bundle in pairs(caskInstalled) do
    if bundle == id then return "/Applications/" .. name .. ".app" end
  end
  return nil
end
hs.application.launchOrFocus = function(name)
  if caskInstalled[name] then caskLaunches = caskLaunches + 1; ran[#ran + 1] = "launchOrFocus " .. name; return true end
  return false
end
local function caskLevel(path, name)
  local level = descend(path)
  for _, r in ipairs(level.shown) do if r.text == name then return level, r end end
  return level
end

check("Install lists AI", (", " .. texts(descend({ "Install" }).shown) .. ","):find(", AI,", 1, true) ~= nil,
  texts(descend({ "Install" }).shown))
check("Install > AI lists only Antigravity", texts(descend({ "Install", "AI" }).shown) == "Antigravity",
  texts(descend({ "Install", "AI" }).shown))
for _, e in ipairs(CASK_ROWS) do
  local name, cask, bundle, path = e[1], e[2], e[3], e[4]
  caskInstalled[name] = nil
  styled = {}
  local level, r = caskLevel(path, name)
  check("Install row " .. name .. " names its cask", r ~= nil and r.subText == "brew install --cask " .. cask,
    r and r.subText)
  local did = r and pick(level, r) or "nothing"
  check("Install row " .. name .. " installs and opens in one step",
    did:find("brew install --cask " .. cask, 1, true) ~= nil and did:find("open -a " .. name, 1, true) ~= nil, did)
  caskInstalled[name] = bundle
  styled = {}
  level, r = caskLevel(path, name)
  check("Install row " .. name .. " shows the app as installed",
    r ~= nil and r.subText == "\226\156\147 installed" and styled[name] ~= nil and styled[name].color.hex == "#565f89",
    r and r.subText)
  local launches = caskLaunches
  did = r and pick(level, r) or "nothing"
  check("Install row " .. name .. " opens an installed app instead of installing",
    did == "ran:launchOrFocus " .. name and caskLaunches == launches + 1, did)
  caskInstalled[name] = nil
end
hs.application.pathForBundleID = plainPath
hs.application.launchOrFocus = plainLaunch
omarchyMenu()
for _, r in ipairs(choosers[#choosers].shown) do if r.text == "Apps" then pick(choosers[#choosers], r); break end end
local appsChooser = choosers[#choosers]
check("Apps launcher runs the lister as one shell word", appsCommand == BREW .. "'" .. os.getenv("CLONE") .. "/bin/omarchy-apps'", appsCommand)
local INSTALLED_ROWS = {
  { "Amazon Music", "9.4.1",   "/Applications/Amazon Music.app" },
  { "Youtube",      "23.1",    "/Applications/YouTube.app" },
  { "Zed",          "0.150.0", "/Applications/Zed.app" },
}
for _, e in ipairs(INSTALLED_ROWS) do
  local row
  for _, r in ipairs(appsChooser.shown) do if r.text == e[1] then row = r end end
  check("Apps launcher lists the installed " .. e[1], row ~= nil)
  check("Apps launcher shows the version of " .. e[1], row ~= nil and row.subText == e[2], row and row.subText)
  if row then
    local nRan = (#ran)
    appsChooser.cb(row)
    local did = ran[nRan + 1] or "nothing"
    check("Apps launcher " .. e[1] .. " opens its bundle", did == e[3], did)
  end
end
local youtubes = 0
for _, r in ipairs(appsChooser.shown) do if r.text:lower() == "youtube" then youtubes = youtubes + 1 end end
check("an installed app replaces its shortcut row, not twice", youtubes == 1, youtubes)
check("Apps launcher rows use the theme accent", appsChooser.fg and appsChooser.fg.hex == "#123456",
  appsChooser.fg and appsChooser.fg.hex)
check("Apps launcher subtext uses the theme foreground", appsChooser.sub and appsChooser.sub.hex == "#abcdef",
  appsChooser.sub and appsChooser.sub.hex)
for _, e in ipairs(M365) do
  local row
  for _, r in ipairs(appsChooser.shown) do if r.text == e[1] then row = r end end
  check("Apps launcher has " .. e[1], row ~= nil)
  if row then
    local nRan = (#ran)
    appsChooser.cb(row)
    local did = ran[nRan + 1] or "nothing"
    check("Apps launcher " .. e[1] .. " opens " .. e[2], did:find(e[2], 1, true) ~= nil, did)
  end
end

local function serviceRow(name)
  omarchyMenu("Install")
  for _, r in ipairs(choosers[#choosers].shown) do if r.text == "Service" then pick(choosers[#choosers], r); break end end
  for _, r in ipairs(choosers[#choosers].shown) do if r.text == name then return r end end
end
local slackPath
hs.application.pathForBundleID = function(id) return id == "com.tinyspeck.slackmacgap" and slackPath or nil end
slackPath = nil; styled = {}
local row = serviceRow("Slack")
local DIM = "#565f89"
local function dimmed(s) return styled[s] ~= nil and styled[s].color.hex == DIM end
check("Slack not installed: listed, not dimmed", row ~= nil and styled.Slack ~= nil and not dimmed("Slack")
  and row.subText:sub(1, (#"✓")) ~= "✓", row and row.subText)
slackPath = "/Applications/Slack.app"; styled = {}
row = serviceRow("Slack")
check("Slack installed: still listed", row ~= nil)
check("Slack installed: dimmed", dimmed("Slack"))
check("Slack installed: marked ✓ installed", row and row.subText == "✓ installed", row and row.subText)
omarchyMenu(); local c = choosers[#choosers]; c.query("slack")
local hit; for _, r in ipairs(c.shown) do if r.subText:find("Install › Service › Slack", 1, true) then hit = r end end
styled = {}; omarchyMenu(); c = choosers[#choosers]; c.query("slack"); hit = nil
for _, r in ipairs(c.shown) do if r.subText:find("Install › Service › Slack", 1, true) then hit = r end end
check("search hit for an installed Slack is dimmed too", hit ~= nil and dimmed("Slack"))

local function setupRow(name)
  omarchyMenu("Setup")
  local c = choosers[#choosers]
  for _, r in ipairs(c.shown) do if r.text == name then return c, r end end
  return c
end
local TOKEN_PAGE = "https://github.com/settings/tokens/new?description=studio"
  .. "&scopes=repo,workflow,write:packages,read:org&default_expires_at=none"
ghAuthToken = 1
styled = {}
local gitMenu, gitRow = setupRow("Git")
check("Setup lists Git", gitRow ~= nil, texts(gitMenu.shown))
check("Git signed out: listed, not dimmed, not marked",
  gitRow ~= nil and not dimmed("Git") and gitRow.subText ~= "✓ signed in", gitRow and gitRow.subText)
if gitRow then
  local nRan = (#ran)
  gitMenu.cb(gitRow)
  local opened, launched = ran[nRan + 1] or "", ran[nRan + 2] or ""
  check("Git opens the token page with the port's scopes", opened:find(TOKEN_PAGE, 1, true) ~= nil, opened)
  check("Git runs gh auth login in a Ghostty window",
    launched:find("Ghostty", 1, true) ~= nil and launched:find("gh auth login", 1, true) ~= nil, launched)
  check("Git teaches git to ask gh for the token", launched:find("gh auth setup-git", 1, true) ~= nil, launched)
end
ghAuthToken = 0
styled = {}
gitMenu, gitRow = setupRow("Git")
check("Git signed in: dimmed and marked ✓ signed in",
  gitRow ~= nil and dimmed("Git") and gitRow.subText == "✓ signed in", gitRow and gitRow.subText)

omarchyMenu("Appearance")
c = choosers[#choosers]
check("Appearance shows all " .. (#c.shown) .. " rows", c.nrows == (#c.shown), tostring(c.nrows))
omarchyMenu()
c = choosers[#choosers]
check("root shows all " .. (#c.shown) .. " rows", c.nrows == (#c.shown), tostring(c.nrows))

omarchyMenu()
c = choosers[#choosers]; c.open = true
local before = (#choosers)
omarchyMenu()
check("second omarchyMenu() closes the open menu", c.hidden == true and (#choosers) == before)
c.open = false
hotkeys["cmd+shift+space"]()
c = choosers[#choosers]; c.open = true; before = (#choosers)
hotkeys["cmd+shift+space"]()
check("second ⌘⇧Space closes the menu", c.hidden == true and (#choosers) == before)
for _, key in ipairs({ "alt+k", "cmd+alt+space", "cmd+ctrl+t" }) do
  hotkeys[key]()
  c = choosers[#choosers]; c.open = true; before = (#choosers)
  hotkeys[key]()
  check("second " .. key .. " closes its chooser", c.hidden == true and (#choosers) == before)
  c.open = false
end

local nRan, nTasks = (#ran), (#tasks)
before = (#choosers)
hotkeys["alt+k"](); hotkeys["alt+k"]()
check("⌥K runs no command and starts no task", (#ran) == nRan and (#tasks) == nTasks)
check("⌥K reuses one chooser", (#choosers) == before)

local function searchPaths(query)
  omarchyMenu()
  local c = choosers[#choosers]
  c.query(query)
  local t = {}
  for _, r in ipairs(c.shown) do t[#t + 1] = r.subText end
  return table.concat(t, " | ")
end
local aboutHits = searchPaths("about")
check("search puts the top level About before the nested one",
  aboutHits == "About | Appearance \226\128\186 Branding \226\128\186 About", aboutHits)
local barHits = searchPaths("menu bar")
check("search keeps the menu order for entries at the same depth",
  barHits == "Appearance \226\128\186 Menu Bar \226\128\186 Hide or Show | Appearance \226\128\186 Menu Bar \226\128\186 Config"
    .. " | Appearance \226\128\186 Menu Bar \226\128\186 macOS Menu Bar | Trigger \226\128\186 Toggle \226\128\186 Menu Bar", barHits)

local update = descend({ "Update" })
check("Update lists Homebrew, macOS, Password, Themes, Config",
  texts(update.shown) == "Homebrew, macOS, Password, Themes, Config", texts(update.shown))
local pwRow
for _, r in ipairs(update.shown) do if r.text == "Password" then pwRow = r end end
check("Password names the Touch ID & Password pane",
  pwRow ~= nil and pwRow.subText == "Touch ID & Password", pwRow and pwRow.subText)
local pwDid = pwRow and pick(update, pwRow) or "nothing"
check("Password opens the Touch ID & Password pane",
  pwDid == "ran:" .. BREW .. [[open "x-apple.systempreferences:com.apple.Touch-ID-Settings.extension"]], pwDid)
check("Password types, reads and stores no password",
  pwDid:find("osascript", 1, true) == nil and pwDid:find("security", 1, true) == nil
    and pwDid:find("keystroke", 1, true) == nil, pwDid)

local cfg = os.getenv("HOME") .. "/.hammerspoon/init.lua"
local whole = io.open(arg[1]):read("*a")
local function reloadWith(text)
  local f = io.open(cfg, "w"); f:write(text); f:close()
  local n = reloads
  omarchyMenu("Update")
  for _, r in ipairs(choosers[#choosers].shown) do if r.text == "Config" then pick(choosers[#choosers], r); break end end
  for _, r in ipairs(choosers[#choosers].shown) do if r.text == "Hammerspoon" then choosers[#choosers].cb(r); break end end
  return reloads > n
end
check("reload runs on a whole init.lua", reloadWith(whole))
check("reload is refused on a half-written init.lua", not reloadWith(whole:sub(1, math.floor(#whole / 2))))
check("reload is refused on an empty init.lua", not reloadWith(""))

local function findRow(items, name)
  for _, r in ipairs(items) do if r.text == name then return r end end
end
local ONE_PASSWORD = "com.1password.1password"
local onePasswordPath = "/Applications/1Password.app"
local plainBundlePath = hs.application.pathForBundleID
hs.application.pathForBundleID = function(id) return id == ONE_PASSWORD and onePasswordPath or nil end
styled = {}
local remove = descend({ "Remove" })
check("Remove lists 1Password then Package", texts(remove.shown) == "1Password, Package", texts(remove.shown))
local op = findRow(remove.shown, "1Password")
check("an installed 1Password is not dimmed", op ~= nil and not dimmed("1Password"), op and op.subText)
check("Remove › 1Password names what it deletes", op ~= nil and op.subText == "app, vault cache, settings", op and op.subText)
local opRan = (#ran)
local opDid = op and pick(remove, op) or "nothing"
check("Remove › 1Password runs the helper", opDid:find("~/.local/bin/omarchy-remove-1password", 1, true) ~= nil, opDid)
onePasswordPath = nil
styled = {}
remove = descend({ "Remove" })
op = findRow(remove.shown, "1Password")
check("an absent 1Password is dimmed", op ~= nil and dimmed("1Password"), op and op.subText)
check("an absent 1Password reads Not installed", op ~= nil and op.subText == "Not installed", op and op.subText)
opRan = (#ran)
opDid = op and pick(remove, op) or "nothing"
check("an absent 1Password does nothing", (#ran) == opRan, opDid)
hs.application.pathForBundleID = plainBundlePath

if fails > 0 then print(fails .. " failed"); os.exit(1) end
print("all passed")
LUAEOF
