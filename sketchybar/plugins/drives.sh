#!/usr/bin/env bash

drive_ids() {
  case "$1" in
    drive_proton) echo ch.protonmail.drive ;;
    drive_google) echo com.google.drivefs ;;
    drive_dropbox) echo com.getdropbox.dropbox ;;
    drive_onedrive) echo com.microsoft.OneDrive com.microsoft.OneDrive-mac ;;
    *) return 1 ;;
  esac
}

running_id() {
  local running id
  running="$(lsappinfo list 2>/dev/null)"
  for id in "$@"; do
    if grep -qF "bundleID=\"$id\"" <<<"$running"; then
      echo "$id"
      return 0
    fi
  done
  return 1
}

case "${1:-}" in
  --list)
    printf '%s\n' drive_proton drive_google drive_dropbox drive_onedrive
    exit 0
    ;;
  --open)
    ids="$(drive_ids "${2:-}")" || exit 1
    read -r -a candidates <<<"$ids"
    id="$(running_id "${candidates[@]}")" || id="${candidates[0]}"
    exec open -b "$id"
    ;;
esac

ids="$(drive_ids "${NAME:-}")" || exit 0
read -r -a candidates <<<"$ids"

if id="$(running_id "${candidates[@]}")"; then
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
