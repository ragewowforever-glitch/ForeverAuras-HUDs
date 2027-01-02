-- Usage: luajit guide2.lua <libdir> <warrior/import.txt from furyvr.lua> > out
-- "Fury Guide 2 HUD": a copy of the Fury Guide in the same spot, with the Next logic following the
-- mobalytics WoW Forever Fury guide (and fury.dskn.dev, which plays the same rotation):
--   Single target:  Whirlwind > Overpower > Bloodthirst > Spearing Strike > Rend (run out; in Battle
--                   Stance or at 40 rage or less) > Reckless Swings > Berserker Rage > Heroic
--                   Strike at 60+ rage
--   Execute (<20%): Overpower > Reckless Swings > Execute > Berserker Rage (only if Execute can't
--                   be pressed). Whirlwind and Bloodthirst stop. Stay in Battle Stance while Execute
--                   is usable above 25 rage (Execute again before swapping back).
--   2+ enemies:     Whirlwind > Overpower > Spearing Strike > Bloodthirst > ... > Cleave at 30+.
--   Rend, Battle Shout, Sunder: right of the bars. Rend shows a check or a red X, as on the
--                   Protection Overview; Battle Shout shows only while it's missing.
--   Death Wish / Recklessness: besides the BURST glows, a boss cue: on a boss (skull level, world
--                   boss or an encounter) Death Wish glows under 30% health, Recklessness under 15%,
--                   standing in for "30 s / 15 s before the fight ends".
-- Stance dancing: Overpower (after a dodge: a dodge gives a combo point, read the way
-- SpellActivationOverlay does on Forever, open for 5 s) and Spearing Strike need Battle Stance. The
-- right slot shows the Battle Stance hint first, the Next icon stays grey until the swap.
-- Rage can't be used for decisions in combat, only to fade an icon, so "swap for Overpower only at
-- 40 rage or less" works by layering: Overpower sits on top of Bloodthirst / Spearing Strike /
-- Execute in the same slot and fades out above 40 rage while you'd still have to swap; what's under
-- it shows through. The Battle Stance hint fades the same way.
-- Guide 1 ships with Load: Never while Guide 2 is on (they overlap); flip them in /fa.
-- Run after furyvr.lua, before lite.lua. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
local byId = { [t.d.id] = t.d }
for _, d in ipairs(t.c) do byId[d.id] = d end
local function get(id) return assert(byId[id], "missing " .. id) end

