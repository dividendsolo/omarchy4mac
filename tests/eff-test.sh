#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"

printf '%s\n' '#!/bin/bash' "printf '%s\\n' \"+call writefile([], 'marker')\"" > "$TMP/bin/fzf"
printf '%s\n' '#!/bin/bash' 'printf "%s\n" "$@"' > "$TMP/bin/editor"
chmod +x "$TMP/bin/fzf" "$TMP/bin/editor"

fails=0
check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

OUT="$(PATH="$TMP/bin:$PATH" EDITOR="$TMP/bin/editor" ZSH_FILE="$ROOT/zsh/omarchy.zsh" zsh -f <<'ZSH'
source "$ZSH_FILE"
eff
ZSH
)"

ARGS="$(printf '%s\n' "$OUT" | tail -n 2)"
check "eff passes the picked name after an end-of-options mark" \
  "$(printf -- '--\n+call writefile([], '\''marker'\'')')" "$ARGS"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
