#!/bin/bash
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"

collect() {
  local line path
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    path="${line#???}"
    case "$path" in
      *" -> "*)
        printf '%s\n' "${path%% -> *}"
        printf '%s\n' "${path#* -> }"
        ;;
      *)
        printf '%s\n' "$path"
        ;;
    esac
  done
}

main() {
  local list p
  if [ "$#" -eq 0 ]; then
    list="$(cd "$ROOT" && git status --porcelain 2>/dev/null | collect)"
    set --
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      set -- "$@" "$p"
    done <<EOF
$list
EOF
  fi
  bash "$ROOT/tests/related-tests.sh" "$@"
}

main "$@"
