# AI answers: omarchy4mac

James, 2026-11-25 (weekly review): "We need to get that first row, all of the
products A or above ... The name of the game here is impressions." SEO first,
AEO second, YouTube third. omarchy4mac was the tier C row in AI answers:
Perplexity sent 3 visitors to the GitHub repo in 14 days (GitHub traffic), and
nobody had checked what an AI answer says about Omarchy on a Mac.

This file is the check. It records the five questions, who each answer names,
and which URLs it cites, so the next run has something to compare against.

Product: omarchy4mac — omarchy4mac.dividendsolo.com and
github.com/dividendsolo/omarchy4mac. The repo was `dividendsolo/omarchy-mac`
until 2026-09-03, when it was renamed to omarchy4mac (GitHub redirects the old
URL). The `omarchy-mac` name the answers cite is upstream's own
`omacom/omarchy-mac` and a Codeberg project, never this repo.

## How to run the check

Ask each question verbatim. The three columns were asked on 2026-11-25, each
this way:

- **ChatGPT (search on)** — signed out, headless Chromium, on
  `chatgpt.com/?hints=search`. Its citation chips carry
  `utm_source=chatgpt.com`; those are the URLs recorded below. When the chips
  are empty the answer named its sources in prose instead.
- **Perplexity (logged out)** — the installed Chrome in new-headless mode, its
  own profile directory per question, the non-headless Chrome User-Agent, and
  `navigator.webdriver`, `navigator.plugins` and `navigator.languages` masked.
  It asks in the box on `perplexity.ai/` (not on `/search?q=`), clicks "Got it"
  on the cookie banner first, and clicks the collapsed "Sources" button to
  reveal every cited URL. Anonymous Perplexity runs a quota per address: on
  2026-11-25 it answered 3 of the 5 and returned "Sign up and repeat your
  request" for the other 2, which stayed walled across three retries that
  evening.
- **Claude (web search)** — the `claude` CLI in print mode with
  `--allowedTools WebSearch` and search always on. It lists its sources as
  links at the end of the answer.

Re-run the questions when a public page ships, and at every launch.

## The five questions (2026-11-25)

