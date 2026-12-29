-- Usage: luajit swap.lua <libdir> <in.txt> "<aura id A>" "<aura id B>" > out
-- Swaps the positions of two auras (x and y offsets), e.g. two ability lane slots.
local libdir, infile, a, b = arg[1], arg[2], arg[3], arg[4]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local t = decode(io.open(infile):read("*a"))
local A, B
for _, d in ipairs(t.c) do if d.id == a then A = d elseif d.id == b then B = d end end
assert(A and B, "aura not found")
assert(A.parent == B.parent, "auras are in different groups")
A.xOffset, B.xOffset = B.xOffset, A.xOffset
A.yOffset, B.yOffset = B.yOffset, A.yOffset
io.stderr:write(("%s -> x %d\n%s -> x %d\n"):format(A.id, A.xOffset, B.id, B.xOffset))
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.write(out)
