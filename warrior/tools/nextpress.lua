-- Usage: luajit nextpress.lua <libdir> <fury.txt> > out
-- Fury "next press" icon, in a "Fury HUD - Next" group (rebuilt from scratch on every run): one big
-- icon above the ability lane showing the top priority that's usable right now, in the same order as
-- the lane glows (Whirlwind > Execute > Bloodthirst > Reckless Swings > Berserker Rage). Five icons in
-- one spot whose rules exclude each other; each keeps its lane icon's glow colour. Combat only.
-- Whirlwind and Berserker Rage need Berserker Stance. When one is off cooldown but you're in another
-- stance it still takes its place in Next, greyed out and without its glow (the side slot's Berserker
-- Stance icon glows instead); lower priorities wait. Once it's usable it shows in colour with its glow.
-- Run glowstyle.lua and stancehint.lua after this.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local GROUP = "Fury HUD - Next"
local ROOT = "Fury Warrior HUD"

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == ROOT, "expected the Fury string")
-- Rebuild: drop the previous alert layer.
local isAlert = {}
for _, d in ipairs(t.c) do if d.id == GROUP or d.parent == GROUP then isAlert[d.id] = true end end
-- Built by stancehint.lua (right slot) before it moved here.
isAlert["Next: Bloodrage (Fury HUD)"] = true
local kept = {}
for _, d in ipairs(t.c) do if not isAlert[d.id] then kept[#kept + 1] = d end end
t.c = kept
for _, g in ipairs({ t.d, unpack(t.c) }) do
  if g.controlledChildren then
    local cc = {}
    for _, id in ipairs(g.controlledChildren) do if not isAlert[id] then cc[#cc + 1] = id end end
    g.controlledChildren = cc
  end
end

local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local function get(id) return assert(byId[id], "missing " .. id) end
local function findTrigger(d, event, spell)
  for _, tr in ipairs(d.triggers) do
    if tr.trigger.event == event and tr.trigger.spellName == spell then return copy(tr) end
  end
  error(d.id .. ": no " .. event .. " " .. tostring(spell))
end
local function customTrigger(d, mark)
  for _, tr in ipairs(d.triggers) do
    if tr.trigger.type == "custom" and (tr.trigger.custom or ""):match(mark) then return copy(tr) end
  end
  error(d.id .. ": no custom trigger " .. mark)
end

local cue = get("Heroic Strike cue (Fury HUD)")
local LOAD = copy(cue.load) -- class Warrior, Fury, in combat
local laneGroup = get("Fury HUD - Ability Lane")

local group = copy(laneGroup)
group.id, group.parent, group.xOffset, group.yOffset, group.controlledChildren = GROUP, ROOT, 0, 0, {}
group.conditions = {}
local children = { group }
local function add(d) d.parent = GROUP; children[#children + 1] = d; table.insert(group.controlledChildren, d.id) end

-- Triggers: list of trigger entries; logic: "function(t) ... end".
local function setTriggers(d, triggers, logic)
  d.triggers = {}
  for i, tr in ipairs(triggers) do d.triggers[i] = tr end
  d.triggers.disjunctive, d.triggers.customTriggerLogic, d.triggers.activeTriggerMode = "custom", logic, 1
end


-- Next press -------------------------------------------------------------------------------------
local ww, ex, bt, rs, br = get("Whirlwind (Fury HUD)"), get("Execute (Fury HUD)"), get("Bloodthirst (Fury HUD)"),
  get("Reckless Swings (Fury HUD)"), get("Berserker Rage (Fury HUD)")
local usable = {
  Whirlwind = findTrigger(ww, "Action Usable", "Whirlwind"),
  Execute = findTrigger(ex, "Action Usable", "Execute"),
  Bloodthirst = findTrigger(bt, "Action Usable", "Bloodthirst"),
  ["Reckless Swings"] = findTrigger(rs, "Action Usable", "Reckless Swings"),
  ["Berserker Rage"] = findTrigger(br, "Action Usable", "Berserker Rage"),
}
-- Bloodthirst and Execute need a target, as on their lane icons.
assert(usable.Bloodthirst.trigger.use_targetRequired and usable.Execute.trigger.use_targetRequired)
local ORDER = { { "Whirlwind", ww }, { "Execute", ex }, { "Bloodthirst", bt }, { "Reckless Swings", rs }, { "Berserker Rage", br } }
-- Berserker-only spells: "ready but wrong stance" counts as their turn.
local function cdReady(lane, spell)
  for _, tr in ipairs(lane.triggers) do
    if tr.trigger.event == "Cooldown Progress (Spell)" and tr.trigger.spellName == spell then
      local c = copy(tr); c.trigger.genericShowOn, c.trigger.use_genericShowOn = "showOnReady", true; return c
    end
  end
  error(lane.id .. ": no cooldown trigger")
end
local WRONG_STANCE
for _, tr in ipairs(ww.triggers) do
  local c = tr.trigger.custom or ""
  if tr.trigger.type == "custom" and c:match("wrong stance") and c:match("%[19%] = true }") then WRONG_STANCE = copy(tr) end
end
assert(WRONG_STANCE, "Whirlwind has no wrong-stance trigger; run stance.lua first")
local LOCKED = { Whirlwind = cdReady(ww, "Whirlwind"), ["Berserker Rage"] = cdReady(br, "Berserker Rage") }
local NEXT_SIZE, NEXT_Y = 64, 178
for i, entry in ipairs(ORDER) do
  local name, lane = entry[1], entry[2]
  local d = copy(lane)
  d.id = ("Next: %s (Fury HUD)"):format(name)
  -- Trigger 1 is the spell itself (the icon comes from it); then every higher priority, which must
  -- not be usable.
  local trs = { copy(usable[name]) }
  local ws
  local function wrongStance() if not ws then trs[#trs + 1] = copy(WRONG_STANCE); ws = #trs end return ws end
  -- "Its turn": usable, or (Berserker-only) ready while in another stance.
  local function turn(spell, u)
    if not LOCKED[spell] then return ("t[%d]"):format(u) end
    local w = wrongStance()
    trs[#trs + 1] = copy(LOCKED[spell])
    return ("(t[%d] or (t[%d] and t[%d]))"):format(u, w, #trs), #trs
  end
  local own, cdIndex = turn(name, 1)
  local parts = { own }
  for j = 1, i - 1 do
    trs[#trs + 1] = copy(usable[ORDER[j][1]])
    parts[#parts + 1] = "not " .. turn(ORDER[j][1], #trs)
  end
  setTriggers(d, trs, "function(t) return " .. table.concat(parts, " and ") .. " end")
  -- The cooldown trigger is active whenever the spell is ready, so it always has the icon.
  d.iconSource = cdIndex or -1
  d.xOffset, d.yOffset, d.width, d.height = 0, NEXT_Y, NEXT_SIZE, NEXT_SIZE
  d.conditions, d.actions = {}, { init = {}, start = {}, finish = {} }
  d.load = copy(LOAD)
  d.alpha, d.desaturate = 1, false
  d.anchorFrameType, d.anchorPoint, d.selfPoint, d.anchorFrameFrame = "SCREEN", "CENTER", "CENTER", nil
  -- Keep the lane icon's glow, always on, so the colour still says what kind of press it is.
  local glowIndex
  for k, sr in ipairs(d.subRegions or {}) do if sr.type == "subglow" then sr.glow = true; glowIndex = k end end
  -- Not usable yet (only for the Berserker-only ones: waiting on the stance): grey, no glow.
  if LOCKED[name] then
    local changes = { { property = "desaturate", value = true } }
    if glowIndex then changes[2] = { property = ("sub.%d.glow"):format(glowIndex), value = false } end
    d.conditions[1] = { check = { trigger = 1, variable = "show", value = 0 }, changes = changes }
  end
  io.stderr:write(("  ~ %s: %s\n"):format(d.id, d.triggers.customTriggerLogic))
  add(d)
end

-- Left slot: rage boosters, in the WoWSims order Reckless Swings > Bloodrage > Berserker Rage.
-- Reckless Swings and Berserker Rage use the global cooldown (combat logs), so they keep their Next
-- rules (only when Whirlwind, Execute and Bloodthirst aren't up) but show on the left instead of in
-- the middle. Bloodrage is off the GCD: the Bloodrage cue's rules (ready, rage below 90), shown
-- whenever Reckless Swings isn't.
local LEFT_X = -(NEXT_SIZE / 2 + 16 + NEXT_SIZE / 2)
local byName = {}
for _, d in ipairs(children) do byName[d.id] = d end
local rsN = assert(byName["Next: Reckless Swings (Fury HUD)"])
local brN = assert(byName["Next: Berserker Rage (Fury HUD)"])
rsN.xOffset, brN.xOffset = LEFT_X, LEFT_X
local function body(d) return assert(d.triggers.customTriggerLogic:match("^function%(t%) return (.+) end$"), d.id .. ": unexpected logic") end
-- d also needs other's rule to be false: other's triggers appended and renumbered.
local function unless(d, other)
  local mine, theirs, n = body(d), body(other), #d.triggers
  theirs = theirs:gsub("t%[(%d+)%]", function(k) return ("t[%d]"):format(n + tonumber(k)) end)
  for i, tr in ipairs(other.triggers) do d.triggers[n + i] = copy(tr) end
  d.triggers.customTriggerLogic = ("function(t) return %s and not (%s) end"):format(mine, theirs)
end
local brCue = get("Bloodrage cue (Fury HUD)")
local blood = copy(brCue)
blood.id = "Next: Bloodrage (Fury HUD)"
unless(blood, rsN)
blood.xOffset, blood.yOffset, blood.width, blood.height = LEFT_X, NEXT_Y, NEXT_SIZE, NEXT_SIZE
blood.anchorFrameType, blood.anchorPoint, blood.selfPoint, blood.anchorFrameFrame = "SCREEN", "CENTER", "CENTER", nil
blood.load = copy(LOAD)
unless(brN, brCue)
add(blood)
for _, d in ipairs({ rsN, blood, brN }) do io.stderr:write(("  < %s: %s\n"):format(d.id, d.triggers.customTriggerLogic)) end

for _, d in ipairs(children) do t.c[#t.c + 1] = d end
table.insert(t.d.controlledChildren, GROUP)
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, next press with %d auras, %d chars\n"):format(t.d.id, #children - 1, #out))
io.write(out)
