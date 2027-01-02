# Fury Guide 2 HUD

The [Fury Guide](../guide/README.md) with stance dancing and its Next press
following two sources: [fury.dskn.dev](https://fury.dskn.dev/) (dual wield,
v1.0.185) on one target, and the
[mobalytics WoW Forever Fury guide](https://mobalytics.gg/wow-forever/classes/fury-warrior-guide)
on two or more. It's part of the [Warrior HUD](../README.md) import, in the same
spot as the Guide. The Guide ships with Load: Never while Guide 2 is on; to
switch back, select a group in `/fa` and tick or untick **Never** under Load.

## Priority

| Situation | Next press, in order |
| --- | --- |
| One target | Overpower, Spearing Strike, Whirlwind, Bloodthirst, then Reckless Swings and Berserker Rage (left slot). Heroic Strike at 35+ rage (right slot) |
| One target, Execute usable | Whirlwind, Execute. Reckless Swings or Overpower only while you can't afford Execute. No Heroic Strike |
| 2+ enemies | Whirlwind, Overpower, Spearing Strike, Bloodthirst, Reckless Swings, Berserker Rage. Cleave at 30+ rage |
| 2+ enemies, Execute usable | Whirlwind, Overpower, Reckless Swings (left slot), Execute |

The switch between one target and 2+ uses the enemy count from in-combat enemy
nameplates, as the Cleave cue does. **Enemy nameplates must be on.**

## Stance dancing

Overpower (after the target dodges), Spearing Strike and Rend need Battle Stance.

- For Overpower and Spearing Strike the right slot shows **Battle Stance**
  first, and the Next icon stays grey until you've swapped.
- A swap is only suggested at 35 rage or less, because it keeps only 25 rage.
  Above that the next best press shows instead. On 2+ enemies Spearing Strike
  has no rage limit.
- Once you're in Battle Stance, a usable Overpower or Spearing Strike comes
  first. As soon as nothing needs Battle Stance, **Berserker Stance** shows.
- **Spearing Strike** on one target is worth a swap only when neither Whirlwind
  nor Bloodthirst is ready. fury.dskn.dev also wants both at least 1.5 seconds
  away, but cooldown times are hidden in combat. It only shows if you have the
  talent.
- **Rend** isn't in the Next row. Its icon right of Sunder Armor lights up and
  glows when it's worth pressing: one target, outside the Execute phase, it has
  run out and nothing better than Reckless Swings is ready, at 35 rage or less
  if you'd have to swap. Already in Battle Stance, 15 seconds left is fine too.
- Debuffs can't be read for this in combat, so Rend is timed from your own cast
  on that target (21 seconds at max rank). A Rend that was dodged or missed
  still counts as cast for the glow. The check or X shows the real debuff.
- In the Execute phase above 25 rage, the Berserker Stance hint waits. Press
  Execute once more before swapping back. On 2+ enemies it doesn't wait when
  Whirlwind is ready.
- Overpower is detected from the combo point a dodge gives you, open for 5
  seconds. SpellActivationOverlay uses the same method on Forever.

## Also new

| Where | What it shows |
| --- | --- |
| Right of Sunder Armor | Rend on the target: a green check while up, a red X (and a dimmed icon) while missing, full colour with a glow when it's worth pressing (see above). Battle Shout: shown with a red X only while it's missing, glowing in combat |
| Death Wish, Recklessness | On a boss, an orange glow under 30% (Death Wish) or 15% (Recklessness) boss health. This stands in for mobalytics' "30 / 15 seconds before the fight ends". A boss means a skull-level or world-boss target, or an encounter in progress. On trash only the BURST glows apply, as before |

## Not included

- **Hamstring with Windfury:** worth about 1.6% with a Windfury Totem, as a
  filler when nothing else is ready. Windfury is a weapon effect, not a buff the HUD
  can see.
- **Mighty Rage Potion at 20 s left on Death Wish:** use it with the Death
  Wish boss glow.
- **Berserker Rage "if your next swing is more than 1.5 s away":** the HUD
  can't see the swing timer.

## Checked against the sources

Compared with fury.dskn.dev's own next-button code over simulated one-target
fights, and with the wowsims Fury rotation (default Orc setup, same cooldown
timing on both sides): within about 0.1% of its DPS on one target without
Windfury, and about 0.6 to 2% behind on groups. This tests the rules, not the icons in
game.

Built by `tools/guide2.lua`, after `furyvr.lua`.
