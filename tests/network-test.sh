#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HERE/../bin"
fails=0
check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" LOG="$TMP/log" STUBS="$TMP/stubs" FIX="$TMP/fixtures"
mkdir -p "$HOME" "$STUBS" "$FIX"
export PATH="$STUBS:/usr/bin:/bin"

cat > "$FIX/ports.txt" <<'EOF'
Hardware Port: Ethernet Adapter (en7)
Device: en7
Ethernet Address: 2e:c9:dc:4d:d5:5d

Hardware Port: Wi-Fi
Device: en0
Ethernet Address: 70:8c:f2:aa:18:a1

VLAN Configurations
===================
EOF

cat > "$FIX/services.txt" <<'EOF'
An asterisk (*) denotes that a network service is disabled.
(1) USB 10/100/1000 LAN
(Hardware Port: USB 10/100/1000 LAN, Device: en7)

(2) Wi-Fi
(Hardware Port: Wi-Fi, Device: en0)
EOF

cat > "$FIX/audio.txt" <<'EOF'
Audio:

    Devices:

        VA2446 Series:

          Manufacturer: VSC
          Output Channels: 2
          Transport: DisplayPort

        MacBook Pro Microphone:

          Default Input Device: Yes
          Input Channels: 1
          Manufacturer: Apple Inc.

        MacBook Pro Speakers:

          Default Output Device: Yes
          Default System Output Device: Yes
          Manufacturer: Apple Inc.
          Output Channels: 2
EOF

cat > "$FIX/displays.txt" <<'EOF'
Graphics/Displays:

    Apple M4 Max:

      Chipset Model: Apple M4 Max
      Displays:
        VA2446 Series:
          Resolution: 1920 x 1080 (1080p FHD - Full High Definition)
          Main Display: Yes
          Online: Yes
        Color LCD:
          Display Type: Built-in Liquid Retina XDR Display
          Resolution: 3024 x 1964 Retina
          Online: Yes
EOF

cat > "$FIX/camera.txt" <<'EOF'
Camera:

    MacBook Pro Camera:

      Model ID: MacBook Pro Camera
EOF

printf 'Camera:\n\n' > "$FIX/no-camera.txt"

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/networksetup" <<'EOF'
echo "networksetup $*" >>"$LOG"
case "$*" in
  -listallhardwareports) cat "$FIX/ports.txt" ;;
  -listnetworkserviceorder) cat "$FIX/services.txt" ;;
  -getairportpower*) echo "Wi-Fi Power (en0): ${WIFI_POWER:-On}" ;;
  -getairportnetwork*) echo "${WIFI_NETWORK:-Current Wi-Fi Network: home}" ;;
  -setairportpower*) exit 0 ;;
  -setnetworkserviceenabled*) exit 0 ;;
  *) exit 1 ;;
esac
EOF

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/ipconfig" <<'EOF'
case "$*" in
  "getifaddr en0") echo "${WIFI_ADDRESS-192.0.2.20}" ;;
  "getifaddr en7") echo "${WIRED_ADDRESS-192.0.2.40}" ;;
  *) echo "" ;;
esac
EOF

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/blueutil" <<'EOF'
echo "blueutil $*" >>"$LOG"
case "$*" in
  --power) echo "${BT_POWER:-1}" ;;
  --power\ *) exit 0 ;;
  --connected) printf '%s\n' "00-11-22-33-44-55" "66-77-88-99-aa-bb" ;;
  *) exit 1 ;;
esac
EOF

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/system_profiler" <<'EOF'
case "$*" in
  SPAudioDataType) cat "$FIX/audio.txt" ;;
  SPDisplaysDataType) cat "$FIX/displays.txt" ;;
  SPCameraDataType) cat "${CAMERA_FIX:-$FIX/camera.txt}" ;;
  *) exit 1 ;;
esac
EOF

