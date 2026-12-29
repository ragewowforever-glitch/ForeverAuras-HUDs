-- Usage: luajit groups.lua <libdir> <spec.txt> > out
-- Sorts every loose aura of a spec HUD into a named group, so whole parts can be switched off in
-- /fa (eye icon) to try playing with less. Groups sit at 0, 0 inside the spec group, so nothing
-- moves on screen. The health and rage bars stay loose here: merge.lua puts them in the shared
-- "Warrior HUD - Resource Bars" group. Safe to re-run; fails if any aura would stay loose.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

-- Group name -> member ids, in display order. %s is the spec tag (Fury HUD / Prot HUD).
local LAYOUT = {
  ["Fury Warrior HUD"] = {
    { "Fury HUD - Guide", { "Fury HUD - Next", "Next: Berserker Stance (Fury HUD)", "Next: Bloodrage (Fury HUD)",
      "Next: Heroic Strike (raid) (Fury HUD)", "Next: Heroic Strike (Fury HUD)", "Next: Cleave (Fury HUD)", "Burst alert (Fury HUD)", "Burst alert debug (Fury HUD)" } },
    { "Fury HUD - Rotation", { "Fury HUD - Ability Lane" } },
    { "Fury HUD - Cooldowns", { "Fury HUD - Cooldown Lane", "Death Wish Enrage glow (Fury HUD)", "Blood Fury Enrage glow (Fury HUD)" } },
    { "Fury HUD - Bloodrage", { "Bloodrage (Fury HUD)", "Bloodrage cue (Fury HUD)" } },
    { "Fury HUD - Sunder", { "Sunder Armor (Fury HUD)", "Sunder Armor missing cue (Fury HUD)", "Sunder Armor low stacks cue (Fury HUD)" } },
    { "Fury HUD - Procs", { "Damage Procs (Fury HUD)" } },
    { "Fury HUD - Stance", { "Current Stance (Fury HUD)" } },
  },
  ["Protection Warrior HUD"] = {
    { "Prot HUD - Rotation", { "Prot HUD - Ability Lane" } },
    { "Prot HUD - Cooldowns", { "Prot HUD - Offensive Lane", "Prot HUD - Defensive Lane",
      "Shield Wall low health cue (Prot HUD)", "Shield Wall boss enrage glow (Prot HUD)" } },
    { "Prot HUD - Shield Block & Bloodrage", { "Shield Block (Prot HUD)", "Shield Block cue (Prot HUD)",
      "Shield Block Revenge cue (Prot HUD)", "Bloodrage (Prot HUD)", "Bloodrage cue (Prot HUD)" } },
    { "Prot HUD - Debuffs", { "Sunder Armor (Prot HUD)", "Sunder Armor missing cue (Prot HUD)", "Sunder Armor low stacks cue (Prot HUD)",
      "Thunder Clap (Prot HUD)", "Thunder Clap missing cue (Prot HUD)", "Thunder Clap AoE cue (Prot HUD)",
      "Demoralizing Shout (Prot HUD)", "Demoralizing Shout missing cue (Prot HUD)" } },
    { "Prot HUD - Procs", { "Damage Procs (Prot HUD)" } },
    { "Prot HUD - Stance", { "Current Stance (Prot HUD)" } },
  },
}
-- "Rotation" wraps the existing ability lane group only so every part has the same kind of name;
-- the lane keeps its own position.
local LOOSE_OK = { ["Fury HUD - Health"] = true, ["Fury HUD - Rage"] = true, ["Prot HUD - Health"] = true, ["Prot HUD - Rage"] = true }

local t = decode(io.open(infile):read("*a"))
local layout = assert(LAYOUT[t.d.id], "unknown spec " .. t.d.id)
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local function groupOf(id)
  if t.d.controlledChildren then for _, c in ipairs(t.d.controlledChildren) do if c == id then return t.d end end end
  for _, d in ipairs(t.c) do
    if d.controlledChildren then for _, c in ipairs(d.controlledChildren) do if c == id then return d end end end
  end
end
local function detach(id)
  local g = groupOf(id)
  if g then for i, c in ipairs(g.controlledChildren) do if c == id then table.remove(g.controlledChildren, i); break end end end
end
local template = assert(byId[layout[1][2][1]] and byId[(t.d.id:match("^Fury") and "Fury" or "Prot") .. " HUD - Ability Lane"], "no group template")

local moved = 0
for _, entry in ipairs(layout) do
  local name, members = entry[1], entry[2]
  local g = byId[name]
  if not g then
    g = copy(template)
    g.id, g.regionType, g.xOffset, g.yOffset, g.controlledChildren, g.conditions = name, "group", 0, 0, {}, {}
    g.parent = t.d.id
    t.c[#t.c + 1] = g; byId[name] = g
    table.insert(t.d.controlledChildren, name)
    io.stderr:write(("  + %s\n"):format(name))
  end
  for _, id in ipairs(members) do
    local d = assert(byId[id], name .. ": missing " .. id)
    if d.parent ~= name then
      detach(id)
      d.parent = name
      table.insert(g.controlledChildren, id)
      moved = moved + 1
    end
  end
end
-- Nothing may stay loose except the bars.
for _, id in ipairs(t.d.controlledChildren) do
  local d = byId[id]
  local isGroup = false
  for _, entry in ipairs(layout) do if entry[1] == id then isGroup = true end end
  assert(isGroup or LOOSE_OK[id], "still loose: " .. id)
  assert(d.parent == t.d.id)
end
for _, d in ipairs(t.c) do
  local g = groupOf(d.id)
  assert(g and g.id == d.parent, d.id .. ": parent and group disagree")
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d groups, %d auras moved, %d chars\n"):format(t.d.id, #layout, moved, #out))
io.write(out)
