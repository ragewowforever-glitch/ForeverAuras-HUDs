# Changelog

Dates are when the change was pushed. Strings to import: `warrior/import.txt` (Warrior HUD) and
`warrior/lite/import.txt` (Lite).

## 2027-01-02

### All HUDs, Lite included

- Battle Shout reminder right of the debuffs: a red X, shown only while the buff is missing on you.
  In combat it turns full colour and glows (no glow in Lite).

### Fury Guide 2

- One target now follows fury.dskn.dev (dual wield): Overpower before Whirlwind, Heroic Strike at 35+ rage,
  stance swaps at 35 rage or less, Rend refreshed at 15 seconds left when already in Battle Stance. While
  Execute is usable: Whirlwind, then Execute, and nothing else.
- 2+ enemies keep the mobalytics order, without Rend, and with Whirlwind first while Execute is usable too.
- Berserker Rage waits until Whirlwind and Bloodthirst are both on cooldown, and the Berserker Stance hint
  shows as soon as nothing needs Battle Stance.
- Every Next icon has a backup picture, so none should show a "?".
- Above the swap limit the next best press shows instead of an empty slot.
- The Rend icon right of Sunder Armor lights up and glows when Rend is worth pressing (one target, outside
  the Execute phase, run out and nothing better ready, 35 rage or less to swap). Timed from your own cast.
  In Battle Stance the Berserker Stance hint waits for it.
- Battle Shout shows only while it's missing.
- Fixed: Overpower and Spearing Strike showed a "?" icon until you were in Battle Stance.

## 2027-01-01

### Fury Guide

- BURST blinks (a looping pulse, full to 40% opacity and back every 0.8 seconds).
- Victory Rush in the right Next slot while usable (after a kill), yellow glow in combat. The Berserker
  Stance hint keeps priority; Heroic Strike / Cleave step aside meanwhile.

### Fury Overview

- Victory Rush in the ability lane's middle slot while usable, as in the Protection Overview.

### Fury Guide 2 (new)

- A fourth part in the same spot as the Fury Guide, following the mobalytics Fury priority: Whirlwind,
  Overpower, Bloodthirst, Spearing Strike; Execute phase and AoE orders; Heroic Strike at 60+, Cleave at 30+.
- Stance dancing: Battle Stance hint for Overpower (after a dodge, at 40 rage or less) and Spearing Strike,
  Berserker Stance hint to swap back (after one more Execute above 25 rage).
- Rend and Battle Shout checks next to Sunder; Death Wish / Recklessness glow on a boss under 30% / 15%.
- The Fury Guide ships with Load: Never while Guide 2 is on.

## 2026-12-31

### Protection Overview

- Bloodrage next to the bars on the left (red glow in combat when ready under 90 rage); the stance icon
  one slot further out.
- Victory Rush in the ability lane's middle slot while usable (after a kill), yellow glow in combat;
  Heroic Strike and Cleave step aside meanwhile.

## 2026-12-30

### Protection Overview

- **One cooldown lane** under the bars: Taunt, Mocking Blow, Last Stand, Trinket 1, Trinket 2,
  Challenging Shout, Shield Wall (shortest to longest cooldown, 41px). Offensive and utility cooldowns and
  Shatter Curse were tried and removed again.
- **Ability lane:** Shield Block, Revenge, Heroic Strike / Cleave, Shield Slam, Thunder Clap (44px, 8px apart).
- **Debuff row** right of the bars: Sunder Armor, Thunder Clap, Demoralizing Shout. On the target: full
  colour (Sunder with stacks, the others with a green check). Missing: dimmed with a red X. No refresh glows.
- **Stance** left of the bars, shown only outside Defensive Stance, with a yellow glow in combat.
- **Shield Block cue** on the real buff: glows while your Shield Block buff is missing and it's usable.
- **Glow colours by role:** yellow offensive, orange Heroic Strike, green Cleave, turquoise defensive.
- **Talent stand-ins:** a greyed icon holds the Shield Slam and Last Stand slots until learned.
- No proc lane; the Shield Wall boss-enrage glow no longer draws the boss's icon.
- Grouped like Fury: Abilities, Resource Bars.
- Fixed: the check / X badges used an invalid font flag ("NONE") that broke the import.

### Fury Guide

- Next row 54px, proc icons 37px; cooldown row back under the bars.

## 2026-12-29

- Warrior HUD holds three parts: Fury Guide, Fury Overview (ships on Load: Never for now) and Protection
  Overview, each loading for its spec.
- Fury Guide HUD: Next steps, procs and BURST, bars, a cooldown row, stance left and Sunder right of the bars.
- BURST shows while Crusader and Enrage are both up (counted by layout, see the knowledge base).
- Resource bars per spec, brighter (background drawn under the fill), at 50% of pure colour.
- Public release under MIT.
