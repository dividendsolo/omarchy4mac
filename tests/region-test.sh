#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
REGION="$HERE/../bin/omarchy-region"
fails=0
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
S="$T/state"; STUBS="$T/stubs"
mkdir -p "$S" "$STUBS"
printf '2\n' > "$S/weekday"
printf 'America/New_York' > "$S/zone"

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/defaults" <<'STUB'
S="${REGION_STATE:?}"
op="${1:-}"; key="${3:-}"
[ -n "$op" ] && [ -n "$key" ] || exit 2
shift 3
case "$op" in
  read)
    case "$key" in
      AppleFirstWeekday)
        [ -f "$S/weekday" ] || { echo "The domain/default pair (NSGlobalDomain, AppleFirstWeekday) does not exist" >&2; exit 1; }
        printf '{\n    gregorian = %s;\n}\n' "$(cat "$S/weekday")" ;;
      AppleICUDateFormatStrings)
        [ -f "$S/date" ] || { echo "The domain/default pair (NSGlobalDomain, AppleICUDateFormatStrings) does not exist" >&2; exit 1; }
        printf '{\n    1 = "%s";\n}\n' "$(cat "$S/date")" ;;
      *)
        [ -f "$S/$key" ] || { echo "The domain/default pair (NSGlobalDomain, $key) does not exist" >&2; exit 1; }
        cat "$S/$key" ;;
    esac ;;
  write)
    case "${1:-}" in
      -string|-bool|-int) printf '%s\n' "${2:-}" > "$S/$key" ;;
      -dict)
        case "$key" in
          AppleFirstWeekday) printf '%s\n' "${3:-}" > "$S/weekday" ;;
          AppleICUDateFormatStrings) printf '%s\n' "${3:-}" > "$S/date" ;;
          *) exit 2 ;;
        esac ;;
      *) exit 2 ;;
    esac ;;
  delete)
    case "$key" in
      AppleFirstWeekday) rm -f "$S/weekday" ;;
      AppleICUDateFormatStrings) rm -f "$S/date" ;;
      *) rm -f "$S/$key" ;;
    esac ;;
  *) exit 2 ;;
esac
STUB

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/readlink" <<'STUB'
case "$*" in
  *localtime*) printf '/var/db/timezone/zoneinfo/%s\n' "$(cat "${REGION_STATE:?}/zone")" ;;
  *) exec /usr/bin/readlink "$@" ;;
esac
STUB

{ printf '#!/bin/bash\n'; cat; } > "$STUBS/osascript" <<'STUB'
S="${REGION_STATE:?}"
printf '%s\n' "$*" > "$S/osascript.log"
[ -z "${REGION_CANCEL:-}" ] || exit 1
for a in "$@"; do last="$a"; done
printf '%s\n' "$last" > "$S/zone"
STUB
chmod +x "$STUBS"/*

region() {
  env -i HOME="$T/home" PATH="$STUBS:/usr/bin:/bin" REGION_STATE="$S" REGION_CANCEL="${REGION_CANCEL:-}" \
    /bin/bash "$REGION" "$@" 2>&1
}
check() {
  local d="$1"; shift
  if "$@"; then echo "  ok    $d"; else echo "  FAIL  $d"; fails=$((fails + 1)); fi
}
said() { region "$@" >/dev/null; }
state() { cat "$S/$1" 2>/dev/null; }
writes() { test "$(state "$1")" = "$2"; }
mentions() { local needle="$1"; shift; region "$@" | grep -qF -- "$needle"; }
refuses() { region "$@" >/dev/null 2>&1; test $? -ne 0; }
counted() { test "$(region timezones | wc -l)" -gt 300; }
listed() { region timezones | grep -qx -- "$1"; }
blank() { test -z "$(state "$1")"; }
cancelled() {
  local REGION_CANCEL=1 out code
  out="$(region timezone Europe/Paris)"
  code=$?
  [[ "$code" -ne 0 && "$out" == *unchanged* ]]
}

echo "reading what macOS has now:"
check "measurement falls back to us" test "$(region measurement)" = us
check "weekday reads AppleFirstWeekday" test "$(region weekday)" = monday
check "date falls back to the region" test "$(region date)" = region
check "timezone reads the clock's link" test "$(region timezone)" = America/New_York
check "timezones lists the zone table" counted
check "timezones names Asia/Tokyo" listed Asia/Tokyo

echo "measurement:"
said measurement metric
check "metric is read back" test "$(region measurement)" = metric
check "metric writes AppleMetricUnits" writes AppleMetricUnits true
check "metric writes centimeters" writes AppleMeasurementUnits Centimeters
check "metric writes Celsius" writes AppleTemperatureUnit Celsius
check "metric says so" mentions "Measurement: metric" measurement metric
said measurement us
check "us is read back" test "$(region measurement)" = us
check "us writes inches" writes AppleMeasurementUnits Inches
check "us writes Fahrenheit" writes AppleTemperatureUnit Fahrenheit

echo "first day of week:"
said weekday sunday
check "sunday is read back" test "$(region weekday)" = sunday
check "sunday writes gregorian 1" writes weekday 1
said weekday saturday
check "saturday writes gregorian 7" writes weekday 7
check "saturday says so" mentions "First day of week: saturday" weekday saturday

echo "date format:"
said date iso
check "iso is read back" test "$(region date)" = iso
check "iso writes the short pattern" writes date yyyy-MM-dd
said date us
check "us is read back" test "$(region date)" = us
check "us writes M/d/yyyy" writes date M/d/yyyy
said date day-first
check "day-first is read back" test "$(region date)" = day-first
check "day-first writes d/M/yyyy" writes date d/M/yyyy
said date region
check "region is read back" test "$(region date)" = region
check "region deletes the override" blank date
said date iso
printf 'dd.MM.y\n' > "$S/date"
check "a format it does not set prints as it is" test "$(region date)" = dd.MM.y

echo "timezone:"
said timezone Asia/Tokyo
check "Asia/Tokyo is read back" test "$(region timezone)" = Asia/Tokyo
check "the change asks for the admin password" grep -qF "administrator privileges" "$S/osascript.log"
check "the change runs systemsetup" grep -qF "/usr/sbin/systemsetup -settimezone" "$S/osascript.log"
check "the zone travels as the last argument" grep -qx ".*end run Asia/Tokyo" "$S/osascript.log"
check "a zone that is not there is refused" refuses timezone Mars/Olympus
check "the refused zone left the clock alone" test "$(region timezone)" = Asia/Tokyo
check "a path out of zoneinfo is refused" refuses timezone ../zoneinfo/UTC
check "a cancelled change fails and says it is unchanged" cancelled
check "a cancelled change keeps the zone" test "$(region timezone)" = Asia/Tokyo

echo "bad input:"
check "an unknown setting exits 1" refuses colour
check "a bad measurement exits 1" refuses measurement furlongs
check "the bad measurement left us in place" test "$(region measurement)" = us
check "a bad weekday exits 1" refuses weekday someday
check "the bad weekday left saturday" test "$(region weekday)" = saturday
check "a bad date exits 1" refuses date lunar
check "the bad date left the custom format" writes date dd.MM.y
check "a third argument exits 1" refuses weekday monday extra
check "no arguments exits 1" refuses
check "no arguments prints the usage" mentions "usage: omarchy-region"

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
