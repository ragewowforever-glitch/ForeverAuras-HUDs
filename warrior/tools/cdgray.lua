-- Usage: luajit cdgray.lua <libdir> <in.txt> > out
-- Icons on cooldown also turn grayscale: every 30% "On Cooldown" fade on a Cooldown Progress trigger
-- gets desaturate = true next to its alpha. Opacities are unchanged. The extra "expirationTime > 0"
-- fade (off-GCD spells) must stay alpha-only: ForeverAuras evaluates a remaining-time condition in
-- combat only when it changes alpha or colour, and warns ("conditions on cooldown times cannot be
-- evaluated") otherwise. So desaturate is removed from those. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local VARS = { onCooldown = true }
local t = decode(io.open(infile):read("*a"))
local n = 0
for _, d in ipairs(t.c) do
  for _, c in ipairs(d.conditions or {}) do
    local tr = c.check and c.check.trigger and d.triggers[c.check.trigger]
    if c.check and c.check.variable == "expirationTime" then
      local kept = {}
      for _, ch in ipairs(c.changes or {}) do
        if ch.property == "desaturate" then n = n + 1; io.stderr:write(("  - %s: no grayscale on the remaining-time fade\n"):format(d.id)) else kept[#kept + 1] = ch end
      end
      c.changes = kept
    end
    if tr and VARS[c.check.variable] and (tr.trigger.event or ""):match("^Cooldown Progress") then
      local fade, gray = false, false
      for _, ch in ipairs(c.changes or {}) do
        if ch.property == "alpha" and ch.value == 0.3 then fade = true end
        if ch.property == "desaturate" then gray = true end
      end
      if fade and not gray then
        c.changes[#c.changes + 1] = { property = "desaturate", value = true }
        n = n + 1
        io.stderr:write(("  ~ %s: grayscale while %s\n"):format(d.id, c.check.variable))
      end
    end
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d conditions changed, %d chars\n"):format(t.d.id, n, #out))
io.write(out)
