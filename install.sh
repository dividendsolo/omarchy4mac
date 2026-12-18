#!/usr/bin/env bash
set -euo pipefail

{
TILDE="~"

DIR="${OMARCHY4MAC_DIR:-$HOME/code/omarchy4mac}"
REPO="https://github.com/dividendsolo/omarchy4mac.git"
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
STAMP="$(date +%Y%m%d-%H%M%S)"
STATE="$HOME/.local/state/omarchy4mac"
ORIG="$STATE/originals"
INSTALLED="$STATE/installed"
FRESH=0
CONFIGURED=0

say()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; WARNINGS=$((WARNINGS+1)); }
run()  { if [ "$DRY" = 1 ]; then echo "    would: $*"; else "$@"; fi; }
WARNINGS=0

stop_app() {
  local name="$1" i=0
  pgrep -x "$name" >/dev/null 2>&1 || return 0
  pkill -x "$name" || true
  while pgrep -x "$name" >/dev/null 2>&1 && [ "$i" -lt 50 ]; do
    sleep 0.1
    i=$((i + 1))
  done
  return 0
}

wait_app() {
  local name="$1" i=0
  shift
  while [ "$i" -lt 30 ]; do
    if pgrep -x "$name" >/dev/null 2>&1 && "$@" >/dev/null 2>&1; then return 0; fi
    sleep 0.2
    i=$((i + 1))
  done
  return 1
}

accessibility_granted() {
  [ "$CONFIGURED" = 1 ] || return 1
  pgrep -x Hammerspoon >/dev/null 2>&1 || return 1
  command -v hs >/dev/null 2>&1 || return 1
  [ "$(hs -t 3 -c 'print(hs.accessibilityState())' 2>/dev/null)" = true ]
}

install_finished() {
  [ -f "$INSTALLED" ] || [ -f "$HOME/.config/theme-switcher/current" ]
}

mark_installed() {
  mkdir -p "$STATE"
  date '+%Y-%m-%d %H:%M:%S' >"$INSTALLED"
}

start_hammerspoon() {
  if ! pgrep -x Hammerspoon >/dev/null 2>&1; then
    open -a Hammerspoon
    return 0
  fi
  command -v hs >/dev/null 2>&1 || return 0
  hs -t 2 -c 'hs.reload()' >/dev/null 2>&1 ||
    warn "Hammerspoon did not answer; it keeps its current config until its next reload"
}

configure_hex() {
  say "Dictation: hold Right Option in Hex, ⌥Space toggles"
  if [ "$CONFIGURED" = 1 ]; then
    echo "    Hex keeps the shortcut you chose; an update sets no app setting"
  elif [ "$DRY" = 1 ]; then
    echo "    would: start Hex and set its shortcut to hold Right Option"
  else
    { "$HEX" start >/dev/null &&
      "$HEX" settings set dictation_hotkey right-option >/dev/null &&
      "$HEX" settings set shortcut_mode hold >/dev/null; } ||
      warn "Hex did not take its shortcut; set it in Hex > Settings: hold Right Option"
  fi
}

SRC="$DIR"
if [ "$DRY" = 1 ]; then
  printf '\033[1;33m==> DRY RUN: reporting only, nothing on this Mac will change\033[0m\n'
fi

if ! xcode-select -p >/dev/null 2>&1; then
  say "Installing Xcode Command Line Tools (a dialog will open; rerun after it finishes)"
  run xcode-select --install; exit 0
fi
if ! command -v brew >/dev/null 2>&1; then
  say "Installing Homebrew"
  if [ "$DRY" = 1 ]; then
    echo "    would: run the Homebrew installer, then install every package in the Brewfile"
  else
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)"; else eval "$(/usr/local/bin/brew shellenv)"; fi
  fi
fi

