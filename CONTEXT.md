# omarchy4mac

Repo facts for agents and operators: the stack, the commands, the checks, the
dangers, and the behaviour the scripts must keep. Shared rules live in the
global AGENTS.md (`~/code/dotfiles/AGENTS.md`); this file holds only what is
true of this repo. AGENTS.md holds the stack, the commands and the dangers in
short form and points back here.

**Comments:** none, anywhere. The global rule "No comments in code" is checked
by `bin/no-comments` (a copy of agent-stack's `tools/no-comments/`), in the
repo's check step and in `.github/workflows/ci.yml`. Knowledge that a comment
used to carry lives here or in `docs/`, why-history lives in the commit and the
PR, and every workaround is a card.

**What it is.** Omarchy 4, for the Mac. AeroSpace tiles the windows, SketchyBar
takes the bar, JankyBorders draws the borders, Hammerspoon holds the keybinding
overlay, the Omarchy menu, the choosers, the Quake console, the screensaver
clock and the drag-off-the-bar tap, and `bin/theme` themes the terminal, the
editor, the bar and the wallpaper at once from Omarchy's own theme definitions.
Omarchy (`omacom/omarchy`, branch `quattro`) is the reference for every
behaviour; `docs/parity-v4.md` and AUDIT.md score the port against it.

**Stack.** Shell, and everything a Mac runs by default is bash 3.2
(`/bin/bash`): no associative arrays, no `local arr=( <glob> )`, and `${#arr[@]}`
under `set -u` on an empty array is "unbound" — declare the array, then fill it,
and test `${arr:-}` before counting. A `case … esac` inside `$( … )` ends at the
`)` of its first `*)` pattern under 3.2 and the rest of the line is a syntax
error, so a case in a test's command substitution goes in a function first.
Python 3 for the parsers and the theme
templates, Swift for `bin/omarchy-video-wallpaper` and the appearance listener,
Lua for Hammerspoon, TOML for AeroSpace and herdr, and a Next.js (Fumadocs)
site under `docs-site/` that Vercel builds from that directory alone: the repo's
other files are not in that upload, so the two pages that come from the repo are
committed there.

## Copies

Other places that repeat this repo's facts. The aftermath sweep checks each
one when a fact changes, and checks the deployed page.

- The score (75% of Omarchy v4.5.0): README.md, `docs-site/content/docs/`,
  dividendsolo.com `app/omarchy4mac/page.tsx`, `components/HomeSections.tsx`,
  and the post `content/posts/how-to-make-macos-look-and-feel-like-omarchy.mdx`
  in dividendsolo/dividend-solo.
- The desktop pictures: `docs-site/public/omarchy4mac-*.webp`, used by the
  README and the docs site; dividendsolo.com `public/images/posts/` and
  `public/omarchy4mac-og.png`.
- The keys: `aerospace/aerospace.toml`, the docs site, and the cheat sheet
  `lib/omarchy4mac-cheat-sheet.ts` in dividendsolo/dividend-solo.
- The one-line pitch: the GitHub repo description, the README's first line,
  the docs home, dividendsolo.com's project card.
- The hire offer's entry price and window ("fixed price, fixed date, from
  $500, live in 1 to 2 weeks"): the README's last line. The prices and their
  delivery windows are `lib/tiers.ts` in dividendsolo/dividend-solo, read onto
  its home page by `lib/home-offer.ts`.
- The agent skill: `docs-site/public/SKILL.md`, served at
  https://omarchy4mac.dividendsolo.com/SKILL.md; `tests/docs-skill-test.sh`
  holds the commands it names and the score it quotes to the repo.
- The deployed docs page, https://omarchy4mac.dividendsolo.com, served from the
  Kamal app `omarchy4mac-docs` (see Generated files and CI).

## Commands

```sh
install.sh                                  install or update, from a clone or `curl | bash`
install.sh --dry-run                        print what a real run would do, change nothing
uninstall.sh [-h] [--dry-run] [--purge] [--remove-packages]
bin/theme [<name>|random|--list|--sync|--remove <name>|--herdr-sync on|off] [-h]
bin/omarchy4mac-update                     pull main, relink the bin scripts, rebuild a changed Swift
                                           helper, theme --sync, reload the launchd agents
bin/omarchy-apps                            every installed app, its version and its bundle path
bin/omarchy-icons list|current|set <name>|sync|palette [theme]|render <bundle> ...
                                           the launcher's app icons: the set in use, its palette,
                                           and one image path per bundle
bin/omarchy-remove-1password [--list]       the 1Password delete list, and its removal
bin/no-comments                            the comment ban over every tracked file
tools/scrub-history/scrub-history --repo <dir|url> --domain <d> --name <n> --email <e>
                                           rewrite an identity domain out of every ref; --push
                                           force-pushes the branch heads and the tags
tests/sweep.sh                                             the repo's whole check; the
                                                           MACOS_ONLY scripts are skipped
                                                           off Darwin
tests/related-tests.sh <changed paths>                      the scripts a change can break, from the
                                                           changed-path map; macOS-only ones are
                                                           skipped off Darwin
node docs-site/scripts/sync-content.mjs [--check]
                                           build CHANGELOG.md from changes/ fragments, then sync the docs pages
cd docs-site && npm ci && npm run check-content && npm run build && npm run check-seo
bun tools/no-comments/check.ts --diff origin/main     the ban, on the lines a branch adds
bun tools/no-comments/strip.ts . [paths]              remove comments; name what it cannot
```

`tests/*-test.sh` needs `starship` and `luajit` on PATH (the CI job installs
both). A stub (sketchybar, aerospace, osascript, open, defaults, curl) goes on
PATH with a shebang and a throwaway HOME, so no test touches the running
desktop; `tests/aerospace-test.sh` also reads the live AeroSpace and takes
`ALLOW_ACCORDION="1 2"` for workspaces the user has switched to accordion, and
`tests/displays-test.sh` answers the CoreGraphics question from
`DISPLAYS_BUILTIN_IDS` (the built-in panel's DirectDisplayIDs, empty for a Mac
with none) so the display checks run on any machine.
A skipped test is a failure: the checker's `vitest.no-skip.ts` fails the run.

`tests/related-tests.sh` is what a builder runs instead of the sweep: the map
at the top of it names, for each changed path, the test scripts that check it,
a changed `tests/<x>-test.sh` runs itself, an unmapped path takes
`tests/no-comments-test.sh` and `tests/ci-test.sh`, and nothing ever takes the
whole sweep. Its scope line prints first: `related: <scripts>; skipped on this
host: <scripts>`. Off Darwin the scripts that need a macOS tool (the
`MACOS_ONLY` list: launchd, `plutil`, BSD `date`, LaunchServices, starship) are
skipped and named there; on Darwin nothing is skipped. `tests/related-tests-test.sh`
holds the map to the repo: every path and glob it names must match a file, and
every macOS-only entry must be a script that exists.

## Rules and what enforces them

| Rule | Enforced by |
|---|---|
| An update applies a new `main` commit only when GitHub reports every check run on it passed, including the `check` job; a missing, pending, failed or unreachable check stops it and changes nothing | `tests/update-test.sh` |
| A `bin/` script or a Hammerspoon shell-out finds Homebrew's tools, never a bare name | `tests/homebrew-prefix-test.sh`, in the whole check |
| A caller's own PATH keeps the tool it names; Homebrew's folders come after it | `tests/homebrew-prefix-test.sh`, in the whole check |
| No comments, anywhere | `bin/no-comments` and `bun tools/no-comments/check.ts --diff origin/main` |
| Every action in `.github/workflows` is pinned to a commit | `gh actions-lock --verify`, in `.github/workflows/ci.yml` |
| Every `bunx` run pins an exact package version | `tests/pins-test.sh`, in the whole check |
| Every path and glob in the related-tests map matches a file, and every macOS-only entry is a script that exists | `tests/related-tests-test.sh` |
| A pull request adds a changelog fragment under `changes/`, never an edit to `CHANGELOG.md`, which `sync-content.mjs` builds from the fragments | `tests/changelog-fragment-test.sh`, in the whole check |

## The Homebrew PATH

A script a launcher starts — Hammerspoon, a launchd agent, a hotkey — gets
macOS's own PATH, with no Homebrew folder on it: `rsvg-convert` in
`/opt/homebrew/bin` was not found (omarchy4mac#264), and neither was a bare
`aerospace` (#200). So one file writes it: `lib/omarchy4mac-env.sh` appends
`~/.local/bin`, `~/.bun/bin`, `~/.cargo/bin`, both Homebrew prefixes and both of
their `sbin` folders to `$PATH`, each folder once, and every script in `bin/`
sources it as its second line (the three Python ones set the same folders on
`os.environ["PATH"]`, since Python cannot source a shell file). The folders go
after the PATH the caller already has, never in front of it: a launcher's PATH
has none of them, so appending is enough to find the tool, while a test's stub
or a folder of your own keeps the tool it names (`tests/appearance-test.sh`
stubs `brew`, and the real `/opt/homebrew/bin/brew` must not win over it). In
`hammerspoon/init.lua` every shell command — `hs.execute`, `os.execute`, and the
`-c`/`-lc` text of every `hs.task` — goes through `withBrew(`, which appends
both prefixes to the command's PATH; `hs.task.new`'s program form takes a
path, so the script it starts fixes its own PATH from the env file.

`tests/homebrew-prefix-test.sh` holds all of it: it sources the env file under
`env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin` with a stub `rsvg-convert` reachable
only through `$HOMEBREW_PREFIX/bin` and draws an icon through it, keeps the tool
a caller's own PATH names ahead of the same name in the prefix, sources the file
twice and finds PATH unchanged, fails on any `bin/` script that does not take
its PATH from that file or any shell-out in `init.lua` outside `withBrew(`
(`bin/X calls Homebrew tools without the Homebrew PATH: source lib/<env>.sh /
wrap in withBrew`), and puts both past mistakes back as mutants the check has to
catch. It also holds `withBrew`'s shape — the caller's PATH first, both Homebrew
prefixes after it — which `tests/browser-test.sh` and `tests/keys-test.sh`
restate in the command they expect a key to run, so a change of order fails on
a Linux builder instead of only in the macOS CI job.

## Dangers

- `~/.local/bin/<name>` is a symlink into the clone, so a script must find its
  own real folder by reading the link, and a helper added under `bin/` has no
  link there until `install.sh` runs again: a `git pull` has to be enough.
- `bin/theme` reloads Neovim only on a socket owned by the current user whose
  folder (resolved) the current user owns; `/tmp` is shared, so a socket another
  local account planted there is skipped.
- `sketchybar/colors.sh` is generated by `bin/theme` on every switch and is
  gitignored. Never commit it, never read it as source.
- `sketchybar --reload` reaches the bar through a Mach bootstrap service the
  caller's session must own, so it does nothing from an SSH session. `bin/theme`
  restarts the bar there instead with `launchctl kickstart -k
  gui/$(id -u)/homebrew.mxcl.sketchybar` (the label `brew services` loads, no
  root needed), and a reload that fails prints one line and still exits 0.
- A theme name reaches Lua, AppleScript and file paths. Only letters, digits,
  dot, underscore and dash pass; upstream folder names are not trusted. A path
  goes into a script as one argv element, never into script text.
- Ghostty reads both the macOS app-support config and the XDG one, and which
  wins has bitten before: `theme` writes the same `theme =` line to every
  config it can find.
- Ghostty is never reloaded by signal. SIGUSR2 hung it with sessions open; the
  Hammerspoon watcher clicks Ghostty's own Reload Configuration instead.
- `install.sh` wraps its whole body in `{ }`: under `curl | bash` a command
  that reads stdin (`brew bundle`) would otherwise eat the rest of the script.
- `hs` hangs with no output when Hammerspoon is not running: in the Tart VM a
  fifteen-second alarm killed `hs -t 3 -c 'return 1'` before it returned, so its
  own timeout does not cover that case. It is what a fresh install hit right
  after its Done line. A script calls `hs` only while `pgrep -x Hammerspoon`
  answers; `bin/theme`, `install.sh` and `uninstall.sh` each guard it that way.
- `tools/scrub-history/scrub-history` rewrites every ref of the repo it is
  given: a commit id changes, so every other clone of that repo needs
  `git fetch && git reset --hard origin/<branch>` after the push, and the old
  commits stay reachable through the pull request refs and the forks. It
  prints no address it finds and no credential from a repository URL, and it
  pushes only with `--push`.
- The first `install.sh` run snapshots every setting `theme` rewrites, plus
  `~/.zshrc`, into `~/.local/state/omarchy4mac/originals`. Later runs leave that
  snapshot alone; `uninstall.sh` is the only thing that puts it back.
- `main` has no branch protection and no ruleset: only the owner account has
  write access, with no collaborators, deploy keys or webhooks, so any token
  acting as the owner can push. CI runs on pushes to `main` and on pull
  requests, and `omarchy4mac-update` asks GitHub for the new `origin/main`
  commit's check runs and refuses it unless the `check` job and every other run
  completed green; new commits on `main` therefore need CI on push to keep the
  daily update moving (audit 2026-12).
- `install.sh` and `omarchy4mac-update` write the clone's HEAD they applied to
  `~/.local/state/omarchy4mac/applied-commit` at the end of a successful run.
  `zsh/omarchy.zsh` compares that file with the clone's HEAD read from
  `.git/HEAD`, its ref or `.git/packed-refs` (no `git` process, no network) and
  prints `omarchy4mac is out of date, run omarchy4mac-update` once per shell
  when it differs or is missing, when a `bin/` entry lacks its `~/.local/bin`
  link (a `.swift` entry by its compiled name), or when the update agent's
  plist is missing. `omarchy4mac-update` clears each of those causes even when
  it pulls no commit: it links every `bin/` entry, and when the update plist
  is missing it installs and loads the launchd agents.

## Shell completion

- `zsh/omarchy.zsh` registers `_omarchy_complete` with `compdef` for the
  `omarchy-*` pattern and every other script in `bin/` (not the `.swift`
  sources). It completes the
  fixed arguments: `omarchy-network` offers `wifi ethernet bluetooth` then
  `on off`, `omarchy-gestures` offers `on off status`, and `theme` offers the
  installed cache folders under `~/.config/theme-switcher/cache`; each list is
  held in `tests/completion-test.sh`. `omarchy-bg-set` offers `--login
  --reapply --power` beside file paths (zsh's `_files`); the test proves it
  with a real Tab press in a `zpty` shell. A command with no argument has the same
  function but adds nothing, and a missing command has no completion.
- When `compdef` is not loaded yet, sourcing `omarchy.zsh` runs `compinit -i`
  first.

## Theme pipeline

- `OMARCHY_COMMIT` pins the commit `theme --sync` reads (next to
  `OMARCHY_VERSION`); `OMARCHY_REF` overrides it with a branch or SHA.
- `OMARCHY_INTROS_COMMIT` pins the intro package `omacom/omarchy-themes-intros`
  (`OMARCHY_INTROS_REF` overrides it). Omarchy 4.6 moved the theme intros there
  as `<theme>/<name>.mp4`; `theme --sync` lands each one as
  `~/Pictures/Wallpapers/intros/<theme>_<name>.mp4` and keeps the in-tree
  `backgrounds/intros/` a 4.5 pin still ships.
- `OMARCHY_LOOPS_COMMIT` pins the commit of `omacom/omarchy-themes-loops`
  that `theme --sync` reads the background loops from. Bump it with
  `OMARCHY_COMMIT`; the branch head is never fetched.
- The sync uses one shallow, blobless partial clone per repository — the theme
  tree, then the intro package — not the GitHub contents
  API: that API allows 60 requests an hour per IP and one sync used 24.
- Sync renders btop, Ghostty and neovim from Omarchy's `default/themed/*.tpl`
  with `{{ key }}`, `{{ key_strip }}`, `{{ key_rgb }}` and `{{ mix a b amount }}`
  against `colors.toml`, the same substitution Omarchy runs at theme-set time.
  `orange` and `brown` are optional upstream and fall back to yellow and muted.
- Backgrounds land as `<theme>_<file>` under `~/Pictures/Wallpapers` so the
  cycler and `bin/omarchy-bg-set` find them by prefix. A theme intro is
  `backgrounds/intros/<stem>.mp4` next to the still.
- A still's live loop (Omarchy 4.6) is `backgrounds/loops/<stem>.mp4` upstream,
  synced from `omacom/omarchy-themes-loops` as
  `~/Pictures/Wallpapers/loops/<theme>_<stem>.mp4`. It plays in the still's
  place only on external power and with animations on: `omarchy-bg-set`,
  `--reapply` and `--login` call `apply_loop`, and the
  `com.omarchy-mac.background-power` agent runs `omarchy-bg-set --power` every
  ten seconds, so a power change swaps loop and still within one poll.
- `theme random` never repeats the current theme, keeps the last three in
  `~/.config/theme-switcher/recent`, and picks inside the system's light or dark
  bucket. One `mkdir` lock stops two switches from interleaving.
- A switch mirrors to herdr machines only when
  `~/.config/theme-switcher/herdr-sync` exists; `THEME_SYNC_FROM` stops the
  remote from echoing the theme back.
- `theme --remove` deletes the cache entry and writes the name to
  `~/.config/theme-switcher/removed`, which `--sync` skips from then on.
- `OMARCHY_ICONS_COMMIT` pins the commit `omarchy-icons sync` reads the app
  icon sets from: Original, Papercraft and Arcade, which the 4.5 theme pin
  predates. One shallow blobless clone lands them in `~/.config/omarchy/icons`,
  the folder upstream reads its own sets from, and the `.commit` file there
  skips the fetch until the pin changes. `install.sh` and
  `omarchy4mac-update` run the sync, so no launcher open waits on the network.
- An icon is drawn once per theme and set into
  `~/.cache/omarchy4mac/icons/<theme>/<set>/<name>.png` and redrawn when the
  template or the theme's `colors.toml` is newer. The eleven roles come from
  Omarchy's own `omarchy-theme-icon-palette`: `icon_main` falls back to `blue`
  when the accent is grey or nearly the paper colour, the paper, body, shadow
  and edge colours follow the light or dark mode, and `icon_red` and
  `icon_orange` are derived from the accent when the theme has no honest red
  or orange.

## Desktop behaviour that must not change

- The ⌘⌥Space launcher draws an icon on every row: the icon of the set in use,
  drawn in the theme's colours, or the app's own icon when the set has no
  template for it. `bin/omarchy-icons` fills the set's `{{ icon_main }}`
  templates with the roles of the theme's `colors.toml` and rasterises them
  with `rsvg-convert`; with no `rsvg-convert` or no set on disk, every row
  keeps its app's own icon. A row is looked up by bundle identifier, then by
  the app's name in dashes, then by the longest of those as a prefix, so
  Slack.app draws `slack` and Ghostty draws `com.mitchellh.ghostty`.
  Appearance › Icons picks the set and keeps the pick in
  `~/.local/state/omarchy4mac/icons`, Papercraft by default.
- AeroSpace: fullscreen keeps `outer.top`, so it never covers the bar. Five
  workspaces; `alt-N` goes to workspace N on whatever monitor holds it, and
  `cmd-shift-N` moves the window there, so the keys match the numbers on the
  bar (2026-11-24: the per-monitor count from Omarchy 4.5 sent `alt-1` to
  workspace 2 on the right monitor and 4 on the laptop). `config-version 2` lists
  the bound workspaces instead of guessing them from the bindings.
- `⌥L` cycles the focused workspace tiles, then floating, then accordion, and
  `⌘⌥L` walks that ring backwards: Omarchy 4.6's order for `Super + L`, where
  4.5 was tiles, accordion, floating. `bin/omarchy-workspace-layout` holds the
  ring, and the docs key table, the Hammerspoon cheat sheet and
  `tests/workspace-layout-test.sh` hold the order.
- Workspace homes, each with its fallback order when a monitor is missing:
  1 the browser (left monitor, else right, else laptop); 2 Claude and Ghostty
  and 3 spare (right, else left, else laptop); 4 comms and 5 music (laptop,
  else right, else left).
- Trackpad gestures, from Omarchy v4.6's `default/hypr/gestures.lua`:
  `hammerspoon/init.lua` reads the `hs.eventtap.event.types.gesture` frames and
  maps 3 fingers left and right to the previous and next workspace, 3 up to
  the Quake console, 3 down to the control menu, 4 fingers left and right to
  move the window, and 4 down to fullscreen. macOS consumes the same swipes,
  so `omarchy-gestures on` keeps the four swipe values in
  `com.apple.AppleMultitouchTrackpad` and writes 0 to them, and
  `omarchy-gestures off` puts the kept values back. The handler acts only
  while `on` holds the swipes (its state file exists), so a Mac whose swipes
  still belong to macOS never fires both at once. The state file is always
  `~/.local/state/omarchy4mac/gestures`, never under `XDG_STATE_HOME`:
  Hammerspoon runs from launchd and does not see a shell's `XDG_STATE_HOME`,
  and `uninstall.sh` reads the same fixed path. `tests/gestures-test.sh`
  holds the whole map.
- A display that comes or goes is settled by `bin/omarchy-settle-displays`,
  which Hammerspoon's screen watcher (`hs.screen.watcher.new`) runs from the
  clone (`D .. "/bin/..."`, so a `git pull` is enough) 2 s after the change:
  it re-reads `aerospace list-monitors` until the set stops
  changing. AeroSpace re-reads the displays only inside a command session
  (`server.swift` runs every CLI command through `runLightSession`), and its
  own `workspace-to-monitor-force-assignment` resolution then puts each
  workspace on the first present pattern in the toml, so the home map stays
  in `aerospace/aerospace.toml` and a config reload cannot lose it. No script
  moves a workspace by hand: AeroSpace refuses `move-workspace-to-monitor`
  for a force-assigned workspace ("workspace-to-monitor-force-assignment
  doesn't allow it").
- `outer.top = 40` is the 32-pixel SketchyBar height plus the 8-pixel gap.
- `cmd-shift-x` and `cmd-shift-alt-x` open x.com with `open`, so Finicky
  routes them to Brave. `cmd-ctrl-s` opens LocalSend, the share menu; the
  Sharing settings live in the menu under Setup. `cmd-ctrl-e` is the Raycast
  emoji picker.
- `on-window-detected`: the first rule that matches wins, so the screensaver
  rule stays above the Ghostty rule, and a float rule above a workspace rule
  still moves the window.
- The bar: `sketchybar/plugins/displays.sh` maps the built-in panel's
  DirectDisplayID through `sketchybar --query displays` to an arrangement id.
  The built-in is looked for among every *online* display
  (`CGGetOnlineDisplayList`), not only the active ones, so a panel that is
  online but not yet drawing (login, a SketchyBar restart, asleep) still reads
  as the built-in. A read counts only when the bar listed a display and, when
  CoreGraphics names a built-in panel, that panel is one of them; a read that
  fails is tried three times 0.3 s apart and then leaves `DISPLAYS_OK=0` with a
  line in `~/.cache/sketchybar-displays.log`, so centre items keep the display
  they have instead of moving under the notch. The cache line is
  `builtin others panel`, where `panel` is 1 when CoreGraphics named a built-in;
  a line without it (an older script's `- 1`) is read again, and the cache is
  written only from a read that passed the check, so `- -` and a MacBook's
  `- 1` never reach it.
  Centre items (clock, weather, theme name, sunset, stand-up) draw on the
  external screens only; their right-side copies cover the notched built-in
  panel. Right items lay out right-to-left in add order. Each cloud drive app
  (Proton Drive, Google Drive, Dropbox, OneDrive) has a right item that draws
  the app's own icon while `lsappinfo list` names its bundle id and hides when
  the app quits; `sketchybar/plugins/drives.sh` holds the ids, lists the items
  for `sketchybarrc` with `--list`, and opens the app with `--open` on a click.
  OneDrive has two ids, `com.microsoft.OneDrive` (standalone) and
  `com.microsoft.OneDrive-mac` (Mac App Store): the item draws the icon of the
  one that runs, and a click opens that one. The battery has two copies, as the
  agent limits do: `battery` draws on the other screens with the charge and the
  health (`AppleRawMaxCapacity` over `DesignCapacity`, rounded, from one
  `ioreg -rn AppleSmartBattery` read) as `100% · 98%`, and `battery_notch`
  draws on the built-in with the charge alone, because the built-in's right
  side keeps 41 px clear of the notch in the worst case and the health's seven
  characters need 55. Both copies draw the charge alone when the report holds
  no health value, neither is drawn on a Mac whose `pmset -g batt` names no
  battery, and a display read that failed (`DISPLAYS_OK=0`) leaves the external
  copy on every screen with the health and the notch copy hidden. Both copies
  subscribe to `display_change`, so a screen plugged in, unplugged or
  re-arranged moves each copy to its screen at once. The weather
  item and the update count also run on `wifi_change`, and each one draws
  itself again at the first fetch that works, so a reconnect fills them in
  within seconds.
- `theme_name` re-reads on every `sketchybar --reload`, which `theme` fires
  after each switch.
- Floats: every app whose windows open floating, ported from Omarchy's
  `default/hypr/apps/{system,steam,localsend,pip}.conf` — System Settings
  (com.apple.systempreferences), Finder (com.apple.finder), 1Password 8 and 7
  (com.1password.1password, com.agilebits.onepassword7), Bitwarden
  (com.bitwarden.desktop), Raycast (com.raycast.macos), Activity Monitor
  (com.apple.ActivityMonitor), Calculator (com.apple.calculator), Preview
  (com.apple.Preview), Steam (com.valvesoftware.steam), LocalSend (org.localsend.localsendApp) and the screensaver
  (com.mitchellh.ghostty, the window whose title is org.omarchy.screensaver).
  Picture-in-Picture floats by window title, so it has no app-id.
  VLC tiles on workspace 5, so ⌥F fills the screen below the bar; a floating
  window cannot go full screen in AeroSpace.
  `tests/window-fixes-test.sh` reads this list and fails when a float rule is
  missing from it.
- Four launchd agents, templated in `launchd/` with `/Users/YOU` paths that
  `install.sh` rewrites: `com.omarchy-mac.aerospace-keepalive` starts AeroSpace
  at login and relaunches it only on a crash (a clean quit stays quit, and a
  5 s throttle stops a crash loop), after writing the
  `NSStatusItem VisibleCC Item-0` default that guards AeroSpace's
  terminate-on-launch bug when its menu-bar icon is hidden;
  `com.omarchy-mac.theme-appearance` runs the light/dark listener,
  which watches the `AppleInterfaceStyle` setting because the theme notification
  does not reach it on macOS's automatic switch;
  `com.omarchy-mac.background-power` runs `omarchy-bg-set --power` every ten
  seconds, and `install.sh` loads it only when `omarchy-video-wallpaper`
  compiled; `com.omarchy-mac.update` runs `omarchy4mac-update` at 04:00 every
  day and at load, with no `KeepAlive`, so a refused update waits a day
  instead of retrying, and its stdout and stderr both go to
  `~/Library/Logs/omarchy4mac-update.log`. `omarchy4mac-update` rewrites the
  update agent's plist but never unloads or reloads `com.omarchy-mac.update`
  (it sets `RUNNING_AGENT` for `omarchy_load_launchd`): launchd kills a job
  that unloads itself, so the `launchctl load` after it never runs and the
  agent stays off. The new plist takes effect at the next login or install.
  `uninstall.sh` names every label in
  one loop, and `tests/install-services-test.sh` fails when a plist's label is
  missing from it.
- `install.sh` asks for Accessibility before it starts AeroSpace or
  Hammerspoon (omarchy4mac#111). macOS raises its own "would like to control
  this computer" dialog the first time an app asks for the permission, and the
  dialog outlives the app, so the permission has to come first. macOS lists an
  app in that pane only after it has run once, so the step says to add a
  missing app with + from /Applications. The launchd agent starts AeroSpace
  right after the step, and the step starts Hammerspoon. `accessibility_granted`
  skips the step only on a Mac where an install has finished and only when a
  running Hammerspoon answers `hs.accessibilityState()` with true, so a rerun
  never reopens System Settings for a switch that is still on. When it cannot
  check (Hammerspoon stopped, `hs` not on PATH) it shows the step. It reads
  Hammerspoon's switch only; AeroSpace's cannot be read. A first install
  always asks.
- A rerun sets no setting the user chose (omarchy4mac#230).
  `~/.local/state/omarchy4mac/installed`, which `mark_installed` writes after
  the last step of a finished install, is what tells `install.sh` that a Mac
  already has omarchy4mac (`install_finished`, the `CONFIGURED` flag); a Mac
  that installed before the marker existed is recognised by
  `~/.config/theme-switcher/current`. The snapshot (`originals/values.json`) is
  written before `brew bundle`, so it does not count: a first install that
  stopped there is still a first install on the next run. With the flag set,
  the installer writes no Hex setting (`configure_hex` sets `dictation_hotkey
  right-option` and `shortcut_mode hold` on the first install only), no Dock,
  menu-bar or desktop-widget default, and no Chromium scrollbar preference: it
  passes `--keep-settings` to `bin/omarchy-chromium-setup`. A first install
  still sets those defaults. `OMARCHY_HEX` points `configure_hex` at another
  Hex binary, which is how `tests/install-rerun-test.sh` drives it.
- `Menu › Remove › 1Password` (Omarchy 4.6.1) is `bin/omarchy-remove-1password`:
  it prints every path it deletes, asks `y/N`, quits 1Password, runs
  `brew uninstall --cask 1password` when Homebrew holds the cask (`1password-cli`
  too), deletes `/Applications/1Password.app` itself when it is still there (the
  1password.com download and the App Store make no cask), then deletes the app's
  group container, its three containers, application
  support, cache, preferences plist, and the CLI's `~/.config/op` and
  `~/.1password`. `--list` prints the same paths and deletes nothing, and the
  helper reads `HOME`, so a test points it at a stub tree. A Mac without
  `/Applications/1Password.app` shows the row dimmed, `Not installed`, and the
  row does nothing. A menu row is dimmed by its `dim` function and shows its
  `mark` while dimmed, which is how an Install row reads `✓ installed` and this
  Remove row reads `Not installed`. After the delete the helper checks the app
  and every path again: each one still there prints as `left <path>` and the
  helper exits 1, and the "gone" line prints only when nothing is left.
  `OMARCHY_APPLICATIONS` points the helper at another Applications folder, so
  `tests/remove-1password-test.sh` stubs it; that test holds the delete list.
- `hammerspoon/init.lua` owns the keys AeroSpace leaves unbound, and the
  testable units are named functions the tests slice out: `consoleFrame`,
  `toggleConsole`, `bindDictation`.
- The Omarchy menu search (⌘⇧Space) lists a top level match above a nested
  match, and keeps the menu's own order for entries at the same depth. Each
  flattened leaf carries its depth from the shown level, and the hits sort by
  depth then leaf index. `tests/menu-test.sh` holds both orders.
- `⌥↩` opens Ghostty in the focused terminal's shell folder, and in Finder's
  front window folder when Finder is front: `bin/omarchy-terminal` reads the
  front app's bundle id with its pid in one AeroSpace call, so `osascript` (and
  macOS's Automation prompt for AeroSpace, on the first press) is reached only
  while Finder is front. A Finder folder that is gone, or no Finder window at
  all, lands in the home folder.
- `⌘⌃X` opens the agents panel (Omarchy 4.6). `bin/omarchy-agents` builds the
  rows: every agent `bin/omarchy-default-agent --list` names whose command is
  installed, with its usage from `bin/omarchy-agent-usage` (claude, codex,
  grok), `not signed in` when that collector finds no login, and `no limits
  seen` when there is nothing to show (an agent with no collector included). Hammerspoon runs the list through
  `hs.task`, never on the main thread, because the collectors wait on the
  network; picking a row opens `bin/omarchy-agent <id>`, which refuses an id
  `--list` does not name. Every chooser draws in the theme's palette through
  `themeColors()`, which reads `~/.config/sketchybar/colors.sh` with a
  Tokyo Night fallback, and `bgDark()` follows the theme's background.
- The same panel carries the local models (Omarchy 4.6): `bin/omarchy-ollama
  --list` reads `omarchy/local-models.tsv`, which holds the five models
  measured on a 36 GB Mac (omarchy4mac#245): `qwen3.8:27b` for general work,
  `qwen3-coder:30b` for coding, `gpt-oss:20b` as the 16 GB all-rounder,
  `gemma4:12b`, and `qwen3:8b` for 8 GB Macs; the list prints the models whose download
  plus two gigabytes of headroom fits `sysctl -n hw.memsize`, largest first,
  the largest marked `recommended`. Their ids are `ollama:<model>`, so
  `bin/omarchy-default-agent` and `bin/omarchy-agent` take them with no second
  list, and a pick installs the model (`brew install ollama`, `ollama serve`,
  `ollama pull`) and writes it as the default agent. Ollama's CLI refuses
  `pull`, `list` and `run` until a server answers, and the Homebrew formula
  starts none, so `--install`, `--pulled` and `--run` first ask
  `http://<host>/api/version` and start `ollama serve` when nothing answers,
  waiting up to ten seconds for it; the host that answered is kept in
  `~/.local/state/omarchy4mac/ollama.host` and passed as `OLLAMA_HOST`, so a
  shared server is reused and never doubled. `bin/omarchy-agent` opens a local
  model with `omarchy-ollama --run <model>`. `--serve`
  keeps the server on 127.0.0.1:11434; `--serve --share` binds
  `tailscale ip -4` instead, so another machine on the tailnet can reach it.
  The server's own output goes to `~/.local/state/omarchy4mac/ollama.log`.
- `Setup › Git` (Omarchy 4.6) opens GitHub's new-token page with the port's
  scopes filled (`repo,workflow,write:packages,read:org`) and the Mac named in
  the token description, then runs `gh auth login` in a Ghostty window,
  installing the GitHub CLI first when it is missing. The row dims and reads
  "✓ signed in" when `gh auth token --hostname github.com` finds a token, a
  local check with no network call, so the menu never waits on GitHub. A menu
  row's done text is the item's `presentText`, "✓ installed" by default.
- `Setup > Region` (Omarchy 4.6) is `bin/omarchy-region`: `measurement`,
  `weekday`, `date` and `timezone` print what macOS has now, and the same word
  with a value writes it, so a menu row and its checkmark show what macOS
  holds, not a copy. The three formats are `NSGlobalDomain` writes
  (`AppleMetricUnits` with `AppleMeasurementUnits` and `AppleTemperatureUnit`,
  `AppleFirstWeekday` with `gregorian` 1 to 7, `AppleICUDateFormatStrings` key
  1). The timezone is read from the `/etc/localtime` link and changed through
  `systemsetup -settimezone`, which needs the admin password: `osascript` asks
  for it, and a zone is accepted only when it names a file under
  `/usr/share/zoneinfo` and goes to the script as one argument.
- `Setup > Input` (Omarchy 4.6) is `bin/omarchy-device`: `keyboard toprow`
  prints `fnkeys` or `media`, and the same word with `fnkeys` or `media` writes
  the global `com.apple.keyboard.fnState` (`true` is F1 to F12) and runs
  `activateSettings -u`, so the top row changes without a logout. A bare
  `keyboard toprow` reads the same default the menu's check shows. `DEFAULTS`
  and `ACTIVATE_SETTINGS` name other binaries, the way `DEFAULTS` does in
  `bin/omarchy-gestures`, so `tests/device-test.sh` drives the read and the
  write against a stub and the live Mac setting is never flipped. The menu's
  third row opens the macOS Keyboard pane.
- `Update › Password` (Omarchy 4.6) opens the Mac's Touch ID & Password pane,
  `x-apple.systempreferences:com.apple.Touch-ID-Settings.extension`, which
  changes the signed-in account's password and keeps the FileVault disk
  password in step, as Omarchy's Update > Password does. The row sits between
  macOS and Themes, runs one `open`, and never types, reads or stores a
  password. `tests/menu-test.sh` holds the row, its sub text and its command.
- `Setup > Defaults > Editor` is `bin/omarchy-editor`: `--list` names the text
  editors in `/Applications`, `~/Applications` and `/System/Applications` (BBEdit,
  Cursor, Nova, Sublime Text, TextEdit, Typora, Visual Studio Code, Zed), with
  `current` on the one `duti -x txt` says opens a text file now. A bundle id
  from that list writes the handler for `.txt`, `.md` and `.conf` with
  `duti -s`, then reads it back; a bundle id from outside the list, an editor
  that is not installed and a read-back that disagrees all exit 1. `OMARCHY_APP_DIRS`
  names other app folders, which is how the test reads a fixture.
- The install and the uninstall end AeroSpace and Hammerspoon with a signal and
  wait until each process is gone; the install starts them again and prints Done
  only after AeroSpace answers `aerospace list-workspaces --focused` and
  Hammerspoon answers `hs`. A rerun starts Hammerspoon through
  `start_hammerspoon`, which reloads a running Hammerspoon (`hs -c
  'hs.reload()'`) instead of opening it, so no console window appears; only a
  stopped Hammerspoon is opened. Hammerspoon posts no synthetic event: posting one
  asks macOS for the Accessibility (Events) permission, which a fresh Mac asks
  with a dialog, so the Ghostty reload uses Ghostty's own Reload Configuration
  menu item alone.
- `sketchybar/icon_map.sh` is upstream Omarchy's icon map. The comment ban
  removed its `### START-OF-ICON-MAP` markers; refresh it from upstream by hand.
- `herdr/config.toml` is ported from Omarchy and symlinked to
  `~/.config/herdr/config.toml`. `theme.name = "terminal"` means herdr draws
  with Ghostty's palette, so a theme switch reaches it with no template.
  Validate with `herdr config check`.

## Generated files and CI

- `CHANGELOG.md` is built by `docs-site/scripts/sync-content.mjs` from one
  fragment per card under `changes/` (`changes/<card>.md`, frontmatter with
  `date: YYYY-MM-DD` and the entry body; an old dated section may also carry
  `heading:`). A pull request adds a fragment and never edits `CHANGELOG.md`
  directly: `tests/changelog-fragment-test.sh` fails a branch that does, with
  "write changes/<card>.md; CHANGELOG.md is built", and proves the check on
  the #198 direct edit put back on a branch. `sync-content.mjs` (run on `main`)
  rebuilds `CHANGELOG.md` from the fragments and then the docs pages.
  `docs-site/content/docs/changelog.md` and `parity-checklist.md` are generated
  from CHANGELOG.md and `docs/parity-v4.md`. `--check` (in
  `tests/docs-content-test.sh`) fails a stale page. The first `#` of the source
  becomes the page title, so the body must not repeat it.
- `.github/workflows/ci.yml` runs by hand (`workflow_dispatch`) on the PR
  branch. The shell tests need a Mac (BSD date, `brew`), so that job runs on a
  GitHub macOS runner: this repo is public, and the Jog runners take private
  repos only. The `docs` job runs on `ubuntu-latest`, where the docs site's own
  image builds it (`node:24-bookworm-slim`): a run asks for one macOS runner,
  not two, because GitHub's hosted macOS pool starves jobs, and a starved job
  is cancelled at GitHub's 15-minute assignment timeout with the run concluded
  `failure` and no step run (`main` was filed as a bug twice that way on
  2026-12-01). A red run whose job shows an empty `runner_name` and zero steps
  is that starvation, not a failing test: read it with
  `gh api repos/dividendsolo/omarchy4mac/actions/runs/<id>/jobs`. `tests/ci-test.sh`
  holds the shape. The actions are pinned in `actions.lock` and
  `gh actions-lock --verify` fails a workflow that adds an unpinned one. Run
  `vps/scripts/actions-lock.py lock .` in the repo after adding an action.
- `tests/docs-links-test.sh` answers every external link with a live request,
  except a page of the docs site that the repo holds: the site is the static
  export of `docs-site/content/docs` and goes live when its merge to `main`
  deploys, so a page is not a broken link between its commit and its deploy. The
  link is broken only when the host answers 4xx (a 429 is the host asking us to
  slow down, and a 5xx is its own fault) or does not answer at all, so a live
  check of someone else's site never turns the build red over that site. The
  check runs against a fixture on a local HTTP server too, so the rule is proven
  without a third-party host.
- Deployment: the docs site is the Kamal app `omarchy4mac-docs` on ezio, built
  from `docs-site/` as a static export (`docs-site/Dockerfile`,
  `docs-site/nginx/default.conf`, `docs-site/config/deploy.yml`) and
  served at https://omarchy4mac.dividendsolo.com through the Cloudflare tunnel.
  nginx answers the root with a 308 to https://omarchy4mac.dividendsolo.com/docs;
  there is no root page or stub file. The analytics forward to the counter is
  two exact-match locations, `/_a/script.js` and `/a/event`, each with a
  literal `proxy_pass` path: never a regex location that pastes a captured
  remainder into the upstream, because a double-encoded `..` in the capture
  reaches the upstream unnormalised and can leave `/a/`. The container starts
  from the image's envsubst template step, so `ANALYTICS_VISITOR_IP_SECRET` (read by
  `docs-site/.kamal/secrets` out of `~/.config/analytics-production.env`) filled
  into `${ANALYTICS_VISITOR_IP_SECRET}` in the config is the only substituted
  value, and nginx's own `$` variables are left alone. The analytics forward
  trusts the Cloudflare headers only when the request's last `X-Forwarded-For`
  hop is loopback, which kamal-proxy sets for traffic cloudflared passes on
  127.0.0.1; the proxy is published on loopback only and ezio's ufw
  default-drops the rest, so no other peer can forge the visitor address
  (`omarchy4mac#291`). ezio
  deploys it from `main`: agent-stack's pull-deploy carries it in
  `vps/config/apps.json` and `PULL_APPS` (agent-stack#560), so a merge to
  `main` puts the site live with no hand deploy, and the deploy tool's
  `deploy_app omarchy4mac-docs` deploys `main` on demand. The Vercel project
  `omarchy4mac-docs` keeps its Git connection to this repo (`docs-site` as the
  root directory and `main` as the production branch), but the Vercel team is
  soft blocked (fair-use CPU limit, agent-stack#552) until 2026-12-24, so
  Vercel serves nothing here. Everything else runs on the Mac.
