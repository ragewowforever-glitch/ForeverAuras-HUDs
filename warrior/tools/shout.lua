-- Usage: luajit shout.lua <libdir> <warrior/import.txt from furyvr.lua> > out
-- Battle Shout reminder in the Fury Guide, Fury Overview and Protection Overview: an icon with a red X
-- at the right end of the debuff row, shown only while the buff is missing on you (any warrior's
-- counts). In combat a second display under it adds full colour and a glow; the X stays on top.
-- Fury Guide 2 has the same pair (guide2.lua).
-- Built from "Thunder Clap missing (Prot HUD)" and "Sunder Armor missing cue (Fury Guide)". Run after furyvr.lua, before guide2.lua. Safe to re-run.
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

local cueTpl = get("Sunder Armor missing cue (Fury Guide)")
assert(cueTpl.triggers[1].trigger.secretShowOn == "showOnMissing" and cueTpl.blizzardAuraDisplay.glow, "unexpected Sunder cue template")

local SIZE, GAP = 34, 4
for _, s in ipairs({
  { "Fury Guide", "Sunder Armor (Fury Guide)", "FGBShoutMs1", "FGBShoutCu1" },
  { "Fury HUD", "Sunder Armor (Fury HUD)", "FuryBShout1", "FuryBShoutC" },
  { "Prot HUD", "Demoralizing Shout missing (Prot HUD)", "PrBShoutMs1", "PrBShoutCu1" },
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

  local cueId = ("Battle Shout missing cue (%s)"):format(s[1])
  local c = byId[cueId]
  if not c then
    c = copy(cueTpl)
    c.id, c.uid, c.parent = cueId, s[4], last.parent
    t.c[#t.c + 1] = c
    byId[cueId] = c
    local list = get(last.parent).controlledChildren
    for i, k in ipairs(list) do if k == id then table.insert(list, i, cueId) break end end -- under the X
  end
  c.load = copy(last.load); c.load.use_combat = true
  c.triggers[1].trigger = copy(tr)
  c.xOffset, c.yOffset, c.width, c.height = d.xOffset, d.yOffset, SIZE, SIZE
end

local uids = {}
for _, d in ipairs(t.c) do if d.uid then assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true end end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: Battle Shout reminder in 3 HUDs, %d auras, %d chars\n"):format(#t.c, #out))
io.write(out)
