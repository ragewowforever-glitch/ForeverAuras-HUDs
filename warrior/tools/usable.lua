-- Usage: luajit usable.lua <libdir> <in.txt> > out
-- Rotation icons fade to 30% whenever the spell isn't usable right now (not enough rage, wrong
-- stance, on cooldown), not only while on cooldown. Adds an "Action Usable" trigger for the
-- icon's own spell (no target needed) and a condition: not usable -> alpha 0.3. The trigger
-- logic stays t[1], so the icon is still always shown. Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end

local SPELLS = { "Bloodthirst", "Whirlwind", "Reckless Swings", "Berserker Rage", "Revenge", "Shield Slam", "Shield Block", "Bloodrage" }
local t = decode(io.open(infile):read("*a"))
local n = 0
for _, d in ipairs(t.c) do
  for _, spell in ipairs(SPELLS) do
    if d.regionType == "icon" and d.id:match("^" .. spell:gsub("%p", "%%%0") .. " %(") then
      local done = false
      for _, c in ipairs(d.conditions or {}) do
        local ch = c.changes and c.changes[1]
        if c.check and c.check.variable == "show" and c.check.value == 0 and ch and ch.property == "alpha" and ch.value == 0.3 then done = true end
      end
      if not done then
        assert(d.triggers.disjunctive == "custom" and d.triggers.customTriggerLogic:match("return t%[1%] end"), d.id .. ": trigger logic must be t[1]")
        local k = #d.triggers + 1
        d.triggers[k] = { trigger = { type = "spell", event = "Action Usable", unit = "player", spellName = spell,
          use_exact_spellName = false, subeventPrefix = "SPELL", subeventSuffix = "_CAST_START", debuffType = "HELPFUL", names = {} }, untrigger = {} }
        -- Right after the cooldown fade, so the out-of-combat fade and the glows still come after it.
        table.insert(d.conditions, 2, { check = { trigger = k, variable = "show", value = 0 }, changes = { { property = "alpha", value = 0.3 } } })
        n = n + 1
        io.stderr:write(("  ~ %s fades when not usable (trigger %d)\n"):format(d.id, k))
      end
    end
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d icons changed, %d chars\n"):format(t.d.id, n, #out))
io.write(out)
