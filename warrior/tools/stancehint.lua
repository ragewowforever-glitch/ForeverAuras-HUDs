-- Usage: luajit stancehint.lua <libdir> <fury.txt> > out
-- Fury stance hint beside the Next icon: a Berserker Stance icon while you're in combat, not in
-- Berserker Stance, and Whirlwind or Berserker Rage (Berserker-only presses) is off cooldown.
-- The client reports a wrong-stance spell as "not usable", so the Next icon skips it and shows the
-- next press instead; this icon says what you're missing.
-- The same side slot then shows, in order: Bloodrage (a copy of the Bloodrage cue: ready and rage
-- below 90; off the GCD, so it goes here, not in Next), then the Heroic Strike / Cleave queue
-- reminder (copies of the lane cues, same rage, raid and enemy-count rules). Each hides while
-- anything above it shows.
-- Run after glowstyle.lua (the cue icons and colours come from it). Rebuilt on every run;
-- groups.lua puts them in "Fury HUD - Guide".
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local ID, ROOT = "Next: Berserker Stance (Fury HUD)", "Fury Warrior HUD"
local CUES = { ["Heroic Strike cue (raid) (Fury HUD)"] = "Next: Heroic Strike (raid) (Fury HUD)",
  ["Heroic Strike cue (Fury HUD)"] = "Next: Heroic Strike (Fury HUD)", ["Cleave cue (Fury HUD)"] = "Next: Cleave (Fury HUD)" }
