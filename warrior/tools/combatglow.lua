-- Usage: luajit combatglow.lua <libdir> <in.txt> > out
-- No glows out of combat: every icon with an in-combat trigger and a glow gets a last condition
-- "not in combat -> glow off" (later conditions win). The current-stance icon gets the in-combat
-- trigger and the same 40% out-of-combat fade as the rest of the HUD. Cue icons already load only
-- in combat. Aura (Modern) displays can't take a combat condition, so they are left alone. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local function combatTrigger(d)
  for k, tr in ipairs(d.triggers) do if tr.trigger.event == "Conditions" and tr.trigger.use_incombat then return k end end
end
local function hasCondition(d, k, prop, value)
  for _, c in ipairs(d.conditions or {}) do
    if c.check and c.check.trigger == k and c.check.variable == "show" and c.check.value == 0 then
      for _, ch in ipairs(c.changes or {}) do if ch.property == prop and ch.value == value then return true end end
    end
  end
end

local t = decode(io.open(infile):read("*a"))
local n = 0
for _, d in ipairs(t.c) do
  if d.regionType == "icon" and not d.blizzardAuraDisplay then
    if d.id:match("^Current Stance") and not combatTrigger(d) then
      assert(#d.triggers == 1, d.id .. ": expected one trigger")
      d.triggers[2] = { trigger = { type = "unit", event = "Conditions", unit = "player", use_incombat = true }, untrigger = {} }
      d.triggers.disjunctive, d.triggers.customTriggerLogic, d.triggers.activeTriggerMode = "custom", "function(t) return t[1] end", 1
    end
    local k = combatTrigger(d)
    if k then
      d.conditions = d.conditions or {}
      if d.id:match("^Current Stance") and not hasCondition(d, k, "alpha", 0.4) then
        d.conditions[#d.conditions + 1] = { check = { trigger = k, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.4 } } }
        n = n + 1; io.stderr:write(("  ~ %s fades to 40%% out of combat\n"):format(d.id))
      end
      for i, s in ipairs(d.subRegions or {}) do
        if s.type == "subglow" and not hasCondition(d, k, "sub." .. i .. ".glow", false) then
          assert(d.triggers.disjunctive == "custom", d.id .. ": trigger logic must be custom so the combat trigger doesn't change visibility")
          d.conditions[#d.conditions + 1] = { check = { trigger = k, variable = "show", value = 0 }, changes = { { property = "sub." .. i .. ".glow", value = false } } }
          n = n + 1; io.stderr:write(("  ~ %s: no glow out of combat\n"):format(d.id))
        end
      end
    end
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d changes, %d chars\n"):format(t.d.id, n, #out))
io.write(out)
