# The docs site is a static export of `docs-site/` alone

The documentation is a Next.js site on Fumadocs, built as a static export from
the `docs-site/` directory and from nothing outside it. That boundary is the
reason two pages exist twice in this repo: `changelog.md` and
`parity-checklist.md` under `docs-site/content/docs/` are generated from
CHANGELOG.md and `docs/parity-v4.md` by `docs-site/scripts/sync-content.mjs`,
and the generated copies are committed. Committed build output is usually a
mistake; here it is the only way a page can hold text the deploy does not
upload. A stale copy fails the build, not a reader: `sync-content.mjs --check`
is the `check-content` script, `tests/docs-content-test.sh` runs it, and CI
runs it.

The export is also what makes the site cheap to serve. There is no Node
server, the container is nginx, and the search route exports Fumadocs'
`staticGET`, which was the one thing blocking `output: export`. The export
keeps the search index, the OG images, the `llms.txt` files and the `.md`
links. `/` is a redirect file in `docs-site/public/index.html`, because a
static export drops the redirect it was declared as.

The rule to keep: edit CHANGELOG.md or `docs/parity-v4.md`, run
`npm run sync-content`, and commit both files. The first `#` of the source
becomes the page's title, so the body must not repeat it.
