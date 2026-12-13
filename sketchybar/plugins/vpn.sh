#!/usr/bin/env bash
TAILSCALE_ID="io.tailscale.ipn"
connected_lines="$(scutil --nc list 2>/dev/null | grep -F '(Connected)')"

if [ "$NAME" = "tailscale" ]; then
  match="$(grep -F "$TAILSCALE_ID" <<<"$connected_lines" | head -n 1)"
else
  match="$(grep -vF "$TAILSCALE_ID" <<<"$connected_lines" | head -n 1)"
fi

app_id="$(sed -n 's/.*\[VPN:\([^]]*\)\].*/\1/p' <<<"$match")"

if [ -n "$app_id" ]; then
  sketchybar --set "$NAME" \
    drawing=on \
    icon.drawing=off \
    label.drawing=off \
    background.image="app.$app_id" \
    background.image.scale=0.5 \
    background.drawing=on
else
  sketchybar --set "$NAME" drawing=off
fi
