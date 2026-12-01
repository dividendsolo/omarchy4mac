# This repo is the only source, and the maintainer's Mac runs from a clone

Until 2026-11-11 these files were exported from a private dotfiles repo. Since
then this repo is the only source: every change lands here by pull request,
and the Mac this was built on runs from a clone of the public repo, the same
as anyone else's. The trade-off is a personal desktop published in the open,
updated the same way a stranger's is, with no private layer over it — and in
exchange the desktop the README describes is the desktop that gets used every
day, so what the docs claim and what the machine does cannot drift apart.

The consequence to keep sits in the update path: `git pull` has to be enough.
Scripts are reached through `~/.local/bin/<name>` symlinks into the clone, so
a script finds its own folder by reading that link and not by a path written
into it, and a helper added under `bin/` has no link until `install.sh` runs
again. A change that needs a new link or a build asks for one more
`install.sh`; everything else ships with the pull.
