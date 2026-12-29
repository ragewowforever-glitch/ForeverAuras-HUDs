-- Usage: luajit stacktext.lua <libdir> <in.txt> > out
-- Big, centered stack number on the Sunder Armor icons (and the low-stacks cue drawn on top of them).
-- Aura (Modern) displays rebuild their stack text on import from blizzardAuraDisplay settings
-- (Display.MigrateAppearance reads stackSize, stackAnchor, stackSelfPoint, stackX, stackY, stackOutline),
-- so the look is set there. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local SIZE = 24
local t = decode(io.open(infile):read("*a"))
local n = 0
for _, d in ipairs(t.c) do
  if d.id:match("^Sunder Armor %(") or d.id:match("^Sunder Armor low stacks cue") then
    local s = d.blizzardAuraDisplay or {}
    assert(not s.sharedDisplay, d.id .. " uses the new element list; edit its stack text element instead")
    s.stackSize, s.stackAnchor, s.stackSelfPoint, s.stackX, s.stackY, s.stackOutline = SIZE, "CENTER", "CENTER", 0, 0, "OUTLINE"
    d.blizzardAuraDisplay = s
    n = n + 1
    io.stderr:write(("  ~ %s: stack text %dpx, centered\n"):format(d.id, SIZE))
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d Sunder displays, %d chars\n"):format(t.d.id, n, #out))
io.write(out)
