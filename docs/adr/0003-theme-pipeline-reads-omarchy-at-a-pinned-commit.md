# The theme pipeline reads Omarchy at a pinned commit through one shallow clone

Every theme, and every file a switch writes, comes from Omarchy's own
repository at the commit in `OMARCHY_COMMIT` (`OMARCHY_REF` overrides it with
a branch or a SHA). The loop media comes from a second repository,
`omacom/omarchy-themes-loops`, at the commit in `OMARCHY_LOOPS_COMMIT`: a loop
is a video the desktop plays, so it is read at a pin like the themes and never
at the branch tip. The sync makes one local source clone and fills it with
`git fetch --depth 1 --filter=blob:none`, so it takes the ref it needs instead
of the whole history. The GitHub contents API was rejected: it allows 60
requests an hour per IP, and one sync used 24 of them, so a user behind a
shared address would start failing after two or three theme switches.

Reading upstream is also why this repo does not keep its own copy of the
templates. A theme renders from what Omarchy ships — `default/themed/*.tpl`
filled with `{{ key }}`, `{{ key_strip }}`, `{{ key_rgb }}` and
`{{ mix a b amount }}` against the theme's `colors.toml`, the same
substitution Omarchy runs at theme-set time — so a theme Omarchy adds appears
here after one `theme --sync`. A vendored copy would be a second place to keep
correct, and it would drift the first time upstream changed a template.

The consequences: a sync needs the network, and it stops with a message that
names the repository it could not fetch; the pins are a hand move
(`OMARCHY_COMMIT` and `OMARCHY_LOOPS_COMMIT`, next to `OMARCHY_VERSION`); a
missing or malformed loops pin writes no loop and keeps the stills; `orange`
and `brown` are optional upstream and fall back to yellow and muted; and a
theme the user deleted stays deleted, because `theme --remove` writes its name
to `~/.config/theme-switcher/removed` and `--sync` skips it from then on.
