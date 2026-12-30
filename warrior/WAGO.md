# Warrior HUD: Fury & Protection

A compact combat HUD for warriors on **WoW Forever**, built for
[ForeverAuras](https://github.com/neroxrw/foreverauras). One import gives you
both specs, and it switches by itself to match your main talent tree (Fury or
Protection).

It centers on your character: health and rage bars, your rotation abilities
above them, cooldowns below. Glows tell you what to press next. Nothing jumps
around, because every ability has a fixed slot.


![Fury, in combat](https://raw.githubusercontent.com/ragewowforever-glitch/ForeverAuras-HUDs/main/warrior/screenshots/fury-in-combat.png)
![Protection, in combat](https://raw.githubusercontent.com/ragewowforever-glitch/ForeverAuras-HUDs/main/warrior/screenshots/protection-in-combat.png)

## Requirements

- **[ForeverAuras](https://github.com/neroxrw/foreverauras)** 1.4.78 or newer.
- **Enemy nameplates turned on.** The Heroic Strike / Cleave and Thunder Clap
  cues count enemies in melee from nameplates. With nameplates off, only
  Heroic Strike is ever cued.

## Install

1. If you imported an older version, delete the old **Warrior HUD** group in `/fa` first.
2. Type `/fa`, click **Import**, paste the string, and confirm.
3. Type `/reload`. Some icons only appear after a reload.
4. To move it, drag the **Warrior HUD** group. Both specs move together.

## What it shows

### Both specs

- **Health bar** with percent in the middle, and **rage bar**, both bright and
  thick enough to read at a glance.
- **Fixed ability slots:** queued Heroic Strike / Cleave and Execute share the
  middle slot, so they never push other icons aside.
- **Glow colours:** red for rage boosts (Reckless Swings, Berserker Rage,
  Bloodrage), orange for Heroic Strike, green for Cleave, yellow for
  everything else.
- **Queue cue:** Heroic Strike (one enemy in melee) or Cleave (two or more)
  pops up in the middle slot when it's time to queue, and goes away once you do.
- **Next press (Fury):** a big icon above the ability lane with the single top
  priority usable right now.
- **Stance first (Fury):** if the next press needs Berserker Stance, Next
  shows it greyed with no glow and the Berserker Stance icon glows; it lights
  up once you switch.
- **Rage slot (Fury):** left of Next, Reckless Swings > Bloodrage > Berserker
  Rage (the WoWSims order), the global-cooldown ones only when nothing better
  is up.
- **Side slot (Fury):** right of Next, a Berserker Stance icon when a
  Berserker-only press is ready but you're in another stance; otherwise the
  Heroic Strike / Cleave queue reminder.
- **Groups:** every part (bars, guide, rotation, cooldowns, debuffs) is its own
  group, so you can hide parts in `/fa` and play with less.
- **Proc lane and BURST (Fury):** Enrage, Flurry and Crusader icons, with a bold
  BURST beside them while Crusader and Enrage are both up. Death Wish and
  Blood Fury glow on the same check.
- **Cooldown fade:** abilities and cooldowns drop to 30% opacity and turn
  grayscale while on cooldown. Off-GCD spells like Bloodrage fade too.
- **Usable only:** rotation abilities (Bloodthirst, Whirlwind, Revenge, Shield
  Slam and so on) also fade when you can't press them, such as when you don't
  have the rage.
- **Out of combat:** the whole HUD fades to 40%, and nothing glows. It stays
  visible, just quiet.
- **Debuffs on your target:** Sunder Armor with a big, centered stack count and a
  radial timer swipe, no clutter text.
- **Proc lane** above the abilities: Enrage, Flurry, Holy Strength (Crusader),
  Death Wish, Recklessness, Blood Fury and Mighty Rage while they're active.
- **Trinkets** with a Use effect (Protection), using the trinket's own icon.
- **Current stance:** an icon left of the cooldown lanes, and any ability
  your stance can't use is greyed out (Revenge, Shield Block, Shield Wall and
  Taunt need Defensive; Retaliation needs Battle; Whirlwind, Berserker Rage and
  Recklessness need Berserker; Execute needs Battle or Berserker).
- **No tooltips** on mouseover.

### Fury

| Where | What |
|---|---|
| Proc lane (top) | Damage buffs while active |
| Ability lane | Reckless Swings, Whirlwind, Execute / Heroic Strike / Cleave, Bloodthirst, Berserker Rage, Cleave cue |
| Left of the bars | Bloodrage |
| Right of the bars | Sunder Armor (stacks) |
| Cooldown lane (bottom) | Blood Fury, Death Wish, Recklessness, Retaliation |

### Protection

| Where | What |
|---|---|
| Proc lane (top) | Damage buffs while active |
| Ability lane | Shield Block, Revenge, Heroic Strike / Cleave, Shield Slam, Thunder Clap |
| Left of the bars | Current stance (glows in combat outside Defensive Stance) |
| Right of the bars | Sunder Armor (stacks); Thunder Clap and Demoralizing Shout debuffs, small and stacked |
| Offensive lane | Bloodrage, Blood Fury, Retaliation, Recklessness |
| Utility lane | Shield Bash, Berserker Rage, Concussion Blow, Disarm |
| Defensive lane (bottom) | Taunt, Mocking Blow, Last Stand, Shatter Curse (Orc), trinkets, Challenging Shout, Shield Wall |

Cooldown lanes run from shortest to longest cooldown. The defensive lane
closes up when a trinket has no Use effect.

## Glows: what to press next

### Priority glow (ability lane)

The best usable ability glows, and only one at a time:

- **Fury:** Whirlwind, then Execute, Bloodthirst, Reckless Swings, Berserker Rage.
- **Protection:** Revenge, then Shield Slam.

### Cues (in combat only)

| Cue | Fury | Protection |
|---|---|---|
| **Heroic Strike** | 50+ rage in raids, 65+ elsewhere, fewer than 2 enemies in melee, not during Execute | 20+ rage, fewer than 2 enemies in melee |
| **Cleave** | 25+ rage, 2+ enemies in melee | 40+ rage, 2+ enemies in melee |
| **Execute** | Whenever usable | n/a |
| **Bloodrage** | Ready and below 90 rage | Ready and below 90 rage |
| **Sunder Armor** | Missing or below 5 stacks | No cue: shown only while on the target |
| **Death Wish, Blood Fury** | Ready while Enrage is on you | n/a |
| **Blood Fury** | n/a | Ready |
| **Shield Block** | n/a | Your Shield Block buff is missing and Shield Block is usable |
| **Shield Wall** | n/a | Ready and under 35% health, or ready while your target is enraged (Enrage, Frenzy, Berserk) |
| **Thunder Clap** | n/a | No cue: shown only while on the target |
| **Demoralizing Shout** | n/a | No cue: shown only while on the target |

Heroic Strike and Cleave cues stop as soon as you queue them.

## What it's based on

- **Fury priorities** were tuned with the [WoWSims Forever](https://github.com/wowsims/forever)
  simulator against real Fury combat logs. For example, Heroic Strike waits for
  50 rage in raids and 65 in dungeons, which simmed better than WoWSims' default of 35.
- **Protection priorities and cues** follow WoWSims Forever's default
  Protection rotation
  ([`ui/specs/warrior/protection/apls/default.apl.json`](https://github.com/wowsims/forever/blob/master/ui/specs/warrior/protection/apls/default.apl.json)):
  Revenge before Shield Slam, Shield Wall under 35% health, and Heroic Strike
  at 20 / Cleave at 40 rage.
- **Built for WoW Forever's client.** It hides rage, health, cooldown times and
  buffs from addons in combat, and the HUD works within that: rage and health
  cues use opacity curves, and buff and debuff tracking uses ForeverAuras'
  game-drawn Modern auras.

## Known limits

- **Buff checks:** combining hidden buffs works only as "all of these are up"
  (used for Crusader + Enrage), not for rules like "this one but not that one".
- **Boss enrage:** detection is by buff name (Enrage, Frenzy, Berserk), so an
  enrage with another name won't light Shield Wall.
- **Shield Block:** it glows whenever Revenge isn't usable, not only just before
  Revenge comes off cooldown, because cooldown times are hidden in combat.
- **Not in the Protection HUD:** Last Stand, Execute, Battle Shout, Reckless
  Swings and Death Wish are not cued there.

Free to use, copy, modify and share ([MIT license](https://github.com/ragewowforever-glitch/ForeverAuras-HUDs/blob/main/LICENSE)).
Source and build scripts: [ForeverAuras-HUDs on GitHub](https://github.com/ragewowforever-glitch/ForeverAuras-HUDs).

Feedback and bug reports are welcome in the comments.
