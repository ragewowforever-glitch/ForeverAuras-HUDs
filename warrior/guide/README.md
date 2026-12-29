# Fury Guide HUD

A simpler Fury HUD that tells you what to press, plus your bars and big
cooldowns. It's part of the [Warrior HUD](../README.md) import. This folder's
[import.txt](import.txt) is the Guide on its own.

From top to bottom:

| Part | What it shows |
| --- | --- |
| Next Steps | The Next press icon, with the rage boosters on its left and the Berserker Stance hint or Heroic Strike / Cleave reminder on its right ([details](../fury/README.md)) |
| Procs & Burst | Enrage, Flurry and Crusader icons, and **BURST** while Crusader and Enrage are both up |
| Resource Bars | Health and rage, just under the proc lane |
| Cooldowns | 36px icons under the bars: current stance at the left edge; Blood Fury, Death Wish, Retaliation, Recklessness centred (Death Wish and Blood Fury glow with BURST); Sunder Armor with its stack count and cues at the right edge |

It sits in the same spot as the Fury Overview HUD, so switch one off: in
`/fa`, select its group and tick **Never** under Load (on a group it applies to
everything in it).

Built from the Fury string by `tools/guide.lua`.
