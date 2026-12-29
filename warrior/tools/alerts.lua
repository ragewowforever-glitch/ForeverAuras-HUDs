-- Usage: luajit alerts.lua <libdir> <fury.txt> > out
-- Fury alert layer, in a "Fury HUD - Alerts" group (rebuilt from scratch on every run):
--   Next press   one big icon above the HUD: the top priority that's usable right now, in the
--                same order as the lane glows (Whirlwind > Execute > Bloodthirst > Reckless Swings
--                > Berserker Rage). Five icons in one spot whose rules exclude each other.
--   Execute      the game's "Sudden Death" spell alert art on both sides of your character.
--   Queue        turquoise "Blood Surge" art further out on both sides: time to queue Heroic Strike
--                or Cleave (same rules and rage thresholds as the queue cue).
--   Queued       a thin turquoise bar under the middle slot while Heroic Strike or Cleave is queued.
--   Need rage    red art above your character: under 30 rage with Bloodrage ready.
--   Burst        orange art at the top: Death Wish is ready in combat.
-- Art is the client's own spell alert textures, by file ID (the same ones ForeverOmniCC uses).
-- Everything loads only in combat, Fury only. Positions are offsets from the HUD (screen centre is
-- about y = +240 from it).
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local ART = { suddenDeath = 449493, bloodSurge = 449487, genericTop1 = 450923, genericTop2 = 450924 }
local ART_SQUARE = "Interface\\AddOns\\ForeverAuras\\Media\\Textures\\Square_FullWhite"
local TURQ, RED, ORANGE = { 0.1, 0.95, 0.85, 1 }, { 1, 0.15, 0.1, 1 }, { 1, 0.55, 0.1, 1 }
local CENTER = 240 -- screen centre, measured from the HUD
local GROUP = "Fury HUD - Alerts"
local ROOT = "Fury Warrior HUD"

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == ROOT, "expected the Fury string")
-- Rebuild: drop the previous alert layer.
local isAlert = {}
for _, d in ipairs(t.c) do if d.id == GROUP or d.parent == GROUP then isAlert[d.id] = true end end
local kept = {}
for _, d in ipairs(t.c) do if not isAlert[d.id] then kept[#kept + 1] = d end end
t.c = kept
local cc = {}
for _, id in ipairs(t.d.controlledChildren) do if not isAlert[id] then cc[#cc + 1] = id end end
t.d.controlledChildren = cc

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

local function texture(id, art, w, h, x, y, color, opts)
  opts = opts or {}
  local d = copy(cue)
  for _, k in ipairs({ "iconSource", "displayIcon", "zoom", "keepAspectRatio", "cooldown", "cooldownTextDisabled",
    "cooldownSwipe", "cooldownEdge", "inverse", "useCooldownModRate", "icon" }) do d[k] = nil end
  d.id, d.regionType = id, "texture"
  d.texture, d.width, d.height, d.xOffset, d.yOffset = art, w, h, x, y
  d.color, d.blendMode, d.alpha, d.desaturate = copy(color or { 1, 1, 1, 1 }), opts.blend or "ADD", opts.alpha or 0.9, false
  d.mirror, d.rotate, d.rotation, d.textureWrapMode = opts.mirror or false, opts.rotation ~= nil, opts.rotation or 0, "CLAMPTOBLACKADDITIVE"
  d.subRegions, d.conditions = {}, {}
  d.actions = { init = {}, start = {}, finish = {} }
  d.load = copy(LOAD)
  d.anchorFrameType, d.anchorPoint, d.selfPoint = "SCREEN", "CENTER", "CENTER"
  return d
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

-- Execute: Sudden Death art, both sides ---------------------------------------------------------
for _, side in ipairs({ { "left", -170, false }, { "right", 170, true } }) do
  local d = texture(("Alert: Execute %s (Fury HUD)"):format(side[1]), ART.suddenDeath, 128, 256, side[2], CENTER, nil, { mirror = side[3] })
  setTriggers(d, { copy(usable.Execute) }, "function(t) return t[1] end")
  add(d)
end

-- Queue Heroic Strike / Cleave: turquoise Blood Surge art, further out ----------------------------
local queueCues = { "Heroic Strike cue (raid) (Fury HUD)", "Heroic Strike cue (Fury HUD)", "Cleave cue (Fury HUD)" }
for _, cueId in ipairs(queueCues) do
  local src = get(cueId)
  local label = cueId:gsub(" cue", ""):gsub(" %(Fury HUD%)$", "")
  for _, side in ipairs({ { "left", -290, false }, { "right", 290, true } }) do
    local d = texture(("Alert: queue %s %s (Fury HUD)"):format(label, side[1]), ART.bloodSurge, 96, 192, side[2], CENTER, TURQ, { mirror = side[3] })
    setTriggers(d, copy(src.triggers), src.triggers.customTriggerLogic)
    d.load = copy(src.load) -- the raid / not-raid split lives in the cue's load
    for _, c in ipairs(src.conditions or {}) do
      if c.check.variable == "power" then d.conditions[#d.conditions + 1] = copy(c) end
    end
    assert(#d.conditions == 1, d.id .. ": expected the cue's rage threshold")
    add(d)
  end
end

-- Queued: thin turquoise bar under the middle slot -----------------------------------------------
do
  local mid = laneGroup.yOffset - 26 - 6
  local d = texture("Alert: queued (Fury HUD)", ART_SQUARE, 52, 4, laneGroup.xOffset, mid, TURQ, { blend = "BLEND", alpha = 1 })
  setTriggers(d, { findTrigger(cue, "Queued Action", "Heroic Strike"), findTrigger(cue, "Queued Action", "Cleave") },
    "function(t) return t[1] or t[2] end")
  add(d)
end

-- Need rage: red art above your character -------------------------------------------------------
do
  local src = get("Bloodrage cue (Fury HUD)")
  local d = texture("Alert: need rage (Fury HUD)", ART.genericTop1, 256, 128, 0, CENTER + 170, RED)
  setTriggers(d, copy(src.triggers), src.triggers.customTriggerLogic)
  local power
  for _, c in ipairs(src.conditions) do if c.check.variable == "power" then power = copy(c) end end
  assert(power, "Bloodrage cue has no rage condition")
  power.check.op, power.check.value = ">=", 30
  d.conditions = { power }
  add(d)
end

-- Burst: orange art at the top while Death Wish is ready -----------------------------------------
do
  local src = get("Death Wish Enrage glow (Fury HUD)")
  local d = texture("Alert: burst (Fury HUD)", ART.genericTop2, 256, 128, 0, CENTER + 280, ORANGE)
  setTriggers(d, { findTrigger(src, "Action Usable", "Death Wish") }, "function(t) return t[1] end")
  add(d)
end

for _, d in ipairs(children) do t.c[#t.c + 1] = d end
table.insert(t.d.controlledChildren, GROUP)
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, alert layer with %d auras, %d chars\n"):format(t.d.id, #children - 1, #out))
io.write(out)
