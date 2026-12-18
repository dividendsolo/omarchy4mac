#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"

battery_health() {
  local report cap design
  report="$(cat)"
  cap="$(printf '%s\n' "$report" | sed -n 's/^[[:space:]]*"AppleRawMaxCapacity" = \([0-9][0-9]*\).*/\1/p' | head -1)"
  design="$(printf '%s\n' "$report" | sed -n 's/^[[:space:]]*"DesignCapacity" = \([0-9][0-9]*\).*/\1/p' | head -1)"
  [ -n "$cap" ] && [ -n "$design" ] || return 1
  [ "$((10#$design))" -gt 0 ] || return 1
  printf '%d%%\n' "$(( (100 * 10#$cap + 10#$design / 2) / 10#$design ))"
}

PERCENTAGE="$(pmset -g batt | grep -Eo '[0-9]+%' | head -1 | tr -d '%')"
CHARGING="$(pmset -g batt | grep -c 'AC Power')"

[ -z "$PERCENTAGE" ] && exit 0

HEALTH="$(ioreg -rn AppleSmartBattery 2>/dev/null | battery_health)"
LABEL="${PERCENTAGE}%"
[ -n "$HEALTH" ] && LABEL="${PERCENTAGE}% · ${HEALTH}"

if [ "$CHARGING" -gt 0 ]; then
  ICON="󰂄"
  COLOR="$GREEN"
else
  case "$PERCENTAGE" in
    100|9[0-9]) ICON="󰁹"; COLOR="$GREEN" ;;
    [7-8][0-9]) ICON="󰂀"; COLOR="$GREEN" ;;
    [4-6][0-9]) ICON="󰁾"; COLOR="$YELLOW" ;;
    [2-3][0-9]) ICON="󰁼"; COLOR="$ORANGE" ;;
    *)          ICON="󰂃"; COLOR="$RED" ;;
  esac
fi

sketchybar --set "$NAME" \
  icon="$ICON" \
  icon.color="$COLOR" \
  label="$LABEL"
