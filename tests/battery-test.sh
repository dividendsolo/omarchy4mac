#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/config" "$TMP/home"
printf 'export FG="0xfffffff0"\nexport GREEN="0xff00ff00"\nexport YELLOW="0xffffff00"\nexport ORANGE="0xffff6a3d"\nexport RED="0xffff0000"\n' > "$TMP/config/colors.sh"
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
batt() {
  : > "$LOG"; : > "$IOREG_LOG"
  NAME=battery bash "$ROOT/sketchybar/plugins/battery.sh" 2> "$TMP/err"
}
label() { sed -n 's/.*label=//p' "$LOG" | head -1; }

echo "a Mac with a battery:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt
same "charged on AC: the charge and the health" "100% · 98%" "$(label)"
check "charged on AC: the charging icon, in green" "icon.color=0xff00ff00" "$(cat "$LOG")"
same "the report is read once" "1" "$(grep -c . "$IOREG_LOG")"
[[ ! -s "$TMP/err" ]] && echo "  ok    no stderr" || { echo "  FAIL  stderr: $(cat "$TMP/err")"; fails=$((fails + 1)); }

PMSET_REPORT="$TMP/battery.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt
same "on battery: the charge and the health" "42% · 98%" "$(label)"
check "on battery at 42%: the mid icon, in yellow" "icon.color=0xffffff00" "$(cat "$LOG")"

echo "a report with no health value:"
PMSET_REPORT="$TMP/ac.txt" IOREG_REPORT="$TMP/no-health.txt" batt
same "no health in the report: the charge only" "100%" "$(label)"
PMSET_REPORT="$TMP/battery.txt" IOREG_REPORT="$TMP/no-design.txt" batt
same "no design capacity: the charge only" "42%" "$(label)"
PMSET_REPORT="$TMP/battery.txt" IOREG_REPORT=/dev/null batt
same "an empty report: the charge only" "42%" "$(label)"

echo "a Mac with no battery:"
PMSET_REPORT="$TMP/none.txt" IOREG_REPORT="$HERE/fixtures/power-report.txt" batt
[[ ! -s "$LOG" ]] && echo "  ok    no battery: the item is not touched" || { echo "  FAIL  no battery: sketchybar called: $(cat "$LOG")"; fails=$((fails + 1)); }
[[ ! -s "$IOREG_LOG" ]] && echo "  ok    no battery: the report is not read" || { echo "  FAIL  no battery: ioreg called"; fails=$((fails + 1)); }

echo "the click:"
check "the battery item opens the battery pane" 'click_script='"'"'open "x-apple.systempreferences:com.apple.Battery-Settings.extension"'"'"'' "$(cat "$ROOT/sketchybar/sketchybarrc")"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
