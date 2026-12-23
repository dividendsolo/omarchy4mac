import { readFile, writeFile, mkdir, readdir } from 'node:fs/promises';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const appDir = join(here, '..');
const repo = join(appDir, '..');
const check = process.argv.includes('--check');
const fragmentsOnly = process.argv.includes('--check-fragments');

const header = `# Changelog

Newest first. Until 2026-11-11 this repo was exported from a private
dotfiles repo; entries before that date are those exports. Since then this
repo is the only source: every change lands here by pull request, and the
maintainer's Mac runs from a clone of it, the same as yours.
`;

function parseFragment(name, text) {
  const parts = text.match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/);
  if (!parts) throw new Error(`changes/${name}: missing frontmatter (date: YYYY-MM-DD)`);
  const meta = {};
  for (const line of parts[1].split('\n')) {
    if (!line.trim()) continue;
    const pair = line.match(/^([A-Za-z][A-Za-z0-9_-]*):\s*(.*)$/);
    if (!pair) throw new Error(`changes/${name}: bad frontmatter line: ${line}`);
    meta[pair[1]] = pair[2].trim();
  }
  if (Object.keys(meta).some((key) => key !== 'date' && key !== 'heading')) {
    throw new Error(`changes/${name}: unknown frontmatter key`);
  }
  const date = meta.date || '';
  const valid = /^\d{4}-\d{2}-\d{2}$/.test(date) && new Date(`${date}T00:00:00Z`).toISOString().slice(0, 10) === date;
  if (!valid) throw new Error(`changes/${name}: date must be YYYY-MM-DD`);
  const body = parts[2].replace(/^\n+/, '').trimEnd();
  if (!body.trim()) throw new Error(`changes/${name}: empty entry body`);
  return { name, date, heading: meta.heading || date, body };
}

async function readSections() {
  const dir = join(repo, 'changes');
  const names = await readdir(dir).catch(() => {
    throw new Error('changes/: folder is missing');
  });
  const files = names.filter((name) => name.endsWith('.md')).sort();
  if (!files.length) throw new Error('changes/: no fragment files');
  const fragments = [];
  for (const name of files) {
    if (!/^[A-Za-z0-9][A-Za-z0-9._-]*\.md$/.test(name)) throw new Error(`changes/${name}: bad fragment name`);
    fragments.push(parseFragment(name, await readFile(join(dir, name), 'utf8')));
  }
  fragments.sort((a, b) => {
    if (a.date !== b.date) return a.date < b.date ? 1 : -1;
    return a.name < b.name ? -1 : a.name > b.name ? 1 : 0;
  });
  const sections = [];
  for (const fragment of fragments) {
    const last = sections[sections.length - 1];
    if (last && last.date === fragment.date && last.heading === fragment.heading) {
      last.bodies.push(fragment.body);
    } else {
      sections.push({ date: fragment.date, heading: fragment.heading, bodies: [fragment.body] });
    }
  }
  return { count: files.length, sections };
}

function buildChangelog(sections) {
  const entries = sections.map((section) => `## ${section.heading}\n\n${section.bodies.join('\n\n')}`);
  return `${header}\n${entries.join('\n\n')}\n`;
}

const { count, sections } = await readSections();

if (fragmentsOnly) {
  console.log(`changes/: ${count} fragment(s) in ${sections.length} section(s)`);
  process.exit(0);
}

if (!check) {
  await writeFile(join(repo, 'CHANGELOG.md'), buildChangelog(sections));
  console.log(`sync-content: changes/ -> CHANGELOG.md (${sections.length} sections)`);
}

const pages = [
  {
    from: join(repo, 'CHANGELOG.md'),
    to: join(appDir, 'content/docs/changelog.md'),
    note: 'This page is generated from [CHANGELOG.md](https://github.com/dividendsolo/omarchy4mac/blob/main/CHANGELOG.md), which is built from the fragments in `changes/`. Add a `changes/<card>.md` fragment, then run `npm run sync-content` on main.',
    description: 'Every change to omarchy4mac, newest first, from the install script to the theme pipeline.',
  },
  {
    from: join(repo, 'docs/parity-v4.md'),
    to: join(appDir, 'content/docs/parity-checklist.md'),
    note: 'This page is generated from [docs/parity-v4.md](https://github.com/dividendsolo/omarchy4mac/blob/main/docs/parity-v4.md). Edit that file, then run `npm run sync-content`.',
    description:
      'Every item in the scorecard, ticked or not: the keybindings, the workspace model, the theme pipeline, and what the Mac cannot do.',
  },
];

let drifted = 0;

for (const { from, to, note, description } of pages) {
  const body = await readFile(from, 'utf8');
  const title = body.match(/^#\s+(.*)$/m)?.[1]?.trim();
  if (!title) throw new Error(`${from} has no h1 to use as the page title`);
  const source = body.replace(/^#\s+.*\n+/, '');
  const page = `---\ntitle: ${JSON.stringify(title)}\ndescription: ${JSON.stringify(description)}\n---\n\n_${note}_\n\n${source}`;
  const where = relative(repo, to);

  if (!check) {
    await mkdir(dirname(to), { recursive: true });
    await writeFile(to, page);
    console.log(`sync-content: ${relative(repo, from)} -> ${where} ("${title}")`);
    continue;
  }

  const current = await readFile(to, 'utf8').catch(() => null);
  if (current === page) {
    console.log(`  ok    ${where} matches ${relative(repo, from)}`);
    continue;
  }
  drifted += 1;
  console.log(`  FAIL  ${where} does not match ${relative(repo, from)}; run: npm run sync-content`);
  if (current !== null) {
    const want = page.split('\n');
    const have = current.split('\n');
    for (let i = 0; i < Math.max(want.length, have.length); i++) {
      if (want[i] !== have[i]) {
        console.log(`        first difference on line ${i + 1}:`);
        console.log(`          the repo says: ${JSON.stringify(want[i] ?? '(end of file)')}`);
        console.log(`          the page has:  ${JSON.stringify(have[i] ?? '(end of file)')}`);
        break;
      }
    }
  }
}

if (check && drifted) process.exit(1);