snapshot() {
  if [ -f "$ORIG/values.json" ]; then
    say "Originals already saved ($ORIG); keeping them"
    return
  fi
  if [ -f "$HOME/.config/theme-switcher/current" ]; then
    say "WARNING: omarchy4mac was installed before this snapshot existed;"
    say "         the snapshot records today's settings, not your pre-omarchy ones."
  fi
  say "Saving your current settings to $ORIG"
  if [ "$DRY" = 1 ]; then
    local f any=0
    for f in "$HOME/Library/Application Support/com.mitchellh.ghostty/config" \
             "${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config" \
             "$HOME/.config/btop/btop.conf" \
             "$HOME/.config/nvim/lua/plugins/theme.lua" \
             "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json" \
             "$HOME/.zshrc"; do
      [ -f "$f" ] && { echo "    would save: ${f/#$HOME/$TILDE}"; any=1; }
    done
    [ -f "$HOME/Library/Application Support/obsidian/obsidian.json" ] && echo "    would save: each Obsidian vault's appearance.json"
    echo "    would save: the current desktop picture path"
    [ "$any" = 1 ] || echo "    (none of the app configs exist yet)"
    return
  fi
  mkdir -p "$ORIG"
  local pic
  pic="$(osascript -e 'tell application "System Events" to tell current desktop to get picture' 2>/dev/null || true)"
  ORIG="$ORIG" PIC="$pic" CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}" \
  XDG="${XDG_CONFIG_HOME:-$HOME/.config}" python3 - <<'PY'
import json, os, re, shutil
H = os.path.expanduser("~"); orig = os.environ["ORIG"]
def save(p):
    if os.path.isfile(p):
        dst = os.path.join(orig, "files") + p
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(p, dst)
        return True
    return False
def first(p, rx):
    if not os.path.isfile(p): return None
    for line in open(p, errors="replace"):
        m = re.match(rx, line)
        if m: return m.group(1).strip()
    return None
v = {"saved_at": __import__("time").strftime("%Y-%m-%d %H:%M:%S"), "ghostty": {}, "obsidian": {}}
for cfg in (H + "/Library/Application Support/com.mitchellh.ghostty/config",
            os.environ["XDG"] + "/ghostty/config"):
    if save(cfg): v["ghostty"][cfg] = first(cfg, r"^\s*theme\s*=(.*)$")
btop = H + "/.config/btop/btop.conf"
v["btop"] = first(btop, r"^\s*color_theme\s*=(.*)$") if save(btop) else None
nvim = H + "/.config/nvim/lua/plugins/theme.lua"
v["nvim_theme_existed"] = save(nvim)
cs = os.path.join(os.environ["CLAUDE_DIR"], "settings.json")
v["claude_theme"] = None
if save(cs):
    try: v["claude_theme"] = json.load(open(cs)).get("theme")
    except Exception: pass
save(H + "/.zshrc")
obs = H + "/Library/Application Support/obsidian/obsidian.json"
if os.path.isfile(obs):
    try: vaults = json.load(open(obs)).get("vaults", {}).values()
    except Exception: vaults = []
    for vt in vaults:
        ap = os.path.join(vt["path"], ".obsidian", "appearance.json")
        css = None
        if save(ap):
            try: css = json.load(open(ap)).get("cssTheme")
            except Exception: pass
        v["obsidian"][ap] = css
v["wallpaper"] = os.environ.get("PIC") or None
json.dump(v, open(os.path.join(orig, "values.json"), "w"), indent=2)
PY
}
if install_finished; then CONFIGURED=1; fi
snapshot

if [ -d "$DIR/.git" ]; then
  say "Updating $DIR"
  if [ "$DRY" = 1 ]; then
    remote="$(git -C "$DIR" remote get-url origin 2>/dev/null || echo none)"
    case "$remote" in
      *dividendsolo/omarchy4mac*) ;;
      *) warn "$DIR is a git repo for '$remote', not omarchy4mac; the real run would pull it anyway" ;;
    esac
    [ -z "$(git -C "$DIR" status --porcelain 2>/dev/null)" ] \
      || warn "$DIR has uncommitted changes; 'git pull --ff-only' may refuse and stop the install"
  fi
  run git -C "$DIR" pull --ff-only
else
  FRESH=1
  if [ -e "$DIR" ]; then
    warn "$DIR exists but is not a git clone; the real run's 'git clone' will fail and stop"
  fi
  say "Cloning into $DIR"
  run mkdir -p "$(dirname "$DIR")"
  run git clone "$REPO" "$DIR"
  if [ "$DRY" = 1 ]; then
    SRC="$(mktemp -d)/omarchy4mac"
    trap 'rm -rf "$(dirname "$SRC")"' EXIT
    git clone -q --depth 1 "$REPO" "$SRC" 2>/dev/null \
      || { warn "could not fetch $REPO for the preview; stopping"; exit 1; }
  fi
fi

