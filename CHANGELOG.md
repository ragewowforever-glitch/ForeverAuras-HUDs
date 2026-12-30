# Changelog

Dates are when the change was pushed. Strings to import: `warrior/import.txt` (Warrior HUD) and
`warrior/lite/import.txt` (Lite).

## 2026-12-31

### Fury Guide

- Victory Rush and Bloodrage left of the bars, beside the stance. Victory Rush shows only while usable
  (after a kill) with a yellow glow in combat; Bloodrage keeps its red cue.

### Protection Overview

- Victory Rush and Bloodrage left of the bars, beside the stance (same behaviour as in the Fury Guide).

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
