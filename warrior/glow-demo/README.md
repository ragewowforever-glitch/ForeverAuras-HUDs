# Glow demo

A grid of always-on sample icons, one per glow style, thickness and speed, each
labeled underneath, to choose the glow used in the [Warrior HUD](../README.md).
Import [`import.txt`](import.txt) (`/fa`, **Import**, paste). It shows above
your character, in and out of combat. Delete the "Warrior HUD Glow Demo" group
in `/fa` when you're done.

| Row | Samples |
|---|---|
| Pixel, by thickness | 1, 2 (current), 3, 4, 5 px |
| Pixel, by lines (3px) | 4 long, 8 medium, 12 short, 16 dots, 3px with border |
| Pixel, by speed (3px) | very slow to very fast |
| Button glow and Proc glow | the old button glow (normal, slow), Proc with or without the opening burst, slow Proc |
| Autocast shine | 1x, 1.5x, 2x sparkles, 4 sparkles, fast |
| Colours | red, yellow and turquoise Pixel 3px, turquoise Proc, red shine |

Built with `luajit tools/glowdemo.lua <libdir> import.txt > glow-demo/import.txt`.
