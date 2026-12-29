-- Usage: luajit cues.lua <libdir> <in.txt> fury|prot > out
-- Adds glowing cues on top of the HUD and a proc lane. Run once per spec string.
--   * Heroic Strike: glowing copy over the middle slot while rage is at the threshold and it isn't queued.
--   * Cleave: glowing cue in its own slot right of the ability lane, at the Cleave rage threshold, only with
--     2+ enemies in melee. Heroic Strike cues only show with fewer. Enemies are counted from nameplates:
--     hostile, in-combat nameplates in Sunder Armor range (needs enemy nameplates on).
--   * Bloodrage: glowing copy over the Bloodrage icon while it is ready and rage is below the threshold.
--   * Execute: glows whenever usable.
--   * Sunder Armor: glows when missing from the target or below 5 stacks.
--   * Proc lane: damage buffs on the player, above the ability lane.
-- Rage is secret in combat. ForeverAuras can still set Alpha from a Power condition, so each rage cue is
-- always "shown" by its triggers and made invisible (alpha 0) on the wrong side of the threshold.
local libdir, infile, spec = arg[1], arg[2], arg[3]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local TAG = spec == "fury" and "Fury HUD" or "Prot HUD"
local SETTINGS = {
  fury = { cleave = 25, hs = { { name = "Heroic Strike cue (raid)", rage = 50, raid = true }, { name = "Heroic Strike cue", rage = 65, raid = false } },
           hsHiddenInExecute = true, bloodrage = 90 },
  prot = { cleave = 40, hs = { { name = "Heroic Strike cue", rage = 20 } }, bloodrage = 90 },
}
local S = assert(SETTINGS[spec], "spec must be fury or prot")
local RAID = { ten = true, twenty = true, twentyfive = true, fortyman = true, flexible = true }
local NOT_RAID = { none = true, scenario = true, party = true, pvp = true, arena = true, ratedpvp = true, ratedarena = true }
local PROCS = { "Enrage", "Flurry", "Holy Strength", "Death Wish", "Recklessness", "Blood Fury", "Mighty Rage" }

local t = decode(io.open(infile):read("*a"))
local byId = { [t.d.id] = t.d }
for _, d in ipairs(t.c) do byId[d.id] = d end
local function get(name) return assert(byId[name .. " (" .. TAG .. ")"] or byId[name], "missing aura " .. name) end

local function stableUid(id)
  local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local out = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local n = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; out[i] = A:sub(n + 1, n + 1) end
  return table.concat(out)
end

-- Adds a new aura right after `after`, in the same parent group.
local function add(d, after)
  if byId[d.id] then io.stderr:write("  = " .. d.id .. " (already there)\n"); return byId[d.id] end
  d.uid = stableUid(d.id)
  local parent = byId[d.parent]
  table.insert(parent.controlledChildren, d.id)
  for i, x in ipairs(t.c) do if x == after then table.insert(t.c, i + 1, d); break end end
  byId[d.id] = d
  io.stderr:write("  + " .. d.id .. "\n")
  return d
end

local GLOW = { type = "subglow", glow = true, useGlowColor = false, glowColor = { 1, 1, 1, 1 }, glowType = "buttonOverlay",
  glowLines = 8, glowFrequency = 0.25, glowDuration = 1, glowLength = 10, glowThickness = 1, glowScale = 1,
  glowBorder = false, glowXOffset = 0, glowYOffset = 0 }
local function rageTrigger() return { trigger = { type = "unit", event = "Power", unit = "player", use_unit = true,
  use_powertype = true, powertype = 1, debuffType = "HELPFUL", names = {} }, untrigger = {} } end
local function usableTrigger(spell, target) return { trigger = { type = "spell", event = "Action Usable", unit = "player",
  spellName = spell, use_exact_spellName = false, use_targetRequired = target or nil, names = {}, debuffType = "HELPFUL",
  subeventPrefix = "SPELL", subeventSuffix = "_CAST_START" }, untrigger = {} } end

-- A glowing icon cue copied from `base`: visible when `logic` holds, invisible when rage is on the wrong side.
local function thresholdCue(base, id, iconSpell, triggers, logic, rageOp, rage, strata)
  local d = copy(base)
  d.id = id
  d.triggers = { disjunctive = "custom", customTriggerLogic = logic, activeTriggerMode = 1 }
  for i, tr in ipairs(triggers) do d.triggers[i] = tr end
  d.iconSource, d.displayIcon = 0, iconSpell
  d.cooldown = false
  d.subRegions = { { type = "subbackground" }, copy(GLOW) }
  d.conditions = { { check = { trigger = 1, variable = "power", op = rageOp, value = tostring(rage) },
    changes = { { property = "alpha", value = 0 } } } }
  d.load.use_combat = true
  d.frameStrata = strata
  return d
