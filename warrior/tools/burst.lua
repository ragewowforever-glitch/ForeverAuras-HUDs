-- Usage: luajit burst.lua <libdir> <fury.txt> > out
-- Fury "BURST" text above your character: Death Wish is ready, you're in combat, and a damage or
-- power buff is up. The buff check reads the character sheet's numbers instead of buffs:
--   damage multiplier (UnitDamage's last value, what makes main-hand DPS rise): Enrage, Death Wish-
--     style "+% damage" buffs; and
--   attack power (UnitAttackPower): Crusader, Blood Fury, trinkets, potions.
-- Your normal level is learned out of combat (the aura stays loaded for that); in combat it fires
-- when the multiplier is 4%+ above it or attack power is 150+ above it. If the client hides these
-- values in combat (secret values), the check stays false and the text never shows: nothing breaks.
-- Rebuilt on every run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local ID, ROOT = "Burst alert (Fury HUD)", "Fury Warrior HUD"
local DAMAGE_UP, AP_UP = 1.04, 150
local t = decode(io.open(infile):read("*a"))
assert(t.d.id == ROOT, "expected the Fury string")
local kept = {}
for _, d in ipairs(t.c) do if d.id ~= ID then kept[#kept + 1] = d end end
t.c = kept
for _, g in ipairs({ t.d, unpack(t.c) }) do
  if g.controlledChildren then
    local cc = {}
    for _, id in ipairs(g.controlledChildren) do if id ~= ID then cc[#cc + 1] = id end end
    g.controlledChildren = cc
  end
end

local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local ww, dwGlow = assert(byId["Whirlwind (Fury HUD)"]), assert(byId["Death Wish Enrage glow (Fury HUD)"])
local deathWish, stanceTrigger, combat
for _, tr in ipairs(dwGlow.triggers) do if tr.trigger.event == "Action Usable" and tr.trigger.spellName == "Death Wish" then deathWish = copy(tr) end end
for _, tr in ipairs(ww.triggers) do
  if tr.trigger.type == "custom" and tr.trigger.check == "event" then stanceTrigger = tr end
  if tr.trigger.event == "Conditions" and tr.trigger.use_incombat then combat = copy(tr) end
end
assert(deathWish and stanceTrigger and combat, "templates missing")

local BUFF_CODE = ([[
-- warrior-hud: damage or power buff up
function()
  local _, _, _, _, _, _, mult = UnitDamage("player")
  local base, pos, neg = UnitAttackPower("player")
  if mult == nil or base == nil then return false end
  if issecretvalue and (issecretvalue(mult) or issecretvalue(base) or issecretvalue(pos) or issecretvalue(neg)) then return false end
  local ap = base + pos + neg
  local e = aura_env
  if not UnitAffectingCombat("player") then
    e.baseMult, e.baseAP = mult, ap
    return false
  end
  if not e.baseMult then e.baseMult, e.baseAP = mult, ap end
  return mult > e.baseMult * %s or ap > e.baseAP + %d
end]]):format(DAMAGE_UP, AP_UP)
assert(loadstring("return " .. BUFF_CODE:gsub("^%-%-[^\n]*\n", "")), "buff check doesn't compile")
for _, bad in ipairs({ "pcall", "xpcall", "loadstring", "getfenv", "setfenv" }) do
  assert(not BUFF_CODE:match("%f[%w_]" .. bad .. "%f[^%w_]"), "uses blocked " .. bad)
end
local buff = copy(stanceTrigger)
buff.trigger.custom = BUFF_CODE
buff.trigger.events = "UNIT_DAMAGE:player UNIT_ATTACK_POWER:player UNIT_AURA:player PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED PLAYER_ENTERING_WORLD"

local d = copy(ww)
for _, k in ipairs({ "iconSource", "displayIcon", "zoom", "keepAspectRatio", "cooldown", "cooldownTextDisabled",
  "cooldownSwipe", "cooldownEdge", "inverse", "useCooldownModRate", "width", "height" }) do d[k] = nil end
d.id, d.parent, d.regionType = ID, ROOT, "text"
d.displayText, d.font, d.fontSize, d.outline = "BURST", "Friz Quadrata TT", 44, "THICKOUTLINE"
d.color, d.justify, d.automaticWidth, d.fixedWidth, d.wordWrap = { 1, 0.55, 0.1, 1 }, "CENTER", "Auto", 300, "WordWrap"
d.shadowColor, d.shadowXOffset, d.shadowYOffset = { 0, 0, 0, 1 }, 2, -2
d.customTextUpdate, d.alpha = "event", 1
d.anchorFrameType, d.anchorPoint, d.selfPoint, d.xOffset, d.yOffset = "SCREEN", "CENTER", "CENTER", 0, 360
d.subRegions, d.conditions, d.actions = {}, {}, { init = {}, start = {}, finish = {} }
d.triggers = { deathWish, buff, combat }
d.triggers.disjunctive, d.triggers.customTriggerLogic, d.triggers.activeTriggerMode = "custom", "function(t) return t[1] and t[2] and t[3] end", 1
-- Loaded out of combat too, so the buff check can learn your normal numbers; trigger 3 keeps the
-- text to combat.
d.load = copy(ww.load)
d.load.use_combat = nil
t.c[#t.c + 1] = d
table.insert(t.d.controlledChildren, ID)
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %s added, %d chars\n"):format(t.d.id, ID, #out))
io.write(out)
