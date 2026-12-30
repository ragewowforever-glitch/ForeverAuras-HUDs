# ForeverAuras HUDs knowledge base

What was learned building the warrior HUDs (Dec 2026, WoW Forever client 1.60, ForeverAuras 1.4.85, game
version 16001). Each claim is marked:
**[game]** seen in the live game by the owner, **[source]** read in the ForeverAuras source, **[assumed]** not
verified.

## Status

- Both HUDs import and display in game. Layout, sizes, colours and the Sunder stack icon were tuned from the
  owner's in-game feedback. **[game]**
- Not yet confirmed in game: the priority glows, the off-GCD fade rule, trinket fading in combat, and the latest
  duration-text fix on target debuffs.
- Public, MIT licensed.

## How the HUDs are built

- `warrior/import.txt` is the string players import: a "Warrior HUD" group holding the "Fury Warrior HUD" and
  "Protection Warrior HUD" groups. `tools/merge.lua` builds it from the spec strings. Nested groups import fine:
  each child keeps its `parent` with transmit version 2000 **[source]**. Spec groups sit at offset 0 inside it;
  the top group carries Y = -240 and a fixed uid (`WarriorHUD01`) so re-importing updates it.
- The spec strings in `warrior/fury/import.txt` and `warrior/protection/import.txt` are the source of truth. The original generator script was lost
  with a temporary folder, so every change since then decodes a string, edits the table and re-encodes it with
  the scripts in `warrior/tools/`. Keep it that way, and keep any new script in this repo, not in a temporary
  folder.
- Format **[source]**: `"!WA:2!" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(
  LibSerialize:SerializeEx({errorOnUnserializableType = false}, transmit), {level = 9}))`, where `transmit =
  {m = "d", d = root, c = children (depth first), v = 2000, s = "1.4.78"}`, with `internalVersion = 94` and
  `tocversion = 16001` on each aura. Every script asserts a decode round trip before writing.
- The scripts run under LuaJIT with LibStub, LibDeflate and LibSerialize in one folder, plus shims for the
  WoW globals they use (`strmatch`, `strsub`, `strbyte`, `strchar`, `tinsert`, `tremove`, `wipe`).
- Re-encoding gives a different string each time, but the content is the same.

## Layout

| Part | Region | Notes |
|---|---|---|
| Warrior HUD | group, Y = -240 | Holds both spec groups. Loads for any warrior |
| Spec group | group, offset 0 | Plain group: children sit at fixed offsets from its origin. Loads for its spec only |
| Proc lane | Modern aura, Y = 116 | 32px icons, centered, damage buffs on the player |
| Ability lane | group, Y = 68 | Fixed slots 56px apart, 52px icons, nothing shifts. The middle slot (x = 0) stacks Execute over Heroic Strike / Cleave |
| Health bar | aurabar, Y = 15, 264 x 24 | Text `%percenthealth%%`, Number format, 0 decimals, rounded up |
| Rage bar | aurabar, Y = -10, 264 x 20 | Text `%p`, 0 decimals |
| Side icons | icons, 44px, Y = 4 | Left: x = -160, -208. Right: x = 160, 208, 256 |
| Cooldown lane | dynamic group, Y = -53 | 44px icons, centered, closes gaps when an icon hides (Fury Overview) |

Gaps: 3px between the bars, 15px between each lane and the bars, 4px between icons.

The Protection Overview has its own layout, set by `tools/prottune.lua` (positions relative to the HUD
centre, 8px between icons):

| Part | Where | Notes |
|---|---|---|
| Ability lane | Y = 64, 44px | Shield Block, Revenge, Heroic Strike / Cleave (middle), Shield Slam, Thunder Clap; x = -104 to 104 |
| Stance | x = -160, Y = 4, 44px | Shown only outside Defensive Stance; yellow glow (60%) in combat |
| Debuff row | x = 155, 193, 231, Y = 4, 34px | Sunder, Thunder Clap, Demoralizing Shout: an "active" and a "missing" Modern display per spell |
| Cooldown lane | dynamic group, Y = -51.5, 41px | Taunt, Mocking Blow, Last Stand, Trinket 1, Trinket 2, Challenging Shout, Shield Wall |

No proc lane on Protection.

## ForeverAuras behaviour on this client

