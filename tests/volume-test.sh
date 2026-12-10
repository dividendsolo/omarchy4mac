#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/config"
printf 'export CYAN="0xff00ffff"\n' > "$TMP/config/colors.sh"
export CONFIG_DIR="$TMP/config" LOG="$TMP/log"
for tool in sketchybar osascript; do printf '#!/bin/bash\necho "%s $*" >> "$LOG"\necho 40\n' "$tool" > "$TMP/bin/$tool"; done
printf '#!/bin/bash\necho "MacBook Pro Speakers"\n' > "$TMP/bin/SwitchAudioSource"
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"

check() {
  if [[ "$3" == *"$2"* ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2' in '$3')"; fails=$((fails + 1)); fi
}
check_not() {
  if [[ "$3" != *"$2"* ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (did not expect '$2' in '$3')"; fails=$((fails + 1)); fi
}

echo "volume item:"
block="$(awk '/--add item volume /,/--subscribe volume/' "$ROOT/sketchybar/sketchybarrc")"
check_not "the volume item never polls, since each osascript run leaks WindowServer ports" "update_freq" "$block"
check "the volume item updates on a volume change" "volume_change" "$block"
check "the volume item reads the volume again after sleep" "system_woke" "$block"

: > "$LOG"; NAME=volume SENDER=volume_change INFO=55 bash "$ROOT/sketchybar/plugins/volume.sh"
check_not "a volume change event runs no osascript" "osascript" "$(cat "$LOG")"
check "a volume change event sets the label" "label=55%" "$(cat "$LOG")"

[[ $fails -eq 0 ]] && echo "volume: all passed" || { echo "volume: $fails failed"; exit 1; }
