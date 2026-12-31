# Security audit: omarchy4mac-docs, 2026-12

## Result

No confirmed vulnerabilities. Five leads need validation, because each turns on a fact outside this repo or on a test this run was not allowed to make.

## How the run was done

- **Scope:** the whole of `dividendsolo/omarchy4mac` at commit `9d2837d23b762abe54191ec62062d8bd66f8256a`, clean `main`. Profile `standard`, no budget set.
- **One session, no independent sub-agents.** The same session did reconnaissance, hunting, the coverage critic and both verification passes, one after another. The verification passes re-read the cited source, but they are not a second opinion. Source reading also came before the coverage ledger was written, not after it as the method prefers.
- **Source only.** No target code was built, installed or run, because no OS-enforced sandbox was available. That alone rules out a `confirmed` verdict, which needs an observed local result. No live site, service or account was contacted.
- **Prior runs:** none found. `docs/security/` does not exist in the repo, so there was nothing to carry forward or compare.
- **Not covered:** git history. The clone holds one commit, so earlier commits were not searched for removed secrets. This unit is `deferred`.
- **Read lightly:** most scripts in `tests/` were pattern-searched rather than read in full. The docs site's third-party packages were not read or checked against an advisory database.

## Security posture

The scripts handle outside values with care: theme names, file paths, app names and URLs were followed to every place they end up, and none becomes code. Theme sources are pinned to commits. The weaker spots are where the desktop runs or contacts something it has not checked: the daily pull of `main`, an unpinned npm package, and sockets in `/tmp`. The docs site is static; its one dynamic part is the forward to the analytics counter.

## Confirmed findings

None.

## NEEDS VALIDATION

These are leads, not confirmed vulnerabilities, and carry no severity. Full traces and plans are in `NEEDS-VALIDATION.md`.

| Lead | Trace | Open question | Local next step | Owner check |
|---|---|---|---|---|
| A theme switch connects Neovim to any socket in `/tmp`, including one another local user planted | `bin/theme:589` → `:580` → `:581` | Does the nvim client carry out a request the server sends back? | Dummy RPC server on a scratch socket, look for a marker file | Not needed |
| The daily updater runs whatever is at the head of `main` | `launchd/com.omarchy-mac.update.plist:9` → `bin/omarchy4mac-update:39` → `:47` → `:99` | Can anyone or anything but James put a commit on `main` without a required review or check? | Update from a local bare repo holding an unsigned commit | Read the branch rules and the list of writers on GitHub |
| The status bar downloads and runs the newest `ccusage` from npm | `sketchybar/sketchybarrc:277` → `sketchybar/plugins/agents.sh:27` → `:32` | Does `bunx ccusage` run a new release without asking once its cache is stale? | Dummy local registry with two versions | Not needed |
| The analytics forward may let a double-encoded path leave `/a/` | `docs-site/nginx/default.conf:14` → `:16` | Does analytics-web treat `/a/%2e%2e/<route>` as `/<route>`? | nginx template in front of a dummy upstream | List analytics routes and what guards each |
| nginx vouches for a `CF-Connecting-IP` header from whoever sent it | `docs-site/nginx/default.conf:14` → `:19` → `:21` | Can anything but the Cloudflare tunnel reach the Kamal proxy on ezio? | Same fixture with a made-up address | Read ezio's firewall and published ports |

The daily pull itself is documented and intended. That lead is only about who can write to `main`.

## Hardening notes

These are not findings.

- `bin/omarchy-agent:9` and `bin/omarchy-ollama:61` match ids with `grep -x`, which reads the id as a pattern. Add `-F`.
- `zsh/omarchy.zsh:7`: put `--` before the picked file name, since Neovim reads a name starting with `+` as a command.
- `hammerspoon/init.lua:995`: no script in the repo uses AppleScript to reach Hammerspoon, so `hs.allowAppleScript(true)` could go.
- `hammerspoon/init.lua:386-391`: the prefilled GitHub token has broad scopes and no expiry. A default expiry would limit a leaked token.
- `install.sh:327`: `ttfx` is pinned by commit but its crates are not. Add `--locked`.
- `install.sh:255`: whole Homebrew taps are trusted, not just the packages used.
- `bin/theme:540`: one theme choice loads every cached theme's Neovim plugin.
- `uninstall.sh:121` and `:140`: use `cp -p` so a backup keeps a private file mode.
- `docs-site/Dockerfile`: base images are named by tag, not digest.
- `docs-site/config/deploy.yml:32`: a fixed password for the registry on `127.0.0.1`.

## What the source does well

- The Omarchy themes, intros, loops and icons are each fetched at a pinned commit.
- Upstream names must match a strict pattern before they reach a path, Lua or AppleScript.
- The one administrator command accepts only an existing timezone name, passed as a quoted argument.
- Agent tokens go only to their own provider and are never printed or cached.
- The local model server stays on loopback unless the user asks to share it.
- CI runs with read-only permission and only when started by hand.

## Coverage

20 units: 13 covered, 6 candidate, 0 blocked, 1 deferred. The six candidate units hold the five leads and one claim that source review rejected: Hammerspoon's IPC port gives a same-user process nothing it could not get by editing the user's own config.

The first critic pass found that the zsh functions had no unit; a second wave covered them. The critic passes after that found no further unit to add, apart from the deferred git history. Those passes were made by the same session, so read them as a checklist, not an outside review.