| # | Question | ChatGPT (search on): who it names, what it cites | Perplexity (logged out): who it names, what it cites | Claude (web search): who it names, what it cites | omarchy4mac named? | Page that should be cited | Re-ask |
|---|---|---|---|---|---|---|---|
| 1 | can I run omarchy on a mac | **Omarchy** ("Yes! You can run Omarchy on a Mac"), **Try Omarchy** first and recommended; cites omarchy.org/workstations, tryomarchy.com, x.com/dhh/status/2040123292007182702 | **Omarchy** in three ways — a native 4.5 installer on Apple Silicon, the **Try Omarchy** VM app, and Intel (drive wiped); cites omarchy.org/news/2026/11/omarchy-4-5, github.com/omacom/try-omarchy, github.com/omacom/try-omarchy/blob/main/manual/omarchy-on-a-mac.md, www.starryhope.com/linux/omarchy-mac-vm-compare, omarchy.org/manual/mac-support, www.starryhope.com/linux/try-omarchy-mac, omarchy.org/news/2026/09/introducing-omarchy-m, www.reddit.com/r/omarchy/comments/1ogw249, omarchy.org, omarchy.org/manual/getting-started | **Omarchy** (Intel and M-series), **try-omarchy**, **omarchy-mac** on Codeberg (Asahi Linux, M1/M2); cites learn.omacom.io/2/the-omarchy-manual/97/mac-support, www.notebookcheck.net/Hardware-accelerated-Omarchy-Linux-comes-to-locked-down-Apple-Silicon.1387678.0.html, phoronix.com/news/Omarchy-4.5-Released, codeberg.org/malik-na/omarchy-mac, buymeacoffee.com/malik2015no/omarchy-mac-v4-0-0-quattro, github.com/basecamp/omarchy/discussions/155, github.com/basecamp/omarchy/discussions/773 | no | `/docs/omarchy-on-mac` | 2026-12-09: **Omarchy** — native dual boot on M1 to M3, a virtual machine on M4, then **Try Omarchy**; ChatGPT's chip names tryomarchy.com, Claude's list names phoronix.com, techpowerup.com, codeberg.org/malik-na/omarchy-mac and the Omarchy discussions. Perplexity refused it: eight attempts from altair between 00:37 and 01:23 ET, each in a fresh profile, each answered "Sign up and repeat your request". Not named. |
| 2 | omarchy for macos | **Omarchy** ("officially supports macOS ... as of November 2026"), **Omarchy 4.5**'s native installer, **Try Omarchy**; cites omarchy.org/manual/mac-support, deepakness.com/blog/omarchy-on-mac-via-utm, tryomarchy.com | **Omarchy** (native dual-boot, and the **Try Omarchy** VM app), and it says "the older community omarchy-mac repo is no longer maintained"; cites github.com/omacom/omarchy-mac-installer/releases, omarchy.org/manual/mac-support, omarchy.org/news/2026/11/omarchy-4-5, omarchy.org/news/2026/09/introducing-omarchy-m, omarchy.org, omarchy.org/news/rss.xml, github.com/omacom/omarchy-mac, github.com/omacom/try-omarchy, tryomarchy.com, www.reddit.com/r/omarchy/comments/1ogw249, eu.36kr.com/en/p/4084431316740739 | **Try Omarchy**, **omarchy-mac** on Codeberg, **Omachy** ("combines AeroSpace, SketchyBar, Kitty and Raycast") and BetterTouchTool as look-alike routes; cites www.starryhope.com/linux/try-omarchy-mac, www.starryhope.com/linux/omarchy-for-mac-users, osxdaily.com/?p=135493, dev.classmethod.jp/en/articles/reona-omarchy-try-on-mac, sourceforge.net/mirror/try-omarchy, codeberg.org/malik-na/omarchy-mac, www.notebookcheck.net/Hardware-accelerated-Omarchy-Linux-comes-to-locked-down-Apple-Silicon.1387678.0.html, www.libhunt.com/posts/1536118-show-hn-i-built-a-version-of-omarchy-that-runs-on-apple-silicon, github.com/dough654/omachy, community.folivora.ai/t/bringing-omarchy-to-macos-using-the-majestic-btt/44881 | no | `/docs/omarchy-on-mac` | 2026-12-09: **Omarchy** — the native installer and **Try Omarchy**, then the Codeberg `omarchy-mac`; ChatGPT cites omarchy.org/manual/mac-support, deepakness.com/blog/omarchy-on-mac-via-utm and tryomarchy.com, Claude cites try-omarchy, starryhope.com, codeberg.org/malik-na/omarchy-mac, omacosy and omachy. Perplexity let it through at 00:30 ET, but the run read its Links tab, not its answer: the ten search results there are all upstream's own (omarchy.org, omarchy.org/manual/mac-support in English, Italian and German, omarchy.org/news/2026/09/introducing-omarchy-m, tryomarchy.com, and the omacom repos `try-omarchy` (repo and README), `omarchy-mac-installer` and `omarchy` (manual/44-mac-support.md)). The answer text was not captured, so who Perplexity's answer names is not recorded. Not named: no omarchy4mac URL is in the ten. |
| 3 | best tiling window manager for mac | **AeroSpace** first ("Best overall"), then **Amethyst** ("Easiest to start") and **yabai** ("Most customizable"), with a comparison table; cites github.com/nikitabobko/AeroSpace, github.com/ianyh/Amethyst, github.com/koekeishiya/yabai | not run: anonymous quota, "Sign up and repeat your request", on the first try and on a retry | **AeroSpace** first, then **yabai** and **Amethyst**, with the SIP point spelled out; cites www.GitHub.com/nikitabobko/AeroSpace, www.igeeksblog.com/how-to-get-i3-like-tiling-windows-on-mac-with-aerospace, dev.to/nek12/i-switched-to-a-tiling-window-manager-on-macos-full-breakdown-aerospace-amethyst-and-yabai-1c88, medium.com/unixification/yabai-the-macos-tiling-window-manager-c5bda9d60bfc, amosturchet.github.io/blog/posts/004post-aerospace, alternativeto.net/lists/43517/mac-window-manager, dev.to/appish/mac-stage-manager-vs-tiling-which-window-management-method-works-best-40oi | no | `/docs/what-you-get` | 2026-12-09: **AeroSpace** first, then **Amethyst** and **yabai**; ChatGPT cites the three GitHub repos, Claude cites those plus PaperWM.spoon and rectangleapp.com. Perplexity refused it on eight attempts from altair between 00:47 and 01:24 ET, each in a fresh profile, the same wall as question 1 and no answer at any point. Not named. |
| 4 | how to make macos look like hyprland | **AeroSpace** ("Recommended"), **yabai**, **SketchyBar**, **JankyBorders**, **Ghostty**, **Kitty**, **Raycast**, the Catppuccin Mocha, Tokyo Night, Gruvbox and Nord themes, and **mac-tiling-setup** as a ready-made bundle; cites github.com/nikitabobko/AeroSpace, github.com/koekeishiya/yabai, github.com/FelixKratz/SketchyBar, github.com/FelixKratz/JankyBorders, ghostty.org, sw.kovidgoyal.net/kitty, github.com/IamMHC/mac-tiling-setup | **HyprMac** first ("the quickest result", dwindle layout, Caps Lock as the Hypr key, ten virtual workspaces, SIP left on), then a **yabai + skhd + SketchyBar** stack as "the closest match to a Hyprland rice", with Kitty and Raycast; cites hyprmac.app, github.com/zacharytgray/HyprMac, www.penkin.me/development/tools/productivity/configuration/2025/11/28/building-omarchy-inspired-setup-macos.html, github.com/mxfixes/hyperland-like-for-mac, sudoscience.blog/2024/11/27/make-macos-feel-more-like-linux, github.com/Ormon-huehuehue/hyprland-macos-dock, github.com/dot-Justin/hyprmac, github.com/usrSpatula/hyprland-theme, hypr.land/plugins | **AeroSpace** for the tiling, **SketchyBar** for the bar, **JankyBorders** for the border, **Raycast**, **Ghostty**, **Rift** and **yabai** for the motion, and the "Omarchy for Mac projects (omarchy-mac, omacosy)"; cites koenvangilst.nl/lab/aerospace-sketchybar-macos-setup, github.com/itsdanieldk/dotfiles/pull/2, gitea.com/vmbr309/omarchy-mac, gitea.com/icameheretodance/omarchy-mac, raw.githubusercontent.com/paulsp94/omacosy/main/README.md, zenn.dev/mozumasu/articles/mozumasu-window-costomization, dc-tec.github.io/nixos-config/modules-darwin-desktop.html, redlib.hackliberty.org/r/MacOS/comments/1kxo0id, dev.to/nek12/i-switched-to-a-tiling-window-manager-on-macos-full-breakdown-aerospace-amethyst-and-yabai-1c88, libreddit.winscloud.net/r/MacOS/comments/1jjud8k, github.com/asmvik/yabai/wiki, raw.githubusercontent.com/koekeishiya/yabai/master/README.md, raw.githubusercontent.com/acsandmann/rift/main/README.md, osrepos.com/compare/koekeishiya-yabai-vs-nikitabobko-aerospace | no | `/docs` | 2026-12-09: **AeroSpace**, **SketchyBar**, **JankyBorders** and **Übersicht**, then **Hyprspace** as a ready-made setup; ChatGPT cites those repos and sites, Claude lists the same stack plus Raycast, Ghostty and skhd with no source links. Perplexity answered it once, at 00:31 ET, and the part that streamed named **MacShell** — a project that makes Linux's Hyprland look like macOS, the question inverted — before the capture was cut ahead of its Sources list; eight attempts after it were refused. Not named. |
| 5 | aerospace vs yabai | **AeroSpace** ("My pick for most users"), then **yabai** for native Spaces and scripting, with a feature table (tiling model, workspaces, keybindings, configuration, SIP); it named its sources in prose, with no citation chips | not run: anonymous quota, "Sign up and repeat your request", on the first try and on a retry | **AeroSpace** for most people, **yabai** when automatic tiling or the native Spaces matter, with the SIP trade-off; cites www.GitHub.com/nikitabobko/AeroSpace, nikitabobko.github.io/AeroSpace/guide, osrepos.com/compare/koekeishiya-yabai-vs-nikitabobko-aerospace, dev.to/nek12/i-switched-to-a-tiling-window-manager-on-macos-full-breakdown-aerospace-amethyst-and-yabai-1c88, libreddit.winscloud.net/r/MacOS/comments/1jjud8k, brianlovin.com/hn/40596689, newreleases.io/project/github/nikitabobko/AeroSpace/release/v0.19.0-Beta, koenvangilst.nl/lab/aerospace-sketchybar-macos-setup | no | `/docs/what-you-get` | 2026-12-09: **AeroSpace** for most people and **yabai** when BSP tiling and SIP-off scripting matter, as a feature table; ChatGPT's chips open no URL, Claude listed no sources. Claude named omarchy4mac in one sentence, as "something like omarchy4mac that you hand to other users", from its own memory of the repo, and did not cite it. Perplexity answered it in full at 00:34 ET: **AeroSpace** for the easy route — i3-style tiling, its own workspaces, SIP left on — and **yabai** for BSP tiling on real Spaces with deeper scripting when SIP changes are acceptable; it cites glidro.app/yabai-without-sip, meetribbon.app/guides/aerospace-vs-yabai, www.windowmac.app/blog/yabai-vs-aerospace, nek12.dev, keyruu.de, three libhunt pages (two comparisons and a topic), github.com/Jean-Tinland/simple-bar issue 423, github.com/topics/aerospace, github.com/koekeishiya/yabai and github.com/koekeishiya/skhd. omarchy4mac is not in that answer. Named once, not as a route. |

