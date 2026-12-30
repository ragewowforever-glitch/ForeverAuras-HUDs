-- Usage: luajit prottune.lua <libdir> <protection/import.txt> > out
-- Protection Overview, with what the Fury HUD taught us. Run after glowstyle.lua. Safe to re-run.
-- * Shield Block cue on the real buff: one Aura (Modern) display on your Shield Block buff, shown
--   while the buff is MISSING (like the Sunder missing cue, on you), glowing while Shield Block is
--   usable. Replaces the two older cues (rage 40+ / Revenge not usable), which guessed.
-- * Shield Wall boss enrage glow: its own icon off (it drew the boss's Enrage icon over Shield Wall).
-- * No proc lane.
-- * Glow colours by role: offensive yellow (Revenge, Shield Slam, Blood Fury), Heroic Strike orange,
--   Cleave green, rage red (Bloodrage), threat orange (Sunder, Thunder Clap, Demoralizing Shout),
--   defensive turquoise (Shield Block, Shield Wall). Each glow keeps its own opacity.
-- * Debuff lane: Sunder Armor, Thunder Clap, Demoralizing Shout only while applied, no glows or cues.
-- * Layout: Shield Block and Thunder Clap join the ability lane; stance left of the bars; Thunder Clap
--   and Demoralizing Shout debuffs small and stacked right of Sunder; offensive lane (with Bloodrage)
--   and utility lane (Shield Bash, Berserker Rage, Concussion Blow, Disarm) side by side under the
--   bars; defensive lane (with Last Stand) below them.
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

-- Talents (Shield Slam, Concussion Blow, Last Stand): without one the spell doesn't exist and its icon
-- can't show. A stand-in, greyed at 30%, holds its slot until it's learned.
local function standIn(spell, icon, ids, uid)
  local id = spell .. " not learned (Prot HUD)"
  local slot = get(spell .. " (Prot HUD)")
  local d = byId[id]
  if not d then
    d = copy(get("Current Stance (Prot HUD)"))
    d.id, d.uid = id, uid
    d.iconSource, d.displayIcon, d.desaturate, d.alpha = 0, icon, true, 0.3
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
    io.stderr:write("  + " .. id .. "\n")
  end
  return d, slot
end

-- Moves an aura to another group (after `after` in its children, or at the end).
local function move(id, parent, after)
  local d = get(id)
  if d.parent ~= parent then
    local old = byId[d.parent]
    if old then for n, c in ipairs(old.controlledChildren) do if c == id then table.remove(old.controlledChildren, n); break end end end
    d.parent = parent
  end
  local kids = get(parent).controlledChildren
  for n, c in ipairs(kids) do if c == id then table.remove(kids, n); break end end
  local at = #kids + 1
  if after then for n, c in ipairs(kids) do if c == after then at = n + 1 end end end
  table.insert(kids, at, id)
  return d
end

-- The debuff displays give their names to the Thunder Clap ability; they become "... debuff".
for _, n in ipairs({ "Thunder Clap", "Demoralizing Shout" }) do
  local d = byId[n .. " (Prot HUD)"]
  if d and d.triggers[1].trigger.type == "secretAura" then
    local new = n .. " debuff (Prot HUD)"
    for _, x in ipairs(t.c) do
      for m, c in ipairs(x.controlledChildren or {}) do if c == d.id then x.controlledChildren[m] = new end end
    end
    byId[d.id], d.id, byId[new] = nil, new, d
  end
end

-- Cooldown icons in the style of the lanes: 30% and grey on cooldown, 30% while not usable (rage,
-- range), grey in a stance that can't use it, 40% out of combat. No glows.
local tpl = get("Retaliation (Prot HUD)")
local stanceTpl
for _, tr in ipairs(tpl.triggers) do if tr.trigger.custom and tr.trigger.custom:find("wrong stance", 1, true) then stanceTpl = tr end end
assert(stanceTpl, "no stance trigger on Retaliation")
local function cd(spell, stances, uid)
  local id = spell .. " (Prot HUD)"
  if byId[id] then return byId[id] end
  local d = copy(tpl)
  d.id, d.uid = id, uid
  d.triggers = { copy(tpl.triggers[1]), copy(tpl.triggers[2]) }
  d.triggers[1].trigger.spellName = spell
  d.triggers.disjunctive, d.triggers.customTriggerLogic, d.triggers.activeTriggerMode = "custom", "function(t) return t[1] end", 1
  d.triggers[3] = { trigger = { type = "spell", event = "Action Usable", spellName = spell, unit = "player",
    subeventPrefix = "SPELL", subeventSuffix = "_CAST_START", use_exact_spellName = false, names = {}, debuffType = "HELPFUL" }, untrigger = {} }
  d.conditions = {
    { check = { trigger = 1, variable = "onCooldown", value = 1 }, changes = { { property = "alpha", value = 0.3 }, { property = "desaturate", value = true } } },
    { check = { trigger = 3, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.3 } } },
    { check = { trigger = 2, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.4 } } },
  }
  if stances then
    local tr = copy(stanceTpl)
    local list = {}
    for _, f in ipairs(stances) do list[#list + 1] = ("[%d] = true"):format(f) end
    local function fix(code) return (code:gsub("local allowed = { [^}]* }", "local allowed = { " .. table.concat(list, ", ") .. " }")) end
    tr.trigger.custom = fix(tr.trigger.custom)
    if tr.untrigger and tr.untrigger.custom then tr.untrigger.custom = fix(tr.untrigger.custom) end
    d.triggers[4] = tr
    table.insert(d.conditions, { check = { trigger = 4, variable = "show", value = 1 }, changes = { { property = "desaturate", value = true } } })
  end
  for n = #(d.subRegions or {}), 1, -1 do if d.subRegions[n].type == "subglow" then table.remove(d.subRegions, n) end end
  t.c[#t.c + 1] = d
  byId[id] = d
  io.stderr:write("  + " .. id .. "\n")
  return d
end

local UTIL, OFF, DEF, LANE = "Prot HUD - Utility Lane", "Prot HUD - Offensive Lane", "Prot HUD - Defensive Lane", "Prot HUD - Ability Lane"
if not byId[UTIL] then
  local g = copy(get(OFF))
  g.id, g.uid, g.controlledChildren = UTIL, "PrUtilLane1", {}
  t.c[#t.c + 1] = g
  byId[UTIL] = g
end
local cds = get("Prot HUD - Cooldowns").controlledChildren
for n, c in ipairs(cds) do if c == UTIL then table.remove(cds, n); break end end
for n, c in ipairs(cds) do if c == OFF then table.insert(cds, n + 1, UTIL); break end end

-- Layout (positions relative to the HUD centre):
--       Shield Block, Revenge, HS/Cleave, Shield Slam, Thunder Clap         ability lane, 52px, y 68
--   [Stance] [=== health ===] [Sunder] [Thunder Clap / Demoralizing Shout]  44px, y 4; debuffs 20px
--            [==== rage ====]
--   [Bloodrage, Blood Fury, Retaliation, Recklessness] [Shield Bash, Berserker Rage, Concussion Blow, Disarm]  y -53
--            [Taunt, trinkets, Challenging Shout, Last Stand, Shield Wall]  y -101 (centred, closes up)
-- Sizes: ability lane 44px; offensive and utility lanes 35px, defensive lane 41px (5% under and 10%
-- over the earlier 37, so the defensives stand out); beside the bars 44px. Resizing scales glow
-- offsets with the icon.
local AB_SIZE, CD_SIZE, DEF_SIZE, ICON = 44, 35, 41, 44
-- 8px between icons; 24px between the offensive and utility lanes.
local GAP, SPLIT = 8, 24
local ROW = CD_SIZE + GAP
local function resize(d, size)
  if d.width and d.width ~= size then
    local f = size / d.width
    for _, sr in ipairs(d.subRegions or {}) do
      if sr.type == "subglow" and sr.glowType == "Proc" then
        sr.glowXOffset = math.floor((sr.glowXOffset or 0) * f * 2 + 0.5) / 2
        sr.glowYOffset = math.floor((sr.glowYOffset or 0) * f * 2 + 0.5) / 2
      end
    end
  end
  d.width, d.height = size, size
end
local function at(id, parent, x, y, size, after)
  local d = move(id, parent, after)
  d.xOffset, d.yOffset = x, y
  if size then resize(d, size) end
  return d
end
-- Ability lane.
cd("Thunder Clap", { 17, 18 }, "PrAbilTClap")
-- The lane keeps its bottom edge (42) as the icons shrink.
local AB = AB_SIZE + GAP
get(LANE).yOffset = 42 + AB_SIZE / 2
at("Shield Block (Prot HUD)", LANE, -2 * AB, 0, AB_SIZE)
at("Shield Block missing cue (Prot HUD)", LANE, -2 * AB, 0, AB_SIZE)
at("Revenge (Prot HUD)", LANE, -AB, 0, AB_SIZE)
at("Heroic Strike cue (Prot HUD)", LANE, 0, 0, AB_SIZE)
at("Cleave cue (Prot HUD)", LANE, 0, 0, AB_SIZE)
at("Shield Slam (Prot HUD)", LANE, AB, 0, AB_SIZE)
at("Thunder Clap (Prot HUD)", LANE, 2 * AB, 0, AB_SIZE)
-- Beside the bars: stance left, Sunder right, Thunder Clap and Demoralizing Shout debuffs stacked
-- small to its right, together as tall as Sunder.
local BAR_Y, SIDE_X, SMALL = 4, 160, 20
at("Current Stance (Prot HUD)", "Prot HUD - Stance", -SIDE_X, BAR_Y, ICON)
-- Right of the bars, one row: Sunder Armor, Thunder Clap, Demoralizing Shout, each as its own icon
-- so you know which is which. On the target: full colour, Sunder with its stack count, the other two
-- with a green check in the corner. Missing: the same icon dimmed, with a red X. Each spell is two
-- Modern displays in the same spot, one shown while the debuff is active, one while it's missing.
local DEB, BADGE = 34, 18
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
local CROSS = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:0|t"
local function badge(d, text, dim)
  d.icon, d.cooldown = true, false
  d.color = dim and { 1, 1, 1, 0.4 } or { 1, 1, 1, 1 }
  d.desaturate = dim and true or false
  d.conditions = {}
  for n = #(d.subRegions or {}), 1, -1 do if d.subRegions[n].type == "subglow" then table.remove(d.subRegions, n) end end
  local b = d.blizzardAuraDisplay
  b.glow, b.duration, b.maxIcons = false, false, 1
  if text then
    b.label, b.labelSize, b.labelOutline, b.labelColor = text, BADGE, "OUTLINE", { 1, 1, 1, 1 }
    b.labelAnchor, b.labelSelfPoint, b.labelX, b.labelY = "BOTTOMRIGHT", "CENTER", -3, 3
    b.labelShadowColor, b.labelShadowX, b.labelShadowY = { 0, 0, 0, 1 }, 1, -1
    b.elements, b.stacks = { "border", "label" }, false
  else
    b.label = nil
    b.elements, b.stacks = { "border", "stack" }, true
  end
end
for k, n in ipairs({ "Sunder Armor", "Thunder Clap", "Demoralizing Shout" }) do
  local onId = k == 1 and "Sunder Armor (Prot HUD)" or (n .. " debuff (Prot HUD)")
  local offId = n .. " missing (Prot HUD)"
  local on = get(onId)
  if not byId[offId] then
    local d = copy(on)
    d.id, d.uid = offId, ({ "PrSAmissing", "PrTCmissing", "PrDSmissing" })[k]
    d.triggers[1].trigger.secretShowOn = "showOnMissing"
    t.c[#t.c + 1] = d
    byId[offId] = d
    table.insert(get(on.parent).controlledChildren, offId)
    io.stderr:write("  + " .. offId .. "\n")
  end
  get(offId).triggers[1].trigger.secretShowOn = "showOnMissing"
  badge(on, k > 1 and CHECK or nil, false)
  badge(get(offId), CROSS, true)
  local x = 132 + 6 + DEB / 2 + (k - 1) * (DEB + 4)
  at(onId, "Prot HUD - Debuffs", x, BAR_Y, DEB)
  at(offId, "Prot HUD - Debuffs", x, BAR_Y, DEB)
end
-- Offensive and utility lanes side by side, 16px apart, under the bars.
-- Their top edge stays at -31 (11px under the rage bar).
local LANE_Y = -31 - CD_SIZE / 2
get(OFF).yOffset, get(UTIL).yOffset = LANE_Y, LANE_Y
local HALF = SPLIT / 2 + CD_SIZE / 2
for n, id in ipairs({ "Bloodrage", "Blood Fury", "Retaliation", "Recklessness" }) do
  at(id .. " (Prot HUD)", OFF, -(HALF + (4 - n) * ROW), 0, CD_SIZE)
end
at("Bloodrage cue (Prot HUD)", OFF, get("Bloodrage (Prot HUD)").xOffset, 0, CD_SIZE)
cd("Berserker Rage", { 19 }, "PrUtilBRage")
for n, u in ipairs({ { "Shield Bash", { 17, 18 }, "PrUtilBash1" }, { "Berserker Rage" }, { "Concussion Blow", nil, "PrUtilConc1" }, { "Disarm", { 18 }, "PrUtilDisa1" } }) do
  cd(u[1], u[2], u[3])
  at(u[1] .. " (Prot HUD)", UTIL, HALF + (n - 1) * ROW, 0, CD_SIZE)
end
-- Defensive lane, under both, centred (a dynamic group: it closes up around missing trinkets).
-- 14px between the offensive / utility row and the defensive lane.
get(DEF).yOffset = LANE_Y - CD_SIZE / 2 - 14 - DEF_SIZE / 2
get(DEF).space = GAP
cd("Last Stand", nil, "PrDefLStand")
-- Mocking Blow (2 min, Battle Stance) after Taunt, then Last Stand: shortest to longest cooldown.
cd("Mocking Blow", { 17 }, "PrDefMBlow1")
at("Mocking Blow (Prot HUD)", DEF, 0, 0, DEF_SIZE, "Taunt (Prot HUD)")
at("Last Stand (Prot HUD)", DEF, 0, 0, DEF_SIZE, "Mocking Blow (Prot HUD)")
-- Shatter Curse (Orc racial, 3 min, any stance) after Last Stand. Other races don't have it, so its
-- slot closes up (no stand-in).
cd("Shatter Curse", nil, "PrDefShatCu")
at("Shatter Curse (Prot HUD)", DEF, 0, 0, DEF_SIZE, "Last Stand (Prot HUD)")
for _, id in ipairs(get(DEF).controlledChildren) do if not id:match("not learned") then resize(get(id), DEF_SIZE) end end
for _, id in ipairs({ "Shield Wall low health cue (Prot HUD)", "Shield Wall boss enrage glow (Prot HUD)" }) do resize(get(id), DEF_SIZE) end
-- Stand-ins sit right after their spell, in the same place.
for _, s in ipairs({
  { "Shield Slam", "Interface\\Icons\\INV_Shield_05", { 23922, 23923, 23924, 23925 }, "PrSSlearn01" },
  { "Concussion Blow", "Interface\\Icons\\Ability_ThunderBolt", { 12809 }, "PrCBlearn01" },
  { "Last Stand", "Interface\\Icons\\Spell_Holy_AshesToAshes", { 12975 }, "PrLSlearn01" },
}) do
  local d, slot = standIn(s[1], s[2], s[3], s[4])
  move(d.id, slot.parent, slot.id)
  d.width, d.height, d.xOffset, d.yOffset = slot.width, slot.height, slot.xOffset, slot.yOffset
  d.anchorFrameType, d.anchorPoint, d.selfPoint, d.zoom = slot.anchorFrameType, slot.anchorPoint, slot.selfPoint, slot.zoom
end
-- Stance icon: a yellow glow, in combat, while you're not in Defensive Stance. Same glow as the
-- ability lane (behind the icon, outside its edge), a little stronger (60% instead of 40%).
do
  local d, rev = get("Current Stance (Prot HUD)"), get("Revenge (Prot HUD)")
  local has = false
  for _, sr in ipairs(d.subRegions) do if sr.type == "subglow" then has = true end end
  if not has then
    local g
    for _, sr in ipairs(rev.subRegions) do if sr.type == "subglow" then g = copy(sr) end end
    g.glow = false -- turquoise from the role colours below
    table.insert(d.subRegions, 1, g)
    d.actions = d.actions or {}
    d.actions.init = copy(rev.actions.init)
    local tr = copy(stanceTpl)
    local function fix(code) return (code:gsub("local allowed = { [^}]* }", "local allowed = { [18] = true }")) end
    tr.trigger.custom = fix(tr.trigger.custom)
    if tr.untrigger and tr.untrigger.custom then tr.untrigger.custom = fix(tr.untrigger.custom) end
    d.triggers[3] = tr
    table.insert(d.conditions, { check = { variable = "AND", checks = {
      { trigger = 3, variable = "show", value = 1 }, { trigger = 2, variable = "show", value = 1 } } },
      changes = { { property = "sub.1.glow", value = true } } })
    io.stderr:write("  ~ Current Stance (Prot HUD): glow outside Defensive Stance\n")
  end
  -- Shown only while you're not in Defensive Stance (trigger 3 is "wrong stance").
  d.triggers.disjunctive, d.triggers.customTriggerLogic = "custom", "function(t) return t[1] and t[3] end"
  for _, sr in ipairs(d.subRegions) do
    if sr.type == "subglow" then
      sr.glowXOffset, sr.glowYOffset = -8.5, -8.5
      sr.glowColor = { 1, 0.82, 0, 0.6 }
    end
  end
end

-- The old Shield Block & Bloodrage group is empty now.
local self = byId["Prot HUD - Shield Block & Bloodrage"]
if self then
  assert(#self.controlledChildren == 0, "Shield Block & Bloodrage group not empty")
  remove(self.id)
end

-- Debuff lane: Sunder Armor, Thunder Clap and Demoralizing Shout show only while on the target, with
-- no glow; a missing icon is the hint to apply it. Their missing, low-stacks and AoE cues go.
for _, id in ipairs({ "Sunder Armor missing cue", "Sunder Armor low stacks cue", "Thunder Clap missing cue",
  "Demoralizing Shout missing cue", "Thunder Clap AoE cue" }) do remove(id .. " (Prot HUD)") end
for _, id in ipairs({ "Sunder Armor", "Thunder Clap debuff", "Demoralizing Shout debuff" }) do
  local d = get(id .. " (Prot HUD)")
  d.conditions = {}
  for i = #d.subRegions, 1, -1 do if d.subRegions[i].type == "subglow" then table.remove(d.subRegions, i) end end
  if d.blizzardAuraDisplay then d.blizzardAuraDisplay.glow = false end
  assert(d.triggers[1].trigger.secretShowOn == "showOnActive", id .. ": expected show while active")
end

for _, id in ipairs({ NEW, "Shield Wall boss enrage glow (Prot HUD)" }) do get(id).icon = false end
-- No proc lane on Protection.
remove("Damage Procs (Prot HUD)")
remove("Prot HUD - Procs")

local YELLOW, ORANGE, GREEN, RED, TURQUOISE = { 1, 0.82, 0 }, { 1, 0.5, 0 }, { 0.3, 1, 0.2 }, { 1, 0.15, 0.1 }, { 0.2, 0.85, 1 }
local ROLE = {
  ["Revenge"] = YELLOW, ["Shield Slam"] = YELLOW, ["Blood Fury"] = YELLOW,
  ["Heroic Strike cue"] = ORANGE, ["Cleave cue"] = GREEN, ["Bloodrage cue"] = RED,
  ["Sunder Armor"] = ORANGE, ["Sunder Armor missing cue"] = ORANGE, ["Sunder Armor low stacks cue"] = ORANGE,
  ["Thunder Clap"] = ORANGE, ["Thunder Clap missing cue"] = ORANGE, ["Thunder Clap AoE cue"] = ORANGE,
  ["Demoralizing Shout"] = ORANGE, ["Demoralizing Shout missing cue"] = ORANGE,
  ["Shield Block missing cue"] = TURQUOISE, ["Shield Wall low health cue"] = TURQUOISE,
  ["Shield Wall boss enrage glow"] = TURQUOISE, ["Current Stance"] = YELLOW,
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
