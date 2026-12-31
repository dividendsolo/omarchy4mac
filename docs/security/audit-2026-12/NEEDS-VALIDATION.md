# Needs validation: omarchy4mac-docs, 2026-12

Six leads, in the order worth checking. None is a confirmed vulnerability and none has a severity. Run local checks only in a sandbox with no external network and dummy data. Do not test the live site.

## 1. A theme switch connects Neovim to any socket in /tmp

Fingerprint: `bin/theme:reload_nvim-unowned-tmp-socket` (carried from the earlier run)

**Boundary:** another local account on the Mac, against the user who switches theme.

**Open question:** Does the installed nvim, when run as `nvim --server <socket> --remote-send ...`, carry out an RPC request that the server on that socket sends back to it?

**Trace**
1. `bin/theme:589` lists sockets by glob. Line 587 always includes the shared `/tmp`.
2. `bin/theme:580` accepts any match that is a socket. Ownership is not checked.
3. `bin/theme:581` starts nvim as the user and connects it to that socket.

**Also checked**
- `bin/theme:915` calls this on every switch without `--no-reload`.
- `bin/theme-appearance-watch:32` switches theme in the background when macOS changes appearance, so no user action is needed.
- `Brewfile:12` installs Neovim.

**If the answer is yes,** another local account can run commands as the user. If no, a socket that never answers may still hold the theme lock.

**Local check:** start a dummy msgpack-RPC server on a scratch socket. When nvim connects, have the server send one `nvim_exec_lua` request that writes a marker file in scratch. Look for the marker.

**Likely fix:** contact a socket only when the current user owns both it and its parent folder, or drop `/tmp` from the list.

## 2. The daily updater runs whatever is at the head of main

Fingerprint: `bin/omarchy4mac-update:unverified-main-head-autoupdate` (carried)

**Boundary:** anyone who can write to `main`, against every installed Mac.

**Open question:** Can any account, token or automation other than James put a commit on `main` of dividendsolo/omarchy4mac without a required review or a required passing check?

**Trace**
1. `launchd/com.omarchy-mac.update.plist:9` starts the updater at load and at 04:00 daily.
2. `bin/omarchy4mac-update:39` fetches origin.
3. `bin/omarchy4mac-update:47` fast-forwards the clone with no signature, tag or check condition.
4. `bin/omarchy4mac-update:99` runs the pulled `theme` script; line 107 reloads the launchd agents.

**Also checked**
- `bin/omarchy4mac-update:70` compiles Swift the pull changed.
- `install.sh:266` links Hammerspoon's config into the clone, and Hammerspoon holds Accessibility.
- `.github/workflows/ci.yml:4` runs only by hand, so it does not gate `main`.
- `docs-site/content/docs/install.mdx:52` documents the daily pull as intended.

**Local check:** in a throwaway HOME, point the clone at a local bare repo whose `main` holds an unsigned commit that prints a marker. Run the updater once, with `launchctl`, `swiftc` and `theme` stubbed.

**Owner check:** read the branch rules for `main`, who can bypass them, and which accounts, deploy keys and apps can write.

**Likely fix:** require a review or a check on `main`, or have the updater accept only a signed commit or tag.

## 3. The status bar downloads and runs the newest ccusage from npm

Fingerprint: `sketchybar/plugins/agents.sh:unpinned-bunx-ccusage` (carried)

**Boundary:** whoever can publish `ccusage` or a package it depends on, against the Mac's user.

**Open question:** Does `bunx ccusage` with no version download and run a newly published release without asking, once its cached copy is stale?

**Trace**
1. `sketchybar/sketchybarrc:277` runs the script every 300 seconds.
2. `sketchybar/plugins/agents.sh:27` goes on when there is a Claude login but no limits to show.
3. `sketchybar/plugins/agents.sh:32` runs `bunx ccusage` with no version.

**Also checked**
- `bin/omarchy-agent-usage:301` returns an empty list when a check fails with no cached answer, which leads to that branch.
- `sketchybar/sketchybarrc:283` runs the same command on a click.
- `tests/pins-test.sh:22` requires a pin for `ttfx`; nothing covers `ccusage`.

