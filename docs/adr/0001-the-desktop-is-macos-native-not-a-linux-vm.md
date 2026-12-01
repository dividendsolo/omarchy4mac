# The desktop is rebuilt from macOS tools, not run in a Linux VM

Omarchy 4 is Arch, Hyprland and Quickshell. This port builds none of that on a
Mac: AeroSpace tiles the windows, SketchyBar draws the bar, JankyBorders draws
the borders, and Hammerspoon holds the menu, the keybinding overlay, the
choosers and the console. `bin/theme` reads Omarchy's own theme definitions
and writes them into the Mac's own apps. The product is the desktop a Mac
already has, with Omarchy's behaviour on top: no Linux, no Arch, no dual boot,
nothing wiped, and the Mac's own applications stay tiled with everything else.

Running Hyprland on the Mac was never the shape of it. Hyprland is a Wayland
compositor, Wayland is Linux's display protocol, and macOS is not Linux, so
"Omarchy on a Mac" is either Linux on the Mac or a rebuild with the tools
macOS has. This repo is the rebuild, and the rebuild has a ceiling that is
written down rather than argued about. The v4 shell (bar, menu, panels,
notifications, lock, OSD) is one Quickshell process on Wayland layer-shell;
SketchyBar and Hammerspoon can imitate the bar and the menu tree, and cannot
imitate the panels, the lock screen or the OSD. `docs/parity-v4.md` scores the
port against Omarchy v4.5.0 at 75%: 29 matched, 5 partial, 8 not portable, out
of 42 scored.

The consequence to keep: a v4 behaviour with no macOS equivalent is marked not
portable and left alone, never faked. A half-working imitation of a Quickshell
panel is worse than a missing one, because the reader cannot tell which one
they have.
