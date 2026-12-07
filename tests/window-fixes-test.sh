#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HERE/../bin"
TOML="${AEROSPACE_TOML:-$HERE/../aerospace/aerospace.toml}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

mkdir -p "$TMP/bin" "$TMP/home"
{ printf '#!/bin/bash\n'; cat; } > "$TMP/bin/aerospace" <<'SH'
echo "aerospace $*" >>"$FAKE/log"
case "$*" in
  "list-windows --focused --format "*) cat "$FAKE/focused" ;;
  move-node-to-monitor*) exit "$(cat "$FAKE/move-exit")" ;;
esac
SH
printf '#!/bin/bash\necho "hs $*" >>"$FAKE/log"\n' >"$TMP/bin/hs"
chmod +x "$TMP/bin/"*
export FAKE="$TMP" PATH="$TMP/bin:$PATH" HOME="$TMP/home" AEROSPACE="$TMP/bin/aerospace" HS="$TMP/bin/hs"

echo "omarchy-move-to-monitor:"
move() { : >"$TMP/log"; "$BIN/omarchy-move-to-monitor" "$@"; grep -v ' list-windows ' "$TMP/log" | tr '\n' ';'; }
echo 0 >"$TMP/move-exit"
echo "42 floating 2" >"$TMP/focused"
check "a floating window moves, then centres on its new monitor" \
  'aerospace move-node-to-monitor --wrap-around --focus-follows-window right;hs -c local w, s = hs.window.get(42), hs.screen.allScreens()[2]; if w and s then w:centerOnScreen(s, true, 0) end;' "$(move right)"
echo "42 h_tiles 2" >"$TMP/focused"
check "a tiled window only moves (AeroSpace tiles it)" \
  'aerospace move-node-to-monitor --wrap-around --focus-follows-window left;' "$(move left)"
echo 1 >"$TMP/move-exit"
echo "42 floating 1" >"$TMP/focused"
check "no other monitor: nothing is centred" \
  'aerospace move-node-to-monitor --wrap-around --focus-follows-window up;' "$(move up)"

key() {
  python3 - "$TOML" "$1" <<'PY'
import sys, tomllib
print(tomllib.load(open(sys.argv[1], "rb"))["mode"]["main"]["binding"].get(sys.argv[2], ""))
PY
}

echo "aerospace.toml:"
check "⌥↩ opens a terminal in the focused folder" \
  'exec-and-forget $HOME/.local/bin/omarchy-terminal' "$(key alt-enter)"
for dir in left right up down; do
  check "⌘⌃⇧$dir moves the window and centres a float" \
    "exec-and-forget \$HOME/.local/bin/omarchy-move-to-monitor $dir" "$(key cmd-ctrl-shift-$dir)"
done
check "⌘⌥⇧\` cycles back through every window, floating ones too" \
  'focus --boundaries-action wrap-around-the-workspace dfs-prev' "$(key cmd-alt-shift-backtick)"
check "⌘⌥\` cycles forward the same way" \
  'focus --boundaries-action wrap-around-the-workspace dfs-next' "$(key cmd-alt-backtick)"

floats=$(python3 - "$TOML" <<'PY'
import sys, tomllib
for r in tomllib.load(open(sys.argv[1], "rb")).get("on-window-detected", []):
    run = r["run"] if isinstance(r["run"], list) else [r["run"]]
    if "layout floating" in run and "app-id" in r.get("if", {}):
        print(r["if"]["app-id"])
PY
)
for id in com.1password.1password com.agilebits.onepassword7 com.bitwarden.desktop; do
  check "$id floats" 1 "$(grep -cx "$id" <<<"$floats")"
done
vlc_run=$(python3 - "$TOML" <<'PY'
import sys, tomllib
for r in tomllib.load(open(sys.argv[1], "rb")).get("on-window-detected", []):
    if r.get("if", {}).get("app-id") == "org.videolan.vlc":
        print(" ".join(r["run"] if isinstance(r["run"], list) else [r["run"]]))
PY
)
check "VLC tiles, so ⌥F fills the screen below the bar" "move-node-to-workspace 5" "$vlc_run"
CONTEXT_MD="${CONTEXT_MD:-$HERE/../CONTEXT.md}"
listed=$(sed -n '/^- Floats:/,/^$/p' "$CONTEXT_MD")
missing=""
for id in $floats; do grep -qF "$id" <<<"$listed" || missing="$missing $id"; done
check "every float rule is in the list" "" "$missing"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
