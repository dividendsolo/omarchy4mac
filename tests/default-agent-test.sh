#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$HERE/../bin/omarchy-default-agent"
fails=0
check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" HOMEBREW_PREFIX="$TMP/brew"
BIN="$HOME/.local/bin"
export PATH="$BIN:/usr/bin:/bin" OMARCHY_PATH_ONLY=1
LOG="$TMP/log" FILE="$HOME/.config/omarchy/defaults/agent"
mkdir -p "$BIN" "$HOMEBREW_PREFIX/bin" "${FILE%/*}"
for tool in open brew npm; do
  printf '#!/bin/bash\necho "%s $*" >>"%s"\nexit ${INSTALL_EXIT:-0}\n' "$tool" "$LOG" >"$BIN/$tool"
done
printf '#!/bin/bash\necho "curl $*" >>"%s"\necho "exit ${INSTALL_EXIT:-0}"\n' "$LOG" >"$BIN/curl"
printf '#!/bin/bash\nPATH="%s:/usr/bin:/bin" exec /bin/zsh -f -c "${@: -1}"\n' "$BIN" >"$BIN/zsh"
printf '#!/bin/bash\necho 17179869184\n' >"$BIN/sysctl"
chmod +x "$BIN"/*
export OMARCHY_MODEL_LIST="$TMP/models.tsv"
printf 'qwen3:8b\tQwen3 8B\t5.2\ngpt-oss:20b\tGPT-OSS 20B\t13\n' >"$OMARCHY_MODEL_LIST"

reset() { echo claude >"$FILE"; : >"$LOG"; rm -f "$BIN/codex"; }

echo "a missing agent is installed when chosen:"
reset
out=$("$SCRIPT" codex); status=$?
check "menu pick exits 0" 0 "$status"
check "menu pick says it installs" "Agent|||Installing Codex in Ghostty" "$out"
check "menu pick opens Ghostty on the install" \
  "open -na Ghostty --args -e $BIN/omarchy-tui $BIN/omarchy-default-agent --install codex" "$(cat "$LOG")"
check "menu pick keeps the default until the install ends" claude "$(cat "$FILE")"

reset
out=$("$SCRIPT" --install codex); status=$?
check "install exits 0" 0 "$status"
check "install runs brew" "brew install --cask codex" "$(cat "$LOG")"
check "install makes it the default" codex "$(cat "$FILE")"

reset
out=$(INSTALL_EXIT=1 "$SCRIPT" --install codex 2>&1); status=$?
check "failed install exits 1" 1 "$status"
check "failed install keeps the default" claude "$(cat "$FILE")"

echo "each agent's installer:"
for pair in "claude|brew install --cask claude-code" "grok|npm install -g @xai-official/grok" \
  "openclaw|npm install -g openclaw@latest" \
  "hermes|curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh"; do
  reset; echo codex >"$FILE"
  "$SCRIPT" --install "${pair%%|*}" >/dev/null 2>&1
  check "${pair%%|*} installs with ${pair#*|}" "${pair#*|}" "$(cat "$LOG")"
  check "${pair%%|*} is then the default" "${pair%%|*}" "$(cat "$FILE")"
done

echo "the list the agents panel reads:"
reset
check "--list names every agent once, in order" \
  $'claude\tClaude Code\ncodex\tCodex\ngrok\tGrok\nhermes\tHermes\nopenclaw\tOpenClaw\nollama:gpt-oss:20b\tGPT-OSS 20B\nollama:qwen3:8b\tQwen3 8B' "$("$SCRIPT" --list)"
check "--list changes no default" claude "$(cat "$FILE")"

echo "an installed agent:"
reset
printf '#!/bin/bash\n' >"$BIN/codex"; chmod +x "$BIN/codex"
out=$("$SCRIPT" codex)
check "becomes the default at once" codex "$(cat "$FILE")"
check "installs nothing" "" "$(cat "$LOG")"
check "says so" "Agent|||Codex is the default agent" "$out"

(( fails == 0 )) && echo PASS || { echo "FAIL: $fails check(s)"; exit 1; }
