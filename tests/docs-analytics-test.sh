#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
SITE="$ROOT/docs-site"
TEMPLATE="$SITE/nginx/default.conf"
LAYOUT="$SITE/app/layout.tsx"
DOCKERFILE="$SITE/Dockerfile"
DEPLOY="$SITE/config/deploy.yml"
SECRETS="$SITE/.kamal/secrets"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL: $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

echo "docs analytics:"

check "the layout loads the tracker from the site's own domain" 1 \
  "$(grep -cF 'src="/_a/script.js"' "$LAYOUT")"
check "the layout names no other analytics host" 0 \
  "$(grep -c 'analytics\.dividendsolo\.com' "$LAYOUT")"
check "the tracker names this site" 1 \
  "$(grep -cF 'data-site="omarchy4mac.dividendsolo.com"' "$LAYOUT")"
check "the tracker is deferred" 1 \
  "$(grep -cE '<script[^>]*defer[^>]*/_a/script\.js|<script[^>]*/_a/script\.js[^>]*defer' "$LAYOUT")"

check "nginx forwards the tracker and its beacon paths" 1 \
  "$(grep -cF 'location ~ ^/(?:_a|a)/(.*)$ {' "$TEMPLATE")"
check "the forward reaches the counter on the internal network" 1 \
  "$(grep -cF 'proxy_pass http://analytics-web:3000/a/$1$is_args$args;' "$TEMPLATE")"
check "the forward drops the visitor's cookie" 1 \
  "$(grep -cF 'proxy_set_header Cookie "";' "$TEMPLATE")"
check "the forward drops the visitor's authorization" 1 \
  "$(grep -cF 'proxy_set_header Authorization "";' "$TEMPLATE")"
check "the forward passes the visitor's address" 1 \
  "$(grep -cF 'proxy_set_header X-Visitor-IP $http_cf_connecting_ip;' "$TEMPLATE")"
check "the forward passes the visitor's country" 1 \
  "$(grep -cF 'proxy_set_header X-Visitor-Country $http_cf_ipcountry;' "$TEMPLATE")"
check "the forward sends the shared visitor secret" 1 \
  "$(grep -cF 'proxy_set_header X-Visitor-Secret "${ANALYTICS_VISITOR_IP_SECRET}";' "$TEMPLATE")"
check "the forward resolves the counter by its network name" 1 \
  "$(grep -cF 'resolver 127.0.0.11 valid=10s ipv6=off;' "$TEMPLATE")"
check "the forward refuses a request that did not come through the loopback proxy" 1 \
  "$(grep -cF "if (\$http_x_forwarded_for !~ '(^|,)[[:space:]]*(127\\.0\\.0\\.1|::1|\\[::1\\])[[:space:]]*\$') {" "$TEMPLATE")"
check "the refusal answers 403" 1 \
  "$(grep -cF 'return 403;' "$TEMPLATE")"

check "the image installs the config as an nginx template" 1 \
  "$(grep -cF 'COPY nginx/default.conf /etc/nginx/templates/default.conf.template' "$DOCKERFILE")"
check "envsubst touches only the analytics variables" 1 \
  "$(grep -cF 'ENV NGINX_ENVSUBST_FILTER=ANALYTICS_' "$DOCKERFILE")"

check "the deploy carries the visitor secret into the container" yes \
  "$(awk '/^env:/ { env = 1; next } /^[^[:space:]]/ { env = 0 } env && /ANALYTICS_VISITOR_IP_SECRET/ { found = 1 } END { print (found ? "yes" : "no") }' "$DEPLOY")"
check "the deploy reads the secret the counter deploys with" 1 \
  "$(grep -cF '$HOME/.config/analytics-production.env' "$SECRETS")"
check "the secret keeps the counter's own key name" 1 \
  "$(grep -cF "'^VISITOR_IP_SECRET='" "$SECRETS")"

if (( fails )); then echo "FAIL: $fails check(s)"; exit 1; fi
echo "PASS"
