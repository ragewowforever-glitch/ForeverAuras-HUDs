-- Usage: luajit guide.lua <libdir> <fury/import.txt> > guide/import.txt
-- "Fury Guide HUD": a standalone, simpler Fury HUD built from the Fury string, in the same spot:
--   Fury Guide - Next Steps      the Next press row (left slot, Next, right slot)
--   Fury Guide - Procs & Burst   Enrage / Flurry / Crusader icons and BURST
--   Fury Guide - Resource Bars   health and rage, under the proc lane
--   Fury Guide - Cooldowns       beside the bars: Bloodrage, Victory Rush, Current Stance (left), Sunder Armor (right); under
--                                the bars, a centred 36px row: Blood Fury, Death Wish, Retaliation,
--                                Recklessness (BURST glows on Death Wish and Blood Fury)
-- Every name says "Fury Guide" (not "Fury HUD"), with its own uids, so it can be imported next to
-- the Warrior HUD; use one or the other on screen, they overlap. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Fury Warrior HUD", "expected the Fury string")
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local function get(id) return assert(byId[id], "missing " .. id) end

local out, groups = {}, {}
local function take(id, parent) local d = copy(get(id)); d.parent = parent; out[#out + 1] = d; return d end
local function takeTree(id, parent)
  local d = take(id, parent)
  for _, c in ipairs(d.controlledChildren or {}) do takeTree(c, d.id) end
  return d
end
local template = get("Fury HUD - Sunder")
local function group(id, kids)
  local g = copy(template)
  g.id, g.parent, g.xOffset, g.yOffset, g.conditions = id, "Fury Guide HUD", 0, 0, {}
  g.actions, g.controlledChildren = { init = {}, start = {}, finish = {} }, kids
  out[#out + 1] = g
  return g
end

-- Next Steps: the whole Fury HUD - Guide group as it is.
local next = takeTree("Fury HUD - Guide", "Fury Guide HUD")
next.id = "Fury HUD - Next Steps"
for _, d in ipairs(out) do if d.parent == "Fury HUD - Guide" then d.parent = next.id end end

-- Next row 54px (the Overview's 64px, about 16% smaller), its bottom edge kept: side slots
-- closer in, glow offsets scaled (glowstyle.lua: -12.5 at 64px).
local NEXT = 54
for _, d in ipairs(out) do
  if d.id:match("^Next: ") then
    local f = NEXT / d.width
    local bottom = d.yOffset - d.height / 2
    d.width, d.height = NEXT, NEXT
    local x = d.xOffset * f
    d.xOffset = (x < 0 and -1 or 1) * math.floor(math.abs(x) + 0.5)
    d.yOffset = bottom + NEXT / 2
    for _, sr in ipairs(d.subRegions or {}) do
      if sr.type == "subglow" and sr.glowType == "Proc" then
        local o = -math.floor(12.5 * NEXT / 64 * 2 + 0.5) / 2
        sr.glowXOffset, sr.glowYOffset = o, o
      end
    end
  end
end

-- Procs & Burst: proc icons 15% bigger (37px), bottom edge kept; BURST moves out with the
-- wider lane. The setup gets this HUD's windows (below).
local PROC = 37
group("Fury HUD - Procs & Burst", { "Damage Procs (Fury HUD)", "Burst (Fury HUD)", "Burst setup (Fury HUD)" })
for _, id in ipairs({ "Damage Procs (Fury HUD)", "Burst (Fury HUD)", "Burst setup (Fury HUD)" }) do take(id, "Fury HUD - Procs & Burst") end
do
  local src = get("Damage Procs (Fury HUD)")
  local bottom = src.yOffset - src.height / 2
  local lift = bottom + PROC / 2 - src.yOffset
  local widen = (3 * PROC - 3 * src.width) / 2
  for _, d in ipairs(out) do
    if d.id == "Damage Procs (Fury HUD)" then d.width, d.height = PROC, PROC end
    if d.parent == "Fury HUD - Procs & Burst" then d.yOffset = d.yOffset + lift end
    if d.id == "Burst (Fury HUD)" then d.xOffset = d.xOffset + math.ceil(widen) end
  end
end

-- Under the proc lane (its bottom edge is at 116 - 16 = 100), PROC_GAP below it: the resource
-- bars, with the current stance on their left and Sunder Armor (stack count and its cues) on their
-- right, 44px, centred on the bars; GAP below the bars, the four cooldowns in a centred 36px row.
local procs = get("Damage Procs (Fury HUD)")
local GAP, PROC_GAP = 8, 14
local health, rage = get("Fury HUD - Health"), get("Fury HUD - Rage")
local S, SP, SIDE, SIDE_GAP = 36, 4, 44, 6
local kids = {}
local function place(id, x, y, size)
  local d = take(id, "Fury HUD - Cooldowns")
  d.width, d.height, d.anchorFrameType, d.xOffset, d.yOffset = size, size, "SCREEN", x, y
  d.anchorPoint, d.selfPoint = "CENTER", "CENTER"
  kids[#kids + 1] = id
  return d
end

local hTop = procs.yOffset - procs.height / 2 - PROC_GAP
local hY = hTop - health.height / 2
local rY = hY - (health.yOffset - rage.yOffset)
group("Fury HUD - Resource Bars", { "Fury HUD - Health", "Fury HUD - Rage" })
take("Fury HUD - Health", "Fury HUD - Resource Bars").yOffset = hY
take("Fury HUD - Rage", "Fury HUD - Resource Bars").yOffset = rY
local barsBottom = rY - rage.height / 2
local barsMid = math.floor((hTop + barsBottom) / 2)
local sideX = health.width / 2 + SIDE_GAP + SIDE / 2
place("Current Stance (Fury HUD)", -sideX, barsMid, SIDE)
-- Further left: Victory Rush (shown only while usable, after a kill; yellow glow in combat), then
-- Bloodrage (with its red cue: ready and rage under 90). Same 44px, 4px apart.
local VR_X, BR_X = -(sideX + SIDE + 4), -(sideX + 2 * (SIDE + 4))
for _, id in ipairs({ "Bloodrage (Fury HUD)", "Bloodrage cue (Fury HUD)" }) do place(id, BR_X, barsMid, SIDE) end
do
  local vr = copy(get("Bloodrage (Fury HUD)"))
  vr.id, vr.parent = "Victory Rush (Fury HUD)", "Fury HUD - Cooldowns"
  for _, n in ipairs({ 1, 3 }) do vr.triggers[n].trigger.spellName = "Victory Rush" end
  vr.triggers.disjunctive, vr.triggers.customTriggerLogic = "custom", "function(t) return t[3] end"
  vr.width, vr.height, vr.anchorFrameType, vr.xOffset, vr.yOffset = SIDE, SIDE, "SCREEN", VR_X, barsMid
  vr.anchorPoint, vr.selfPoint = "CENTER", "CENTER"
  local cue = get("Bloodrage cue (Fury HUD)")
  vr.subRegions = copy(cue.subRegions)
  for _, sr in ipairs(vr.subRegions) do
    if sr.type == "subglow" then sr.glow, sr.useGlowColor, sr.glowColor = false, true, { 1, 0.82, 0, 0.4 } end
  end
  vr.actions = copy(cue.actions)
  -- Out of combat it fades like the rest (trigger 2 is the in-combat check); glows only in combat.
  vr.conditions = {
    { check = { trigger = 2, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.4 } } },
    { check = { trigger = 2, variable = "show", value = 1 }, changes = { { property = "sub.1.glow", value = true } } },
  }
  out[#out + 1] = vr
  kids[#kids + 1] = vr.id
end
for _, id in ipairs({ "Sunder Armor (Fury HUD)", "Sunder Armor missing cue (Fury HUD)", "Sunder Armor low stacks cue (Fury HUD)" }) do
  place(id, sideX, barsMid, SIDE)
end

local rowY = barsBottom - GAP - S / 2
local CDS = { "Blood Fury (Fury HUD)", "Death Wish (Fury HUD)", "Retaliation (Fury HUD)", "Recklessness (Fury HUD)" }
for i, id in ipairs(CDS) do place(id, (i - (#CDS + 1) / 2) * (S + SP), rowY, S) end
-- BURST glows on Death Wish and Blood Fury: two-slot rows at 36px, shifted one slot left.
local GW, GSP, GPAD = S, 48, 18
local windows = {}
for _, id in ipairs({ "Death Wish Enrage glow (Fury HUD)", "Blood Fury Enrage glow (Fury HUD)" }) do
  local d = take(id, "Fury HUD - Cooldowns")
  d.width, d.height, d.xOffset = GW, GW, -(GW + GSP)
  d.blizzardAuraDisplay.spacing = GSP
  kids[#kids + 1] = id
  windows[#windows + 1] = ('{ "%s", %d, %d, %d, %d }'):format(id:gsub(" %(Fury HUD%)$", ""), GW + GSP - GPAD, GPAD, GW + 2 * GPAD, GW + 2 * GPAD)
end
group("Fury HUD - Cooldowns", kids)
local setup
for _, d in ipairs(out) do if d.id == "Burst setup (Fury HUD)" then setup = d end end
local code = setup.actions.init.custom
local burstWin = assert(code:match('(%{ "Burst", [%d, ]+ %})'), "no BURST window in the setup code")
local n
code, n = code:gsub("local WINDOWS = %b{}", function() return "local WINDOWS = { " .. table.concat(windows, ", ") .. ", " .. burstWin .. " }" end)
assert(n == 1, "setup code has no WINDOWS table")
setup.actions.init.custom = code

-- Top group and names.
local top = copy(t.d)
top.id, top.controlledChildren = "Fury Guide HUD", { "Fury HUD - Next Steps", "Fury HUD - Procs & Burst", "Fury HUD - Resource Bars", "Fury HUD - Cooldowns" }
local function rename(s) return (s:gsub("Fury HUD", "Fury Guide")) end
local function walk(v)
  if type(v) == "string" then return rename(v) end
  if type(v) ~= "table" then return v end
  local r = {}
  for k, x in pairs(v) do r[walk(k)] = walk(x) end
  return r
end
top = walk(top)
local children = {}
for _, d in ipairs(out) do children[#children + 1] = walk(d) end
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local o = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local m = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; o[i] = ALPHABET:sub(m + 1, m + 1) end
  return "FG" .. table.concat(o):sub(1, 9)
end
top.uid = stableUid(top.id)
local ids, uids = { [top.id] = top }, { [top.uid] = true }
for _, d in ipairs(children) do
  assert(not d.id:find("Fury HUD", 1, true), d.id)
  assert(not ids[d.id], "duplicate " .. d.id); ids[d.id] = d
  d.uid = stableUid(d.id); assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true
end
for _, d in ipairs({ top, unpack(children) }) do
  for _, c in ipairs(d.controlledChildren or {}) do assert(ids[c] and ids[c].parent == d.id, d.id .. " lists " .. c .. " wrongly") end
  if d ~= top then
    local p = assert(ids[d.parent], d.id .. ": parent " .. tostring(d.parent) .. " missing")
    local listed = false
    for _, c in ipairs(p.controlledChildren) do if c == d.id then listed = true end end
    assert(listed, d.id .. " is not listed by " .. d.parent)
    if d.anchorFrameFrame then assert(ids[d.anchorFrameFrame:gsub("^WeakAuras:", "")], d.id .. " anchored to a missing aura") end
  end
end
local s = encode({ m = "d", d = top, c = children, v = t.v, s = t.s })
assert(#decode(s).c == #children, "round trip failed")
io.stderr:write(("ok: %s, %d auras (cooldown row at y %d, bars at y %d/%d, stance and Sunder at x -/+%d y %d), %d chars\n"):format(top.id, #children, rowY, hY, rY, sideX, barsMid, #s))
io.write(s)
