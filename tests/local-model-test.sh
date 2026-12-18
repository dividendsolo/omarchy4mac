#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HERE/../bin"
OLLAMA="$BIN_DIR/omarchy-ollama"
DEFAULT_AGENT="$BIN_DIR/omarchy-default-agent"
AGENT="$BIN_DIR/omarchy-agent"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}
matches() {
  if [[ "$3" =~ $2 ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected /$2/, got '$3')"; fails=$((fails + 1)); fi
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" HOMEBREW_PREFIX="$TMP/brew"
LOG="$TMP/log"
mkdir -p "$HOME/.local/bin" "$HOME/.bun/bin" "$HOMEBREW_PREFIX/bin" "$HOME/code" \
  "$HOME/.config/omarchy/defaults"
TBIN="$HOME/.local/bin"
AGENT_FILE="$HOME/.config/omarchy/defaults/agent"
export OMARCHY_TEST_LOG="$LOG" OMARCHY_MODEL_LIST="$TMP/models.tsv"

stub() { { printf '#!/bin/bash\n'; cat; } >"$TBIN/$1"; chmod +x "$TBIN/$1"; }

stub sysctl <<'STUB'
echo "${OMARCHY_TEST_MEMORY:-17179869184}"
STUB
stub brew <<'STUB'
echo "brew $*" >>"$OMARCHY_TEST_LOG"
if [ "${1:-} ${2:-}" = "install ollama" ] && [ "${OMARCHY_TEST_BREW_EXIT:-0}" = 0 ]; then
  : >"$OMARCHY_TEST_INSTALLED"
fi
exit "${OMARCHY_TEST_BREW_EXIT:-0}"
STUB
stub tailscale <<'STUB'
if [ "${1:-} ${2:-}" = "ip -4" ] && [ -n "${OMARCHY_TEST_TAILNET:-}" ]; then
  echo "$OMARCHY_TEST_TAILNET"; exit 0
fi
exit 1
STUB
stub open <<'STUB'
echo "open $*" >>"$OMARCHY_TEST_LOG"
STUB
stub zsh <<'STUB'
echo "$*" >>"$OMARCHY_TEST_LOG"
STUB
MARK="$TMP/ollama-installed"
UP="$TMP/ollama-up"
export OMARCHY_TEST_INSTALLED="$MARK" OMARCHY_TEST_UP="$UP"
stub ollama <<'STUB'
if [ -n "${OMARCHY_TEST_OLLAMA_BROKEN:-}" ] && [ ! -f "$OMARCHY_TEST_INSTALLED" ]; then exit 1; fi
[ -f "$OMARCHY_TEST_INSTALLED" ] || { echo "ollama: command not found" >&2; exit 127; }
case "${1:-}" in
  --version|version) exit 0 ;;
esac
echo "ollama $* host=${OLLAMA_HOST:-none}" >>"$OMARCHY_TEST_LOG"
case "${1:-}" in
  serve)
    echo "${OLLAMA_HOST:-127.0.0.1:11434}" >"$OMARCHY_TEST_UP"
    exit 0
    ;;
esac
if [ "$(cat "$OMARCHY_TEST_UP" 2>/dev/null)" != "${OLLAMA_HOST:-127.0.0.1:11434}" ]; then
  echo "Error: could not connect to ollama server, run 'ollama serve' to start it" >&2
  exit 1
fi
case "${1:-}" in
  list)
    [ -n "${OMARCHY_TEST_PULLED:-}" ] && printf 'NAME            ID              SIZE      MODIFIED\n%s   11aa22bb    5.2 GB    2 days ago\n' "$OMARCHY_TEST_PULLED"
    exit 0
    ;;
  pull) exit "${OMARCHY_TEST_PULL_EXIT:-0}" ;;
  *) exit 0 ;;
