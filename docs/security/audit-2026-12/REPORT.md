# Security audit: omarchy4mac-docs, 2026-12

## Result

No confirmed vulnerabilities. Six leads need validation: five carried from the earlier run this month and one new. Each turns on a fact outside this repo or on a test this run was not allowed to make.

## How the run was done

- **Scope:** the whole of `dividendsolo/omarchy4mac` at commit `a7105c536a5da497262ba1ffc3067970656a82ef`, clean `main`. Profile `standard`, no budget set. Run status: complete, with one deferred unit.
- **One session, no independent sub-agents.** The same session did reconnaissance, hunting, the coverage critics and both verification passes, one after another. The verification passes re-read the cited source, but they are not a second opinion.
- **The coverage ledger was written after the source was read**, not seeded before it as the method asks. Its waves and statuses are a record made afterwards.
- **Source only.** No target code was built, installed or run, because no OS-enforced sandbox was available. That alone rules out a `confirmed` verdict, which needs an observed local result. No live site, service or account was contacted.
- **Prior run:** `docs/security/audit-2026-12/`, made at `9d2837d`. It has no coverage ledger, and its commit is not in this shallow clone, so the two versions could not be compared. All five of its leads were traced again in the current source and still hold. Its one rejected claim was checked again and stays rejected. It confirmed nothing, so no confirmation was carried.
- **Not covered:** git history. The clone holds one commit, so earlier commits were not searched for removed secrets. This unit is `deferred`, as it was in the earlier run.
- **Read lightly:** most of `tests/`, the docs prose and `tools/no-comments/finders.ts` were searched by pattern, not read in full. Third-party packages were not read or checked against an advisory database.

## Security posture

The scripts handle outside values with care. Theme names, song titles, app names, page addresses and weather text were followed to every place they end up, and none becomes code. The one exception found is a file name passed to the editor. The larger risks are where a Mac runs or contacts something it has not checked: the daily pull of `main`, an unpinned npm package, and sockets in `/tmp`. The docs site is static; its one dynamic part is the forward to the analytics counter.

## Confirmed findings

None.

## NEEDS VALIDATION

These are leads, not confirmed vulnerabilities, and carry no severity. Full traces and plans are in `NEEDS-VALIDATION.md`.

| Lead | Trace | Open question | Local next step | Owner check |
|---|---|---|---|---|
| A theme switch connects Neovim to any socket in `/tmp`, including one another local user planted | `bin/theme:589` → `:580` → `:581` | Does the nvim client carry out a request the server sends back? | Dummy RPC server on a scratch socket, look for a marker file | Not needed |
| The daily updater runs whatever is at the head of `main` | `launchd/com.omarchy-mac.update.plist:9` → `bin/omarchy4mac-update:39` → `:47` → `:99` | Can anyone or anything but James put a commit on `main` without a required review or check? | Update from a local bare repo holding an unsigned commit | Read the branch rules and the list of writers on GitHub |
| The status bar downloads and runs the newest `ccusage` from npm | `sketchybar/sketchybarrc:277` → `sketchybar/plugins/agents.sh:27` → `:32` | Does `bunx ccusage` run a new release without asking once its cache is stale? | Dummy local registry with two versions | Not needed |
| **New:** picking a file with `eff` may run a command hidden in the file's name | `zsh/omarchy.zsh:6` → `:7` | Does nvim run a picked name that starts with `+` as a command? | Scratch folder with one such file, look for a marker file | Not needed |
| The analytics forward may let a double-encoded path leave `/a/` | `docs-site/nginx/default.conf:14` → `:16` | Does analytics-web treat `/a/%2e%2e/<route>` as `/<route>`? | nginx template in front of a dummy upstream | List analytics routes and what guards each |
| nginx vouches for a `CF-Connecting-IP` header from whoever sent it | `docs-site/nginx/default.conf:14` → `:19` → `:21` | Can anything but the Cloudflare tunnel reach the Kamal proxy on ezio? | Same fixture with a made-up address | Read ezio's firewall and published ports |

The daily pull itself is documented and intended. That lead is only about who can write to `main`.

The earlier run listed the `eff` problem as a hardening note. It is a lead here because the source shows the whole path from a file name someone else chose to the editor's argument.

## Hardening notes

These are not findings.

New in this run:

- `bin/theme:677-679`: the new Hermes config is written with the default file mode and narrowed afterwards. Create it with the right mode.
- `bin/omarchy-agent-usage:91` and `:234`: `urllib` keeps the token header if a provider redirects to another host. Refuse redirects.
- `bin/omarchy-launch-screensaver:12`: the printed install hint for `ttfx` names no commit.
- `bin/omarchy-default-agent:17` and `:19`: two agents install from a moving `main` branch or `@latest`, though only when the user picks them.

Still open from the earlier run:

- `bin/omarchy-agent:9` and `bin/omarchy-ollama:61` read an id as a pattern. Add `-F`.
- `hammerspoon/init.lua:995`: no script here uses AppleScript to reach Hammerspoon, so `hs.allowAppleScript(true)` could go.
- `hammerspoon/init.lua:386-391`: the prefilled GitHub token has broad scopes and no expiry.
- `install.sh:327`: `ttfx` is pinned but its crates are not. Add `--locked`.
- `install.sh:255`: whole Homebrew taps are trusted, not just the packages used.
- `bin/theme:540`: one theme choice loads every cached theme's Neovim plugin.
- `uninstall.sh:121` and `:140`: use `cp -p` so a backup keeps a private file mode.
- `docs-site/Dockerfile:1` and `:11`: base images are named by tag, not digest.
- `docs-site/config/deploy.yml:32`: a fixed password for the registry on `127.0.0.1`.

## What the source does well

- The Omarchy themes, intros, loops and icons are each fetched at a pinned commit.
- Upstream names must match a strict pattern before they reach a path, Lua or AppleScript.
- The one administrator command accepts only an existing timezone name, passed as a quoted argument.
- Agent tokens go only to their own provider and are never printed or cached.
- The local model server stays on loopback unless the user asks to share it.
- CI runs with read-only permission and only when started by hand.
- The docs image installs packages with install scripts turned off.

## Coverage

29 units: 21 covered, 7 candidate, 0 blocked, 1 deferred. The seven candidate units hold the six leads and one claim that source review rejected: Hammerspoon's IPC port gives a same-user process nothing it could not get by editing the user's own config.

The first critic pass added three units: AeroSpace's commands, the theme mirror over ssh, and the password manager files copied between browsers. A second wave covered them. The final critic pass added nothing. The same session made both passes, so read them as a checklist, not an outside review.
