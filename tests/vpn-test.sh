#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$HERE/.."
fails=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/config"
export CONFIG_DIR="$TMP/config" LOG="$TMP/log" SCUTIL_OUT="$TMP/scutil"
printf '#!/bin/bash\necho "sketchybar $*" >> "$LOG"\n' > "$TMP/bin/sketchybar"
printf '#!/bin/bash\n[[ "$*" == "--nc list" ]] && cat "$SCUTIL_OUT"\n' > "$TMP/bin/scutil"
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"

check() {
  if [[ "$3" == *"$2"* ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2' in '$3')"; fails=$((fails + 1)); fi
}
run() { : > "$LOG"; NAME="$1" bash "$ROOT/sketchybar/plugins/vpn.sh"; cat "$LOG"; }

PROTON='* (Connected)      FE17 VPN (ch.protonvpn.mac) "ProtonVPN"      [VPN:ch.protonvpn.mac]'
PROTON_OFF='* (Disconnected)   FE17 VPN (ch.protonvpn.mac) "ProtonVPN"      [VPN:ch.protonvpn.mac]'
TS='* (Connected)      8EDA VPN (io.tailscale.ipn.macsys) "Tailscale"      [VPN:io.tailscale.ipn.macsys]'
TS_OFF='* (Disconnected)   8EDA VPN (io.tailscale.ipn.macsys) "Tailscale"      [VPN:io.tailscale.ipn.macsys]'
HEAD='Available network connection services in the current set (*=enabled):'

echo "both connected:"
printf '%s\n%s\n%s\n' "$HEAD" "$PROTON" "$TS" > "$SCUTIL_OUT"
check "the VPN item shows" 'drawing=on' "$(run vpn)"
check "the VPN item shows the ProtonVPN app icon" 'background.image=app.ch.protonvpn.mac' "$(run vpn)"
check "the Tailscale item shows" 'drawing=on' "$(run tailscale)"
check "the Tailscale item shows the Tailscale app icon" 'background.image=app.io.tailscale.ipn.macsys' "$(run tailscale)"

echo "both disconnected:"
printf '%s\n%s\n%s\n' "$HEAD" "$PROTON_OFF" "$TS_OFF" > "$SCUTIL_OUT"
check "the VPN item is hidden" 'drawing=off' "$(run vpn)"
check "the Tailscale item is hidden" 'drawing=off' "$(run tailscale)"

echo "only Tailscale connected:"
printf '%s\n%s\n%s\n' "$HEAD" "$PROTON_OFF" "$TS" > "$SCUTIL_OUT"
check "Tailscale does not count as the VPN" 'drawing=off' "$(run vpn)"
check "the Tailscale item shows" 'drawing=on' "$(run tailscale)"

echo "only the VPN connected:"
printf '%s\n%s\n%s\n' "$HEAD" "$PROTON" "$TS_OFF" > "$SCUTIL_OUT"
check "the VPN item shows" 'drawing=on' "$(run vpn)"
check "the Tailscale item is hidden" 'drawing=off' "$(run tailscale)"

echo "no VPN set up at all:"
printf '%s\n' "$HEAD" > "$SCUTIL_OUT"
check "the VPN item is hidden" 'drawing=off' "$(run vpn)"
check "the Tailscale item is hidden" 'drawing=off' "$(run tailscale)"

echo "the bar:"
rc="$(cat "$ROOT/sketchybar/sketchybarrc")"
check "the bar adds the VPN item" 'add item vpn right' "$rc"
check "the bar adds the Tailscale item" 'add item tailscale right' "$rc"

[ "$fails" = 0 ] && echo "all vpn tests passed" || { echo "$fails vpn test(s) failed"; exit 1; }