end

-- Heroic Strike cue(s) on the middle slot of the ability lane.
local hs = get("Heroic Strike")
local last = hs
for _, cue in ipairs(S.hs) do
  local triggers = { rageTrigger(), { trigger = copy(hs.triggers[1].trigger), untrigger = {} } }
  local logic = "function(t) return t[1] and not t[2] end"
  if S.hsHiddenInExecute then
    triggers[3] = usableTrigger("Execute", true)
    logic = "function(t) return t[1] and not t[2] and not t[3] end"
  end
  local d = thresholdCue(hs, cue.name .. " (" .. TAG .. ")", "Interface\\Icons\\Ability_Rogue_Ambush", triggers, logic, "<", cue.rage, 4)
  if cue.raid ~= nil then
    d.load.use_size = false
    d.load.size = { multi = copy(cue.raid and RAID or NOT_RAID) }
  end
  last = add(d, last)
end

-- Cleave cue in its own slot right of the lane: only visible while it should glow.
local cleave = get("Cleave")
local rightmost = 0
for _, d in ipairs(t.c) do if d.parent == cleave.parent and d.xOffset > rightmost then rightmost = d.xOffset end end
if byId["Cleave cue (" .. TAG .. ")"] then rightmost = byId["Cleave cue (" .. TAG .. ")"].xOffset - (cleave.width + 4) end
local cc = thresholdCue(cleave, "Cleave cue (" .. TAG .. ")", "Interface\\Icons\\Ability_Warrior_Cleave",
  { rageTrigger(), { trigger = copy(cleave.triggers[1].trigger), untrigger = {} } },
  "function(t) return t[1] and not t[2] end", "<", S.cleave, 4)
cc.xOffset = rightmost + cleave.width + 4
add(cc, last)

-- Bloodrage cue over the Bloodrage icon.
local br = get("Bloodrage")
add(thresholdCue(br, "Bloodrage cue (" .. TAG .. ")", "Interface\\Icons\\Ability_Racial_BloodRage",
  { rageTrigger(), usableTrigger("Bloodrage") }, "function(t) return t[1] and t[2] end", ">=", S.bloodrage, 4), br)

-- Execute glows whenever it is usable (Fury only has Execute in the lane).
if spec == "fury" then
  local ex = get("Execute")
  for _, c in ipairs(ex.conditions) do
    for _, ch in ipairs(c.changes) do
      if ch.property:match("^sub%.%d+%.glow$") then c.check = { trigger = 1, variable = "show", value = 1 } end
    end
  end
end

-- Sunder Armor cues: same spot as the Sunder icon, glowing, in combat only.
local sunder = get("Sunder Armor")
local function sunderCue(name, edit)
  local d = copy(sunder)
  d.id = name .. " (" .. TAG .. ")"
  d.blizzardAuraDisplay.glow = true
  d.blizzardAuraDisplay.glowType = "proc"
  d.load.use_combat = true
  d.frameStrata = 4
  edit(d.triggers[1].trigger)
  return d
end
last = add(sunderCue("Sunder Armor missing cue", function(tr) tr.secretShowOn = "showOnMissing" end), sunder)
add(sunderCue("Sunder Armor low stacks cue", function(tr)
  tr.secretUseStacks, tr.secretStacksOperator, tr.secretStacks = true, "<", 5
end), last)

