# Fury Warrior HUD

Part of the combined [Warrior HUD](../import.txt). Spec-only string:
[import.txt](import.txt). Loads only when Fury is your main
talent tree.

## Screenshots

**In combat.** Glows show what to press next. The small icon above the
ability lane is an active damage proc, and the icon at the bottom left
is the current stance.

![Fury HUD in combat](../screenshots/fury-in-combat.png)

**Out of combat.** The whole HUD fades to 40%. The middle slot is empty
because Execute isn't usable and no Heroic Strike or Cleave is queued.

![Fury HUD out of combat](../screenshots/fury-out-of-combat.png)

## Layout

| Where | What |
|---|---|
| Proc lane (top) | Enrage, Flurry, Holy Strength, Death Wish, Recklessness, Blood Fury, Mighty Rage while active |
| Ability lane | Reckless Swings, Whirlwind, Execute or the Heroic Strike / Cleave queue cue, Bloodthirst, Berserker Rage |
| Left of the bars | Bloodrage |
| Bars (shared) | Health (percent), Rage (number) |
| Left of the cooldown lane | Current stance (icon, cooldown size) |
| Right of the bars | Sunder Armor (stack count), then Battle Shout with a red X, only while it's missing on you (glows in combat) |
| Cooldown lane (bottom) | Blood Fury, Death Wish, Recklessness, Retaliation |

The middle slot of the ability lane shows Execute while it's usable, covering
Heroic Strike and Cleave. Otherwise it shows Heroic Strike or Cleave while
queued, and nothing when neither is queued. No other icon moves.

Victory Rush also shows in the middle slot while it's usable (after a kill), with a
yellow glow in combat. The Heroic Strike and Cleave cues step aside meanwhile.

## Next press

*In the [Fury Guide HUD](../guide/README.md) only. The Fury part of the Warrior HUD has no Next row.*

A big icon above the ability lane shows the single top priority that's
usable right now, in the same order as the lane glows: Whirlwind > Execute >
Bloodthirst > Reckless Swings > Berserker Rage. It keeps that ability's glow
colour, and shows only in combat.


**Stance first.** Whirlwind and Berserker Rage need Berserker Stance. If one
is off cooldown while you're in another stance, Next still shows it, but
greyed out and without its glow, and the Berserker Stance icon beside it
glows. Switch stance and Next lights up in colour with its glow. Lower
priorities such as Bloodthirst wait until then.
## Left slot: rage boosters

Left of the Next icon, one of these, in the WoWSims order:

1. **Reckless Swings**, when Whirlwind, Execute and Bloodthirst aren't up.
2. **Bloodrage**, when it's ready and rage is below 90 (off the global
   cooldown: press it alongside anything).
3. **Berserker Rage**, after those (greyed until you're in Berserker Stance).

Reckless Swings and Berserker Rage use the global cooldown, so they only show
when the middle has nothing better; then the middle is empty and the left slot
is your press.

## Right slot: stance, then queue

1. **Berserker Stance**, if you're not in it while Whirlwind or Berserker Rage
   is off cooldown.
2. **Heroic Strike** (orange glow, one enemy in melee) or **Cleave** (green
   glow, two or more) when it's time to queue: the same rules as the queue cue
   in the ability lane.
## Proc lane and BURST

Above the ability lane, one small icon per buff that comes to you: **Enrage**,
**Flurry** and **Crusader** (Holy Strength), centred.

On the same line, just right of it, **BURST** in bold orange shows while
**Crusader and Enrage are both up** (Flurry or not). The **Death Wish** and
**Blood Fury** glows use the same check: they glow only with both buffs up
(in combat).

How it works, since no code can read a buff in combat: an Aura (Modern) display
lists just those two buffs in a row, so its second spot only exists while both
are up. A clipping window shows only that second spot: its BURST label, or its
glow placed over the cooldown icon. A small helper aura ("Burst setup") sets up
the windows out of combat. The game does the counting itself.

## Cues

| Cue | Glows when |
|---|---|
| Heroic Strike (middle slot) | Rage is 50+ in a raid or 65+ elsewhere, it isn't queued, Execute isn't usable, and fewer than 2 enemies are in melee |
| Cleave (own slot, right end of the lane) | Rage is 25+, Cleave isn't queued, and 2 or more enemies are in melee |
| Execute | Usable, whatever else is ready |
| Victory Rush (middle slot) | Usable (after a kill); Heroic Strike and Cleave cues hide meanwhile |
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
