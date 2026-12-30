-- Usage: luajit layout.lua <libdir> <merged warrior/import.txt> <guide/import.txt> > out
-- Regroups the Fury half of the combined Warrior HUD (after merge.lua, before lite.lua) into the
-- Fury Overview: the same spot and spacing as the Protection HUD, without the Next Steps (those are
-- in the separate Fury Guide HUD, guide.lua):
--   Fury Warrior HUD
--     Fury HUD - Abilities: Ability Lane, Cooldowns, Self Lane (left: Bloodrage), Debuff Lane
--     (right: Sunder), Stance
--     Fury HUD - Procs & Burst
--     Fury HUD - Resource Bars: Fury HUD - Health, Fury HUD - Rage
-- Then the top group holds three parts, each switched on and off by hand in /fa:
--   Fury Guide HUD (from guide.lua), Fury Overview HUD, Protection Overview HUD.
-- Protection gets the same grouping (Abilities, Procs, Resource Bars); nothing moves. The shared bars become one copy per spec (each
-- loads only for its spec). Fails if anything would be left out.
local libdir, infile, guidefile = arg[1], arg[2], arg[3]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Warrior HUD", "expected the combined Warrior HUD")
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
assert(byId["Warrior HUD - Resource Bars"], "already regrouped (no shared bars)")
local template = assert(byId["Fury HUD - Sunder"], "no group template")

local RENAME = {
  ["Fury HUD - Procs"] = "Fury HUD - Procs & Burst",
  ["Fury HUD - Bloodrage"] = "Fury HUD - Self Lane", ["Fury HUD - Sunder"] = "Fury HUD - Debuff Lane",
  ["Prot HUD - Shield Block & Bloodrage"] = "Prot HUD - Self Lane", ["Prot HUD - Debuffs"] = "Prot HUD - Debuff Lane",
}
local DROP = { ["Fury HUD - Rotation"] = true, ["Prot HUD - Rotation"] = true, ["Warrior HUD - Resource Bars"] = true,
  ["Warrior HUD - Health"] = true, ["Warrior HUD - Rage"] = true }
-- The Next Steps (Fury HUD - Guide and everything in it) live in the Fury Guide HUD only.
local function dropTree(id)
  DROP[id] = true
  for _, c in ipairs(assert(byId[id], "missing " .. id).controlledChildren or {}) do dropTree(c) end
end
dropTree("Fury HUD - Guide")
for old, new in pairs(RENAME) do
  local d = assert(byId[old], "missing " .. old)
  for _, c in ipairs(d.controlledChildren) do byId[c].parent = new end
  d.id, byId[old], byId[new] = new, nil, d
end

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local out = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local n = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; out[i] = ALPHABET:sub(n + 1, n + 1) end
  return "HUD" .. table.concat(out):sub(1, 8)
end

