#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
BREW="$TMP/brew"
mkdir -p "$BREW/bin" "$TMP/home"
LAUNCHD="PATH=/usr/bin:/bin:/usr/sbin:/sbin"

echo "Intel Macs: Homebrew lives in /usr/local, Apple Silicon in /opt/homebrew (2026-11-23):"
pinned="$(cd "$ROOT" && grep -rnE '/opt/homebrew/bin/[a-z]' aerospace hammerspoon sketchybar bin install.sh \
  | grep -vE 'PATH=|PATH:|shellenv|-x /opt/homebrew|:-/opt/homebrew|\| echo /opt/homebrew' || true)"
check "no command is called by its Apple Silicon path alone" "" "$pinned"

path_line="$(python3 - "$ROOT/aerospace/aerospace.toml" <<'PY'
import sys, tomllib
print(tomllib.load(open(sys.argv[1], "rb")).get("exec", {}).get("env-vars", {}).get("PATH", ""))
PY
)"
check "AeroSpace's exec PATH has both Homebrew prefixes" \
  "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/local/sbin:\${PATH}" "$path_line"

printf '%s\n' '#!/bin/bash' 'echo brew' > "$BREW/bin/rsvg-convert"
chmod +x "$BREW/bin/rsvg-convert"
found="$(env -i "$LAUNCHD" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" /bin/bash -c \
  '. "$1"; command -v rsvg-convert 2>/dev/null' omarchy "$ROOT/lib/omarchy4mac-env.sh")"
check "lib/omarchy4mac-env.sh finds a Homebrew tool a launcher cannot" "$BREW/bin/rsvg-convert" "$found"

mkdir -p "$TMP/caller"
printf '%s\n' '#!/bin/bash' 'echo caller' > "$TMP/caller/rsvg-convert"
chmod +x "$TMP/caller/rsvg-convert"
kept="$(env -i PATH="$TMP/caller:/usr/bin:/bin:/usr/sbin:/sbin" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" \
  /bin/bash -c '. "$1"; command -v rsvg-convert 2>/dev/null' omarchy "$ROOT/lib/omarchy4mac-env.sh")"
check "the PATH a caller already has keeps the tool it names" "$TMP/caller/rsvg-convert" "$kept"

wrapper="$(python3 - "$ROOT/hammerspoon/init.lua" <<'PY'
import re, sys
source = open(sys.argv[1]).read()
brew = re.search(r'^local BREW_PATH = "(.*)"$', source, re.M).group(1)
head, tail = re.search(r'^local function withBrew\(cmd\) return "([^"]*)" \.\. BREW_PATH \.\. "([^"]*)"', source, re.M).groups()
print(head + brew + tail)
PY
)"
check "withBrew keeps the caller's PATH first and Homebrew's folders after it (the shape tests/browser-test.sh and tests/keys-test.sh expect)" \
  'export PATH=$PATH:/opt/homebrew/bin:/usr/local/bin; ' "$wrapper"

twice="$(env -i "PATH=/usr/bin:/bin:/usr/sbin:/sbin" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" \
  /bin/bash -c '. "$1"; first="$PATH"; . "$1"; [ "$PATH" = "$first" ] && echo same || echo "$PATH"' omarchy "$ROOT/lib/omarchy4mac-env.sh")"
check "sourcing it twice leaves PATH alone" "same" "$twice"

env_state() {
  if head -1 "$1" | grep -q python; then
    grep -q 'HOMEBREW_PREFIX' "$1" && echo has || echo missing
  else
    grep -q 'lib/omarchy4mac-env.sh' "$1" && echo has || echo missing
  fi
}

missing_env=""
for f in "$ROOT"/bin/*; do
  [ -f "$f" ] || continue
  case "$f" in *.swift) continue ;; esac
  head -1 "$f" | grep -q '^#!' || continue
  [ "$(env_state "$f")" = has ] || missing_env="$missing_env bin/${f##*/}"
done
if [ -n "$missing_env" ]; then
  echo "  FAIL  bin/X calls Homebrew tools without the Homebrew PATH: source lib/omarchy4mac-env.sh / wrap in withBrew"
  echo "        $missing_env"
  fails=$((fails + 1))
else
  echo "  ok    bin/X never calls Homebrew tools without the Homebrew PATH: every bin/ script sources lib/omarchy4mac-env.sh"
fi

mkdir -p "$TMP/link"
unresolved=""
for f in "$ROOT"/bin/*; do
  [ -f "$f" ] || continue
  case "$f" in *.swift) continue ;; esac
  head -1 "$f" | grep -q '^#!' || continue
  head -1 "$f" | grep -q python && continue
  ln -sf "$f" "$TMP/link/${f##*/}"
  resolved="$(env -i "$LAUNCHD" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" \
    /bin/bash -c 'eval "$(sed -n 2p "$0")"; command -v rsvg-convert 2>/dev/null' "$TMP/link/${f##*/}")"
  [ "$resolved" = "$BREW/bin/rsvg-convert" ] || unresolved="$unresolved bin/${f##*/}"
done
if [ -n "$unresolved" ]; then
  echo "  FAIL  bin/X calls Homebrew tools without the Homebrew PATH: source lib/omarchy4mac-env.sh / wrap in withBrew"
  echo "        these do not find a Homebrew tool through their link:$unresolved"
  fails=$((fails + 1))
