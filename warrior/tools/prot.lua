-- Usage: luajit prot.lua <libdir> <protection/import.txt> <fury/import.txt> > out
-- (the Fury string only supplies the settings of a self-centering lane)
-- Protection layout and cues, after WoWSims' default Protection rotation (wowsims/forever af82f56,
-- ui/specs/warrior/protection/apls/default.apl.json). Run after cues.lua. Safe to re-run.
--   * Cooldown lanes: the one cooldown lane becomes two fixed rows under the bars, each shortest to longest
--     cooldown. Offensive: Blood Fury, Retaliation, Recklessness. Defensive: Taunt, trinkets,
--     Challenging Shout, Shield Wall. The defensive row closes up and re-centers when a trinket has no Use
--     effect; the Shield Wall glows are anchored to the Shield Wall icon so they follow it.
--   * Blood Fury: glows in combat whenever it's ready (the sim uses it on cooldown).
--   * Shield Block: glows when ready and rage is 40+, or when ready while Revenge isn't usable (the sim's two
--     Shield Block rules; the sim's "Revenge ready within 1.5 s" needs a cooldown time, hidden in combat).
--   * Shield Wall: glows when ready and your health is under 35% (the sim's rule), or when ready and your
--     target has an enrage buff (Enrage, Frenzy, Berserk; by name).
--   * Thunder Clap, Demoralizing Shout: glow when missing from the target or under 6 s left (the sim
--     refreshes both at 6 s). Thunder Clap also glows when ready with 3+ enemies in melee.
--   * Sunder Armor: also glows under 10 s left (the sim refreshes Sunder at 10 s).
local libdir, infile, furyfile = arg[1], arg[2], arg[3]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local TAG = "Prot HUD"
local OFFENSIVE = { "Blood Fury", "Retaliation", "Recklessness" }
local DEFENSIVE = { "Taunt", "Trinket 1", "Trinket 2", "Challenging Shout", "Shield Wall" }
local BOSS_ENRAGE = { "Enrage", "Frenzy", "Berserk" }
local SIZE, GAP = 36, 4

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Protection Warrior HUD", "expects the Protection spec string")
local byId = { [t.d.id] = t.d }
for _, d in ipairs(t.c) do byId[d.id] = d end
local function name(n) return n .. " (" .. TAG .. ")" end
local function get(n) return assert(byId[name(n)] or byId[n], "missing aura " .. n) end
local function log(s) io.stderr:write(s .. "\n") end

local function stableUid(id)
  local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local out = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local n = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; out[i] = A:sub(n + 1, n + 1) end
  return table.concat(out)
end
local function detach(d)
  local parent = byId[d.parent]
  for i, n in ipairs(parent.controlledChildren) do if n == d.id then table.remove(parent.controlledChildren, i); break end end
end
local function attach(d, parentId)
  d.parent = parentId
  table.insert(byId[parentId].controlledChildren, d.id)
end
local function add(d, parentId)
  if byId[d.id] then log("  = " .. d.id .. " (already there)"); return byId[d.id], false end
  d.uid = stableUid(d.id)
  byId[d.id] = d
  t.c[#t.c + 1] = d
  attach(d, parentId)
  log("  + " .. d.id)
  return d, true
end

local GLOW = { type = "subglow", glow = false, useGlowColor = false, glowColor = { 1, 1, 1, 1 }, glowType = "buttonOverlay",
  glowLines = 8, glowFrequency = 0.25, glowDuration = 1, glowLength = 10, glowThickness = 1, glowScale = 1,
  glowBorder = false, glowXOffset = 0, glowYOffset = 0 }
local function usableTrigger(spell) return { trigger = { type = "spell", event = "Action Usable", unit = "player",
  spellName = spell, use_exact_spellName = false, names = {}, debuffType = "HELPFUL",
  subeventPrefix = "SPELL", subeventSuffix = "_CAST_START" }, untrigger = {} } end
local function rageTrigger() return { trigger = { type = "unit", event = "Power", unit = "player", use_unit = true,
  use_powertype = true, powertype = 1, debuffType = "HELPFUL", names = {} }, untrigger = {} } end
local function healthTrigger() return { trigger = { type = "unit", event = "Health", unit = "player", use_unit = true,
  debuffType = "HELPFUL", names = {} }, untrigger = {} } end
local function countTrigger(min)
  local mark = ("-- warrior-hud: %d+ enemies in melee"):format(min)
  return { trigger = { type = "custom", custom_type = "status", check = "update", debuffType = "HELPFUL", names = {}, unit = "player",
    custom = mark .. ([[

function()
  local e = aura_env
  local now = GetTime()
  if e.nextCount and now < e.nextCount then return e.many end
  e.nextCount = now + 0.2
  local n = 0
  for i = 1, 40 do
    local u = "nameplate" .. i
    if UnitExists(u) then
      local hostile, inRange, fighting = UnitCanAttack("player", u), C_Spell.IsSpellInRange("Sunder Armor", u), UnitAffectingCombat(u)
      if not issecretvalue(hostile) and not issecretvalue(inRange) and not issecretvalue(fighting)
        and hostile and inRange and fighting then
        n = n + 1
        if n >= MIN then break end
      end
    end
  end
  e.many = n >= MIN
  return e.many
end]]):gsub("MIN", tostring(min)) },
    untrigger = { custom = "function() return not aura_env.many end" } }
end

-- A glowing plain icon over `base`: shown while `logic` holds, alpha 0 while `curve` (a number check) holds.
local function overlay(base, id, texture, triggers, logic, curve)
  local d = copy(base)
  d.id = id
  d.triggers = { disjunctive = "custom", customTriggerLogic = logic, activeTriggerMode = 1 }
  for i, tr in ipairs(triggers) do d.triggers[i] = tr end
  d.iconSource, d.displayIcon = 0, texture
  d.cooldown = false
  local glow = copy(GLOW); glow.glow = true
  d.subRegions = { { type = "subbackground" }, glow }
  d.conditions = curve and { { check = curve, changes = { { property = "alpha", value = 0 } } } } or {}
  d.load = copy(d.load or {}); d.load.use_combat = true
  d.frameStrata = 4
  return d
end

-- Invisible Modern aura over `base` whose glow is lit while the aura is active and `spell` is ready.
local function auraGlow(template, base, id, unit, filter, names, spell)
  local g = copy(template)
  g.id = id
  g.width, g.height, g.xOffset, g.yOffset = base.width, base.height, base.xOffset, base.yOffset
  g.color, g.cooldown, g.frameStrata = { 1, 1, 1, 0 }, false, 4
  local tr = g.triggers[1].trigger
  tr.unit, tr.debuffType, tr.auraRankSpellIDs = unit, filter, copy(names)
  tr.secretShowOn, tr.secretUseStacks, tr.secretStacksOperator, tr.secretStacks = "showOnActive", nil, nil, nil
  g.triggers = { g.triggers[1], usableTrigger(spell), activeTriggerMode = 1, disjunctive = "any" }
  g.blizzardAuraDisplay = { maxIcons = 1, growth = "CENTER_HORIZONTAL", spacing = 4, duration = false, stacks = false }
  g.subRegions = { copy(GLOW) }
  g.conditions = { { check = { variable = "AND", checks = {
      { trigger = 1, variable = "faAuraActive", value = 1 },
      { trigger = 2, variable = "show", value = 1 } } },
    changes = { { property = "sub.1.glow", value = true } } } }
  g.load = copy(g.load or {}); g.load.use_combat = true
  return g
end

local function subIndex(d, kind)
  for i, s in ipairs(d.subRegions or {}) do if s.type == kind then return i end end
end
local function hasCondition(d, property, variable)
  for _, c in ipairs(d.conditions or {}) do
    for _, ch in ipairs(c.changes or {}) do
      if (not property or ch.property == property) and (not variable or c.check.variable == variable) then return true end
    end
  end
end

-- 1. Two fixed cooldown lanes.
local oldLane = byId[name("Cooldown Lane")] or byId["Prot HUD - Cooldown Lane"]
if oldLane then
  local template = get("Prot HUD - Ability Lane")
  local root = byId[oldLane.parent]
  for i, n in ipairs(root.controlledChildren) do if n == oldLane.id then table.remove(root.controlledChildren, i); break end end
  for i, d in ipairs(t.c) do if d == oldLane then table.remove(t.c, i); break end end
  byId[oldLane.id] = nil
  for row, spec in ipairs({ { "Prot HUD - Offensive Lane", OFFENSIVE }, { "Prot HUD - Defensive Lane", DEFENSIVE } }) do
    local lane = copy(template)
    lane.id, lane.controlledChildren = spec[1], {}
    lane.xOffset, lane.yOffset = 0, oldLane.yOffset - (row - 1) * (SIZE + GAP)
    add(lane, root.id)
    local left = -((#spec[2] * SIZE + (#spec[2] - 1) * GAP) / 2) + SIZE / 2
    for i, n in ipairs(spec[2]) do
      local d = get(n)
      d.parent = nil
      attach(d, lane.id)
      d.xOffset, d.yOffset = left + (i - 1) * (SIZE + GAP), 0
      d.anchorPoint, d.selfPoint = "CENTER", "CENTER"
      log(("  %s -> %s x %d"):format(d.id, lane.id, d.xOffset))
    end
  end
end
local offLane, defLane = get("Prot HUD - Offensive Lane"), get("Prot HUD - Defensive Lane")

-- 1b. The defensive row becomes self-centering, like the Fury cooldown lane, so hidden trinkets leave no gap.
if defLane.regionType ~= "dynamicgroup" then
  local ff = assert(furyfile, "pass the Fury string as the third argument"); local fh = assert(io.open(ff), "cannot open " .. ff); local fury = decode(fh:read("*a"))
  local template
  for _, d in ipairs(fury.c) do if d.id == "Fury HUD - Cooldown Lane" then template = d end end
  assert(template and template.regionType == "dynamicgroup", "Fury cooldown lane not found")
  local keep = { id = defLane.id, uid = defLane.uid, parent = defLane.parent, controlledChildren = defLane.controlledChildren,
    xOffset = defLane.xOffset, yOffset = defLane.yOffset, load = defLane.load }
  for k in pairs(defLane) do defLane[k] = nil end
  for k, v in pairs(copy(template)) do defLane[k] = v end
  for k, v in pairs(keep) do defLane[k] = v end
  for _, n in ipairs(defLane.controlledChildren) do byId[n].xOffset, byId[n].yOffset = 0, 0 end
  log("  ~ " .. defLane.id .. " is self-centering")
end

-- 2. Blood Fury glows in combat while ready.
local bf = get("Blood Fury")
if not hasCondition(bf, "sub." .. (subIndex(bf, "subglow") or 0) .. ".glow") then
  bf.subRegions[#bf.subRegions + 1] = copy(GLOW)
  local glowIndex = #bf.subRegions
  local combat
  for i, tr in ipairs(bf.triggers) do if tr.trigger.event == "Conditions" and tr.trigger.use_incombat then combat = i end end
  assert(combat, "Blood Fury has no in-combat trigger")
  local usable = #bf.triggers + 1
  bf.triggers[usable] = usableTrigger("Blood Fury")
  bf.conditions[#bf.conditions + 1] = { check = { variable = "AND", checks = {
      { trigger = usable, variable = "show", value = 1 }, { trigger = combat, variable = "show", value = 1 } } },
    changes = { { property = "sub." .. glowIndex .. ".glow", value = true } } }
  log("  ~ Blood Fury glows while ready")
end

-- 3. Shield Block: ready and 40+ rage.
local sb = get("Shield Block")
add(overlay(sb, name("Shield Block cue"), "Interface\\Icons\\Ability_Defend",
  { rageTrigger(), usableTrigger("Shield Block") }, "function(t) return t[1] and t[2] end",
  { trigger = 1, variable = "power", op = "<", value = "40" }), sb.parent)
add(overlay(sb, name("Shield Block Revenge cue"), "Interface\\Icons\\Ability_Defend",
  { usableTrigger("Shield Block"), usableTrigger("Revenge") }, "function(t) return t[1] and not t[2] end"), sb.parent)

-- 4. Shield Wall: ready and under 35% health, or ready while the target is enraged.
local sw = get("Shield Wall")
add(overlay(sw, name("Shield Wall low health cue"), "Interface\\Icons\\Ability_Warrior_ShieldWall",
  { healthTrigger(), usableTrigger("Shield Wall") }, "function(t) return t[1] and t[2] end",
  { trigger = 1, variable = "percenthealth", op = ">=", value = "35" }), defLane.parent)
local sunder = get("Sunder Armor")
add(auraGlow(sunder, sw, name("Shield Wall boss enrage glow"), "target", "HELPFUL", BOSS_ENRAGE, "Shield Wall"), defLane.parent)
for _, n in ipairs({ "Shield Wall low health cue", "Shield Wall boss enrage glow" }) do
  local d = get(n)
  if d.parent ~= defLane.parent then detach(d); attach(d, defLane.parent) end
  d.anchorFrameType, d.anchorFrameFrame, d.anchorFrameParent = "SELECTFRAME", "WeakAuras:" .. sw.id, false
  d.anchorPoint, d.selfPoint, d.xOffset, d.yOffset = "CENTER", "CENTER", 0, 0
  d.width, d.height = sw.width, sw.height
end

-- 5. Debuffs: glow when missing or about to fall off.
local REFRESH = { ["Thunder Clap"] = 6, ["Demoralizing Shout"] = 6, ["Sunder Armor"] = 10 }
for _, n in ipairs({ "Sunder Armor", "Thunder Clap", "Demoralizing Shout" }) do
  local d = get(n)
  if not hasCondition(d, nil, "faAuraRemaining") then
    d.subRegions[#d.subRegions + 1] = copy(GLOW)
    d.conditions = d.conditions or {}
    d.conditions[#d.conditions + 1] = { check = { trigger = 1, variable = "faAuraRemaining", op = "<", value = REFRESH[n] },
      changes = { { property = "sub." .. #d.subRegions .. ".glow", value = true } } }
    log(("  ~ %s glows under %d s left"):format(d.id, REFRESH[n]))
  end
  if n ~= "Sunder Armor" then
    local m = copy(get("Sunder Armor missing cue"))
    m.id = name(n .. " missing cue")
    m.xOffset, m.yOffset = d.xOffset, d.yOffset
    m.triggers[1].trigger.auraRankSpellIDs = copy(d.triggers[1].trigger.auraRankSpellIDs)
    add(m, d.parent)
  end
end

-- 6. Thunder Clap with 3+ enemies in melee.
local tc = get("Thunder Clap")
local aoe = overlay(tc, name("Thunder Clap AoE cue"), "Interface\\Icons\\Spell_Nature_ThunderClap",
  { usableTrigger("Thunder Clap"), countTrigger(3) }, "function(t) return t[1] and t[2] end")
aoe.regionType, aoe.subRegions[1] = "icon", { type = "subbackground" }
add(aoe, tc.parent)

-- Rebuild the child list depth-first from the root so every group comes before its children.
local ordered = {}
local function walk(id)
  for _, n in ipairs(byId[id].controlledChildren or {}) do
    local d = assert(byId[n], "missing child " .. n)
    assert(d.parent == id, "parent mismatch for " .. n)
    ordered[#ordered + 1] = d
    walk(n)
  end
end
walk(t.d.id)
assert(#ordered == #t.c, ("lost auras: %d listed, %d reachable"):format(#t.c, #ordered))
t.c = ordered

local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
log(("ok: %s, %d auras, %d chars"):format(t.d.id, #t.c, #out))
io.write(out)