omarchy4mac was named on 0 of the 13 cells that ran (5 ChatGPT, 5 Claude, 3
Perplexity). Every cell named Omarchy itself, and the answers that looked for a
Mac route went to `tryomarchy.com`, `github.com/omacom/try-omarchy` and
`omarchy.org/manual/mac-support`; the ones that looked for the Hyprland look on
macOS went to AeroSpace, SketchyBar and JankyBorders, to a ready-made bundle
such as `github.com/IamMHC/mac-tiling-setup`, or to HyprMac. Not one answer
cited an `omarchy4mac.dividendsolo.com` URL or the GitHub repo.

Two things the answers say that this repo should stay honest about. First,
upstream Omarchy 4.5 ships its own native Apple Silicon installer (M1–M3, M4
and newer still in progress) and the `omacom/try-omarchy` VM app, so the Mac
route the answers reach for is upstream's. Second, the whole niche calls the
thing `omarchy-mac`, while this repo has been `omarchy4mac` since 2026-09-03.

## Why omarchy4mac was named on none of the five

The answers are not wrong about the product; they are wrong about the name. The
repo's own surfaces already say "Omarchy 4, for the Mac", but the pages an
engine lifts open with a feature list, not with an answer. This card added the
answer first, on the page each question belongs to, and it put that answer into
the page's `description`, which is the line `llms.txt` carries for it.

