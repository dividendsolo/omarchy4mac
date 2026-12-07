#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
TOOL="$ROOT/tools/scrub-history/scrub-history"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_NOSYSTEM=1
DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT
OUT="$DIR/out"
fails=0

domain="corp.example"
name="Fresh Name"
email="fresh@noreply.example"
address_at_domain="[[:alnum:]._%+-]+@$(printf '%s' "$domain" | sed 's/[.]/\\./g')"

check() {
  local d="$1"; shift
  if "$@" >"$OUT" 2>&1; then echo "  ok    $d"
  else echo "  FAIL  $d"; cat "$OUT"; fails=$((fails + 1)); fi
}

commit() {
  local repo="$1" who="$2" mail="$3" msg="$4" file="$5" when="$6"
  printf '%s\n' "$msg" >"$repo/$file"
  git -C "$repo" add -A
  GIT_AUTHOR_NAME="$who" GIT_AUTHOR_EMAIL="$mail" GIT_AUTHOR_DATE="$when +0000" \
  GIT_COMMITTER_NAME="$who" GIT_COMMITTER_EMAIL="$mail" GIT_COMMITTER_DATE="$when +0000" \
    git -C "$repo" commit -q -m "$msg"
}

build_fixture() {
  local repo="$1" origin="$2"
  git init -q -b main "$repo"
  git -C "$repo" config user.name "Test Fixture"
  git -C "$repo" config user.email "test@fixture.example"
  commit "$repo" "Old Timer" "old@$domain" "first" a.txt 1700000000
  commit "$repo" "Keep Me" "keep@other.example" "$(printf 'second\n\nCo-authored-by: Old Timer <old@%s>' "$domain")" b.txt 1700000100
  commit "$repo" "old@$domain" "noreply@users.example" "third" c.txt 1700000200
  commit "$repo" "Reporter" "reporter@other.example" "notes: the $domain domain, no address here" e.txt 1700000400
  git -C "$repo" tag -a v1 -m "release" HEAD
  GIT_COMMITTER_NAME="Old Timer" GIT_COMMITTER_EMAIL="old@$domain" GIT_COMMITTER_DATE="1700000500 +0000" \
    git -C "$repo" tag -a v2 -m "tagged by the old address" HEAD~1
  git -C "$repo" checkout -q -b topic HEAD~2
  commit "$repo" "Other" "other@$domain" "topic work" d.txt 1700000300
  git -C "$repo" checkout -q main
  git clone -q --bare "$repo" "$origin"
  git -C "$repo" remote add origin "$origin"
}

shape() {
  local repo="$1" ref
  for ref in $(git -C "$repo" for-each-ref --format='%(refname)' refs/heads refs/tags); do
    printf '%s\n' "$ref"
    git -C "$repo" log --format='%T %at %ct %s' "$ref"
  done
}

identities() {
  git -C "$1" log --all --format='%an%n%ae%n%cn%n%ce%n%B'
  git -C "$1" for-each-ref --format='%(taggername)%0a%(taggeremail)' refs/tags
}

hits() {
  identities "$1" | grep -Eci "$address_at_domain"
}

rewrite_into() {
  local repo="$1"; shift
  "$TOOL" --repo "$repo" --domain "$domain" --name "$name" --email "$email" "$@" >"$DIR/tool-out" 2>&1
}

echo "scrub-history:"

check "the tool is executable" test -x "$TOOL"

repo="$DIR/plain"
origin="$DIR/plain-origin.git"
build_fixture "$repo" "$origin"
before="$(shape "$repo")"
fixture_has_domain() { [ "$(git -C "$repo" log --all --format='%an%n%ae%n%cn%n%ce%n%B' | grep -ci "$domain")" -gt 0 ]; }
check "the fixture starts with the domain in its history" fixture_has_domain
check "the tool rewrites the fixture" rewrite_into "$repo"
no_hits() { ! identities "$repo" | grep -Eqi "$address_at_domain"; }
check "no name, email, tagger or message keeps the domain" no_hits
old_name_gone() { ! git -C "$repo" log --all --format='%an%n%cn' | grep -qx 'Old Timer'; }
check "a plain name next to an email at the domain is replaced" old_name_gone
pair_replaced() { ! git -C "$repo" log --all --format='%an <%ae>%n%cn <%ce>' | grep -F "<$email>" | grep -qv "^$name <"; }
check "every rewritten identity carries the replacement name" pair_replaced
tagger_replaced() { [ "$(git -C "$repo" for-each-ref --format='%(taggername) %(taggeremail)' refs/tags/v2)" = "$name <$email>" ]; }
check "a tagger at the domain is rewritten" tagger_replaced
tag_message_kept() { [ "$(git -C "$repo" for-each-ref --format='%(contents:subject)' refs/tags/v2)" = "tagged by the old address" ]; }
check "a rewritten tag keeps its message" tag_message_kept
tag_target() { [ "$(git -C "$repo" log -1 --format=%s 'v2^{commit}')" = "third" ]; }
check "a rewritten tag points at the rewritten commit" tag_target
same_shape() { [ "$(shape "$repo")" = "$before" ]; }
check "every ref keeps its commits, trees, subjects and dates" same_shape
keeps_other() { [ "$(git -C "$repo" log --all --format='%ae' | grep -cx 'keep@other.example')" = 1 ]; }
check "an identity at another domain is untouched" keeps_other
trailer() { [ "$(git -C "$repo" log --all --format=%B | grep -cx "Co-authored-by: $name <$email>")" = 1 ]; }
check "the co-authored-by trailer names the replacement" trailer
prose_kept() { [ "$(git -C "$repo" log --all --format=%B | grep -c 'no address here')" -ge 1 ]; }
check "a message that names the domain in prose keeps its wording" prose_kept
name_clean() { [ "$(git -C "$repo" log --all --format='%an' | grep -ci "$domain")" = 0 ]; }
check "a name field that held an address is rewritten" name_clean
quiet_address() { ! grep -q '@' "$DIR/tool-out"; }
check "the tool prints no address" quiet_address
GIT_TERMINAL_PROMPT=0 "$TOOL" --repo "http://git:hunter2@127.0.0.1:1/repo.git" --workdir "$DIR/url-clone" \
  --domain "$domain" --name "$name" --email "$email" >"$DIR/url-out" 2>&1
secret_url_ran() { grep -qi 'clone' "$DIR/url-out"; }
check "a clone that cannot connect is reported" secret_url_ran
secret_url_quiet() { ! grep -q 'hunter2' "$DIR/url-out"; }
check "a clone that fails prints no credential from its URL" secret_url_quiet
keeps_origin_old() { [ "$(git -C "$origin" rev-parse main)" != "$(git -C "$repo" rev-parse main)" ]; }
check "no push without --push" keeps_origin_old

repo2="$DIR/pushed"
origin2="$DIR/pushed-origin.git"
build_fixture "$repo2" "$origin2"
check "the tool rewrites and pushes" rewrite_into "$repo2" --push
pushed_clean() { [ "$(hits "$origin2")" -eq 0 ]; }
check "the origin holds no hit after --push" pushed_clean
pushed_same() { [ "$(git -C "$origin2" rev-parse main)" = "$(git -C "$repo2" rev-parse main)" ] && [ "$(git -C "$origin2" rev-parse topic)" = "$(git -C "$repo2" rev-parse topic)" ]; }
check "the origin takes the rewritten heads" pushed_same
pushed_tag() { [ "$(git -C "$origin2" rev-parse 'v1^{commit}')" = "$(git -C "$repo2" rev-parse 'v1^{commit}')" ]; }
check "the tag resolves to the rewritten commit" pushed_tag

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