esac
STUB
stub curl <<'STUB'
url="${!#}"
host="${url#http://}"
host="${host%%/*}"
[ "$(cat "$OMARCHY_TEST_UP" 2>/dev/null)" = "$host" ] || exit 7
echo '{"version":"0.12.0"}'
STUB
export PATH="$TBIN:$HOMEBREW_PREFIX/bin:/usr/bin:/bin"
ln -s "$OLLAMA" "$TBIN/omarchy-ollama"

printf 'qwen3:4b\tQwen3 4B\t2.6\nqwen3:8b\tQwen3 8B\t5.2\ngpt-oss:20b\tGPT-OSS 20B\t13\ngemma3:27b\tGemma3 27B\t17\nllama3.3:70b\tLlama 3.3 70B\t43\n' \
  >"$OMARCHY_MODEL_LIST"

prepare() {
  : >"$LOG"
  echo claude >"$AGENT_FILE"
  rm -rf "$HOMEBREW_PREFIX/bin/ollama" "$HOME/.local/state/omarchy4mac"
  rm -f "$MARK" "$UP"
  unset OMARCHY_TEST_PULLED OMARCHY_TEST_PULL_EXIT OMARCHY_TEST_BREW_EXIT OMARCHY_TEST_TAILNET OMARCHY_TEST_OLLAMA_BROKEN
}

await_line() {
  local i
  for ((i = 0; i < 40; i++)); do
    grep -qx -- "$1" "$LOG" && return 0
    sleep 0.05
  done
  return 1
}

have_ollama() {
  : >"$MARK"
}

echo "the models that fit this Mac:"
check "a 16 GB Mac: the largest that fits is recommended, then the rest that fit" \
  $'ollama:gpt-oss:20b\tGPT-OSS 20B\t13 GB · recommended\nollama:qwen3:8b\tQwen3 8B\t5.2 GB\nollama:qwen3:4b\tQwen3 4B\t2.6 GB' \
  "$(OMARCHY_TEST_MEMORY=17179869184 "$OLLAMA" --list)"
check "an 8 GB Mac hides the models that need more" \
  $'ollama:qwen3:8b\tQwen3 8B\t5.2 GB · recommended\nollama:qwen3:4b\tQwen3 4B\t2.6 GB' \
  "$(OMARCHY_TEST_MEMORY=8589934592 "$OLLAMA" --list)"
check "a 32 GB Mac takes the 27B model" \
  $'ollama:gemma3:27b\tGemma3 27B\t17 GB · recommended\nollama:gpt-oss:20b\tGPT-OSS 20B\t13 GB\nollama:qwen3:8b\tQwen3 8B\t5.2 GB\nollama:qwen3:4b\tQwen3 4B\t2.6 GB' \
  "$(OMARCHY_TEST_MEMORY=34359738368 "$OLLAMA" --list)"
check "a 4 GB Mac fits no model, so the list is empty" "" \
  "$(OMARCHY_TEST_MEMORY=4294967296 "$OLLAMA" --list)"
check "the catalogue this repo ships has a model, a label and a size on every line" "" \
  "$(awk -F'\t' 'NF != 3 || $1 == "" || $2 == "" || $3 !~ /^[0-9]+(\.[0-9]+)?$/ { print NR }' "$BIN_DIR/../omarchy/local-models.tsv")"
check "an 8 GB Mac gets a model from the shipped catalogue" "ollama:qwen3:8b" \
  "$(OMARCHY_MODEL_LIST="$BIN_DIR/../omarchy/local-models.tsv" OMARCHY_TEST_MEMORY=8589934592 "$OLLAMA" --list | cut -f1)"
check "the shipped catalogue names its models to Ollama" "" \
  "$(awk -F'\t' '$1 !~ /^[a-z0-9][a-z0-9._-]*(:[a-z0-9._-]+)?$/ { print $1 }' "$BIN_DIR/../omarchy/local-models.tsv")"

echo "picking a model installs it, serves it and stars it:"
prepare
out="$("$OLLAMA" --install qwen3:8b)"; status=$?
check "installing exits 0" 0 "$status"
matches "installing says where it serves and what it pulls" \
  'Serving Ollama at 127\.0\.0\.1:11434.*Pulling Qwen3 8B \(5.2 GB\)' "$(echo "$out" | tr '\n' ' ')"
