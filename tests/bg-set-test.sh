#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HERE/../bin/omarchy-bg-set"
fails=0
check() {
  local d="$1"; shift
  if "$@"; then echo "  ok    $d"; else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}

setup() {
  T="$(mktemp -d)"; H="$T/home"; STUBS="$T/stubs"; W="$H/Pictures/Wallpapers"
  mkdir -p "$W/intros" "$H/.local/bin" "$STUBS"
  { printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
if [[ "\$*" == *"desktopImageURLForScreen("* ]]; then cat "$T/current" 2>/dev/null; exit 0; fi
echo "\${@: -1}" >> "$T/picture.log"
mkdir -p "$T/shown"
for desktop in 1 2; do echo "\${@: -1}" > "$T/shown/desktop\$desktop"; done
echo "\${@: -1}" > "$T/shown/\$(cat "$T/arrangement" 2>/dev/null || echo laptop)"
EOF
  { printf '#!/bin/bash\n'; cat; } > "$STUBS/qlmanage" <<EOF
echo still > "\$5/\${6##*/}.png"
EOF
  printf '#!/bin/bash\ncat "%s/reduce" 2>/dev/null\n' "$T" > "$STUBS/defaults"
  { printf '#!/bin/bash\n'; cat; } > "$H/.local/bin/omarchy-video-wallpaper" <<EOF
echo "\$*" >> "$T/player.log"
[[ "\$1" == --once ]] || while :; do sleep 0.1; done
exit 0
EOF
  chmod +x "$STUBS"/* "$H/.local/bin/omarchy-video-wallpaper"
}
run() { env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" /bin/bash "$BIN" "$@"; }
trace() {
  env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" /bin/bash -x "$BIN" "$@" > /dev/null 2> "$T/trace.log"
}
wait_for_line() {
  local i; for ((i=0; i<100; i++)); do grep -qxF -- "$2" "$1" 2>/dev/null && return 0; sleep 0.01; done; return 1
}
wait_gone() {
  local i; for ((i=0; i<100; i++)); do kill -0 "$1" 2>/dev/null || return 0; sleep 0.01; done; return 1
}
no_log() {
  local i; for ((i=0; i<10; i++)); do [[ -e "$1" ]] && return 1; sleep 0.01; done; return 0
}
line_of() { grep -Fn "$1" "$T/trace.log" 2>/dev/null | cut -d: -f1 | head -1; }
before() {
  local a b
  a="$(line_of "$1")"; b="$(line_of "$2")"
  [[ -n "$a" && -n "$b" && "$a" -lt "$b" ]]
}
screens_show() {
  [[ "$(cat "$T/shown/desktop1" 2>/dev/null)" == "$1" && "$(cat "$T/shown/desktop2" 2>/dev/null)" == "$1" ]]
}
player_alive() { kill -0 "$(cat "$H/.local/state/omarchy/background-video.pid" 2>/dev/null)" 2>/dev/null; }
teardown() { pkill -f "$T/" 2>/dev/null; rm -rf "$T"; }

echo "the wallpaper needs no Automation permission:"
check "no script reads or sets it through System Events" \
  bash -c "! grep -rnE 'System Events.*(get|set) picture' '$HERE/../bin' '$HERE/../lib'"
setup
printf '#!/bin/bash\nexit 1\n' > "$STUBS/osascript"
: > "$W/still.jpg"
ERR="$(run "$W/still.jpg" 2>&1)"
check "a picture macOS refuses is said, not hidden" grep -qF "could not set the wallpaper: $W/still.jpg" <<< "$ERR"
check "a refused picture is not recorded as the background" test ! -e "$H/.local/state/omarchy/background"
teardown

echo "a video background:"
setup
: > "$W/clip.mp4"
run "$W/clip.mp4"
check "the lock screen gets a still frame as the desktop picture" grep -qxF "$H/.cache/omarchy/background-stills/clip.mp4.png" "$T/picture.log"
check "the player loops the video" wait_for_line "$T/player.log" "$W/clip.mp4"
check "the player keeps running" player_alive
pid="$(cat "$H/.local/state/omarchy/background-video.pid")"

echo "an image after a video:"
: > "$W/still.jpg"
run "$W/still.jpg"
check "the video player stops" wait_gone "$pid"
check "the image is the desktop picture" grep -qxF "$W/still.jpg" "$T/picture.log"
check "no video is remembered" test ! -e "$H/.local/state/omarchy/background-video"
teardown

echo "the swap puts the new image on both screens before the old one drops:"
setup
: > "$W/wall.mp4"
run "$W/wall.mp4"
pid="$(cat "$H/.local/state/omarchy/background-video.pid")"
: > "$W/still.jpg"
trace "$W/still.jpg"
check "the first screen shows the new image" test "$(cat "$T/shown/desktop1" 2>/dev/null)" = "$W/still.jpg"
check "the second screen shows the new image" test "$(cat "$T/shown/desktop2" 2>/dev/null)" = "$W/still.jpg"
check "both screens hold the new image" screens_show "$W/still.jpg"
check "the new image is set before the old background is dropped" before "+ set_picture" "+ stop_video"
check "the old player stops" wait_gone "$pid"
teardown

echo "an intro starts after the new image is on both screens:"
setup
: > "$W/jade_1.webp"; : > "$W/intros/jade_1.mp4"
trace "$W/jade_1.webp"
check "both screens hold the new image" screens_show "$W/jade_1.webp"
check "the intro starts after the picture is set" before "+ set_picture" "+ play_intro"
teardown

echo "theme intros:"
setup
: > "$W/jade_1.webp"; : > "$W/intros/jade_1.mp4"
run "$W/jade_1.webp"
check "an image with an intro plays it once" wait_for_line "$T/player.log" "--once $W/intros/jade_1.mp4"
rm -f "$T/player.log"
toggle() { env -i HOME="$H" PATH="/usr/bin:/bin" /bin/bash "$HERE/../bin/omarchy-toggle-intros"; }
check "Animations > Theme Intros turns intros off" test "$(toggle)" = "Theme intros|||Disabled"
run "$W/jade_1.webp"
check "intros off: no intro" no_log "$T/player.log"
check "Animations > Theme Intros turns them back on" test "$(toggle)" = "Theme intros|||Enabled"
echo 1 > "$T/reduce"
run "$W/jade_1.webp"
check "Reduce motion on: no intro" no_log "$T/player.log"
rm -f "$T/reduce"

echo "login:"
echo "$W/jade_1.webp" > "$T/current"
run --login 111
check "a new login plays the current background's intro" wait_for_line "$T/player.log" "--once $W/intros/jade_1.mp4"
rm -f "$T/player.log"
run --login 111
check "a config reload does not play it again" no_log "$T/player.log"
: > "$W/clip.mp4"; run "$W/clip.mp4"
pid="$(cat "$H/.local/state/omarchy/background-video.pid" 2>/dev/null)"
pkill -f "$H/.local/bin/omarchy-video-wallpaper $W/clip.mp4"
wait_gone "$pid"
rm -f "$T/player.log"
run --login 222
check "a login restarts the video background" wait_for_line "$T/player.log" "$W/clip.mp4"
check "the restarted player keeps running" player_alive
teardown

echo "a still's loop and the animations switch (Omarchy 4.6):"
setup
printf '#!/bin/bash\ncat "%s/power"\n' "$T" > "$STUBS/pmset"
echo "Now drawing from 'AC Power'" > "$T/power"; chmod +x "$STUBS/pmset"
mkdir -p "$W/loops"; : > "$W/jade_1.webp"; : > "$W/loops/jade_1.mp4"
run "$W/jade_1.webp"
check "on AC the still's loop plays" wait_for_line "$T/player.log" "$W/loops/jade_1.mp4"
check "the loop's player keeps running" player_alive
pid="$(cat "$H/.local/state/omarchy/background-video.pid" 2>/dev/null)"
toggle >/dev/null
rm -f "$T/player.log" "$T/picture.log"
run --power
check "Animations > Theme Intros stops the loop" wait_gone "$pid"
check "the still is the picture again" grep -qxF "$W/jade_1.webp" "$T/picture.log"
toggle >/dev/null
rm -f "$T/picture.log"
run --power
check "the switch back on resumes the loop" wait_for_line "$T/player.log" "$W/loops/jade_1.mp4"
pkill -f "$H/.local/bin/omarchy-video-wallpaper" 2>/dev/null
echo 1 > "$T/reduce"; rm -f "$T/player.log"
run --power
check "Reduce motion on keeps the loop off" no_log "$T/player.log"
rm -f "$T/reduce"
: > "$W/clip.mp4"; run "$W/clip.mp4"
check "a video background is not replaced by a loop" wait_for_line "$T/player.log" "$W/clip.mp4"
check "the video background keeps playing" player_alive
run --power
check "on AC the power poll leaves the video background playing" player_alive
echo "Now drawing from 'Battery Power'" > "$T/power"
run --power
check "on battery the power poll leaves the video background playing" player_alive
teardown

echo "a screen change (#69):"
setup
screens() { echo "$1" > "$T/arrangement"; }
shown() { cat "$T/shown/$1" 2>/dev/null; }
: > "$W/jade-horse.webp"; : > "$W/big-eye.webp"
screens laptop; run "$W/jade-horse.webp"
screens docked; run "$W/big-eye.webp"
check "the theme switch reaches only the connected screens" test "$(shown laptop)" = "$W/jade-horse.webp"
screens laptop; run --reapply
check "unplugged: the laptop shows the current wallpaper" test "$(shown laptop)" = "$W/big-eye.webp"
: > "$W/clip.mp4"
screens docked; run "$W/clip.mp4"
wait_for_line "$T/player.log" "$W/clip.mp4"
screens laptop; rm -f "$T/player.log"; run --reapply
check "unplugged: the laptop shows the video's still frame" test "$(shown laptop)" = "$H/.cache/omarchy/background-stills/clip.mp4.png"
check "the video player is not started twice" no_log "$T/player.log"
screens docked; run "$W/big-eye.webp"; screens laptop; run --reapply
check "after a video, an image is reapplied, not the old still" test "$(shown laptop)" = "$W/big-eye.webp"
check "Hammerspoon reapplies the background when the screens change" \
  bash -c "grep -q 'hs.screen.watcher.new' '$HERE/../hammerspoon/init.lua' && grep -q 'omarchy-bg-set --reapply' '$HERE/../hammerspoon/init.lua'"
teardown

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
