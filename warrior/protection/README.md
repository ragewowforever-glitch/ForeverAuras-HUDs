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
| Proc lane (top) | Enrage, Flurry, Holy Strength (Crusader) and Shield Block while active |
| Ability lane | Shield Block, Revenge, the Heroic Strike or Cleave cue (middle), Shield Slam, Thunder Clap |
| Left of the bars | Current stance (a yellow glow in combat while you're not in Defensive Stance) |
| Bars | Health (percent), Rage (number) |
| Right of the bars | Sunder Armor (stack count); beside it, small and stacked, the Thunder Clap and Demoralizing Shout debuffs. Each shows only while on your target (no glow: a missing icon means apply it) |
| Offensive lane (under the bars, left) | Bloodrage, Blood Fury, Retaliation, Recklessness |
| Utility lane (under the bars, right) | Shield Bash, Berserker Rage, Concussion Blow, Disarm |
| Defensive lane (bottom) | Taunt, Mocking Blow, Last Stand, Shatter Curse (Orc racial), Trinket 1, Trinket 2, Challenging Shout, Shield Wall |

```
      Shield Block, Revenge, HS / Cleave, Shield Slam, Thunder Clap
[Stance] [=========== health ===========] [Sunder] [Clap / Demo]
         [=========== rage =============]
   [offensive lane]   [utility lane]
          [defensive lane]
```

Lanes run from shortest to longest cooldown. Ability icons are 44px. Offensive and
utility icons are 35px; defensive icons are bigger (41px) so they stand out,
with a little extra space above them.

- **Middle slot:** shows Heroic Strike or Cleave when it's time to queue it, and
  hides once either is queued.
- **Shield Slam, Concussion Blow, Last Stand:** talents. Until you learn one, a greyed icon
  holds its slot.
- **Thunder Clap and the utility lane:** no glows. They fade on cooldown and
  while not usable (rage, range), and grey in a stance that can't use them
  (Thunder Clap and Shield Bash: Battle or Defensive; Disarm: Defensive;
  Berserker Rage: Berserker; Mocking Blow: Battle).
- **Revenge:** also fades while you can't use it, until you block, dodge or
  parry.
- **Trinkets:** shown only when the equipped trinket has a Use effect, with
  the trinket's own icon. Without one, its slot closes up and the defensive
  lane re-centers.

## Cues

| Cue | Glows when |
|---|---|
| Heroic Strike (middle slot, orange) | Rage is 20+, fewer than 2 enemies are in melee, and nothing is queued |
| Cleave (middle slot, green) | Rage is 40+, 2 or more enemies are in melee, and nothing is queued |
| Bloodrage | Ready and rage is below 90 |
| Shield Block | Your Shield Block buff is missing and Shield Block is usable |
| Blood Fury | Ready |
| Shield Wall | Ready and your health is under 35%, or ready while your target has Enrage, Frenzy or Berserk |

Sunder Armor, Thunder Clap and Demoralizing Shout have no cue: their icon is
missing when they aren't on your target.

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
Battle Shout. Shield Block is cued on the buff itself instead of the sim's rage
and Revenge-timing rules (cooldown times are hidden in combat): keeping it up
is what those rules aim for.

## Glow colors

| Color | For |
|---|---|
| Yellow | Offensive: Revenge, Shield Slam, Blood Fury; stance (not in Defensive Stance, a little stronger) |
| Orange | Heroic Strike |
| Green | Cleave |
| Red | Rage: Bloodrage |
| Turquoise | Defensive: Shield Block, Shield Wall |

## Priority glow

Revenge, then Shield Slam.

An ability glows when it's usable and nothing above it is.

Matches WoWSims' default Protection rotation (step 6 above).

Simplified from the full priority: the sim can put Reckless Swings, Thunder
Clap or Execute first. The ability lane doesn't have those, so it glows Revenge
or Shield Slam instead (Thunder Clap has its own cue).
