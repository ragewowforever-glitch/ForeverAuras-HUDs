-- Usage: luajit prottune.lua <libdir> <protection/import.txt> > out
-- Protection Overview, with what the Fury HUD taught us. Run after glowstyle.lua. Safe to re-run.
-- * Shield Block cue on the real buff: one Aura (Modern) display on your Shield Block buff, shown
--   while the buff is MISSING (like the Sunder missing cue, on you), glowing while Shield Block is
--   usable. Replaces the two older cues (rage 40+ / Revenge not usable), which guessed.
-- * Shield Wall boss enrage glow: its own icon off (it drew the boss's Enrage icon over Shield Wall).
-- * Proc lane: buffs that come to you, plus Shield Block: Enrage, Flurry, Holy Strength, Shield Block.
-- * Glow colours by role: offensive yellow (Revenge, Shield Slam, Blood Fury), Heroic Strike orange,
--   Cleave green, rage red (Bloodrage), threat orange (Sunder, Thunder Clap, Demoralizing Shout),
--   defensive turquoise (Shield Block, Shield Wall). Each glow keeps its own opacity.
-- * Debuff lane: Sunder Armor, Thunder Clap, Demoralizing Shout only while applied, no glows or cues.
-- * Utility lane (Shield Bash, Concussion Blow, Disarm) between the offensive and defensive lanes.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Protection Warrior HUD", "expected the Protection string")
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local function get(id) return assert(byId[id], "missing " .. id) end
local function remove(id)
  if not byId[id] then return end
  local parent = byId[byId[id].parent] or (t.d.id == byId[id].parent and t.d)
  if parent then for i, c in ipairs(parent.controlledChildren) do if c == id then table.remove(parent.controlledChildren, i); break end end end
  for i, d in ipairs(t.c) do if d.id == id then table.remove(t.c, i); break end end
  byId[id] = nil
  io.stderr:write("  - " .. id .. "\n")
end

-- Shield Block cue on the buff.
local NEW = "Shield Block missing cue (Prot HUD)"
local icon = get("Shield Block (Prot HUD)")
if not byId[NEW] then
  local d = copy(get("Shield Wall boss enrage glow (Prot HUD)"))
  d.id, d.uid = NEW, "PrSBmiss01x"
  local tr = d.triggers[1].trigger
  tr.unit, tr.auraRankSpellIDs, tr.secretShowOn, tr.debuffType = "player", { "Shield Block" }, "showOnMissing", "HELPFUL"
  d.triggers[2].trigger.spellName = "Shield Block"
  d.parent, d.anchorFrameType, d.anchorFrameFrame = icon.parent, "SCREEN", nil
  d.anchorPoint, d.selfPoint, d.xOffset, d.yOffset = "CENTER", "CENTER", icon.xOffset, icon.yOffset
  -- Shown only while the buff is missing; glows while Shield Block is usable.
  d.conditions = { { check = { trigger = 2, variable = "show", value = 1 }, changes = { { property = "sub.2.glow", value = true } } } }
  t.c[#t.c + 1] = d
  byId[NEW] = d
  table.insert(get(icon.parent).controlledChildren, NEW)
  io.stderr:write("  + " .. NEW .. "\n")
end
remove("Shield Block cue (Prot HUD)")
remove("Shield Block Revenge cue (Prot HUD)")

-- Talents (Shield Slam, Concussion Blow): without one the spell doesn't exist and its icon can't
-- show. A stand-in, greyed at 30%, holds its slot until it's learned.
local function standIn(spell, icon, ids, uid)
  local id = spell .. " not learned (Prot HUD)"
  if byId[id] then return end
  local slot = get(spell .. " (Prot HUD)")
  local d = copy(get("Current Stance (Prot HUD)"))
  d.id, d.uid, d.parent = id, uid, slot.parent
  d.width, d.height, d.xOffset, d.yOffset = slot.width, slot.height, slot.xOffset, slot.yOffset
  d.anchorFrameType, d.anchorPoint, d.selfPoint = slot.anchorFrameType, slot.anchorPoint, slot.selfPoint
  d.iconSource, d.displayIcon, d.desaturate, d.alpha, d.zoom = 0, icon, true, 0.3, slot.zoom
  d.cooldown = false
  d.triggers = { { trigger = { type = "custom", custom_type = "status", check = "event",
    events = "SPELLS_CHANGED, PLAYER_ENTERING_WORLD, PLAYER_TALENT_UPDATE, CHARACTER_POINTS_CHANGED",
    custom = ([[-- warrior-hud: %s not learned (any rank)
function()
  for _, id in ipairs({ %s }) do
    if IsPlayerSpell(id) then return false end
  end
  return true
end]]):format(spell, table.concat(ids, ", ")), debuffType = "HELPFUL", names = {}, unit = "player" }, untrigger = {} } }
  d.triggers.disjunctive, d.triggers.activeTriggerMode = "any", 1
  d.conditions, d.subRegions = {}, { { type = "subbackground" } }
  d.actions = { init = {}, start = {}, finish = {} }
  t.c[#t.c + 1] = d
  byId[id] = d
  table.insert(get(slot.parent).controlledChildren, id)
  io.stderr:write("  + " .. id .. "\n")
end

-- Utility lane between the offensive and defensive lanes: Shield Bash, Concussion Blow, Disarm
-- (shortest to longest cooldown). Same look as the other lanes: 30% and grey on cooldown, 30% while
-- not usable (rage, range), grey in a stance that can't use it, 40% out of combat. No glows.
-- The defensive lane moves down one row; the stance icon stays centred on the lanes.
local UTIL, ROW = "Prot HUD - Utility Lane", 48
local UTILITY = {
  { "Shield Bash", { 17, 18 }, "PrUtilBash1" },
  { "Concussion Blow", nil, "PrUtilConc1" },
  { "Disarm", { 18 }, "PrUtilDisa1" },
}
if not byId[UTIL] then
  local off, def = get("Prot HUD - Offensive Lane"), get("Prot HUD - Defensive Lane")
  local g = copy(off)
  g.id, g.uid, g.yOffset, g.controlledChildren = UTIL, "PrUtilLane1", def.yOffset, {}
  t.c[#t.c + 1] = g
  byId[UTIL] = g
  local cds = get("Prot HUD - Cooldowns").controlledChildren
  for k, c in ipairs(cds) do if c == "Prot HUD - Offensive Lane" then table.insert(cds, k + 1, UTIL); break end end
  def.yOffset = def.yOffset - ROW
  local stance = get("Current Stance (Prot HUD)")
  stance.yOffset = stance.yOffset - ROW / 2
  local tpl = get("Retaliation (Prot HUD)")
  local stanceTr
  for _, tr in ipairs(tpl.triggers) do if tr.trigger.custom and tr.trigger.custom:find("wrong stance", 1, true) then stanceTr = tr end end
  assert(stanceTr, "no stance trigger on Retaliation")
  for k, u in ipairs(UTILITY) do
    local spell, stances, uid = u[1], u[2], u[3]
    local d = copy(tpl)
    d.id, d.uid, d.parent = spell .. " (Prot HUD)", uid, UTIL
    d.xOffset, d.yOffset = (k - 2) * ROW, 0
    d.triggers = { copy(tpl.triggers[1]), copy(tpl.triggers[2]) }
    d.triggers[1].trigger.spellName = spell
    d.triggers.disjunctive, d.triggers.customTriggerLogic, d.triggers.activeTriggerMode = "custom", "function(t) return t[1] end", 1
    d.conditions = {
      { check = { trigger = 1, variable = "onCooldown", value = 1 }, changes = { { property = "alpha", value = 0.3 }, { property = "desaturate", value = true } } },
    }
    local usable = { trigger = { type = "spell", event = "Action Usable", spellName = spell, unit = "player",
      subeventPrefix = "SPELL", subeventSuffix = "_CAST_START", use_exact_spellName = false, names = {}, debuffType = "HELPFUL" }, untrigger = {} }
    d.triggers[3] = usable
    table.insert(d.conditions, { check = { trigger = 3, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.3 } } })
    table.insert(d.conditions, { check = { trigger = 2, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.4 } } })
    if stances then
      local tr = copy(stanceTr)
      local list = {}
      for _, f in ipairs(stances) do list[#list + 1] = ("[%d] = true"):format(f) end
      local function fix(code) return (code:gsub("local allowed = { [^}]* }", "local allowed = { " .. table.concat(list, ", ") .. " }")) end
      tr.trigger.custom = fix(tr.trigger.custom)
      if tr.untrigger and tr.untrigger.custom then tr.untrigger.custom = fix(tr.untrigger.custom) end
      d.triggers[4] = tr
      table.insert(d.conditions, { check = { trigger = 4, variable = "show", value = 1 }, changes = { { property = "desaturate", value = true } } })
    end
    for i2 = #(d.subRegions or {}), 1, -1 do if d.subRegions[i2].type == "subglow" then table.remove(d.subRegions, i2) end end
    t.c[#t.c + 1] = d
    byId[d.id] = d
    table.insert(g.controlledChildren, d.id)
    io.stderr:write("  + " .. d.id .. "\n")
  end
end

standIn("Shield Slam", "Interface\\Icons\\INV_Shield_05", { 23922, 23923, 23924, 23925 }, "PrSSlearn01")
standIn("Concussion Blow", "Interface\\Icons\\Ability_ThunderBolt", { 12809 }, "PrCBlearn01")

-- Debuff lane: Sunder Armor, Thunder Clap and Demoralizing Shout show only while on the target, with
-- no glow; a missing icon is the hint to apply it. Their missing, low-stacks and AoE cues go.
for _, id in ipairs({ "Sunder Armor missing cue", "Sunder Armor low stacks cue", "Thunder Clap missing cue",
  "Demoralizing Shout missing cue", "Thunder Clap AoE cue" }) do remove(id .. " (Prot HUD)") end
for _, id in ipairs({ "Sunder Armor", "Thunder Clap", "Demoralizing Shout" }) do
  local d = get(id .. " (Prot HUD)")
  d.conditions = {}
  for i = #d.subRegions, 1, -1 do if d.subRegions[i].type == "subglow" then table.remove(d.subRegions, i) end end
  if d.blizzardAuraDisplay then d.blizzardAuraDisplay.glow = false end
  assert(d.triggers[1].trigger.secretShowOn == "showOnActive", id .. ": expected show while active")
end

for _, id in ipairs({ NEW, "Shield Wall boss enrage glow (Prot HUD)" }) do get(id).icon = false end
get("Damage Procs (Prot HUD)").triggers[1].trigger.auraRankSpellIDs = { "Enrage", "Flurry", "Holy Strength", "Shield Block" }
get("Damage Procs (Prot HUD)").blizzardAuraDisplay.maxIcons = 4

local YELLOW, ORANGE, GREEN, RED, TURQUOISE = { 1, 0.82, 0 }, { 1, 0.5, 0 }, { 0.3, 1, 0.2 }, { 1, 0.15, 0.1 }, { 0.2, 0.85, 1 }
local ROLE = {
  ["Revenge"] = YELLOW, ["Shield Slam"] = YELLOW, ["Blood Fury"] = YELLOW,
  ["Heroic Strike cue"] = ORANGE, ["Cleave cue"] = GREEN, ["Bloodrage cue"] = RED,
  ["Sunder Armor"] = ORANGE, ["Sunder Armor missing cue"] = ORANGE, ["Sunder Armor low stacks cue"] = ORANGE,
  ["Thunder Clap"] = ORANGE, ["Thunder Clap missing cue"] = ORANGE, ["Thunder Clap AoE cue"] = ORANGE,
  ["Demoralizing Shout"] = ORANGE, ["Demoralizing Shout missing cue"] = ORANGE,
  ["Shield Block missing cue"] = TURQUOISE, ["Shield Wall low health cue"] = TURQUOISE,
  ["Shield Wall boss enrage glow"] = TURQUOISE,
}
local function paint(c, rgb) local a = c and c[4] or 1; return { rgb[1], rgb[2], rgb[3], a } end
local coloured, uncoloured = 0, {}
for _, d in ipairs(t.c) do
  local base = d.id:gsub(" %(Prot HUD%)$", "")
  local hasGlow = false
  for _, s in ipairs(d.subRegions or {}) do if s.type == "subglow" then hasGlow = true end end
  local b = d.blizzardAuraDisplay
  if b and b.glow then hasGlow = true end
  local rgb = ROLE[base]
  if rgb then
    for _, s in ipairs(d.subRegions or {}) do
      if s.type == "subglow" then s.useGlowColor, s.glowColor = true, paint(s.glowColor, rgb) end
    end
    if b and (b.glow or b.glowColor) then b.useGlowColor, b.glowColor = true, paint(b.glowColor, rgb) end
    coloured = coloured + 1
  elseif hasGlow then uncoloured[#uncoloured + 1] = d.id end
end
assert(#uncoloured == 0, "glows without a role colour: " .. table.concat(uncoloured, ", "))
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d glowing auras coloured by role, %d auras, %d chars\n"):format(t.d.id, coloured, #t.c, #out))
io.write(out)
