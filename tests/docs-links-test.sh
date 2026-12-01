#!/bin/bash
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
fails=0

check() {
  if [[ "$3" == "$2" ]]; then echo "  ok    $1"
  else echo "  FAIL  $1 (expected '$2', got '$3')"; fails=$((fails + 1)); fi
}

read -r -d '' PY <<'PYEOF'
import concurrent.futures, pathlib, re, sys, urllib.error, urllib.request

root = pathlib.Path(sys.argv[1])
content, public = root / "docs-site/content/docs", root / "docs-site/public"
sources = [root / "README.md", root / "CHANGELOG.md", *sorted((root / "docs").glob("*.md")),
           *sorted(content.glob("*.md")), *sorted(content.glob("*.mdx"))]

SITE = "https://omarchy4mac.dividendsolo.com"

LINK = re.compile(r"!?\[[^\]]*\]\(\s*([^)\s]+)")
BARE = re.compile(r"(?<![\"'(\]])(https?://[^\s)\"'<>`]+)")

def targets(text):
    for m in LINK.finditer(text):
        yield m.group(1)
    for m in BARE.finditer(text):
        yield m.group(1)

def resolves(path, src):
    """A site path or a repo-relative path -> does the thing it points at exist?"""
    path = path.split("#")[0].split("?")[0]
    if not path:
        return True
    if path.startswith(SITE):
        path = path[len(SITE):]
    if path.startswith("/docs"):
        slug = path[len("/docs"):].strip("/")
        if not slug:
            return any((content / f"index{e}").is_file() for e in (".md", ".mdx"))
        if any((content / f"{slug}{e}").is_file() for e in (".md", ".mdx")):
            return True
        return False
    if path.startswith("/"):
        rel = path.lstrip("/")
        return (public / rel).is_file() or (root / rel).is_file()
    return (src.parent / path).is_file() or (root / path).is_file()

def status(url):
    """The URL's status, following redirects. A failure is tried again twice: a
    rate limit or a slow host is not a broken link."""
    import time
    req = urllib.request.Request(url, headers={
        "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
                      "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36"})
    code = None
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                code = r.status
        except urllib.error.HTTPError as e:
            code = e.code
        except Exception as e:
            code = str(e)
        if code == 200:
            return code
        if attempt < 2:
            time.sleep(2)
    return code

def broken(code):
    """A client error (4xx) or no answer at all is a broken link. A 5xx is the
    host answering with its own fault and a 429 is the host asking us to slow
    down, so neither of those is our link broken."""
    if not isinstance(code, int):
        return True
    return 400 <= code < 500 and code != 429

external, internal, bad = set(), [], []
for src in sources:
    for target in targets(src.read_text()):
        target = target.strip().rstrip("*.,;")
        if target.startswith(("http://", "https://")):
            if target.startswith(SITE + "/docs"):
                internal.append((f"{src.relative_to(root)}: {target}", target, src))
            else:
                external.add(target)
        elif target and not target.startswith(("mailto:", "tel:", "#")) and "${" not in target:
            internal.append((f"{src.relative_to(root)}: {target}", target, src))

for where, path, src in internal:
    if not resolves(path, src):
        bad.append(f"{where} does not resolve")

codes = {}
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
    for url, code in zip(sorted(external), pool.map(status, sorted(external))):
        codes[url] = code
        if broken(code):
            bad.append(f"{url} -> {code}")

print(f"link check: {len(sources)} files, {len(external) + len(internal)} links "
      f"({len(external)} external, {len(internal)} on the site or in the repo)")
for url in sorted(codes):
    print(f"  {codes[url]} {url}")
print(f"BAD {len(bad)}")
for b in bad:
    print(f"  broken  {b}")
PYEOF

if ! OUT="$(python3 -c "$PY" "$ROOT")"; then echo "FAIL: the link check could not run"; exit 1; fi
printf '%s\n' "$OUT" | sed -n '1,/^BAD /p' | grep -v '^BAD '
BROKEN="$(printf '%s\n' "$OUT" | sed -n '/^  broken  /p' | sed 's/^  broken  //' | paste -sd'; ' -)"
BROKEN="${BROKEN//$'\n'/}"

echo "Links:"
check "no link is broken" "" "$BROKEN"

echo "the verdict on a host that answers with its own fault:"

SRV="$(mktemp -d)"; FIX="$(mktemp -d)"
srv_stop() {
  if [[ -n "${SRV_PID:-}" ]]; then kill "$SRV_PID" 2>/dev/null; fi
  rm -rf "$SRV" "$FIX"
  return 0
}
trap srv_stop EXIT

read -r -d '' SRVPY <<'SRVPYEOF'
import http.server, socketserver
codes = {"/two": 200, "/gone": 404, "/slow": 429, "/five": 500}
class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(codes.get(self.path, 404))
        self.end_headers()
        self.wfile.write(b"x")
    def log_message(self, *parts):
        pass
server = socketserver.TCPServer(("127.0.0.1", 0), Handler)
print(server.server_address[1], flush=True)
server.serve_forever()
SRVPYEOF

python3 -c "$SRVPY" > "$SRV/port" 2> "$SRV/err" &
SRV_PID=$!
for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s "$SRV/port" ]] && break; sleep 0.3; done
PORT="$(head -1 "$SRV/port")"

printf '# Fixture\n\n[two](http://127.0.0.1:%s/two)\n[gone](http://127.0.0.1:%s/gone)\n[slow](http://127.0.0.1:%s/slow)\n[faulty](http://127.0.0.1:%s/five)\n' \
  "$PORT" "$PORT" "$PORT" "$PORT" > "$FIX/README.md"
printf '# Fixture\n' > "$FIX/CHANGELOG.md"

FIXBROKEN="$(python3 -c "$PY" "$FIX" | sed -n '/^  broken  /p' | sed 's/^  broken  //')"

check "a 404 is a broken link" "yes" \
  "$(printf '%s' "$FIXBROKEN" | grep -q '/gone -> 404' && echo yes || echo no)"
check "a 429 is not a broken link" "yes" \
  "$(printf '%s' "$FIXBROKEN" | grep -q '/slow -> 429' && echo no || echo yes)"
check "a 500 is not a broken link" "yes" \
  "$(printf '%s' "$FIXBROKEN" | grep -q '/five -> 500' && echo no || echo yes)"

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
