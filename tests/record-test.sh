#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
SCRIPT="${RECORD_SCRIPT:-$ROOT/bin/omarchy-screen-record}"
TOML="${AEROSPACE_TOML:-$ROOT/aerospace/aerospace.toml}"
KEYS="${KEYS_DOC:-$ROOT/docs-site/content/docs/keybindings.md}"
PARITY="${PARITY:-$ROOT/docs-site/content/docs/parity.mdx}"
LUA="${HAMMERSPOON_LUA:-$ROOT/hammerspoon/init.lua}"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

contains() { case "$1" in *"$2"*) echo "yes" ;; *) echo "no" ;; esac; }

mic_flag() { case "$1" in *" -g "*|*" -G "*) echo yes ;; *) echo no ;; esac; }

claims_recording() { case "$1" in *"Recording to"*) echo yes ;; *) echo no ;; esac; }

T="$(mktemp -d)"
CALLS="$T/calls.log"
STATE="$T/home/.local/state/omarchy/screen-record"
cleanup() {
  [[ -f "$STATE" ]] && kill "$(sed -n 1p "$STATE")" 2>/dev/null
  rm -rf "$T"
}
trap cleanup EXIT

mkdir -p "$T/stubs" "$T/home"
: > "$CALLS"
{ printf '#!/bin/bash\n'; cat; } > "$T/stubs/screencapture" <<'STUB'
printf 'start %s\n' "$*" >> "$CALLS_LOG"
trap 'printf "stop\n" >> "$CALLS_LOG"; exit 0' INT
while :; do sleep 0.2; done
STUB
chmod +x "$T/stubs/screencapture"

run() {
  env -i HOME="$T/home" PATH="$T/stubs:/usr/bin:/bin:/usr/sbin" CALLS_LOG="$CALLS" \
    /bin/bash "$SCRIPT" 2>/dev/null
}

wait_for() {
  local _
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    grep -q "$1" "$CALLS" && return 0
    sleep 0.2
  done
}

echo "the first press:"
out="$(run)"
wait_for '^start'
flags="$(sed -n 1p "$CALLS")"
check "starts screencapture" "yes" "$(contains "$flags" "start -v -x ")"
check "records video, quietly" "yes" "$(contains "$flags" " -v -x ")"
check "passes no microphone flag" "no" "$(mic_flag "$flags")"
check "writes into the pictures folder" "yes" \
  "$(contains "$flags" "$T/home/Pictures/Screen Recording ")"
check "writes a movie file" "yes" "$(contains "$flags" ".mov")"
check "says where it records" "yes" "$(contains "$out" "Recording to $T/home/Pictures/")"
pid="$(sed -n 1p "$STATE" 2>/dev/null)"
check "keeps the recording's pid" "alive" "$(kill -0 "${pid:-0}" 2>/dev/null && echo alive || echo gone)"

echo "the same key again:"
saved="$(sed -n 2p "$STATE")"
out="$(run)"
wait_for '^stop$'
check "interrupts that pid, so the movie is finished" "stop" "$(grep -x stop "$CALLS" | head -1)"
check "forgets the finished recording" "gone" "$([[ -f "$STATE" ]] && echo here || echo gone)"
check "names the saved file" "yes" "$(contains "$out" "Saved to $saved")"

echo "a state file left by a dead recording:"
mkdir -p "$(dirname "$STATE")"
printf '999999\n%s/old.mov\n' "$T/home/Pictures" > "$STATE"
before="$(grep -c '^start' "$CALLS")"
out="$(run)"
for _ in 1 2 3 4 5 6 7 8 9 10; do
  test "$(grep -c '^start' "$CALLS")" -gt "$before" && break
  sleep 0.2
done
check "starts a new one instead of failing" "$((before + 1))" "$(grep -c '^start' "$CALLS")"
check "the new pid is live" "alive" \
  "$(kill -0 "$(sed -n 1p "$STATE")" 2>/dev/null && echo alive || echo gone)"

echo "a state file whose pid now belongs to another process:"
kill "$(sed -n 1p "$STATE" 2>/dev/null)" 2>/dev/null
sleep 30 &
other=$!
printf '%s\n%s/old.mov\n' "$other" "$T/home/Pictures" > "$STATE"
out="$(run)"
check "starts a new one instead of interrupting that process" "yes" \
  "$(contains "$out" "Recording to")"
check "the other process is untouched" "alive" "$(kill -0 "$other" 2>/dev/null && echo alive || echo gone)"
kill "$other" 2>/dev/null

echo "a screencapture that refuses:"
kill "$(sed -n 1p "$STATE" 2>/dev/null)" 2>/dev/null
rm -f "$STATE"
mkdir -p "$T/refuse"
{ printf '#!/bin/bash\n'; printf 'echo "screencapture: screen recording is not permitted" >&2\n'; printf 'exit 1\n'; } > "$T/refuse/screencapture"
chmod +x "$T/refuse/screencapture"
out="$(env -i HOME="$T/home" PATH="$T/refuse:/usr/bin:/bin:/usr/sbin" CALLS_LOG="$CALLS" \
  /bin/bash "$SCRIPT" 2>&1)"
check "reports why it could not start" "yes" "$(contains "$out" "not permitted")"
check "does not claim it is recording" "no" "$(claims_recording "$out")"
check "keeps no state for a movie that never started" "gone" "$([[ -e "$STATE" ]] && echo here || echo gone)"

echo "aerospace.toml:"
BINDING="$(python3 - "$TOML" <<'PY'
import sys, tomllib
bindings = tomllib.load(open(sys.argv[1], "rb"))["mode"]["main"]["binding"]
for key, value in bindings.items():
    if "omarchy-screen-record" in str(value):
        print(key + "|" + value)
PY
)"
check "AeroSpace leaves ⌘⇧⌃⌥C to Hammerspoon, which shows the toggle's messages" "" "$BINDING"

echo "hammerspoon/init.lua:"
check "one key runs the toggle, through notifyFromScript" \
  'hs.hotkey.bind({"cmd", "shift", "ctrl", "alt"}, "c", function() notifyFromScript("~/.local/bin/omarchy-screen-record") end)' \
  "$(grep -F 'omarchy-screen-record' "$LUA")"

echo "the pages that list the keys:"
check "keybindings.md has the key" 1 "$(grep -cF '⌘⇧⌃⌥C' "$KEYS")"
check "the parity page's recording row has the key" 1 \
  "$(grep -E '^\| Screenshots, screen recording ' "$PARITY" | grep -cF '⌘⇧⌃⌥C')"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
