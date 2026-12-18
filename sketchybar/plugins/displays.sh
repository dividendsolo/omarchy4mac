#!/usr/bin/env bash
DISPLAYS_CACHE="$HOME/.cache/sketchybar-displays"
BUILTIN=""; OTHERS=""; PANEL=""

read_displays() {
  read -r BUILTIN OTHERS PANEL <<<"$(
    sketchybar --query displays 2>/dev/null | python3 -c '
import ctypes, ctypes.util, json, os, sys

def builtin_ddids():
    stub = os.environ.get("DISPLAYS_BUILTIN_IDS")
    if stub is not None:
        return {int(part) for part in stub.split(",") if part.strip()}
    cg = ctypes.CDLL(ctypes.util.find_library("CoreGraphics"))
    count = ctypes.c_uint32()
    online = (ctypes.c_uint32 * 32)()
    cg.CGGetOnlineDisplayList(32, online, ctypes.byref(count))
    return {online[i] for i in range(count.value) if cg.CGDisplayIsBuiltin(online[i])}

displays = json.load(sys.stdin)
builtin_ids = builtin_ddids()
builtin, others = [], []
for display in displays:
    arrangement = str(display["arrangement-id"])
    (builtin if display["DirectDisplayID"] in builtin_ids else others).append(arrangement)

if not displays or (builtin_ids and not builtin):
    sys.exit(1)

print(",".join(builtin) or "-", ",".join(others) or "-", 1 if builtin_ids else 0)
' 2>/dev/null
  )"
  if fields_ok; then return 0; fi
  BUILTIN=""; OTHERS=""; PANEL=""
  return 1
}

fields_ok() {
  [[ "$PANEL" =~ ^[01]$ && "$OTHERS" =~ ^(-|[0-9]+(,[0-9]+)*)$ ]] || return 1
  if [ "$PANEL" = 1 ]; then [[ "$BUILTIN" =~ ^[0-9]+(,[0-9]+)*$ ]]; else [ "$BUILTIN" = "-" ]; fi
}

case "${SENDER:-}" in
  display_change|system_woke) ;;
  *)
    if [ -n "$(find "$DISPLAYS_CACHE" -mmin -10 2>/dev/null)" ]; then
      read -r BUILTIN OTHERS PANEL < "$DISPLAYS_CACHE"
      fields_ok || { BUILTIN=""; OTHERS=""; PANEL=""; }
    fi
    ;;
esac

if [ -z "$BUILTIN" ]; then
  for _ in 1 2 3; do
    if read_displays; then
      mkdir -p "${DISPLAYS_CACHE%/*}"
      printf '%s %s %s\n' "$BUILTIN" "$OTHERS" "$PANEL" > "$DISPLAYS_CACHE.$$" && mv "$DISPLAYS_CACHE.$$" "$DISPLAYS_CACHE"
      break
    fi
    sleep 0.3
  done
fi

DISPLAYS_OK=1
if [ -z "$BUILTIN" ]; then
  DISPLAYS_OK=0; BUILTIN="-"; OTHERS="0"
  echo "$(date '+%F %T') displays.sh: detection failed (${NAME:-?})" >> "$HOME/.cache/sketchybar-displays.log"
fi

center_item() {
  local item="$1"; shift
  if [ "$DISPLAYS_OK" = 0 ]; then
    sketchybar --set "$item" "$@"
  elif [ "$OTHERS" != "-" ]; then
    sketchybar --set "$item" drawing=on associated_display="$OTHERS" "$@"
  else
    sketchybar --set "$item" drawing=off
  fi
}
