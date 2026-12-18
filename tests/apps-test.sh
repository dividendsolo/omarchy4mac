#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
APPS="$HERE/../bin/omarchy-apps"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/apps" "$TMP/Caskroom"

python3 - "$TMP" <<'PY'
import os, plistlib, sys

root = sys.argv[1]

def bundle(path, info, fmt=plistlib.FMT_XML):
  where = os.path.join(root, path, "Contents")
  os.makedirs(where, exist_ok=True)
  with open(os.path.join(where, "Info.plist"), "wb") as handle:
    plistlib.dump(info, handle, fmt=fmt)

bundle("apps/Zed.app", {"CFBundleName": "Zed", "CFBundleShortVersionString": "0.150.0",
  "CFBundleIdentifier": "dev.zed.Zed"})
bundle("apps/Amazon Music.app", {"CFBundleName": "Amazon Music",
  "CFBundleShortVersionString": "9.4.1"}, plistlib.FMT_BINARY)
bundle("apps/Ghostty.app", {"CFBundleName": "Ghostty", "CFBundleVersion": "1.1.3",
  "CFBundleIdentifier": "com.mitchellh.ghostty"})
bundle("apps/Display Name.app", {"CFBundleDisplayName": "Pretty Name", "CFBundleName": "ugly",
  "CFBundleShortVersionString": "2.0", "CFBundleIdentifier": "test.pretty"})
bundle("apps/Vendor/Utility.app", {"CFBundleName": "Utility",
  "CFBundleShortVersionString": "7.0", "CFBundleIdentifier": "test.utility"})
bundle("apps/Zed.app/Contents/Resources/Inner.app", {"CFBundleName": "Inner",
  "CFBundleShortVersionString": "1.0", "CFBundleIdentifier": "test.inner"})
os.makedirs(os.path.join(root, "apps", "NoPlist.app"), exist_ok=True)
broken = os.path.join(root, "apps", "Broken.app", "Contents")
os.makedirs(broken, exist_ok=True)
with open(os.path.join(broken, "Info.plist"), "w", encoding="utf-8") as handle:
  handle.write('<?xml version="1.0" encoding="UTF-8"?>\n'
    '<plist version="1.0"><dict><key>CFBundleName</key>'
    '<string>Tom & Jerry</string></dict></plist>\n')
bundle("Caskroom/tool/2.0/Tool.app", {"CFBundleName": "Tool",
  "CFBundleShortVersionString": "2.0", "CFBundleIdentifier": "test.tool"})
bundle("Caskroom/google-cloud-sdk/500.0/google-cloud-sdk/platform/Deep.app", {"CFBundleName": "Deep",
  "CFBundleShortVersionString": "1.0", "CFBundleIdentifier": "test.deep"})
bundle("Caskroom/formula/1.0/Zed.app", {"CFBundleName": "Zed",
  "CFBundleShortVersionString": "9.9.9", "CFBundleIdentifier": "dev.zed.Zed"})
os.symlink(os.path.join(root, "apps", "Zed.app"), os.path.join(root, "apps", "Alias.app"))
PY

norm() { python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1"; }

echo "the list build:"
out="$(OMARCHY_APPS_DIRS="$(norm "$TMP/apps"):$(norm "$TMP/Caskroom")" "$APPS")"; code=$?
expected="$(printf '%s\t%s\t%s\n' \
  "Amazon Music" "9.4.1" "$(norm "$TMP/apps/Amazon Music.app")" \
  "Ghostty"      "1.1.3" "$(norm "$TMP/apps/Ghostty.app")" \
  "Pretty Name"  "2.0"   "$(norm "$TMP/apps/Display Name.app")" \
  "Tool"         "2.0"   "$(norm "$TMP/Caskroom/tool/2.0/Tool.app")" \
  "Utility"      "7.0"   "$(norm "$TMP/apps/Vendor/Utility.app")" \
  "Zed"          "0.150.0" "$(norm "$TMP/apps/Zed.app")")"
check "every installed app, name then version then path, sorted by name" "$expected" "$out"
check "a binary Info.plist is read" "1" "$(printf '%s\n' "$out" | grep -c '^Amazon Music	9.4.1	')"
check "a missing short version falls back to CFBundleVersion" "1" "$(printf '%s\n' "$out" | grep -c '^Ghostty	1.1.3	')"
check "CFBundleDisplayName wins over CFBundleName" "1" "$(printf '%s\n' "$out" | grep -c '^Pretty Name	')"
check "an app in a folder under a root is found" "1" "$(printf '%s\n' "$out" | grep -c '^Utility	')"
check "an app inside another app is left out" "0" "$(printf '%s\n' "$out" | grep -c 'Inner')"
check "a cask's app at <token>/<version>/ is found" "1" "$(printf '%s\n' "$out" | grep -c '^Tool	2.0	')"
check "an app deep in a cask's own folder tree is left out" "0" "$(printf '%s\n' "$out" | grep -c 'Deep')"
check "a bundle with no Info.plist is left out" "0" "$(printf '%s\n' "$out" | grep -c 'NoPlist')"
check "a bundle whose Info.plist is not valid XML is left out" "0" "$(printf '%s\n' "$out" | grep -c 'Broken')"
check "a broken plist does not stop the other apps listing" "0" "$code"
check "the same bundle ID is listed once" "1" "$(printf '%s\n' "$out" | grep -c '^Zed	')"
check "the /Applications copy beats the Caskroom stage" "1" "$(printf '%s\n' "$out" | grep -c '^Zed	0.150.0	')"
check "a symlinked copy of an app is listed once" "1" "$(printf '%s\n' "$out" | grep -c 'Zed.app')"
check "every row has exactly three fields" "0" "$(printf '%s\n' "$out" | awk -F'\t' 'NF != 3' | wc -l | tr -d ' ')"

echo "the roots:"
check "a missing root prints nothing" "" "$(OMARCHY_APPS_DIRS="$TMP/missing" "$APPS")"
check "an argument beats OMARCHY_APPS_DIRS" "$(printf '%s\n' "$out" | grep '^Amazon Music')" \
  "$(OMARCHY_APPS_DIRS="$TMP/missing" "$APPS" "$(norm "$TMP/apps")" | grep '^Amazon Music')"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