chmod +x "$STUBS"/*

NOBLUE="$TMP/no-blueutil"
mkdir -p "$NOBLUE"
ln -s "$STUBS/networksetup" "$NOBLUE/networksetup"
ln -s "$STUBS/ipconfig" "$NOBLUE/ipconfig"
ln -s "$STUBS/system_profiler" "$NOBLUE/system_profiler"

echo "omarchy-network reports state:"
: >"$LOG"
out="$("$BIN_DIR/omarchy-network")"; status=$?
check "three lines, one per subsystem" 3 "$(printf '%s\n' "$out" | grep -c .)"
check "Wi-Fi line names the network and the address" \
  'Wi-Fi     ok    on, joined "home", 192.0.2.20' "$(printf '%s\n' "$out" | sed -n '/^Wi-Fi /p')"
check "Ethernet line names the wired service and the address" \
  'Ethernet  ok    USB 10/100/1000 LAN, 192.0.2.40' "$(printf '%s\n' "$out" | sed -n '/^Ethernet /p')"
check "Bluetooth line counts the connected devices" \
  'Bluetooth ok    on, 2 connected' "$(printf '%s\n' "$out" | sed -n '/^Bluetooth /p')"
check "a clean state exits 0" 0 "$status"

echo "omarchy-network changes Wi-Fi:"
: >"$LOG"
out="$(WIFI_POWER=Off "$BIN_DIR/omarchy-network" wifi off)"
check "wifi off turns the port off" "networksetup -setairportpower en0 off" "$(grep -x "networksetup -setairportpower en0 off" "$LOG")"
check "wifi off reports the new state" "Wi-Fi     skip  off" "$out"
: >"$LOG"
out="$(WIFI_POWER=On "$BIN_DIR/omarchy-network" wifi on)"
check "wifi on turns the port on" "networksetup -setairportpower en0 on" "$(grep -x "networksetup -setairportpower en0 on" "$LOG")"
check "wifi on reports the joined network" 'Wi-Fi     ok    on, joined "home", 192.0.2.20' "$out"
out="$(WIFI_NETWORK='You are not associated with an AirPort network.' "$BIN_DIR/omarchy-network" wifi)"
check "no network name but an address is still joined" 'Wi-Fi     ok    on, joined, 192.0.2.20' "$out"
out="$(WIFI_NETWORK='You are not associated with an AirPort network.' WIFI_ADDRESS='' "$BIN_DIR/omarchy-network" wifi)"
check "no network name and no address is not joined" 'Wi-Fi     ok    on, not joined' "$out"

echo "omarchy-network changes Ethernet:"
: >"$LOG"
"$BIN_DIR/omarchy-network" ethernet off >/dev/null
check "ethernet off disables the wired service" \
  "networksetup -setnetworkserviceenabled USB 10/100/1000 LAN off" \
  "$(grep -x "networksetup -setnetworkserviceenabled USB 10/100/1000 LAN off" "$LOG")"
out="$(WIRED_ADDRESS='' "$BIN_DIR/omarchy-network" ethernet)"
check "a wired service with no address is a skip" \
  "Ethernet  skip  USB 10/100/1000 LAN, no address" "$out"

echo "omarchy-network changes Bluetooth:"
: >"$LOG"
out="$(BT_POWER=1 "$BIN_DIR/omarchy-network" bluetooth on)"
check "bluetooth on sets the power to 1" "blueutil --power 1" "$(sed -n '/^blueutil --power 1$/p' "$LOG")"
check "bluetooth on reports the connected devices" 'Bluetooth ok    on, 2 connected' "$out"
: >"$LOG"
out="$(BT_POWER=0 "$BIN_DIR/omarchy-network" bluetooth off)"
check "bluetooth off sets the power to 0" "blueutil --power 0" "$(sed -n '/^blueutil --power 0$/p' "$LOG")"
check "bluetooth off reports off" "Bluetooth skip  off" "$out"
out="$(OMARCHY_PATH_ONLY=1 PATH="$NOBLUE:/usr/bin:/bin" "$BIN_DIR/omarchy-network" bluetooth)"; status=$?
check "blueutil missing is a fail with the fix" \
  "Bluetooth fail  blueutil is not installed; brew install blueutil" "$out"
check "blueutil missing exits 1" 1 "$status"

echo "omarchy-network refuses an unknown argument:"
"$BIN_DIR/omarchy-network" bogus >/dev/null 2>&1; status=$?
check "an unknown subcommand exits 2" 2 "$status"

echo "omarchy-rollcall:"
out="$("$BIN_DIR/omarchy-rollcall")"; status=$?
check "six lines, one per subsystem" 6 "$(printf '%s\n' "$out" | grep -c .)"
check "the subsystems are in order" "Wi-Fi Ethernet Bluetooth Audio Display Camera" \
  "$(printf '%s\n' "$out" | awk '{print $1}' | paste -sd' ' -)"
check "audio names the default output and input" \
  "Audio     ok    MacBook Pro Speakers, MacBook Pro Microphone" \
  "$(printf '%s\n' "$out" | sed -n '/^Audio /p')"
check "display counts the screens and names the main one" \
  "Display   ok    2 online, main 1920 x 1080" \
  "$(printf '%s\n' "$out" | sed -n '/^Display /p')"
check "camera counts the cameras" "Camera    ok    1 installed" \
  "$(printf '%s\n' "$out" | sed -n '/^Camera /p')"
check "a machine with everything working exits 0" 0 "$status"
out="$(CAMERA_FIX="$FIX/no-camera.txt" "$BIN_DIR/omarchy-rollcall")"
check "a Mac with no camera is a skip" "Camera    skip  no camera" \
  "$(printf '%s\n' "$out" | sed -n '/^Camera /p')"
out="$(OMARCHY_PATH_ONLY=1 PATH="$NOBLUE:/usr/bin:/bin" "$BIN_DIR/omarchy-rollcall")"; status=$?
check "rollcall still prints every subsystem when one fails" 6 "$(printf '%s\n' "$out" | grep -c .)"
check "a failed line makes rollcall exit 1" 1 "$status"

if (( fails > 0 )); then
  echo "FAIL: $fails check(s) failed"
  exit 1
fi
echo "PASS"
