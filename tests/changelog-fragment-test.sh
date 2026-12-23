#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

if ! command -v node >/dev/null 2>&1; then
  echo "FAIL: node is not installed; the changelog fragments need it to build"
  exit 1
fi

base_ref() {
  local repo="$1" ref
  for ref in "${CHANGELOG_BASE_REF:-}" origin/main main; do
    [ -n "$ref" ] || continue
    if git -C "$repo" rev-parse --verify -q "$ref^{commit}" >/dev/null 2>&1; then
      printf '%s\n' "$ref"
      return 0
    fi
  done
  return 1
}

direct_changelog_edits() {
  local repo="$1" base="$2"
  {
    git -C "$repo" diff --name-only "$base"...HEAD -- CHANGELOG.md
    git -C "$repo" diff --name-only HEAD -- CHANGELOG.md
  } | sed '/^$/d' | sort -u
}

branch_verdict() {
  local repo="$1" base="$2" edited
  edited="$(direct_changelog_edits "$repo" "$base")"
  if [ -n "$edited" ]; then
    echo "FAIL: CHANGELOG.md is edited on this branch: write changes/<card>.md; CHANGELOG.md is built"
    return 1
  fi
  echo "  ok    the branch leaves CHANGELOG.md alone"
  return 0
}

echo "changelog fragments:"
count="$(find "$ROOT/changes" -mindepth 1 -maxdepth 1 -type f -name '*.md' 2>/dev/null | wc -l | tr -d ' ')"
check "changes/ holds fragment files" "yes" "$([ "$count" -gt 0 ] && echo yes || echo no)"
stray="$(find "$ROOT/changes" -mindepth 1 -maxdepth 1 -type f ! -name '*.md' 2>/dev/null | sed "s|^$ROOT/||")"
check "every file under changes/ is a .md fragment" "" "$stray"
bad_name="$(find "$ROOT/changes" -mindepth 1 -maxdepth 1 -type f -name '*.md' -exec basename {} \; 2>/dev/null | grep -vE '^[A-Za-z0-9][A-Za-z0-9._-]*\.md$' || true)"
check "every fragment name is a card name" "" "$bad_name"
if out="$(node "$ROOT/docs-site/scripts/sync-content.mjs" --check-fragments 2>&1)"; then
  echo "  ok    $out"
else
  echo "  FAIL  fragment layout"; printf '%s\n' "$out" | sed 's/^/        /'; fails=$((fails + 1))
fi

echo "a branch adds a fragment and never edits CHANGELOG.md:"
if base="$(base_ref "$ROOT")"; then
  if ! out="$(branch_verdict "$ROOT" "$base" 2>&1)"; then
    printf '%s\n' "$out"
    fails=$((fails + 1))
  else
    printf '%s\n' "$out"
  fi
else
  echo "  FAIL  cannot find origin/main or main to compare CHANGELOG.md against"
  fails=$((fails + 1))
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

BUILD="$TMP/build"
mkdir -p "$BUILD/docs-site/scripts" "$BUILD/docs-site/content/docs" "$BUILD/docs" "$BUILD/changes"
cp "$ROOT/docs-site/scripts/sync-content.mjs" "$BUILD/docs-site/scripts/sync-content.mjs"
printf '# Parity\n\nBody.\n' > "$BUILD/docs/parity-v4.md"
printf -- '---\ndate: 2026-12-23\n---\n\n- Second card.\n' > "$BUILD/changes/207.md"
printf -- '---\ndate: 2026-12-23\n---\n\n- This card.\n' > "$BUILD/changes/276.md"
printf -- '---\ndate: 2026-12-21\n---\n\n- Older date.\n' > "$BUILD/changes/2026-12-21.md"
node "$BUILD/docs-site/scripts/sync-content.mjs" >"$TMP/build.log" 2>&1
built_ok="$(python3 - "$BUILD/CHANGELOG.md" <<'PY'
import sys
text = open(sys.argv[1]).read()
ok = (
    text.count("## 2026-12-23") == 1
    and text.index("## 2026-12-23") < text.index("## 2026-12-21")
    and text.index("Second card.") < text.index("This card.")
    and text.rstrip().endswith("Older date.")
)
print("yes" if ok else "no")
PY
)"
check "sync-content builds CHANGELOG.md from the fragments, newest first with one heading per day" "yes" "$built_ok"

BAD="$TMP/bad"
cp -R "$BUILD" "$BAD"
printf -- '---\ndate: 12-23\n---\n\n- Bad date.\n' > "$BAD/changes/bad.md"
bad_out="$(node "$BAD/docs-site/scripts/sync-content.mjs" --check-fragments 2>&1)"
bad_status=$?
if [ "$bad_status" -ne 0 ] && [[ "$bad_out" == *"date must be YYYY-MM-DD"* ]]; then
  echo "  ok    a fragment with a bad date is rejected"
else
  echo "  FAIL  a fragment with a bad date is rejected"; printf '%s\n' "$bad_out" | sed 's/^/        /'; fails=$((fails + 1))
fi

MISTAKE="$TMP/mistake-198"
mkdir -p "$MISTAKE/changes"
cp "$ROOT/CHANGELOG.md" "$MISTAKE/CHANGELOG.md"
printf -- '---\ndate: 2026-12-07\n---\n\n- Old entry.\n' > "$MISTAKE/changes/198.md"
git -C "$MISTAKE" init -q -b main
git -C "$MISTAKE" -c user.name=test -c user.email=test@example.com add -A
git -C "$MISTAKE" -c user.name=test -c user.email=test@example.com commit -q -m base
git -C "$MISTAKE" checkout -q -b mistake-198
python3 - "$MISTAKE/CHANGELOG.md" "$ROOT/tests/fixtures/changelog-198-entry.md" <<'PY'
import sys
path, entry_file = sys.argv[1], sys.argv[2]
text = open(path).read()
entry = open(entry_file).read().strip("\n")
marker = "## 2026-12-07\n\n"
if marker not in text:
    raise SystemExit("marker heading missing from CHANGELOG.md")
open(path, "w").write(text.replace(marker, marker + entry + "\n", 1))
PY
git -C "$MISTAKE" -c user.name=test -c user.email=test@example.com add CHANGELOG.md
git -C "$MISTAKE" -c user.name=test -c user.email=test@example.com commit -q -m "the #198 direct CHANGELOG.md edit"
out="$(branch_verdict "$MISTAKE" main 2>&1)"
status=$?
check "the #198 direct CHANGELOG.md edit, put back on a branch, fails" "FAIL: CHANGELOG.md is edited on this branch: write changes/<card>.md; CHANGELOG.md is built" "$out"
check "that branch verdict exits non-zero" "1" "$status"

git -C "$MISTAKE" checkout -q main
git -C "$MISTAKE" checkout -q -b fragment-198
printf -- '---\ndate: 2026-12-23\n---\n\n- Entry by fragment.\n' > "$MISTAKE/changes/198.md"
git -C "$MISTAKE" -c user.name=test -c user.email=test@example.com add changes/198.md
git -C "$MISTAKE" -c user.name=test -c user.email=test@example.com commit -q -m "add the fragment"
if out="$(branch_verdict "$MISTAKE" main 2>&1)"; then
  echo "  ok    a branch that adds changes/<card>.md passes"
else
  echo "  FAIL  a branch that adds changes/<card>.md passes"; printf '%s\n' "$out" | sed 's/^/        /'; fails=$((fails + 1))
fi

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
