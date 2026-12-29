-- Usage: luajit burstcheck.lua <libdir> <fury.txt> > out
-- Fury: BURST while Crusader (Holy Strength) AND Enrage are both up, Flurry or not. No code can read
-- a buff in combat, so the client does the AND by layout:
--   An Aura (Modern) display lists just those two buffs in a row growing right. Its second slot
--   exists only while both are up. A clipping window (a plain frame of ours, made out of combat by
--   "Burst setup") shows only that second slot's area, so nothing else of the row is ever visible.
-- * "Burst (Fury HUD)": the window shows only the second slot's label: BURST in bold orange text, on
--   the proc lane's line, just right of it. Its icons stay outside the window.
-- * "Death Wish / Blood Fury Enrage glow": the same two-buff row, moved one slot left so its second
--   slot lands on the cooldown icon, clipped to that slot: the glow shows only with both buffs up.
--   ForeverAuras re-parents anchored auras on every update, so each clipped aura's SetParent is
--   pointed at its window (else the first slot's glow shows beside the icon in combat).
--   Their own icon is switched off (only the glow is wanted).
-- Loaded out of combat too (only the window can be set up then); the glows still need combat (their
-- condition's trigger 2), and the BURST text shows only while both buffs are up anyway.
-- Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local t = decode(io.open(infile):read("*a"))
assert(t.d.id == "Fury Warrior HUD", "expected the Fury string")
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local procs = assert(byId["Damage Procs (Fury HUD)"], "no proc lane")
local stanceTpl = assert(byId["Current Stance (Fury HUD)"], "no plain aura template")
local BUFFS = { "Enrage", "Holy Strength" }

local function twoSlotRow(d, w, sp)
  d.triggers[1].trigger.auraRankSpellIDs = copy(BUFFS)
  local s = d.blizzardAuraDisplay
  s.maxIcons, s.growth, s.spacing = 2, "RIGHT", sp
  d.load.use_combat = nil
end

-- The cooldown glows: one slot (w + sp) to the left, so slot 2 sits on the cooldown icon.
local GW, GSP, GPAD = 44, 60, 22
local windows = {}
for _, id in ipairs({ "Death Wish Enrage glow (Fury HUD)", "Blood Fury Enrage glow (Fury HUD)" }) do
  local d = assert(byId[id], "missing " .. id)
  assert(d.width == GW, id .. " is not 44px")
  twoSlotRow(d, GW, GSP)
  d.icon = false
  d.xOffset = -(GW + GSP)
  windows[#windows + 1] = { id = id, x = GW + GSP - GPAD, y = GPAD, w = GW + 2 * GPAD, h = GW + 2 * GPAD }
end

-- The BURST text: slot 2's label, right of its icon; the window starts just past the proc lane.
local BW, BSP, LABEL_W, LANE_RIGHT = 32, 100, 100, 58
local function burstDisplay()
  local d = byId["Burst (Fury HUD)"] or copy(procs)
  d.id, d.uid = "Burst (Fury HUD)", d.uid ~= procs.uid and d.uid or "FuryBurstText01"
  d.parent = procs.parent
  d.load = copy(procs.load)
  twoSlotRow(d, BW, BSP)
  d.width, d.height, d.icon = BW, BW, false
  local s = d.blizzardAuraDisplay
  s.duration, s.stacks, s.glow = false, false, false
  s.label, s.labelSize, s.labelOutline, s.labelColor = "BURST", 24, "THICKOUTLINE", { 1, 0.55, 0.1, 1 }
  s.labelAnchor, s.labelSelfPoint, s.labelX, s.labelY = "RIGHT", "LEFT", 6, 0
  s.labelShadowColor, s.labelShadowX, s.labelShadowY = { 0, 0, 0, 1 }, 2, -2
  s.elements = { "border", "label" }
  d.subRegions, d.conditions = { { type = "subbackground" } }, {}
  -- slot 2 starts at BW + BSP from the row's left edge; its label at 2 * BW + BSP + 6.
  local winLeft = 2 * BW + BSP + 2
  d.yOffset = procs.yOffset
  d.xOffset = (procs.xOffset or 0) + LANE_RIGHT - winLeft + BW / 2
  windows[#windows + 1] = { id = d.id, x = winLeft, y = 4, w = LABEL_W, h = BW + 8 }
  return d
end
local burst = burstDisplay()

local wl = {}
for _, w in ipairs(windows) do wl[#wl + 1] = ('{ "%s", %d, %d, %d, %d }'):format(w.id:gsub(" %(Fury HUD%)$", ""), w.x, w.y, w.w, w.h) end
local SETUP = ([[
-- warrior-hud: BURST check, show only the second slot of each two-buff row (see burstcheck.lua)
local e = aura_env
local suffix = e.id:match(" %%(.-%%)$") or ""
local WINDOWS = { %s }
local function link()
  if InCombatLockdown() then return end
  e.clips = e.clips or {}
  for i, w in ipairs(WINDOWS) do
    local r = WeakAuras.GetRegion(w[1] .. suffix)
    local clip = e.clips[i]
    if r and (not clip or r:GetParent() ~= clip) then
      local home = (clip and clip:GetParent()) or r:GetParent() or UIParent
      if not clip then
        clip = CreateFrame("Frame", nil, home)
        clip:SetClipsChildren(true)
        e.clips[i] = clip
      end
      clip:SetFrameStrata(r:GetFrameStrata())
      clip:ClearAllPoints()
      clip:SetPoint("TOPLEFT", r, "TOPLEFT", w[2], w[3])
      clip:SetSize(w[4], w[5])
      clip.SetParent(r, clip)
    end
    -- ForeverAuras re-parents an aura anchored to another one (the cooldown glows) on every
    -- update, in combat too. Keep it in its window: its own SetParent goes to the window.
    if r and clip and r.warriorHudClip ~= clip then
      local set = clip.SetParent
      r.SetParent = function(self) if self:GetParent() ~= clip then set(self, clip) end end
      r.warriorHudClip = clip
    end
  end
end
if not e.ticker and C_Timer and C_Timer.NewTicker then e.ticker = C_Timer.NewTicker(1, link) end
link()
]]):format(table.concat(wl, ", "))
for _, bad in ipairs({ "pcall", "xpcall", "loadstring", "getfenv", "setfenv" }) do
  assert(not SETUP:match("%f[%w_]" .. bad .. "%f[^%w_]"), "uses blocked " .. bad)
end
assert(loadstring("return function() " .. SETUP .. "\n end"), "setup code doesn't compile")

local setup = byId["Burst setup (Fury HUD)"] or copy(stanceTpl)
setup.id, setup.uid, setup.parent = "Burst setup (Fury HUD)", setup.uid ~= stanceTpl.uid and setup.uid or "FuryBurstSetup01", procs.parent
setup.regionType = "text"
for _, k in ipairs({ "iconSource", "displayIcon", "zoom", "keepAspectRatio", "cooldown", "cooldownTextDisabled",
  "cooldownSwipe", "cooldownEdge", "inverse", "useCooldownModRate", "width", "height", "desaturate", "icon" }) do setup[k] = nil end
setup.displayText, setup.font, setup.fontSize, setup.outline = " ", "Friz Quadrata TT", 12, "OUTLINE"
setup.color, setup.justify, setup.automaticWidth, setup.fixedWidth, setup.wordWrap = { 1, 1, 1, 0 }, "CENTER", "Auto", 10, "WordWrap"
setup.shadowColor, setup.shadowXOffset, setup.shadowYOffset, setup.customTextUpdate = { 0, 0, 0, 0 }, 0, 0, "event"
setup.anchorFrameType, setup.anchorPoint, setup.selfPoint, setup.xOffset, setup.yOffset = "SCREEN", "CENTER", "CENTER", 0, procs.yOffset
setup.subRegions, setup.conditions = {}, {}
setup.triggers = { { trigger = { type = "custom", custom_type = "status", check = "event", events = "PLAYER_ENTERING_WORLD",
  custom = "-- warrior-hud: always\nfunction() return true end", debuffType = "HELPFUL", names = {}, unit = "player" }, untrigger = {} } }
setup.triggers.disjunctive, setup.triggers.activeTriggerMode = "any", 1
setup.actions = { init = { do_custom = true, custom = SETUP }, start = {}, finish = {} }
setup.load = copy(procs.load); setup.load.use_combat = nil

for _, d in ipairs({ burst, setup }) do
  if not byId[d.id] then
    t.c[#t.c + 1] = d
    for _, g in ipairs(t.c) do if g.id == d.parent then table.insert(g.controlledChildren, d.id) end end
  end
end
local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, BURST text (x=%d y=%d) and 2 cooldown glows on Crusader AND Enrage, %d chars\n"):format(t.d.id, burst.xOffset, burst.yOffset, #out))
io.write(out)
