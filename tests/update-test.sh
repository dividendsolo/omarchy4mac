#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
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
  H="$T/home"; STUBS="$T/stubs"; LOG="$T/calls.log"; ORIGIN="$T/origin"
  mkdir -p "$H/.local/bin" "$STUBS" "$ORIGIN/bin" "$ORIGIN/lib" "$ORIGIN/launchd"
  cp "$ROOT/bin/omarchy4mac-update" "$ORIGIN/bin/"
  cp "$ROOT/lib/omarchy4mac-steps.sh" "$ORIGIN/lib/"
  cp "$ROOT"/launchd/*.plist "$ORIGIN/launchd/"
  printf '#!/bin/bash\necho hello\n' > "$ORIGIN/bin/omarchy-hello"
  printf 'let x = 1\n' > "$ORIGIN/bin/sample.swift"
  chmod +x "$ORIGIN/bin/omarchy-hello" "$ORIGIN/bin/omarchy4mac-update"
  git -C "$ORIGIN" init -q -b main
  commit "$ORIGIN" one
  git clone -q "file://$ORIGIN" "$T/clone"
  ln -s "$T/clone/bin/omarchy4mac-update" "$H/.local/bin/omarchy4mac-update"
  mkdir -p "$H/Library/LaunchAgents"
  cp "$ORIGIN/launchd/com.omarchy-mac.update.plist" "$H/Library/LaunchAgents/"
  for binary in sample theme-appearance-listener omarchy-video-wallpaper; do
    printf 'stub\n' > "$H/.local/bin/$binary"
    chmod +x "$H/.local/bin/$binary"
  done
  printf '#!/bin/bash\n' > "$STUBS/swiftc"
  printf 'echo "swiftc $*" >> "%s"\n' "$LOG" >> "$STUBS/swiftc"
  printf 'out=""\nwhile [ "$#" -gt 0 ]; do\n  if [ "$1" = "-o" ]; then shift; out="$1"; fi\n  shift\ndone\nprintf built > "$out"\nchmod +x "$out"\n' >> "$STUBS/swiftc"
  printf '#!/bin/bash\necho "theme $*" >> "%s"\n' "$LOG" > "$STUBS/theme"
  printf '#!/bin/bash\necho "launchctl $*" >> "%s"\n' "$LOG" > "$STUBS/launchctl"
  RESP="$T/checks.json"
  printf '{"check_runs":[{"name":"check","status":"completed","conclusion":"success"},{"name":"docs","status":"completed","conclusion":"success"}]}\n' > "$RESP"
  printf '#!/bin/bash\necho "curl $*" >> "%s"\nif [ -f "%s/curl-down" ]; then exit 7; fi\ncat "%s"\n' "$LOG" "$T" "$RESP" > "$STUBS/curl"
  if ! command -v plutil >/dev/null 2>&1; then
    printf '#!/bin/bash\nprintf "[\"%%s\"]\\n" "$*"\n' > "$STUBS/plutil"
  fi
  chmod +x "$STUBS"/*
  : > "$LOG"
}

run_update() {
  local script="${1:-$H/.local/bin/omarchy4mac-update}"
  if [ "$#" -gt 0 ]; then shift; fi
  OUT="$T/out.txt"
  : > "$LOG"
  env -i HOME="$H" USER="${USER:-test}" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
      GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
      /bin/bash "$script" "$@" > "$OUT" 2>&1 < /dev/null
  CODE=$?
  LC_ALL=C sed $'s/\033\\[[0-9;]*m//g' "$OUT" > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
}

echo "a newer commit on origin is pulled, linked, synced and restarted:"
setup
printf 'let x = 2\n' > "$ORIGIN/bin/sample.swift"
printf '#!/bin/bash\necho hi\n' > "$ORIGIN/bin/omarchy-hello"
chmod +x "$ORIGIN/bin/omarchy-hello"
commit "$ORIGIN" two
WANT="$(git -C "$ORIGIN" rev-parse HEAD)"
OLD_SHORT="$(git -C "$T/clone" rev-parse --short HEAD)"
run_update
check "exit status is 0" [ "$CODE" -eq 0 ]
check "the clone sits at origin's head" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$WANT" ]
check "the new bin script is linked" [ -L "$H/.local/bin/omarchy-hello" ]
check "the link points into the clone" [ "$(readlink "$H/.local/bin/omarchy-hello")" = "$T/clone/bin/omarchy-hello" ]
check "theme --sync ran" grep -qx 'theme --sync' "$LOG"
AGENTS="$(ls "$ROOT"/launchd/*.plist | wc -l | tr -d ' ')"
check "every other launchd agent was loaded" [ "$(grep -c '^launchctl load' "$LOG")" -eq "$((AGENTS - 1))" ]
check "the other agents were unloaded first" [ "$(grep -c '^launchctl unload' "$LOG")" -eq "$((AGENTS - 1))" ]
check "the update agent never unloads itself" bash -c "! grep -q '^launchctl unload.*com.omarchy-mac.update.plist' '$LOG'"
check "the update agent never reloads itself" bash -c "! grep -q '^launchctl load.*com.omarchy-mac.update.plist' '$LOG'"
check "the update agent's installed plist is refreshed" [ -f "$H/Library/LaunchAgents/com.omarchy-mac.update.plist" ]
check "the pulled .swift change rebuilt its binary" grep -q 'sample.swift' "$LOG"
check "the output names the old and new short commit" grep -q "$OLD_SHORT -> $(git -C "$T/clone" rev-parse --short HEAD)" "$OUT"
check "the output names the commit count" grep -q '1 commit(s) pulled' "$OUT"
check "the update asked GitHub for the new commit's checks" grep -q "^curl .*commits/$WANT/check-runs" "$LOG"

echo "a commit with a failed check is refused and changes nothing:"
setup
printf '#!/bin/bash\necho marker\n' > "$ORIGIN/bin/omarchy-hello"
chmod +x "$ORIGIN/bin/omarchy-hello"
commit "$ORIGIN" two
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
printf '{"check_runs":[{"name":"check","status":"completed","conclusion":"success"},{"name":"docs","status":"completed","conclusion":"failure"}]}\n' > "$RESP"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "it says the new head has not passed the checks" grep -q 'not passed the repo' "$OUT"
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]
check "the new script was not linked" [ ! -e "$H/.local/bin/omarchy-hello" ]
check "no theme sync" bash -c "! grep -q theme '$LOG'"

echo "a pending check is refused and changes nothing:"
setup
printf '#!/bin/bash\necho marker\n' > "$ORIGIN/bin/omarchy-hello"
chmod +x "$ORIGIN/bin/omarchy-hello"
commit "$ORIGIN" two
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
printf '{"check_runs":[{"name":"check","status":"in_progress","conclusion":null}]}\n' > "$RESP"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]
check "no theme sync" bash -c "! grep -q theme '$LOG'"

echo "a commit with no check run at all is refused:"
setup
printf '#!/bin/bash\necho marker\n' > "$ORIGIN/bin/omarchy-hello"
chmod +x "$ORIGIN/bin/omarchy-hello"
commit "$ORIGIN" two
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
printf '{"check_runs":[]}\n' > "$RESP"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]

echo "a commit with no check job, only another run, is refused:"
setup
printf '#!/bin/bash\necho marker\n' > "$ORIGIN/bin/omarchy-hello"
chmod +x "$ORIGIN/bin/omarchy-hello"
commit "$ORIGIN" two
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
printf '{"check_runs":[{"name":"docs","status":"completed","conclusion":"success"}]}\n' > "$RESP"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]

echo "when GitHub cannot be reached the update is refused:"
setup
printf '#!/bin/bash\necho marker\n' > "$ORIGIN/bin/omarchy-hello"
chmod +x "$ORIGIN/bin/omarchy-hello"
commit "$ORIGIN" two
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
: > "$T/curl-down"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "it says the new head has not passed the checks" grep -q 'not passed the repo' "$OUT"
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]

echo "nothing new on origin:"
setup
run_update
check "it exits 0" [ "$CODE" -eq 0 ]
check "it says it is up to date" grep -q 'already up to date at' "$OUT"
check "no swift rebuild" bash -c "! grep -q swiftc '$LOG'"
check "no theme sync" bash -c "! grep -q theme '$LOG'"
check "no service restart" bash -c "! grep -q launchctl '$LOG'"
check "no check query was made" bash -c "! grep -q '^curl ' '$LOG'"

echo "a missing binary is rebuilt with nothing pulled:"
setup
rm "$H/.local/bin/sample"
run_update
check "it exits 0" [ "$CODE" -eq 0 ]
check "it says it is up to date" grep -q 'already up to date at' "$OUT"
check "the binary was rebuilt" grep -q 'sample.swift' "$LOG"
check "no theme sync" bash -c "! grep -q theme '$LOG'"
check "no service restart" bash -c "! grep -q launchctl '$LOG'"

echo "a missing ~/.local/bin is created for the rebuild:"
setup
rm -rf "$H/.local/bin"
run_update "$T/clone/bin/omarchy4mac-update"
check "it exits 0" [ "$CODE" -eq 0 ]
check "the binary was rebuilt" [ -x "$H/.local/bin/sample" ]
check "swiftc ran for the missing binary" grep -q 'sample.swift' "$LOG"

echo "a pulled change to a .swift file rebuilds its binary:"
setup
printf 'let x = 3\n' > "$ORIGIN/bin/sample.swift"
commit "$ORIGIN" three
before="$(cat "$H/.local/bin/sample")"
run_update
check "it exits 0" [ "$CODE" -eq 0 ]
check "swiftc ran for the changed file" grep -q 'sample.swift' "$LOG"
check "the binary was rewritten" bash -c "[[ \"\$(cat '$H/.local/bin/sample')\" != \"$before\" ]]"

echo "an uncommitted change stops it and changes nothing:"
setup
printf 'local edit\n' > "$T/clone/bin/omarchy-hello"
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
BODY_BEFORE="$(cat "$T/clone/bin/omarchy-hello")"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "it names the uncommitted change" grep -q 'uncommitted changes' "$OUT"
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]
check "the file is unchanged" [ "$(cat "$T/clone/bin/omarchy-hello")" = "$BODY_BEFORE" ]
check "no theme sync" bash -c "! grep -q theme '$LOG'"

echo "a refused update writes its reason to stderr, which the launchd agent sends to the log:"
setup
printf 'local edit\n' > "$T/clone/bin/omarchy-hello"
env -i HOME="$H" USER="${USER:-test}" PATH="$STUBS:/usr/bin:/bin" TMPDIR="$T" \
    GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
    /bin/bash "$H/.local/bin/omarchy4mac-update" > "$T/stdout.txt" 2> "$T/stderr.txt" < /dev/null || true
check "the reason is on stderr" grep -q 'uncommitted changes' "$T/stderr.txt"
check "nothing is printed on stdout" [ ! -s "$T/stdout.txt" ]

echo "a branch other than main stops it and changes nothing:"
setup
git -C "$T/clone" checkout -q -b feature
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "it names the branch" grep -q 'not main' "$OUT"
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]
check "the branch is still the one it found" [ "$(git -C "$T/clone" rev-parse --abbrev-ref HEAD)" = feature ]

echo "a local-only commit stops it and changes nothing:"
setup
git -C "$T/clone" -c user.name=test -c user.email=test@example.com commit -q --allow-empty -m local
HEAD_BEFORE="$(git -C "$T/clone" rev-parse HEAD)"
run_update
check "it exits non-zero" [ "$CODE" -ne 0 ]
check "it names the commits origin/main does not have" grep -q 'origin/main does not have' "$OUT"
check "HEAD did not move" [ "$(git -C "$T/clone" rev-parse HEAD)" = "$HEAD_BEFORE" ]

echo "a folder that is not a clone stops it and changes nothing:"
T="$(mktemp -d)"; mkdir -p "$T/home" "$T/notclone"
printf 'keep\n' > "$T/notclone/keep"
out="$(env -i HOME="$T/home" PATH="$STUBS:/usr/bin:/bin" OMARCHY4MAC_DIR="$T/notclone" \
       /bin/bash "$ROOT/bin/omarchy4mac-update" 2>&1 < /dev/null)"
code=$?
check "it exits non-zero" [ "$code" -ne 0 ]
check "it says the folder is not a clone" grep -q 'not a git clone' <<<"$out"
check "the folder is untouched" [ "$(ls -A "$T/notclone")" = keep ]
rm -rf "$T"

echo "install.sh's link step links the new command:"
T="$(mktemp -d)"; H2="$T/home"; mkdir -p "$H2"
(
  HOME="$H2"; DRY=0; STAMP=test; TILDE="~"; DIR="$ROOT"
  say() { :; }
  run() { "$@"; }
  source "$ROOT/lib/omarchy4mac-steps.sh"
  omarchy_link_bin "$ROOT"
)
check "~/.local/bin/omarchy4mac-update is a link" [ -L "$H2/.local/bin/omarchy4mac-update" ]
check "the link points at the repo's script" [ "$(readlink "$H2/.local/bin/omarchy4mac-update")" = "$ROOT/bin/omarchy4mac-update" ]

rm -rf "$T"

[[ "$fails" -eq 0 ]] && echo PASS || { echo "FAIL: $fails check(s)"; exit 1; }
