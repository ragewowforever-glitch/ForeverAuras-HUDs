# Warrior HUD Lite

The [Warrior HUD](../README.md) without glows and without the Fury Guide HUD: the same layout, bars,
cooldown lanes, fades, stance icon, Sunder stack count and proc lane, but
nothing lights up to tell you what to press.

The one cue it keeps is the **filler cue**: a split icon, Heroic Strike in the
top-left half and Cleave in the bottom-right half, in the middle slot of the
ability lane. It shows when you have the rage for a filler, neither is queued
and (Fury) Execute isn't usable. You pick which one to press. Thresholds:

| Spec | Rage |
|---|---|
| Fury, in a raid | 50 |
| Fury, elsewhere | 65 |
| Protection | 20 |

Once you queue Heroic Strike or Cleave, the split icon goes away.

Import [`import.txt`](import.txt) the same way as the full HUD (`/fa`,
**Import**, paste, then `/reload`). Its auras have their own names
("Warrior HUD Lite", "Fury Lite", "Prot Lite"), so it won't clash with the full
HUD. Use one or the other, not both at once, because they sit in the same spot.

It's built from the full HUD with
`luajit tools/lite.lua <libdir> import.txt > lite/import.txt`, so rebuild it
after changing the full HUD.
