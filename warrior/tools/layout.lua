-- Usage: luajit layout.lua <libdir> <merged warrior/import.txt> > out
-- Regroups the combined Warrior HUD (after merge.lua, before lite.lua) into two halves:
--   Warrior HUD - Guide      (stays where it was)
--     Fury HUD - Guide:  Fury HUD - Next Steps, Fury HUD - Procs & Burst
--     Prot HUD - Guide:  Prot HUD - Procs
--   Warrior HUD - Overview   (20px lower than before, to set it apart from the Guide)
--     Warrior HUD - Abilities
--       Fury HUD - Abilities / Prot HUD - Abilities: Ability Lane, Cooldowns, Self Lane (left: buffs on
--       you, Bloodrage / Shield Block), Debuff Lane (right: on the target, Sunder / Thunder Clap /
--       Demoralizing Shout), Stance
--     Warrior HUD - Resource Bars: Health, Rage
-- The spec groups (Fury Warrior HUD, Protection Warrior HUD) and the Rotation wrappers go; every
-- aura keeps its own spec load. Fails if anything would be left out.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local OVERVIEW_DROP = -20
local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Warrior HUD", "expected the combined Warrior HUD")
assert(not t.d.controlledChildren[1]:match("Guide$") and not t.d.controlledChildren[2]:match("Overview$"), "already regrouped")
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local template = assert(byId["Fury HUD - Sunder"], "no group template")

local RENAME = {
  ["Fury HUD - Guide"] = "Fury HUD - Next Steps", ["Fury HUD - Procs"] = "Fury HUD - Procs & Burst",
  ["Fury HUD - Bloodrage"] = "Fury HUD - Self Lane", ["Fury HUD - Sunder"] = "Fury HUD - Debuff Lane",
  ["Prot HUD - Shield Block & Bloodrage"] = "Prot HUD - Self Lane", ["Prot HUD - Debuffs"] = "Prot HUD - Debuff Lane",
}
local DROP = { ["Fury Warrior HUD"] = true, ["Protection Warrior HUD"] = true, ["Fury HUD - Rotation"] = true, ["Prot HUD - Rotation"] = true }
for old, new in pairs(RENAME) do
  local d = assert(byId[old], "missing " .. old)
  for _, c in ipairs(d.controlledChildren) do byId[c].parent = new end
  d.id, byId[old], byId[new] = new, nil, d
end

-- parent id -> ordered children; groups made here are added to byId.
local TREE = {
  { "Warrior HUD - Guide", "Warrior HUD", { "Fury HUD - Guide", "Prot HUD - Guide" } },
  { "Fury HUD - Guide", "Warrior HUD - Guide", { "Fury HUD - Next Steps", "Fury HUD - Procs & Burst" } },
  { "Prot HUD - Guide", "Warrior HUD - Guide", { "Prot HUD - Procs" } },
  { "Warrior HUD - Overview", "Warrior HUD", { "Warrior HUD - Abilities", "Warrior HUD - Resource Bars" }, OVERVIEW_DROP },
  { "Warrior HUD - Abilities", "Warrior HUD - Overview", { "Fury HUD - Abilities", "Prot HUD - Abilities" } },
  { "Fury HUD - Abilities", "Warrior HUD - Abilities", { "Fury HUD - Ability Lane", "Fury HUD - Cooldowns",
    "Fury HUD - Self Lane", "Fury HUD - Debuff Lane", "Fury HUD - Stance" } },
  { "Prot HUD - Abilities", "Warrior HUD - Abilities", { "Prot HUD - Ability Lane", "Prot HUD - Cooldowns",
    "Prot HUD - Self Lane", "Prot HUD - Debuff Lane", "Prot HUD - Stance" } },
}
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local out = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local n = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; out[i] = ALPHABET:sub(n + 1, n + 1) end
  return table.concat(out)
end
local made = {}
for _, e in ipairs(TREE) do
  local id = e[1]
  if not byId[id] then
    local g = copy(template)
    g.id, g.uid, g.conditions = id, "HUD" .. stableUid(id):sub(1, 8), {}
    g.actions = { init = {}, start = {}, finish = {} }
    byId[id] = g
    made[#made + 1] = g
  end
end
for _, e in ipairs(TREE) do
  local id, parent, kids, y = e[1], e[2], e[3], e[4]
  local g = byId[id]
  if false then
    g = copy(template)
    g.id, g.uid, g.conditions = id, "HUD" .. stableUid(id):sub(1, 8), {}
    g.actions = { init = {}, start = {}, finish = {} }
    byId[id] = g
    made[#made + 1] = g
  end
  g.parent, g.xOffset, g.yOffset, g.controlledChildren = parent, 0, y or 0, {}
  for _, k in ipairs(kids) do
    local c = assert(byId[k], id .. ": missing child " .. k)
    c.parent = id
    g.controlledChildren[#g.controlledChildren + 1] = k
  end
end
t.d.controlledChildren = { "Warrior HUD - Guide", "Warrior HUD - Overview" }

local out = {}
for _, d in ipairs(t.c) do if not DROP[d.id] then out[#out + 1] = d end end
for _, g in ipairs(made) do out[#out + 1] = g end
t.c = out
-- Every aura must sit in a group that exists and lists it.
local ids, uids = { [t.d.id] = t.d }, { [t.d.uid] = true }
for _, d in ipairs(t.c) do assert(not ids[d.id], "duplicate " .. d.id); ids[d.id] = d; assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true end
for _, d in ipairs(t.c) do
  local p = assert(ids[d.parent], d.id .. ": parent " .. tostring(d.parent) .. " missing")
  local listed = false
  for _, c in ipairs(p.controlledChildren) do if c == d.id then listed = true end end
  assert(listed, d.id .. " is not listed by " .. d.parent)
end
local s = encode(t)
assert(#decode(s).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s regrouped, %d auras (%d groups made, Overview %dpx), %d chars\n"):format(t.d.id, #t.c, #made, OVERVIEW_DROP, #s))
io.write(s)
