-- Usage: luajit stance.lua <libdir> <in.txt> > out
-- Greys out (desaturates) an ability icon while you're in a stance it can't be used in, and adds a large
-- current-stance icon left of the cooldown lane(s), centered on them vertically. Safe to re-run.
-- Stances per spell come from WoWSims Forever's spell data (StanceMask: 0x10000 Battle, 0x20000 Defensive,
-- 0x40000 Berserker). Shape-shift form IDs: 17 Battle, 18 Defensive, 19 Berserker.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local BATTLE, DEFENSIVE, BERSERKER = 17, 18, 19
local STANCES = {
  ["Revenge"] = { DEFENSIVE }, ["Shield Block"] = { DEFENSIVE }, ["Shield Wall"] = { DEFENSIVE }, ["Taunt"] = { DEFENSIVE },
  ["Retaliation"] = { BATTLE },
  ["Whirlwind"] = { BERSERKER }, ["Berserker Rage"] = { BERSERKER }, ["Recklessness"] = { BERSERKER },
  ["Execute"] = { BATTLE, BERSERKER },
}
local MARK = "-- warrior-hud: wrong stance"

local function stanceTrigger(allowed)
  local list = {}
  for _, id in ipairs(allowed) do list[#list + 1] = ("[%d] = true"):format(id) end
  local body = ([[
local allowed = { %s }
local function wrong()
  local form = GetShapeshiftFormID and GetShapeshiftFormID()
  if form == nil or (issecretvalue and issecretvalue(form)) then return false end
  return not allowed[form]
end]]):format(table.concat(list, ", "))
  return { trigger = { type = "custom", custom_type = "status", check = "event",
      events = "UPDATE_SHAPESHIFT_FORM UPDATE_SHAPESHIFT_FORMS PLAYER_ENTERING_WORLD",
      custom = MARK .. "\nfunction()\n" .. body .. "\nreturn wrong()\nend",
      debuffType = "HELPFUL", names = {}, unit = "player" },
    untrigger = { custom = "function()\n" .. body .. "\nreturn not wrong()\nend" } }
end

local t = decode(io.open(infile):read("*a"))
local count = 0
for _, d in ipairs(t.c) do
  local base = d.id:match("^(.-) %(%a+ HUD%)$")
  local allowed = base and STANCES[base]
  local tr1 = d.triggers and d.triggers[1] and d.triggers[1].trigger
  if allowed and d.regionType == "icon" and tr1 and tr1.type ~= "secretAura" then
    local have = false
    for _, tr in ipairs(d.triggers) do if tr.trigger.custom and tr.trigger.custom:find(MARK, 1, true) then have = true end end
    if not have then
      local n = #d.triggers
      -- Keep visibility exactly as it was: the new trigger must not show or hide the icon.
      if d.triggers.disjunctive ~= "custom" then
        local parts = {}
        for i = 1, n do parts[#parts + 1] = "t[" .. i .. "]" end
        local op = d.triggers.disjunctive == "all" and " and " or " or "
        d.triggers.disjunctive = "custom"
        d.triggers.customTriggerLogic = "function(t) return " .. table.concat(parts, op) .. " end"
      end
      d.triggers.activeTriggerMode = d.triggers.activeTriggerMode or 1
      if d.triggers.activeTriggerMode < 1 then d.triggers.activeTriggerMode = 1 end
      d.triggers[n + 1] = stanceTrigger(allowed)
      d.conditions = d.conditions or {}
      d.conditions[#d.conditions + 1] = { check = { trigger = n + 1, variable = "show", value = 1 },
        changes = { { property = "desaturate", value = true } } }
      count = count + 1
      io.stderr:write(("  ~ %s greys out outside %s (logic %s)\n"):format(d.id, table.concat(allowed, "/"), d.triggers.customTriggerLogic))
    end
  end
end

-- Current stance: a large icon left of the cooldown lane(s), at their vertical center.
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end
local function stableUid(id)
  local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local out = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local n = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; out[i] = A:sub(n + 1, n + 1) end
  return table.concat(out)
end
local STANCE_SIZE, STANCE_X = 60, -160
local tag = t.d.id == "Fury Warrior HUD" and "Fury HUD" or "Prot HUD"
local stanceId = "Current Stance (" .. tag .. ")"
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
if not byId[stanceId] then
  local lanes = {}
  for _, d in ipairs(t.c) do
    if d.parent == t.d.id and (d.id:match("Cooldown Lane$") or d.id:match("Offensive Lane$") or d.id:match("Defensive Lane$")) then
      lanes[#lanes + 1] = d.yOffset
    end
  end
  assert(lanes[1], "no cooldown lane found")
  local top, bottom = math.max(unpack(lanes)), math.min(unpack(lanes))
  local base = assert(byId["Bloodrage (" .. tag .. ")"], "Bloodrage icon not found")
  local d = copy(base)
  d.id, d.uid, d.parent = stanceId, stableUid(stanceId), t.d.id
  d.width, d.height, d.xOffset, d.yOffset = STANCE_SIZE, STANCE_SIZE, STANCE_X, (top + bottom) / 2
  d.iconSource, d.displayIcon, d.cooldown = -1, nil, false
  d.triggers = { disjunctive = "any", activeTriggerMode = 1,
    { trigger = { type = "custom", custom_type = "status", check = "event",
        events = "UPDATE_SHAPESHIFT_FORM UPDATE_SHAPESHIFT_FORMS PLAYER_ENTERING_WORLD",
        custom = "function() local i = GetShapeshiftForm() return i ~= nil and i > 0 end",
        customIcon = "function() local i = GetShapeshiftForm() if i and i > 0 then return (GetShapeshiftFormInfo(i)) end end",
        debuffType = "HELPFUL", names = {}, unit = "player" },
      untrigger = { custom = "function() local i = GetShapeshiftForm() return not (i and i > 0) end" } } }
  d.conditions = {}
  d.subRegions = { { type = "subbackground" } }
  d.load = copy(base.load); d.load.use_combat = nil
  t.c[#t.c + 1] = d
  table.insert(t.d.controlledChildren, d.id)
  io.stderr:write(("  + %s at x %d y %d, %dpx\n"):format(d.id, d.xOffset, d.yOffset, STANCE_SIZE))
end

local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d icons, %d chars\n"):format(t.d.id, count, #out))
io.write(out)