-- 1. Copy the Guide tree (drop an earlier Guide 2 first, so a re-run starts clean).
local function subtree(id, acc)
  acc = acc or {}
  local d = get(id)
  acc[#acc + 1] = d
  for _, c in ipairs(d.controlledChildren or {}) do subtree(c, acc) end
  return acc
end
if byId["Fury Guide 2 HUD"] then
  local drop = {}
  for _, d in ipairs(subtree("Fury Guide 2 HUD")) do drop[d.id] = true end
  local keep = {}
  for _, d in ipairs(t.c) do if not drop[d.id] then keep[#keep + 1] = d else byId[d.id] = nil end end
  t.c = keep
  local top = get(t.d.id)
  for i, c in ipairs(top.controlledChildren) do if c == "Fury Guide 2 HUD" then table.remove(top.controlledChildren, i) break end end
end
local function rename(s)
  return (s:gsub("Fury Guide HUD", "Fury Guide 2 HUD"):gsub("%(Fury Guide%)", "(Fury Guide 2)"):gsub("Fury Guide %- ", "Fury Guide 2 - "))
end
local function walk(v)
  if type(v) == "string" then return rename(v) end
  if type(v) ~= "table" then return v end
  local r = {}
  for k, x in pairs(v) do r[walk(k)] = walk(x) end
  return r
end
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local o = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local m = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; o[i] = ALPHABET:sub(m + 1, m + 1) end
  return "G2" .. table.concat(o):sub(1, 9)
end
local guide1 = subtree("Fury Guide HUD")
for _, d in ipairs(guide1) do
  local n = walk(d)
  n.uid = stableUid(n.id)
  if n.load then n.load.use_never = nil end -- Guide 1 may already be off from an earlier run
  t.c[#t.c + 1] = n
  byId[n.id] = n
end
local top = get(t.d.id)
for i, c in ipairs(top.controlledChildren) do
  if c == "Fury Guide HUD" then table.insert(top.controlledChildren, i + 1, "Fury Guide 2 HUD") break end
end
-- Guide 1 off while Guide 2 is on (same spot).
for _, d in ipairs(guide1) do if d.load then d.load.use_never = true end end

local G = " (Fury Guide 2)"
local function g2(name) return get(name .. G) end

-- 2. Trigger atoms, copied from the Guide's own auras.
local ww = g2("Next: Whirlwind")
local function usable(spell) local a = copy(ww.triggers[1]); a.trigger.spellName = spell; a.trigger.use_targetRequired = nil; return a end
local function ready(spell) local a = copy(ww.triggers[3]); a.trigger.spellName = spell; return a end
local function wrong(forms)
  local a = copy(ww.triggers[2])
  local set = {}
  for _, f in ipairs(forms) do set[#set + 1] = ("[%d] = true"):format(f) end
  local tbl = "{ " .. table.concat(set, ", ") .. " }"
  for _, k in ipairs({ "trigger", "untrigger" }) do
    a[k].custom = a[k].custom:gsub("local allowed = %b{}", function() return "local allowed = " .. tbl end)
  end
  return a
end
local combat = copy(g2("Next: Berserker Stance").triggers[2])
assert(combat.trigger.event == "Conditions" and combat.trigger.use_incombat, "no combat trigger on the stance hint")
local power = copy(g2("Next: Heroic Strike").triggers[1])
assert(power.trigger.event == "Power", "no Power trigger on the Heroic Strike cue")
local aoe = copy(g2("Next: Cleave").triggers[3])
assert(aoe.trigger.custom:match("2%+ enemies"), "no enemy count trigger on the Cleave cue")
local function custom(code, events, untrig)
  return { trigger = { type = "custom", custom_type = "status", check = "event", unit = "player", debuffType = "HELPFUL", events = events, custom = code },
           untrigger = { custom = untrig } }
end
local function known(ids)
  local list = table.concat(ids, ", ")
  local body = ("local function known() for _, id in ipairs({ %s }) do if IsPlayerSpell and IsPlayerSpell(id) then return true end end return false end"):format(list)
  return custom("-- warrior-hud: spell known\nfunction()\n" .. body .. "\nreturn known()\nend",
    "SPELLS_CHANGED PLAYER_ENTERING_WORLD", "function()\n" .. body .. "\nreturn not known()\nend")
end
-- Overpower window: a dodge gives a combo point (as SpellActivationOverlay reads it on Forever);
-- open for 5 s, closed when the points drop to 0 (Overpower used or the target changed).
local OP_WINDOW = [[-- warrior-hud: Overpower window (dodge combo point)
function(event, unit, powerType)
  local e = aura_env
  if event == "UNIT_POWER_UPDATE" then
    if issecretvalue and (issecretvalue(unit) or issecretvalue(powerType)) then return e.opUntil ~= nil and GetTime() < e.opUntil end
    if powerType == "COMBO_POINTS" then
      local cp = UnitPower("player", (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4)
      if type(cp) == "number" and (canaccessvalue == nil or canaccessvalue(cp)) then
        local prev = e.cp or 0
        if cp > prev then
          e.opUntil = GetTime() + 5
          C_Timer.After(5.05, function() WeakAuras.ScanEvents("WARRIOR_HUD_OVERPOWER") end)
        elseif cp == 0 then
          e.opUntil = nil
        end
        e.cp = cp
      end
    end
  elseif event == "PLAYER_TARGET_CHANGED" then
    e.opUntil, e.cp = nil, 0
  end
  return e.opUntil ~= nil and GetTime() < e.opUntil
end]]
local function opWindow()
  return custom(OP_WINDOW, "UNIT_POWER_UPDATE:player PLAYER_TARGET_CHANGED WARRIOR_HUD_OVERPOWER",
    "function() local e = aura_env return not (e.opUntil ~= nil and GetTime() < e.opUntil) end")
end
-- Rend due: debuffs can't be read in combat, your own casts can. Timed from your last Rend on this
-- target by rank (9 to 21 s). Targets are told apart by GUID; if that's secret, a target change
-- counts as a fresh target. Quiet when Execute only lacks rage (the Execute phase).
local REND_DUE = [[-- warrior-hud: Rend due
function(event, unit, _, spellID)
  local e = aura_env
  local function plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
  local DUR = { [772] = 9, [6546] = 12, [6547] = 15, [6548] = 18, [11572] = 21, [11573] = 21, [11574] = 21 }
  e.rend = e.rend or {}
  local guid = UnitGUID("target")
  if not plain(guid) then guid = "target" end
  if event == "PLAYER_TARGET_CHANGED" then
    e.rend.target = nil
  elseif event == "PLAYER_REGEN_ENABLED" then
    e.rend = {}
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" and plain(spellID) and DUR[spellID] then
    e.rend[guid] = GetTime() + DUR[spellID]
    C_Timer.After(DUR[spellID] + 0.05, function() WeakAuras.ScanEvents("WARRIOR_HUD_REND") end)
  end
  local foe = UnitCanAttack("player", "target")
  if not plain(foe) then foe = UnitExists("target") end
  if plain(foe) and not foe then return false end
  if C_Spell and C_Spell.IsSpellUsable then
    local ok, noRage = C_Spell.IsSpellUsable("Execute")
    if plain(ok) and plain(noRage) and noRage and not ok then return false end
  end
  return GetTime() >= (e.rend[guid] or 0)
end]]
local function rendDue()
  return custom(REND_DUE, "UNIT_SPELLCAST_SUCCEEDED:player PLAYER_TARGET_CHANGED PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED SPELL_UPDATE_USABLE WARRIOR_HUD_REND",
    "function() return true end")
end
local BOSS = [[-- warrior-hud: fighting a boss
function()
  local function plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
  if UnitExists and plain(UnitExists("boss1")) and UnitExists("boss1") then return true end
  if IsEncounterInProgress and plain(IsEncounterInProgress()) and IsEncounterInProgress() then return true end
  local c = UnitClassification and UnitClassification("target")
  if plain(c) and c == "worldboss" then return true end
  local l = UnitLevel and UnitLevel("target")
  return plain(l) and l == -1
end]]
local function boss()
  return custom(BOSS, "PLAYER_TARGET_CHANGED UNIT_CLASSIFICATION_CHANGED:target ENCOUNTER_START ENCOUNTER_END INSTANCE_ENCOUNTER_ENGAGE_UNIT PLAYER_REGEN_DISABLED",
    "function() return true end")
end

local OP_IDS, SP_IDS = { 7384, 7887, 11584, 11585 }, { 1310222 }
local RD_IDS = { 772, 6546, 6547, 6548, 11572, 11573, 11574 }
local BATTLE, BERSERKER = 17, 19
local OP_RAGE, EXEC_RAGE, HS_RAGE, CLEAVE_RAGE = "40", "25", "60", "30"

-- Build an aura's triggers from named atoms; logic uses the names, e.g. "U_WW and not E".
local function setTriggers(d, atoms, logic, iconFrom)
  local idx, list = {}, {}
  for i, a in ipairs(atoms) do idx[a[1]] = i; list[i] = a[2] end
  local code = logic:gsub("[%a_][%w_]*", function(w)
    if w == "and" or w == "or" or w == "not" then return w end
    return "t[" .. assert(idx[w], "unknown atom " .. w .. " in " .. d.id) .. "]"
  end)
  list.disjunctive, list.customTriggerLogic = "custom", "function(t) return " .. code .. " end"
  list.activeTriggerMode = idx[iconFrom or atoms[1][1]]
  d.triggers = list
  return idx
end
local function A(name, trig) return { name, trig } end
local function place(d, like)
  d.xOffset, d.yOffset, d.width, d.height = like.xOffset, like.yOffset, like.width, like.height
end
local function newAura(id, from, parent, after)
  local d = copy(from)
  d.id, d.uid, d.parent = id, stableUid(id), parent
  t.c[#t.c + 1] = d
  byId[id] = d
  local p = get(parent).controlledChildren
  local at = #p + 1
  if after then for i, c in ipairs(p) do if c == after then at = i + 1 end end end
  table.insert(p, at, id)
  return d
end
local function glowColor(d, rgb) for _, sr in ipairs(d.subRegions) do if sr.type == "subglow" then sr.glowColor = { rgb[1], rgb[2], rgb[3], 0.4 } end end end
local function fadeWhen(d, checks) -- alpha 0 while all checks hold
  d.conditions = d.conditions or {}
  d.conditions[#d.conditions + 1] = { check = #checks == 1 and checks[1] or { variable = "AND", checks = checks }, changes = { { property = "alpha", value = 0 } } }
end
-- Grey (and no glow) until the spell is usable: the Whirlwind icon's own first condition.
local greyTpl = copy(ww.conditions[1])
assert(greyTpl.check.trigger == 1 and greyTpl.check.variable == "show", "unexpected Whirlwind condition")
local function greyUntil(d, i) local c = copy(greyTpl); c.check.trigger = i; d.conditions = { c } end
local YELLOW, ORANGE, RED = { 1, 0.82, 0 }, { 1, 0.5, 0 }, { 1, 0.15, 0.1 }

-- Shared sub-expressions (names of atoms each aura must include).
local WWc = "((U_WW or (NB and R_WW)) and not E)"       -- Whirlwind is the Next press
local SPc = "(K_SP and (U_SP or (NBT and R_SP)))"      -- Spearing Strike ready (any stance)
local OPc = "(K_OP and (U_OP or OPW))"                  -- Overpower open
local RDc = "(K_RD and RDUE and not AOE and not E)"     -- Rend has run out (single target)
local function atomsRD() return { A("K_RD", known(RD_IDS)), A("RDUE", rendDue()), A("U_RD", usable("Rend")) } end
local function atomsWW() return { A("U_WW", usable("Whirlwind")), A("NB", wrong({ BERSERKER })), A("R_WW", ready("Whirlwind")), A("E", usable("Execute")) } end
local function atomsSP() return { A("K_SP", known(SP_IDS)), A("U_SP", usable("Spearing Strike")), A("NBT", wrong({ BATTLE })), A("R_SP", ready("Spearing Strike")) } end
local function atomsOP() return { A("K_OP", known(OP_IDS)), A("U_OP", usable("Overpower")), A("OPW", opWindow()) } end
local function cat(...) local r = {} for _, l in ipairs({ ... }) do for _, a in ipairs(l) do r[#r + 1] = a end end return r end

-- 3. Centre slot (Fury Guide 2 - Next), bottom to top: Whirlwind, Execute, Bloodthirst, Spearing
-- Strike, Overpower. Whirlwind, Execute and Bloodthirst exclude each other by logic; Overpower
-- draws on top of the rest and fades above 40 rage while you're not yet in Battle Stance. Once in
-- Battle Stance, a usable Overpower or Spearing Strike comes before Whirlwind / Bloodthirst (you
-- swapped for it).
local NEXT = "Fury Guide 2 - Next"
setTriggers(ww, atomsWW(), WWc)
ww.conditions = { ww.conditions[1] } -- grey until usable

local ex = g2("Next: Execute")
setTriggers(ex, { A("U_E", usable("Execute")) }, "U_E")
ex.conditions = { ex.conditions[1] }

local bt = g2("Next: Bloodthirst")
setTriggers(bt, cat({ A("U_BT", usable("Bloodthirst")) }, atomsWW(), { A("AOE", copy(aoe)) }, atomsSP()),
  "U_BT and not " .. WWc .. " and not E and not (AOE and " .. SPc .. ")")
bt.conditions = { bt.conditions[1] }

local sp = newAura("Next: Spearing Strike" .. G, ww, NEXT, "Next: Bloodthirst" .. G)
local spIdx = setTriggers(sp, cat(atomsSP(), atomsWW(), { A("AOE", copy(aoe)), A("U_BT", usable("Bloodthirst")) }),
  SPc .. " and not (" .. WWc .. " and not U_SP) and not E and not (not AOE and U_BT and not U_SP)", "U_SP")
greyUntil(sp, 2)
-- Pictures: an unusable spell's Action Usable trigger has none (a "?"), so these take theirs from
-- the cooldown trigger (ready whenever this shows) or a fixed texture.
sp.iconSource = spIdx.R_SP

-- Rend: under the presses above; grey until Battle Stance, gone above 40 rage until you're in it.
local rd = newAura("Next: Rend" .. G, ww, NEXT, "Next: Spearing Strike" .. G)
do
  local idx = setTriggers(rd, cat(atomsRD(), atomsWW(), atomsSP(), atomsOP(), { A("AOE", copy(aoe)), A("U_BT", usable("Bloodthirst")), A("P", copy(power)) }),
    RDc .. " and not " .. WWc .. " and not U_BT and not " .. SPc .. " and not " .. OPc, "U_RD")
  greyUntil(rd, idx.U_RD)
  rd.iconSource, rd.displayIcon = 0, "Interface\\Icons\\Ability_Gouge"
  fadeWhen(rd, { { trigger = idx.NBT, variable = "show", value = 1 }, { trigger = idx.P, variable = "power", op = ">", value = OP_RAGE } })
end

local op = newAura("Next: Overpower" .. G, ww, NEXT, "Next: Spearing Strike" .. G)
local opIdx = setTriggers(op, cat(atomsOP(), atomsWW(), { A("NBT", wrong({ BATTLE })), A("P", copy(power)) }),
  OPc .. " and not (" .. WWc .. " and not U_OP)", "U_OP") -- already in Battle Stance: Overpower first
greyUntil(op, opIdx.U_OP)
op.iconSource, op.displayIcon = 0, "Interface\\Icons\\Ability_MeleeDamage"
fadeWhen(op, { { trigger = opIdx.NBT, variable = "show", value = 1 }, { trigger = opIdx.P, variable = "power", op = ">", value = OP_RAGE } })
-- Draw Overpower last in the Next group (on top).
do
  local p = get(NEXT).controlledChildren
  for i, c in ipairs(p) do if c == op.id then table.remove(p, i) break end end
  p[#p + 1] = op.id
end

-- 4. Left slot: Reckless Swings (also in Execute), Berserker Rage (not while Execute is usable),
-- Bloodrage, as before, but quiet while Overpower or Spearing Strike is the Next press.
-- Both also give way to Rend: by logic when it's usable (Battle Stance), by fading at 40 rage or less
-- when you'd swap for it (the rest of Rend's rule already holds whenever they show).
local function fadeForRend(d, idx)
  fadeWhen(d, { { trigger = idx.K_RD, variable = "show", value = 1 }, { trigger = idx.RDUE, variable = "show", value = 1 },
    { trigger = idx.AOE, variable = "show", value = 0 }, { trigger = idx.E, variable = "show", value = 0 },
    { trigger = idx.P, variable = "power", op = "<=", value = OP_RAGE } })
end
local rs = g2("Next: Reckless Swings")
do
  local idx = setTriggers(rs, cat({ A("U_RS", usable("Reckless Swings")), A("U_BT", usable("Bloodthirst")) }, atomsWW(), atomsSP(), atomsOP(), atomsRD(), { A("AOE", copy(aoe)), A("P", copy(power)) }),
    "U_RS and not " .. WWc .. " and not (U_BT and not E) and not (" .. SPc .. " and not E) and not " .. OPc .. " and not (U_RD and " .. RDc .. ")")
  fadeForRend(rs, idx)
end
local br = g2("Next: Berserker Rage")
do
  local old = br.triggers
  local atoms = { A("U_BR", usable("Berserker Rage")), A("NBR", wrong({ BERSERKER })), A("R_BR", ready("Berserker Rage")),
    A("U_RS", usable("Reckless Swings")), A("U_BT", usable("Bloodthirst")), A("P", copy(power)), A("U_BRAGE", usable("Bloodrage")) }
  atoms = cat(atoms, atomsWW(), atomsSP(), atomsOP(), atomsRD(), { A("AOE", copy(aoe)) })
  -- Bloodrage wins the slot under 90 rage can't be decided by logic either; keep the old rule's
  -- layering: Berserker Rage hides while Bloodrage's own cue is the better press (same as Guide 1).
  local idx = setTriggers(br, atoms, "(U_BR or (NBR and R_BR)) and not " .. WWc .. " and not E and not U_BT and not U_RS and not "
    .. SPc .. " and not " .. OPc .. " and not (P and U_BRAGE) and not (U_RD and " .. RDc .. ")")
  fadeForRend(br, idx)
  assert(#old >= 10)
end
local brg = g2("Next: Bloodrage")
do
  local logic = brg.triggers.customTriggerLogic
  local k = #brg.triggers
  brg.triggers[k + 1] = opWindow(); brg.triggers[k + 2] = known(OP_IDS)
  brg.triggers.customTriggerLogic = logic:gsub(" end$", (" and not (t[%d] and t[%d]) end"):format(k + 1, k + 2))
end

-- 5. Right slot, bottom to top: Heroic Strike / Cleave (60+ / 30+), Victory Rush, Berserker
-- Stance hint, Battle Stance hint.
for _, id in ipairs({ "Next: Heroic Strike", "Next: Heroic Strike (raid)" }) do g2(id).conditions[1].check.value = HS_RAGE end
g2("Next: Cleave").conditions[1].check.value = CLEAVE_RAGE

local bz = g2("Next: Berserker Stance")
do
  local atoms = { A("NB", wrong({ BERSERKER })), A("C", copy(combat)), A("R_WW", ready("Whirlwind")), A("R_BR", ready("Berserker Rage")),
    A("R_BZ", copy(bz.triggers[5])), A("U_OP", usable("Overpower")), A("U_SP", usable("Spearing Strike")), A("E", usable("Execute")), A("P", copy(power)), A("AOE", copy(aoe)) }
  atoms = cat(atoms, atomsRD())
  -- Already in Battle Stance with Rend run out: Rend before swapping back, unless Whirlwind is ready.
  local idx = setTriggers(bz, atoms, "NB and C and (R_WW or R_BR) and not U_OP and not U_SP and not (U_RD and " .. RDc .. " and not R_WW)", "R_BZ")
  bz.iconSource = idx.R_BZ
  -- In Execute above 25 rage: one more Execute before swapping back.
  fadeWhen(bz, { { trigger = idx.E, variable = "show", value = 1 }, { trigger = idx.P, variable = "power", op = ">", value = EXEC_RAGE } })
end

local bs = newAura("Next: Battle Stance" .. G, bz, "Fury Guide 2 - Next Steps")
do
  bs.conditions = {}
  local rBattle = copy(bz.triggers[bz.iconSource]); rBattle.trigger.spellName = "Battle Stance"
  local atoms = cat({ A("NBT", wrong({ BATTLE })), A("C", copy(combat)), A("R_BS", rBattle), A("P", copy(power)), A("AOE", copy(aoe)), A("U_BT", usable("Bloodthirst")) },
    atomsOP(), atomsWW(), { A("K_SP", known(SP_IDS)), A("U_SP", usable("Spearing Strike")), A("R_SP", ready("Spearing Strike")) }, atomsRD())
  local rdNext = "(" .. RDc .. " and not " .. WWc .. " and not U_BT)"
  local spNext = "(K_SP and R_SP and not " .. WWc .. " and not E and not (not AOE and U_BT))"
  local idx = setTriggers(bs, atoms, "NBT and C and ((" .. OPc .. " and not " .. WWc .. ") or " .. spNext .. " or " .. rdNext .. ")", "R_BS")
  bs.iconSource = idx.R_BS
  -- Too much rage to swap for Overpower or Rend (only 25 is kept): fade, unless Spearing Strike wants it.
  fadeWhen(bs, { { trigger = idx.P, variable = "power", op = ">", value = OP_RAGE }, { trigger = idx.R_SP, variable = "show", value = 0 } })
  fadeWhen(bs, { { trigger = idx.P, variable = "power", op = ">", value = OP_RAGE }, { trigger = idx.K_SP, variable = "show", value = 0 } })
  glowColor(bs, YELLOW)
end

-- 6. Right of Sunder: Rend (on the target), check or red X; Battle Shout (on you) only while missing.
local sunder = g2("Sunder Armor")
local SIDE, CHECK, CGAP = sunder.width, 34, 4
local x = sunder.xOffset + SIDE / 2 + CGAP + CHECK / 2
for _, c in ipairs({ { "Rend", "target", "HARMFUL" }, { "Battle Shout", "player", "HELPFUL" } }) do
  for _, kind in ipairs(c[1] == "Battle Shout" and { "missing" } or { "debuff", "missing" }) do
    local tpl = get("Thunder Clap " .. kind .. " (Prot HUD)")
    local id = c[1] .. " " .. (kind == "debuff" and "active" or "missing") .. G
    local d = byId[id] or newAura(id, tpl, "Fury Guide 2 - Cooldowns")
    d.load = copy(sunder.load); d.load.use_never = nil
    local tr = d.triggers[1].trigger
    tr.unit, tr.debuffType, tr.auraRankSpellIDs = c[2], c[3], { c[1] }
    d.xOffset, d.yOffset, d.width, d.height = x, sunder.yOffset, CHECK, CHECK
    d.anchorFrameType, d.anchorPoint, d.selfPoint = "SCREEN", "CENTER", "CENTER"
  end
  x = x + CHECK + CGAP
end

-- 7. Boss cues on Death Wish (under 30%) and Recklessness (under 15%).
local cueTpl = get("Shield Wall low health cue (Prot HUD)")
for _, c in ipairs({ { "Death Wish", "30" }, { "Recklessness", "15" } }) do
  local icon = g2(c[1])
  local id = c[1] .. " boss cue" .. G
  local d = byId[id] or newAura(id, cueTpl, "Fury Guide 2 - Cooldowns", icon.id)
  d.load = copy(icon.load); d.load.use_never = nil; d.load.use_combat = true
  local hp = copy(cueTpl.triggers[1]); hp.trigger.unit = "target"
  local idx = setTriggers(d, { A("HP", hp), A("U", usable(c[1])), A("BOSS", boss()) }, "HP and U and BOSS", "U")
  d.iconSource = idx.U
  d.conditions = { { check = { trigger = idx.HP, variable = "percenthealth", op = ">=", value = c[2] }, changes = { { property = "alpha", value = 0 } } } }
  place(d, icon); d.anchorFrameType, d.anchorPoint, d.selfPoint = "SCREEN", "CENTER", "CENTER"
  for _, sr in ipairs(d.subRegions) do
    if sr.type == "subglow" then local o = -math.floor(12.5 * icon.width / 64 * 2 + 0.5) / 2; sr.glowXOffset, sr.glowYOffset = o, o end
  end
  glowColor(d, ORANGE)
end

-- 8. Checks.
local ids = {}
for _, d in ipairs(t.c) do assert(not ids[d.id], "duplicate " .. d.id); ids[d.id] = d end
local uids = {}
for _, d in ipairs(t.c) do if d.uid then assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true end end
for _, d in ipairs({ t.d, unpack(t.c) }) do
  for _, c in ipairs(d.controlledChildren or {}) do assert(ids[c] and ids[c].parent == d.id, d.id .. " lists " .. c .. " wrongly") end
  if d.parent then assert(ids[d.parent] or d.parent == t.d.id, d.id .. ": parent missing") end
  if d.triggers and d.triggers.customTriggerLogic then
    for n in d.triggers.customTriggerLogic:gmatch("t%[(%d+)%]") do assert(d.triggers[tonumber(n)], d.id .. ": logic uses missing t[" .. n .. "]") end
  end
end
local s = encode(t)
assert(#decode(s).c == #t.c, "round trip failed")
local n = 0 for _, d in ipairs(t.c) do if d.id:match("Fury Guide 2") then n = n + 1 end end
io.stderr:write(("ok: Fury Guide 2 HUD, %d auras (Guide 1 set to Load: Never), %d auras in all, %d chars\n"):format(n, #t.c, #s))
io.write(s)