say "brew bundle"
if [ "$DRY" = 1 ]; then
  if command -v brew >/dev/null 2>&1; then
    if check="$(brew bundle check --verbose --no-upgrade --file="$SRC/Brewfile" 2>&1)"; then
      check=""
    fi
    if [ -n "$check" ]; then
      echo "    would install:"
      printf '%s\n' "$check" | grep 'needs to be' | sed 's/^[^A-Za-z]*/      /' \
        || printf '%s\n' "$check" | sed 's/^/      /'
    else
      echo "    everything in the Brewfile is already installed"
    fi
    wanted="$( { brew bundle list --formula --file="$SRC/Brewfile"; brew bundle list --cask --file="$SRC/Brewfile"; } 2>/dev/null | sed 's|.*/||' | sort -u)"
    outdated="$(brew outdated --quiet 2>/dev/null | sed 's|.*/||' | sort -u)"
    up="$(comm -12 <(printf '%s\n' "$wanted") <(printf '%s\n' "$outdated") | tr '\n' ' ')"
    [ -n "${up// /}" ] && echo "    would upgrade (brew bundle upgrades outdated entries): $up"
    casks="$(brew bundle list --cask --file="$SRC/Brewfile" 2>/dev/null || true)"
    have="$(brew list --cask 2>/dev/null | sed 's|.*/||' || true)"
    for c in $casks; do
      short="${c##*/}"
      printf '%s\n' "$have" | grep -qx "$short" && continue
      case "$c" in */*/*) brew tap | grep -qix "${c%/*}" || { echo "    (can't check $short until its tap is added)"; continue; } ;; esac
      while IFS= read -r line; do warn "$line; brew will refuse it and the install will stop"; done < <(
      brew info --cask --json=v2 "$c" 2>/dev/null | python3 -c '
import json, os, sys
try: cask = json.load(sys.stdin)["casks"][0]
except Exception: sys.exit()
H = os.path.expanduser("~")
tok = cask.get("token", "?")
for a in cask.get("artifacts", []):
    if not isinstance(a, dict): continue
    for app in a.get("app", []):
        if isinstance(app, str) and any(os.path.exists(d + "/" + app) for d in ("/Applications", H + "/Applications")):
            print(tok + ": " + app + " is already installed outside Homebrew")
    for font in a.get("font", []):
        if isinstance(font, str) and os.path.exists(H + "/Library/Fonts/" + os.path.basename(font)):
            print(tok + ": " + os.path.basename(font) + " is already in ~/Library/Fonts")
' 2>/dev/null || true)
    done
  else
    echo "    would install everything in the Brewfile:"
    grep -E '^(brew|cask|tap) ' "$SRC/Brewfile" | sed 's/[[:space:]]*#.*//; s/^/      /'
  fi
else
  for t in $(awk '/^tap /{gsub(/"/, "", $2); print $2}' "$DIR/Brewfile"); do
    brew tap "$t"
    brew trust "$t" 2>/dev/null || true
  done
  brew bundle --file="$DIR/Brewfile"
fi

source "$SRC/lib/omarchy4mac-steps.sh"
say "Linking config"
link aerospace/aerospace.toml   "$HOME/.aerospace.toml"
link sketchybar                 "$HOME/.config/sketchybar"
link borders                    "$HOME/.config/borders"
link starship/starship.toml     "$HOME/.config/starship.toml"
link hammerspoon/init.lua       "$HOME/.hammerspoon/init.lua"
omarchy_link_bin "$SRC"
run mkdir -p "$HOME/.config/omarchy/branding"
[ -e "$HOME/.config/omarchy/branding/screensaver.txt" ] && { [ "$DRY" = 0 ] || echo "    ok: screensaver.txt exists, kept"; } || run cp "$DIR/omarchy/screensaver.txt" "$HOME/.config/omarchy/branding/screensaver.txt"

LINE="source \"$DIR/zsh/omarchy.zsh\""
if ! grep -qsF "$LINE" "$HOME/.zshrc"; then
  say "Adding omarchy.zsh to ~/.zshrc (backup: ~/.zshrc.bak-$STAMP)"
  [ "$DRY" = 1 ] || [ ! -f "$HOME/.zshrc" ] || cp -p "$HOME/.zshrc" "$HOME/.zshrc.bak-$STAMP"
  [ "$DRY" = 1 ] || printf '\n# omarchy4mac shell defaults\n%s\n' "$LINE" >> "$HOME/.zshrc"
  if [ "$DRY" = 1 ]; then
    echo "    would append: $LINE"
    clash="$(grep -oE "^alias (ls|cd|g|d|r|t|h|n|ff|lt)=" "$HOME/.zshrc" 2>/dev/null | sed 's/^alias //; s/=$//' | tr '\n' ' ' || true)"
    [ -n "$clash" ] && warn "omarchy.zsh loads last and replaces your aliases: $clash"
  fi
