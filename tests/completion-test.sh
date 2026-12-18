#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
ZSH_FILE="$ROOT/zsh/omarchy.zsh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home/.config/theme-switcher/cache/alpha" \
         "$TMP/home/.config/theme-switcher/cache/beta"
: > "$TMP/home/.config/theme-switcher/cache/notatheme"
fails=0

HOME="$TMP/home" ZSH_FILE="$ZSH_FILE" zsh -f <<'ZSH' | tee "$TMP/out.txt"
source "$ZSH_FILE"

typeset -a results
compadd() {
  local arg
  for arg in "$@"; do
    [[ $arg == -- ]] && continue
    results+=("$arg")
  done
}

capture_complete() {
  local current=$1
  shift
  results=()
  words=("$@")
  CURRENT=$current
  _omarchy_complete
  print -r -- ${(j: :)results}
}

capture_skip() {
  local current=$1
  shift
  results=()
  words=("$@")
  CURRENT=$current
  _omarchy_complete
  print -r -- $_compskip
}

fails=0
check() {
  if [[ "$3" == "$2" ]]; then
    print -r -- "  ok    $1"
  else
    print -r -- "  FAIL  $1 (expected '$2', got '$3')"
    fails=$((fails + 1))
  fi
}

print -r -- "completion words:"
check "omarchy-network lists its subcommands" \
  "wifi ethernet bluetooth" "$(capture_complete 2 omarchy-network '')"
check "omarchy-network wifi lists on and off" \
  "on off" "$(capture_complete 3 omarchy-network wifi '')"
check "omarchy-gestures lists on, off and status" \
  "on off status" "$(capture_complete 2 omarchy-gestures '')"
check "theme lists the installed themes" \
  "alpha beta" "$(capture_complete 2 theme '')"
check "omarchy-appearance lists transparency and corners" \
  "transparency corners" "$(capture_complete 2 omarchy-appearance '')"
check "omarchy-appearance transparency lists its values" \
  "opaque transparent glassy" "$(capture_complete 3 omarchy-appearance transparency '')"
check "omarchy-appearance corners lists its values" \
  "theme sharp rounded" "$(capture_complete 3 omarchy-appearance corners '')"
check "omarchy-region weekday lists the days" \
  "sunday monday tuesday wednesday thursday friday saturday" \
  "$(capture_complete 3 omarchy-region weekday '')"
check "omarchy-region date lists its formats" \
  "iso us day-first region" "$(capture_complete 3 omarchy-region date '')"
check "omarchy-notice lists its notices" \
  "time weather battery" "$(capture_complete 2 omarchy-notice '')"
check "omarchy-workspace-layout lists its modes" \
  "cycle back restore" "$(capture_complete 2 omarchy-workspace-layout '')"
check "omarchy-agent-usage claude lists --force" \
  "--force" "$(capture_complete 3 omarchy-agent-usage claude '')"
check "omarchy-ollama lists its options" \
  "--list --pulled --install --run --serve" "$(capture_complete 2 omarchy-ollama '')"

print -r -- "no candidates:"
check "a command with no argument completes nothing" \
  "" "$(capture_complete 2 omarchy-rollcall '')"
check "a missing command completes nothing" \
  "" "$(capture_complete 2 omarchy-missing '')"
check "the completion stops zsh's fallback file completion" \
  "all" "$(capture_skip 2 omarchy-missing '')"
check "theme is registered with the completion" \
  "_omarchy_complete" "$_comps[theme]"
check "omarchy commands are registered by pattern with the completion" \
  "_omarchy_complete" "$_patcomps[omarchy-*]"

[[ "$fails" -eq 0 ]] && print -r -- PASS || { print -r -- "FAIL: $fails check(s)"; exit 1 }
ZSH
STATUS=${PIPESTATUS[0]}
exit "$STATUS"
