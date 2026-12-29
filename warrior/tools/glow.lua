-- Usage: luajit glow.lua <libdir> <in.txt> fury|prot > out
-- Glows the highest-priority usable ability in the ability lane (simulated priority order, lane abilities only).
local libdir, infile, spec = arg[1], arg[2], arg[3]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local PRIORITY = {
  fury = { "Whirlwind", "Execute", "Bloodthirst", "Reckless Swings", "Berserker Rage" },
  prot = { "Revenge", "Shield Slam" },
}
local NEEDS_TARGET = { Execute = true, Bloodthirst = true, Revenge = true, ["Shield Slam"] = true }
local function usable(spell)
  return { trigger = {
    type = "spell", event = "Action Usable", unit = "player", spellName = spell, use_exact_spellName = false,
    use_targetRequired = NEEDS_TARGET[spell] or nil, names = {}, debuffType = "HELPFUL",
    subeventPrefix = "SPELL", subeventSuffix = "_CAST_START",
  }, untrigger = {} }
end

local t = decode(io.open(infile):read("*a"))
local byName = {}
for _, d in ipairs(t.c) do
  if d.parent and d.parent:match("Ability Lane$") then byName[d.id:match("^(.-) %(") ] = d end
end
for rank, spell in ipairs(PRIORITY[spec]) do
  local d = assert(byName[spell], spell)
  for _, s in ipairs(d.subRegions) do assert(s.type ~= "subglow", "already has a glow: " .. d.id) end
  d.subRegions[#d.subRegions + 1] = {
    type = "subglow", glow = false, useGlowColor = false, glowColor = { 1, 1, 1, 1 }, glowType = "buttonOverlay",
    glowLines = 8, glowFrequency = 0.25, glowDuration = 1, glowLength = 10, glowThickness = 1, glowScale = 1,
    glowBorder = false, glowXOffset = 0, glowYOffset = 0,
  }
  local glowIndex = #d.subRegions
  local checks = {}
  -- Own readiness: Execute's trigger 1 already is "Execute usable"; the rest get one.
  if d.triggers[1].trigger.event == "Action Usable" then
    checks[#checks + 1] = { trigger = 1, variable = "show", value = 1 }
  else
    d.triggers[#d.triggers + 1] = usable(spell)
    checks[#checks + 1] = { trigger = #d.triggers, variable = "show", value = 1 }
  end
  -- Nothing higher in the lane is usable.
  for higher = 1, rank - 1 do
    d.triggers[#d.triggers + 1] = usable(PRIORITY[spec][higher])
    checks[#checks + 1] = { trigger = #d.triggers, variable = "show", value = 0 }
  end
  local check = #checks == 1 and checks[1] or { variable = "AND", checks = checks }
  d.conditions[#d.conditions + 1] = { check = check, changes = { { property = "sub." .. glowIndex .. ".glow", value = true } } }
  io.stderr:write(("%d. %s: glows when usable%s (%d triggers)\n"):format(rank, d.id,
    rank > 1 and (" and none of: " .. table.concat(PRIORITY[spec], ", ", 1, rank - 1)) or "", #d.triggers))
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.write(out)
