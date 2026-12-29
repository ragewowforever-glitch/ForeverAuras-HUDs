-- Usage: luajit modernglow.lua <libdir> <in.txt> > out
-- Makes condition-driven glows on Aura (Modern) displays survive import. Run on each spec string after
-- cues.lua (and prot.lua). Safe to re-run.
--
-- Why: on import ForeverAuras rebuilds an Aura (Modern) display's elements from its
-- blizzardAuraDisplay settings (Display.MigrateAppearance) and throws away the saved subRegions. A glow
-- element added by hand disappears, so a condition on "sub.N.glow" points at nothing and the editor shows
-- "Incompatible condition". The rebuilt list is: background, then one element per entry of
-- blizzardAuraDisplay.elements ("glow" -> a Glow, "stack" -> the stack text; "border" adds nothing).
-- So this script lists the elements explicitly, glow off, and points every glow condition at element 2.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local GLOW = { type = "subglow", glow = false, useGlowColor = false, glowColor = { 1, 0.82, 0, 1 }, glowType = "buttonOverlay",
  glowScale = 1, glowDuration = 1, glowXOffset = 0, glowYOffset = 0 }
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
local fixed = 0
for _, d in ipairs(t.c) do
  local tr = d.triggers and d.triggers[1] and d.triggers[1].trigger
  local glowConditions = {}
  for _, c in ipairs(d.conditions or {}) do
    for _, ch in ipairs(c.changes or {}) do
      if (ch.property or ""):match("^sub%.%d+%.glow$") then glowConditions[#glowConditions + 1] = ch end
    end
  end
  if tr and tr.type == "secretAura" and glowConditions[1] then
    local s = d.blizzardAuraDisplay or {}
    assert(not s.sharedDisplay, d.id .. " already uses the new element list; edit its subRegions instead")
    assert(not s.glow, d.id .. " has an always-on glow and a glow condition")
    s.elements = { "border", "glow" }
    if s.stacks ~= false then s.elements[3] = "stack" end
    s.glow, s.useGlowColor, s.glowType = false, false, "pulse"
    d.blizzardAuraDisplay = s
    -- What the import will rebuild (the stack text is filled in by the addon).
    d.subRegions = { { type = "subbackground" }, copy(GLOW) }
    for _, ch in ipairs(glowConditions) do ch.property = "sub.2.glow" end
    fixed = fixed + 1
    io.stderr:write(("  ~ %s: elements %s, glow -> sub.2\n"):format(d.id, table.concat(s.elements, ", ")))
  end
end

local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d Modern glow displays fixed, %d chars\n"):format(t.d.id, fixed, #out))
io.write(out)
