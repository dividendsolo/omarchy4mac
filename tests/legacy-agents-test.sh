#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
H="$T/home"; STUBS="$T/stubs"; LOG="$T/calls.log"
AGENTS="$H/Library/LaunchAgents"
mkdir -p "$AGENTS" "$STUBS"
: >"$LOG"
printf '#!/bin/bash\necho "launchctl $*" >> "%s"\n' "$LOG" >"$STUBS/launchctl"
chmod +x "$STUBS/launchctl"

legacy() {
  sed "s|/Users/YOU|$H|g" "$ROOT/launchd/$1" >"$AGENTS/$2"
  plutil -replace Label -string "${2%.plist}" "$AGENTS/$2"
}
legacy com.omarchy-mac.aerospace-keepalive.plist com.james.aerospace-keepalive.plist
legacy com.omarchy-mac.theme-appearance.plist com.james.theme-appearance.plist
cat >"$AGENTS/com.james.foreman.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.james.foreman</string>
<key>ProgramArguments</key><array><string>$H/foreman</string></array>
</dict></plist>
PLIST

PATH="$STUBS:/usr/bin:/bin" HOME="$H" LISTENER=1 PLAYER=1 bash -c "
DIR='$ROOT'
say() { echo \"==> \$*\"; }
run() { \"\$@\"; }
. '$ROOT/lib/omarchy4mac-steps.sh'
omarchy_load_launchd '$ROOT'" >/dev/null 2>&1

echo "An older agent that starts the same program as ours is retired (two AeroSpace servers flash the windows):"
check "the old AeroSpace agent is removed" no "$([ -e "$AGENTS/com.james.aerospace-keepalive.plist" ] && echo yes || echo no)"
check "the old AeroSpace agent is unloaded" 1 "$(grep -c "^launchctl unload $AGENTS/com.james.aerospace-keepalive.plist$" "$LOG")"
check "the old theme listener agent is removed" no "$([ -e "$AGENTS/com.james.theme-appearance.plist" ] && echo yes || echo no)"
check "our AeroSpace agent is installed" yes "$([ -e "$AGENTS/com.omarchy-mac.aerospace-keepalive.plist" ] && echo yes || echo no)"
check "an unrelated agent stays" yes "$([ -e "$AGENTS/com.james.foreman.plist" ] && echo yes || echo no)"
check "an unrelated agent is not unloaded" 0 "$(grep -c "com.james.foreman" "$LOG")"

[ "$fails" -eq 0 ] && echo "PASS" || { echo "$fails failed"; exit 1; }
