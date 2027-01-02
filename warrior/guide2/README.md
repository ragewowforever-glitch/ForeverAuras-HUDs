# Fury Guide 2 HUD

The [Fury Guide](../guide/README.md) with its Next press following the
[mobalytics WoW Forever Fury guide](https://mobalytics.gg/wow-forever/classes/fury-warrior-guide),
stance dancing included. [fury.dskn.dev](https://fury.dskn.dev/) plays the same
rotation. It's part of the [Warrior HUD](../README.md) import, in the same spot
as the Guide. The Guide ships with Load: Never while Guide 2 is on; to switch
back, select a group in `/fa` and tick or untick **Never** under Load.

## Priority

| Phase | Next press, in order |
| --- | --- |
| Single target | Whirlwind, Overpower, Bloodthirst, Spearing Strike, Rend when it has run out, then Reckless Swings and Berserker Rage (left slot), Heroic Strike at 60+ rage (right slot) |
| Execute (Execute usable) | Overpower, Reckless Swings (left slot), Execute, Berserker Rage only while Execute can't be pressed. No Whirlwind or Bloodthirst |
| 2+ enemies | Whirlwind, Overpower, Spearing Strike, Bloodthirst, Reckless Swings, Berserker Rage, Cleave at 30+ rage |

## Stance dancing

Overpower (after the boss dodges), Spearing Strike and Rend need Battle Stance.

- The right slot shows **Battle Stance** first, and the Next icon stays grey
  until you've swapped.
- Overpower is only suggested at 40 rage or less, because the swap keeps only
  25 rage. Above that, Overpower and the Battle Stance hint fade out, and
  what's under them shows instead, usually Bloodthirst and Heroic Strike.
- Once you're in Battle Stance, a usable Overpower or Spearing Strike comes
  first. Then **Berserker Stance** shows when Whirlwind or Berserker Rage is
  ready.
- In the Execute phase above 25 rage, the Berserker Stance hint waits. Press
  Execute once more before swapping back.
- Overpower is detected from the combo point a dodge gives you, open for 5
  seconds. SpellActivationOverlay uses the same method on Forever.
- Spearing Strike only shows if you have the talent.
- **Rend** shows when it has run out and nothing above it is ready: at 40 rage
  or less, or at any rage once you're in Battle Stance. Not with 2+ enemies or
  in the Execute phase.
- Debuffs can't be read for this in combat, so Rend is timed from your own cast
  on that target (21 seconds at max rank). A Rend that was dodged or missed
  still counts as cast. The check next to Sunder Armor shows the real debuff.

## Also new

| Where | What it shows |
| --- | --- |
| Right of Sunder Armor | Rend on the target: a green check while up, a red X (and a dimmed icon) while missing. Battle Shout: shown with a red X only while it's missing |
| Death Wish, Recklessness | On a boss, an orange glow under 30% (Death Wish) or 15% (Recklessness) boss health. This stands in for the guide's "30 / 15 seconds before the fight ends". A boss means a skull-level or world-boss target, or an encounter in progress. On trash only the BURST glows apply, as before |

## Not included

- **Hamstring with Windfury:** Windfury is a weapon effect, not a buff the HUD
  can see.
- **Mighty Rage Potion at 20 s left on Death Wish:** use it with the Death
  Wish boss glow.
- **Berserker Rage "if your next swing is more than 1.5 s away":** the HUD
  can't see the swing timer.

Built by `tools/guide2.lua`, after `furyvr.lua`.
