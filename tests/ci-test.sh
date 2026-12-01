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

JOBS="$(python3 - "$WORKFLOW" <<'PY'
import pathlib, re, sys
body = pathlib.Path(sys.argv[1]).read_text().split("\njobs:\n", 1)[1]
jobs, name = {}, None
for line in body.splitlines():
    job = re.fullmatch(r"  ([A-Za-z0-9_-]+): *", line)
    if job:
        name = job.group(1)
        jobs[name] = {"runner": "", "steps": []}
        continue
    if name is None:
        continue
    runner = re.fullmatch(r"    runs-on: *(\S+)", line)
    if runner:
        jobs[name]["runner"] = runner.group(1)
        continue
    step = re.fullmatch(r"      - (.*)", line)
    if step:
        jobs[name]["steps"].append(step.group(1))
        continue
    if jobs[name]["steps"] and line.startswith("        "):
        jobs[name]["steps"][-1] += " " + line.strip()
for name, job in jobs.items():
    print("%s\t%s\t%s" % (name, job["runner"], " ;; ".join(job["steps"])))
PY
)"

names() { printf '%s\n' "$JOBS" | awk -F'\t' -v want="$1" '$2 ~ want {print $1}' | paste -sd, -; }
runner() { printf '%s\n' "$JOBS" | awk -F'\t' -v want="$1" '$1 == want {print $2}'; }
steps() { printf '%s\n' "$JOBS" | awk -F'\t' -v want="$1" '$1 == want {print $3}'; }
has() {
  local job="$1"; shift
  case "$(steps "$job")" in *"$1"*) echo present ;; *) echo missing ;; esac
}

echo "the CI run:"
check "the jobs are the checks and the docs" "check,docs" "$(printf '%s\n' "$JOBS" | cut -f1 | paste -sd, -)"
check "one job asks for a macOS runner, so one run asks for one" "check" "$(names '^macos')"
check "the shell tests keep their Mac, where BSD date and brew are" "macos-latest" "$(runner check)"
check "the docs job runs where its own image builds it" "ubuntu-latest" "$(runner docs)"
check "every job carries a timeout" "$(printf '%s\n' "$JOBS" | wc -l | tr -d ' ')" \
  "$(grep -c 'timeout-minutes:' "$WORKFLOW")"

echo "the macOS job runs the repo's checks:"
for step in \
  'bin/no-comments' \
  'gh actions-lock --verify' \
  'brew install starship luajit' \
  'for t in tests/*-test.sh; do echo "== $t"; bash "$t" || exit 1; done'
do
  check "$step" "present" "$(has check "$step")"
done

echo "the docs job builds the site the deploy serves:"
for step in \
  'npm ci' \
  'npm run check-content' \
  'npm run build' \
  'npm run check-seo'
do
  check "$step" "present" "$(has docs "$step")"
done

[[ "$fails" -eq 0 ]] && echo "PASS" || { echo "FAIL: $fails check(s)"; exit 1; }
