#!/usr/bin/env bash

drive_id() {
  case "$1" in
    drive_proton) echo ch.protonmail.drive ;;
    drive_google) echo com.google.drivefs ;;
    drive_dropbox) echo com.getdropbox.dropbox ;;
    drive_onedrive) echo com.microsoft.OneDrive ;;
    *) return 1 ;;
  esac
}

case "${1:-}" in
  --list)
    printf '%s\n' drive_proton drive_google drive_dropbox drive_onedrive
    exit 0
    ;;
  --open)
    id="$(drive_id "${2:-}")" || exit 1
    exec open -b "$id"
    ;;
esac

id="$(drive_id "${NAME:-}")" || exit 0

if lsappinfo list 2>/dev/null | grep -qF "bundleID=\"$id\""; then
  sketchybar --set "$NAME" \
    drawing=on \
    icon.drawing=off \
    label.drawing=off \
    background.image="app.$id" \
    background.image.scale=0.5 \
    background.drawing=on
else
  sketchybar --set "$NAME" drawing=off
fi