| Need | How | Source |
|---|---|---|
| Spell cooldown icon | Trigger `Cooldown Progress (Spell)`, show always, `use_showgcd = false`. Condition `onCooldown = 1` sets alpha 0.3 | [source] |
| Fade for off-GCD spells (Bloodrage, Blood Fury, Shield Block, Taunt) | In combat, `onCooldown` can stay unknown, because the addon partly works it out from the GCD. Extra condition `expirationTime > 0` sets alpha 0.3; the addon evaluates remaining-time alpha conditions natively in combat | [game] problem, [source] fix, fix [assumed] |
| Ability usable | Trigger `Action Usable`: handles secret cooldowns, counts the GCD as ready, includes rage. `use_targetRequired` adds a range check | [source] |
| Execute only when usable | `Action Usable` on Execute | [source], in-combat behaviour [assumed] |
| Heroic Strike / Cleave queued | Trigger `Queued Action` | [source] |
| Target debuffs in combat | The classic aura trigger can't see debuffs in combat. Use `type = "secretAura"` ("Aura (Modern)"), unit target, HARMFUL, `secretUseRankSpellIDs = true`, `auraRankSpellIDs = {name}`, `secretShowOn = "showOnActive"` | [source], works [game] |
| One debuff icon, not a list | `blizzardAuraDisplay = {maxIcons = 1}`. The default list shows up to 10 | [game] |
| No timer text on Modern auras | `blizzardAuraDisplay.duration = false`. `cooldownTextDisabled` alone only covers the `%p` subtext path, and the timer still showed | [game] problem, fix [assumed] |
| Modern aura limits | No custom conditions, only simple text codes | [source] |
| Fade the HUD out of combat (icons only) | Trigger 2 `{type = "unit", event = "Conditions", use_incombat = true}`, `disjunctive = "custom"`, `customTriggerLogic = "function(t) return t[1] end"`, `activeTriggerMode = 1`, condition trigger 2 `show = 0` sets alpha 0.4. Trigger 1 alone decides visibility | [source], works [game] |
| Load per spec | Load option `forever_spec` with `WARRIOR_FURY` / `WARRIOR_PROTECTION`. The spec is the tree with 21+ points | [source] |
| Trinkets | Trigger `Cooldown Progress (Equipment Slot)` for slots 13 and 14, plus a custom status trigger that is true when `C_Item.GetItemSpell(GetInventoryItemID("player", slot))` exists. Logic `t[1] and t[3]` | [source]. The slot cooldown code has no secret-value handling, so in-combat fading is [assumed] |
| Glow | `subglow` subregion (`buttonOverlay`), condition property `sub.<index>.glow = true` | [source] |
| Combined conditions | `check = {variable = "AND", checks = {...}}` | [source] |
| Hide Heroic Strike / Cleave under Execute | Trigger 3 = Execute usable, condition trigger 3 `show = 1` sets alpha 0. Execute has `frameStrata = 5` | [source] |
| Rage-based cue | Rage is secret in combat, and a rage test can't be mixed with a trigger-active check (`show` has a test function, so it can't join a power curve). Make the cue visible through trigger logic (`t[1] and not t[2] ...`, trigger 1 = Power), and use one condition on `power` that sets alpha 0. Power conditions may only change alpha and colour in combat | [source] |
| Enemies in melee | Custom status trigger (`check = "update"`, throttled to 0.2 s in `aura_env`): count nameplates 1-40 that are hostile, in combat and in Sunder Armor range (`C_Spell.IsSpellInRange`), skipping any value where `issecretvalue` is true. Heroic Strike cues add `not t[n]`, the Cleave cue adds `t[n]` | [assumed] |
| Glow on a cooldown during a proc | A Modern aura for the proc (Enrage, player, HELPFUL, `maxIcons = 1`) placed over the cooldown icon, texture colour alpha 0, `cooldown = false`, `activeTriggerMode = 1`. Trigger 2 is Action Usable for the cooldown. Condition: All of (trigger 1 `faAuraActive` = 1, trigger 2 `show` = 1) sets `sub.1.glow`. All of may hold one Aura Active check plus plain checks. One aura sees one buff, so "Enrage and Crusader both up" isn't possible | [source] |
| Glow condition on a Modern aura | On import ForeverAuras rebuilds a Modern aura's elements from `blizzardAuraDisplay` (`Display.MigrateAppearance`, unless `sharedDisplay` is set) and drops the saved `subRegions`. A hand-added glow vanishes and its condition shows "Incompatible condition" in game. Fix: `blizzardAuraDisplay.elements = {"border", "glow"[, "stack"]}`, `glow = false`, then the rebuilt list is background, Glow, stack text, so conditions use `sub.2.glow` (`tools/modernglow.lua`) | [game] warning, [source] fix |
| Glow before a debuff falls off | Condition on the Modern aura itself: trigger 1 `faAuraRemaining` `<` seconds sets `sub.N.glow` on a `subglow`. Only `<` and `>=` are allowed | [source] |
| Cue over an icon in a self-centering lane | Put the cue outside the lane and anchor it to the icon: `anchorFrameType = "SELECTFRAME"`, `anchorFrameFrame = "WeakAuras:<icon id>"`, CENTER/CENTER, offset 0. It then follows the icon as the lane re-centers | [source] |
| Stack text on a Modern aura | Rebuilt on import from `blizzardAuraDisplay`: `stackSize`, `stackAnchor`, `stackSelfPoint`, `stackX`, `stackY`, `stackOutline`. Sunder uses 24px, CENTER/CENTER, OUTLINE (`tools/stacktext.lua`) | [source] |
| Grey out in the wrong stance | Extra custom status trigger (events `UPDATE_SHAPESHIFT_FORM`, `PLAYER_ENTERING_WORLD`) that is true when `GetShapeshiftFormID()` (17 Battle, 18 Defensive, 19 Berserker) isn't allowed; condition `show = 1` sets `desaturate`. Allowed stances from WoWSims spell data `StanceMask` (0x10000 Battle, 0x20000 Defensive, 0x40000 Berserker). Trigger logic stays `t[1]` so visibility doesn't change | [source] |
| Current stance icon | Custom status trigger with `customIcon` returning `GetShapeshiftFormInfo(GetShapeshiftForm())`, icon source automatic | [source] |
| Shared bars | `merge.lua` moves the Fury string's bars into the top group as `Warrior HUD - Health` / `- Rage` and drops the Protection copies. Edit bar settings in the Fury string | [source] |
| Bars per spec | `layout.lua` (after `merge.lua`) copies the shared bars into `Fury HUD - Health` / `- Rage` and `Prot HUD - Health` / `- Rage`, each loaded for its spec only, so the specs' layouts can differ | [source] |
| Low-health cue | Same as a rage cue, but trigger 1 is `Health` on the player and the condition is `percenthealth >= 35` setting alpha 0 | [source] |
| Glow on a Modern aura | `blizzardAuraDisplay.glow = true`, `glowType = "proc"` | [source] |
| Sunder missing / low | Modern aura copies with `secretShowOn = "showOnMissing"`, and with `secretUseStacks = true, secretStacksOperator = "<", secretStacks = 5`. Load `use_combat = true` because Modern auras can't take conditions | [source] |
| Proc lane | One Modern aura on the player, HELPFUL, `auraRankSpellIDs` = list of buff names, `maxIcons` = list length, `growth = "CENTER_HORIZONTAL"` | [source] |
| Bar look | Texture from the picker, `Interface\AddOns\ForeverAuras\Media\Textures\Square_FullWhite` (pure white), so the bar colour shows at full strength. `Clean` is a grey gradient, about 75% bright. Health {0, 0.5, 0}, rage {0.5, 0, 0} (pure colours, toned down 50%). Background element before the fill (see "Dim bars"). Out-of-combat fade to 40% like the icons (removed once, restored at the owner's request) | [game] |

## Priority glows

The order comes from simulated priorities (WoWSims Forever), using only the abilities in the lane:

- Fury: Whirlwind, Execute, Bloodthirst, Reckless Swings, Berserker Rage.
- Protection: Revenge, Shield Slam (WoWSims' default Protection rotation).

Each icon glows when it is usable and every higher one is not. Each icon has its own `Action Usable` trigger plus
one per higher ability, combined with AND. Rage thresholds and target count are secret in combat and can't be
branched on, so the full priority's extra conditions are left out. The per-spec READMEs list each difference.

## Owner's preferences

- No tooltips on any icon.
- Fixed slots in the ability lane: nothing may push other icons aside.
- When an import string changes, copy it to the clipboard on request (`pbcopy < file`), and remind them to
  delete the old group in `/fa` before importing.
- Don't add new abilities to the HUD unless asked.

## Glow behind the icon

Sub-element order is draw order: elements listed before the "background" element draw under the
icon. `glowstyle.lua` moves each plain icon's glow element in front of the background (renumbering
every `sub.N.*` condition change), uses a Proc glow with X/Y offset -12.5 on a 64px icon (scaled:
-10 at 52px, -8.5 at 44px) and no start animation. It still needs the EXPAND init code (glow element
anchored 18% outside the icon): without it the pulled-in Proc glow is exactly icon-sized and the icon
hides it completely (seen in game: no glow at all). Run it again after `stancehint.lua`, whose 64px
copies inherit smaller icons' offsets. Aura (Modern) displays rebuild with the background first, so
they keep the button glow below.

## Glow outside the icon (Modern displays)

The action button glow (`buttonOverlay`) has no offset setting: LibCustomGlow sizes it at 1.4x the
frame the glow element is anchored to, and ForeverAuras anchors that element to the whole region.
`glowstyle.lua` adds init code (`EXPAND`) that re-anchors each glow element 18% of the icon size
outside the region; the element's OnSizeChanged restarts the glow at the new size. The split
Heroic Strike / Cleave art shares those cues' actions, guarded by `aura_env.id:find("^Filler")` so
only the Lite filler draws it.
The same code wraps the glow element's `glowStart`: LibCustomGlow plays the intro (the flash closing in)
only when it builds a fresh glow, so condition-driven glows flashed and always-on ones didn't. The
wrapper stops `animIn` and runs its own OnFinished handler, leaving just the steady glow everywhere.

## Mistakes worth not repeating

- Using `pcall` in aura code. ForeverAuras blocks `pcall`, `xpcall`, `loadstring`, `getfenv`, `setfenv` and more
  inside custom code (`blockedFunctions`, AuraEnvironment.lua); calling one makes the whole action fail, so the
  split Heroic Strike / Cleave icon never drew. Use feature checks (`if r.CreateMaskTexture then`) instead, and
  scan built strings for blocked names before shipping. **[source]**
- Adding `desaturate` to the `expirationTime > 0` fade on off-GCD spells. A remaining-time condition is evaluated
  in combat only when every change is alpha or a colour (`Private.TimerConditionHandled`, DurationText.lua);
  anything else makes the editor warn "conditions on cooldown times cannot be evaluated" and the fade stops
  working in combat. Grayscale goes on the `onCooldown` condition only (`tools/cdgray.lua`). **[source]**
- Judging an import before `/reload`. Right after importing, Reckless Swings, Bloodthirst and Death Wish stayed
  hidden although known; they showed after a reload. **[game]**
- Adding a `subglow` to an Aura (Modern) display by hand. The import rebuilds its elements and drops it. Use
  `tools/modernglow.lua`.

- The owner first said "1.6 client". It is a modern client with Midnight-style secret values (game version
  16001), not vanilla 1.6. Advice for 1.12 (`/script`, no `/castsequence`, no `#showtooltip`) was wrong.
- Short names are ambiguous: "sstrikes" meant Reckless Swings, not Sweeping Strikes. Ask when unsure.
- Building in a temporary folder lost the generator script. Keep scripts here.
- The Fury and Protection strings were generated with the same uid sequence, so 18 auras shared a uid across
  the two specs (Sunder Armor (Prot HUD) had the Fury group's uid). The addon matches auras by uid on import,
  and Sunder ended up outside its group **[game]**. `merge.lua` now derives each uid from the aura id and
  asserts there are no collisions. Never reuse a uid across auras that can be installed together.
- Saying a string was copied to the clipboard before running the copy. Verify with `pbpaste | wc -c`.
- The ForeverAuras repository asks AI agents not to use it as a reference. It is GPL-2.0, and only its import
  format and settings were read. None of its code is in this repo.

## Open problems

- Priority glows haven't been seen in game.
- Off-GCD fade on Bloodrage, Blood Fury, Shield Block and Taunt is unconfirmed.
- Trinket fading in combat is unconfirmed.
- Whether `blizzardAuraDisplay.duration = false` removes the timer on Sunder, Thunder Clap and Demoralizing
  Shout is unconfirmed.
- Spells are matched by name, not ID, because Forever's spell IDs are unknown (Reckless Swings is custom). A
  name that doesn't match shows a question mark.
- The Enrage glows on Death Wish and Blood Fury haven't been seen in game. Their positions assume the
  cooldown lane keeps all four icons (centered, 44px, 4px gaps).
- The Protection cues (Shield Wall, the Shield Block missing-buff cue) haven't been seen in game. The boss
  enrage glow matches by buff name only.
- The Protection debuff row's check / X badges are ready-check textures inside a Modern display label
  (`|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t`). Labels with plain text work (BURST) **[game]**; a texture
  escape inside one is **[assumed]**. A dimmed missing icon relies on the display's `color` alpha and
  `desaturate`, also **[assumed]**.
- The talent stand-ins (Shield Slam, Last Stand) use `IsPlayerSpell` on all ranks; not seen in game.
- None of the cues (Heroic Strike, Bloodrage, Sunder, Execute) or the proc lane have been seen in game.
- Unknown whether a Sunder "missing" cue shows with no target or a friendly target.
- Buff names in the proc lane are assumed: Enrage, Flurry, Holy Strength (Crusader), Death Wish,
  Recklessness, Blood Fury, Mighty Rage.
- The 2+ enemies check hasn't been seen in game. It needs enemy nameplates on.
- The Fury ability lane (276px) is now wider than the bars (264px).

## Next steps

1. Get in-game feedback on the open problems above (cues and proc lane first), and confirm that switching spec switches the HUD inside
   the combined group.
2. Validate the Protection cues against a Protection sim with a real character.
3. Add other classes as folders next to `warrior/`.

## Two buffs at once (counting by layout)

No code can read a buff in combat, and placing frames inside an aura icon is
refused ("Reparenting disallowed ... forbidden aspects"). What works: an Aura
(Modern) display listing exactly the buffs in question, growing right, with
max icons = the number of buffs. Its last spot only exists while all of them
are up. The display is put inside a plain frame of our own with
`SetClipsChildren(true)`, sized to that last spot (or to its label beside it),
out of combat. The game does the AND. Seen working in game with three buffs.
Used by `burstcheck.lua` for BURST (Crusader + Enrage).

ForeverAuras re-parents an aura anchored to another aura (Anchor: Select Frame) on
every state update, in combat too, which pulls it out of such a window. The
cooldown glows therefore get their own `SetParent` replaced by one that always
goes back to the window (ForeverAuras calls `region.SetParent`).

## Dim bars: element order

A bar's elements draw in list order. If the Background element comes after the
Foreground (the fill), its colour (here 60% black) is drawn over the fill and
the bar looks dim whatever its colour. Keep Background first, then Foreground,
then texts. `hud.lua recolor` swaps them when needed.

- **Font outline flags:** a Modern display's `labelOutline` (and any text outline) must be a real flag: `OUTLINE`, `THICKOUTLINE`, `MONOCHROME` (or empty). `"NONE"` makes `SetFont` error on import.

## Talent stand-ins

A Cooldown Progress icon for a spell you don't know shows nothing, so a talent slot looks empty. For
Shield Slam and Last Stand a greyed copy of the icon (30%, desaturated) sits in the same slot, shown by a
custom trigger that returns true while `IsPlayerSpell` is false for every rank. In a dynamic group it is
placed right after its spell. Racials (Shatter Curse, when it was there) get no stand-in: other races just
close up the slot.

## Recovering from a broken import

An import that errors half way (the `"NONE"` outline above) leaves loose auras saved, and `/fa` may not open.
Edit `WTF/Account/<account>/SavedVariables/ForeverAuras.lua` only while WoW is fully closed (it rewrites the
file on logout and reload). What worked: a background watcher that waits for the game process to end, backs
the file up, then either patches the bad value or loads the file with LuaJIT, removes the HUD's auras from
`ForeverAurasSaved.displays`, writes it back and checks that everything else is unchanged. ForeverAuras has no
bulk delete in its UI.

