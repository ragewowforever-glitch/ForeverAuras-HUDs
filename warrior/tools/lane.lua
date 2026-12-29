-- Usage: luajit lane.lua <libdir> <in.txt> <size> > out
-- Resizes the ability lane icons and keeps 4px gaps and a 15px gap above the health bar.
local libdir, infile, size = arg[1], arg[2], tonumber(arg[3])
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local t = decode(io.open(infile):read("*a"))
local lane, hp
for _, d in ipairs(t.c) do
  if d.id:match("Ability Lane$") then lane = d end
  if d.id:match("Health$") then hp = d end
end
assert(lane and hp)
for _, d in ipairs(t.c) do
  if d.parent == lane.id then
    local old = d.width
    local slot = d.xOffset / (old + 4)
    d.width, d.height = size, size
    d.xOffset = slot * (size + 4)
    io.stderr:write(("%s: %d -> %d px, x %d\n"):format(d.id, old, size, d.xOffset))
  end
end
lane.yOffset = hp.yOffset + hp.height / 2 + 15 + size / 2
io.stderr:write(("%s: y %d\n"):format(lane.id, lane.yOffset))
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.write(out)
