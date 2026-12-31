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
  cp -R "$FIXTURE" "$H/.config/theme-switcher/cache/tokyo-night"
  : > "$H/Pictures/Wallpapers/withwall_1.jpg"
  printf 'theme = omarchy-withwall\n' > "$H/.config/ghostty/config"
  : > "$LOG"
  for cmd in osascript hs sketchybar launchctl nvim pkill; do
    printf '#!/bin/bash\necho "%s $*" >> "%s"\nexit 0\n' "$cmd" "$LOG" > "$STUBS/$cmd"
  done
  { printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
echo "osascript \$*" >> "$LOG"
while [[ \$# -gt 0 ]]; do
  if [[ "\$1" == -e ]]; then echo "\$2" >> "$T/script.log"
    [[ "\$2" == *"desktopImageURLForScreen("* ]] && cat "$T/desktop" 2>/dev/null
    shift 2
  else echo "\$1" >> "$T/argv.log"; shift; fi
done
exit 0
EOF
  printf '#!/bin/bash\n' > "$STUBS/defaults"
  printf '#!/bin/bash\ncat "$T/power" 2>/dev/null\n' > "$STUBS/pmset"
  printf '#!/bin/bash\necho "pgrep $*" >> "%s"\n[[ "$*" == *Hammerspoon* || "$*" == *sketchybar* ]]\n' "$LOG" > "$STUBS/pgrep"
  unset TEST_SSH_CONNECTION
  chmod +x "$STUBS"/*
}

run() {
  OUT="$T/out.txt"
  env -i HOME="$H" USER="$USER" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
      XDG_CONFIG_HOME="$H/.config" CLAUDE_CONFIG_DIR="$H/.claude" ${SYNC_FROM:+THEME_SYNC_FROM="$SYNC_FROM"} \
      SSH_CONNECTION="${TEST_SSH_CONNECTION:-}" \
      /bin/bash "$THEME_BIN" "$@" > "$OUT" 2>&1 < /dev/null
  CODE=$?
  LC_ALL=C sed $'s/\033\\[[0-9;]*m//g' "$OUT" > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
}

wait_for_text() {
  local i; for ((i=0; i<100; i++)); do grep -qF -- "$2" "$1" 2>/dev/null && return 0; sleep 0.01; done; return 1
}
wait_for_line() {
  local i; for ((i=0; i<100; i++)); do grep -qxF -- "$2" "$1" 2>/dev/null && return 0; sleep 0.01; done; return 1
}
wait_hs_gone() {
  local i; for ((i=0; i<200; i++)); do pgrep -f "$STUBS/hs " >/dev/null || break; sleep 0.01; done; sleep 0.05
  ! pgrep -f "$STUBS/hs " >/dev/null
}
no_alert() { wait_hs_gone && ! grep -q 'hs.alert' "$LOG"; }
no_notification() { wait_hs_gone && ! grep -q 'display notification' "$LOG"; }
no_calls() { wait_hs_gone && ! grep -qE 'hs -c|osascript' "$LOG"; }
no_push() {
  local i; for ((i=0; i<200; i++)); do pgrep -f "$THEME_BIN --herdr-push" >/dev/null || break; sleep 0.01; done; sleep 0.05
  ! pgrep -f "$THEME_BIN --herdr-push" >/dev/null && ! grep -q '^ssh' "$1"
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
check "does not set a desktop picture" bash -c "! grep -q 'setDesktopImageURL' '$LOG'"
check "shows one alert with the wallpaper message" \
  wait_for_text "$LOG" 'hs -c hs.alert.show([[Switched to nowall. No wallpaper for this theme in ~/Pictures/Wallpapers, so the previous wallpaper stays.]], 5)'
rm -rf "$T"

echo "theme with a wallpaper (bash 3.2, hotkey):"
setup; run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "writes the state file" grep -qx withwall "$H/.config/theme-switcher/current"
check "sets the wallpaper" grep -q 'fileURLWithPath(argv\[0\])' "$T/script.log"
check "passes the wallpaper path as an argument" grep -qx "$H/Pictures/Wallpapers/withwall_1.jpg" "$T/argv.log"
check "shows no alert" no_alert
check "sends no macOS notification" no_notification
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
  check "'$bad': no alert or notification" no_calls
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
wait_for() { local i; for ((i=0; i<100; i++)); do grep -qF -- "$2" "$1" 2>/dev/null && return 0; sleep 0.02; done; return 1; }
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
: > "$LOG"; SYNC_FROM=otherhost run withwall
check "a theme from another machine is not echoed back" no_push "$LOG"
run --herdr-sync off
check "the toggle turns off" test ! -e "$H/.config/theme-switcher/herdr-sync"
: > "$LOG"; run nowall
check "sync off: no push" no_push "$LOG"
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
  printf '# {{ background }} {{ accent }} {{ accent_rgb }} {{ mix accent background 20%% }}\n' > "$UP/default/themed/$t"
done
cp "$FIXTURE/colors.toml" "$UP/themes/pinned/colors.toml"
cp "$FIXTURE/colors.toml" "$UP/themes/bad;name/colors.toml"
mkdir -p "$UP/themes/catppuccin" "$UP/themes/gone" "$UP/themes/gruvbox/backgrounds"
cp "$FIXTURE/colors.toml" "$UP/themes/catppuccin/colors.toml"
cp "$FIXTURE/colors.toml" "$UP/themes/gone/colors.toml"
cp "$FIXTURE/colors.toml" "$UP/themes/gruvbox/colors.toml"
for t in kanagawa lupine solitude; do mkdir -p "$UP/themes/$t"; cp "$FIXTURE/colors.toml" "$UP/themes/$t/colors.toml"; done
mkdir -p "$UP/themes/emptyaccent"
{ printf 'accent = ""\n'; grep -v '^accent[[:space:]]*=' "$FIXTURE/colors.toml"; } > "$UP/themes/emptyaccent/colors.toml"
mkdir -p "$UP/themes/alacritty"
C='#'
{
  printf 'colors.selection.background = "#313244"\n'
  printf 'colors.normal.blue = "#89b4fa" %s trailing comment\n' "$C"
  cat <<'EOF'
[colors.primary]
background = "#1e1e2e"
foreground = '#cdd6f4'

[colors.normal]
black = "0x11111b"
red = "#f38ba8"
green = 0xa6e3a1
yellow = "#f9e2af"
magenta = "#f5c2e7"
cyan = "#94e2d5"
white = "#bac2de"

[colors.bright]
black = "#585b70"
red = "#f38ba8"
EOF
} > "$UP/themes/alacritty/alacritty.toml"
mkdir -p "$UP/themes/partial"
cat > "$UP/themes/partial/alacritty.toml" <<'EOF'
[colors.normal]
black = "#000000"
red = "#ff0000"
green = "#00ff00"
yellow = "#ffff00"
blue = "#0000ff"
magenta = "#ff00ff"
cyan = "#00ffff"
EOF
mkdir -p "$UP/themes/nothing"
printf 'nothing\n' > "$UP/themes/nothing/readme.txt"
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
LOOPS_PIN="$(git -C "$LO" rev-parse HEAD)"
echo later > "$LO/pinned/2-later.mp4"
gl add -A; gl commit -qm later
gl config uploadpack.allowFilter true; gl config uploadpack.allowAnySHA1InWant true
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
check "loops come from the commit pinned in OMARCHY_LOOPS_COMMIT, not the branch head (#203)" \
  test ! -e "$H/Pictures/Wallpapers/loops/pinned_2-later.mp4"
check "a loop is not a wallpaper of its own" test ! -e "$H/Pictures/Wallpapers/catppuccin_1-totoro.mp4"
check "syncs the Gruvbox intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/gruvbox_1-the-backwater.mp4"
check "syncs the Kanagawa intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/kanagawa_1-kanagawa.mp4"
check "syncs the Lupine intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/lupine_01-cherry-blossom-bokeh.mp4"
check "syncs the Solitude intro (Omarchy 4.6)" test -f "$H/Pictures/Wallpapers/intros/solitude_1-on-pole.mp4"
check "takes the intros at the pinned commit" test ! -e "$H/Pictures/Wallpapers/intros/kanagawa_2-later.mp4"
check "does not bring back a removed theme" test ! -e "$H/.config/theme-switcher/cache/gone"
check "syncs a theme with only alacritty.toml" test -f "$H/.config/theme-switcher/cache/alacritty/colors.toml"
check "the alacritty-only theme is not reported skipped" bash -c "! grep -qE 'alacritty.*skipped' '$T/sync.txt'"
check "the alacritty palette maps the normal colours" bash -c '
  f="$1/alacritty/colors.toml"
  grep -qx "color0 = \"#1e1e2e\"" "$f" && grep -qx "color1 = \"#f38ba8\"" "$f" \
    && grep -qx "color2 = \"#a6e3a1\"" "$f" && grep -qx "color4 = \"#89b4fa\"" "$f" \
    && grep -qx "color7 = \"#cdd6f4\"" "$f"' _ "$H/.config/theme-switcher/cache"
check "the alacritty palette maps background and foreground" bash -c '
  f="$1/alacritty/colors.toml"
  grep -qx "background = \"#1e1e2e\"" "$f" && grep -qx "foreground = \"#cdd6f4\"" "$f"' _ "$H/.config/theme-switcher/cache"
check "the alacritty palette maps accent and selection" bash -c '
  f="$1/alacritty/colors.toml"
  grep -qx "accent = \"#89b4fa\"" "$f" && grep -qx "selection = \"#313244\"" "$f"' _ "$H/.config/theme-switcher/cache"
check "the alacritty palette fills bright colours from normal" bash -c '
  f="$1/alacritty/colors.toml"
  grep -qx "color8 = \"#585b70\"" "$f" && grep -qx "color9 = \"#f38ba8\"" "$f" \
    && grep -qx "color10 = \"#a6e3a1\"" "$f" && grep -qx "color15 = \"#bac2de\"" "$f"' _ "$H/.config/theme-switcher/cache"
check "the alacritty theme renders every template" bash -c '
  d="$1/alacritty"
  for f in btop.theme neovim.lua claude.json obsidian.css; do
    grep -q "^# #1e1e2e #89b4fa 137,180,250 " "$d/$f" || exit 1
  done' _ "$H/.config/theme-switcher/cache"
check "the alacritty theme renders the ghostty theme" \
  grep -q '^# #1e1e2e #89b4fa 137,180,250 ' "$H/.config/ghostty/themes/omarchy-alacritty"
check "skips a theme whose alacritty.toml lacks a normal colour" test ! -e "$H/.config/theme-switcher/cache/partial"
check "says the partial alacritty theme is skipped" grep -q 'partial.*skipped' "$T/sync.txt"
check "skips a theme with neither colours file" test ! -e "$H/.config/theme-switcher/cache/nothing"
check "says the empty theme is skipped" grep -q 'nothing.*skipped' "$T/sync.txt"
check "an empty accent renders every template with the blue fallback" bash -c '
  d="$1/emptyaccent"
  for f in btop.theme neovim.lua claude.json obsidian.css; do
    grep -q "^# #111c18 #509475 80,148,117 " "$d/$f" || exit 1
  done' _ "$H/.config/theme-switcher/cache"
check "the empty accent renders the ghostty theme" \
  grep -q '^# #111c18 #509475 80,148,117 ' "$H/.config/ghostty/themes/omarchy-emptyaccent"
check "the empty accent leaves no empty value in rendered output" \
  bash -c "! grep -q '  ' '$H/.config/theme-switcher/cache/emptyaccent/btop.theme'"
check "the empty accent switch leaves no traceback" bash -c "! grep -q Traceback '$T/sync.txt'"
check "Catppuccin: Neovim gets catppuccin-mocha (omacom/omarchy#12864)" \
  grep -q '"catppuccin-mocha"' "$H/.config/theme-switcher/cache/catppuccin/neovim.lua"
check "Catppuccin: no catppuccin-nvim left" bash -c "! grep -q catppuccin-nvim '$H/.config/theme-switcher/cache/catppuccin/neovim.lua'"
[[ "$CODE" -eq 0 ]] || cat "$T/sync.txt"
run gruvbox
check "a switch to Gruvbox plays the intro it synced" \
  wait_for_line "$T/player.log" "--once $H/Pictures/Wallpapers/intros/gruvbox_1-the-backwater.mp4"
run alacritty
check "a switch to the alacritty-only theme exits 0" test "$CODE" -eq 0
check "the alacritty theme writes its sketchybar accent" \
  grep -qx 'export ACCENT="0xff89b4fa"' "$H/.config/sketchybar/colors.sh"
check "the alacritty theme writes its sketchybar background" \
  grep -qx 'export BG="0xff1e1e2e"' "$H/.config/sketchybar/colors.sh"
run emptyaccent
check "a switch to a theme with an empty accent exits 0" test "$CODE" -eq 0
check "the empty accent switch leaves no traceback" bash -c "! grep -q Traceback '$OUT'"
check "the empty accent falls back to blue in sketchybar" \
  grep -qx 'export ACCENT="0xff509475"' "$H/.config/sketchybar/colors.sh"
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
check "sets the wallpaper" grep -q 'fileURLWithPath(argv\[0\])' "$T/script.log"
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

echo "a theme switch changes the wallpaper when System Events is denied:"
setup
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
[[ "\$*" == *"System Events"* ]] && exit 1
[[ "\$*" == *"desktopImageURLForScreen("* ]] && { cat "$T/desktop"; exit 0; }
[[ "\$*" == *"setDesktopImageURL"* ]] && echo "\${@: -1}" > "$T/desktop"
exit 0
EOF
chmod +x "$STUBS/osascript"
echo "$H/Pictures/Wallpapers/other_1.jpg" > "$T/desktop"
run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "the desktop shows the new theme's wallpaper" grep -qxF "$H/Pictures/Wallpapers/withwall_1.jpg" "$T/desktop"
rm -rf "$T"

echo "a wallpaper that cannot be read is still changed:"
setup
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
[[ "\$*" == *"desktopImageURLForScreen("* ]] && exit 1
[[ "\$*" == *"setDesktopImageURL"* ]] && echo "\${@: -1}" > "$T/desktop"
exit 0
EOF
chmod +x "$STUBS/osascript"
run withwall
check "the desktop shows the new theme's wallpaper" grep -qxF "$H/Pictures/Wallpapers/withwall_1.jpg" "$T/desktop"
rm -rf "$T"

echo "a wallpaper macOS refuses is said, not claimed:"
setup
{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<EOF
[[ "\$*" == *"setDesktopImageURL"* ]] && exit 1
exit 0
EOF
chmod +x "$STUBS/osascript"
run withwall
check "the switch still finishes" grep -q '^done\.' "$OUT"
check "says the wallpaper did not change" grep -q 'could not switch to withwall_1.jpg' "$OUT"
rm -rf "$T"

echo "a theme typed in title case resolves to its slug (omacom/omarchy#19485):"
setup; run "Tokyo Night"
check "exits 0" test "$CODE" -eq 0
check "writes the resolved name to state" grep -qx tokyo-night "$H/.config/theme-switcher/current"
check "the header names the resolved slug" grep -q 'Switching to tokyo-night' "$OUT"
check "the done line names the resolved slug" grep -q 'use tokyo-night immediately' "$OUT"
check "the output never echoes the raw title-case name" bash -c "! grep -q 'Tokyo Night' '$OUT'"
rm -rf "$T"

echo "theme --appearance resolves a title-case name:"
setup; run --appearance tokyo-night; SLUG_OUT="$(cat "$OUT")"
setup; run --appearance "Tokyo Night"
check "exits 0" test "$CODE" -eq 0
check "prints the same appearance as the slug" test "$(cat "$OUT")" = "$SLUG_OUT"
check "prints the theme appearance" grep -qxE 'light|dark' "$OUT"
rm -rf "$T"

echo "theme --remove resolves a title-case name:"
setup; echo withwall > "$H/.config/theme-switcher/current"
run --remove "Tokyo Night"
check "exits 0" test "$CODE" -eq 0
check "deletes the resolved cache dir" test ! -e "$H/.config/theme-switcher/cache/tokyo-night"
check "remembers the resolved slug" grep -qx tokyo-night "$H/.config/theme-switcher/removed"
setup; echo tokyo-night > "$H/.config/theme-switcher/current"
run --remove "Tokyo Night"
check "refuses the current theme" test "$CODE" -ne 0
check "keeps the current theme" test -d "$H/.config/theme-switcher/cache/tokyo-night"
rm -rf "$T"

echo "an unknown title-case theme is still refused:"
setup; run "No Such Theme"
check "exits 1" test "$CODE" -eq 1
check "says unknown with the resolved slug" grep -q 'unknown theme: no-such-theme' "$OUT"
check "lists the installed themes" grep -q 'Installed themes:' "$OUT"
check "writes no state" test ! -s "$H/.config/theme-switcher/current"
rm -rf "$T"

echo "a local session reloads the bar through sketchybar:"
setup; run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "calls sketchybar --reload" grep -qx 'sketchybar --reload' "$LOG"
check "prints the reloaded line" grep -q 'sketchybar ↻ reloaded' "$OUT"
check "does not use launchctl" bash -c "! grep -q '^launchctl' '$LOG'"
rm -rf "$T"

echo "a bar reload that fails fails soft (omarchy4mac#285):"
setup
printf '#!/bin/bash\necho "sketchybar $*" >> "%s"\nexit 1\n' "$LOG" > "$STUBS/sketchybar"
chmod +x "$STUBS/sketchybar"
run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "says the bar picks the theme up on its next launch" grep -q 'picks the theme up on its next launch' "$OUT"
check "prints no reloaded line" bash -c "! grep -q 'sketchybar ↻ reloaded' '$OUT'"
rm -rf "$T"

echo "a theme set over SSH restarts the bar in the GUI launchd domain (omarchy4mac#285):"
setup; TEST_SSH_CONNECTION="192.0.2.1 50000 192.0.2.2 22"; run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "restarts the bar through launchctl in the GUI domain" grep -qx "launchctl kickstart -k gui/$(id -u)/homebrew.mxcl.sketchybar" "$LOG"
check "does not call sketchybar --reload" bash -c "! grep -q 'sketchybar --reload' '$LOG'"
check "writes the sketchybar palette" grep -qx '  sketchybar → palette regenerated' "$OUT"
check "prints the reloaded line" grep -q 'sketchybar ↻ reloaded' "$OUT"
rm -rf "$T"

echo "an SSH restart that fails fails soft (omarchy4mac#285):"
setup; TEST_SSH_CONNECTION="192.0.2.1 50000 192.0.2.2 22"
printf '#!/bin/bash\necho "launchctl $*" >> "%s"\nexit 1\n' "$LOG" > "$STUBS/launchctl"
chmod +x "$STUBS/launchctl"
run withwall
check "exits 0" test "$CODE" -eq 0
check "runs to the end (prints done.)" grep -q '^done\.' "$OUT"
check "says the bar picks the theme up on its next launch" grep -q 'picks the theme up on its next launch' "$OUT"
check "prints no reloaded line" bash -c "! grep -q 'sketchybar ↻ reloaded' '$OUT'"
check "does not call sketchybar --reload" bash -c "! grep -q 'sketchybar --reload' '$LOG'"
rm -rf "$T"

echo "a theme switch reloads a Neovim socket the user owns (omarchy4mac#289):"
setup
mkdir -p "$T/nvim.$USER/own"
python3 -c 'import os,socket,sys; os.chdir(os.path.dirname(sys.argv[1])); s=socket.socket(socket.AF_UNIX); s.bind(os.path.basename(sys.argv[1]))' "$T/nvim.$USER/own/nvim.1.0"
run withwall
check "exits 0" test "$CODE" -eq 0
check "connects to the owned socket" grep -qF "nvim --server $T/nvim.$USER/own/nvim.1.0" "$LOG"
check "prints the reloaded line" grep -q 'neovim.*reloaded 1 running instance(s)' "$OUT"
rm -rf "$T"

echo "a theme switch skips a Neovim socket whose parent folder is not the user's (omarchy4mac#289):"
setup
mkdir -p "$T/nvim.$USER"
ln -s /tmp "$T/nvim.$USER/plant"
python3 -c 'import os,socket,sys; os.chdir(os.path.dirname(sys.argv[1])); s=socket.socket(socket.AF_UNIX); s.bind(os.path.basename(sys.argv[1]))' "$T/nvim.$USER/plant/nvim.$$.0"
run withwall
check "exits 0" test "$CODE" -eq 0
check "does not connect to the foreign socket" bash -c "! grep -q '^nvim ' '$LOG'"
check "prints no reloaded line" bash -c "! grep -q 'neovim.*reloaded' '$OUT'"
rm -f "/tmp/nvim.$$.0"
rm -rf "$T"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
