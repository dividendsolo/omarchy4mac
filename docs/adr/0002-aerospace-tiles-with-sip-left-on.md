# AeroSpace tiles the windows, and SIP stays on

AeroSpace is the tiler. It is free and open source, its model is i3's, and it
never asks anyone to disable System Integrity Protection. That last point
settles it against yabai, whose advanced features need SIP partly off: a
desktop installed by one `curl | bash` cannot ask a stranger to weaken their
Mac's security for finer window control. The other names a reader will reach
for, Amethyst and Rectangle, do not speak that model, and every key in this
repo is written in it.

The bill arrives in what AeroSpace does not have: no groups, no scratchpad, no
pin, no per-window opacity, and no gap toggle at runtime. Those v4 keys have
no port here, and `docs/parity-v4.md` lists them as such. What is left is the
workspace model this repo does ship: five workspaces in total, not five per
monitor. `alt-N` goes to workspace N on whatever monitor holds it, and
`cmd-shift-N` moves the window there, so the keys match the numbers on the
bar. A per-monitor count was tried and removed on 2026-11-24: it sent `alt-1`
to workspace 2 on the right monitor and 4 on the laptop.
