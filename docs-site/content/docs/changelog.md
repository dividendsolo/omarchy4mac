---
title: "Changelog"
description: "Every change to omarchy4mac, newest first, from the install script to the theme pipeline."
---

_This page is generated from [CHANGELOG.md](https://github.com/dividendsolo/omarchy4mac/blob/main/CHANGELOG.md), which is built from the fragments in `changes/`. Add a `changes/<card>.md` fragment, then run `npm run sync-content` on main._

Newest first. Until 2026-11-11 this repo was exported from a private
dotfiles repo; entries before that date are those exports. Since then this
repo is the only source: every change lands here by pull request, and the
maintainer's Mac runs from a clone of it, the same as yours.

## 2026-12-23

- The wallpaper now follows the theme when macOS blocks the Automation
  permission for System Events. An automatic light or dark switch changed the
  theme but kept the old wallpaper, because the wallpaper was read and set
  through System Events. It now goes through macOS's own wallpaper call, which
  needs no permission, and a wallpaper macOS refuses is reported instead of
  hidden.

## 2026-12-22

- Every command the desktop starts now finds Homebrew's tools. A script that
  Hammerspoon, a launchd job or a menu key starts inherited macOS's own `PATH`,
  which carries no Homebrew folder, so the theme's rasteriser could come up
  missing and draw none of the launcher's icons, and a bare `aerospace` call
  could not be found at all. `lib/omarchy4mac-env.sh` now sets the path for
  every script in `bin/`, and every command `hammerspoon/init.lua` starts goes
  through the one wrapper that exports both Homebrew prefixes
  (`tests/homebrew-prefix-test.sh`).

## 2026-12-21

- With both external monitors plugged in, workspace 3 (Claude, VS Code,
  Cursor and the other AI and code apps) now shares a monitor with workspace 1
  instead of workspace 2. The terminals on 2 and the code apps on 3 are on
  screen side by side. Unplugging a monitor still leaves every workspace on a
  display that is present.
- The stand-up reminder in the bar switches between stand and sit every hour
  instead of every 30 minutes, and keeps its place when the timer restarts.

## 2026-12-18

- Tab now completes the arguments of the `omarchy-*` commands and `theme`:
  `omarchy-network` offers `wifi`, `ethernet`, `bluetooth` and then `on`,
  `off`, `omarchy-gestures` offers `on`, `off`, `status`, and `theme` offers
  the installed theme names. `zsh/omarchy.zsh` registers the completion, loads
  zsh's completion system when it is not loaded yet, and a command with no
  argument completes nothing (`tests/completion-test.sh`).

- The local model list now carries the five models measured on a 36 GB Mac:
  `qwen3.8:27b` (general work, 19 GB), `qwen3-coder:30b` (coding, the fastest
  at 80-91 tokens a second, 18 GB), `gpt-oss:20b` (an all-rounder for 16 GB
  Macs, 13 GB), `gemma4:12b` (7.7 GB) and `qwen3:8b` (the model for 8 GB Macs,
  5.2 GB). `qwen2.5-coder`, `qwen3:4b`, `gemma3`, `llama3.3` and
  `deepseek-r1:8b` leave the list: `qwen3:4b` and the small reasoning model
  spent their whole answer budget reasoning on long prompts without an answer
  (`omarchy/local-models.tsv`).

- `Menu › Remove` gains a `1Password` row that takes the app and its local data
  off the Mac, the way Omarchy 4.6.1 does. `bin/omarchy-remove-1password`
  prints every path it deletes and asks first, then removes the group
  container, containers, application support, cache, preferences plist and the
  CLI's config, where the port used to offer an uninstall alone and leave the
  rest on disk. A 1Password from 1password.com or the App Store, which Homebrew
  does not hold, goes too, and a path the helper cannot delete is named as left
  and fails the run instead of a "gone" line. A Mac without the app shows the
  row dimmed, `Not installed`, and the row does nothing
  (`tests/remove-1password-test.sh`).

- The top row starts on the media keys, as Omarchy 4.6 does, and one command
  puts the function keys back. `omarchy-device keyboard toprow fnkeys` writes
  the Mac's own keyboard default and applies it without a logout; `media`
  returns the brightness and volume keys, and a bare `keyboard toprow` prints
  which one is in force now. Setup > Input lists both rows with a mark on the
  active one, and still opens the macOS Keyboard settings
  (`bin/omarchy-device`, `tests/device-test.sh`).

- The ⌘⌥Space launcher draws an icon on every row, in the colours of the
  current theme: the icon of the set in use, or the app's own icon when the
  set has no template for it. `bin/omarchy-icons` ports Omarchy 4.6.1's sets,
  Original, Papercraft and Arcade, and the palette roles they are drawn with,
  fills each set's `{{ icon_... }}` templates from the theme's `colors.toml`,
  and caches the PNG per theme and set, so a theme switch shows on the next
  open with no Hammerspoon reload and no network. Appearance › Icons picks the
  set and keeps the pick; a new app's own icon is used until the set gains a
  template for it (`tests/icons-test.sh`). `install.sh` and
  `omarchy4mac-update` fetch the sets, and `librsvg` is in the Brewfile.

- The bar shows a cloud drive app's own icon while the app runs, and the icon
  goes away when the app quits: Proton Drive, Google Drive, Dropbox and
  OneDrive each get an item, drawn only while `lsappinfo` lists the app and a
  click opens it. OneDrive counts as running in its standalone build or its Mac
  App Store build (`com.microsoft.OneDrive-mac`). The macOS menu bar, which used
  to carry those icons, is
  hidden under the bar (`sketchybar/plugins/drives.sh`,
  `tests/sketchybar-test.sh`).

- Update carries a Password row, as Omarchy 4.6's Update > Password does. The
  row sits between macOS and Themes and opens the Mac's Touch ID & Password
  pane, which changes the signed-in account's login password and keeps the
  FileVault disk password in step. The row runs one `open` and never types,
  reads or stores a password (`tests/menu-test.sh`).
- The bar's battery shows its health beside the charge: `100% · 98%`, read from
  the Mac's own battery report (`AppleRawMaxCapacity` over `DesignCapacity`,
  rounded). Omarchy 4.6's power panel reports the same two numbers. The
  notched built-in has no room for the extra text, so its copy of the item
  keeps the charge alone, as the agent limits already do. A report with no
  health value draws the charge alone, a Mac with no battery still hides the
  item, and a click still opens the battery pane (`tests/battery-test.sh`).

- The ⌥L layout key follows Omarchy 4.6: one press goes tiles, then floating,
  then accordion, and ⌘⌥L walks that ring backwards. Omarchy 4.6 swapped those
  two layouts in `bin/omarchy-hyprland-workspace-layout-toggle`, and the port
  still held 4.5's tiles, accordion, floating
  (`tests/workspace-layout-test.sh`).
- Rerunning `install.sh` no longer changes a setting you chose, and no longer
  opens a window. The installer sets Hex's dictation shortcut, the Dock and
  menu-bar defaults and the Chromium scrollbar preference on a first install
  only; a Mac where an install has finished keeps what it has, and a first
  install that stopped early sets them on the next run. A running Hammerspoon
  reloads its config instead of being opened, and the Accessibility step is
  skipped while Hammerspoon's switch is still on
  (`tests/install-rerun-test.sh`).
- The ⌘⌥Space launcher lists every installed app again on a Mac whose app
  folder holds a bundle with a broken `Info.plist`, such as a Steam shortcut.
  `bin/omarchy-apps` skips a bundle whose plist does not parse, for any parse
  error, instead of stopping before it prints a row
  (`tests/apps-test.sh`).

## 2026-12-17

- The middle items of the bar (clock, theme name, the awake dot) no longer jump
  to the middle of a laptop screen after a restart, where the notch covers
  them. A restart could read the display list before the built-in panel
  reported in, and the bar then cached that miss for ten minutes and treated
  the laptop screen as an external one. The built-in is now looked for among
  every connected display, not only the active ones; a reading that still
  cannot see it is retried and then leaves the items where they are
  (`sketchybar/plugins/displays.sh`, `tests/displays-test.sh`).
