-- Usage: luajit guide2.lua <libdir> <warrior/import.txt from furyvr.lua> > out
-- "Fury Guide 2 HUD": a copy of the Fury Guide in the same spot, with the Next logic following
-- fury.dskn.dev (dual wield, v1.0.185) on one target and the mobalytics WoW Forever Fury guide on 2+:
--   One target:     Overpower > Spearing Strike (in Battle Stance, or to swap for when neither Whirlwind
--                   nor Bloodthirst is ready) > Whirlwind > Bloodthirst > Reckless Swings > Berserker
--                   Rage. Heroic Strike at 35+ rage. Swapping for Overpower or Spearing Strike: at 35
--                   rage or less.
--                   Rend isn't in the Next row: its icon right of Sunder glows when it's due (run out; in
--                   Battle Stance 15 s left is fine; at 35 rage or less to swap) and nothing above
--                   Reckless Swings is ready.
--   ... Execute:    Whirlwind > Execute > the rest only while Execute can't be pressed. No Heroic Strike.
--   2+ enemies:     Whirlwind > Overpower > Spearing Strike > Bloodthirst > Reckless Swings > Berserker
--                   Rage, Cleave at 30+. No Rend. Execute usable: Whirlwind > Overpower > Reckless Swings >
--                   Execute (mobalytics' Execute list has no Whirlwind; on groups wowsims loses 2-4% without).
--   Rend, Battle Shout, Sunder: right of the bars. Rend shows a check or a red X, as on the
--                   Protection Overview; Battle Shout shows only while it's missing.
--   Death Wish / Recklessness: besides the BURST glows, a boss cue: on a boss (skull level, world
--                   boss or an encounter) Death Wish glows under 30% health, Recklessness under 15%,
--                   standing in for mobalytics' "30 s / 15 s before the fight ends".
-- Stance dancing: Overpower (after a dodge: a dodge gives a combo point, read the way
-- SpellActivationOverlay does on Forever, open for 5 s), Spearing Strike and Rend need Battle Stance.
-- For the first two the right slot shows the Battle Stance hint first, the Next icon stays grey until the swap.
-- Rage can't be used for decisions in combat, only to fade an icon, so "swap at 35 rage or less" works
-- by fading: above 35 the swap icon fades out, at 35 or less the icons it replaces do.
-- Guide 1 ships with Load: Never while Guide 2 is on (they overlap); flip them in /fa.
-- Run after furyvr.lua, before lite.lua. Safe to re-run.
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

-- 1. Copy the Guide tree (drop an earlier Guide 2 first, so a re-run starts clean).
local function subtree(id, acc)
  acc = acc or {}
  local d = get(id)
  acc[#acc + 1] = d
  for _, c in ipairs(d.controlledChildren or {}) do subtree(c, acc) end
  return acc
end
if byId["Fury Guide 2 HUD"] then
  local drop = {}
  for _, d in ipairs(subtree("Fury Guide 2 HUD")) do drop[d.id] = true end
  local keep = {}
  for _, d in ipairs(t.c) do if not drop[d.id] then keep[#keep + 1] = d else byId[d.id] = nil end end
  t.c = keep
  local top = get(t.d.id)
  for i, c in ipairs(top.controlledChildren) do if c == "Fury Guide 2 HUD" then table.remove(top.controlledChildren, i) break end end
end
local function rename(s)
  return (s:gsub("Fury Guide HUD", "Fury Guide 2 HUD"):gsub("%(Fury Guide%)", "(Fury Guide 2)"):gsub("Fury Guide %- ", "Fury Guide 2 - "))
end
local function walk(v)
  if type(v) == "string" then return rename(v) end
  if type(v) ~= "table" then return v end
  local r = {}
  for k, x in pairs(v) do r[walk(k)] = walk(x) end
  return r
end
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local o = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local m = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; o[i] = ALPHABET:sub(m + 1, m + 1) end
  return "G2" .. table.concat(o):sub(1, 9)
end
local guide1 = subtree("Fury Guide HUD")
for _, d in ipairs(guide1) do
  local n = walk(d)
  n.uid = stableUid(n.id)
  if n.load then n.load.use_never = nil end -- Guide 1 may already be off from an earlier run
  t.c[#t.c + 1] = n
  byId[n.id] = n
end
local top = get(t.d.id)
for i, c in ipairs(top.controlledChildren) do
  if c == "Fury Guide HUD" then table.insert(top.controlledChildren, i + 1, "Fury Guide 2 HUD") break end
end
-- Guide 1 off while Guide 2 is on (same spot).
for _, d in ipairs(guide1) do if d.load then d.load.use_never = true end end

local G = " (Fury Guide 2)"
local function g2(name) return get(name .. G) end

-- 2. Trigger atoms, copied from the Guide's own auras.
local ww = g2("Next: Whirlwind")
local function usable(spell) local a = copy(ww.triggers[1]); a.trigger.spellName = spell; a.trigger.use_targetRequired = nil; return a end
local function ready(spell) local a = copy(ww.triggers[3]); a.trigger.spellName = spell; return a end
local function wrong(forms)
  local a = copy(ww.triggers[2])
  local set = {}
  for _, f in ipairs(forms) do set[#set + 1] = ("[%d] = true"):format(f) end
  local tbl = "{ " .. table.concat(set, ", ") .. " }"
  for _, k in ipairs({ "trigger", "untrigger" }) do
    a[k].custom = a[k].custom:gsub("local allowed = %b{}", function() return "local allowed = " .. tbl end)
  end
  return a
end
local combat = copy(g2("Next: Berserker Stance").triggers[2])
assert(combat.trigger.event == "Conditions" and combat.trigger.use_incombat, "no combat trigger on the stance hint")
local power = copy(g2("Next: Heroic Strike").triggers[1])
assert(power.trigger.event == "Power", "no Power trigger on the Heroic Strike cue")
local aoe = copy(g2("Next: Cleave").triggers[3])
assert(aoe.trigger.custom:match("2%+ enemies"), "no enemy count trigger on the Cleave cue")
local function custom(code, events, untrig)
  return { trigger = { type = "custom", custom_type = "status", check = "event", unit = "player", debuffType = "HELPFUL", events = events, custom = code },
           untrigger = { custom = untrig } }
end
local function known(ids)
  local list = table.concat(ids, ", ")
  local body = ("local function known() for _, id in ipairs({ %s }) do if IsPlayerSpell and IsPlayerSpell(id) then return true end end return false end"):format(list)
  return custom("-- warrior-hud: spell known\nfunction()\n" .. body .. "\nreturn known()\nend",
    "SPELLS_CHANGED PLAYER_ENTERING_WORLD", "function()\n" .. body .. "\nreturn not known()\nend")
end
-- Overpower window: a dodge gives a combo point (as SpellActivationOverlay reads it on Forever);
-- open for 5 s, closed when the points drop to 0 (Overpower used or the target changed).
local OP_WINDOW = [[-- warrior-hud: Overpower window (dodge combo point)
function(event, unit, powerType)
  local e = aura_env
  if event == "UNIT_POWER_UPDATE" then
    if issecretvalue and (issecretvalue(unit) or issecretvalue(powerType)) then return e.opUntil ~= nil and GetTime() < e.opUntil end
    if powerType == "COMBO_POINTS" then
      local cp = UnitPower("player", (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4)
      if type(cp) == "number" and (canaccessvalue == nil or canaccessvalue(cp)) then
        local prev = e.cp or 0
        if cp > prev then
          e.opUntil = GetTime() + 5
          C_Timer.After(5.05, function() WeakAuras.ScanEvents("WARRIOR_HUD_OVERPOWER") end)
        elseif cp == 0 then
          e.opUntil = nil
        end
        e.cp = cp
      end
    end
  elseif event == "PLAYER_TARGET_CHANGED" then
    e.opUntil, e.cp = nil, 0
  end
  return e.opUntil ~= nil and GetTime() < e.opUntil
end]]
local function opWindow()
  return custom(OP_WINDOW, "UNIT_POWER_UPDATE:player PLAYER_TARGET_CHANGED WARRIOR_HUD_OVERPOWER",
    "function() local e = aura_env return not (e.opUntil ~= nil and GetTime() < e.opUntil) end")
end
-- Rend due: debuffs can't be read in combat, your own casts can. Timed from your last Rend on this
-- target by rank (9 to 21 s). Targets are told apart by GUID; if that's secret, a target change
-- counts as a fresh target. Quiet when Execute only lacks rage (the Execute phase).
-- LEAD: seconds left that count as due (0 to swap for it, 15 when already in Battle Stance).
local REND_DUE = [[-- warrior-hud: Rend due
function(event, unit, _, spellID)
  local e = aura_env
  local function plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
  local DUR = { [772] = 9, [6546] = 12, [6547] = 15, [6548] = 18, [11572] = 21, [11573] = 21, [11574] = 21 }
  e.rend = e.rend or {}
  local guid = UnitGUID("target")
  if not plain(guid) then guid = "target" end
  if event == "PLAYER_TARGET_CHANGED" then
    e.rend.target = nil
  elseif event == "PLAYER_REGEN_ENABLED" then
    e.rend = {}
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" and plain(spellID) and DUR[spellID] then
    e.rend[guid] = GetTime() + DUR[spellID]
    C_Timer.After(math.max(DUR[spellID] - LEAD, 0) + 0.05, function() WeakAuras.ScanEvents("WARRIOR_HUD_REND") end)
  end
  local foe = UnitCanAttack("player", "target")
  if not plain(foe) then foe = UnitExists("target") end
  if plain(foe) and not foe then return false end
  if C_Spell and C_Spell.IsSpellUsable then
    local ok, noRage = C_Spell.IsSpellUsable("Execute")
    if plain(ok) and plain(noRage) and noRage and not ok then return false end
  end
  return GetTime() >= (e.rend[guid] or 0) - LEAD
end]]
local function rendDue(lead)
  return custom((REND_DUE:gsub("LEAD", tostring(lead))), "UNIT_SPELLCAST_SUCCEEDED:player PLAYER_TARGET_CHANGED PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED SPELL_UPDATE_USABLE WARRIOR_HUD_REND",
    "function() return true end")
end
local BOSS = [[-- warrior-hud: fighting a boss
function()
  local function plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
  if UnitExists and plain(UnitExists("boss1")) and UnitExists("boss1") then return true end
  if IsEncounterInProgress and plain(IsEncounterInProgress()) and IsEncounterInProgress() then return true end
  local c = UnitClassification and UnitClassification("target")
  if plain(c) and c == "worldboss" then return true end
  local l = UnitLevel and UnitLevel("target")
  return plain(l) and l == -1
end]]
local function boss()
  return custom(BOSS, "PLAYER_TARGET_CHANGED UNIT_CLASSIFICATION_CHANGED:target ENCOUNTER_START ENCOUNTER_END INSTANCE_ENCOUNTER_ENGAGE_UNIT PLAYER_REGEN_DISABLED",
    "function() return true end")
end

local OP_IDS, SP_IDS = { 7384, 7887, 11584, 11585 }, { 1310222 }
local RD_IDS = { 772, 6546, 6547, 6548, 11572, 11573, 11574 }
local BATTLE, BERSERKER = 17, 19
local SWAP_RAGE, EXEC_RAGE, HS_RAGE, CLEAVE_RAGE = "35", "25", "35", "30"

-- Build an aura's triggers from named atoms; logic uses the names, e.g. "U_WW and not E".
local function setTriggers(d, atoms, logic, iconFrom)
  local idx, list = {}, {}
  for i, a in ipairs(atoms) do idx[a[1]] = i; list[i] = a[2] end
  local code = logic:gsub("[%a_][%w_]*", function(w)
    if w == "and" or w == "or" or w == "not" then return w end
    return "t[" .. assert(idx[w], "unknown atom " .. w .. " in " .. d.id) .. "]"
  end)
  list.disjunctive, list.customTriggerLogic = "custom", "function(t) return " .. code .. " end"
  list.activeTriggerMode = idx[iconFrom or atoms[1][1]]
  d.triggers = list
  return idx
end
local function A(name, trig) return { name, trig } end
local function place(d, like)
  d.xOffset, d.yOffset, d.width, d.height = like.xOffset, like.yOffset, like.width, like.height
end
local function newAura(id, from, parent, after)
  local d = copy(from)
  d.id, d.uid, d.parent = id, stableUid(id), parent
  t.c[#t.c + 1] = d
  byId[id] = d
  local p = get(parent).controlledChildren
  local at = #p + 1
  if after then for i, c in ipairs(p) do if c == after then at = i + 1 end end end
  table.insert(p, at, id)
  return d
end
local function glowColor(d, rgb) for _, sr in ipairs(d.subRegions) do if sr.type == "subglow" then sr.glowColor = { rgb[1], rgb[2], rgb[3], 0.4 } end end end
local function fadeWhen(d, checks) -- alpha 0 while all checks hold
  d.conditions = d.conditions or {}
  d.conditions[#d.conditions + 1] = { check = #checks == 1 and checks[1] or { variable = "AND", checks = checks }, changes = { { property = "alpha", value = 0 } } }
end
-- Grey (and no glow) until the spell is usable: the Whirlwind icon's own first condition.
local greyTpl = copy(ww.conditions[1])
assert(greyTpl.check.trigger == 1 and greyTpl.check.variable == "show", "unexpected Whirlwind condition")
local function greyUntil(d, i) local c = copy(greyTpl); c.check.trigger = i; d.conditions = { c } end
local YELLOW, ORANGE, RED = { 1, 0.82, 0 }, { 1, 0.5, 0 }, { 1, 0.15, 0.1 }

-- Named conditions. rule() gives an aura just the ones its logic and fades mention.
local ATOMS = {
  U_WW = function() return usable("Whirlwind") end, R_WW = function() return ready("Whirlwind") end,
  U_BT = function() return usable("Bloodthirst") end, R_BT = function() return ready("Bloodthirst") end,
  U_SP = function() return usable("Spearing Strike") end, R_SP = function() return ready("Spearing Strike") end,
  U_BR = function() return usable("Berserker Rage") end, R_BR = function() return ready("Berserker Rage") end,
  U_OP = function() return usable("Overpower") end, OPW = opWindow,
  U_RD = function() return usable("Rend") end, U_RS = function() return usable("Reckless Swings") end,
  U_BRAGE = function() return usable("Bloodrage") end, E = function() return usable("Execute") end,
  K_SP = function() return known(SP_IDS) end, K_OP = function() return known(OP_IDS) end, K_RD = function() return known(RD_IDS) end,
  RDUE = function() return rendDue(0) end, RREF = function() return rendDue(15) end,
  NB = function() return wrong({ BERSERKER }) end, NBT = function() return wrong({ BATTLE }) end,
  AOE = function() return copy(aoe) end, P = function() return copy(power) end, C = function() return copy(combat) end,
}
-- fades: lists like { NBT = 1, P = ">" } (1 / 0: holds or not; P: rage against SWAP_RAGE, or { op, rage }).
-- The aura is hidden while every entry of one list holds.
local function rule(d, logic, iconFrom, fades, own)
  local atoms, seen = {}, {}
  local function add(n) if not seen[n] then seen[n] = true; atoms[#atoms + 1] = A(n, (own and own[n]) or assert(ATOMS[n], "no atom " .. n)()) end end
  add(iconFrom)
  for w in logic:gmatch("[%a_][%w_]*") do if w ~= "and" and w ~= "or" and w ~= "not" then add(w) end end
  local order = {}
  for i, f in ipairs(fades or {}) do order[i] = {} for n in pairs(f) do order[i][#order[i] + 1] = n end table.sort(order[i]) for _, n in ipairs(order[i]) do add(n) end end
  local idx = setTriggers(d, atoms, logic, iconFrom)
  for i, f in ipairs(fades or {}) do
    local checks = {}
    for _, n in ipairs(order[i]) do
      local v = f[n]
      if n == "P" then
        if type(v) == "string" then v = { v, SWAP_RAGE } end
        checks[#checks + 1] = { trigger = idx.P, variable = "power", op = v[1], value = v[2] }
      else
        checks[#checks + 1] = { trigger = idx[n], variable = "show", value = v }
      end
    end
    fadeWhen(d, checks)
  end
  return idx
end

-- Shared sub-expressions.
local WWx = "((U_WW or (NB and R_WW)) and not E)"                  -- Whirlwind ready, outside Execute
local OPn = "(U_OP and not (E and not AOE))"                       -- Overpower pressable now (Battle Stance)
local SPn = "(U_SP and not E)"                                     -- Spearing Strike pressable now
local SP1 = "(NBT and R_SP and not AOE and not E and not R_WW and not R_BT)" -- swap for it, one target
local SP2 = "(NBT and R_SP and AOE and not " .. WWx .. " and not E)"         -- swap for it, 2+ enemies
local RDx = "(K_RD and not AOE and not E and (RDUE or (RREF and not NBT)))"  -- Rend due
-- Fades shared by the icons a swap replaces.
local OP_A = { K_OP = 1, OPW = 1, NBT = 1, E = 0, P = "<=" }
local OP_B = { K_OP = 1, OPW = 1, NBT = 1, AOE = 1, P = "<=" }
local SP_F = { K_SP = 1, R_SP = 1, NBT = 1, AOE = 0, E = 0, R_WW = 0, R_BT = 0, P = "<=" }

-- 3. Centre slot (Fury Guide 2 - Next). One icon at a time: by logic, or by the fades where rage decides.
local NEXT = "Fury Guide 2 - Next"
local sp = newAura("Next: Spearing Strike" .. G, ww, NEXT, "Next: Bloodthirst" .. G)
local op = newAura("Next: Overpower" .. G, ww, NEXT, "Next: Spearing Strike" .. G)

ww.conditions = { ww.conditions[1] } -- grey until usable
rule(ww, "(" .. WWx .. " or (U_WW and E)) and not " .. OPn .. " and not " .. SPn, "U_WW",
  { { K_OP = 1, OPW = 1, NBT = 1, AOE = 0, E = 0, P = "<=" } })

local ex = g2("Next: Execute")
ex.conditions = { ex.conditions[1] }
rule(ex, "E and not U_WW and not " .. OPn, "E", { OP_B })

local bt = g2("Next: Bloodthirst")
bt.conditions = { bt.conditions[1] }
rule(bt, "U_BT and not " .. WWx .. " and not E and not " .. OPn .. " and not U_SP and not (K_SP and " .. SP2 .. ")", "U_BT", { OP_A })

-- Pictures: an unusable spell's Action Usable trigger has none (a "?"), so these two take theirs from
-- the cooldown trigger (ready whenever this shows) or a fixed texture.
do
  sp.conditions = {}
  local idx = rule(sp, "K_SP and (" .. SPn .. " or " .. SP1 .. " or " .. SP2 .. ") and not " .. OPn, "U_SP", { { NBT = 1, AOE = 0, P = ">" }, OP_A })
  local fades = sp.conditions
  greyUntil(sp, idx.U_SP)
  for _, c in ipairs(fades) do sp.conditions[#sp.conditions + 1] = c end
  sp.iconSource = idx.R_SP
end
do
  op.conditions = {}
  local idx = rule(op, "K_OP and (U_OP or OPW) and not (E and not AOE) and not (AOE and (" .. WWx .. " or U_WW) and not U_OP)", "U_OP", { { NBT = 1, P = ">" } })
  local fades = op.conditions
  greyUntil(op, idx.U_OP)
  for _, c in ipairs(fades) do op.conditions[#op.conditions + 1] = c end
  op.iconSource, op.displayIcon = 0, "Interface\\Icons\\Ability_MeleeDamage"
end

-- 4. Left slot: Reckless Swings (in Execute only on 2+ enemies, or while Execute can't be pressed),
-- Berserker Rage, Bloodrage. The first two give way to Overpower and Spearing Strike.
local YIELD = " and not " .. WWx .. " and not U_WW and not " .. OPn .. " and not (K_SP and (" .. SPn .. " or " .. SP2 .. "))"
local YIELD_F = { OP_A, OP_B, SP_F }
local rs = g2("Next: Reckless Swings")
rule(rs, "U_RS and not (E and not AOE) and not (U_BT and not E)" .. YIELD, "U_RS", YIELD_F)
local br = g2("Next: Berserker Rage")
do
  -- "Bloodrage wins the slot under 90 rage" can't be decided by logic either; Berserker Rage hides while
  -- Bloodrage's own cue is the better press (same as Guide 1).
  assert(#br.triggers >= 10 and br.iconSource == 3)
  -- Only while Whirlwind and Bloodthirst are both on cooldown, not merely short of rage.
  local idx = rule(br, "(U_BR or (NB and R_BR)) and not E and not R_WW and not R_BT and not U_RS and not (P and U_BRAGE)" .. YIELD, "U_BR", YIELD_F)
  br.iconSource = idx.R_BR
end
local brg = g2("Next: Bloodrage")
do
  local logic = brg.triggers.customTriggerLogic
  local k = #brg.triggers
  brg.triggers[k + 1] = opWindow(); brg.triggers[k + 2] = known(OP_IDS)
  brg.triggers.customTriggerLogic = logic:gsub(" end$", (" and not (t[%d] and t[%d]) end"):format(k + 1, k + 2))
end

-- 5. Right slot, bottom to top: Heroic Strike / Cleave (35+ / 30+), Victory Rush, Berserker
-- Stance hint, Battle Stance hint.
for _, id in ipairs({ "Next: Heroic Strike", "Next: Heroic Strike (raid)" }) do g2(id).conditions[1].check.value = HS_RAGE end
g2("Next: Cleave").conditions[1].check.value = CLEAVE_RAGE

local bz = g2("Next: Berserker Stance")
local stanceReady = copy(bz.triggers[5])
do
  -- Still something to press in Battle Stance (Overpower, Spearing Strike, or Rend while Whirlwind isn't
  -- ready): no hint yet. Otherwise swap back at once. In Execute above 25 rage: one more Execute before
  -- swapping back, unless a group wants Whirlwind.
  local idx = rule(bz, "NB and C and not " .. OPn .. " and not " .. SPn .. " and not (U_RD and " .. RDx .. " and not R_WW)", "R_BZ",
    { { E = 1, AOE = 0, P = { ">", EXEC_RAGE } }, { E = 1, AOE = 1, R_WW = 0, P = { ">", EXEC_RAGE } } }, { R_BZ = copy(stanceReady) })
  bz.iconSource = idx.R_BZ
end

local bs = newAura("Next: Battle Stance" .. G, bz, "Fury Guide 2 - Next Steps")
do
  bs.conditions = {}
  local rBattle = copy(stanceReady); rBattle.trigger.spellName = "Battle Stance"
  local opNext = "(K_OP and OPW and not (E and not AOE) and not (AOE and (" .. WWx .. " or U_WW)))"
  -- One target: only at 35 rage or less. 2+ enemies: the same for Overpower, any rage for Spearing Strike.
  local idx = rule(bs, "NBT and C and (" .. opNext .. " or (K_SP and (" .. SP1 .. " or " .. SP2 .. ")))", "R_BS",
    { { AOE = 0, P = ">" }, { AOE = 1, R_SP = 0, P = ">" }, { AOE = 1, K_SP = 0, P = ">" } }, { R_BS = rBattle })
  bs.iconSource = idx.R_BS
  glowColor(bs, YELLOW)
end

-- Heroic Strike, Cleave and Victory Rush step aside for the Berserker Stance hint, which no longer waits for
-- Whirlwind or Berserker Rage: drop that part from their logic.
for _, name in ipairs({ "Next: Heroic Strike", "Next: Heroic Strike (raid)", "Next: Cleave", "Next: Victory Rush" }) do
  local tr = g2(name).triggers
  local code, n = tr.customTriggerLogic:gsub(" and %(t%[%d+%] or t%[%d+%]%)%)", ")")
  assert(n == 1, name .. ": unexpected stance hint logic")
  tr.customTriggerLogic = code
end

-- Backup pictures: an icon whose picture comes from another trigger shows a "?" whenever that trigger is
-- briefly inactive. ForeverAuras falls back to displayIcon first. Both Guides.
do
  local PIC = { Whirlwind = "Ability_Whirlwind", Execute = "INV_Sword_48", Bloodthirst = "Spell_Nature_BloodLust",
    ["Spearing Strike"] = "INV_Spear_01", Overpower = "Ability_MeleeDamage", ["Reckless Swings"] = "Ability_Warrior_BloodFrenzy",
    ["Berserker Rage"] = "Spell_Nature_AncestralGuardian", ["Berserker Stance"] = "Ability_Racial_Avatar",
    ["Battle Stance"] = "Ability_Warrior_OffensiveStance", ["Victory Rush"] = "Ability_Warrior_Devastate" }
  for _, d in ipairs(t.c) do
    local n = d.id:match("^Next: (.-) %(Fury Guide")
    if n and PIC[n] then d.displayIcon = "Interface\\Icons\\" .. PIC[n] end
    assert(not n or (d.displayIcon or "") ~= "", "no picture for " .. d.id)
  end
end

-- 6. Right of Sunder: Rend (on the target), a green check while up, dimmed with a red X while missing;
-- Battle Shout (on you) only while missing, glowing in combat.
local sunder = g2("Sunder Armor")
local SIDE, CHECK, CGAP = sunder.width, 34, 4
local x = sunder.xOffset + SIDE / 2 + CGAP + CHECK / 2
-- Rend cue: a full-colour, glowing Rend under the check / X icon when the rotation wants it. It's listed
-- before them, so it lights up the dimmed icon and the X stays readable.
do
  local rd = newAura("Rend cue" .. G, ww, "Fury Guide 2 - Cooldowns")
  rd.conditions = {}
  rule(rd, RDx .. " and not " .. WWx .. " and not U_BT and not (K_SP and (" .. SPn .. " or " .. SP1 .. ")) and not " .. OPn, "U_RD",
    { { NBT = 1, P = ">" }, OP_A })
  rd.iconSource, rd.displayIcon = 0, "Interface\\Icons\\Ability_Gouge"
  rd.load.use_combat = true
  rd.xOffset, rd.yOffset, rd.width, rd.height = x, sunder.yOffset, CHECK, CHECK
  rd.anchorFrameType, rd.anchorPoint, rd.selfPoint = "SCREEN", "CENTER", "CENTER"
  local glows = 0
  for _, sr in ipairs(rd.subRegions) do
    if sr.type == "subglow" then
      local o = -math.floor(12.5 * CHECK / 64 * 2 + 0.5) / 2
      sr.glow, sr.glowXOffset, sr.glowYOffset, glows = true, o, o, glows + 1
    end
  end
  assert(glows == 1, "no glow on the Rend cue")
  glowColor(rd, YELLOW)
end
for _, c in ipairs({ { "Rend", "target", "HARMFUL" }, { "Battle Shout", "player", "HELPFUL" } }) do
  for _, kind in ipairs(c[1] == "Battle Shout" and { "missing" } or { "debuff", "missing" }) do
    local tpl = get("Thunder Clap " .. kind .. " (Prot HUD)")
    local id = c[1] .. " " .. (kind == "debuff" and "active" or "missing") .. G
    local d = byId[id] or newAura(id, tpl, "Fury Guide 2 - Cooldowns")
    d.load = copy(sunder.load); d.load.use_never = nil
    local tr = d.triggers[1].trigger
    tr.unit, tr.debuffType, tr.auraRankSpellIDs = c[2], c[3], { c[1] }
    d.xOffset, d.yOffset, d.width, d.height = x, sunder.yOffset, CHECK, CHECK
    d.anchorFrameType, d.anchorPoint, d.selfPoint = "SCREEN", "CENTER", "CENTER"
  end
  x = x + CHECK + CGAP
end
do -- its in-combat glow (shout.lua), copied with the Guide: same spot
  local c, m = g2("Battle Shout missing cue"), g2("Battle Shout missing")
  c.xOffset, c.yOffset, c.width, c.height = m.xOffset, m.yOffset, m.width, m.height
end

-- 7. Boss cues on Death Wish (under 30%) and Recklessness (under 15%).
local cueTpl = get("Shield Wall low health cue (Prot HUD)")
for _, c in ipairs({ { "Death Wish", "30" }, { "Recklessness", "15" } }) do
  local icon = g2(c[1])
  local id = c[1] .. " boss cue" .. G
  local d = byId[id] or newAura(id, cueTpl, "Fury Guide 2 - Cooldowns", icon.id)
  d.load = copy(icon.load); d.load.use_never = nil; d.load.use_combat = true
  local hp = copy(cueTpl.triggers[1]); hp.trigger.unit = "target"
  local idx = setTriggers(d, { A("HP", hp), A("U", usable(c[1])), A("BOSS", boss()) }, "HP and U and BOSS", "U")
  d.iconSource = idx.U
  d.conditions = { { check = { trigger = idx.HP, variable = "percenthealth", op = ">=", value = c[2] }, changes = { { property = "alpha", value = 0 } } } }
  place(d, icon); d.anchorFrameType, d.anchorPoint, d.selfPoint = "SCREEN", "CENTER", "CENTER"
  for _, sr in ipairs(d.subRegions) do
    if sr.type == "subglow" then local o = -math.floor(12.5 * icon.width / 64 * 2 + 0.5) / 2; sr.glowXOffset, sr.glowYOffset = o, o end
  end
  glowColor(d, ORANGE)
end

-- 8. Checks.
local ids = {}
for _, d in ipairs(t.c) do assert(not ids[d.id], "duplicate " .. d.id); ids[d.id] = d end
local uids = {}
for _, d in ipairs(t.c) do if d.uid then assert(not uids[d.uid], "uid clash " .. d.id); uids[d.uid] = true end end
for _, d in ipairs({ t.d, unpack(t.c) }) do
  for _, c in ipairs(d.controlledChildren or {}) do assert(ids[c] and ids[c].parent == d.id, d.id .. " lists " .. c .. " wrongly") end
  if d.parent then assert(ids[d.parent] or d.parent == t.d.id, d.id .. ": parent missing") end
  if d.triggers and d.triggers.customTriggerLogic then
    for n in d.triggers.customTriggerLogic:gmatch("t%[(%d+)%]") do assert(d.triggers[tonumber(n)], d.id .. ": logic uses missing t[" .. n .. "]") end
  end
end
local s = encode(t)
assert(#decode(s).c == #t.c, "round trip failed")
local n = 0 for _, d in ipairs(t.c) do if d.id:match("Fury Guide 2") then n = n + 1 end end
io.stderr:write(("ok: Fury Guide 2 HUD, %d auras (Guide 1 set to Load: Never), %d auras in all, %d chars\n"):format(n, #t.c, #s))
io.write(s)
