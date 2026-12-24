#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

command -v swiftc >/dev/null || { echo "FAIL: swiftc is not installed (xcode-select --install)"; exit 1; }

T="$(mktemp -d)"
KEY="Omarchy4macTest$$"
PID=""
cleanup() {
  [ -z "$PID" ] || kill "$PID" 2>/dev/null
  defaults delete -g "$KEY" >/dev/null 2>&1
  rm -rf "$T"
}
trap cleanup EXIT

H="$T/home"; LOG="$T/calls.log"
mkdir -p "$H/.local/bin"
: > "$LOG"
printf 'echo run >> "%s"\n' "$LOG" > "$H/.local/bin/theme-appearance-watch"

calls() { wc -l < "$LOG" | tr -d ' '; }
wait_calls() {
  local i
  for i in $(seq 100); do
    [ "$(calls)" -ge "$1" ] && break
    sleep 0.1
  done
  calls
}

echo "the listener runs the watcher when the appearance setting changes, with no theme notification:"
if ! swiftc -o "$T/listener" "$ROOT/bin/theme-appearance-listener.swift"; then
  echo "FAIL: the listener did not build"
  exit 1
fi
CFFIXED_USER_HOME="$H" "$T/listener" "$KEY" &
PID=$!
check "it runs once at start" 1 "$(wait_calls 1)"
defaults write -g "$KEY" Dark
check "it runs when the setting becomes Dark" 2 "$(wait_calls 2)"
defaults delete -g "$KEY"
check "it runs when the setting is removed (light)" 3 "$(wait_calls 3)"
check "it watches AppleInterfaceStyle by default" 1 "$(grep -c ': "AppleInterfaceStyle"$' "$ROOT/bin/theme-appearance-listener.swift")"

[ "$fails" -eq 0 ] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
