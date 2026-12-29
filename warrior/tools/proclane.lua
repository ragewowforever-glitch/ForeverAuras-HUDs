-- Usage: luajit proclane.lua <libdir> <fury.txt> <previous fury.txt> > out
-- Fury proc lane: "Damage Procs (Fury HUD)" (an Aura (Modern) display, the only kind that sees buffs
-- in combat) shows the buffs that come to you: Enrage, Flurry and Crusader (Holy Strength), one icon
-- each, centred. Restores the lane's look from <previous fury.txt> (before the BURST banner) and
-- sets its list. The old BURST text and its debug readout stay removed (they read character-sheet
-- numbers the client hides in combat). Safe to re-run.
local libdir, infile, prevfile = arg[1], arg[2], arg[3]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local ID = "Damage Procs (Fury HUD)"
local t, prev = decode(io.open(infile):read("*a")), decode(io.open(prevfile):read("*a"))
local old
for _, x in ipairs(prev.c) do if x.id == ID then old = x end end
assert(old and old.triggers[1].trigger.type == "secretAura", "previous string has no proc lane")
for i, x in ipairs(t.c) do
  if x.id == ID then
    local d = copy(old)
    d.parent, d.uid = x.parent, x.uid
    d.triggers[1].trigger.auraRankSpellIDs = { "Enrage", "Flurry", "Holy Strength" }
    d.blizzardAuraDisplay.maxIcons = 3
    t.c[i] = d
    io.stderr:write(("ok: %s shows Enrage, Flurry, Holy Strength (%dpx icons, %s)\n"):format(ID, d.width, d.blizzardAuraDisplay.growth))
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.write(out)
