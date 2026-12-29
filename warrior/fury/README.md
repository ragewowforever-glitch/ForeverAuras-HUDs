# Fury Warrior HUD

Part of the combined [Warrior HUD](../import.txt). Spec-only string:
[import.txt](import.txt). Loads only when Fury is your main
talent tree.

## Screenshots

**In combat.** Glows show what to press next. The small icon above the
ability lane is an active damage proc, and the large icon at the bottom left
is the current stance.

![Fury HUD in combat](../screenshots/fury-in-combat.png)

**Out of combat.** The whole HUD fades to 40%. The middle slot is empty
because Execute isn't usable and no Heroic Strike or Cleave is queued.

![Fury HUD out of combat](../screenshots/fury-out-of-combat.png)

## Layout

| Where | What |
|---|---|
| Proc lane (top) | Enrage, Flurry, Holy Strength, Death Wish, Recklessness, Blood Fury, Mighty Rage while active |
| Ability lane | Reckless Swings, Whirlwind, Execute or the split Heroic Strike / Cleave queue cue, Bloodthirst, Berserker Rage |
| Left of the bars | Bloodrage |
| Bars (shared) | Health (percent), Rage (number) |
| Left of the cooldown lane | Current stance (large icon) |
| Right of the bars | Sunder Armor (stack count) |
| Cooldown lane (bottom) | Blood Fury, Death Wish, Recklessness, Retaliation |

The middle slot of the ability lane shows Execute while it's usable, covering
Heroic Strike and Cleave. Otherwise it shows Heroic Strike or Cleave while
queued, and nothing when neither is queued. No other icon moves.

## Alerts

Fury also has a screen alert layer, using the game's own spell-alert art, so
you can catch the important moments out of the corner of your eye. Everything
shows only in combat.

| Alert | Where | When |
|---|---|---|
| **Next press** | Big icon above the HUD | The top priority usable right now: Whirlwind > Execute > Bloodthirst > Reckless Swings > Berserker Rage (the same order as the lane glows) |
| **Execute** | "Sudden Death" art on both sides of your character | Execute is usable |
| **Queue** | Turquoise art further out on both sides | Time to queue Heroic Strike or Cleave (same rules as the queue cue) |
| **Queued** | Thin turquoise bar under the middle slot | Heroic Strike or Cleave is queued |
| **Need rage** | Red art above your character | Under 30 rage with Bloodrage ready |
| **Burst** | Orange art at the top | Death Wish is ready |

Turn off ForeverOmniCC's "Effect on screen" (`/fcd`, Ready alerts) so the two
don't draw over each other.

## Cues

| Cue | Glows when |
|---|---|
| Heroic Strike (middle slot) | Rage is 50+ in a raid or 65+ elsewhere, it isn't queued, Execute isn't usable, and fewer than 2 enemies are in melee |
| Cleave (own slot, right end of the lane) | Rage is 25+, Cleave isn't queued, and 2 or more enemies are in melee |
| Execute | Usable, whatever else is ready |
| Death Wish, Blood Fury | Enrage is on you and that cooldown is ready |
| Bloodrage | Ready and rage is below 90 |
| Sunder Armor | Missing from your target, or below 5 stacks |

Cues only run in combat. Enemies are counted from nameplates: hostile,
in-combat enemy nameplates within Sunder Armor range. **Enemy nameplates must be
turned on**, or the count stays at 0 and only Heroic Strike is cued.

## Priority glow

Whirlwind, then Execute, Bloodthirst, Reckless Swings, Berserker Rage. Execute
also has its own cue, so it glows whenever usable.

An ability glows when it's usable (off cooldown, enough rage, target in range
where it needs one) and nothing above it is.

Simplified from the full simulated priority:

- The full priority can put Overpower, Rend, Battle Shout, a stance swap or
  Sunder Armor first. The HUD doesn't have those, so it glows the next lane
  ability instead.
- Reckless Swings: the full priority skips it in Execute range unless there
  are 2 or more targets. The HUD only skips it while Execute is usable.
- Berserker Rage: the full priority waits until Bloodthirst and Whirlwind are
  each at least 1.5 seconds from ready. Cooldown times are hidden in combat, so
  the HUD glows it when Whirlwind, Bloodthirst and Reckless Swings all can't be
  used.
- Heroic Strike and Cleave aren't part of the priority glow. They have their
  own rage cues (see Cues).