-- Proc lane: damage buffs on the player, centered above the ability lane.
local lane = get(TAG:gsub(" HUD", "") .. " HUD - Ability Lane")
local laneSize
for _, d in ipairs(t.c) do if d.parent == lane.id then laneSize = d.width end end
local procs = copy(sunder)
procs.id = "Damage Procs (" .. TAG .. ")"
procs.width, procs.height = 32, 32
procs.xOffset, procs.yOffset = 0, lane.yOffset + laneSize / 2 + 6 + 16
local tr = procs.triggers[1].trigger
tr.unit, tr.debuffType, tr.auraRankSpellIDs = "player", "HELPFUL", copy(PROCS)
procs.blizzardAuraDisplay = { maxIcons = #PROCS, growth = "CENTER_HORIZONTAL", spacing = 4, duration = false }
add(procs, sunder)

-- Fury: Death Wish and Blood Fury glow while Enrage is on you and that cooldown is ready. A single
-- Modern aura (Enrage) sits over each cooldown icon with an invisible texture; its glow is gated by
-- an "All of" of Aura Active (trigger 1, judged by the game) and Action Usable (trigger 2, plain).
-- Only one hidden buff can be checked per aura, so this is Enrage alone.
if TAG == "Fury HUD" then
  local cdLane = get("Fury HUD - Cooldown Lane")
  local lane = {}
  for _, name in ipairs(cdLane.controlledChildren) do lane[#lane + 1] = byId[name] end
  local width, gap = lane[1].width, cdLane.space or 4
  local left = -((#lane * width + (#lane - 1) * gap) / 2) + width / 2
  local usableTemplate = get("Execute").triggers[1]
  for _, spell in ipairs({ "Blood Fury", "Death Wish" }) do
    local target = get(spell)
    local slot
    for i, name in ipairs(cdLane.controlledChildren) do if name == target.id then slot = i end end
    local g = copy(sunder)
    g.id = spell .. " Enrage glow (" .. TAG .. ")"
    g.parent = sunder.parent
    g.width, g.height = target.width, target.height
    g.xOffset = cdLane.xOffset + left + (slot - 1) * (width + gap)
    g.yOffset = cdLane.yOffset
    g.color = { 1, 1, 1, 0 }
    g.cooldown = false
    g.frameStrata = 4
    local tr = g.triggers[1].trigger
    tr.unit, tr.debuffType, tr.auraRankSpellIDs = "player", "HELPFUL", { "Enrage" }
    tr.secretShowOn, tr.secretUseStacks = "showOnActive", nil
    local usable = copy(usableTemplate)
    usable.trigger.spellName, usable.trigger.use_targetRequired = spell, false
    g.triggers[2] = usable
    g.triggers.activeTriggerMode, g.triggers.disjunctive, g.triggers.customTriggerLogic = 1, "any", nil
    g.blizzardAuraDisplay = { maxIcons = 1, growth = "CENTER_HORIZONTAL", spacing = 4, duration = false, stacks = false }
    local glow = copy(GLOW); glow.glow = false
    g.subRegions = { glow }
    g.conditions = { { check = { variable = "AND", checks = {
        { trigger = 1, variable = "faAuraActive", value = 1 },
        { trigger = 2, variable = "show", value = 1 } } },
      changes = { { property = "sub.1.glow", value = true } } } }
    g.load = copy(g.load or {}); g.load.use_combat = true
    io.stderr:write(("  %s at x %d y %d\n"):format(g.id, g.xOffset, g.yOffset))
    add(g, sunder)
  end
end

-- Target count: a custom trigger, true with 2+ hostile in-combat nameplates in melee range.
local MARK = "-- warrior-hud: 2+ enemies in melee"
local MULTI = MARK .. [[

function()
  local e = aura_env
  local now = GetTime()
  if e.nextCount and now < e.nextCount then return e.multi end
  e.nextCount = now + 0.2
  local n = 0
  for i = 1, 40 do
    local u = "nameplate" .. i
    if UnitExists(u) then
      local hostile, inRange, fighting = UnitCanAttack("player", u), C_Spell.IsSpellInRange("Sunder Armor", u), UnitAffectingCombat(u)
      if not issecretvalue(hostile) and not issecretvalue(inRange) and not issecretvalue(fighting)
        and hostile and inRange and fighting then
        n = n + 1
        if n >= 2 then break end
      end
    end
  end
  e.multi = n >= 2
  return e.multi
end]]
local function useTargetCount(d, wantMulti)
  for _, tr in ipairs(d.triggers) do
    if tr.trigger.custom and tr.trigger.custom:find(MARK, 1, true) then return end
  end
  local index = #d.triggers + 1
  d.triggers[index] = { trigger = { type = "custom", custom_type = "status", check = "update", custom = MULTI,
    debuffType = "HELPFUL", names = {}, unit = "player" },
    untrigger = { custom = "function() return not aura_env.multi end" } }
  local body = assert(d.triggers.customTriggerLogic:match("^function%(t%) return (.-) end$"), d.id)
  d.triggers.customTriggerLogic = ("function(t) return %s and %st[%d] end"):format(body, wantMulti and "" or "not ", index)
  io.stderr:write(("  ~ %s: %s\n"):format(d.id, d.triggers.customTriggerLogic))
end
for _, cue in ipairs(S.hs) do useTargetCount(get(cue.name), false) end
useTargetCount(get("Cleave cue"), true)

local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d auras, %d chars\n"):format(t.d.id, #t.c, #out))
io.write(out)
