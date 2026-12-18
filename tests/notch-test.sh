#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
FIXTURE="$HERE/fixtures/notch.json"
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/repo/bin" "$TMP/home/.config/theme-switcher" "$TMP/home/.config/omarchy"
cp -R "$ROOT/sketchybar" "$TMP/repo/sketchybar"
CONFIG="$TMP/repo/sketchybar"
printf 'export FG=0xffffffff ACCENT=0xff00ff00 MAGENTA=0xffff00ff BLUE=0xff0000ff CYAN=0xff00ffff YELLOW=0xffffff00 GREEN=0xff00ff00 COMMENT=0xff888888 SURFACE=0xff222222 BG=0xff000000 BG_TRANS=0xcc000000\n' > "$CONFIG/colors.sh"
{ echo 'BUILTIN=3; OTHERS=1,2; DISPLAYS_OK=1'
  sed -n '/^center_item()/,/^}/p' "$ROOT/sketchybar/plugins/displays.sh"; } > "$CONFIG/plugins/displays.sh"
fixture() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["worst"][sys.argv[2]])' "$FIXTURE" "$1"; }
fixture theme > "$TMP/home/.config/theme-switcher/current"

{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/sketchybar" <<'STUB'
[ "$1" = --query ] && { echo '{}'; exit 0; }
python3 -c 'import json,sys; print(json.dumps(sys.argv[1:]))' "$@" >> "$NOTCH_TEST_LOG"
STUB
for tool in aerospace osascript networksetup; do printf '#!/bin/bash\n' > "$TMP/bin/$tool"; done
printf '#!/bin/bash\ncat "$PMSET_REPORT"\n' > "$TMP/bin/pmset"
printf '#!/bin/bash\ncat "$IOREG_REPORT"\n' > "$TMP/bin/ioreg"
{ printf '#!/bin/bash\n'; cat; } > "$TMP/repo/bin/omarchy-agent-usage" <<STUB
[ "\$1" = claude ] || exit 1
echo '$(fixture claude)'
STUB
chmod +x "$TMP/bin/"* "$TMP/repo/bin/"*
cat > "$TMP/power.txt" <<'EOF'
Now drawing from 'AC Power'
 -InternalBattery-0 (id=1) 100%; charged; 0:00 remaining present: true
EOF
export PATH="$TMP/bin:$PATH" HOME="$TMP/home" CONFIG_DIR="$CONFIG" NOTCH_TEST_LOG="$TMP/log"
export MEDIA_CONTROL="$TMP/none" PMSET_REPORT="$TMP/power.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt"

bar() {
  : > "$TMP/log"
  bash "$CONFIG/sketchybarrc" >/dev/null 2>&1
  for item in agents.claude agents.codex agents.grok bluetooth wifi battery; do
    NAME="$item" bash "$CONFIG/plugins/${item%%.*}.sh" >/dev/null 2>&1
  done
  NAME=battery_notch bash "$CONFIG/plugins/battery.sh" >/dev/null 2>&1
  NAME=clock CLOCK_NOW=1794423600 bash "$CONFIG/plugins/clock.sh" >/dev/null 2>&1
}

set_of() {
  python3 -c '
import json,sys
for call in map(json.loads, open(sys.argv[1])):
    if "--set" in call and call[call.index("--set") + 1] == sys.argv[2]:
        print(" ".join(a for a in call if a.startswith(("associated_display=", "label=")) or a == "drawing=off"))' "$TMP/log" "$1" | tail -1
}

layout() {
  python3 - "$FIXTURE" "$TMP/log" "$1" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); case = sys.argv[3]; worst = f["worst"]
items, order, default = {}, {"left": [], "right": [], "center": []}, {}
for call in map(json.loads, open(sys.argv[2])):
    i = 0
    while i < len(call):
        word = call[i]
        if word == "--add" and call[i + 1] == "item":
            name, pos = call[i + 2], call[i + 3]
            items[name] = dict(default); order[pos].append(name); i += 4; continue
        target = None
        if word == "--set": target = items.setdefault(call[i + 1], {}); i += 2
        elif word == "--default": target = default; i += 1
        else: i += 1; continue
        while i < len(call) and not call[i].startswith("--"):
            k, _, v = call[i].partition("="); target[k] = v; i += 1

for name, label in (("standup", None), ("sunset", worst["sunset"]), ("media", worst["media"]),
                    ("media_next", None), ("front_app", worst["front_app"]), ("vpn", None), ("tailscale", None)):
    items[name]["drawing"] = "on"
    if label: items[name]["label"] = label
items["volume"]["label"] = worst["volume"] + "%"

def on_builtin(name):
    p = items[name]
    if p.get("drawing") == "off" or p.get("position", "").startswith("popup"): return False
    shown = p.get("associated_display")
    return shown is None or "3" in shown.split(",")

def width(name):
    p = items[name]
    if name in f["fixed"]: return f["fixed"][name]
    label = p.get("label", "") if p.get("label.drawing") != "off" else ""
    chars = min(len(label), int(p.get("label.max_chars", 10**6)))
    return f["overhead"][name] + chars * f["label_char_width"]

W, pad, gap = f["screen_width"], f["bar_padding"], f["item_padding"]
notch_left, notch_right = f["auxiliary_top_left_width"], W - f["auxiliary_top_right_width"]
x = pad
for name in filter(on_builtin, order["left"]):
    start, end = x + gap, x + gap + width(name); x = end + gap
    if end > notch_left: print("%s: left item runs under the notch (x %.1f-%.1f, notch from %.1f)" % (name, start, end, notch_left))
x = W - pad
for name in filter(on_builtin, order["right"]):
    end, start = x - gap, x - gap - width(name); x = start - gap
    if start < notch_right: print("%s: right item runs under the notch (x %.1f-%.1f, notch to %.1f)" % (name, start, end, notch_right))
for name in filter(on_builtin, order["center"]):
    print("%s: centre item drawn on the notched screen" % name)
print("ok")
PY
}

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1:"; sed 's/^/          /' <<<"$3"; fails=$((fails + 1)); fi
}

echo "notched built-in screen:"
bar
check "nothing under the notch" "ok" "$(layout plain)"
check "the Claude limits read in short form there" "associated_display=3 label=100%" "$(set_of agents_notch.claude)"
check "the battery's charge alone there" "associated_display=3 label=100%" "$(set_of battery_notch)"
touch "$HOME/.config/omarchy/clock-seconds"; bar
check "nothing under the notch with the clock's seconds on" "ok" "$(layout seconds)"
rm -f "$HOME/.config/omarchy/clock-seconds"

echo "external screens:"
check "the Claude limits keep the full label" "associated_display=1,2 label=$(fixture claude)" "$(set_of agents.claude)"
check "the battery keeps its health there" "associated_display=1,2 label=100% · 98%" "$(set_of battery)"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
