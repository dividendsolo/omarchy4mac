#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HERE/../bin/omarchy-settle-displays"
TOML="$HERE/../aerospace/aerospace.toml"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

mkdir -p "$TMP/bin" "$TMP/home" "$TMP/state"
printf '#!/bin/bash\nexit 0\n' >"$TMP/bin/sleep"
{ printf '#!/bin/bash\n'; cat; } >"$TMP/bin/aerospace" <<'SH'
echo "$*" >>"$FAKE/log"
if [[ -e "$FAKE/down" ]]; then
  echo "AeroSpace server is not running" >&2
  exit 2
fi
if [[ -e "$FAKE/churn" ]]; then
  n=$(( $(cat "$FAKE/churn") + 1 ))
  echo "$n" >"$FAKE/churn"
  echo "screen $n"
  exit 0
fi
cat "$FAKE/monitors"
SH
chmod +x "$TMP/bin/sleep" "$TMP/bin/aerospace"

run() {
  : >"$TMP/log"
  env -i HOME="$TMP/home" PATH="$TMP/bin:/usr/bin:/bin" XDG_STATE_HOME="$TMP/state" \
    FAKE="$TMP" AEROSPACE="$TMP/bin/aerospace" /bin/bash "$BIN"
}
calls() { wc -l <"$TMP/log" | tr -d ' '; }
reads_only() { if grep -qv 'list-monitors' "$TMP/log"; then echo "other"; else echo "reads"; fi; }

echo "omarchy-settle-displays:"
printf '1 Built-in Retina Display\n2 VA2446 Series (1)\n3 VA2446 Series (2)\n' >"$TMP/monitors"
run
rc=$?
check "a settled display set is read twice" 2 "$(calls)"
check "a settled display set exits 0" 0 "$rc"
check "every call is a display read" reads "$(reads_only)"

echo "started by Hammerspoon, with launchd's PATH and no AEROSPACE:"
mkdir -p "$TMP/brew/bin"
cp "$TMP/bin/aerospace" "$TMP/brew/bin/aerospace"
: >"$TMP/log"
env -i HOME="$TMP/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin" XDG_STATE_HOME="$TMP/state" \
  FAKE="$TMP" HOMEBREW_PREFIX="$TMP/brew" /bin/bash -l "$BIN"
check "it finds aerospace in the Homebrew folder" 2 "$(calls)"

echo "a display set that keeps changing:"
echo 0 >"$TMP/churn"
run
check "it reads three times and stops" 3 "$(calls)"
rm -f "$TMP/churn"

echo "AeroSpace not answering:"
touch "$TMP/down"
run
rc=$?
check "it reads once and gives up" 1 "$(calls)"
check "it exits quietly" 0 "$rc"
rm -f "$TMP/down"

echo "the home map:"
check "the script writes nothing, so a reload keeps the map" "" "$(find "$TMP/home" "$TMP/state" -type f 2>/dev/null)"
INIT="$HERE/../hammerspoon/init.lua"
clone_line=$(grep -n '^local D = ' "$INIT" | head -1 | cut -d: -f1)
watcher_line=$(grep -n 'hs.screen.watcher.new' "$INIT" | head -1 | cut -d: -f1)
check "Hammerspoon runs it from the clone, so a git pull is enough" ok \
  "$(grep -qF 'D .. "/bin/omarchy-settle-displays"' "$INIT" &&
     [[ -n "$clone_line" && -n "$watcher_line" && "$clone_line" -lt "$watcher_line" ]] && echo ok)"
check "no screen watcher runs it from the install link" "" \
  "$(grep -F '.local/bin/omarchy-settle-displays' "$INIT")"
python3 - "$TOML" <<'PY' || fails=$((fails + 1))
import re, sys, tomllib
d = tomllib.load(open(sys.argv[1], "rb"))
assign = d["workspace-to-monitor-force-assignment"]
L, R, B = "VA2446 Series (1)", "VA2446 Series (2)", "Built-in Retina Display"

def home(ws, present):
    pats = assign.get(ws, [])
    pats = [pats] if isinstance(pats, str) else pats
    return next((m for p in pats for m in present if re.search(p, m, re.I)), None)

cases = [
    ("both external monitors: 1 and 3 on (1), 2 on (2), 4-5 laptop", [L, R, B], {"1": L, "2": R, "3": L, "4": B, "5": B}),
    ("the right display gone: every workspace has a present home", [L, B], {"1": L, "2": L, "3": L, "4": B, "5": B}),
    ("the left display gone: every workspace has a present home", [R, B], {"1": R, "2": R, "3": R, "4": B, "5": B}),
    ("the laptop alone: every workspace has a present home", [B], {"1": B, "2": B, "3": B, "4": B, "5": B}),
]
bad = 0
for desc, present, want in cases:
    got = {ws: home(ws, present) for ws in "12345"}
    ok = got == want
    print(f"  {'ok   ' if ok else 'FAIL '} {desc}" + ("" if ok else f" (got {got})"))
    bad += not ok
sys.exit(1 if bad else 0)
PY

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
