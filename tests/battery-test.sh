#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/config/plugins" "$TMP/home"
printf 'export FG="0xfffffff0"\nexport GREEN="0xff00ff00"\nexport YELLOW="0xffffff00"\nexport ORANGE="0xffff6a3d"\nexport RED="0xffff0000"\n' > "$TMP/config/colors.sh"
printf 'BUILTIN="${TEST_BUILTIN:-3}"; OTHERS="${TEST_OTHERS:-1,2}"; DISPLAYS_OK="${TEST_DISPLAYS_OK:-1}"\n' > "$TMP/config/plugins/displays.sh"
export CONFIG_DIR="$TMP/config" HOME="$TMP/home" LOG="$TMP/log" IOREG_LOG="$TMP/ioreg.log"

printf '#!/bin/bash\necho "sketchybar $*" >> "$LOG"\n' > "$TMP/bin/sketchybar"
printf '#!/bin/bash\ncat "$PMSET_REPORT"\n' > "$TMP/bin/pmset"
printf '#!/bin/bash\necho "ioreg $*" >> "$IOREG_LOG"\ncat "$IOREG_REPORT"\n' > "$TMP/bin/ioreg"
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"

cat > "$TMP/ac.txt" <<'EOF'
Now drawing from 'AC Power'
 -InternalBattery-0 (id=1)	100%; charged; 0:00 remaining present: true
EOF
cat > "$TMP/battery.txt" <<'EOF'
Now drawing from 'Battery Power'
 -InternalBattery-0 (id=1)	42%; discharging; 3:12 remaining present: true
EOF
cat > "$TMP/none.txt" <<'EOF'
Now drawing from 'AC Power'
EOF
printf '    {\n      "CycleCount" = 79\n      "CurrentCapacity" = 100\n    }\n' > "$TMP/no-health.txt"
printf '    {\n      "DesignCapacity" = 0\n      "AppleRawMaxCapacity" = 6107\n    }\n' > "$TMP/no-design.txt"

check() {
  if [[ "$3" == *"$2"* ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2' in '$3')"; fails=$((fails + 1)); fi
}
same() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}
quiet() {
  if [[ ! -s "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1: $(cat "$2")"; fails=$((fails + 1)); fi
}
batt() {
  : > "$LOG"; : > "$IOREG_LOG"
  NAME="$1" bash "$ROOT/sketchybar/plugins/battery.sh" 2> "$TMP/err"
}
label() { sed -n 's/.*label=//p' "$LOG" | tail -1; }

echo "the external copy:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt battery
same "charged on AC: the charge and the health" "100% · 98%" "$(label)"
check "charged on AC: the charging icon, in green" "icon.color=0xff00ff00" "$(cat "$LOG")"
check "it draws on the screens beside the built-in" "associated_display=1,2" "$(cat "$LOG")"
same "the report is read once" "1" "$(grep -c . "$IOREG_LOG")"
quiet "no stderr" "$TMP/err"

PMSET_REPORT="$TMP/battery.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt battery
same "on battery: the charge and the health" "42% · 98%" "$(label)"
check "on battery at 42%: the mid icon, in yellow" "icon.color=0xffffff00" "$(cat "$LOG")"

echo "the notch copy:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt battery_notch
same "charged on AC: the charge alone" "100%" "$(label)"
check "it draws on the built-in panel" "associated_display=3" "$(cat "$LOG")"
quiet "the notch copy reads no report" "$IOREG_LOG"

echo "a report with no health value:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$TMP/no-health.txt" batt battery
same "no health in the report: the charge only" "100%" "$(label)"
PMSET_REPORT="$TMP/battery.txt" IOREG_REPORT="$TMP/no-design.txt" batt battery
same "no design capacity: the charge only" "42%" "$(label)"
PMSET_REPORT="$TMP/battery.txt" IOREG_REPORT=/dev/null batt battery
same "an empty report: the charge only" "42%" "$(label)"

echo "a Mac whose only screen is the built-in:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" TEST_OTHERS=- batt battery
check "no screen beside the built-in: the external copy is hidden" "drawing=off" "$(cat "$LOG")"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt battery_notch
same "the notch copy still draws the charge" "100%" "$(label)"

echo "a display read that failed:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" TEST_DISPLAYS_OK=0 batt battery
same "the external copy keeps the health" "100% · 98%" "$(label)"
check "it draws on every screen" "drawing=on" "$(cat "$LOG")"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" TEST_DISPLAYS_OK=0 batt battery_notch
check "the notch copy stays hidden" "drawing=off" "$(cat "$LOG")"

echo "a Mac with no battery:"
PMSET_REPORT="$TMP/none.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt battery
quiet "no battery: the external copy is not touched" "$LOG"
quiet "no battery: the report is not read" "$IOREG_LOG"
PMSET_REPORT="$TMP/none.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt battery_notch
quiet "no battery: the notch copy is not touched" "$LOG"

echo "the click:"
same "both battery items open the battery pane" "2" "$(grep -c 'com.apple.Battery-Settings.extension' "$ROOT/sketchybar/sketchybarrc")"

echo "the screen change:"
for item in battery battery_notch; do
  check "$item moves when the screens change" "display_change" "$(grep -E "^ *--subscribe $item " "$ROOT/sketchybar/sketchybarrc")"
done

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