fi

LISTENER=0; PLAYER=0
if command -v swiftc >/dev/null 2>&1; then
  say "Compiling the light/dark listener"
  omarchy_build_swift "$SRC" theme-appearance-listener && LISTENER=1
  say "Compiling the video background player"
  if omarchy_build_swift "$SRC" omarchy-video-wallpaper; then
    PLAYER=1
  else
    warn "video backgrounds and theme intros are off until omarchy-video-wallpaper builds"
  fi
else
  say "swiftc not found; skipping the light/dark listener, its launchd agent, and video backgrounds"
fi
if accessibility_granted; then
  say "Accessibility: AeroSpace and Hammerspoon already have it; no switch to turn on"
elif [ "$DRY" = 1 ]; then
  say "One manual step: Accessibility for AeroSpace and Hammerspoon"
  echo "    would: open System Settings on Accessibility, wait for both switches,"
  echo "    would: then start Hammerspoon and the AeroSpace agent"
else
  say "One manual step: Accessibility for AeroSpace and Hammerspoon"
  echo "    System Settings opens on Privacy & Security > Accessibility."
  echo "    Turn on AeroSpace and Hammerspoon. A switch appears only after its app"
  echo "    has run once, so add a missing app with + from /Applications:"
  echo "    /Applications/AeroSpace.app and /Applications/Hammerspoon.app."
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" || true
  if [ -r /dev/tty ]; then
    printf '    Press Return here when both switches are on... '
    read -r _ </dev/tty || true
    osascript -e 'quit app "System Settings"' >/dev/null 2>&1 || true
    say "Starting Hammerspoon with its new permission"
    stop_app AeroSpace
    stop_app Hammerspoon
    start_hammerspoon
  else
    echo "    No terminal to wait on: switch both on, then open AeroSpace and Hammerspoon again."
  fi
fi

say "Loading launchd agents"
omarchy_load_launchd "$SRC"

if command -v cargo >/dev/null 2>&1 && ! command -v ttfx >/dev/null 2>&1; then
  say "Building ttfx for the screensaver"
  run cargo install --git https://github.com/omacom/ttfx --rev 14ed2742596f0056b13e25d14a83ea851adc2294
  run ln -sf "$HOME/.cargo/bin/ttfx" "$HOME/.local/bin/ttfx"
elif ! command -v ttfx >/dev/null 2>&1; then
  say "cargo not found; screensaver skipped (install rustup, rerun)"
fi

GCFG="$HOME/Library/Application Support/com.mitchellh.ghostty/config"
if ! compgen -G "$HOME/Library/Fonts/JetBrainsMonoNerdFont*" >/dev/null && ! compgen -G "/Library/Fonts/JetBrainsMonoNerdFont*" >/dev/null; then
  run brew install --cask font-jetbrains-mono-nerd-font </dev/null
fi
for kv in "font-family = JetBrainsMono Nerd Font Mono" "font-size = 16" "background-opacity = 0.75"; do
  key="${kv%% =*}"
  grep -qE "^[[:space:]]*$key[[:space:]]*=" "$GCFG" 2>/dev/null && continue
  if [ "$DRY" = 1 ]; then echo "    would add to Ghostty config: $kv"; continue; fi
  mkdir -p "$(dirname "$GCFG")"
  printf '%s\n' "$kv" >> "$GCFG"
done

say "Syncing Omarchy themes"
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
run theme --sync
say "Syncing the app icon sets"
run omarchy-icons sync
if [ ! -f "$HOME/.config/theme-switcher/current" ]; then
  say "First theme: tokyo-night"
  run theme tokyo-night
  if [ "$DRY" = 1 ]; then
    echo "    applying it would change (originals are in the snapshot above):"
    for cfg in "$HOME/Library/Application Support/com.mitchellh.ghostty/config" "${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config"; do
      [ -f "$cfg" ] || continue
      cur="$(sed -n 's/^[[:space:]]*theme[[:space:]]*=[[:space:]]*//p' "$cfg" | head -n1 || true)"
      echo "      Ghostty  ${cfg/#$HOME/$TILDE}: theme ${cur:-<default>} -> omarchy-tokyo-night"
    done
    b="$(sed -n 's/^[[:space:]]*color_theme[[:space:]]*=[[:space:]]*//p' "$HOME/.config/btop/btop.conf" 2>/dev/null | head -n1 || true)"
    echo "      btop     color_theme ${b:-<default>} -> \"omarchy-tokyo-night\""
    nv="$HOME/.config/nvim/lua/plugins/theme.lua"
    if [ -f "$nv" ] && ! head -n1 "$nv" | grep -q 'generated by `theme'; then
      warn "Neovim   ~/.config/nvim/lua/plugins/theme.lua is yours and would be replaced outright"
    else
      echo "      Neovim   writes ~/.config/nvim/lua/plugins/theme.lua"
    fi
    cdir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
    if [ -d "$cdir" ]; then
      ct="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("theme") or "<default>")' "$cdir/settings.json" 2>/dev/null || echo "<default>")"
      echo "      Claude   theme $ct -> custom:omarchy"
    fi
    obs="$HOME/Library/Application Support/obsidian/obsidian.json"
    if [ -f "$obs" ]; then
      n="$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1])).get("vaults",{})))' "$obs" 2>/dev/null || echo "?")"
      echo "      Obsidian cssTheme -> Omarchy in $n vault(s)"
    fi
    echo "      Desktop  picture -> a tokyo-night wallpaper"
  fi
