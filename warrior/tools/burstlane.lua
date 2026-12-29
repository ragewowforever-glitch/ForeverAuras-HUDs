-- Usage: luajit burstlane.lua <libdir> <fury.txt> > out
-- Turns the Fury proc lane ("Damage Procs (Fury HUD)", an Aura (Modern) display, the only kind that
-- can see buffs in combat) into a BURST banner: while Enrage or Crusader (Holy Strength) is up, a
-- wide strip of that proc's icon with BURST in big outlined orange text over it and the native Proc
-- glow. The other buffs it used to list are left out: Flurry is up nearly all the time, and Death
-- Wish, Recklessness, Blood Fury and Mighty Rage are ones you pressed yourself. Same spot, combat
-- only. The text and glow are Modern settings (label*, glow*) that ForeverAuras turns into elements
-- on import (Display.MigrateAppearance), like the Sunder stack number. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Fury Warrior HUD", "expected the Fury string")
-- The old BURST text (character-sheet numbers, which the client hides in combat, so it never
-- fired) and its debug readout go.
local OLD = { ["Burst alert (Fury HUD)"] = true, ["Burst alert debug (Fury HUD)"] = true }
local kept = {}
for _, x in ipairs(t.c) do if not OLD[x.id] then kept[#kept + 1] = x end end
t.c = kept
for _, g in ipairs({ t.d, unpack(t.c) }) do
  if g.controlledChildren then
    local cc = {}
    for _, id in ipairs(g.controlledChildren) do if not OLD[id] then cc[#cc + 1] = id end end
    g.controlledChildren = cc
  end
end
local d
for _, x in ipairs(t.c) do if x.id == "Damage Procs (Fury HUD)" then d = x end end
assert(d and d.triggers[1].trigger.type == "secretAura", "no Damage Procs Modern display")
local tr = d.triggers[1].trigger
tr.auraRankSpellIDs = { "Enrage", "Holy Strength" }
d.width, d.height, d.zoom, d.keepAspectRatio = 96, 34, 0.3, true
d.load.use_combat = true
local s = d.blizzardAuraDisplay
s.maxIcons, s.duration, s.stacks = 1, false, false
s.glow, s.glowType, s.glowColor, s.useGlowColor = true, "proc", { 1, 0.55, 0.1, 1 }, true
s.label = "BURST"
s.labelSize, s.labelOutline, s.labelColor = 24, "THICKOUTLINE", { 1, 0.6, 0.1, 1 }
s.labelAnchor, s.labelSelfPoint, s.labelX, s.labelY = "CENTER", "CENTER", 0, 0
s.labelShadowColor, s.labelShadowX, s.labelShadowY = { 0, 0, 0, 1 }, 2, -2
s.elements = { "border", "glow", "label" }
-- Elements as ForeverAuras rebuilds them: background, glow (on), label.
d.subRegions = {
  { type = "subbackground" },
  { type = "subglow", glow = true, glowType = "Proc", glowColor = { 1, 0.55, 0.1, 1 }, useGlowColor = true,
    glowScale = 1, glowDuration = 1, glowXOffset = 0, glowYOffset = 0, glowStartAnim = false },
}
d.conditions = {}
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, proc lane is now the BURST banner (Enrage, Holy Strength), %d chars\n"):format(t.d.id, #out))
io.write(out)
