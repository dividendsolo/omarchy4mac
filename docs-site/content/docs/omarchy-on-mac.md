---
title: "Omarchy on a Mac: every route, side by side"
description: "Omarchy for macOS, seven ways compared: omarchy4mac, Hyprspace, HyprMac, Try Omarchy, Omarchy's installer, Asahi Linux and a plain VM, and what each keeps."
---

![The finished omarchy4mac desktop: Omarchy's bar across the top with five workspaces, the clock, the weather and the tokyo-night theme, over a rocket-launch wallpaper](/omarchy4mac-desktop.webp)

Omarchy does not run on macOS. It is an Arch Linux distribution with Hyprland
on top, and there is no macOS build of it. So "Omarchy on a Mac", "Omarchy for
macOS" and "how do I make macOS look like Hyprland" are one question. Its
answer is one of seven routes, and no two of them give you the same machine.

Three of the seven keep macOS and put a Hyprland-style tiling desktop on it,
and omarchy4mac is the one of those three with Omarchy's own themes, menus and
keys. Two run Omarchy itself on the Mac, and two run a whole Linux desktop
beside macOS. The table is the whole comparison; the sections below give each
route's install command and say what it feels like.

| Route | What it keeps | What it wipes | Which Macs | SIP | Install | Who it is for |
|---|---|---|---|---|---|---|
| [**omarchy4mac**](/docs) | macOS, your apps, your files; SIP stays on | Nothing | Apple silicon and Intel | On | One script | You want Omarchy's desktop and your Mac, today |
| [**Hyprspace**](https://hyprspace.net) | macOS; SIP stays on | Nothing | Any Mac that runs AeroSpace | On | Homebrew | A dwindle tiling setup with the bar and borders already tuned, and no Omarchy themes |
| [**HyprMac**](https://hyprmac.app) | macOS; SIP stays on | Nothing | macOS 13 or later, Apple silicon and Intel | On | Homebrew | One Hypr key, ten workspaces, and settings instead of a config file |
| [**Try Omarchy**](https://tryomarchy.com) | macOS and its apps, running beside Omarchy in a window | Nothing; about 15 GB of disk | Apple silicon, macOS 15 or later | On | A DMG | The real Omarchy desktop to try before you commit to any of the others |
| [**Omarchy for Apple silicon**](https://omarchy.org/manual/mac-support) | macOS, on its own partition; you pick one at boot | Nothing on purpose; the macOS partition is shrunk, and the Omarchy disk has no recovery key | M1 to M3, and the MacBook Neo; M4 in testing | Not a macOS install | Homebrew | Omarchy proper, beside macOS, with no Linux admin work |
| [**Omarchy on an Intel Mac**](https://omarchy.org/manual/mac-support) | Nothing of macOS | The whole drive; macOS is not bootable afterwards | Intel Macs | Secure Boot has to be off | A USB stick | A spare Intel Mac you can hand to Linux entirely |
| [**omarchy-mac**](https://codeberg.org/malik-na/omarchy-mac) | macOS, by dual boot; Asahi needs the Mac's own macOS to stay | Nothing; Linux takes about 50 GB | M1 and M2 family | Not a macOS install | Asahi, then a script | Arch and Hyprland on Apple silicon, with the setup scripted |
| [**Hyprland in a VM**](https://mac.getutm.app) | macOS and every app; the Linux desktop is a disk image | Nothing | Apple silicon and Intel with UTM; Apple silicon with Lume | On | Homebrew, then Linux | A Linux desktop to test in, or a build box that is not your Mac |

Two notes the table cannot hold. Secure Boot and hibernation are not available
on Apple silicon, so there is no Secure Boot switch there; on an Intel Mac
there is one, and the installer needs it off. And omarchy4mac's Intel paths are
in the repo, but the port has not yet been run on a real Intel Mac.

## omarchy4mac: the port

omarchy4mac rebuilds the parts of Omarchy that matter with tools macOS already
has: AeroSpace tiles the windows where Hyprland would, SketchyBar draws the bar
where Waybar would, JankyBorders draws the focused window's border, and
Hammerspoon holds the keys and the menus. The themes come from Omarchy's own
files, synced from its repository, so a theme switch reaches the terminal, the
editor, the bar and the wallpaper at once.

```sh
curl -fsSL https://raw.githubusercontent.com/dividendsolo/omarchy4mac/main/install.sh | bash
```

Nothing is installed of Arch or Linux, SIP stays on, and `uninstall.sh` puts
the Mac back. The trade is the same one a port always makes: the keybindings,
the workspace model and the look are Omarchy's, and the compositor underneath
is not. [How close is this to real Omarchy?](/docs/parity) scores it item by
item.

The other two macOS routes answer a narrower question. [Hyprspace](https://hyprspace.net)
is a fork of AeroSpace that comes with dwindle layouts, SketchyBar and
JankyBorders configured, in plain TOML:

```sh
brew tap PeachlifeAB/tap && brew install --cask hyprspace && hyprspace init
```

[HyprMac](https://hyprmac.app) is its
own tiling app: Caps Lock becomes the Hypr key, ten workspaces, a scratchpad,
and a settings window rather than a config file:

```sh
brew install --cask hyprmac
```

Both are a tiler and a bar on
macOS. Neither brings Omarchy's themes, menus or command set.

## Omarchy itself, by upstream

[Try Omarchy](https://tryomarchy.com) is Omacom's own VM app: download the DMG,
drag it to Applications, and the first launch fetches Omarchy and starts it in
a window, with a shared clipboard and an optional shared folder. It is the full
desktop, kept between sessions, on Apple silicon with macOS 15 or later; Intel
Macs are not supported. The browser demo at tryomarchy.dev is a lighter preview
that resets at the end of each visit.

The [Apple silicon installer](https://omarchy.org/manual/mac-support) is the
other route: it installs Omarchy next to macOS from macOS itself, with Homebrew
and no USB stick, and shrinks the macOS partition to make room. You choose
between the two at startup. It runs on M1 to M3 and the MacBook Neo, and M4
support is in testing.

```sh
brew install omacom/mac/omarchy
```

On an Intel Mac the same manual says the opposite: Omarchy has to be the only
system on the drive, the drive is wiped, and macOS stops being bootable. Read
that page before you start; it lists which Intel models work and what does not.

## Linux beside macOS

[omarchy-mac](https://codeberg.org/malik-na/omarchy-mac) installs Asahi Linux
on an M1 or M2 Mac, then Omarchy on top of it, in two commands, with full-disk
encryption. The first command runs from macOS and installs Asahi; the second
runs inside the new Arch system, and the Codeberg page has it:

```sh
curl https://asahi-alarm.org/installer-bootstrap.sh | sh
```

Asahi dual boots and needs the Mac's own macOS to stay, because the
installer and its firmware updates run from it; macOS apps do not follow you
into it. The Codeberg page says it is a backup of the project, whose home is
[github.com/omarchy-mac/omarchy-mac](https://github.com/omarchy-mac/omarchy-mac).

A plain [virtual machine](https://mac.getutm.app) is the other way to get
Hyprland on a Mac: install a Linux distribution in UTM, then Hyprland the way
you would on a PC.

```sh
brew install --cask utm
```

UTM is free and open source, runs on Apple silicon and Intel,
and keeps the Linux desktop in a window. Lume does the same on Apple silicon
with a command-line tool.

## Which one to pick

- You want Omarchy's desktop and your own Mac, working today: install
  omarchy4mac, and [uninstall](/docs/uninstall) if you disagree.
- You want a tiler and a bar, not Omarchy's full desktop: try Hyprspace or
  HyprMac, which take one Homebrew command.
- You want to see the real Omarchy before you change anything: Try Omarchy.
- You want Omarchy as the operating system, on a Mac you can give to it:
  upstream's installer on Apple silicon, and on an Intel Mac only if the drive
  is expendable.

[Hyprland on a Mac](/docs/hyprland-on-mac) is the same question from the
compositor's side: what runs, and what has no port.
