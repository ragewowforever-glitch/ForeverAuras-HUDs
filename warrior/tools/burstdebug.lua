-- Usage: luajit burstdebug.lua <libdir> <fury.txt> > out
-- Fury debug readout for the BURST alert: a text block right of the Next icon, refreshed 4 times a
-- second, showing what burst.lua's check reads (damage multiplier, attack power, whether the client
-- hides them, the out-of-combat baseline it learns, thresholds) plus combat and Death Wish state, and
-- whether each BURST condition passes. Same maths as burst.lua, its own baseline. Run after
-- burst.lua; groups.lua puts it in "Fury HUD - Guide". Rebuilt on every run. Lite drops it.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local ID, ROOT, BURST = "Burst alert debug (Fury HUD)", "Fury Warrior HUD", "Burst alert (Fury HUD)"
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
local burst
for _, d in ipairs(t.c) do if d.id == BURST then burst = d end end
assert(burst, "run burst.lua first")
local code = burst.triggers[2].trigger.custom
local DAMAGE_UP = assert(code:match("mult > e%.baseMult %* ([%d%.]+)"), "can't read the damage threshold")
local AP_UP = assert(code:match("ap > e%.baseAP %+ (%d+)"), "can't read the AP threshold")

local TEXT = ([[
function()
  local e = aura_env
  local now = GetTime()
  if e.last and now - e.last < 0.25 then return e.text or "" end
  e.last = now
  local secret = issecretvalue or function() return false end
  local function show(v, f)
    if v == nil then return "|cff888888nil|r" end
    if secret(v) then return "|cffff5555HIDDEN|r" end
    return f and string.format(f, v) or tostring(v)
  end
  local function yes(b) if b == nil then return "|cff888888?|r" end return b and "|cff55ff55yes|r" or "|cffff5555no|r" end
  local _, _, _, _, _, _, mult = UnitDamage("player")
  local base, pos, neg = UnitAttackPower("player")
  local hidden = (mult == nil) or (base == nil) or secret(mult) or secret(base) or secret(pos) or secret(neg)
  local ap = (not hidden) and (base + (pos or 0) + (neg or 0)) or nil
  local combat = UnitAffectingCombat("player") and true or false
  if not hidden and not combat then e.baseMult, e.baseAP = mult, ap end
  local buff
  if not hidden and e.baseMult then buff = (mult > e.baseMult * %s) or (ap > e.baseAP + %s) end
  local usable
  if IsUsableSpell then usable = IsUsableSpell("Death Wish")
  elseif C_Spell and C_Spell.IsSpellUsable then usable = C_Spell.IsSpellUsable("Death Wish") end
  if usable ~= nil and secret(usable) then usable = nil end
  local start, dur
  if GetSpellCooldown then start, dur = GetSpellCooldown("Death Wish")
  elseif C_Spell and C_Spell.GetSpellCooldown then local c = C_Spell.GetSpellCooldown("Death Wish"); if c then start, dur = c.startTime, c.duration end end
  local cd = "?"
  if dur ~= nil and not secret(dur) and start ~= nil and not secret(start) then
    cd = (dur > 1.5) and string.format("%%ds left", math.max(0, start + dur - now)) or "ready"
  elseif dur ~= nil then cd = "|cffff5555HIDDEN|r" end
  e.text = table.concat({
    "|cffffaa33BURST debug|r",
    "damage mult: " .. show(mult, "%%.3f") .. "   normal: " .. show(e.baseMult, "%%.3f") .. "   need > " .. show(e.baseMult and e.baseMult * %s, "%%.3f"),
    "attack power: " .. show(ap, "%%d") .. "   normal: " .. show(e.baseAP, "%%d") .. "   need > " .. show(e.baseAP and e.baseAP + %s, "%%d"),
    "values hidden: " .. yes(hidden),
    "1. Death Wish usable: " .. yes(usable) .. "   cooldown: " .. cd,
    "2. buff check: " .. yes(buff),
    "3. in combat: " .. yes(combat),
  }, "\n")
  return e.text
end]]):format(DAMAGE_UP, AP_UP, DAMAGE_UP, AP_UP)
for _, bad in ipairs({ "pcall", "xpcall", "loadstring", "getfenv", "setfenv" }) do
  assert(not TEXT:match("%f[%w_]" .. bad .. "%f[^%w_]"), "uses blocked " .. bad)
end
assert(loadstring("return " .. TEXT), "debug text doesn't compile")

local d = copy(burst)
d.id, d.parent = ID, ROOT
d.displayText, d.customText, d.customTextUpdate = "%c", TEXT, "update"
d.fontSize, d.outline, d.justify, d.color = 20, "OUTLINE", "LEFT", { 1, 1, 1, 1 }
d.shadowXOffset, d.shadowYOffset = 1, -1
d.anchorPoint, d.selfPoint, d.xOffset, d.yOffset = "CENTER", "LEFT", 130, 178
-- Always on (out of combat too, to learn the baseline).
local always = copy(burst.triggers[2])
always.trigger.custom = "-- warrior-hud: always\nfunction() return true end"
always.trigger.events = "PLAYER_ENTERING_WORLD PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED"
d.triggers = { always }
d.triggers.disjunctive, d.triggers.activeTriggerMode, d.triggers.customTriggerLogic = "any", 1, nil
d.conditions = {}
t.c[#t.c + 1] = d
table.insert(t.d.controlledChildren, ID)
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %s added (thresholds x%s, +%s AP), %d chars\n"):format(t.d.id, ID, DAMAGE_UP, AP_UP, #out))
io.write(out)