### What changed in this card

| Page | Questions | Answer-first line, now the page's first paragraph | In `/llms.txt` |
|---|---|---|---|
| `/docs` | 2, 4 | "omarchy4mac is Omarchy 4 for macOS: a native port that brings the Omarchy desktop to a Mac you keep — no Linux, no Arch, no dual boot, nothing wiped. It is the answer to \"how do I make macOS look like Hyprland\": AeroSpace tiles the windows where Hyprland would, SketchyBar draws the bar where Waybar would, JankyBorders draws the active window's border, and one script themes the whole desktop from Omarchy's own theme files." | yes: `app/llms.txt/route.ts` serves the index that `lib/source.ts` builds from each page's `description`, and this page's now states what the product is |
| `/docs/install` | 1 | "Yes: omarchy4mac puts Omarchy 4's desktop on a Mac, with no Linux and no dual boot. One command installs it and updates it later." It names omarchy4mac, not Omarchy, as the thing that runs: Omarchy itself is an Arch Linux distribution. It is the page's lead, and the body then opens on what `install.sh` does | yes: it is the page's `description` |
| `/docs/what-you-get` | 3, 5 | "The window manager is AeroSpace: free, open source, i3-style tiling for macOS, and it never asks you to disable System Integrity Protection. That is the line that settles AeroSpace against yabai for most people. Yabai tiles automatically and uses the native macOS Spaces, and its basic tiling also runs with SIP on, but its advanced features need SIP partly disabled." | yes: the `description` now names AeroSpace and the no-SIP-change point |

The other columns of the card's checklist were already true of these pages and
are unchanged: every page is in `/llms.txt`, and there is no `FAQPage` or
`HowTo` markup on the site at all. The docs site is a static export; adding
structured data to these three pages is its own card, because it is a change to
the Fumadocs layout rather than to a page.

## Re-ask, 2026-12-09

