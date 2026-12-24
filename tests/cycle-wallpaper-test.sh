#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HERE/../bin/omarchy-cycle-wallpaper"
fails=0
check() {
  local d="$1"; shift
  if "$@"; then echo "  ok    $d"; else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}

T="$(mktemp -d)"; H="$T/home"; STUBS="$T/stubs"
mkdir -p "$H/Pictures/Wallpapers" "$H/.config/theme-switcher" "$STUBS"
echo jade > "$H/.config/theme-switcher/current"
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
while [[ \$# -gt 0 ]]; do
  if [[ "\$1" == -e ]]; then echo "\$2" >> "$T/script.log"; shift 2
  else echo "\$1" >> "$T/argv.log"; shift; fi
done
EOF
chmod +x "$STUBS/osascript"
wait_for_line() {
  local i; for ((i=0; i<100; i++)); do grep -qxF -- "$2" "$1" 2>/dev/null && return 0; sleep 0.01; done; return 1
}
wait_gone() {
  local i; for ((i=0; i<100; i++)); do kill -0 "$1" 2>/dev/null || return 0; sleep 0.01; done; return 1
}

echo "wallpaper file name with a quote reaches osascript as an argument (#50):"
BAD="$H/Pictures/Wallpapers/jade_x\" & (do shell script \"id\") & \".jpg"
: > "$BAD"
OUT="$(env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" /bin/bash "$BIN" 2>&1)"
check "exits 0" test "$?" -eq 0
check "prints the picture name" bash -c '[[ "$1" == "Wallpaper|||jade_x"* ]]' _ "$OUT"
check "script sets the picture from argv" grep -q 'fileURLWithPath(argv\[0\])' "$T/script.log"
check "no wallpaper path in the script text" bash -c "[[ -s '$T/script.log' ]] && ! grep -q Wallpapers '$T/script.log'"
check "passes the path as an argument" grep -qxF "$BAD" "$T/argv.log"

echo "a video in the folder becomes the background (Omarchy 4.5):"
rm -f "$BAD" "$T/argv.log"; : > "$H/Pictures/Wallpapers/jade_clip.mp4"
printf '#!/bin/bash\necho still > "$5/${6##*/}.png"\n' > "$STUBS/qlmanage"
printf '#!/bin/bash\necho "$*" > "%s/player.log"\n' "$T" > "$H/player"; mkdir -p "$H/.local/bin"
mv "$H/player" "$H/.local/bin/omarchy-video-wallpaper"; chmod +x "$STUBS/qlmanage" "$H/.local/bin/omarchy-video-wallpaper"
OUT="$(env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" /bin/bash "$BIN" 2>&1)"
check "prints the video name" test "$OUT" = "Wallpaper|||jade_clip.mp4"
check "its still frame is the desktop picture" grep -qxF "$H/.cache/omarchy/background-stills/jade_clip.mp4.png" "$T/argv.log"
check "the player loops the video" wait_for_line "$T/player.log" "$H/Pictures/Wallpapers/jade_clip.mp4"

echo "run through its ~/.local/bin link, it finds omarchy-bg-set in the repo (2026-11-12):"
rm -f "$T/argv.log" "$H/Pictures/Wallpapers/jade_clip.mp4"; : > "$H/Pictures/Wallpapers/jade_a.jpg"
ln -s "$(cd "$(dirname "$BIN")" && pwd)/omarchy-cycle-wallpaper" "$H/.local/bin/omarchy-cycle-wallpaper"
OUT="$(env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" /bin/bash "$H/.local/bin/omarchy-cycle-wallpaper" 2>&1)"
check "no missing helper" bash -c '[[ "$1" != *"No such file"* ]]' _ "$OUT"
check "sets the picture" grep -qxF "$H/Pictures/Wallpapers/jade_a.jpg" "$T/argv.log"
rm -rf "$T"

echo "the eight 4.6 themes: the loop on AC, the still on battery, one poll each way:"
BG="$HERE/../bin/omarchy-bg-set"
P="$(mktemp -d)"; PH="$P/home"; PS="$P/stubs"; PW="$PH/Pictures/Wallpapers"
mkdir -p "$PW/loops" "$PH/.config/theme-switcher" "$PH/.local/bin" "$PS"
printf '#!/bin/bash\ncat "%s/power" 2>/dev/null\n' "$P" > "$PS/pmset"
printf '#!/bin/bash\n' > "$PS/defaults"
printf '#!/bin/bash\necho "${@: -1}" >> "%s/picture.log"\n' "$P" > "$PS/osascript"
{ printf '#!/bin/bash\n'; cat; } > "$PH/.local/bin/omarchy-video-wallpaper" <<EOF
echo "\$*" >> "$P/player.log"
[[ "\$1" == --once ]] || while :; do sleep 0.1; done
EOF
chmod +x "$PS"/* "$PH/.local/bin/omarchy-video-wallpaper"
PLAYER="$PH/.local/bin/omarchy-video-wallpaper"

for pair in catppuccin:1-totoro catppuccin-latte:1-color-fade hackerman:1-synth-scape \
            lumon:01-united-in-severance ristretto:0-launch rose-pine:1-funky-shapes \
            vantablack:0-dot-hands white:1-white; do
  theme="${pair%%:*}"; stem="${pair#*:}"
  : > "$PW/${theme}_$stem.webp"; : > "$PW/loops/${theme}_$stem.mp4"
  echo "$theme" > "$PH/.config/theme-switcher/current"

  echo "Now drawing from 'AC Power'" > "$P/power"
  : > "$P/player.log"; : > "$P/picture.log"
  env -i HOME="$PH" PATH="$PS:/usr/bin:/bin" /bin/bash "$BIN" >/dev/null 2>&1
  check "$theme: the loop plays on AC" wait_for_line "$P/player.log" "$PW/loops/${theme}_$stem.mp4"
  check "$theme: the still is the desktop picture" grep -qxF "$PW/${theme}_$stem.webp" "$P/picture.log"
  pid="$(cat "$PH/.local/state/omarchy/background-video.pid" 2>/dev/null)"

  echo "Now drawing from 'Battery Power'" > "$P/power"
  : > "$P/player.log"; : > "$P/picture.log"
  env -i HOME="$PH" PATH="$PS:/usr/bin:/bin" /bin/bash "$BG" --power
  check "$theme: one poll on battery stops the loop" wait_gone "$pid"
  check "$theme: one poll on battery sets the still" grep -qxF "$PW/${theme}_$stem.webp" "$P/picture.log"

  echo "Now drawing from 'AC Power'" > "$P/power"
  : > "$P/player.log"
  env -i HOME="$PH" PATH="$PS:/usr/bin:/bin" /bin/bash "$BG" --power
  check "$theme: one poll back on AC plays the loop" wait_for_line "$P/player.log" "$PW/loops/${theme}_$stem.mp4"
  pkill -f "$PLAYER" 2>/dev/null
  wait_gone "$pid"
done
pkill -f "$PLAYER" 2>/dev/null; rm -rf "$P"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
