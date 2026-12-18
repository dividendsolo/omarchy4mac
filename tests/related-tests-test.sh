#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/related-tests.sh"
fails=0

check() {
  local d="$1"; shift
  local out
  out="$("$@" 2>&1)"
  if [ $? -eq 0 ]; then echo "  ok    $d"
  else
    echo "  FAIL  $d"
    if [ -n "$out" ]; then printf '%s\n' "$out"; fi
    fails=$((fails + 1))
  fi
}

matches_file() {
  local f
  for f in "$ROOT"/$1; do
    if [ -e "$f" ]; then return 0; fi
  done
  return 1
}

sample_of() {
  local f
  for f in "$ROOT"/$1; do
    if [ -e "$f" ]; then printf '%s\n' "${f#"$ROOT"/}"; return 0; fi
  done
  return 1
}

normalise() {
  local words
  words=""
  for w in $1; do words="$words $w"; done
  printf '%s\n' ${words:-} | sed '/^$/d' | sort | tr '\n' ' '
}

runner_is_executable() {
  if [ ! -x "$HERE/related-tests.sh" ]; then
    echo "    related-tests.sh is not executable"
    return 1
  fi
  return 0
}

map_paths_exist() {
  local entry pattern wants w bad=0
  for entry in "${MAP[@]}"; do
    pattern="${entry%%|*}"
    wants="${entry#*|}"
    if ! matches_file "$pattern"; then
      echo "    '$pattern' matches no file in the repo"
      bad=1
    fi
    for w in $wants; do
      if ! matches_file "$w"; then
        echo "    '$pattern' names '$w', which matches no file in the repo"
        bad=1
      fi
    done
  done
  return "$bad"
}

macos_entries_exist() {
  local s bad=0
  for s in "${MACOS_ONLY[@]}"; do
    if [ ! -f "$ROOT/$s" ]; then
      echo "    '$s' is named macOS-only and is not a script in the repo"
      bad=1
    fi
  done
  return "$bad"
}

resolution_matches_map() {
  local entry pattern tests sample w f want got bad=0
  for entry in "${MAP[@]}"; do
    pattern="${entry%%|*}"
    tests="${entry#*|}"
    sample="$(sample_of "$pattern")"
    want=""
    for w in $tests; do
      for f in "$ROOT"/$w; do
        if [ -f "$f" ]; then want="$want ${f#"$ROOT"/}"; fi
      done
    done
    FOUND=""
    resolve_paths "$sample"
    got="$FOUND"
    if [ "$(normalise "$got")" != "$(normalise "$want")" ]; then
      echo "    '$sample' resolves to '$(normalise "$got")', the map row says '$(normalise "$want")'"
      bad=1
    fi
  done
  return "$bad"
}

fallback_wins() {
  local w got
  FOUND=""
  resolve_paths zsh/omarchy.zsh
  got="$FOUND"
  if [ "$(normalise "$got")" != "$(normalise "$FALLBACK")" ]; then
    echo "    'zsh/omarchy.zsh' resolves to '$(normalise "$got")', not to the fallback pair"
    return 1
  fi
  return 0
}

echo "related-tests map:"
check "related-tests.sh is executable" runner_is_executable
check "every path and glob the map names matches a file" map_paths_exist
check "every macOS-only script is in the repo" macos_entries_exist
check "a file resolves to the scripts its row names" resolution_matches_map
check "a path no row names takes the fallback pair" fallback_wins

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