check "install runs brew, then the serve, then the pull through that server" \
  $'brew install ollama\nollama serve host=127.0.0.1:11434\nollama list host=127.0.0.1:11434\nollama pull qwen3:8b host=127.0.0.1:11434' "$(cat "$LOG")"
check "the pick writes the model as the default agent" "ollama:qwen3:8b" \
  "$(prepare; "$DEFAULT_AGENT" --install ollama:qwen3:8b >/dev/null 2>&1; cat "$AGENT_FILE")"
check "and says so" "Agent|||Qwen3 8B is the default agent" \
  "$(prepare; "$DEFAULT_AGENT" --install ollama:qwen3:8b 2>&1 | tail -1)"

prepare
have_ollama
OMARCHY_TEST_PULLED=qwen3:8b
export OMARCHY_TEST_PULLED
check "a model already here is starred without a terminal" "ollama:qwen3:8b" \
  "$("$DEFAULT_AGENT" ollama:qwen3:8b >/dev/null 2>&1; cat "$AGENT_FILE")"
check "and opens no window" "0" "$(grep -c '^open' "$LOG")"
unset OMARCHY_TEST_PULLED

prepare
have_ollama
out="$("$DEFAULT_AGENT" ollama:qwen3:8b)"; status=$?
check "a model not pulled yet installs in a terminal" 0 "$status"
check "the pick says it installs" "Agent|||Installing Qwen3 8B in Ghostty" "$out"
check "and keeps the default until the pull ends" "claude" "$(cat "$AGENT_FILE")"
matches "the terminal runs the install of that model" \
  "open -na Ghostty --args -e $TBIN/omarchy-tui $TBIN/omarchy-default-agent --install ollama:qwen3:8b" \
  "$(cat "$LOG")"

prepare
export OMARCHY_TEST_PULL_EXIT=1
"$DEFAULT_AGENT" --install ollama:qwen3:8b >/dev/null 2>&1; status=$?
check "a failed pull exits 1" 1 "$status"
check "a failed pull keeps the default agent" "claude" "$(cat "$AGENT_FILE")"
unset OMARCHY_TEST_PULL_EXIT

prepare
"$DEFAULT_AGENT" --install ollama:llama3.3:70b >/dev/null 2>&1; status=$?
check "a model too big for this Mac is refused" 1 "$status"
check "and nothing is installed" "" "$(cat "$LOG")"
check "and the default is unchanged" "claude" "$(cat "$AGENT_FILE")"

prepare
"$DEFAULT_AGENT" --install ollama:nonexistent:1b >/dev/null 2>&1; status=$?
check "a model the catalogue does not name is refused" 1 "$status"

prepare
export OMARCHY_TEST_BREW_EXIT=1
"$OLLAMA" --install qwen3:8b >/dev/null 2>&1; status=$?
check "a failed brew install exits 1" 1 "$status"
check "and stops before the pull" "brew install ollama" "$(cat "$LOG")"
unset OMARCHY_TEST_BREW_EXIT

prepare
export OMARCHY_TEST_OLLAMA_BROKEN=1
"$OLLAMA" --install qwen3:8b >/dev/null 2>&1; status=$?
check "a binary named ollama that does not run is installed over" 0 "$status"
check "and brew is what repairs it" "brew install ollama" "$(head -1 "$LOG")"
await_line "ollama serve host=127.0.0.1:11434"
unset OMARCHY_TEST_OLLAMA_BROKEN

echo "a server that is down is started before Ollama is asked anything:"
prepare
have_ollama
OMARCHY_TEST_PULLED=qwen3:8b "$DEFAULT_AGENT" --install ollama:qwen3:8b >/dev/null 2>&1; status=$?
check "after a reboot, a pulled model starts its server and is not pulled again" 0 "$status"
check "the server starts before the list" \
  $'ollama serve host=127.0.0.1:11434\nollama list host=127.0.0.1:11434' "$(cat "$LOG")"