-- One copy of the bars per spec, each loading only for that spec.
local made = {}
for _, e in ipairs({ { "Fury", "WARRIOR_FURY" }, { "Prot", "WARRIOR_PROTECTION" } }) do
  for _, kind in ipairs({ "Health", "Rage" }) do
    local d = copy(assert(byId["Warrior HUD - " .. kind], "no shared " .. kind .. " bar"))
    d.id = e[1] .. " HUD - " .. kind
    d.uid = stableUid(d.id)
    d.load.use_forever_spec, d.load.forever_spec = false, { multi = { [e[2]] = true } }
    byId[d.id] = d
    made[#made + 1] = d
  end
end

-- group id, parent, ordered children, y offset
local TREE = {
  { "Fury HUD - Abilities", "Fury Warrior HUD", { "Fury HUD - Ability Lane", "Fury HUD - Cooldowns",
    "Fury HUD - Self Lane", "Fury HUD - Debuff Lane", "Fury HUD - Stance" } },
  { "Fury HUD - Resource Bars", "Fury Warrior HUD", { "Fury HUD - Health", "Fury HUD - Rage" } },
  { "Prot HUD - Abilities", "Protection Warrior HUD", { "Prot HUD - Ability Lane", "Prot HUD - Cooldowns",
    "Prot HUD - Self Lane", "Prot HUD - Debuff Lane", "Prot HUD - Stance" } },
  { "Prot HUD - Resource Bars", "Protection Warrior HUD", { "Prot HUD - Health", "Prot HUD - Rage" } },
}
for _, e in ipairs(TREE) do
  if not byId[e[1]] then
    local g = copy(template)
    g.id, g.uid, g.conditions = e[1], stableUid(e[1]), {}
    g.actions = { init = {}, start = {}, finish = {} }
    byId[g.id] = g
    made[#made + 1] = g
  end
end
for _, e in ipairs(TREE) do
  local g = byId[e[1]]
  g.parent, g.xOffset, g.yOffset, g.controlledChildren = e[2], 0, e[4] or 0, {}
  for _, k in ipairs(e[3]) do
    assert(byId[k], e[1] .. ": missing child " .. k).parent = e[1]
    g.controlledChildren[#g.controlledChildren + 1] = k
  end
end
byId["Fury Warrior HUD"].controlledChildren = { "Fury HUD - Abilities", "Fury HUD - Procs & Burst", "Fury HUD - Resource Bars" }
byId["Protection Warrior HUD"].controlledChildren = { "Prot HUD - Abilities", "Prot HUD - Procs", "Prot HUD - Resource Bars" }

local out = {}
for _, d in ipairs(t.c) do if not DROP[d.id] then out[#out + 1] = d end end
for _, d in ipairs(made) do out[#out + 1] = d end
t.c = out

-- The three parts: rename the spec groups, add the Fury Guide HUD.
local PARTS = { ["Fury Warrior HUD"] = "Fury Overview HUD", ["Protection Warrior HUD"] = "Protection Overview HUD" }
for _, d in ipairs(t.c) do
  if PARTS[d.id] then d.id = PARTS[d.id] end
  if PARTS[d.parent] then d.parent = PARTS[d.parent] end
end
assert(guidefile, "give the Fury Guide HUD string as the third argument")
local gf = assert(io.open(guidefile), "cannot open " .. guidefile)
local guide = decode(gf:read("*a"))
gf:close()
assert(guide.d.id == "Fury Guide HUD", "expected the Fury Guide HUD string")
guide.d.parent, guide.d.xOffset, guide.d.yOffset = t.d.id, 0, 0
t.c[#t.c + 1] = guide.d
for _, d in ipairs(guide.c) do t.c[#t.c + 1] = d end
t.d.controlledChildren = { "Fury Guide HUD", "Fury Overview HUD", "Protection Overview HUD" }

-- For now the Fury Overview HUD is off (Load: Never) while the Guide is being tried. Untick
-- Never on its group in /fa to bring it back. Set to false to ship it on.
local FURY_OVERVIEW_NEVER = true
local overview = {}
local function mark(id) overview[id] = true; for _, d in ipairs(t.c) do if d.parent == id then mark(d.id) end end end
mark("Fury Overview HUD")
for _, d in ipairs(t.c) do
  if overview[d.id] then d.load = d.load or {}; d.load.use_never = FURY_OVERVIEW_NEVER or nil end
end
-- Every aura must sit in a group that exists and lists it, and every group must list only real auras.
local ids, uids = { [t.d.id] = t.d }, { [t.d.uid] = true }
for _, d in ipairs(t.c) do assert(not ids[d.id], "duplicate " .. d.id); ids[d.id] = d; assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true end
for _, d in ipairs({ t.d, unpack(t.c) }) do
  for _, c in ipairs(d.controlledChildren or {}) do assert(ids[c] and ids[c].parent == d.id, d.id .. " lists " .. c .. " wrongly") end
  if d ~= t.d then
    local p = assert(ids[d.parent], d.id .. ": parent " .. tostring(d.parent) .. " missing")
    local listed = false
    for _, c in ipairs(p.controlledChildren) do if c == d.id then listed = true end end
    assert(listed, d.id .. " is not listed by " .. d.parent)
  end
end
local s = encode(t)
assert(#decode(s).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, Fury Guide, Fury Overview, Protection Overview, %d auras, %d chars\n"):format(t.d.id, #t.c, #s))
io.write(s)
