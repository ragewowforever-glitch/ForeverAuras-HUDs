-- Usage: luajit shout.lua <libdir> <warrior/import.txt from furyvr.lua> > out
-- Battle Shout reminder in the Fury Guide, Fury Overview and Protection Overview: an icon with a red X
-- at the right end of the debuff row, shown only while the buff is missing on you (any warrior's
-- counts). Fury Guide 2 has the same one (guide2.lua).
-- Built from "Thunder Clap missing (Prot HUD)". Run after furyvr.lua, before guide2.lua. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
local byId = { [t.d.id] = t.d }
for _, d in ipairs(t.c) do byId[d.id] = d end
local function get(id) return assert(byId[id], "missing " .. id) end
local tpl = get("Thunder Clap missing (Prot HUD)")
assert(tpl.triggers[1].trigger.secretShowOn == "showOnMissing", "unexpected Thunder Clap template")

local SIZE, GAP = 34, 4
for _, s in ipairs({
  { "Fury Guide", "Sunder Armor (Fury Guide)", "FGBShoutMs1" },
  { "Fury HUD", "Sunder Armor (Fury HUD)", "FuryBShout1" },
  { "Prot HUD", "Demoralizing Shout missing (Prot HUD)", "PrBShoutMs1" },
}) do
  local id, last = ("Battle Shout missing (%s)"):format(s[1]), get(s[2])
  local d = byId[id]
  if not d then
    d = copy(tpl)
    d.id, d.uid, d.parent = id, s[3], last.parent
    t.c[#t.c + 1] = d
    byId[id] = d
    table.insert(get(last.parent).controlledChildren, id)
  end
  d.load = copy(last.load)
  local tr = d.triggers[1].trigger
  tr.unit, tr.debuffType, tr.auraRankSpellIDs = "player", "HELPFUL", { "Battle Shout" }
  d.xOffset, d.yOffset = last.xOffset + last.width / 2 + GAP + SIZE / 2, last.yOffset
  d.width, d.height = SIZE, SIZE
end

local uids = {}
for _, d in ipairs(t.c) do if d.uid then assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true end end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: Battle Shout reminder in 3 HUDs, %d auras, %d chars\n"):format(#t.c, #out))
io.write(out)
