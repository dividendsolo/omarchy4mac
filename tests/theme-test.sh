#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
THEME_BIN="${THEME_BIN:-$HERE/../bin/theme}"
FIXTURE="$HERE/fixtures/theme-cache/jade"
fails=0

setup() {
  T="$(mktemp -d)"
  H="$T/home"; STUBS="$T/stubs"; LOG="$T/calls.log"
  mkdir -p "$H/.config/theme-switcher/cache" "$H/Pictures/Wallpapers" \
           "$H/.config/ghostty/themes" "$H/.claude" "$H/.config/sketchybar" "$STUBS"
  cp -R "$FIXTURE" "$H/.config/theme-switcher/cache/withwall"
  cp -R "$FIXTURE" "$H/.config/theme-switcher/cache/nowall"
  : > "$H/Pictures/Wallpapers/withwall_1.jpg"
  printf 'theme = omarchy-withwall\n' > "$H/.config/ghostty/config"
  : > "$LOG"
  for cmd in osascript hs sketchybar nvim pkill; do
    printf '#!/bin/bash\necho "%s $*" >> "%s"\nexit 0\n' "$cmd" "$LOG" > "$STUBS/$cmd"
  done
  { printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
echo "osascript \$*" >> "$LOG"
while [[ \$# -gt 0 ]]; do
  if [[ "\$1" == -e ]]; then echo "\$2" >> "$T/script.log"
    [[ "\$2" == *"get picture"* ]] && cat "$T/desktop" 2>/dev/null
    shift 2
  else echo "\$1" >> "$T/argv.log"; shift; fi
done
exit 0
EOF
  printf '#!/bin/bash\n' > "$STUBS/defaults"
  printf '#!/bin/bash\ncat "$T/power" 2>/dev/null\n' > "$STUBS/pmset"
  printf '#!/bin/bash\necho "pgrep $*" >> "%s"\n[[ "$*" == *Hammerspoon* ]]\n' "$LOG" > "$STUBS/pgrep"
  chmod +x "$STUBS"/*
}

run() {
  OUT="$T/out.txt"
  env -i HOME="$H" USER="$USER" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
      XDG_CONFIG_HOME="$H/.config" CLAUDE_CONFIG_DIR="$H/.claude" ${SYNC_FROM:+THEME_SYNC_FROM="$SYNC_FROM"} \
      /bin/bash "$THEME_BIN" "$@" > "$OUT" 2>&1 < /dev/null
  CODE=$?
  sleep 0.3
  LC_ALL=C sed $'s/\033\\[[0-9;]*m//g' "$OUT" > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
}

check() {
  local d="$1"; shift
  if "$@"; then echo "  ok    $d"; else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}

echo "theme with no wallpaper (bash 3.2, hotkey):"
setup; run nowall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "writes the state file" grep -qx nowall "$H/.config/theme-switcher/current"
check "points Ghostty at the theme" grep -qx 'theme = omarchy-nowall' "$H/.config/ghostty/config"
check "does not set a desktop picture" bash -c "! grep -q 'set picture' '$LOG'"
check "shows one alert with the wallpaper message" \
  grep -qF 'hs -c hs.alert.show([[Switched to nowall. No wallpaper for this theme in ~/Pictures/Wallpapers, so the previous wallpaper stays.]], 5)' "$LOG"
rm -rf "$T"

echo "theme with a wallpaper (bash 3.2, hotkey):"
setup; run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "writes the state file" grep -qx withwall "$H/.config/theme-switcher/current"
check "sets the wallpaper" grep -q 'set picture of every desktop to item 1 of argv' "$T/script.log"
check "passes the wallpaper path as an argument" grep -qx "$H/Pictures/Wallpapers/withwall_1.jpg" "$T/argv.log"
check "shows no alert" bash -c "! grep -q 'hs.alert' '$LOG'"
check "sends no macOS notification" bash -c "! grep -q 'display notification' '$LOG'"
rm -rf "$T"

echo "terminal output:"
setup; run withwall
check "Ghostty line says open windows reload through Hammerspoon" \
  grep -q 'ghostty  open windows reload through Hammerspoon' "$OUT"
check "no 'new windows only' line" bash -c "! grep -q 'new windows only' '$OUT'"
rm -rf "$T"

echo "theme name with shell, Lua or AppleScript metacharacters (#45):"
for bad in 'bad]]os.exit()--' 'bad"name' 'bad;id' 'bad$(id)'; do
  setup; mkdir -p "$H/.config/theme-switcher/cache/$bad"; run "$bad"
  check "refuses '$bad'" test "$CODE" -ne 0
  check "'$bad': says the name is invalid" grep -q 'invalid theme name' "$OUT"
  check "'$bad': no alert or notification" bash -c "! grep -qE 'hs -c|osascript' '$LOG'"
  check "'$bad': state file untouched" bash -c "! grep -q bad '$H/.config/theme-switcher/current' 2>/dev/null"
  rm -rf "$T"
done

echo "wallpaper file name with a quote reaches osascript as an argument (#50):"
setup; rm "$H/Pictures/Wallpapers/withwall_1.jpg"
BADWALL="$H/Pictures/Wallpapers/withwall_x\" & (do shell script \"id\") & \".jpg"
: > "$BADWALL"; run withwall
check "exits 0" test "$CODE" -eq 0
check "no wallpaper path in the script text" bash -c "[[ -s '$T/script.log' ]] && ! grep -q Wallpapers '$T/script.log'"
check "passes the path as an argument" grep -qxF "$BADWALL" "$T/argv.log"
rm -rf "$T"

echo "each theme reopens with its last wallpaper (omacom/omarchy#7718):"
setup; rm "$H/Pictures/Wallpapers/withwall_1.jpg"
for i in 1 2 3 4 5; do : > "$H/Pictures/Wallpapers/withwall_$i.jpg"; done
echo withwall > "$H/.config/theme-switcher/current"
echo "$H/Pictures/Wallpapers/withwall_4.jpg" > "$T/desktop"
run nowall
check "remembers the outgoing theme's wallpaper" \
  grep -qx "$H/Pictures/Wallpapers/withwall_4.jpg" "$H/.config/theme-switcher/backgrounds/withwall"
echo /Library/Desktop\ Pictures/Sonoma.heic > "$T/desktop"
for i in 1 2 3; do
  : > "$T/argv.log"; run withwall
  check "switch back $i sets the remembered wallpaper" grep -qx "$H/Pictures/Wallpapers/withwall_4.jpg" "$T/argv.log"
  echo nowall > "$H/.config/theme-switcher/current"
done
check "the cycler starts from the remembered wallpaper" grep -qx 3 "$H/.cache/omarchy-wallpaper-index-withwall"
check "an outside picture is remembered too" grep -qx "/Library/Desktop Pictures/Sonoma.heic" "$H/.config/theme-switcher/backgrounds/nowall"
rm "$H/Pictures/Wallpapers/withwall_4.jpg"; : > "$T/argv.log"; run withwall
check "a deleted remembered wallpaper falls back to another of the theme" \
  grep -qE "^$H/Pictures/Wallpapers/withwall_[1235]\.jpg$" "$T/argv.log"
echo "$H/Pictures/Wallpapers/withwall_4.jpg" > "$T/desktop"
echo nowall > "$H/.config/theme-switcher/current"; run withwall
check "a picture left from another theme is not remembered for the outgoing one" \
  bash -c "! grep -q withwall_4 '$H/.config/theme-switcher/backgrounds/nowall'"
rm -rf "$T"

echo "theme --remove deletes a theme (omacom/omarchy#14713):"
setup; echo withwall > "$H/.config/theme-switcher/current"
: > "$H/.config/ghostty/themes/omarchy-nowall"
mkdir -p "$H/.config/btop/themes"; : > "$H/.config/btop/themes/omarchy-nowall.theme"
run --remove nowall
check "exits 0" test "$CODE" -eq 0
check "deletes the cached theme" test ! -e "$H/.config/theme-switcher/cache/nowall"
check "deletes its Ghostty theme" test ! -e "$H/.config/ghostty/themes/omarchy-nowall"
check "deletes its btop theme" test ! -e "$H/.config/btop/themes/omarchy-nowall.theme"
check "remembers it so --sync skips it" grep -qx nowall "$H/.config/theme-switcher/removed"
run --remove withwall
check "refuses the current theme" test "$CODE" -ne 0
check "keeps the current theme" test -d "$H/.config/theme-switcher/cache/withwall"
run --remove 'bad;id'
check "refuses an invalid name" test "$CODE" -ne 0
run --remove nosuch
check "refuses an unknown theme" test "$CODE" -ne 0
rm -rf "$T"

echo "herdr theme sync (omacom/omarchy#13430):"
herdr_setup() {
  setup
  printf '#!/bin/bash\n[[ "$*" == "machine list" ]] && printf "1\\tbox\\tme@box\\tmain\\tenabled\\n2\\toff\\tme@off\\tmain\\tdisabled\\n"\nexit 0\n' > "$STUBS/herdr"
  R="$T/remote"; mkdir -p "$R/.local/bin" "$R/.config/theme-switcher"
  printf '#!/bin/bash\necho "remote-theme $* from=$THEME_SYNC_FROM" >> "%s"\n' "$T/remote.log" > "$R/.local/bin/theme"
  { printf '#!/bin/bash\n'; cat; } > "$STUBS/ssh" <<EOF
echo "ssh \$*" >> "$LOG"
HOME="$R" /bin/bash -s
EOF
  chmod +x "$STUBS"/* "$R/.local/bin/theme"
}
wait_for() { local i; for i in 1 2 3 4 5 6 7 8 9 10; do [[ -s "$1" ]] && grep -q "$2" "$1" && return 0; sleep 0.3; done; return 1; }
herdr_setup; touch "$R/.config/theme-switcher/herdr-sync"
run --herdr-sync on
check "the toggle turns on" test -f "$H/.config/theme-switcher/herdr-sync"
run withwall
check "the switch still exits 0" test "$CODE" -eq 0
wait_for "$H/.local/state/omarchy4mac/theme-herdr.log" "me@box"
check "pushes to the enabled machine" grep -q 'ssh .*me@box' "$LOG"
check "skips the disabled machine" bash -c "! grep -q 'me@off' '$LOG'"
check "the remote switches with THEME_SYNC_FROM set" grep -qE '^remote-theme withwall from=.+' "$T/remote.log"
check "logs one result line" grep -q 'me@box: set withwall' "$H/.local/state/omarchy4mac/theme-herdr.log"
rm -f "$R/.config/theme-switcher/herdr-sync"; run nowall
wait_for "$H/.local/state/omarchy4mac/theme-herdr.log" "sync is off"
check "a remote with sync off stays put" bash -c "! grep -q 'remote-theme nowall' '$T/remote.log'"
check "logs that the remote's sync is off" grep -q 'me@box: theme sync is off' "$H/.local/state/omarchy4mac/theme-herdr.log"
: > "$LOG"; SYNC_FROM=otherhost run withwall; sleep 1
check "a theme from another machine is not echoed back" bash -c "! grep -q '^ssh' '$LOG'"
run --herdr-sync off
check "the toggle turns off" test ! -e "$H/.config/theme-switcher/herdr-sync"
: > "$LOG"; run nowall; sleep 1
check "sync off: no push" bash -c "! grep -q '^ssh' '$LOG'"
rm -rf "$T"
herdr_setup; touch "$R/.config/theme-switcher/herdr-sync"
printf '#!/bin/bash\n[[ "$*" == "machine list" ]] && printf "1\\tdown\\tme@down\\tmain\\tenabled\\n2\\tbox\\tme@box\\tmain\\tenabled\\n"\nexit 0\n' > "$STUBS/herdr"
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/ssh" <<EOF
echo "ssh \$*" >> "$LOG"
[[ "\$*" == *me@down* ]] && { cat >/dev/null; echo "ssh: connect to host down: Operation timed out" >&2; exit 255; }
HOME="$R" /bin/bash -s
EOF
chmod +x "$STUBS"/*
run --herdr-sync on; run withwall
wait_for "$H/.local/state/omarchy4mac/theme-herdr.log" "me@box"
check "an unreachable machine is logged" grep -q 'me@down: unreachable' "$H/.local/state/omarchy4mac/theme-herdr.log"
check "the next machine still gets the theme" grep -q 'me@box: set withwall' "$H/.local/state/omarchy4mac/theme-herdr.log"
rm -rf "$T"

echo "theme --sync takes the commit pinned in OMARCHY_COMMIT (#45):"
setup
UP="$T/upstream"; UPI="$T/intros"
mkdir -p "$UP/default/themed" "$UP/themes/pinned" "$UP/themes/bad;name" "$UPI/gruvbox" "$UPI/kanagawa" "$UPI/lupine" "$UPI/solitude"
for t in btop.theme.tpl ghostty.conf.tpl neovim.lua.tpl claude.json.tpl obsidian.css.tpl; do
  echo "# {{ background }}" > "$UP/default/themed/$t"
done
cp "$FIXTURE/colors.toml" "$UP/themes/pinned/colors.toml"
cp "$FIXTURE/colors.toml" "$UP/themes/bad;name/colors.toml"
mkdir -p "$UP/themes/catppuccin" "$UP/themes/gone" "$UP/themes/gruvbox/backgrounds"
cp "$FIXTURE/colors.toml" "$UP/themes/catppuccin/colors.toml"
cp "$FIXTURE/colors.toml" "$UP/themes/gone/colors.toml"
cp "$FIXTURE/colors.toml" "$UP/themes/gruvbox/colors.toml"
for t in kanagawa lupine solitude; do mkdir -p "$UP/themes/$t"; cp "$FIXTURE/colors.toml" "$UP/themes/$t/colors.toml"; done
printf 'return {\n  { "catppuccin/nvim", name = "catppuccin" },\n  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin-nvim" } },\n}\n' > "$UP/themes/catppuccin/neovim.lua"
echo gone > "$H/.config/theme-switcher/removed"
mkdir -p "$UP/themes/pinned/backgrounds"
echo ok > "$UP/themes/pinned/backgrounds/1-ok.jpg"
echo bad > "$UP/themes/pinned/backgrounds/bad 'name' & \$(id).jpg"
mkdir -p "$UP/themes/pinned/backgrounds/intros"
echo video > "$UP/themes/pinned/backgrounds/intros/1-ok.mp4"
echo still > "$UP/themes/gruvbox/backgrounds/1-the-backwater.jpg"
echo intro > "$UPI/gruvbox/1-the-backwater.mp4"
echo intro > "$UPI/kanagawa/1-kanagawa.mp4"
echo intro > "$UPI/lupine/01-cherry-blossom-bokeh.mp4"
echo intro > "$UPI/solitude/1-on-pole.mp4"
LO="$T/loops-repo"; mkdir -p "$LO/pinned"
echo loop > "$LO/pinned/1-ok.mp4"
for pair in catppuccin:1-totoro catppuccin-latte:1-color-fade hackerman:1-synth-scape \
            lumon:01-united-in-severance ristretto:0-launch rose-pine:1-funky-shapes \
            vantablack:0-dot-hands white:1-white; do
  k="${pair%%:*}"; mkdir -p "$UP/themes/$k" "$LO/$k"
  cp "$FIXTURE/colors.toml" "$UP/themes/$k/colors.toml"
  echo loop > "$LO/$k/${pair#*:}.mp4"
done
g() { git -C "$UP" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
gi() { git -C "$UPI" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
gl() { git -C "$LO" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
g init -q -b quattro; g add -A; g commit -qm pinned
PIN="$(git -C "$UP" rev-parse HEAD)"
mkdir -p "$UP/themes/later"; cp "$FIXTURE/colors.toml" "$UP/themes/later/colors.toml"
g add -A; g commit -qm later
g config uploadpack.allowFilter true; g config uploadpack.allowAnySHA1InWant true
gi init -q -b main; gi add -A; gi commit -qm intros
IPIN="$(git -C "$UPI" rev-parse HEAD)"
echo intro > "$UPI/kanagawa/2-later.mp4"; gi add -A; gi commit -qm later
gi config uploadpack.allowFilter true; gi config uploadpack.allowAnySHA1InWant true
gl init -q -b main; gl add -A; gl commit -qm loops
gl config uploadpack.allowFilter true; gl config uploadpack.allowAnySHA1InWant true
LOOPS_PIN="$(git -C "$LO" rev-parse HEAD)"
echo loop > "$LO/pinned/2-after-the-pin.mp4"
echo loop > "$LO/catppuccin/2-after-the-pin.mp4"
gl add -A; gl commit -qm after-the-pin
mkdir -p "$T/repo/bin" "$H/.local/bin"
cp "$THEME_BIN" "$T/repo/bin/theme"
echo "$PIN" > "$T/repo/OMARCHY_COMMIT"; echo "$IPIN" > "$T/repo/OMARCHY_INTROS_COMMIT"
echo "$LOOPS_PIN" > "$T/repo/OMARCHY_LOOPS_COMMIT"
ln -s "$T/repo/bin/theme" "$H/.local/bin/theme"
printf '#!/bin/bash\necho "$*" >> "%s"\nexit 0\n' "$T/player.log" > "$H/.local/bin/omarchy-video-wallpaper"
chmod +x "$H/.local/bin/omarchy-video-wallpaper"
env -i HOME="$H" USER="$USER" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    XDG_CONFIG_HOME="$H/.config" CLAUDE_CONFIG_DIR="$H/.claude" \
    GIT_CONFIG_COUNT=3 GIT_CONFIG_KEY_0="url.file://$UP.insteadOf" \
    GIT_CONFIG_VALUE_0="https://github.com/omacom/omarchy.git" \
    GIT_CONFIG_KEY_1="url.file://$UPI.insteadOf" \
    GIT_CONFIG_VALUE_1="https://github.com/omacom/omarchy-themes-intros.git" \
    GIT_CONFIG_KEY_2="url.file://$LO.insteadOf" \
    GIT_CONFIG_VALUE_2="https://github.com/omacom/omarchy-themes-loops.git" \
    /bin/bash "$H/.local/bin/theme" --sync > "$T/sync.txt" 2>&1 < /dev/null
CODE=$?
check "sync exits 0" test "$CODE" -eq 0
check "syncs the theme at the pinned commit" test -f "$H/.config/theme-switcher/cache/pinned/colors.toml"
check "does not take the branch head" test ! -e "$H/.config/theme-switcher/cache/later"
check "skips an upstream theme with an invalid name" test ! -e "$H/.config/theme-switcher/cache/bad;name"
check "syncs a background with a valid name" test -f "$H/Pictures/Wallpapers/pinned_1-ok.jpg"
check "skips a background with an invalid name (#50)" bash -c "! ls '$H/Pictures/Wallpapers' | grep -q bad"
check "syncs a theme intro that sits beside its still" test -f "$H/Pictures/Wallpapers/intros/pinned_1-ok.mp4"
check "an intro is not a wallpaper of itself" test ! -e "$H/Pictures/Wallpapers/pinned_1-ok.mp4"
check "syncs the still's loop (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/loops/pinned_1-ok.mp4"
check "the eight themes get their loop next to their still" bash -c '
  for pair in catppuccin:1-totoro catppuccin-latte:1-color-fade hackerman:1-synth-scape \
              lumon:01-united-in-severance ristretto:0-launch rose-pine:1-funky-shapes \
              vantablack:0-dot-hands white:1-white; do
    [[ -f "$1/loops/${pair%%:*}_${pair#*:}.mp4" ]] || exit 1
  done' _ "$H/Pictures/Wallpapers"
check "a loop is not a wallpaper of its own" test ! -e "$H/Pictures/Wallpapers/catppuccin_1-totoro.mp4"
check "does not take a loop added to the remote after the pin" \
  test ! -e "$H/Pictures/Wallpapers/loops/pinned_2-after-the-pin.mp4"
check "does not take a loop added to a synced theme after the pin" \
  test ! -e "$H/Pictures/Wallpapers/loops/catppuccin_2-after-the-pin.mp4"
check "syncs the Gruvbox intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/gruvbox_1-the-backwater.mp4"
check "syncs the Kanagawa intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/kanagawa_1-kanagawa.mp4"
check "syncs the Lupine intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/lupine_01-cherry-blossom-bokeh.mp4"
check "syncs the Solitude intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/solitude_1-on-pole.mp4"
check "takes the intros at the pinned commit" test ! -e "$H/Pictures/Wallpapers/intros/kanagawa_2-later.mp4"
check "does not bring back a removed theme" test ! -e "$H/.config/theme-switcher/cache/gone"
check "Catppuccin: Neovim gets catppuccin-mocha (omacom/omarchy#12864)" \
  grep -q '"catppuccin-mocha"' "$H/.config/theme-switcher/cache/catppuccin/neovim.lua"
check "Catppuccin: no catppuccin-nvim left" bash -c "! grep -q catppuccin-nvim '$H/.config/theme-switcher/cache/catppuccin/neovim.lua'"
[[ "$CODE" -eq 0 ]] || cat "$T/sync.txt"
run gruvbox
for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s "$T/player.log" ]] && break; sleep 0.2; done
check "a switch to Gruvbox plays the intro it synced" \
  grep -qxF -- "--once $H/Pictures/Wallpapers/intros/gruvbox_1-the-backwater.mp4" "$T/player.log"
rm -rf "$H/Pictures/Wallpapers/loops" "$H/Pictures/Wallpapers/pinned_1-ok.jpg"
printf 'not-a-commit\n' > "$T/repo/OMARCHY_LOOPS_COMMIT"
env -i HOME="$H" USER="$USER" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    XDG_CONFIG_HOME="$H/.config" CLAUDE_CONFIG_DIR="$H/.claude" \
    GIT_CONFIG_COUNT=3 GIT_CONFIG_KEY_0="url.file://$UP.insteadOf" \
    GIT_CONFIG_VALUE_0="https://github.com/omacom/omarchy.git" \
    GIT_CONFIG_KEY_1="url.file://$UPI.insteadOf" \
    GIT_CONFIG_VALUE_1="https://github.com/omacom/omarchy-themes-intros.git" \
    GIT_CONFIG_KEY_2="url.file://$LO.insteadOf" \
    GIT_CONFIG_VALUE_2="https://github.com/omacom/omarchy-themes-loops.git" \
    /bin/bash "$H/.local/bin/theme" --sync > "$T/sync.txt" 2>&1 < /dev/null
check "a malformed OMARCHY_LOOPS_COMMIT: sync exits 0" test "$?" -eq 0
check "a malformed OMARCHY_LOOPS_COMMIT: no loop is written" test ! -e "$H/Pictures/Wallpapers/loops"
check "a malformed OMARCHY_LOOPS_COMMIT: the stills still land" test -f "$H/Pictures/Wallpapers/pinned_1-ok.jpg"
check "a malformed OMARCHY_LOOPS_COMMIT: the run names the pin" grep -q 'OMARCHY_LOOPS_COMMIT' "$T/sync.txt"
rm -rf "$H/Pictures/Wallpapers/loops" "$T/repo/OMARCHY_LOOPS_COMMIT"
env -i HOME="$H" USER="$USER" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    XDG_CONFIG_HOME="$H/.config" CLAUDE_CONFIG_DIR="$H/.claude" \
    GIT_CONFIG_COUNT=3 GIT_CONFIG_KEY_0="url.file://$UP.insteadOf" \
    GIT_CONFIG_VALUE_0="https://github.com/omacom/omarchy.git" \
    GIT_CONFIG_KEY_1="url.file://$UPI.insteadOf" \
    GIT_CONFIG_VALUE_1="https://github.com/omacom/omarchy-themes-intros.git" \
    GIT_CONFIG_KEY_2="url.file://$LO.insteadOf" \
    GIT_CONFIG_VALUE_2="https://github.com/omacom/omarchy-themes-loops.git" \
    /bin/bash "$H/.local/bin/theme" --sync > "$T/sync.txt" 2>&1 < /dev/null
check "no OMARCHY_LOOPS_COMMIT: sync exits 0" test "$?" -eq 0
check "no OMARCHY_LOOPS_COMMIT: no loop is written" test ! -e "$H/Pictures/Wallpapers/loops"
rm -rf "$H/Pictures/Wallpapers/loops" "$H/Pictures/Wallpapers/pinned_1-ok.jpg"
printf '%040d\n' 0 > "$T/repo/OMARCHY_LOOPS_COMMIT"
env -i HOME="$H" USER="$USER" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    XDG_CONFIG_HOME="$H/.config" CLAUDE_CONFIG_DIR="$H/.claude" \
    GIT_CONFIG_COUNT=3 GIT_CONFIG_KEY_0="url.file://$UP.insteadOf" \
    GIT_CONFIG_VALUE_0="https://github.com/omacom/omarchy.git" \
    GIT_CONFIG_KEY_1="url.file://$UPI.insteadOf" \
    GIT_CONFIG_VALUE_1="https://github.com/omacom/omarchy-themes-intros.git" \
    GIT_CONFIG_KEY_2="url.file://$LO.insteadOf" \
    GIT_CONFIG_VALUE_2="https://github.com/omacom/omarchy-themes-loops.git" \
    /bin/bash "$H/.local/bin/theme" --sync > "$T/sync.txt" 2>&1 < /dev/null
check "a pin the remote does not hold: sync exits 0" test "$?" -eq 0
check "a pin the remote does not hold: no loop is written" test ! -e "$H/Pictures/Wallpapers/loops"
check "a pin the remote does not hold: the stills still land" test -f "$H/Pictures/Wallpapers/pinned_1-ok.jpg"
check "a pin the remote does not hold: the run names the pin" grep -q 'OMARCHY_LOOPS_COMMIT' "$T/sync.txt"
rm "$T/repo/OMARCHY_INTROS_COMMIT"
env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    /bin/bash "$H/.local/bin/theme" --sync > "$T/sync.txt" 2>&1 < /dev/null
check "no OMARCHY_INTROS_COMMIT: sync refuses" test "$?" -ne 0
echo "$IPIN" > "$T/repo/OMARCHY_INTROS_COMMIT"
rm "$T/repo/OMARCHY_COMMIT"
env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    /bin/bash "$H/.local/bin/theme" --sync > "$T/sync.txt" 2>&1 < /dev/null
check "no OMARCHY_COMMIT: sync refuses" test "$?" -ne 0
rm -rf "$T"

echo "theme run through its ~/.local/bin link finds its helpers in the repo (2026-11-12):"
setup
mkdir -p "$H/.local/bin"; ln -s "$(cd "$(dirname "$THEME_BIN")" && pwd)/$(basename "$THEME_BIN")" "$H/.local/bin/theme"
THEME_BIN_SAVED="$THEME_BIN"; THEME_BIN="$H/.local/bin/theme"; run withwall; THEME_BIN="$THEME_BIN_SAVED"
check "exits 0" test "$CODE" -eq 0
check "no missing helper" bash -c "! grep -q 'No such file' '$OUT'"
check "sets the wallpaper" grep -q 'set picture of every desktop to item 1 of argv' "$T/script.log"
rm -rf "$T"

echo "hermes skin: one write for every profile, no hermes per profile (2026-11-12):"
setup
mkdir -p "$H/.local/bin"
printf '#!/bin/bash\necho "hermes $*" >> "%s"\nexit 0\n' "$LOG" > "$H/.local/bin/hermes"; chmod +x "$H/.local/bin/hermes"
printf 'model:\n  default: x\ndisplay:\n  compact: false\n  skin: daylight\n' > "$H/.hermes-config.yaml"
mkdir -p "$H/.hermes/profiles/a" "$H/.hermes/profiles/b" "$H/.hermes/profiles/c"
cp "$H/.hermes-config.yaml" "$H/.hermes/config.yaml"
cp "$H/.hermes-config.yaml" "$H/.hermes/profiles/a/config.yaml"
printf 'display:\n  compact: true\n' > "$H/.hermes/profiles/b/config.yaml"
run withwall
check "exits 0" test "$CODE" -eq 0
check "calls hermes once, not once per profile" test "$(grep -c '^hermes ' "$LOG")" -le 1
check "the main config gets the dark skin" grep -qx '  skin: default' "$H/.hermes/config.yaml"
check "a profile with a skin gets it" grep -qx '  skin: default' "$H/.hermes/profiles/a/config.yaml"
check "a profile with no skin line gets one under display" grep -qx '  skin: default' "$H/.hermes/profiles/b/config.yaml"
check "the rest of a config stays" grep -qx '  compact: true' "$H/.hermes/profiles/b/config.yaml"
check "a profile with no config gets none" test ! -e "$H/.hermes/profiles/c/config.yaml"
check "says so" grep -q 'hermes   → default' "$OUT"
rm -rf "$T"

echo "theme random never repeats a recent theme (2026-11-12):"
setup
for n in t1 t2 t3 t4 t5; do cp -R "$FIXTURE" "$H/.config/theme-switcher/cache/$n"; done
rm -rf "$H/.config/theme-switcher/cache/withwall" "$H/.config/theme-switcher/cache/nowall"
echo true > "$T/darkmode"
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
[[ "\$*" == *"dark mode"* ]] && cat "$T/darkmode"
exit 0
EOF
chmod +x "$STUBS/osascript"
repeats=0; prev=""; prev2=""
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  run random
  cur="$(cat "$H/.config/theme-switcher/current")"
  [[ "$cur" == "$prev" || "$cur" == "$prev2" ]] && repeats=$((repeats + 1))
  prev2="$prev"; prev="$cur"
done
check "twelve random switches never repeat one of the last two themes" test "$repeats" -eq 0
mkdir "$H/.config/theme-switcher/lock"; echo 1 > "$H/.config/theme-switcher/lock/pid"
run random
check "a press during a switch picks nothing" bash -c "! grep -q 'random pick' '$OUT'"
rm -rf "$T"

echo "theme keeps the wallpaper when System Events is denied (#110):"
setup
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
echo "osascript \$*" >> "$LOG"
[[ "\$*" == *"get picture"* ]] && exit 1
while [[ \$# -gt 0 ]]; do
  if [[ "\$1" == -e ]]; then echo "\$2" >> "$T/script.log"
    [[ "\$2" == *"get picture"* ]] && cat "$T/desktop" 2>/dev/null
    shift 2
  else echo "\$1" >> "$T/argv.log"; shift; fi
done
exit 0
EOF
chmod +x "$STUBS/osascript"
echo "$H/Pictures/Wallpapers/withwall_1.jpg" > "$T/desktop"
run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "warns that System Events is denied" grep -q 'System Events permission denied' "$OUT"
check "keeps the current wallpaper" bash -c "! grep -q 'set picture' '$LOG'"
rm -rf "$T"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
