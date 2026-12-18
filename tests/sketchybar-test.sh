#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
RC="${SKETCHYBARRC:-$HERE/../sketchybar/sketchybarrc}"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}
in_range() {
  if (( $4 >= $2 && $4 <= $3 )); then echo "  ok    $1 ($4 px)"
  else echo "  FAIL  $1 (expected $2-$3 px, got $4 px)"; fails=$((fails + 1)); fi
}

echo "sketchybarrc:"
max="$(awk '/--add item media left/{f=1} f&&/label.max_chars=/{sub(/.*label.max_chars=/,""); print $1; exit}' "$RC")"
check "music title is at most 23 characters" 23 "$max"
topmost="$(grep -o 'topmost=[a-z]*' "$RC" | head -1)"
check "the bar is drawn above the menu bar" "topmost=on" "$topmost"

if pgrep -xq sketchybar; then
  echo "running bar:"
  font="$(sketchybar --query media | python3 -c 'import json,sys; print(json.load(sys.stdin)["label"]["font"])')"
  sketchybar --add item width_test left --set width_test icon.drawing=off \
             label.font="$font" label.max_chars="$max" scroll_texts=on
  width() {
    sketchybar --set width_test label="$1"; sleep 0.3
    sketchybar --query width_test | python3 -c \
      'import json,sys; r=json.load(sys.stdin)["bounding_rects"]; print(int(next(iter(r.values()))["size"][0]))'
  }
  w1="$(width A)"; w2="$(width AA)"; w40="$(width "$(printf 'A%.0s' $(seq 1 40))")"
  sketchybar --remove width_test
  in_range "long title shows about 180 px, like Omarchy" 175 185 $(( w40 - w1 + (w2 - w1) ))
else
  echo "running bar: skipped (SketchyBar not running)"
fi

echo "drive items:"
DRIVES="$HERE/../sketchybar/plugins/drives.sh"
STUBS="$(mktemp -d)"; trap 'rm -rf "$STUBS"' EXIT
mkdir -p "$STUBS/bin"
export DRIVE_LOG="$STUBS/log" DRIVE_RUNNING="$STUBS/running"
printf '#!/bin/bash\necho "sketchybar $*" >> "%s"\n' "$DRIVE_LOG" > "$STUBS/bin/sketchybar"
printf '#!/bin/bash\ncat "%s"\n' "$DRIVE_RUNNING" > "$STUBS/bin/lsappinfo"
printf '#!/bin/bash\necho "open $*" >> "%s"\n' "$DRIVE_LOG" > "$STUBS/bin/open"
chmod +x "$STUBS/bin/"*
drive() {
  : > "$DRIVE_LOG"
  PATH="$STUBS/bin:$PATH" NAME="$1" bash "$DRIVES"
  cat "$DRIVE_LOG"
}
click() {
  : > "$DRIVE_LOG"
  PATH="$STUBS/bin:$PATH" bash "$DRIVES" --open "$1"
  cat "$DRIVE_LOG"
}

printf 'bundleID="com.apple.finder"\nbundleID="ch.protonmail.drive"\n' > "$DRIVE_RUNNING"
proton="$(drive drive_proton)"
check "a running drive app is drawn" 1 "$(grep -c 'drawing=on' <<<"$proton")"
check "a running drive app shows its own icon" 1 "$(grep -c 'background.image=app.ch.protonmail.drive' <<<"$proton")"
check "a drive app that is not running is hidden" 1 "$(grep -c 'drawing=off' <<<"$(drive drive_dropbox)")"

printf 'bundleID="com.microsoft.OneDrive-mac"\n' > "$DRIVE_RUNNING"
onedrive="$(drive drive_onedrive)"
check "the App Store OneDrive is drawn" 1 "$(grep -c 'drawing=on' <<<"$onedrive")"
check "the App Store OneDrive shows its own icon" 1 "$(grep -c 'background.image=app.com.microsoft.OneDrive-mac' <<<"$onedrive")"
check "a click opens the App Store OneDrive that runs" "open -b com.microsoft.OneDrive-mac" "$(click drive_onedrive)"

printf 'bundleID="com.microsoft.OneDrive"\n' > "$DRIVE_RUNNING"
check "the standalone OneDrive shows its own icon" 1 "$(grep -c 'background.image=app.com.microsoft.OneDrive ' <<<"$(drive drive_onedrive)")"
check "a click opens the standalone OneDrive that runs" "open -b com.microsoft.OneDrive" "$(click drive_onedrive)"

printf 'bundleID="com.apple.finder"\n' > "$DRIVE_RUNNING"
check "no drive app running leaves the item hidden" 1 "$(grep -c 'drawing=off' <<<"$(drive drive_proton)")"

check "a click opens the drive app" "open -b ch.protonmail.drive" "$(click drive_proton)"
check "a click on an unknown drive opens nothing" "" "$(click drive_none)"

rc="$(cat "$RC")"
check "the bar adds a drive item per app" 1 "$(grep -cF 'for drive in $(bash "$PLUGIN_DIR/drives.sh" --list' <<<"$rc")"
check "a drive item runs the drive plugin" 1 "$(grep -cF 'script="$PLUGIN_DIR/drives.sh"' <<<"$rc")"
check "a drive item checks itself every few seconds" 1 "$(grep -cF 'update_freq=5' <<<"$rc")"
check "a drive item refreshes when the front app changes" 1 "$(sed -n '/for drive in/,/^done/p' "$RC" | grep -cF 'front_app_switched')"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }

