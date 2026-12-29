# Warrior HUD Lite

The [Warrior HUD](../README.md) without glows or cues: the same layout, bars,
cooldown lanes, fades, stance icon, Sunder stack count and proc lane, but
nothing lights up to tell you what to press.

Import [`import.txt`](import.txt) the same way as the full HUD (`/fa`,
**Import**, paste, then `/reload`). Its auras have their own names
("Warrior HUD Lite", "Fury Lite", "Prot Lite"), so it won't clash with the full
HUD. Use one or the other, not both at once, because they sit in the same spot.

It's built from the full HUD with
`luajit tools/lite.lua <libdir> import.txt > lite/import.txt`, so rebuild it
after changing the full HUD.