check "and the model stays the default" "ollama:qwen3:8b" "$(cat "$AGENT_FILE")"

prepare
have_ollama
"$OLLAMA" --run qwen3:8b >/dev/null 2>&1; status=$?
check "running a model after a reboot exits 0" 0 "$status"
check "the run starts the server, then runs the model through it" \
  $'ollama serve host=127.0.0.1:11434\nollama run qwen3:8b host=127.0.0.1:11434' "$(cat "$LOG")"

prepare
have_ollama
echo 127.0.0.1:11434 >"$UP"
"$OLLAMA" --install qwen3:8b >/dev/null 2>&1; status=$?
check "a server that already answers is used" 0 "$status"
check "and no second server starts" "0" "$(grep -c '^ollama serve' "$LOG")"

prepare
have_ollama
OMARCHY_TEST_PULLED=qwen3:8b "$OLLAMA" --pulled qwen3:8b; status=$?
check "after a reboot, --pulled starts the server and finds the model" 0 "$status"
"$OLLAMA" --pulled qwen3:4b; status=$?
check "and a model not here is not pulled" 1 "$status"

prepare
"$OLLAMA" --pulled qwen3:8b; status=$?
check "with no Ollama, nothing is pulled" 1 "$status"
check "and no server is started" "" "$(cat "$LOG")"

echo "sharing the server on the tailnet:"
prepare
check "the command line without sharing stays on this Mac" "OLLAMA_HOST=127.0.0.1:11434 ollama serve" \
  "$("$OLLAMA" --serve --dry-run)"
check "sharing binds the tailnet address" "OLLAMA_HOST=198.51.100.7:11434 ollama serve" \
  "$(OMARCHY_TEST_TAILNET=198.51.100.7 "$OLLAMA" --serve --share --dry-run)"
OMARCHY_TEST_TAILNET= "$OLLAMA" --serve --share --dry-run >/dev/null 2>&1; status=$?
check "sharing with no tailnet address exits 1" 1 "$status"
check "sharing with no tailnet address serves nothing" "" "$(cat "$LOG")"

prepare
have_ollama
"$OLLAMA" --serve >/dev/null 2>&1
await_line "ollama serve host=127.0.0.1:11434"
"$OLLAMA" --serve --share >/dev/null 2>&1
check "a failed share starts no second server" "1" "$(grep -c '^ollama serve' "$LOG")"

prepare
have_ollama
OMARCHY_TEST_TAILNET=198.51.100.7 "$OLLAMA" --serve --share >/dev/null 2>&1
"$OLLAMA" --run qwen3:8b >/dev/null 2>&1
check "a model runs through the shared server, with no second server" \
  $'ollama serve host=198.51.100.7:11434\nollama run qwen3:8b host=198.51.100.7:11434' "$(cat "$LOG")"

echo "the launcher (bin/omarchy-agent) opens a local model:"
stub omarchy-default-agent <<'STUB'
if [ "${1:-}" = "--list" ]; then printf 'ollama:qwen3:8b\tQwen3 8B\n'; exit 0; fi
echo ollama:qwen3:8b
STUB
prepare
: >"$LOG"
"$AGENT" ollama:qwen3:8b >/dev/null 2>&1
matches "the launcher installs the model, then runs it through its server" \
  'omarchy-default-agent --install ollama:qwen3:8b && exec omarchy-ollama --run qwen3:8b' "$(cat "$LOG")"
: >"$LOG"
"$AGENT" 'ollama:qwen3:8b; touch '"$TMP"'/pwned' >/dev/null 2>&1; status=$?
check "a model id outside the list is refused" 1 "$status"
check "and nothing is run" "" "$(cat "$LOG")"
check "and nothing is written" 1 "$(test -e "$TMP/pwned" && echo 0 || echo 1)"

[[ "$fails" -eq 0 ]] && echo PASS || { echo "FAIL: $fails check(s)"; exit 1; }
