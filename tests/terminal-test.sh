#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HERE/../bin/omarchy-terminal"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

mkdir -p "$TMP/bin" "$TMP/home" "$TMP/project dir" "$TMP/Downloads" "$TMP/Desktop"

{ printf '#!/bin/bash\n'; cat; } >"$TMP/bin/aerospace" <<'SH'
echo "aerospace $*" >>"$FAKE/log"
pid=$(cat "$FAKE/app-pid")
if [[ -z $pid ]]; then exit 1; fi
case "$*" in
  "list-windows --focused --format %{app-pid}%{tab}%{app-bundle-id}")
    printf '%s\t%s\n' "$pid" "$(cat "$FAKE/app-bundle-id")" ;;
  "list-windows --focused --format %{app-pid}") printf '%s\n' "$pid" ;;
  *) exit 1 ;;
esac
SH
{ printf '#!/bin/bash\n'; cat; } >"$TMP/bin/ps" <<'SH'
cat "$FAKE/ps"
SH
{ printf '#!/bin/bash\n'; cat; } >"$TMP/bin/lsof" <<'SH'
pid=$3
echo "p$pid"; echo fcwd; grep "^$pid " "$FAKE/cwds" | cut -d' ' -f2- | sed 's/^/n/'
SH
for f in open; do
  printf '#!/bin/bash\necho "open $*" >>"$FAKE/log"\n' "$f" >"$TMP/bin/$f"
done
{ printf '#!/bin/bash\n'; cat; } >"$TMP/bin/osascript" <<'SH'
echo "osascript $*" >>"$FAKE/osascript.log"
cat "$FAKE/finder-folder"
SH
chmod +x "$TMP/bin/"*
export FAKE="$TMP" PATH="$TMP/bin:$PATH" HOME="$TMP/home"

echo 500 "$TMP/project dir" >"$TMP/cwds"
echo 700 "$TMP/Downloads" >>"$TMP/cwds"
echo 810 "$TMP/project dir" >>"$TMP/cwds"

front() {
  echo "$1" >"$TMP/app-pid"
  echo "$2" >"$TMP/app-bundle-id"
}

terminal() {
  : >"$TMP/log"
  : >"$TMP/osascript.log"
  "$BIN"
  sed -n 's/^open -na Ghostty --args --working-directory=//p' "$TMP/log"
}

echo "a terminal window:"
front 100 com.mitchellh.ghostty
cat >"$TMP/ps" <<'PS'
  100     1 S    ??       /Applications/Ghostty.app/Contents/MacOS/ghostty
  499   100 Ss+  ttys001  /usr/bin/login
  500   499 S+   ttys001  -zsh
  510   500 S+   ttys001  nvim
PS
check "a terminal's shell gives its folder" "$TMP/project dir" "$(terminal)"
check "Finder is not asked" "" "$(cat "$TMP/osascript.log")"

echo "an app with no shell of its own:"
front 200 com.brave.Browser
cat >"$TMP/ps" <<'PS'
  200     1 S    ??       /Applications/Brave.app/Contents/MacOS/Brave
  700   200 S    ??       /bin/bash
PS
check "a browser's helper shell gives HOME" "$TMP/home" "$(terminal)"

echo "a browser started from a terminal:"
cat >"$TMP/ps" <<'PS'
  200   500 S+   ttys001  /Applications/Brave.app/Contents/MacOS/Brave
  700   200 S+   ttys001  /bin/bash
PS
check "a browser started from a terminal gives HOME" "$TMP/home" "$(terminal)"

echo "a shell that leads its own session:"
front 800 org.alacritty
cat >"$TMP/ps" <<'PS'
  800     1 S    ??       /Applications/Alacritty.app/Contents/MacOS/alacritty
  810   800 Ss+  ttys004  /bin/zsh
PS
check "a shell that leads its own session gives its folder" "$TMP/project dir" "$(terminal)"

echo "no focused window:"
: >"$TMP/app-pid"
: >"$TMP/app-bundle-id"
check "no focused window gives HOME" "$TMP/home" "$(terminal)"

echo "Finder is the front app (#188):"
front 300 com.apple.finder
cat >"$TMP/ps" <<'PS'
  300     1 S    ??       /System/Library/CoreServices/Finder.app/Contents/MacOS/Finder
PS
printf '%s\n' "$TMP/project dir" >"$TMP/finder-folder"
check "the front window's folder is the terminal's folder" "$TMP/project dir" "$(terminal)"
check "Finder is asked for the front window's folder" 1 "$(grep -c 'front window' "$TMP/osascript.log")"

: >"$TMP/finder-folder"
check "no Finder window gives HOME" "$TMP/home" "$(terminal)"

printf '%s\n' "$TMP/Desktop/gone" >"$TMP/finder-folder"
check "a Finder folder that is gone gives HOME" "$TMP/home" "$(terminal)"

front 100 com.mitchellh.ghostty
cat >"$TMP/ps" <<'PS'
  100     1 S    ??       /Applications/Ghostty.app/Contents/MacOS/ghostty
  500   100 Ss+  ttys001  -zsh
PS
printf '%s\n' "$TMP/Downloads" >"$TMP/finder-folder"
check "a terminal keeps its own folder while a Finder window is open" "$TMP/project dir" "$(terminal)"
check "Finder is not asked when a terminal is focused" "" "$(cat "$TMP/osascript.log")"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
