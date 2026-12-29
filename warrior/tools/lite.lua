-- Usage: luajit lite.lua <libdir> <warrior/import.txt> > lite/import.txt
-- "Warrior HUD Lite": the combined HUD without any glows. Drops the cue and glow overlay auras,
-- removes glow changes from conditions, and turns off every glow subregion. Everything is
-- renamed (Fury HUD -> Fury Lite, Prot HUD -> Prot Lite, Warrior HUD -> Warrior HUD Lite) with
-- fresh uids, so it can sit next to the full HUD without clashing.
-- The one cue it keeps is the filler cue: a split Heroic Strike / Cleave icon in the middle slot
-- when you have the rage, nothing is queued and Execute isn't usable (made from the full HUD's
-- Heroic Strike cues, keeping their rage thresholds, without the enemy count).
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Warrior HUD", "expected the combined Warrior HUD")
-- Lite loads every part (the full HUD may ship with a part on Load: Never).
for _, d in ipairs(t.c) do if d.load then d.load.use_never = nil end end
local function isGlowAura(id)
  return id:match(" cue %(") or id:match(" cue$") or id:match(" glow %(")
    or id:match("^Next: ") or id:match(" %- Next$") -- the next-press icon
    or id:match("^Burst") -- the BURST text and its setup
    or id:match(" %- Next Steps$") -- their group (the Guide groups stay: they hold the proc lanes)
    or id:find("Fury Guide", 1, true) -- the whole Fury Guide HUD (a guide, so no part of Lite)
end

local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

-- The split Heroic Strike / Cleave art comes from the full HUD's queue cues (tools/glowstyle.lua).

local fillers = {}
for _, src in ipairs(t.c) do
  if src.id:match("^Heroic Strike cue") then
    local d = copy(src)
    d.id = src.id:gsub("^Heroic Strike cue", "Filler Heroic Strike / Cleave")
    local hs, swapped
    for _, tr in ipairs(d.triggers) do
      if tr.trigger.event == "Queued Action" and tr.trigger.spellName == "Heroic Strike" then hs = tr end
    end
    assert(hs, d.id .. ": no Heroic Strike queued trigger")
    for i, tr in ipairs(d.triggers) do
      if tr.trigger.type == "custom" and (tr.trigger.custom or ""):match("2%+ enemies") then
        d.triggers[i] = copy(hs); d.triggers[i].trigger.spellName = "Cleave"; swapped = true
      end
    end
    assert(swapped, d.id .. ": no enemy-count trigger to replace")
    local subs = {}
    for _, sr in ipairs(d.subRegions or {}) do if sr.type ~= "subglow" then subs[#subs + 1] = sr end end
    d.subRegions = subs
    assert(d.actions and d.actions.init and (d.actions.init.custom or ""):find("Filler", 1, true) and d.actions.start and d.actions.start.custom,
      d.id .. ": the full HUD's cue has no split icon code; run glowstyle.lua first")
    -- The full HUD keeps the split icon code switched off; the Lite filler uses it.
    d.actions.init.do_custom, d.actions.start.do_custom = true, true
    fillers[#fillers + 1] = d
  end
end
assert(#fillers == 3, "expected Fury, Fury raid and Protection Heroic Strike cues")

-- Modern displays draw their own glow (blizzardAuraDisplay.glow): off in Lite too.
for _, d in ipairs(t.c) do
  if d.blizzardAuraDisplay and d.blizzardAuraDisplay.glow then
    d.blizzardAuraDisplay.glow = false
    for _, sr in ipairs(d.subRegions or {}) do if sr.type == "subglow" then sr.glow = false end end
  end
end
local dropped, kept = {}, {}
for _, d in ipairs(t.c) do
  if isGlowAura(d.id) then dropped[d.id] = true else kept[#kept + 1] = d end
end
local byId = {}
for _, d in ipairs(kept) do byId[d.id] = d end
for _, d in ipairs(fillers) do
  kept[#kept + 1] = d
  local parent = assert(byId[d.parent], d.id .. ": parent missing")
  table.insert(parent.controlledChildren, d.id)
end
local function prune(list)
  local out = {}
  for _, id in ipairs(list or {}) do if not dropped[id] then out[#out + 1] = id end end
  return out
end
local nd, nc = 0, 0
for _ in pairs(dropped) do nd = nd + 1 end
for _, d in ipairs({ t.d, unpack(kept) }) do
  if d.controlledChildren then d.controlledChildren = prune(d.controlledChildren) end
  assert(not (d.anchorFrameFrame and dropped[d.anchorFrameFrame:gsub("^WeakAuras:", "")]), d.id .. " is anchored to a dropped aura")
  if d.conditions then
    local conds = {}
    for _, c in ipairs(d.conditions) do
      local changes = {}
      for _, ch in ipairs(c.changes or {}) do
        if type(ch.property) == "string" and ch.property:match("^sub%.%d+%.glow$") then nc = nc + 1 else changes[#changes + 1] = ch end
      end
      if #changes > 0 then c.changes = changes; conds[#conds + 1] = c end
    end
    d.conditions = conds
  end
  for _, s in ipairs(d.subRegions or {}) do if s.type == "subglow" then s.glow = false end end
  if d.blizzardAuraDisplay then d.blizzardAuraDisplay.glow = false end
end

-- Rename every aura (and every reference to one) so the Lite HUD has its own names.
local function rename(s)
  return (s:gsub("Fury HUD", "Fury Lite"):gsub("Prot HUD", "Prot Lite"):gsub("Warrior HUD", "Warrior HUD Lite")
    :gsub("Overview HUD", "Overview Lite"))
end
local function walk(v)
  if type(v) == "string" then return rename(v) end
  if type(v) ~= "table" then return v end
  local r = {}
  for k, x in pairs(v) do r[walk(k)] = walk(x) end
  return r
end
local top, children = walk(t.d), {}
for _, d in ipairs(kept) do children[#children + 1] = walk(d) end
top.uid = "WarriorHUDLite01"

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do
    local c = id:byte(i)
    h1 = (h1 * 33 + c) % 4294967296
    h2 = (h2 * 31 + c * 7) % 4294967296
  end
  local out = {}
  for i = 1, 11 do
    local h = i <= 6 and h1 or h2
    local n = math.floor(h / 64 ^ ((i - 1) % 6)) % 64
    out[i] = ALPHABET:sub(n + 1, n + 1)
  end
  return table.concat(out)
end
local uids, ids = { [top.uid] = top.id }, { [top.id] = true }
for _, d in ipairs(children) do
  assert(not d.id:match("Fury HUD") and not d.id:match("Prot HUD"), d.id)
  assert(not ids[d.id], "duplicate id " .. d.id); ids[d.id] = true
  d.uid = stableUid(d.id)
  assert(not uids[d.uid], "uid collision: " .. d.id)
  uids[d.uid] = d.id
end
for _, d in ipairs(children) do assert(ids[d.parent], d.id .. ": parent " .. tostring(d.parent) .. " missing") end

local out = encode({ m = "d", d = top, c = children, v = t.v, s = t.s })
assert(decode(out).d.id == "Warrior HUD Lite", "round trip failed")
io.stderr:write(("ok: %s, %d auras (%d glow auras dropped, %d glow changes removed, %d filler cues), %d chars\n"):format(top.id, #children, nd, nc, #fillers, #out))
io.write(out)
