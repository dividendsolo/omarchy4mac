#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
LINE="omarchy4mac is out of date, run omarchy4mac-update"
fails=0

check() {
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "  ok    $d"
  else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}

commit() {
  git -C "$1" add -A
  git -C "$1" -c user.name=test -c user.email=test@example.com commit -q -m "$2"
}

setup() {
  T="$(mktemp -d)"
  H="$T/home"; STUBS="$T/stubs"; ORIGIN="$T/origin"; CLONE="$T/clone"
  mkdir -p "$H/.local/bin" "$H/Library/LaunchAgents" "$STUBS" "$ORIGIN/bin" "$ORIGIN/lib" "$ORIGIN/launchd" "$ORIGIN/zsh"
  cp "$ROOT/bin/omarchy4mac-update" "$ORIGIN/bin/"
  cp "$ROOT/lib/omarchy4mac-steps.sh" "$ORIGIN/lib/"
  cp "$ROOT"/launchd/*.plist "$ORIGIN/launchd/"
  cp "$ROOT/zsh/omarchy.zsh" "$ORIGIN/zsh/"
  printf '#!/bin/bash\necho hello\n' > "$ORIGIN/bin/omarchy-hello"
  printf 'let x = 1\n' > "$ORIGIN/bin/sample.swift"
  chmod +x "$ORIGIN/bin/omarchy-hello" "$ORIGIN/bin/omarchy4mac-update"
  git -C "$ORIGIN" init -q -b main
  commit "$ORIGIN" one
  git clone -q "file://$ORIGIN" "$CLONE"
  ln -s "$CLONE/bin/omarchy-hello" "$H/.local/bin/omarchy-hello"
  ln -s "$CLONE/bin/omarchy4mac-update" "$H/.local/bin/omarchy4mac-update"
  printf 'binary\n' > "$H/.local/bin/sample"
  cp "$ORIGIN/launchd/com.omarchy-mac.update.plist" "$H/Library/LaunchAgents/"
  mkdir -p "$H/.local/state/omarchy4mac"
  git -C "$CLONE" rev-parse HEAD > "$H/.local/state/omarchy4mac/applied-commit"
  printf '#!/bin/bash\n' > "$STUBS/zoxide"
  printf '#!/bin/bash\n' > "$STUBS/swiftc"
  printf '#!/bin/bash\nexit 0\n' > "$STUBS/theme"
  printf '#!/bin/bash\nexit 0\n' > "$STUBS/launchctl"
  RESP="$T/checks.json"
  printf '{"check_runs":[{"name":"check","status":"completed","conclusion":"success"}]}\n' > "$RESP"
  printf '#!/bin/bash\ncat "%s"\n' "$RESP" > "$STUBS/curl"
  if ! command -v plutil >/dev/null 2>&1; then
    printf '#!/bin/bash\nprintf "[\"%%s\"]\\n" "$*"\n' > "$STUBS/plutil"
  fi
  chmod +x "$STUBS"/*
}

run_shell() {
  OUT="$T/out.txt"
  env -i HOME="$H" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    OMARCHY4MAC_DIR="$CLONE" /bin/zsh -f -c 'source "$OMARCHY4MAC_DIR/zsh/omarchy.zsh"' \
    > "$OUT" 2>&1 < /dev/null
  CODE=$?
}

run_update() {
  OUT="$T/out.txt"
  env -i HOME="$H" USER="${USER:-test}" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
    /bin/bash "$CLONE/bin/omarchy4mac-update" > "$OUT" 2>&1 < /dev/null
  CODE=$?
}

echo "an up-to-date Mac prints nothing:"
setup
run_shell
check "the shell exits 0" [ "$CODE" -eq 0 ]
check "nothing is printed" [ ! -s "$OUT" ]
check "the applied commit equals HEAD" [ "$(cat "$H/.local/state/omarchy4mac/applied-commit")" = "$(git -C "$CLONE" rev-parse HEAD)" ]

echo "an older applied commit prints the line:"
setup
printf '0000000000000000000000000000000000000000\n' > "$H/.local/state/omarchy4mac/applied-commit"
run_shell
check "the line is printed" grep -qxF "$LINE" "$OUT"
check "the line is printed once" [ "$(grep -cF "$LINE" "$OUT")" -eq 1 ]

echo "a missing applied commit prints the line:"
setup
rm "$H/.local/state/omarchy4mac/applied-commit"
run_shell
check "the line is printed" grep -qxF "$LINE" "$OUT"

echo "a bin entry with no link prints the line:"
setup
printf '#!/bin/bash\n' > "$CLONE/bin/omarchy-unlinked"
chmod +x "$CLONE/bin/omarchy-unlinked"
run_shell
check "the line is printed" grep -qxF "$LINE" "$OUT"

echo "a missing update plist prints the line:"
setup
rm "$H/Library/LaunchAgents/com.omarchy-mac.update.plist"
run_shell
check "the line is printed" grep -qxF "$LINE" "$OUT"

echo "omarchy4mac-update leaves applied-commit equal to HEAD:"
setup
printf 'let x = 2\n' > "$ORIGIN/bin/sample.swift"
commit "$ORIGIN" two
run_update
check "the update exits 0" [ "$CODE" -eq 0 ]
check "the clone moved to origin's head" [ "$(git -C "$CLONE" rev-parse HEAD)" = "$(git -C "$ORIGIN" rev-parse HEAD)" ]
check "applied-commit equals HEAD" [ "$(cat "$H/.local/state/omarchy4mac/applied-commit")" = "$(git -C "$ORIGIN" rev-parse HEAD)" ]
run_update
check "a second update exits 0" [ "$CODE" -eq 0 ]
check "applied-commit still equals HEAD" [ "$(cat "$H/.local/state/omarchy4mac/applied-commit")" = "$(git -C "$ORIGIN" rev-parse HEAD)" ]

echo "omarchy4mac-update with no new commits repairs a missing link and update plist:"
setup
rm "$H/.local/bin/omarchy-hello" "$H/Library/LaunchAgents/com.omarchy-mac.update.plist"
run_update
check "the update exits 0" [ "$CODE" -eq 0 ]
check "the bin link is back" [ -L "$H/.local/bin/omarchy-hello" ]
check "the update plist is back" [ -f "$H/Library/LaunchAgents/com.omarchy-mac.update.plist" ]
run_shell
check "a new shell prints nothing" [ ! -s "$OUT" ]

echo "the helper writes HEAD and install.sh calls it on a real run:"
setup
rm "$H/.local/state/omarchy4mac/applied-commit"
HOME="$H" DIR="$CLONE" bash -c 'source "$DIR/lib/omarchy4mac-steps.sh"; omarchy_record_applied "$DIR"'
check "omarchy_record_applied writes HEAD" [ "$(cat "$H/.local/state/omarchy4mac/applied-commit")" = "$(git -C "$CLONE" rev-parse HEAD)" ]
DRYLINE="$(grep -n '^  exit 0$' "$ROOT/install.sh" | tail -1 | cut -d: -f1)"
RECORDLINE="$(grep -n 'omarchy_record_applied "\$DIR"' "$ROOT/install.sh" | head -1 | cut -d: -f1)"
check "install.sh records after the dry-run exit" test "${RECORDLINE:-0}" -gt "${DRYLINE:-999}"

rm -rf "$T"
[[ "$fails" -eq 0 ]] && echo PASS || { echo "FAIL: $fails check(s)"; exit 1; }
