#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
DEVICE="$HERE/../bin/omarchy-device"
fails=0
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
S="$T/state"; STUBS="$T/stubs"
mkdir -p "$S" "$STUBS"

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/defaults" <<'STUB'
S="${DEVICE_STATE:?}"
op="${1:-}"; domain="${2:-}"; key="${3:-}"
[ -n "$op" ] && [ -n "$domain" ] && [ -n "$key" ] || exit 2
printf '%s %s %s' "$op" "$domain" "$key" >> "$S/calls"
[ "$op" != write ] || printf ' %s %s' "$4" "${5:-}" >> "$S/calls"
printf '\n' >> "$S/calls"
case "$op" in
  read)
    [ -f "$S/$key" ] || { echo "The domain/default pair ($domain, $key) does not exist" >&2; exit 1; }
    cat "$S/$key" ;;
  write)
    [ "$4" = "-bool" ] || exit 2
    printf '%s\n' "${5:-}" > "$S/$key" ;;
  *) exit 2 ;;
esac
STUB

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/activateSettings" <<'STUB'
printf '%s\n' "$*" >> "${DEVICE_STATE:?}/activate"
STUB
chmod +x "$STUBS"/*

device() {
  env -i HOME="$T/home" PATH="/usr/bin:/bin" DEVICE_STATE="$S" \
    DEFAULTS="$STUBS/defaults" ACTIVATE_SETTINGS="$STUBS/activateSettings" \
    /bin/bash "$DEVICE" "$@" 2>&1
}
check() {
  local d="$1"; shift
  if "$@"; then echo "  ok    $d"; else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}
said() { device "$@" >/dev/null; }
state() { cat "$S/com.apple.keyboard.fnState" 2>/dev/null; }
writes() { test "$(state)" = "$1"; }
mentions() { local needle="$1"; shift; device "$@" | grep -qF -- "$needle"; }
refuses() { device "$@" >/dev/null 2>&1; test $? -ne 0; }
asked() { test "$(cat "$S/calls")" = "$1"; }
activated() { grep -qx -- "$1" "$S/activate" 2>/dev/null; }

echo "reading what macOS has now:"
check "the top row is media when fnState is unset" test "$(device keyboard toprow)" = media
printf '1\n' > "$S/com.apple.keyboard.fnState"
check "fnState 1 reads as fnkeys" test "$(device keyboard toprow)" = fnkeys
printf '0\n' > "$S/com.apple.keyboard.fnState"
check "fnState 0 reads as media" test "$(device keyboard toprow)" = media
rm -f "$S/com.apple.keyboard.fnState" "$S/calls" "$S/activate"

echo "writing the top row:"
said keyboard toprow fnkeys
check "fnkeys is read back" test "$(device keyboard toprow)" = fnkeys
check "fnkeys writes the global fnState true" writes true
check "fnkeys writes NSGlobalDomain and the key" grep -qxF -- "write -g com.apple.keyboard.fnState -bool true" "$S/calls"
check "fnkeys applies the change without a logout" activated "-u"
check "fnkeys says so" mentions "Top row: function keys" keyboard toprow fnkeys
said keyboard toprow media
check "media is read back" test "$(device keyboard toprow)" = media
check "media writes the global fnState false" writes false
check "media says so" mentions "Top row: media keys" keyboard toprow media
check "the setting is the key macOS reads" grep -qxF -- "read -g com.apple.keyboard.fnState" "$S/calls"
rm -f "$S/activate"
said keyboard toprow
check "reading the top row applies nothing" test ! -e "$S/activate"
check "a bad value is refused" refuses keyboard toprow both
check "the bad value left media in place" test "$(device keyboard toprow)" = media

echo "bad input:"
check "no arguments exits 1" refuses
check "no arguments prints the usage" mentions "usage: omarchy-device keyboard toprow"
check "keyboard alone exits 1" refuses keyboard
check "an unknown setting exits 1" refuses keyboard tomorrow
check "a fourth argument exits 1" refuses keyboard toprow fnkeys extra

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
