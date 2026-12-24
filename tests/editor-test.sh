#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
EDITOR="$HERE/../bin/omarchy-editor"
fails=0
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
S="$T/state"; STUBS="$T/stubs"; APPS="$T/apps"; HOME_APPS="$T/home/Applications"
mkdir -p "$S" "$STUBS" "$APPS" "$HOME_APPS"
for app in "Cursor.app" "Sublime Text.app" "Visual Studio Code.app"; do mkdir -p "$APPS/$app"; done
mkdir -p "$HOME_APPS/TextEdit.app"

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/duti" <<'STUB'
S="${EDITOR_STATE:?}"
printf '%s\n' "$*" >> "$S/calls"
case "${1:-}" in
  -s) printf '%s\n' "${DUTI_WRITES:-$2}" > "$S/type-$3" ;;
  -x)
    [ -f "$S/type-$2" ] || exit 1
    bundle="$(cat "$S/type-$2")"
    printf '/Applications/%s.app\n%s\n%s\n' "$bundle" "$bundle" "$bundle" ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$STUBS/duti"

editor() {
  env -i HOME="$T/home" PATH="${EDITOR_PATH:-$STUBS:/usr/bin:/bin}" OMARCHY_PATH_ONLY=1 EDITOR_STATE="$S" \
    OMARCHY_APP_DIRS="${EDITOR_APPS:-$APPS:$HOME_APPS}" DUTI_WRITES="${DUTI_WRITES:-}" \
    /bin/bash "$EDITOR" "$@" 2>&1
}
check() {
  local d="$1" want="$2" got="$3"
  if [ "$got" = "$want" ]; then echo "  ok    $d"
  else echo "  FAIL  $d (expected '$want', got '$got')"; fails=$((fails + 1)); fi
}
calls() { cat "$S/calls" 2>/dev/null || true; }
reset() { : > "$S/calls"; rm -f "$S"/type-*; }

real="$(env -i HOME="$T/home" PATH="/usr/bin:/bin" OMARCHY_PATH_ONLY=1 \
  /bin/bash -c '. "$1"; command -v duti' omarchy "$(dirname "$EDITOR")/../lib/omarchy4mac-env.sh")"
if [ -n "$real" ]; then
  echo "FAIL: the test can reach the real duti ($real) and would change this Mac's default apps; nothing was run"
  exit 1
fi

echo "the installed editors:"
reset
check "the list names only the editors found, in table order" \
  "$(printf 'com.todesktop.230313mzl4w4u92\tCursor\ncom.sublimetext.4\tSublime Text\ncom.apple.TextEdit\tTextEdit\ncom.microsoft.VSCode\tVisual Studio Code')" \
  "$(editor --list)"
check "the list reads duti and sets nothing" "-x txt" "$(calls)"
mkdir -p "$T/empty"
check "an empty app folder lists nothing" "" \
  "$(EDITOR_APPS="$T/empty" editor --list)"

echo "picking an editor:"
reset
said="$(editor com.microsoft.VSCode)"; status=$?
check "a pick exits 0" 0 "$status"
check "a pick names the editor and the three types" \
  "Visual Studio Code opens .txt, .md and .conf" "$said"
check "a pick runs duti for txt, md and conf and reads the choice back" \
  "$(printf -- '-s com.microsoft.VSCode txt all\n-s com.microsoft.VSCode md all\n-s com.microsoft.VSCode conf all\n-x txt')" \
  "$(calls)"
check "the read-back marks the picked editor as current" \
  "$(printf 'com.todesktop.230313mzl4w4u92\tCursor\ncom.sublimetext.4\tSublime Text\ncom.apple.TextEdit\tTextEdit\ncom.microsoft.VSCode\tVisual Studio Code\tcurrent')" \
  "$(editor --list)"

echo "a read-back that disagrees:"
reset
said="$(DUTI_WRITES=com.apple.TextEdit editor com.microsoft.VSCode 2>&1)"; status=$?
check "a disagreeing read-back exits 1" 1 "$status"
check "a disagreeing read-back names what duti holds" \
  "omarchy-editor: duti still opens .txt with com.apple.TextEdit" "$said"

echo "what is refused:"
reset
said="$(editor com.example.NotAnEditor 2>&1)"; status=$?
check "an unknown bundle id exits 1" 1 "$status"
check "an unknown bundle id says so" \
  "omarchy-editor: unknown editor: com.example.NotAnEditor (--list names the installed ones)" "$said"
check "an unknown bundle id runs no duti" "" "$(calls)"
said="$(editor com.panic.Nova 2>&1)"; status=$?
check "an editor whose app is absent exits 1" 1 "$status"
check "an absent editor says so" "omarchy-editor: Nova is not installed here" "$said"
check "an absent editor runs no duti" "" "$(calls)"
said="$(editor 2>&1)"; status=$?
check "no arguments exits 1" 1 "$status"
check "no arguments prints the usage" \
  "usage: omarchy-editor --list          the installed text editors" \
  "$(printf '%s\n' "$said" | head -1)"

echo "duti is not installed:"
mkdir -p "$T/noduti"
reset
check "the list still names the editors without duti" \
  "$(printf 'com.todesktop.230313mzl4w4u92\tCursor\ncom.sublimetext.4\tSublime Text\ncom.apple.TextEdit\tTextEdit\ncom.microsoft.VSCode\tVisual Studio Code')" \
  "$(EDITOR_PATH="$T/noduti:/usr/bin:/bin" editor --list)"
said="$(EDITOR_PATH="$T/noduti:/usr/bin:/bin" editor com.microsoft.VSCode 2>&1)"; status=$?
check "a pick without duti exits 1" 1 "$status"
check "a pick without duti names the install" \
  "omarchy-editor: duti is not installed: brew install duti" "$said"

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
