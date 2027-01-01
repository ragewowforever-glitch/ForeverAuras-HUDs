-- Usage: luajit furyvr.lua <libdir> <warrior/import.txt from layout.lua> > out
-- Victory Rush in both Fury parts, as in the Protection Overview (prottune.lua): shown only while
-- usable (after a kill), yellow glow in combat, and Heroic Strike / Cleave step aside meanwhile.
--   Fury Overview: the ability lane's middle slot, where the Heroic Strike / Cleave cue shows.
--   Fury Guide:    the Next row's right slot. The Berserker Stance hint keeps priority there, so
--                  Victory Rush also hides while the hint shows.
-- Built from "Victory Rush (Prot HUD)". Run after layout.lua, before lite.lua. Safe to re-run.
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
local tpl = get("Victory Rush (Prot HUD)")
local usable = tpl.triggers[3]
assert(usable.trigger.event == "Action Usable" and usable.trigger.spellName == "Victory Rush", "unexpected Victory Rush template")

local function hasVR(d)
  for _, tr in ipairs(d.triggers) do if tr.trigger.event == "Action Usable" and tr.trigger.spellName == "Victory Rush" then return true end end
end
-- "... and not <Victory Rush usable>" on an aura's custom trigger logic.
local function stepAside(id)
  local d = get(id)
  if hasVR(d) then return end
  local k = #d.triggers + 1
  d.triggers[k] = copy(usable)
  local body = assert(d.triggers.customTriggerLogic:match("^function%(t%) return (.+) end$"), id .. ": unexpected logic")
  d.triggers.customTriggerLogic = ("function(t) return %s and not t[%d] end"):format(body, k)
end

local function make(id, uid, parent, x, y, size, loadFrom, glowOffset)
  local d = byId[id]
  if not d then
    d = copy(tpl)
    d.id, d.uid, d.parent = id, uid, parent
    t.c[#t.c + 1] = d
    byId[id] = d
    table.insert(get(parent).controlledChildren, id)
  end
  d.xOffset, d.yOffset, d.width, d.height = x, y, size, size
  d.load = copy(get(loadFrom).load)
  d.load.use_combat = nil -- like the other icons: shown out of combat too (faded), glow in combat only
  for _, sr in ipairs(d.subRegions) do if sr.type == "subglow" then sr.glowXOffset, sr.glowYOffset = glowOffset, glowOffset end end
  return d
end

-- Fury Overview: middle of the ability lane (52px icons).
local hsO = get("Heroic Strike cue (Fury HUD)")
make("Victory Rush (Fury HUD)", "FuryVRush01", hsO.parent, hsO.xOffset, hsO.yOffset, hsO.width, hsO.id, -10)
for _, id in ipairs({ "Heroic Strike cue (Fury HUD)", "Heroic Strike cue (raid) (Fury HUD)", "Cleave cue (Fury HUD)" }) do stepAside(id) end

-- Fury Guide: right slot of the Next row (54px), under the stance hint.
local hsG = get("Next: Heroic Strike (Fury Guide)")
local vrG = make("Next: Victory Rush (Fury Guide)", "FGVRush0001", hsG.parent, hsG.xOffset, hsG.yOffset, hsG.width, hsG.id, -10.5)
local stance = get("Next: Berserker Stance (Fury Guide)")
vrG.triggers = { copy(tpl.triggers[1]), copy(tpl.triggers[2]), copy(usable) }
for i = 1, 4 do vrG.triggers[3 + i] = copy(stance.triggers[i]) end
local sLogic = assert(stance.triggers.customTriggerLogic:match("^function%(t%) return t%[1%] and t%[2%] and %(t%[3%] or t%[4%]%) end$"), "stance hint logic changed")
vrG.triggers.disjunctive, vrG.triggers.activeTriggerMode = "custom", tpl.triggers.activeTriggerMode
vrG.triggers.customTriggerLogic = "function(t) return t[3] and not (t[4] and t[5] and (t[6] or t[7])) end"
for _, id in ipairs({ "Next: Heroic Strike (Fury Guide)", "Next: Heroic Strike (raid) (Fury Guide)", "Next: Cleave (Fury Guide)" }) do stepAside(id) end

local s = encode(t)
assert(#decode(s).c == #t.c, "round trip failed")
io.stderr:write(("ok: Victory Rush in the Fury Overview (x %d) and Fury Guide (x %d), %d auras, %d chars\n"):format(hsO.xOffset, hsG.xOffset, #t.c, #s))
io.write(s)