local BLOODRAGE_ID = "Next: Bloodrage (Fury HUD)"
local OURS = { [ID] = true, [BLOODRAGE_ID] = true }
for _, id in pairs(CUES) do OURS[id] = true end
local SIZE, GAP = 64, 16
local t = decode(io.open(infile):read("*a"))
assert(t.d.id == ROOT, "expected the Fury string")
local kept = {}
for _, d in ipairs(t.c) do if not OURS[d.id] then kept[#kept + 1] = d end end
t.c = kept
for _, g in ipairs({ t.d, unpack(t.c) }) do
  if g.controlledChildren then
    local cc = {}
    for _, id in ipairs(g.controlledChildren) do if not OURS[id] then cc[#cc + 1] = id end end
    g.controlledChildren = cc
  end
end
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local ww, br, nextWW = assert(byId["Whirlwind (Fury HUD)"]), assert(byId["Berserker Rage (Fury HUD)"]), assert(byId["Next: Whirlwind (Fury HUD)"])

local wrongStance, combat, wwCd, brCd
for _, tr in ipairs(ww.triggers) do
  local x = tr.trigger
  if x.type == "custom" and (x.custom or ""):match("wrong stance") and (x.custom or ""):match("%[19%] = true }") then wrongStance = copy(tr) end
  if x.event == "Conditions" and x.use_incombat then combat = copy(tr) end
  if x.event == "Cooldown Progress (Spell)" and x.spellName == "Whirlwind" then wwCd = copy(tr) end
end
for _, tr in ipairs(br.triggers) do
  if tr.trigger.event == "Cooldown Progress (Spell)" and tr.trigger.spellName == "Berserker Rage" then brCd = copy(tr) end
end
assert(wrongStance and combat and wwCd and brCd, "templates missing")
-- "Off cooldown" as the trigger itself: only the public ready/not-ready status, which works in combat.
for _, tr in ipairs({ wwCd, brCd }) do tr.trigger.genericShowOn, tr.trigger.use_genericShowOn = "showOnReady", true end
-- Trigger 5 only supplies the Berserker Stance icon (always active).
local icon = copy(wwCd)
icon.trigger.spellName, icon.trigger.realSpellName, icon.trigger.genericShowOn = "Berserker Stance", "Berserker Stance", "showAlways"

local d = copy(nextWW)
d.id, d.parent = ID, ROOT
d.triggers = { wrongStance, combat, wwCd, brCd, icon }
d.triggers.disjunctive, d.triggers.activeTriggerMode = "custom", 5
d.triggers.customTriggerLogic = "function(t) return t[1] and t[2] and (t[3] or t[4]) end"
d.iconSource = 5
d.width, d.height = SIZE, SIZE
d.xOffset = nextWW.xOffset + nextWW.width / 2 + GAP + SIZE / 2
d.yOffset = nextWW.yOffset
d.conditions = {}
t.c[#t.c + 1] = d
table.insert(t.d.controlledChildren, ID)

-- Bloodrage in the same slot: the cue's own rules, not while the stance hint shows.
local hint = { copy(wrongStance), copy(wwCd), copy(brCd) }
local brCue = assert(byId["Bloodrage cue (Fury HUD)"], "missing Bloodrage cue")
local brBody = assert(brCue.triggers.customTriggerLogic:match("^function%(t%) return (.+) end$"), "Bloodrage cue: unexpected logic")
local brOwn = {}
for i, tr in ipairs(brCue.triggers) do brOwn[i] = copy(tr) end
local b = copy(brCue)
b.id, b.parent = BLOODRAGE_ID, ROOT
local n0 = #b.triggers
for i, tr in ipairs(hint) do b.triggers[n0 + i] = copy(tr) end
b.triggers.customTriggerLogic = ("function(t) return %s and not (t[%d] and (t[%d] or t[%d])) end"):format(brBody, n0 + 1, n0 + 2, n0 + 3)
b.width, b.height, b.xOffset, b.yOffset = SIZE, SIZE, d.xOffset, d.yOffset
b.anchorFrameType, b.anchorPoint, b.selfPoint, b.anchorFrameFrame = nextWW.anchorFrameType, nextWW.anchorPoint, nextWW.selfPoint, nextWW.anchorFrameFrame
b.load = copy(nextWW.load) -- combat only, like the Next icons
t.c[#t.c + 1] = b
table.insert(t.d.controlledChildren, BLOODRAGE_ID)
io.stderr:write(("  + %s (%s)\n"):format(BLOODRAGE_ID, b.triggers.customTriggerLogic))

-- Queue reminders in the same slot: the lane cue's own rules, and not while the stance hint or
-- Bloodrage shows.
for cueId, newId in pairs(CUES) do
  local cue = assert(byId[cueId], "missing " .. cueId)
  local q = copy(cue)
  q.id, q.parent = newId, ROOT
  local body = assert(q.triggers.customTriggerLogic:match("^function%(t%) return (.+) end$"), cueId .. ": unexpected logic")
  local n = #q.triggers
  for i, tr in ipairs(hint) do q.triggers[n + i] = copy(tr) end
  -- Bloodrage's own triggers, renumbered into this aura.
  local brLogic = brBody:gsub("t%[(%d+)%]", function(k) return ("t[%d]"):format(n + 3 + tonumber(k)) end)
  for i, tr in ipairs(brOwn) do q.triggers[n + 3 + i] = copy(tr) end
  q.triggers.customTriggerLogic = ("function(t) return %s and not (t[%d] and (t[%d] or t[%d])) and not (%s) end"):format(body, n + 1, n + 2, n + 3, brLogic)
  q.width, q.height, q.xOffset, q.yOffset = SIZE, SIZE, d.xOffset, d.yOffset
  q.anchorFrameType, q.anchorPoint, q.selfPoint, q.anchorFrameFrame = nextWW.anchorFrameType, nextWW.anchorPoint, nextWW.selfPoint, nextWW.anchorFrameFrame
  t.c[#t.c + 1] = q
  table.insert(t.d.controlledChildren, newId)
  io.stderr:write(("  + %s (%s)\n"):format(newId, q.triggers.customTriggerLogic))
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %s at x %d y %d, %d chars\n"):format(t.d.id, ID, d.xOffset, d.yOffset, #out))
io.write(out)
