#!/bin/bash
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"

MAP=(
  ".github/workflows/ci.yml|tests/ci-test.sh"
  "bin/*|tests/homebrew-prefix-test.sh tests/usage-test.sh"
  "bin/omarchy4mac-update|tests/homebrew-prefix-test.sh tests/usage-test.sh tests/update-test.sh"
  "lib/omarchy4mac-steps.sh|tests/install-link-test.sh tests/install-services-test.sh tests/legacy-agents-test.sh tests/out-of-date-test.sh tests/update-test.sh"
  "lib/omarchy4mac-env.sh|tests/homebrew-prefix-test.sh"
  "bin/omarchy-icons|tests/homebrew-prefix-test.sh tests/icons-test.sh tests/menu-test.sh tests/usage-test.sh"
  "OMARCHY_ICONS_COMMIT|tests/icons-test.sh tests/menu-test.sh"
  "hammerspoon/init.lua|tests/homebrew-prefix-test.sh tests/browser-test.sh tests/icons-test.sh tests/keys-test.sh tests/menu-test.sh"
  "zsh/omarchy.zsh|tests/eff-test.sh"
  "tests/fixtures/icons/*|tests/icons-test.sh tests/menu-test.sh"
  "tests/related-tests.sh|tests/related-tests-test.sh"
  "tests/check-changed.sh|tests/check-changed-test.sh"
  "bin/theme-appearance-listener.swift|tests/homebrew-prefix-test.sh tests/theme-listener-test.sh tests/usage-test.sh"
  "tests/sweep.sh|tests/sweep-test.sh"
  "tests/sweep-test.sh|tests/sweep-test.sh"
  "install.sh|tests/install-*-test.sh"
  "Brewfile|tests/pins-test.sh"
  "OMARCHY_COMMIT|tests/pins-test.sh"
  "OMARCHY_VERSION|tests/pins-test.sh"
  "OMARCHY_INTROS_COMMIT|tests/pins-test.sh"
  "OMARCHY_LOOPS_COMMIT|tests/pins-test.sh"
  "CONTEXT.md|tests/docs-*-test.sh tests/ci-test.sh tests/changelog-fragment-test.sh"
  "CHANGELOG.md|tests/docs-*-test.sh tests/ci-test.sh tests/changelog-fragment-test.sh"
  "changes/*|tests/changelog-fragment-test.sh tests/docs-content-test.sh"
  "docs-site/scripts/sync-content.mjs|tests/changelog-fragment-test.sh tests/docs-*-test.sh tests/ci-test.sh"
  "tests/fixtures/changelog-198-entry.md|tests/changelog-fragment-test.sh"
  "docs/*|tests/docs-*-test.sh tests/ci-test.sh"
  "docs-site/*|tests/docs-*-test.sh tests/ci-test.sh"
)

FALLBACK="tests/no-comments-test.sh tests/ci-test.sh"

MACOS_ONLY=(
  tests/aerospace-test.sh
  tests/bar-test.sh
  tests/browser-test.sh
  tests/default-agent-test.sh
  tests/displays-test.sh
  tests/install-services-test.sh
  tests/keys-test.sh
  tests/legacy-agents-test.sh
  tests/notch-test.sh
  tests/out-of-date-test.sh
  tests/sketchybar-test.sh
  tests/starship-test.sh
  tests/sunset-test.sh
  tests/theme-listener-test.sh
  tests/theme-picker-test.sh
  tests/update-test.sh
)

FOUND=""

add_name() {
  case " $FOUND " in
    *" $1 "*) return 0 ;;
  esac
  FOUND="$FOUND $1"
}

add_target() {
  local f
  for f in "$ROOT"/$1; do
    if [ -f "$f" ]; then add_name "${f#"$ROOT"/}"; fi
  done
}

resolve_paths() {
  local p entry pattern wants w matched
  for p in "$@"; do
    p="${p#./}"
    matched=0
    if [[ "$p" == tests/*-test.sh && -f "$ROOT/$p" ]]; then
      add_name "$p"
      matched=1
    fi
    for entry in "${MAP[@]}"; do
      pattern="${entry%%|*}"
      wants="${entry#*|}"
      case "$p" in
        $pattern)
          for w in $wants; do
            add_target "$w"
            matched=1
          done
          ;;
      esac
    done
    if [ "$matched" -eq 0 ]; then
      for w in $FALLBACK; do add_target "$w"; done
    fi
  done
  if [ "$#" -eq 0 ]; then
    for w in $FALLBACK; do add_target "$w"; done
  fi
}

macos_only() {
  local s
  for s in "${MACOS_ONLY[@]}"; do
    if [ "$s" = "$1" ]; then return 0; fi
  done
  return 1
}

main() {
  local host name ordered run="" skipped="" fails=0
  resolve_paths "$@"
  host="$(uname -s)"
  ordered="$(printf '%s\n' $FOUND | sed '/^$/d' | sort)"
  for name in $ordered; do
    if [ "$host" != "Darwin" ] && macos_only "$name"; then
      skipped="$skipped $name"
    else
      run="$run $name"
    fi
  done
  printf 'related: %s; skipped on this host: %s\n' "${run# }" "${skipped# }"
  for name in $run; do
    echo "== $name"
    if ! bash "$ROOT/$name"; then fails=$((fails + 1)); fi
  done
  if [ "$fails" -ne 0 ]; then
    echo "FAIL: $fails script(s)"
    exit 1
  fi
  echo "PASS"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