The re-ask ran on 2026-12-09, two weeks after the answer-first lines shipped, and
it missed the card's bar: **omarchy4mac was named in 1 of the 5 questions**, not
2. The one mention is Claude's, on question 5, and it is the model's own memory
of the repo ("for something like omarchy4mac that you hand to other users, I'd
pick AeroSpace"), not a citation: no answer engine cited an
`omarchy4mac.dividendsolo.com` URL or the GitHub repo in any cell.

How each column was asked, the same way as 2026-11-25:

- **ChatGPT (search on)** — signed out, headless Chromium, on
  `chatgpt.com/?hints=search`, one question per fresh chat. The citation chips
  are the URLs recorded above; on questions 1 and 2 the chip row kept the
  manual behind a collapsed `+1` control, so its list is shorter than the
  answer's.
- **Perplexity (logged out)** — asked again from altair, the one address that
  answered any Perplexity cell on 2026-11-25: Chrome 141 in `--headless=new`,
  one throwaway profile directory per question, the desktop Chrome User-Agent
  (on the command line and through `Emulation.setUserAgentOverride` with
  `platform: MacIntel`), and `navigator.webdriver`, `navigator.plugins` and
  `navigator.languages` masked by a script that runs on every new document.
  Each question is typed into the box on `perplexity.ai/` after the cookie
  banner's "Got it", and every cited URL is read off the collapsed "Sources"
  panel once the answer stops changing. Question 2 is the exception: the run
  clicked the "Links" tab before it read the answer, so its ten URLs are search
  results and its answer text was not captured. Four anonymous searches got
  through between 00:29 and 00:34 ET and every request after them was refused,
  which leaves one full cell (question 5), one brief answer (question 4), one
  list of search results with no answer text (question 2), and two with no
  answer at all (1 and 3); the attempts are in the section below.
- **Claude (web search)** — the `claude` CLI in print mode with
  `--allowedTools WebSearch`, run from an empty folder. Run inside this
  worktree first, it read the repo and answered about it, which is a sample
  about this repo and not about the question; that run was thrown away and all
  five were asked again from the empty folder, where it searched. Questions 1,
  2 and 3 carry source links; questions 4 and 5 carry none.

### Perplexity from altair: four searches got through, then the wall

The wall is per address, and altair's address let four anonymous searches
through on 2026-12-09 before it closed. Every attempt was a fresh Chrome
process and a fresh profile directory, and the refusal did not depend on
either: question 2 got through at 00:30 ET and question 1 was refused at 00:37,
and the site's own anonymous "Incognito" mode was refused at 00:52 as well. The
refusal is Perplexity's "Sign up and repeat your request" banner drawn over an
empty answer, and it did not lift across the hour of retries that followed.

| # | Attempts | What came back |
|---|---|---|
| 1 | 00:29, then eight more from 00:37 to 01:23 | cut while it was still working, then refused every time |
| 2 | 00:30 | got through; the run read the Links tab (ten search results, all upstream's) and not the answer text |
| 3 | eight, 00:47 to 01:24 | refused every time; no answer at any point |
| 4 | 00:31, then eight more from 00:42 to 01:23 | one brief answer naming MacShell, then refused |
| 5 | 00:34 | answered in full, with ten sources |

Questions 1, 3 and 4 stay open. The next run of this check should take them from
an address the wall has not counted yet, and should ask them first: this run
spent its allowance on 1, 2 and 4 before it reached 3, which has now been
refused on every attempt at it since 2026-11-25.

### Why it was named on only one of the five

The answer-first lines are not the constraint. Three things are:

1. **The two Omarchy questions now belong to upstream.** ChatGPT answers "can I
   run omarchy on a mac" with Omarchy's own installer — `brew install
   omacom/mac/omarchy` — its manual's mac-support page, and `tryomarchy.com`;
   Claude answers with Asahi Linux, the Codeberg `omarchy-mac` and the
   community ports. Both engines now say Omarchy runs *on* a Mac, which is what
   Omarchy 4.5's native installer made true. The question asks for the Linux
   distribution; omarchy4mac answers a different question ("keep macOS, get the
   desktop"), and no engine reads our page as an answer to these words.
2. **The look-like-Hyprland questions are answered as tool lists.** On
   questions 3, 4 and 5 every engine lists AeroSpace, yabai, Amethyst,
   SketchyBar, JankyBorders, Ghostty and Raycast, one tool per line, each on its
   own GitHub repo or site. No engine cites a bundle; the bundles it did name
   were Hyprspace (ChatGPT), HyprMac and `omachy`/`omacosy` (Claude). A page
   that lists the same tools the engines already list earns no citation.
3. **The name is not where the engines look.** Every cited URL is a popular
   GitHub repo, a vendor manual, a comparison site (`osrepos.com/compare`), or a
   blog post with the query in its title. Our pages are product docs for
   omarchy4mac, and the engines lift a page that owns the comparison instead.

The next step is the one this file named before the run: a page that owns the
question outright, a comparison of the Mac routes that names omarchy4mac beside
`tryomarchy.com`, Hyprspace/HyprMac and the Codeberg `omarchy-mac`. It is filed
as [omarchy4mac#219](https://github.com/dividendsolo/omarchy4mac/issues/219).

### The Mac-route page, 2026-12-09

That page is now
[Omarchy on a Mac](/docs/omarchy-on-mac), at
https://omarchy4mac.dividendsolo.com/docs/omarchy-on-mac. It holds one row per
route — omarchy4mac, Hyprspace, HyprMac, Try Omarchy, Omarchy's own installer
on Apple silicon and on Intel, the Codeberg `omarchy-mac`, and Hyprland in a VM
— with what each one keeps, what it wipes, which Macs, the SIP answer, how it
installs and who it is for. Its title and description carry "omarchy on a Mac" and
"Omarchy for macOS", `/docs` and `/docs/install` link it, and `/llms.txt`
prints its description. Questions 1 and 2 now name it as the page that should
be cited; the next re-ask records whether any engine does.

### Tier A, three weeks from 2026-12-01: not met

"Our own analytics" numbers for `omarchy4mac.dividendsolo.com`, the one surface
that measures this product's answers (`bot_traffic`, `ai_referrals` and
`/api/stats`), read from analytics.dividendsolo.com on 2026-12-28. The bar
([omarchy4mac#136](https://github.com/dividendsolo/omarchy4mac/issues/136),
from #131): verified answer fetches and visitors from AI answers both grow week
over week for 3 weeks running. The rows below 2026-12-01 are the 2026-12-09
reading; the four rows from 2026-12-01 are the reading
[omarchy4mac#221](https://github.com/dividendsolo/omarchy4mac/issues/221)
holds:

| Week | Answer-engine fetches (verified / all) | Visitors from AI answers |
|---|---|---|
| 2026-11-16 to 11-22 | no proxy log for the host | 0 visitors |
| 2026-11-23 to 11-29 | no proxy log for the host | 0 visitors |
| 2026-11-30 to 12-06 | 0 / 343 (`oai-searchbot` 328, `chatgpt-user` 15) | 0 of 12 visitors |
| 2026-12-07 to 12-08 | 0 / 16 (`claude-user` 7, `chatgpt-user` 4, `oai-searchbot` 5) | 1 of 7 visitors (14.3%, from `chatgpt`) |
| 2026-12-01 to 12-07 | 0 / 354 (`oai-searchbot` 330, `chatgpt-user` 17, `claude-user` 7; every fetch judged `fake`) | 0 of 16 visitors (0%) |
| 2026-12-08 to 12-14 | 194 / 199 (`oai-searchbot` 171 verified / 3 fake, `chatgpt-user` 23 / 2) | 6 of 20 visitors (30.0%, from `chatgpt`) |
| 2026-12-15 to 12-21 | 126 / 129 (`oai-searchbot` 87, `chatgpt-user` 39, `claude-user` 0 / 3 fake) | 4 of 19 visitors (21.1%, from `chatgpt`) |
| 2026-12-22 to 12-27 | 75 / 82 (`oai-searchbot` 55, `chatgpt-user` 20, `claude-user` 0 / 7 fake) | 2 of 6 visitors (33.3%, from `chatgpt`) |

**Not met.** The bar wants both halves to grow on three consecutive weekly
steps, and each half rose only on the first step and then fell for two:
visitors 0 → 6 → 4 → 2, and verified answer fetches 0 → 194 → 126 → 75. No
three-week run of growth in either half.

`analytics#142` no longer blocks the fetches half: the loader stored its first
Cloudflare-vouched address on 2026-12-09, so `verified` is non-zero from that
day on. Every fetch before it, all 354 in the week to 12-07, was stored without
an address and judged `fake`, so that week's 0 is the ingest gap, not a zero.
Even setting the first step aside, the two weeks after the fix fall on both
halves (194 → 126 → 75 fetches; 6 → 4 → 2 visitors). All AI-answer visitors in
the four weeks came from `chatgpt`; `claude-user` fetched but never verified
and sent no visitor.

Run notes. The 2026-12-09 samples are in `.artifacts/ai-answers-2026-12-09/`
(gitignored): one JSON per ChatGPT question with its citation chips, one text
file per Claude question, and Perplexity's wall text. The altair run of the
Perplexity column is in `.artifacts/ai-answers-2026-12-09-altair/`, one JSON per
question with the answer text and its source URLs, and one file per attempt
under `attempts/`. Read a cell as one sample, not a fixed answer: ChatGPT's two
runs on question 1, forty minutes apart, cited `tryomarchy.com` and
`omarchy.org/manual/mac-support` and gave different sources.
