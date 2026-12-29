-- Usage: luajit hud.lua <libdir> <in.txt> [dump|recolor] > out
local libdir, infile, mode = arg[1], arg[2], arg[3] or "dump"
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LibDeflate, LibSerialize = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s)
  local ok, t = LibSerialize:Deserialize(LibDeflate:DecompressDeflate(LibDeflate:DecodeForPrint(s:match("^!WA:2!(.+)$"))))
  assert(ok, "decode failed"); return t
end
local function encode(t)
  return "!WA:2!" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(LibSerialize:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 }))
end
local t = decode(io.open(infile):read("*a"):gsub("%s+$", ""))
local function c4(c) return c and ("{%.2f, %.2f, %.2f, %.2f}"):format(c[1], c[2], c[3], c[4] or 1) or "nil" end
-- Pure bright green health and pure bright red rage on the flat "Clean" texture.
local BRIGHT = { Health = { 0, 1, 0, 1 }, Rage = { 1, 0, 0, 1 } }
local TEXTURE = { Health = "Clean", Rage = "Clean" }
for _, d in ipairs(t.c) do
  if d.triggers and d.triggers[1] and d.triggers[1].trigger.type == "secretAura" then
    -- Modern aura list: no duration text, keep stack count and swipe.
    if mode == "recolor" then d.blizzardAuraDisplay = d.blizzardAuraDisplay or {}; d.blizzardAuraDisplay.duration = false end
    io.stderr:write(("%s: duration text %s, stacks %s\n"):format(d.id, tostring(d.blizzardAuraDisplay and d.blizzardAuraDisplay.duration), tostring(d.blizzardAuraDisplay and d.blizzardAuraDisplay.stacks)))
  end
  if d.regionType == "aurabar" then
    local kind = d.id:match("Health") and "Health" or d.id:match("Rage") and "Rage"
    if mode == "recolor" and kind then d.barColor = BRIGHT[kind]; d.texture = TEXTURE[kind]; d.textureSource = "LSM" end
    io.stderr:write(("%s: bar %s, background %s, texture %s\n"):format(d.id, c4(d.barColor), c4(d.backgroundColor), tostring(d.texture)))
  end
end
if mode == "recolor" then
  local out = encode(t)
  local back = decode(out)
  assert(back.d.id == t.d.id and #back.c == #t.c, "round trip failed")
  io.stderr:write(("ok: %s, %d children, %d chars\n"):format(t.d.id, #back.c, #out))
  io.write(out)
end
