-- Usage: luajit nextpress.lua <libdir> <fury.txt> > out
-- Fury "next press" icon, in a "Fury HUD - Next" group (rebuilt from scratch on every run): one big
-- icon above the ability lane showing the top priority that's usable right now, in the same order as
-- the lane glows (Whirlwind > Execute > Bloodthirst > Reckless Swings > Berserker Rage). Five icons in
-- one spot whose rules exclude each other; each keeps its lane icon's glow colour. Combat only.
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
local NEXT_SIZE, NEXT_Y = 64, 178
for i, entry in ipairs(ORDER) do
  local name, lane = entry[1], entry[2]
  local d = copy(lane)
  d.id = ("Next: %s (Fury HUD)"):format(name)
  -- Trigger 1 is the spell itself (the icon comes from it); then every higher priority, which must
  -- not be usable.
  local trs, parts = { copy(usable[name]) }, { "t[1]" }
  for j = 1, i - 1 do
    trs[#trs + 1] = copy(usable[ORDER[j][1]])
    parts[#parts + 1] = ("not t[%d]"):format(#trs)
  end
  setTriggers(d, trs, "function(t) return " .. table.concat(parts, " and ") .. " end")
  d.xOffset, d.yOffset, d.width, d.height = 0, NEXT_Y, NEXT_SIZE, NEXT_SIZE
  d.conditions, d.actions = {}, { init = {}, start = {}, finish = {} }
  d.load = copy(LOAD)
  d.alpha, d.desaturate = 1, false
  d.anchorFrameType, d.anchorPoint, d.selfPoint, d.anchorFrameFrame = "SCREEN", "CENTER", "CENTER", nil
  -- Keep the lane icon's glow, always on, so the colour still says what kind of press it is.
  for _, sr in ipairs(d.subRegions or {}) do if sr.type == "subglow" then sr.glow = true end end
  add(d)
end

for _, d in ipairs(children) do t.c[#t.c + 1] = d end
table.insert(t.d.controlledChildren, GROUP)
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, next press with %d auras, %d chars\n"):format(t.d.id, #children - 1, #out))
io.write(out)
