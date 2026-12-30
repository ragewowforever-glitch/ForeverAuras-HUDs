# Fury Guide HUD

A simpler Fury HUD that tells you what to press, plus your bars and big
cooldowns. It's part of the [Warrior HUD](../README.md) import. This folder's
[import.txt](import.txt) is the Guide on its own.

From top to bottom:

| Part | What it shows |
| --- | --- |
| Next Steps | 54px (a bit smaller than in the Overview): the Next press icon, with the rage boosters on its left and the Berserker Stance hint or Heroic Strike / Cleave reminder on its right ([details](../fury/README.md)) |
| Procs & Burst | Enrage, Flurry and Crusader icons (37px, a bit bigger than in the Overview), and **BURST** while Crusader and Enrage are both up |
| Resource Bars | Health and rage. On their left, from the bars out: current stance, Victory Rush (only while usable, yellow glow in combat), Bloodrage (red glow when ready under 90 rage). On their right: Sunder Armor (stack count and cues) |
| Cooldowns | Under the bars, a centred row of 36px icons: Blood Fury, Death Wish, Retaliation, Recklessness. Death Wish and Blood Fury glow with BURST |

It sits in the same spot as the Fury Overview HUD, so switch one off: in
`/fa`, select its group and tick **Never** under Load (on a group it applies to
everything in it).

Built from the Fury string by `tools/guide.lua`.