else
  [ "$DRY" = 1 ] && echo "    current theme $(cat "$HOME/.config/theme-switcher/current") stays"
fi

say "Hiding the Dock, the menu bar and the desktop widgets"
if [ "$CONFIGURED" = 1 ]; then
  echo "    already done on this Mac; an update leaves the Dock, the menu bar and the widgets as you set them"
else
  run defaults write com.apple.dock autohide -bool true
  run defaults write NSGlobalDomain _HIHideMenuBar -bool true
  run defaults write com.apple.controlcenter AutoHideMenuBarOption -int 0
  run defaults write com.apple.WindowManager StandardHideWidgets -bool true
  run defaults write com.apple.WindowManager StageManagerHideWidgets -bool true
  if [ "$DRY" != 1 ]; then
    killall Dock WindowManager 2>/dev/null || true
    osascript -e 'tell application "System Events" to set autohide menu bar of dock preferences to true' >/dev/null 2>&1 || true
  fi
fi

say "Setting up the Chromium browsers (password managers, overlay scrollbars)"
if [ "$CONFIGURED" = 1 ]; then
  run "$SRC/bin/omarchy-chromium-setup" --keep-settings
else
  run "$SRC/bin/omarchy-chromium-setup"
fi

say "Starting services"
run brew services restart sketchybar
run brew services restart borders
if [ "$DRY" = 1 ]; then
  echo "    would: reload Hammerspoon if it is running, otherwise launch it"
  echo "    would: reload AeroSpace if it is running, otherwise launch it"
else
  start_hammerspoon
  if ! pgrep -x AeroSpace >/dev/null; then
    open -a AeroSpace
  elif aerospace list-workspaces --focused >/dev/null 2>&1; then
    aerospace reload-config
  fi
fi

HEX="${OMARCHY_HEX:-/Applications/Hex.app/Contents/MacOS/hex}"
if [ -x "$HEX" ] || { [ "$DRY" = 1 ] && [ -z "${SKIP_APPS:-}" ]; }; then
  configure_hex
fi

if [ "$DRY" = 1 ]; then
  if [ "$WARNINGS" -gt 0 ]; then
    printf '\033[1;33m==> Dry run finished with %s warning(s) above. Nothing was changed.\033[0m\n' "$WARNINGS"
  else
    printf '\033[1;32m==> Dry run finished, no problems found. Nothing was changed.\033[0m\n'
  fi
  exit 0
fi

say "Waiting for AeroSpace and Hammerspoon to answer"
wait_app AeroSpace aerospace list-workspaces --focused \
  || warn "AeroSpace did not answer; its keys wait until it starts"
if command -v hs >/dev/null 2>&1; then
  wait_app Hammerspoon hs -t 2 -c 'return 1' \
    || warn "Hammerspoon did not answer; open it again before its keys work"
else
  warn "hs is not on PATH, so the install cannot tell whether Hammerspoon is ready"
fi
mark_installed

omarchy_record_applied "$DIR"

say "Done. ⌥Return opens Ghostty. ⌥T switches to a random theme."
say "⌥K shows every keybinding. ⌘⇧Space opens the menu. Rerun this script to update."
say "Your previous Ghostty/btop/Neovim/Claude/Obsidian settings are saved in $ORIG."
if [ "$FRESH" = 1 ]; then
  say "If it saved you an afternoon, a star helps: https://github.com/dividendsolo/omarchy4mac"
fi
}