else
  echo "  ok    every shell script's own PATH line finds a Homebrew tool through its ~/.local/bin link"
fi

grep -v 'lib/omarchy4mac-env.sh' "$ROOT/bin/omarchy-editor" > "$TMP/lost"
ln -sf "$TMP/lost" "$TMP/link/lost"
lost="$(env -i "$LAUNCHD" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" \
  /bin/bash -c 'eval "$(sed -n 2p "$0")"; command -v rsvg-convert 2>/dev/null' "$TMP/link/lost")"
check "a script without the env file finds no Homebrew tool through its link" "" "$lost"

unwrapped() {
  python3 - "$1" <<'PY'
import pathlib, re, sys
bad = []
for number, line in enumerate(pathlib.Path(sys.argv[1]).read_text().splitlines(), 1):
    for call in re.finditer(r"\b(?:hs|os)\.execute\s*\(", line):
        if not line[call.end():].lstrip().startswith("withBrew("):
            bad.append("%d: %s" % (number, line.strip()))
    for task in re.finditer(r"\{\s*([\"'])-lc?\1\s*,\s*([^,}]+)", line):
        if not task.group(2).lstrip().startswith("withBrew("):
            bad.append("%d: %s" % (number, line.strip()))
print("\n".join(bad))
PY
}

echo "a launcher's PATH reaches Hammerspoon too:"
bad="$(unwrapped "$ROOT/hammerspoon/init.lua")"
if [ -n "$bad" ]; then
  echo "  FAIL  hammerspoon/init.lua calls Homebrew tools without the Homebrew PATH: source lib/omarchy4mac-env.sh / wrap in withBrew"
  printf '%s\n' "$bad" | sed 's/^/        /'
  fails=$((fails + 1))
else
  echo "  ok    every shell-out in hammerspoon/init.lua is wrapped in withBrew"
fi

grep -qE 'eval "\$\(/usr/local/bin/brew shellenv\)"|brew shellenv' "$ROOT/install.sh" \
  && grep -qE '/usr/local/bin/brew' "$ROOT/install.sh"
check "install.sh finds a fresh Homebrew on Intel too" "0" "$?"

echo "the past mistakes, put back:"
grep -v 'lib/omarchy4mac-env.sh' "$ROOT/bin/omarchy-editor" > "$TMP/omarchy-editor"
check "a script that lost the env file is named" "missing" "$(env_state "$TMP/omarchy-editor")"

sed 's/{ "-c", withBrew("aerospace/{ "-c", "aerospace/' "$ROOT/hammerspoon/init.lua" > "$TMP/init.lua"
check "a bare aerospace shell-out is named (#200)" "1" "$(unwrapped "$TMP/init.lua" | wc -l | tr -d ' ')"

CONF="$TMP/home/.config"
mkdir -p "$CONF/theme-switcher/cache/jade" "$CONF/omarchy/icons/papercraft" "$TMP/apps"
cp "$HERE/fixtures/icons/dark.toml" "$CONF/theme-switcher/cache/jade/colors.toml"
printf 'jade\n' > "$CONF/theme-switcher/current"
cat > "$CONF/omarchy/icons/papercraft/slack.svg.tpl" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><rect width="8" height="8" fill="{{ icon_main }}"/><circle cx="4" cy="4" r="2" fill="{{ icon_mark }}"/></svg>
SVG
python3 - "$TMP/apps" <<'PY'
import os, plistlib, sys
folder = os.path.join(sys.argv[1], "Slack.app", "Contents")
os.makedirs(folder, exist_ok=True)
with open(os.path.join(folder, "Info.plist"), "wb") as handle:
    plistlib.dump({"CFBundleIdentifier": "com.tinyspeck.slackmacgap", "CFBundleName": "Slack"}, handle)
PY
printf '%s\n' '#!/bin/bash' 'out=""; while [ $# -gt 0 ]; do if [ "$1" = "-o" ]; then out="$2"; shift; fi; shift; done' \
  "printf 'draw\\n' >> '$TMP/draw.log'" 'printf PNG > "$out"' > "$BREW/bin/rsvg-convert"
chmod +x "$BREW/bin/rsvg-convert"
: > "$TMP/draw.log"
drawn="$(env -i "$LAUNCHD" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" "$ROOT/bin/omarchy-icons" render "$TMP/apps/Slack.app" 2>&1)"
check "omarchy-icons draws with rsvg-convert only in the Homebrew prefix (#264)" "1" \
  "$(wc -l < "$TMP/draw.log" | tr -d ' ')"
case "$drawn" in *"$TMP/home/.cache"/*.png) has_png=yes ;; *) has_png=no ;; esac
check "and prints the drawn PNG for the launcher's row" "yes" "$has_png"

sed '/^HOMEBREW_PREFIX = /,/os.environ.get("PATH", "")])/d' "$ROOT/bin/omarchy-icons" > "$TMP/omarchy-icons"
chmod +x "$TMP/omarchy-icons"
: > "$TMP/draw.log"
env "$LAUNCHD" HOME="$TMP/home" HOMEBREW_PREFIX="$BREW" "$TMP/omarchy-icons" render "$TMP/apps/Slack.app" >/dev/null 2>&1
check "put the #264 mistake back and rsvg-convert is lost again" "0" \
  "$(wc -l < "$TMP/draw.log" | tr -d ' ')"

exit $fails
