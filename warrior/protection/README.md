# Protection Warrior HUD

Part of the combined [Warrior HUD](../import.txt). Spec-only string:
[import.txt](import.txt). Loads only when Protection is your
main talent tree.

## Screenshots

**In combat, Defensive Stance.** Glows show what to press next and which
debuffs to refresh. Under the bars are the offensive and defensive cooldown
lanes, with the current stance on the left.

![Protection HUD in combat](../screenshots/protection-in-combat.png)

![Protection HUD with a target](../screenshots/protection-with-target.png)

## Layout

| Where | What |
|---|---|
| Proc lane (top) | Holy Strength, Blood Fury, Death Wish, Recklessness, Mighty Rage and other damage buffs while active |
| Ability lane | Revenge, the split Heroic Strike / Cleave queue cue, Shield Slam |
| Left of the bars | Bloodrage, Shield Block |
| Bars (shared) | Health (percent), Rage (number) |
| Left of the cooldown lanes | Current stance (icon, cooldown size) |
| Right of the bars | Sunder Armor (stack count), Thunder Clap, Demoralizing Shout |
| Offensive lane (under the bars) | Blood Fury, Retaliation, Recklessness (shortest to longest cooldown) |
| Defensive lane (bottom) | Taunt, Trinket 1, Trinket 2, Challenging Shout, Shield Wall (shortest to longest cooldown) |

- **Middle slot:** shows Heroic Strike or Cleave only while queued.
- **Revenge:** also fades while you can't use it, until you block, dodge or
  parry.
- **Trinkets:** shown only when the equipped trinket has a Use effect, with
  the trinket's own icon. Without one, its slot closes up and the defensive
  lane re-centers.

## Cues

| Cue | Glows when |
|---|---|
| Heroic Strike (middle slot) | Rage is 20+, it isn't queued, and fewer than 2 enemies are in melee |
| Cleave (own slot, right end of the lane) | Rage is 40+, Cleave isn't queued, and 2 or more enemies are in melee |
| Bloodrage | Ready and rage is below 90 |
| Sunder Armor | Missing from your target, below 5 stacks, or under 10 s left |
| Thunder Clap | Missing from your target or under 6 s left, or ready with 3+ enemies in melee |
| Demoralizing Shout | Missing from your target or under 6 s left |
| Shield Block | Ready and rage is 40+, or ready while Revenge isn't usable (to set up the next Revenge) |
| Blood Fury | Ready |
| Shield Wall | Ready and your health is under 35%, or ready while your target has Enrage, Frenzy or Berserk |

Cues only run in combat. Enemies are counted from nameplates: hostile,
in-combat enemy nameplates within Sunder Armor range. **Enemy nameplates must be
turned on**, or the count stays at 0 and only Heroic Strike is cued.

The cues follow WoWSims' default Protection rotation
(`wowsims/forever` commit `af82f56`, `ui/specs/warrior/protection/apls/default.apl.json`).
Its full order, for reference:

1. Last Stand under 40% health, Shield Wall under 35%
2. Reckless Swings, Death Wish and Blood Fury on cooldown
3. Shield Block at 40+ rage, or when Revenge is about to come off cooldown
4. Thunder Clap with 3+ targets
5. Execute under 20%
6. Revenge, then Shield Slam
7. Thunder Clap with 2+ targets, or under 6 s left
8. Sunder Armor up to 5 stacks
9. Demoralizing Shout under 6 s left
10. Battle Shout under 10 s left
11. Sunder Armor refresh under 10 s left
12. Heroic Strike at 20+ rage on one target, Cleave at 40+ with more
13. Bloodrage below 90 rage
14. Recklessness and Retaliation: never automatically

Not in this HUD, so not cued: Last Stand, Reckless Swings, Death Wish, Execute,
Battle Shout. For the "Revenge about to come off cooldown" part of Shield Block the HUD uses
"Revenge isn't usable", because cooldown times are hidden in combat. Shield
Block lasts 7 s on a 5 s cooldown, so pressing it a little early still keeps it up.

## Priority glow

Revenge, then Shield Slam.

An ability glows when it's usable and nothing above it is.

Matches WoWSims' default Protection rotation (step 6 above).

Simplified from the full priority: the sim can put Reckless Swings, Thunder
Clap or Execute first. The ability lane doesn't have those, so it glows Revenge
or Shield Slam instead (Thunder Clap has its own cue).
