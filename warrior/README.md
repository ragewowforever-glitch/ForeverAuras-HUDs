# Warrior HUDs for ForeverAuras

Combat HUDs for Fury and Protection warriors on WoW Forever, made for the
[ForeverAuras](https://github.com/neroxrw/foreverauras) addon (1.4.78 or later).

**Import string: [import.txt](import.txt).** One "Warrior HUD" group with four
parts, each loading only for its spec:

| Part | Spec | What it is |
|---|---|---|
| Fury Guide HUD | Fury | What to press now: the Next row, procs and BURST, bars, big cooldowns and Sunder ([details](guide/README.md)) |
| Fury Guide 2 HUD | Fury | The Guide with the fury.dskn.dev priority on one target, mobalytics on 2+ enemies, and stance dancing (Overpower, Spearing Strike, Rend), a Rend check, a missing Battle Shout reminder and boss-health cooldown cues ([details](guide2/README.md)). **Ships switched on, with the Guide off** |
| Fury Overview HUD | Fury | Everything: ability lane, cooldowns, side lanes, stance, procs and BURST, bars |
| Protection Overview HUD | Protection | The Protection HUD |

On Fury both Fury parts share the same spot. For now the **Fury Overview HUD
ships switched off** (Load: Never) while the Guide is being tried: select its
group in `/fa` and untick **Never** under Load to bring it back, and tick it on
the Guide instead.

| Spec | Details | Spec-only string |
|---|---|---|
| Fury | [fury/README.md](fury/README.md) | [fury/import.txt](fury/import.txt) |
| Protection | [protection/README.md](protection/README.md) | [protection/import.txt](protection/import.txt) |

The spec-only strings are what the tools edit. `import.txt` is built from them.

## Screenshots

| Fury, in combat | Protection, in combat |
|---|---|
| ![Fury HUD in combat](screenshots/fury-in-combat.png) | ![Protection HUD in combat](screenshots/protection-in-combat.png) |

More in [fury](fury/README.md#screenshots) and [protection](protection/README.md#screenshots).

## Lite version

Want the HUD without glows? Import [`lite/import.txt`](lite/README.md)
instead.

## Glow demo

To compare glow styles before choosing one, import
[`glow-demo/import.txt`](glow-demo/README.md).

## Installing

1. Open the import string file and copy its whole contents. On GitHub, use the
   "Copy raw file" button.
2. In game, type `/fa`, click **Import** and paste, then type `/reload`. Some
   icons only appear after a reload.
3. If you're updating, delete the old "Warrior HUD" group first, so you don't
   end up with two copies. Also delete any separate "Fury Warrior HUD" or
   "Protection Warrior HUD" group from earlier versions.

Each spec's HUD only loads when that spec is your main talent tree (the tree
with 21 or more points). Switching talents switches the HUD.

## Shared layout

Both HUDs sit at Y = -240, centered left to right:

```
              [ proc lane: damage buffs on you, 32px      ]
              [ ability lane: 52px icons, priority glow ]
[side icons]  [ health bar: percent                      ]  [target debuffs]
              [ rage bar: number                         ]
              [ cooldown lane: 44px icons, centered      ]
```

- **Glow style:** a Proc glow drawn behind the icon (the glow element sits
  before the background), pulled in (-12.5 on the 64px Next icons, scaled to
  each icon's size) with no start animation, so the whole icon stays visible
  and only the outer glow shows. Aura (Modern) displays always draw their
  glow on top, so those keep an action button glow pushed outside the icon.
- **Glow colours:** red for rage boosts (Reckless Swings, Berserker Rage,
  Bloodrage), orange for the Heroic Strike cue, green for the Cleave cue,
  yellow for everything else.
- **Queue cue:** when it's time to queue, the middle slot shows Heroic Strike
  (orange glow) with one enemy in melee range, or Cleave (green glow) with two
  or more. It goes away once you queue either one; the queued spell itself
  isn't shown.
- **Fading:** icons fade to 30% and turn grayscale while on cooldown. (Bloodrage,
  Blood Fury, Shield Block and Taunt may only fade, not gray, in combat.) Rotation abilities,
  Bloodrage and Shield Block also fade whenever they aren't usable, such as when
  you lack the rage. The GCD alone doesn't fade them. The whole HUD, stance icon included, fades to 40% out of combat, and nothing
  glows out of combat.
- **Priority glow:** the highest-priority ability in the ability lane that you
  can use right now glows. Only one glows at a time. The order comes
  from simulated priorities (WoWSims Forever), using only the abilities in the lane.
- **Target debuffs:** shown only while on your target, with a stack count and a
  radial swipe, and no timer text. They use the "Aura (Modern)" type so they
  keep working in combat.
- **Cues:** extra glows for things you should do now. Heroic Strike glows over
  the middle slot when you have the rage to queue it and fewer than 2 enemies are in
  melee. With 2 or more, Cleave glows in its own slot at the right end of the
  lane instead. Enemies are counted from enemy nameplates, so keep those on. Bloodrage glows when it's
  ready and you're below 90 rage. Sunder Armor glows when it's missing from your
  target or below 5 stacks. All cues are in combat only.
- **Proc lane:** buffs that come to you while active, centered above the
  ability lane. Fury: Enrage, Flurry, Holy Strength (Crusader), with BURST
  beside them while Crusader and Enrage are both up.
- **Stance:** an icon of your current stance left of the cooldown lane(s), the same size as the cooldown icons.
  Abilities your stance can't use are greyed out.
- **Health and rage bars:** one pair per spec, each in its spec's Resource Bars
  group. They fade to 40% out of
  combat like the icons.
- **No tooltips.**

To move a HUD, select its group in `/fa` and drag it, or set its Y offset.

## Groups

Every part of the HUD is its own group in `/fa`, so you can hide a part with
its eye icon and see if you play fine without it:

The Fury Overview HUD is laid out like the Protection HUD. The Next row is in
the [Fury Guide HUD](guide/README.md).

| Group (Fury) | Holds |
| --- | --- |
| Fury HUD - Procs & Burst | Enrage, Flurry and Crusader icons, plus BURST |
| Fury HUD - Ability Lane | The ability lane |
| Fury HUD - Cooldowns | Cooldown lane and its glows |
| Fury HUD - Self Lane | Left side, things on you: Bloodrage, with its cue |
| Fury HUD - Debuff Lane | Right side, things on the target: Sunder, with its cues |
| Fury HUD - Stance | Current stance |
| Fury HUD - Resource Bars | Health and rage bars |

Protection is grouped the same way (nothing moved):

| Group (Protection) | Holds |
| --- | --- |
| Prot HUD - Abilities | Ability Lane (with Shield Block and Thunder Clap); Cooldowns (the defensive lane and the Shield Wall glows); Debuff Lane (Sunder, Thunder Clap, Demoralizing Shout, shown while applied); Stance; Self Lane (Bloodrage and its cue) |
| Prot HUD - Resource Bars | Health and rage bars |

Each spec has its own copy of the bars, loaded only for that spec.

For a simpler Fury setup, switch off the Fury Overview HUD and keep the [Fury Guide HUD](guide/README.md).

## Known limits

WoW Forever hides target health, exact rage, target count and most cooldown
times from addons during combat. Because of that:

- The priority glow can't branch on rage thresholds, so it is a simplified
  version of the full priority. Each spec's README lists the differences.
- Abilities that don't trigger the GCD (Bloodrage, Blood Fury, Shield Block,
  Taunt) get an extra fade rule based on remaining time.
- Trinket cooldowns haven't been checked in combat.

None of this has been tested in game yet. Please open an issue if something
doesn't show, fade or glow as described.

## Tools

The `tools/` folder has the LuaJIT scripts used to edit the import strings. Each
one decodes a string, changes it and re-encodes it, the same way the addon
does. They need [LibStub](https://github.com/lua-wow/LibStub),
[LibDeflate](https://github.com/SafeteeWoW/LibDeflate) and
[LibSerialize](https://github.com/rossnichols/LibSerialize) in one folder.

| Script | What it does |
|---|---|
| `hud.lua` | Sets the health and rage bar colours and texture, and turns off duration text on target debuffs |
| `lane.lua` | Resizes the ability lane icons and keeps their spacing |
| `glow.lua` | Adds the priority glows to the ability lane |
| `swap.lua` | Swaps the positions of two auras, such as two ability lane slots |
| `prot.lua` | Protection only: two cooldown lanes and the WoWSims-based cues (Shield Block, Shield Wall, Blood Fury, debuff refresh, Thunder Clap AoE). Run after `cues.lua`: `luajit prot.lua <libdir> protection/import.txt fury/import.txt` |
| `cues.lua` | Adds the rage cues (Heroic Strike, Cleave, Bloodrage), the Sunder cues, the Execute glow and the proc lane |
| `prottune.lua` | Protection only: Shield Block cue on the buff, defensive cooldown lane only, Shield Slam and Last Stand stand-ins until learned, proc lane, debuffs shown only while applied, glow colors by role. Run after `glowstyle.lua`: `luajit tools/prottune.lua <libdir> protection/import.txt` |
| `modernglow.lua` | Makes glow conditions on Aura (Modern) icons survive import. Run on each spec string after `cues.lua` and `prot.lua` |
| `stance.lua` | Greys out abilities you can't use in your current stance, and adds the current-stance icon |
| `stacktext.lua` | Big (24px), centered stack number on the Sunder Armor icons |
| `usable.lua` | Rotation icons (and Bloodrage, Shield Block) fade to 30% whenever they aren't usable, such as when you lack rage, not only on cooldown |
| `combatglow.lua` | No glows out of combat, and the current-stance icon fades to 40% out of combat like the rest |
| `cdsize.lua` | Cooldown lane icon size (now 44px), with the lanes, the glows on them and the stance icon kept in step: `luajit cdsize.lua <libdir> <in.txt> 44` |
| `lite.lua` | Builds the glow-free [Lite version](lite/README.md) from `import.txt`, with its one split Heroic Strike / Cleave filler cue |
| `cdgray.lua` | Icons on cooldown also turn grayscale (opacity unchanged) |
| `glowstyle.lua` | Glow colours by kind, and the Heroic Strike / Cleave queue cues in the middle slot (split icon code kept switched off for Lite) |
| `glowdemo.lua` | Builds the [glow demo](glow-demo/README.md): labeled samples of every glow style, thickness and speed |
| `nextpress.lua` | Fury only: the big "next press" icon above the ability lane and the left rage slot (Reckless Swings > Bloodrage > Berserker Rage); Berserker-only picks show greyed without glow until you're in Berserker Stance. Rebuilt from scratch on each run; run `glowstyle.lua` and `stancehint.lua` after it |
| `stancehint.lua` | Fury only: the side slot beside the Next icon (Berserker Stance hint, else the Heroic Strike / Cleave queue reminder). Run after `glowstyle.lua`. Rebuilt on each run |
| `groups.lua` | Sorts every aura of a spec into named groups (Guide, Rotation, Cooldowns, ...). Fails if any aura would stay loose |
| `proclane.lua` | Fury only: the proc lane shows Enrage, Flurry and Crusader. Takes the previous Fury string to restore the lane's look |
| `burstcheck.lua` | Fury only: BURST text and the Death Wish / Blood Fury glows, shown only while Crusader and Enrage are both up |
| `merge.lua` | Builds `import.txt` from the two spec strings. The health and rage bars come from the Fury string (`layout.lua` then gives each spec a copy) |
| `layout.lua` | Regroups Fury (above), gives each spec its own bars, and puts the three parts (Fury Guide, Fury Overview, Protection Overview) in the Warrior HUD. Run right after `merge.lua`: `luajit tools/layout.lua <libdir> merged.txt guide/import.txt > import.txt` |
| `guide.lua` | Builds the Fury Guide HUD (`guide/import.txt`) from the Fury string. Run before `layout.lua` |
| `furyvr.lua` | Adds Victory Rush to the Fury Overview's middle slot and the Fury Guide's right Next slot, copied from the Protection one. Run after `layout.lua`, before `lite.lua` |
| `shout.lua` | Adds the Battle Shout reminder (shown only while it's missing) right of the debuffs in the Fury Guide, Fury Overview and Protection Overview. Run after `furyvr.lua`, before `guide2.lua` |
| `guide2.lua` | Adds the [Fury Guide 2](guide2/README.md) (the Guide with the fury.dskn.dev / mobalytics priorities and stance dancing) and sets the Guide to Load: Never. Run after `shout.lua`, before `lite.lua` |

The spec strings already contain every step, and each script is safe to re-run.
After editing a spec string, rebuild the combined string with `merge.lua`, then `layout.lua`.
For a new step, the order is: `hud.lua`, `lane.lua`, `glow.lua`, `cues.lua`,
`prot.lua` (Protection), `stance.lua`, `modernglow.lua`, `stacktext.lua`, `usable.lua`, `combatglow.lua`, `cdsize.lua`, `cdgray.lua`, `glowstyle.lua`, `nextpress.lua`, `stancehint.lua`, `proclane.lua` and `burstcheck.lua` (Fury), `groups.lua`, `glowstyle.lua` once more, `prottune.lua` (Protection), then `guide.lua`, `merge.lua`, `layout.lua`, `furyvr.lua`, `shout.lua`, `guide2.lua` (and `lite.lua` for the Lite version).

Edit the spec strings, then rebuild the combined one:

```
luajit tools/lane.lua <libdir> fury/import.txt 44 > new.txt
luajit tools/merge.lua <libdir> fury/import.txt protection/import.txt > merged.txt
luajit tools/guide.lua <libdir> fury/import.txt > guide/import.txt
luajit tools/layout.lua <libdir> merged.txt guide/import.txt > laid-out.txt
luajit tools/furyvr.lua <libdir> laid-out.txt > with-vr.txt
luajit tools/shout.lua <libdir> with-vr.txt > with-shout.txt
luajit tools/guide2.lua <libdir> with-shout.txt > import.txt
```
