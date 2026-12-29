# Fury Guide HUD

A simpler Fury HUD that tells you what to press, plus your bars and big
cooldowns. Import [import.txt](import.txt).

From top to bottom:

| Part | What it shows |
| --- | --- |
| Next Steps | The Next press icon, with the rage boosters on its left and the Berserker Stance hint or Heroic Strike / Cleave reminder on its right ([details](../fury/README.md)) |
| Procs & Burst | Enrage, Flurry and Crusader icons, and **BURST** while Crusader and Enrage are both up |
| Resource Bars | Health and rage, just under the proc lane |
| Cooldowns | 36px icons: current stance, then Blood Fury, Death Wish, Retaliation, Recklessness. Death Wish and Blood Fury glow with BURST |

It sits in the same spot as the [Warrior HUD](../README.md), so use one or the
other: in `/fa`, set the one you don't want to **Never** under Load (on its top
group, which applies to everything in it). Its names all say "Fury Guide", so
both can be imported side by side.

Built from the Fury string by `tools/guide.lua`.
