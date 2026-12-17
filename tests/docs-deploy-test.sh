#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
SITE="$ROOT/docs-site"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

echo "docs deploy:"

for f in "Dockerfile" "nginx/default.conf" "config/deploy.yml"; do
  got="missing"
  [[ -f "$SITE/$f" ]] && got="present"
  check "$f exists" "present" "$got"
done

check "the root stub page is gone" "absent" \
  "$([[ -e "$SITE/public/index.html" ]] && echo present || echo absent)"

check "next.config carries no dead redirect" 0 \
  "$(grep -c 'async redirects' "$SITE/next.config.mjs")"

got="no"
grep -q "output: 'export'" "$SITE/next.config.mjs" 2>/dev/null && got="yes"
check "the site builds as a static export" "yes" "$got"

got="no"
grep -q 'staticGET' "$SITE/app/api/search/route.ts" 2>/dev/null && got="yes"
check "the search route exports a static GET" "yes" "$got"

got="no"
grep -qE 'location = / \{ return 308 https://omarchy4mac\.dividendsolo\.com/docs; \}' "$SITE/nginx/default.conf" 2>/dev/null && got="yes"
check "the root sends a permanent redirect to /docs" "yes" "$got"

got=$(grep -E '^service:' "$SITE/config/deploy.yml" 2>/dev/null | awk '{print $2}')
check "the Kamal service is named" "omarchy4mac-docs" "${got:-none}"

got="no"
grep -q 'omarchy4mac.dividendsolo.com' "$SITE/config/deploy.yml" 2>/dev/null && got="yes"
check "deploy.yml serves the docs hostname" "yes" "$got"

got=$(grep -A3 'healthcheck:' "$SITE/config/deploy.yml" 2>/dev/null | grep 'path:' | awk '{print $2}')
check "the healthcheck path is set" "/up" "${got:-none}"

got="no"
grep -q 'location = /up' "$SITE/nginx/default.conf" 2>/dev/null && got="yes"
check "nginx answers the healthcheck" "yes" "$got"

got="no"
grep -q 'ezio' "$SITE/config/deploy.yml" 2>/dev/null && got="yes"
check "the app deploys to ezio" "yes" "$got"

got=$(grep -A2 '^ssh:' "$SITE/config/deploy.yml" 2>/dev/null | grep 'user:' | awk '{print $2}')
check "kamal connects to ezio as div, not root" "div" "${got:-none}"

got=$(awk '
  /^[[:space:]]*proxy:[[:space:]]*$/ { inproxy = 1; next }
  /^[^[:space:]#]/ { inproxy = 0 }
  inproxy && /^[[:space:]]*request_headers:[[:space:]]*$/ { headers = 1; next }
  headers && /^[[:space:]]*-[[:space:]]*CF-Connecting-IP[[:space:]]*$/ { found = 1 }
  END { print (found ? "yes" : "no") }
' "$SITE/config/deploy.yml" 2>/dev/null)
check "the proxy logs CF-Connecting-IP, so a fetch has a client address" "yes" "${got:-none}"

hand="$(grep -ciE 'vercel (deploy|--prod)|kamal deploy' "$SITE/README.md")"
check "the docs README hands nobody a deploy command" 0 "$hand"

named="yes"
for fact in 'omarchy4mac-docs' 'pull-deploy' 'docs-site/config/deploy.yml'; do
  grep -q "$fact" "$ROOT/CONTEXT.md" || named="no"
done
check "CONTEXT.md says how the docs site deploys" "yes" "$named"

for entry in node_modules .next .git .worktrees .artifacts coverage; do
  check ".dockerignore keeps $entry out of the build context" 1 \
    "$(grep -cxF "$entry" "$SITE/.dockerignore")"
done

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