**Local check:** point bun at a dummy local registry serving a harmless `ccusage` 1.0.0, run the branch, publish 1.0.1 with a different marker, expire the cache and run again.

**Likely fix:** name an exact version in both places and add it to the pin test.

## 4. Picking a file with eff may run a command hidden in the file's name

Fingerprint: `zsh/omarchy.zsh:eff-filename-as-editor-command` (new)

**Boundary:** whoever made the contents of a folder, such as a repo or an archive, against the user who opens a file in it.

**Open question:** When `eff` picks a file at the top of the folder whose name starts with `+`, does nvim run the rest of the name as a command?

**Trace**
1. `zsh/omarchy.zsh:6` lists the current folder's files in fzf.
2. `zsh/omarchy.zsh:7` passes the picked name to the editor as its first argument, with no `--`.

**Also checked**
- `zsh/omarchy.zsh:1` makes nvim the editor when the user has set none.
- `docs-site/content/docs/keybindings.md:172` offers `eff` as the way to open a search result.
- A file in a subfolder is not affected, because its path starts with the folder name.

**If the answer is yes,** a file named like `+!sh .x README.md` runs a command when the user searches for the readme and picks it.

**Local check:** in a scratch folder, make one file named `+call writefile([], 'marker')`. Run `nvim --headless "$(fzf --filter=marker)" +qa` there and look for a file called `marker`. Repeat with `--` before the name.

**Likely fix:** `alias eff='$EDITOR -- "$(ff)"'`, and the same `--` before the name in the `bat` preview on line 6.

## 5. The analytics forward may let a double-encoded path leave /a/

Fingerprint: `docs-site/nginx:analytics-prefix-double-encoded-traversal` (carried)

**Boundary:** an anonymous docs visitor, against the analytics counter's routes outside `/a/`.

**Open question:** Does analytics-web answer a request for `/a/%2e%2e/<route>` as if it were `/<route>`, for a route that is not meant to be public?

**Trace**
1. `docs-site/nginx/default.conf:14` captures the rest of the path after one decode.
2. `docs-site/nginx/default.conf:16` puts the capture, unescaped, into the upstream address.

**Also checked**
- `docs-site/nginx/default.conf:21` adds the shared visitor secret to every forwarded request.
- `docs-site/README.md:73` places the counter on the internal network; the tracker uses only its script and `/a/event`.
- `tests/docs-analytics-test.sh:32` pins the forward's text but tries no encoded path.

**Local check:** run the nginx template in front of a dummy upstream that logs the raw path. Request `/a/%252e%252e/marker`. Then read how the analytics app parses paths.

**Owner check:** list the analytics routes outside `/a/` and say whether the app or only an outer proxy guards each.

**Likely fix:** forward only the exact paths the tracker needs.

## 6. nginx vouches for a CF-Connecting-IP header from whoever sent it

Fingerprint: `docs-site/nginx:cf-connecting-ip-vouched-from-any-peer` (carried)

**Boundary:** a visitor who can bypass Cloudflare, against the addresses the counter trusts.

**Open question:** Can anything other than the Cloudflare tunnel, such as an internet host or another machine on the network, open a connection to the Kamal proxy on ezio's ports 80 or 443?

**Trace**
1. `docs-site/nginx/default.conf:14` accepts the request from any peer.
2. `docs-site/nginx/default.conf:19` copies the request's own `CF-Connecting-IP`.
3. `docs-site/nginx/default.conf:21` adds the secret that makes the counter believe it.

**Also checked**
- `docs-site/config/deploy.yml:14` has the Kamal proxy terminate TLS itself.
- `docs-site/README.md:62` says traffic arrives by tunnel; no rule in the repo enforces that.
- `docs-site/README.md:84` names an untrusted visitor address as the thing to avoid.

**If the answer is yes,** a visitor can choose the address and country the counter records.

**Local check:** run the template with a dummy secret in front of a dummy upstream, send one request with a made-up `CF-Connecting-IP`, and see whether both arrive together.

**Owner check:** read ezio's firewall rules and the proxy's published ports.

**Likely fix:** close the direct ports, or have the proxy drop the header unless the tunnel sent it.
