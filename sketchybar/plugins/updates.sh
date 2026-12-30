#!/usr/bin/env bash
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/plugins/displays.sh"

if ! OUTDATED="$(brew outdated --quiet 2>/dev/null)"; then
  sketchybar --set "$NAME" drawing=on icon="󰚰" icon.color="$FG" label="!" label.color="$FG"
  exit 0
fi
COUNT="$(printf '%s' "$OUTDATED" | grep -c .)"
if [ "${COUNT:-0}" -gt 0 ]; then
  center_item "$NAME" drawing=on icon="󰚰" icon.color="$ORANGE" label="$COUNT" label.color="$FG"
else
  sketchybar --set "$NAME" drawing=off
fi
