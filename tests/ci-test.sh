#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
WORKFLOW="$ROOT/.github/workflows/ci.yml"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

job() {
  python3 - "$WORKFLOW" "$1" <<'PY'
import pathlib, re, sys
lines = pathlib.Path(sys.argv[1]).read_text().splitlines()
want = re.escape(sys.argv[2])
start = next((i for i, l in enumerate(lines) if re.fullmatch(r"  %s: *" % want, l)), None)
if start is None:
    sys.exit(0)
out = [lines[start]]
for line in lines[start + 1:]:
    if re.fullmatch(r"  [A-Za-z0-9_-]+: *", line):
        break
    out.append(line)
print("\n".join(out))
PY
}

runner() {
  printf '%s\n' "$1" | awk '/runs-on:/ {print $2; exit}'
}

DOCS="$(job docs)"
CHECK="$(job check)"

echo "where each job runs:"
check "the docs job asks for a Linux runner: its steps are Node alone" \
  "ubuntu-latest" "$(runner "$DOCS")"
check "the check job asks for a macOS runner: its steps use the Mac's own tools" \
  "macos-latest" "$(runner "$CHECK")"
check "one macOS job per run, so a run asks for one macOS runner" \
  1 "$(grep -c 'runs-on: macos-latest' "$WORKFLOW")"

echo "the docs job keeps the whole docs check:"
for step in \
  'actions/checkout' \
  'actions/setup-node' \
  'npm ci' \
  'npm run check-content' \
  'npm run build' \
  'npm run check-seo'
do
  got="missing"
  printf '%s\n' "$DOCS" | grep -qF -- "$step" && got="present"
  check "$step" "present" "$got"
done
check "no macOS-only step in the docs job" "" "$(printf '%s\n' "$DOCS" | grep -o 'brew install [a-z]*' || true)"

echo "the check job keeps the Mac's own checks:"
for step in \
  'bin/no-comments' \
  'gh actions-lock --verify' \
  'brew install starship luajit' \
  'for t in tests/*-test.sh; do echo "== $t"; bash "$t" || exit 1; done'
do
  got="missing"
  printf '%s\n' "$CHECK" | grep -qF -- "$step" && got="present"
  check "$step" "present" "$got"
done

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