- The docs site counts its own visits. The tracker loads from the site's own
  address, `/_a/script.js`, instead of `analytics.dividendsolo.com`, and nginx
  forwards `/_a/` and `/a/` to the counter container over the internal Kamal
  network with the visitor's address, the visitor's country and the shared
  secret, and with the visitor's cookie and authorization dropped
  (`docs-site/nginx/default.conf`, `docs-site/.kamal/secrets`,
  `tests/docs-analytics-test.sh`).
- Installed before December 7? Run the install command once to turn on daily
  updates. `omarchy4mac-update` and its `com.omarchy-mac.update` launchd agent
  (omarchy4mac#214, omarchy4mac#215) arrived on December 7 and only
  `install.sh` loads the agent, so an install from before that date never
  fetches new code:
  `curl -fsSL https://raw.githubusercontent.com/dividendsolo/omarchy4mac/main/install.sh | bash`.

## 2026-12-14

- Windows no longer flash back and forth after an upgrade from an older
  install. A Mac that still held an older launch agent for AeroSpace (or the
  theme listener) under another name ran two copies at once, and two window
  managers kept undoing each other's layout. The installer and the daily
  update now remove any other launch agent that starts the same program as
  one of ours, and leave every other agent alone
  (`tests/legacy-agents-test.sh`).

## 2026-12-13

- The bar shows the app icon of a connected VPN (ProtonVPN or any other) and,
  as a separate icon, Tailscale's while Tailscale is connected. A
  disconnected one disappears from the bar within 10 seconds, so there is no
  dim or bright state to read; a click opens the app. `sketchybar/plugins/vpn.sh`
  reads `scutil --nc list`, and `tests/vpn-test.sh` covers each case.

## 2026-12-09

- The docs site has one page that owns the Mac question:
  [Omarchy on a Mac](https://omarchy4mac.dividendsolo.com/docs/omarchy-on-mac)
  puts every route side by side — omarchy4mac, Hyprspace, HyprMac, Try
  Omarchy, Omarchy's own installer on Apple silicon and on Intel, the Codeberg
  `omarchy-mac`, and Hyprland in a virtual machine — with what each route keeps,
  what it wipes, which Macs it runs on, the SIP answer and its install command.
  A search for "omarchy on a Mac" now lands on a page that names the port, and
  `/docs` and `/docs/install` link it (omarchy4mac#219).

## 2026-12-08

- Every page of the docs site names its own address as its canonical URL, so
  Google reads `/docs` as a page of its own instead of a duplicate of the home
  page, and the rest of the pages keep the address they were indexed under
  (omarchy4mac#217).

## 2026-12-07

- `install.sh` loads a fourth launchd agent, `com.omarchy-mac.update`, that runs
  `omarchy4mac-update` at 04:00 every day and once when the agent loads, so a
  merge to `main` reaches the Mac within a day with nothing to run by hand. The
  agent has no `KeepAlive`: a run that refuses (uncommitted changes, another
  branch, commits `origin/main` does not have) writes its reason to
  `~/Library/Logs/omarchy4mac-update.log` and waits for the next day instead of
  retrying. `uninstall.sh` unloads and deletes the agent, `--purge` deletes its
  log, and `launchctl bootout gui/$(id -u)/com.omarchy-mac.update` turns the
  daily run off. `tests/install-services-test.sh` holds the plist, the install
  load and the uninstall unload, and fails when a plist's label is missing from
  the uninstall loop (omarchy4mac#206).
- `tools/scrub-history/scrub-history` takes one identity domain out of a
  repo's whole history. An author, committer or annotated-tag tagger whose
  name or email is at the domain takes the new name and email together, so no
  old name stays next to the new address, and the `Co-authored-by:` trailers
  that a mailmap never reads take them too. It then fails unless
  every ref keeps its commits, trees, subjects and dates and no address at
  the domain is left. It prints no address it finds, and it force-pushes the branch
  heads and the tags only with `--push`; every other clone of that repo then
  needs `git fetch && git reset --hard origin/<branch>`. `tests/scrub-history-test.sh`
  holds the name field, the trailer, a second branch, an annotated tag and a
  bare origin (omarchy4mac#175).
- `⌘⇧⌃⌥C` records the screen, the Omarchy 4.6 way: the first press starts a
  recording with no microphone track, the same keys stop it, and the movie
  lands in `~/Pictures`. `bin/omarchy-screen-record` is the whole toggle: it
  starts `screencapture -v -x` with a fifo for its stdin, keeps the pid and the
  path in `~/.local/state/omarchy/screen-record`, and on the second press types
  a character into that stdin, the tool's own stop, then waits up to five
  seconds for the movie to close before it says where it was saved. The fifo
  stays open while it records, since `screencapture -v` quits at once on an
  empty stdin, which is what Hammerspoon gives it. `-v` is the recording and `-x` the
  quiet start; only `-g` and `-G` add an audio track, and neither is passed. A
  state file left by a recording that died is ignored, so the key still starts
  one, and a `screencapture` that refuses (no Screen Recording permission) shows
  its own reason instead of claiming a recording. Hammerspoon holds the key, so
  each press shows a notification: where the movie records, where it was saved,
  or why `screencapture` refused. `tests/record-test.sh` holds
  the flags, the pictures folder, the stop, the stale pid and the refusal
  against a stubbed `screencapture` (omarchy4mac#190).
- `omarchy4mac-update` brings a clone up to date with `main`, and it is the
  only thing that command does. It stops, changing nothing, when the checkout
  has uncommitted changes, is on a branch other than `main`, or has commits
  `origin/main` does not have; otherwise it runs `git fetch origin` and
  `git pull --ff-only` and says "already up to date" when there is nothing
  new. When the pull brings something it links every `bin/` script into
  `~/.local/bin`, rebuilds `theme-appearance-listener` or
  `omarchy-video-wallpaper` when the pull changed its `.swift` source or its
  binary is missing, runs `theme --sync`, and reloads the launchd agents, then
  prints the old and new commit and the count. `install.sh` runs the same
  steps through `lib/omarchy4mac-steps.sh` rather than a second copy
  (omarchy4mac#205).
- The agents panel can start a local model, so no hosted agent is needed to work
  from the panel. `bin/omarchy-ollama` holds the models this port offers
  (`omarchy/local-models.tsv`) and prints only the ones whose download plus two
  gigabytes of headroom fits the Mac's memory, largest first, the largest
  marked `recommended`. The panel's rows carry them after the installed agents,
  and picking one runs `brew install ollama`, starts `ollama serve` and waits
  until it answers, then runs `ollama pull <model>` and writes the model as the
  default agent, so ⌘⇧⌃A opens it. ⌘⇧⌃A starts the server again after a reboot
  before it runs the model, and a server that already answers is used, never a
  second one.
  The server stays on this Mac by default; `omarchy-ollama --serve --share`
  binds it to the tailnet address from `tailscale ip -4` instead, so a second
  machine on the tailnet can reach it (omarchy4mac#178).
- `Setup › Git` signs in to GitHub. It opens GitHub's new-token page with the
  scopes this desktop needs already filled (`repo`, `workflow`, `write:packages`,
  `read:org`), names the Mac in the token's description, and runs `gh auth login`
  in a Ghostty window, installing the GitHub CLI first when Homebrew has not put
  it here. The row dims and reads "✓ signed in" once `gh auth token` finds a stored token,
  and after the token is pasted, `gh auth setup-git` teaches git to ask `gh` for
  it (omarchy4mac#184).
- `⌥↩` opens a terminal in the folder Finder is showing. `bin/omarchy-terminal`
  reads the front app's bundle id with the window's pid in one AeroSpace call,
  so when Finder is front it asks Finder for the front window's folder and
  Ghostty opens there; asking Finder is the only `osascript` read, and the
  first press raises macOS's Automation prompt for AeroSpace, once. A focused
  terminal keeps its own shell's folder, an app with no shell of its own still
  lands in your home folder, and a Finder window whose folder is gone — or no
  Finder window at all — lands there too. `tests/terminal-test.sh` holds both
  paths (omarchy4mac#188).
- A display that comes or goes now settles the workspaces before you touch a
  key. Hammerspoon's screen watcher runs `bin/omarchy-settle-displays` two
  seconds after the change, and it re-reads `aerospace list-monitors` until
  the set stops changing. AeroSpace re-reads its displays inside a command,
  so that read is what puts each workspace on its home monitor from
  `[workspace-to-monitor-force-assignment]` in `aerospace/aerospace.toml`, or
  on the first present fallback in that list, and what brings it back when
  the display returns. `move-workspace-to-monitor` cannot do it: AeroSpace
  refuses that command for a workspace with a force assignment. The same
  watcher still reapplies the background. The script puts both Homebrew
  folders on its PATH, since Hammerspoon starts it with launchd's PATH
  (omarchy4mac#187).
- Notifications stay quiet while a window is fullscreen, the Omarchy 4.6 way.
  Every two seconds Hammerspoon asks AeroSpace whether a visible workspace holds
  a fullscreen window. On the way in it runs the user shortcut "Get Current
  Focus"; when no Focus is on, it runs "Turn On Do Not Disturb" and records
  that it did so in `~/.local/state/omarchy4mac/fullscreen-focus`. On the way
  out it runs "Turn Off Do Not Disturb" only when that record is there, so a
  Focus you set by hand is never changed. The Shortcuts app does the Focus read,
  so it needs no Full Disk Access. Make the three shortcuts once, each a single
  action: Get Current Focus, Set Focus to turn Do Not Disturb on until turned
  off, and Set Focus to turn Do Not Disturb off (omarchy4mac#186).
- Install > AI and Install > Service carry the Omarchy 4.6 apps. Antigravity
  opens the new Install > AI section, and Notion and WeChat join Install >
  Service beside Microsoft and Slack. Each row installs its Homebrew cask
  (`antigravity`, `notion`, `wechat`) in a Ghostty window and opens the app
  when the install ends; when the app is already there, the row opens it
  instead, dimmed and marked "✓ installed". One helper draws every app row in
  that menu, so one more service app is one line (omarchy4mac#191).

- The bar's weather and update count come back when the network does. Both
  items now run again on SketchyBar's `wifi_change` event as well as on a wake
  or a display change, and each one draws itself again at the first fetch that
  works instead of waiting for its next tick: half an hour for the weather, six
  hours for the update count. `weather.sh` still hides the item when the fetch
  fails, and `updates.sh` now hides it when `brew outdated` cannot read and
  shows the count again once it can (omarchy4mac#192).
- A theme switch sets the new wallpaper on every screen before it drops the old
  one. `omarchy-bg-set` stopped the old video background, and played the new
  theme's intro, before the new picture reached the screens. The new picture
  goes on first now, so no screen shows a black frame while the switch lands
  (`omarchy4mac#182`).
- Theme intros now come from their own package. Omarchy 4.6 moved them out of
  the theme tree, so `theme --sync` reads `omacom/omarchy-themes-intros` at the
  commit in `OMARCHY_INTROS_COMMIT`. Gruvbox, Kanagawa, Lupine and Solitude had
  no intro until now, and a theme's own `backgrounds/intros/` still syncs for a
  pin that has them (`omarchy4mac#182`).

- Setup > Defaults > Editor makes one text editor open your `.txt`, `.md` and
  `.conf` files. It lists the editors installed on this Mac (BBEdit, Cursor,
  Nova, Sublime Text, TextEdit, Typora, Visual Studio Code and Zed) and marks
  the one macOS opens a text file with now; picking one writes the handler for
  all three types with `duti` and reads the choice back, so the menu never
  shows a copy. They live in `bin/omarchy-editor`; a bundle id from outside the
  list, an editor that is not installed and a read-back that disagrees all
  exit 1. `duti` joins the Brewfile (omarchy4mac#189).

- Setup has a Region section, the Omarchy 4.6 place for language, timezone and
  formats. It opens the Mac's Language & Region pane, sets the timezone from a
  list of every zone on the system, and sets the measurement units, the first
  day of the week and the short date format. macOS asks for the admin password
  to change the clock, and the picker does the same; the other three are plain
  `defaults` writes. They live in `bin/omarchy-region`, where a bare word
  prints what macOS has now (`omarchy-region measurement`, `weekday`, `date`,
  `timezone`), so the menu row and its checkmark always show the truth
  (omarchy4mac#185).
- The terminal can read and change the network, and check the hardware, the
  Omarchy 4.6 way. `bin/omarchy-network` prints Wi-Fi, Ethernet and Bluetooth
  state, one line each, and `omarchy-network wifi|ethernet|bluetooth on|off`
  changes one and prints the result. `bin/omarchy-rollcall` prints one line per
  subsystem (Wi-Fi, Ethernet, Bluetooth, audio, display, camera), marks each
  line `ok`, `skip` or `fail`, and exits 1 when a line fails. Wi-Fi and Ethernet
  come from `networksetup`, Bluetooth from `blueutil` (now in the Brewfile), and
  the rest from `system_profiler` (omarchy4mac#183).

- `⌘⌃X` opens the agents panel, the Omarchy 4.6 way to pick an agent. It lists
  every agent installed on this Mac with its current usage, and picking one
  opens that agent in a Ghostty window. The rows come from `bin/omarchy-agents`,
  which reads `bin/omarchy-agent-usage` for Claude, Codex and Grok, says "not
  signed in" when a provider has no login, and "no limits seen" when there is
  nothing to show. The list is built off the Hammerspoon main thread, so three
  network reads never freeze the chooser, and the chooser draws in the theme's
  own palette: `themeColors()` reads `~/.config/sketchybar/colors.sh`, and every
  chooser now uses it in place of a hard-coded Tokyo Night table. `bin/omarchy-agent`
  takes the agent to open, checked against `omarchy-default-agent --list`
  (omarchy4mac#177).
- The apps launcher (⌘⌥Space) lists every app installed on the Mac, each row
  with its version, instead of the thirty names typed into `init.lua`. It reads
  `/Applications`, `/System/Applications`, `~/Applications` and the Homebrew
  Caskrooms: `bin/omarchy-apps` walks every `.app` bundle (in a Caskroom only
  the app a cask keeps at `<token>/<version>/`, never an SDK's own tree), reads
  its `Contents/Info.plist` (text or binary) and prints the name, the version
  and the bundle's path, and Hammerspoon builds the chooser from that list
  (omarchy4mac#179). Rows are drawn in the theme's accent and foreground,
  read from the palette `theme` generates, so the launcher follows a theme
  switch, and a row opens its app by path, so an app installed today is in the
  launcher the moment its bundle lands. The web app windows, Ghostty + nvim,
  Lazygit, Finder and the Bluetooth pane stay in the list under their own rows:
  they are not app bundles, so no scan can find them.

- Omarchy 4.6's background loops. Eight themes ship a quiet moving version of
  their still in `omacom/omarchy-themes-loops`: Catppuccin, Catppuccin Latte,
  Hackerman, Lumon, Ristretto, Rosé Pine, Vantablack and White. `theme --sync`
  now brings each loop in as `~/Pictures/Wallpapers/loops/<theme>_<stem>.mp4`,
  beside the still of the same name, and `omarchy-bg-set` plays it where the
  still would be, under any intro. The Animations > Theme Intros switch and
  macOS Reduce Motion stop a loop the same way they stop an intro, because a
  loop costs far more power than a still. For that reason `omarchy-bg-set
  --power` reads `pmset -g batt`: on battery the loop stops and the still is
  set, and plugging back in resumes the loop, both within one poll of the
  `com.omarchy-mac.background-power` agent ten seconds apart. A sync that
  cannot reach the loops repo keeps the stills and says so (omarchy4mac#181).

- Trackpad swipes move between AeroSpace's workspaces, the way they do on
  Omarchy. Three fingers left and right go to the previous and next workspace,
  three fingers up opens the Quake console, three down opens the control menu,
  four fingers left and right carry the focused window, and four fingers down
  goes full screen. macOS keeps those swipes for Mission Control and Spaces,
  so `omarchy-gestures on` keeps the Mac's trackpad values and takes the
  swipes off macOS, and `omarchy-gestures off` puts them back
  (omarchy4mac#180).

## 2026-12-04

- The README now names what the project wants from someone it helped: a star,
  an open issue, or one person told. A first install has ended with the star
  line since 2026-11-26 and an update run stays silent, but a reader who never
  runs the script lands on the README, and it asked for nothing
  (omarchy4mac#173).

## 2026-12-01

- A merge to `main` puts the docs site live by itself. The site is the Kamal
  app `omarchy4mac-docs` on ezio: a static export in an nginx image, behind the
  Cloudflare tunnel. It moved there from the Vercel team, which is paused for
  passing its plan's limits (agent-stack#552) and had answered `402` since
  2026-11-24. ezio's pull-deploy now carries the app (agent-stack#560), so a
  merge deploys it with no hand step. Before that, a docs change went live
  only when someone deployed it by hand, which is how the Tokyo Night pictures
  merged and stayed off the site.

- The repo's CI asks GitHub for one macOS runner per run, not two. The `docs`
  job moved to `ubuntu-latest`: the docs site is a Node project whose deployable
  artifact is built on Linux already (its image builds it on
  `node:24-bookworm-slim`, which is what serves the site), so none of its four
  steps needs a Mac. GitHub's hosted macOS pool starves jobs: a job that gets no
  runner in fifteen minutes is cancelled, GitHub concludes the whole run a
  failure, and no step of it ever runs, so a commit whose checks all pass gets
  filed as a bug (`main` at ce54eb05, twice that day). One macOS job per run
  is half the chances of that. `tests/ci-test.sh` holds the shape.

## 2026-11-26

- `install.sh` asks for a star at the end of a fresh install. The closing lines
  are the last thing an installer reads, and nothing there asked for one. A
  fresh install now ends with "If it saved you an afternoon, a star helps:
  https://github.com/dividendsolo/omarchy4mac". An update run and a dry run do
  not show it, and it is never a prompt or a pause.

## 2026-11-25

- The docs site has five more pages, one per search the repo answers: a tiling
  window manager on a Mac, the AeroSpace config, the SketchyBar config,
  Hyprland on a Mac, and ricing a Mac. Each page answers its own search from
  the config this repo installs, carries the search in its title and H1, and is
  linked from `/docs` and the README, so the sitemap carries them too.
  `docs/keyword-volumes.md` records what the keyword data and the Search
  Console say, and the one rule the five were picked by: no volume source
  reachable from the build machine can order those searches by volume.
- The screenshots on the docs site load again. The static export pointed every
  picture at Next's image route, which nginx does not serve, so each page showed
  the alt text in place of the picture. The pictures are now served as the files
  themselves, and `check-seo` fails the build when a page shows an image that
  the export does not hold.
- `install.sh` asks for Accessibility before it starts AeroSpace or
  Hammerspoon. On a first run the launchd agent started AeroSpace and the
  script opened Hammerspoon while neither had the permission, so macOS raised
  its own "would like to control this computer" dialog for each app, and the
  dialog stayed on screen after the switches were on and the apps restarted.
  The permission step now comes first and starts Hammerspoon itself; AeroSpace
  starts with the agent right after it. The step also says to add an app with
  + from /Applications, because macOS lists an app only after it has run once.
- The docs site serves `/SKILL.md`: the page an AI agent reads before it
  touches a Mac for this repo. It says what omarchy4mac is, that it costs
  nothing, how to look before it changes a Mac, and every command with what it
  does. `/llms.txt` links it, and every markdown file the site serves now
  answers `text/markdown` instead of arriving as a download, so an agent gets
  the file itself.
- The install waits for AeroSpace and Hammerspoon before it prints Done. It ends
  both with a signal (the `killall` the first run already needed) and waits until
  each is gone, then starts them again and waits until AeroSpace answers
  `aerospace list-workspaces --focused` and Hammerspoon answers `hs`. Before, the
  install could print Done with Hammerspoon not running: `hs` then hangs with no
  output instead of answering, and ⌥T and Hammerspoon's own keys did nothing
  until it was started again.
- `uninstall.sh` ends AeroSpace and Hammerspoon with a signal too, and waits
  until Hammerspoon is gone before it touches any config file. Hammerspoon
  watches the Ghostty config, so a reload could run while the uninstall was
  working. Hammerspoon also no longer reloads Ghostty with a synthetic ⌘⇧,
  keystroke: that was the only place the desktop asked macOS for the
  Accessibility (Events) permission, and macOS asks for that one with a dialog.
- First install no longer stops when the System Events prompt is denied.
  `bin/theme` reads the current wallpaper with `osascript`, and under
  `set -euo pipefail` a denied or timed-out read failed the whole switch, so
  the install ended right after the sketchybar step and never reached the
  Accessibility step. A failed read now prints a warning that names the
  System Events permission, keeps the current wallpaper, and the install
  carries on to "Done".
- A second `install.sh` run no longer stops at "Linking config". The `link()`
  helper returned the status of the already-linked note, so a rerun exited 1
  the moment it found a link already in place; the install says "Rerun this
  script to update", so every update run failed. `link()` now returns success
  when the link is already there.
- The docs pages now answer, in their first sentence, the five questions a Mac
  user asks an AI, and `docs/ai-answers.md` records what ChatGPT, Perplexity
  and Claude name for each one. On 2026-11-25 all of them named Omarchy itself
  or AeroSpace, and none named omarchy4mac, so the docs home, Install and
  "What you get" open on the answer instead of on a feature list: the home page
  says omarchy4mac is Omarchy 4 for macOS and the Hyprland look without Linux,
  Install says omarchy4mac puts Omarchy 4's desktop on a Mac with no Linux and
  no dual boot,
  and "What you get" opens on AeroSpace. Each page's `/llms.txt` line carries
  the same answer.

## 2026-11-24

- VLC opens tiled on workspace 5 instead of floating, so ⌥F fills the
  screen below the bar the way it does on Omarchy. A floating window could not
  go full screen, and macOS full screen drew the video under the bar.
- The number keys go to the workspace with that number again. ⌥1 opens
  workspace 1 on whatever monitor holds it, ⌘⇧1 moves the window to workspace
  1 and follows it, and ⌘⇧⌥1 moves it without following. Since 2026-11-11 the
  keys counted the workspaces of the focused monitor instead, so on a second
  monitor ⌥1 opened workspace 2 and on the laptop it opened workspace 4,
  which never matched the numbers on the bar. `omarchy-workspace` is gone.
- `uninstall.sh` left SketchyBar up over the menu bar when `brew` was not on
  the shell's PATH, which is how a fresh Mac starts after Homebrew's own
  installer. It now finds Homebrew in `/opt/homebrew` or `/usr/local` the way
  `install.sh` does, stops SketchyBar and borders, and ends either one that
  is still running after the stop. `--remove-packages` finds it the same way.
- First install: the "Starting services" step no longer prints "Can't
  connect to AeroSpace server". AeroSpace runs there before it has its
  Accessibility permission, so it cannot answer yet. The install now reloads
  the AeroSpace config only when AeroSpace answers, and AeroSpace reads the
  config when the Accessibility step restarts it.

## 2026-11-23

- Intel Macs: Homebrew lives in `/usr/local` there, not `/opt/homebrew`, and
  the port called several tools by their Apple Silicon path alone. On an
  Intel Mac the bar did not follow workspace changes, and the full screen
  key, the System menu key and several menu items did nothing. Every call now
  uses the command name, and AeroSpace, Hammerspoon, SketchyBar and the
  scripts search both Homebrew folders. `install.sh` also finds a Homebrew it
  just installed on an Intel Mac. Not yet run on a real Intel Mac.

## 2026-11-17

- omarchy4mac tracks Omarchy **4.5.0**. `OMARCHY_VERSION` says 4.5.0 and
  `OMARCHY_COMMIT` holds the commit the v4.5.0 tag points at, `ac2690cd`.
  `theme --sync` installs all 23 themes of that release: 4.5 renames
  `osaka-jade` to `jade-horse` and adds `starship`, and every theme still
  carries a `colors.toml` plus Omarchy's five templates, so the sync needs no
  change.
- The parity page is re-scored against v4.5.0: **75%**, 29 matched, 5 partial,
  8 not portable, out of 42 scored. The page said 73% of v4.0.6, counted from
  a table that had grown to 42 rows across the 4.5 work while the number
  stayed at 25 matched, 4 partial, 8 not portable out of 37. The score now
  says 23 themes, not 22, because 4.5 ships a renamed theme and a new one.
  `tests/parity-test.sh` counts the table itself and fails when the page, the
  README or `OMARCHY_VERSION` disagree with it.
- No comments anywhere in the repository, and CI fails on a new one (#99).
  `bin/no-comments` is the shared checker (a copy of agent-stack's
  `tools/no-comments/`, carried by the repo and run in the check job of
  `ci.yml`, from `tests/no-comments-test.sh`, and by hand). That test also runs
  the checker's own tests, so a comment the checker itself misses fails the
  suite. Knowledge the comments carried lives in `CONTEXT.md` now; the
  why-history lives in the commits. Three scripts printed their own header
  comment for `--help` (`theme`, `omarchy-appearance`, `uninstall.sh`), so each
  prints the same text from a `usage()` function, and the tests that sliced a
  block of `hammerspoon/init.lua` between two comment markers slice a named
  function instead (`consoleFrame`, `toggleConsole`, `bindDictation`).

## 2026-11-13

- Every GitHub Action these workflows use is pinned to a commit, and CI now
  fails a job that uses one it does not cover. A tag is a mutable pointer:
  `actions/checkout@v5` runs whatever that tag points to on the next run, with
  the whole job's token. The week of 2026-11-13, attackers took over more than
  4,800 GitHub accounts and planted a CI-key stealer in at least 1,806
  repositories. `.github/workflows/actions.lock` records the commit behind each
  `uses:`, and a `gh actions-lock --verify` step in `ci.yml`, right after the
  `actions/checkout` step so the lockfile is on the runner before the check
  runs, fails the job when a workflow uses an action the lockfile does not
  cover. The two `@v5` and `@v4` refs in `ci.yml` now read `@v5.1.0` and
  `@v4.4.0`, the tags those refs resolved to (#77).
- The README and the docs home open on the real thing now: a Tokyo Night
  desktop, the rocket-launch wallpaper behind Omarchy's bar, and a second
  picture with a Ghostty terminal open in tokyo-night, tmux on the left and
  Claude Code on the right. The copy says the script *themes* the terminal,
  the editor, the bar and the wallpaper, and `tests/docs-words-test.sh` fails
  when the old word comes back (#78).

## 2026-11-12

- The README is one screen now, and the reading lives on a docs site:
  **https://omarchy4mac.dividendsolo.com** has the install steps, every
  keybinding, the theme pipeline, uninstall, troubleshooting, the changelog and
  the parity score. The keybinding tables left the README, so
  `tests/readme-test.sh` reads `docs-site/content/docs/keybindings.md` now, and
  two new tests keep the links working (`tests/docs-links-test.sh`, every link
  answers 200 or resolves) and the page in step with the files here
  (`tests/docs-content-test.sh`). The parity table and the manual install steps
  moved out of the README with it, so `tests/dictation-test.sh`,
  `tests/keys-test.sh` and `tests/pins-test.sh` read those rows on the pages
  that hold them now. The site has no front page of its own: `/` opens the
  docs, and the first page starts with the desktop screenshot.
- A theme switch sets the wallpaper again after a `git pull`. `theme` and
  ⌘⌃P call `omarchy-bg-set`, and they looked for it next to the link in
  `~/.local/bin`. That helper came on 2026-11-11, and a pull adds no link for
  it, so every switch skipped the wallpaper until `install.sh` ran again. Both
  now follow their own link into the clone and run the helper from there.
- `theme` switches in about a second again. It gave every Hermes profile the
  new skin with one `hermes skin use` per profile, and each one starts Python:
  with 55 profiles that was 24 of 25 seconds. One script now writes the skin
  line in every profile's config at once; open Hermes sessions still follow,
  because Hermes watches its config.
- `theme random` no longer lands on a theme you just saw. It skips the last
  three themes while the mode has others left, and it picks only after it
  takes the lock, so a second press during a switch no longer announces the
  theme that is being applied.
- Nothing on the bar runs under a MacBook's notch any more (#70). On the
  built-in screen the agents limits show the percentages only
  (`Claude 14% · 97%`); the external screens keep the meters and reset
  times. The theme name and the Bluetooth icon now show on the external
  screens only, and the focused app's name stops at 20 characters and
  scrolls, like the music title. `tests/notch-test.sh` lays the bar out on a
  notched screen and fails when an item reaches the notch.
- Unplugging the monitors no longer shows an old theme's wallpaper on the
  laptop screen. macOS keeps a wallpaper for every arrangement of screens and
  shows that one when the screens change, so the laptop alone kept the picture
  from the last time it was alone. Hammerspoon now sets the current background
  (or a video background's still frame) again two seconds after the screens
  change (#69). The fix starts with the next theme switch or ⌘⌃W, which
  records the current background.
- SketchyBar's items take clicks again. The install hides the macOS menu bar,
  which slides back down whenever the pointer reaches the top edge, and the
  bar was drawn above windows only (`topmost=window`), so the revealed menu
  bar covered it and took every click. The bar is now drawn above everything
  (`topmost=on`). The app menu titles are now under the bar; ⌘⇧/ still
  searches an app's menus. Thanks to **[@douglas](https://github.com/douglas)**
  (#68).

## 2026-11-11

- Video backgrounds, theme intros and a quiet screensaver exit (Omarchy 4.5).
  A background can be a video: it loops behind your windows, muted, and its
  still frame becomes the desktop picture, so the lock screen shows that
  frame. Set one with ⌘⌃P or `omarchy-bg-set <file>`. A theme's intro plays
  once when you switch to its background and when you log in;
  Appearance > Animations > Theme Intros (or macOS Reduce Motion) turns them
  off. `install.sh` builds the player, `omarchy-video-wallpaper`, with
  `swiftc`; rerun it after the pull. The key that ends the screensaver no
  longer shows in the corner.
- The theme pipeline catches up with Omarchy 4.5 (#36). Each theme
  reopens with the wallpaper it had when you left it; a remembered picture
  that is gone falls back to another of the theme's wallpapers, and ⌘⌃W
  cycles on from it. ⌘⌫ in the theme chooser deletes a theme after a
  confirmation (not the current one); `theme --remove <name>` does the same
  from a terminal, and `theme --sync` no longer brings a deleted theme back.
  Trigger > Toggle > Herdr Theme Sync (or `theme --herdr-sync on`) mirrors
  each theme switch over SSH to every enabled machine in `herdr machine
  list`; a machine takes it only when its own sync is on, and an Omarchy
  machine is reached the same way Omarchy does it. The log is
  `~/.local/state/omarchy4mac/theme-herdr.log`. Catppuccin now starts Neovim
  on `catppuccin-mocha`. Omarchy's font-size fix is for Foot; Ghostty keeps
  `font-size` apart from `font-family`, so nothing changes here.
- Omarchy 4.5's window fixes (#39). ⌥↩ opens the new Ghostty window in the
  folder of the focused terminal's shell, and in your home folder when the
  focused app is not a terminal (a browser's download helper no longer sends
  it to Downloads). ⌘⌃⇧arrow centres a floating window on the monitor it
  moves to, instead of keeping its offset from the old monitor's corner.
  Bitwarden and 1Password 7 float like 1Password 8, and the head of the float
  rules in `aerospace.toml` lists every app that floats. A floating workspace
  (⌥L) never takes a window a float rule floats, and ⌘⌥⇧` already cycles back
  through every window, floating ones too; tests now hold both. Rerun
  `install.sh` once after the pull: it links the two new scripts,
  `omarchy-terminal` and `omarchy-move-to-monitor`.
- Omarchy 4.5 bar polish (#37). The wheel over the workspaces moves to the
  workspace before (up) or after (down). Drag a widget 48 px or more below
  the bar and it leaves the bar, and stays off after a reload;
  `omarchy-bar-remove --reset` brings every removed widget back.
  Right-click the clock to show seconds; right-click again to hide them.
  The clock runs on the bar's own timer, so the repeated hour at the end of
  daylight saving leaves the log quiet (a test now runs it across
  2026-11-01). The tray drawer, tooltips, hover reveal and wallpaper sampling
  are not ported: SketchyBar has no tray, tooltips or wallpaper sampling.
- Brave and web app fixes from Omarchy 4.5. ⌘⇧↩ (and every web app key)
  opens Safari when the default browser named in macOS is no longer
  installed, instead of doing nothing. ⌥⇧L copies the address of the front
  browser tab, in any Brave profile and in web app windows, like Omarchy's
  Copy URL (the first use asks to let Hammerspoon read the browser). New
  `omarchy-chromium-setup`, run by `install.sh`: it copies the 1Password and
  Bitwarden native messaging hosts to every Chromium browser on the Mac, so
  their extensions connect to the desktop app, and turns on overlay
  scrollbars in those browsers (after their next start). Web notifications
  grouped by site are not ported: macOS groups notifications by app.
- Menu fixes from Omarchy 4.5. An installed item stays in the menu, dimmed
  and marked "✓ installed" (Install > Service > Slack), instead of looking
  like one more thing to install. Setup > Defaults > Agent installs a missing
  agent in a Ghostty window and makes it the default only when the install
  works (Claude Code and Codex with Homebrew, Grok and OpenClaw with npm,
  Hermes with its installer). Update > Config > Hammerspoon reloads only a
  whole init.lua, so a reload during a `git pull` keeps the running menu.
  Each menu level is tall enough to show all its rows. The same key (or the
  bar logo) a second time closes the menu, the ⌥K overlay, Apps and the theme
  chooser, and the ⌥K overlay starts no process.
- Install > Service > Slack (Omarchy 4.5). The menu item installs Slack
  with Homebrew in a Ghostty window and opens it when the install ends. When
  Slack is already there, the item just opens it.
- The agents in the bar follow Omarchy 4.5's agents panel: Claude, Codex and
  Grok each get an item, and every limit shows a meter, its percentage and
  when it resets (a time today, else the day). Codex reads its limits from
  `codex app-server` for a ChatGPT login in `~/.codex`, Grok from xAI's
  billing endpoint for the login in `~/.grok`. A provider you are not signed
  in to stays off the bar. The collector is now one script,
  `omarchy-agent-usage claude|codex|grok`; the bar runs it from the clone, so
  a `git pull` is enough. Omarchy's other 20 providers are not ported.
- Omarchy 4.5's changed hotkeys (#31). ⌘⇧Q opens Calculator. Activity stays
  on ⌥⇧T, and ⌘⌃T now opens the theme chooser. Network moves to ⌘⌃N, and
  ⌘⌃W now switches to the next background. ⌘⌥Space opens Apps, and the
  Omarchy menu moves to ⌘⇧Space (the key Apps had). Do Not Disturb moves
  from ⌘⌃, to ⌘⌃⌥,, and ⌥, opens the newest notification. New keys from
  4.5: ⌥Q quits like ⌥W, ⌘⌥L cycles the workspace layout the other way,
  ⌘⌃⌥C takes a region screenshot, ⌘⌃⌥E opens the world clock (the Clock
  app), and ⌘⌃⌥F hides or shows the bar (AeroSpace cannot drop the gaps at
  runtime, so they stay). ⌘A, ⌘C and ⌘V already select, copy and paste in
  every Mac app, terminals included, so 4.5's Super+A/C/V change needs
  nothing here; holding Right Option talks to Hex (below).
  The ⌥K overlay and the README tables list the new keys.
- Wallpaper file names can no longer run AppleScript (#50). `theme` and the
  ⌘⌃P wallpaper cycler hand the picture path to `osascript` as an argument
  instead of pasting it into the script, and `theme --sync` skips an
  upstream background whose file name has anything but letters, digits,
  dot, underscore or dash.
- Hex is the dictation app (Omarchy 4.5 ships Superwhisper). `install.sh`
  installs it from `anomalyco/tap` in place of FluidVoice and sets its
  shortcut: hold Right Option to dictate, let go to type the words. ⌥Space
  starts a dictation and the next ⌥Space ends it. Hex transcribes on the Mac,
  free and open source.
- Microsoft 365 as web apps (Omarchy 4.5). Install > Service > Microsoft
  lists Outlook, Word, Excel, PowerPoint, Teams and OneDrive, and the Apps
  launcher (⌘⌥Space) has an entry for each. Each opens in its own app window
  of your default browser (a tab in Safari or Firefox). Nothing installs:
  pick one and sign in.
- Window transparency and corners (Omarchy 4.5), in the menu under
  Appearance > Window Transparency and Appearance > Window Corners, or with
  `omarchy-appearance transparency opaque|transparent|glassy` and
  `omarchy-appearance corners theme|sharp|rounded`. Opaque makes the
  terminal and the bar solid, Transparent is the look you had, and Glassy
  frosts the terminal (Ghostty blur) and the bar. Other apps stay opaque, so
  only terminals are see-through, as in Omarchy. Sharp gives square window
  borders; Theme and Rounded keep the round ones. The choice is saved and
  comes back after a restart. Ghostty shows a new transparency after you quit
  and reopen it.
- The Quake console from Omarchy 4.5. ⌘` drops a Ghostty window onto the top
  half of the screen over a dimmed desktop, and the first time it starts your
  default agent. Press it again (or click away) and it tucks itself away with
  the session still running. ⌘⇧` is a second console. Window cycling moves
  from ⌘` and ⌘⇧` to ⌘⌥` and ⌘⌥⇧`.
- Security hardening from a review before adoption (#45). The theme chooser
  passes the theme name to `theme` as an argument, never as shell text.
  `theme` refuses a theme name outside letters, digits, `.`, `_` and `-`,
  and `theme --sync` skips upstream themes with such names. `theme --sync`
  now takes the omacom/omarchy commit written in the new `OMARCHY_COMMIT`
  file (v4.0.6) instead of the head of `quattro`: bump it together with
  `OMARCHY_VERSION` (set `OMARCHY_REF` to a branch or SHA to override once).
  `install.sh` builds ttfx at a fixed commit (`cargo install --rev`). The
  weather, sunset and weather notice fetch `https://wttr.in`.
- Each monitor has its own workspaces, like Omarchy 4.5. ⌥1–5 (and ⌘⇧1–5,
  ⌘⇧⌥1–5) work on the workspaces of the monitor you are on: ⌥1 is that
  monitor's first workspace, and the keys never jump to another monitor.
  ⌘ plus an arrow moves focus on to the next display at the edge of the
  screen, and ⌥⇥ goes to the next workspace on the same monitor (back and
  forth stays on ⌘⌃⇥). When you unplug a monitor, its workspaces come after
  the ones already on the screen they land on, so nothing is renumbered, and
  the other screen of a matched pair keeps its own workspaces.
- Omarchy 4.5's floating workspaces and dock keys. ⌥L cycles the focused
  workspace through tiles, accordion and floating, and the layout comes back
  after AeroSpace restarts. ⌥M minimizes the focused window to the Dock. Both
  are in the ⌥K overlay.
- Omarchy 4.5's Appearance menu replaces Style on ⌘⌥Space, right before
  Trigger: Theme, Background, Font, Menu Bar, Windows, Branding, Dock,
  Workspace Layout, Animations and Unlock, plus Light / Dark, Random Theme
  and Sync Themes. Each item opens the theme chooser, a config file, an
  AeroSpace layout command or the matching System Settings pane, and menu
  search finds them all. `tests/menu-test.sh` checks the branch.
- This repo is now the source. Changes land here by pull request, and the
  maintainer's own Mac runs from a clone of it with `install.sh`, so what you
  install is exactly what runs there. `git pull` (or rerunning `install.sh`)
  is the whole update.
- `tests/sunset-test.sh` checks the Friday sunset item.

## 2026-11-06

- A Friday sunset item in the top bar. On Fridays it shows today's sunset time (from wttr.in, for your IP location, read once a day), so you know when to stop working. It is orange, and it turns red in the last 30 minutes and after sunset. It is hidden on every other day, and when wttr.in cannot be reached.

## 2026-11-05

- The X hotkeys (cmd-shift-x, cmd-shift-alt-x) open x.com in a normal browser tab. The X web app is gone, because it caught every x.com link, the X developer console included, and showed only the home feed.

## 2026-11-03

- The X web app now opens on workspace 1 instead of the media workspace (5).

## 2026-11-02

- omarchy4mac now tracks Omarchy **4.0.6**, written in the new
  `OMARCHY_VERSION` file. 4.0.6 changes only Linux pieces (update
  migrations, the boot passphrase keyboard, lock before suspend, TUXEDO
  drivers), so the parity score stays at 72%. A weekly check now compares
  this file with the newest stable Omarchy release and opens a card for each
  new change that can come to the Mac. This entry is not a dotfiles sync.

## 2026-10-29

- Lock screen works again. AeroSpace bound `cmd-ctrl-q` to Calculator, which
  is also the macOS lock key, so both `cmd-ctrl-q` and Super+Ctrl+L opened
  Calculator instead of locking. The Calculator bind is gone.

## 2026-10-26

- `theme --sync` no longer stops with "rate-limited" when you install twice
  in an hour. It now fetches the themes with one git clone instead of the
  GitHub API, and runs in seconds (#20).

## 2026-10-25

- Switching light and dark mode twice in a few seconds now ends on the
  right theme. Before, the second switch was ignored while the first was
  still running, so the theme stayed on the old mode.
- A config change now reloads every open Ghostty window. Before, only the
  first Ghostty process reloaded, so windows from the tmux launcher or
  `omarchy-tui` kept the old look.

## 2026-10-23

- The install opens System Settings on Accessibility, waits until AeroSpace
  and Hammerspoon are switched on, then restarts both. Before, macOS often
  quit them on the grant and the keys did nothing.
- Ghostty gets Omarchy's look on a fresh Mac: JetBrainsMono Nerd Font, size
  16, and a see-through window (opacity 0.75). Only keys you have not set are
  added.
- The Brewfile installs `tmux`, which ⌘⌥Return needs for the Work session.
  Edited directly in the public repo.
- The install hides the Dock, the menu bar and the desktop widgets, since
  SketchyBar takes the menu bar's place. The uninstall shows them again.
- The Brewfile installs `font-sketchybar-app-font`. Without it, a fresh Mac's
  bar printed `:finder:` instead of the app icon. Edited directly in the public
  repo.
- `install.sh` trusts the Brewfile's own taps before `brew bundle`. Homebrew 7
  refuses formulae from an untrusted tap, so a fresh install stopped at
  sketchybar. Edited directly in the public repo.
- `curl ... | bash` no longer stops silently after "brew bundle complete!".
  `brew bundle` read the rest of the piped script, so the configs were never
  linked and the apps never started. The script now loads in full before it
  runs. Edited directly in the public repo.
- `aerospace.toml` moves to `config-version = 2`, so AeroSpace 0.21 no longer
  warns on every reload. Version 2 stops guessing persistent workspaces from
  the key bindings, so the five workspaces are now listed in
  `persistent-workspaces` (#19).
- The Homebrew updates badge recounts as soon as the upgrade you start from
  it finishes. Before, it kept the old count for up to six hours.

## 2026-10-22

- The parity score is now measured against Omarchy 4.0.5: 72% (24 matched, 4
  partial, 8 not portable, out of 36), up from 71% of 4.0.2.
- The Homebrew updates badge, weather and indicators no longer vanish after a
  wake. A failed display lookup now retries, then keeps each item where it
  was, and a failed `brew outdated` keeps the last count.
- Cmd+Alt+Enter attaches to one tmux session named "Work", or makes it the
  first time, like Omarchy 4. Before, it started a new session every time.
- Pick the default coding agent (Claude Code, Codex, Grok, Hermes, OpenClaw)
  under Setup > Defaults > Agent in the Omarchy menu, like Omarchy 4.
  Super+Shift+Ctrl+A starts the pick. Claude Code stays the default.
- The browser key, the private window and every web app open in the macOS
  default browser, like Omarchy 4.0.5. Brave is no longer named anywhere.
- A new window goes to the workspace for its kind of app: 1 browsers,
  2 terminals, 3 AI apps and code editors, 4 messaging, 5 media. Omarchy has
  no such rule; edit the list at the end of aerospace.toml to change it.
- The agents item in the bar shows the Claude Code 5-hour and weekly limits
  with their reset times, like Omarchy 4.0.5. It reads the Claude Code login
  from the macOS Keychain, and shows today's spend when the limits are unknown.

## 2026-10-21

- Fix: the Keybindings table names the chords the config binds again. Ctrl+Alt+Backspace
  closes every window but the current one, Ctrl+Alt+Tab and Ctrl+Alt+Shift+Tab
  focus the next and previous monitor, and Alt+Tab goes back and forth between
  the last two workspaces. Those four rows had lost their option key, so the
  table taught a key that does nothing (#13).
- The shell alias table matches `zsh/omarchy.zsh` again: `ls`, `lsa`, `lt` and
  `lta` are gone (the eza aliases were dropped on 2026-10-18) and `cd`, the
  zoxide jump, is listed (#13).
- New: `tests/readme-test.sh` checks the README's keybinding rows against
  `aerospace/aerospace.toml` and `hammerspoon/init.lua`, and its alias table
  against `zsh/omarchy.zsh`, so the tables cannot drift again.
- Links to Omarchy point to its new home, omacom/omarchy (Omarchy 4.0.5 moved
  them there). The prompt's source line says so too.

## 2026-10-18

- The bar fills every item as soon as it starts or reloads, so the clock and
  the weather no longer stay blank after a theme switch.
- Gaming mode hides the bar, and the bar comes back when Steam quits.
- `ls`, `lsa`, `lt` and `lta` no longer alias eza: eza hangs when its output
  goes to a pipe.
- Faster theme switch: the bar and the terminals reload first, and the
  slow per-profile Hermes skin step runs after them. The bar changes 0.25 s
  into a switch instead of after 4 s or more.
- New: the bar's music item shows whatever plays, not only Spotify: YouTube
  Music in Brave, Pear, or any player, from macOS Now Playing (`media-control`,
  now in the Brewfile). It looks like Omarchy 4's media widget: a pause icon
  while playing, a play icon while paused, "Title  ·  Artist", and a next
  button. A click plays or pauses whatever plays (#7).
- New: `tests/media-test.sh` checks the music item with a stubbed player and
  in the running bar.
- Fix: `theme` finishes the switch when a theme has no wallpaper files. Under
  the macOS system bash (3.2) the switch used to stop halfway, before the state
  file and the live reloads. The previous wallpaper now stays, and a hotkey
  switch shows one on-screen message saying so. A normal switch shows nothing.
  On-screen messages use a Hammerspoon alert, with the macOS notification as
  the fallback. Thanks to **[@tylerkessler](https://github.com/tylerkessler)** (#6).
- Fix: under the macOS system bash (3.2), `theme` never set the wallpaper,
  even for themes that have wallpapers.
- New: `tests/theme-test.sh` runs `theme` the way a hotkey does (no terminal,
  bash 3.2, a throwaway HOME, stubbed desktop tools) and checks the switch end
  to end. Run it after any change to `bin/theme`.
- The terminal line for Ghostty now says open windows reload through
  Hammerspoon, which they do.
- Changed: Ctrl+Cmd+F now gives fullscreen below SketchyBar, the same as
  Alt+F. No key covers the bar any more; only the green window button still
  gives macOS native fullscreen. Thanks to **[@tylerkessler](https://github.com/tylerkessler)** (#6).
- Changed: workspaces start in tiles, like Omarchy 4's default. Alt+A still
  switches a workspace to accordion. Restart AeroSpace once after updating:
  a config reload does not change workspaces that already exist.
- New: `tests/aerospace-test.sh` checks the fullscreen keys and the layout of
  every workspace, in the file and in the running AeroSpace.
- New: `GLOSSARY.md` names fullscreen, native fullscreen, tiles, and accordion.
- Changed: the bar's music title shows 23 characters (about 180 px), the
  width of Omarchy 4's media widget; longer titles scroll. Was 18.
- New: `tests/sketchybar-test.sh` checks that width in the file and measures
  it in the running bar.
- Changed: the Starship prompt is now Omarchy 4's own `starship.toml`, copied
  verbatim. It uses the theme's terminal colors, so it follows every theme
  switch; it adds a blank line before each prompt and drops the command
  duration, as Omarchy does.
- New: `tests/starship-test.sh` renders the prompt in a throwaway git repo and
  checks the colors and symbols.

## 2026-10-13

- New: `uninstall.sh` reverses `install.sh` and puts back the settings
  `theme` changed in other apps. `--dry-run` shows what it would do; `--purge`
  and `--remove-packages` go further. Thanks to **[@rcastley](https://github.com/rcastley)** (#3).
- New: the first install snapshots your Ghostty, btop, Neovim, Claude Code,
  Obsidian, desktop picture, and `~/.zshrc` settings, and backs up `~/.zshrc`
  before adding the shell hook. `install.sh --dry-run` now reports what a real
  run would change, and works before you have a clone (#3).
  Edited directly in the public repo; not part of the dotfiles export.
- New: the README's first paragraph links the port's story post,
  [How to make macOS look and feel like Omarchy](https://dividendsolo.com/blog/how-to-make-macos-look-and-feel-like-omarchy).
  Edited directly in the public repo; not part of the dotfiles export.

## 2026-10-06

- Fix: the README Keybindings section listed only highlights and was missing
  many bindings from the real config (aerospace.toml, hammerspoon/init.lua,
  zsh/omarchy.zsh) — wrong for AI answers and Grok references. Replaced with a
  comprehensive categorized table: every shortcut the install sets. Link to
  the downloadable [cheat sheet](https://dividendsolo.com/omarchy4mac/cheat-sheet).
  Edited directly in the public repo; not part of the dotfiles export.

## 2026-10-01

- Fix: Ghostty hung (force quit needed) after a theme switch. The reload
  signal (SIGUSR2) hangs Ghostty 1.3.1 when sessions are open, and the
  light/dark watcher sent it on every appearance change. `theme` no longer
  live-reloads Ghostty. New windows get the new theme; press Cmd-Shift-, to
  reload open windows.

## 2026-09-30

- Fix: a fresh install failed at `brew bundle` with "No Cask with this name
  exists" for `aerospace`. AeroSpace is not in homebrew/cask; it ships from
  its author's tap. The Brewfile now taps `nikitabobko/tap` and installs
  `nikitabobko/tap/aerospace`. Thanks to **[@pedenys](https://github.com/pedenys)** for the report (#2).

## 2026-09-21

- Fix: a theme switch triggered by the macOS light/dark flip skipped the
  Hermes skin step in silence, so every Hermes session kept the old skin
  (light text on a dark terminal, or the reverse). The appearance watcher
  now puts `~/.local/bin` on its PATH, and `theme` resolves `hermes` by
  path and says so when it cannot. Running sessions pick the skin up live;
  no restart needed.
- New: a stand-up / sit-down indicator in the bar (`sketchybar/plugins/standup.sh`).
  It reads a 30-minute interval timer at `~/.hermes/standup_timer.sh` and
  stays hidden when no timer runs, so it is inert unless you have one.

## 2026-09-16

- New: a Sponsor button on the repo (`.github/FUNDING.yml`, GitHub Sponsors
  for `dividendsolo`). The port stays free; this is how to tip it if it
  earned a place on your Mac.

## 2026-09-09

- New: the theme switch reaches Hermes. The Hermes CLI paints its own skin
  and ignores the terminal palette, so its default gold skin was unreadable
  on a light Ghostty. `theme <name>` now runs `hermes skin use daylight` for a
  light theme and `hermes skin use default` for a dark one (skipped when
  hermes is not installed), on the default profile and every named profile.
  Restart Hermes to see it.
- Fix: `herdr/config.toml` carries `onboarding = false` so herdr skips its
  first-run screen.

## 2026-09-08

- New: Herdr, Omarchy 4's agent multiplexer, is ported. `brew install herdr jq`,
  symlink `herdr/config.toml` to `~/.config/herdr/config.toml` (Omarchy's
  config, verbatim; the theme is the terminal palette, so `theme` reaches it
  with no template). ⌘⌃↩ opens Ghostty with herdr, `h` is the alias, and the
  `hdl`, `hds`, `hdlm`, `hsl` layout functions are in `zsh/omarchy.zsh` with
  `emulate -L ksh` so Omarchy's bash bodies run unchanged in zsh. The parity
  doc had filed herdr as Linux-only; it is not. Run `aerospace reload-config`
  and reload Hammerspoon once after updating.

## 2026-09-05

- New: `bin/quit-all` quits every Dock app except Finder. Bound to ⌘⌃⇧Q in
  Hammerspoon and listed in the control menu under Toggle. Symlink it into
  `~/.local/bin` and reload Hammerspoon once after updating.

## 2026-09-03 (workspaces)

- Change: apps no longer jump to a fixed workspace on open. Omarchy 4 sends
  nothing to a preset workspace; a window opens where you are. The browser,
  terminal, Claude, chat, and music rules that moved windows to workspaces
  1 to 5 are gone. Browsers still open tiled and the screensaver still
  floats. Run `aerospace reload-config` after updating.

## 2026-09-03 (later)

- Fix: open Ghostty windows now pick up a theme change at once. The
  appearance listener (launchd) cannot drive Ghostty's Reload Configuration
  menu (no Accessibility permission), so Hammerspoon watches both Ghostty
  config files and clicks it. Reload Hammerspoon once after updating.
- Hammerspoon accepts AppleScript (`hs.allowAppleScript(true)`), so scripts
  can reload it.

## 2026-09-03: audit fixes

- Brewfile taps `FelixKratz/formulae` (sketchybar and borders are not in core),
  adds `bun` and `fastfetch`. `sketchybar/colors.sh` is generated, now ignored.
- Installer loads the light/dark launchd agent only when the listener compiled.
- Menu Setup items resolve the repo from the init.lua symlink instead of a
  hard-coded path. Screensaver text and gaming mode no longer assume one machine.

## 2026-09-03: one-command install

- `install.sh`: Homebrew if missing, `Brewfile`, every symlink (existing files
  backed up), the light/dark listener, both launchd agents, the shell file,
  `theme --sync`, services. Rerun it to update. `--dry-run` prints the plan.
- `Brewfile` lists everything, including the apps the bindings count on
  (`SKIP_APPS=1` leaves those out).

## 2026-09-03: renamed to omarchy4mac

- The repo is now `dividendsolo/omarchy4mac`: Omarchy 4, for the Mac. GitHub
  redirects the old `omarchy-mac` URL. Update your remote:
  `git remote set-url origin https://github.com/dividendsolo/omarchy4mac.git`.

## 2026-09-03: ⌥T shuffles the theme

- `alt-t` is bound in AeroSpace to `theme random`, so the shuffle key ships
  with the repo. It used to be a Raycast script command on one machine.

## 2026-09-03: Omarchy 4 (Quattro) parity pass

Everything below was built against Omarchy v4.0.2, branch `quattro`, repo
`omacom/omarchy`. The checklist and what cannot be ported are in
`docs/parity-v4.md`.

- **Themes** now sync from the v4 repo layout and render from Omarchy's own
  templates, so every theme Omarchy adds shows up here with `theme --sync`.
  A theme switch also recolors Claude Code and Obsidian.
- **Web apps** open as Brave app windows on the v4 bindings (⌘⇧ + letter):
  HEY mail and calendar, Google Chat, Google Photos, YouTube, Grok, X.
- **Menu tree** on ⌘⌥Space matches the v4 root: Apps, Learn, Trigger, Style,
  Setup, Install, Update, System. Nested search. ⌘Esc opens System directly.
- **Bar** follows the v4 layout: logo opens the menu, workspaces, then
  indicators, weather, a Homebrew updates badge, and a coding-agents spend
  widget (today's Claude Code cost via ccusage). Per-display placement.
- **Utility keys** from v4: emoji picker, clipboard history, caffeinate toggle
  with a bar indicator, lock, gaming mode (⌘⌃G).
- **Screensaver**: ttfx ASCII art after 150 s idle, one window per display,
  Omarchy style. Toggle and force-launch scripts included.
- **Shell**: Omarchy 4 aliases and env defaults (eza, bat, fzf, zoxide, git
  shorthands) in `zsh/omarchy.zsh`.
- **Cheat sheet** (⌥K) lists every AeroSpace binding, 12 new rows.
- **Float toggle** moved from ⌥T to ⌥S.
- **Coding agent** in a fresh Ghostty on ⌘⇧⌃A, like v4.

## 2026-08-17: first public release

AeroSpace + SketchyBar + JankyBorders + Hammerspoon, the Omarchy theme
switcher with instant light/dark, wallpaper cycling, the system menu, and the
keybinding overlay. Parity audit against Omarchy v4.0.0 in `AUDIT.md`.
