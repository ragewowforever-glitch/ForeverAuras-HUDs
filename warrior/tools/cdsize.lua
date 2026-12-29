-- Usage: luajit cdsize.lua <libdir> <in.txt> <size> > out
-- Sets the cooldown lane icon size (Fury cooldown lane, Protection offensive and defensive lanes)
-- and keeps everything around them in step: the overlay glows are anchored to their icons
-- (anchor to "WeakAuras:<id>"), the plain offensive lane is respaced, the defensive lane sits one
-- row lower, and the stance icon matches their size and stays centered on the lanes. Safe to re-run with any size.
local libdir, infile, size = arg[1], arg[2], tonumber(arg[3])
assert(size, "usage: cdsize.lua <libdir> <in.txt> <size>")
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local GAP = 4
local FIRST = -53 -- center of the first cooldown lane, under the bars
local t = decode(io.open(infile):read("*a"))
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local LANES = { ["Fury HUD - Cooldown Lane"] = true, ["Prot HUD - Offensive Lane"] = true, ["Prot HUD - Defensive Lane"] = true }
-- Overlays drawn on top of a cooldown icon: name -> the icon they cover.
local OVERLAYS = {
  ["Death Wish Enrage glow (Fury HUD)"] = "Death Wish (Fury HUD)",
  ["Blood Fury Enrage glow (Fury HUD)"] = "Blood Fury (Fury HUD)",
  ["Shield Wall low health cue (Prot HUD)"] = "Shield Wall (Prot HUD)",
  ["Shield Wall boss enrage glow (Prot HUD)"] = "Shield Wall (Prot HUD)",
}
local n = 0
for _, d in ipairs(t.c) do
  if LANES[d.parent] then
    d.width, d.height = size, size; n = n + 1
    if d.parent == "Prot HUD - Offensive Lane" then
      -- Plain group: icons sit at fixed slots -1, 0, 1 (left to right).
      local slot = d.xOffset == 0 and 0 or (d.xOffset < 0 and -1 or 1)
      d.xOffset = slot * (size + GAP)
    end
  end
  local target = OVERLAYS[d.id]
  if target then
    assert(byId[target], d.id .. ": missing " .. target)
    d.width, d.height = size, size
    d.anchorFrameType, d.anchorFrameFrame, d.anchorPoint, d.selfPoint = "SELECTFRAME", "WeakAuras:" .. target, "CENTER", "CENTER"
    d.xOffset, d.yOffset = 0, 0
    n = n + 1
  end
end
local def = byId["Prot HUD - Defensive Lane"]
if def then def.yOffset = FIRST - (size + GAP) end
for _, d in ipairs(t.c) do
  if d.id:match("^Current Stance") then
    d.yOffset = def and FIRST - (size + GAP) / 2 or FIRST
    d.width, d.height = size, size -- same size as the cooldown icons
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d icons at %dpx%s, %d chars\n"):format(t.d.id, n, size, def and (", defensive lane y " .. def.yOffset) or "", #out))
io.write(out)
