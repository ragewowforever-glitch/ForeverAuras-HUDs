-- Usage: luajit glowstyle.lua <libdir> <in.txt> > out
-- Glow colours by kind, and the Heroic Strike / Cleave cues in the middle slot.
--   red:    rage boosts (Reckless Swings, Berserker Rage, Bloodrage cue)
--   orange: Heroic Strike cue (single target)
--   green:  Cleave cue (2+ enemies in melee), matching the Cleave icon
--   yellow: everything else (the default glow colour)
-- The two cues share the middle slot; the enemy count decides which one shows. Each carries the
-- split Heroic Strike / Cleave icon code switched off (do_custom = false): lite.lua switches it on
-- for its single filler cue. The art is built in game from the two spell icons.
-- They show when it's time to queue and hide once either spell is queued; each also hides while
-- the other spell is queued, and (Fury) while Execute is usable. The queued Heroic Strike / Cleave
-- icons are removed: once you queue, the reminder just goes away. Every icon glow is a thin pixel
-- border (the default button glow has no thickness setting). Safe to re-run.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local RED = { 1, 0.15, 0.1, 1 }
local GLOW_ALPHA = 0.4
local ORANGE = { 1, 0.5, 0, 1 }
local GREEN = { 0.3, 1, 0.2, 1 }
local HS_ICON = "Interface\\Icons\\Ability_Rogue_Ambush"
local CLEAVE_ICON = "Interface\\Icons\\Ability_Warrior_Cleave"
-- No pcall: ForeverAuras blocks pcall/xpcall inside aura code (AuraEnvironment.lua, blockedFunctions),
-- and calling it makes the whole action fail. Feature checks stand in for it.
local SPLIT_ART = [[
local r = aura_env.region
if not (r and r.icon) then return end
if not r.fillerCleave then
  local t = r:CreateTexture(nil, "ARTWORK", nil, 1)
  t:SetTexture("Interface\\Icons\\Ability_Warrior_Cleave")
  local l = r.CreateLine and r:CreateLine(nil, "OVERLAY")
  if r.CreateMaskTexture and t.AddMaskTexture then
    t:SetAllPoints(r.icon)
    local m = r:CreateMaskTexture()
    m:SetTexture("Interface\\AddOns\\ForeverAuras\\Media\\Textures\\Triangle45", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(r.icon)
    t:AddMaskTexture(m)
    r.fillerMode = "diagonal"
    if l then l:SetStartPoint("TOPRIGHT", r.icon) l:SetEndPoint("BOTTOMLEFT", r.icon) end
  else
    t:SetPoint("TOPLEFT", r.icon, "TOP")
    t:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT")
    r.fillerMode = "half"
    if l then l:SetStartPoint("TOP", r.icon) l:SetEndPoint("BOTTOM", r.icon) end
  end
  if l then l:SetThickness(2) l:SetColorTexture(0, 0, 0, 0.8) end
  r.fillerCleave = t
end
local ulx, uly, llx, lly, urx, ury, lrx, lry = r.icon:GetTexCoord()
if r.fillerMode == "diagonal" then
  r.fillerCleave:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
elseif urx then
  r.fillerCleave:SetTexCoord((ulx + urx) / 2, urx, uly, lly)
end
]]
for _, bad in ipairs({ "pcall", "xpcall", "loadstring", "getfenv", "setfenv" }) do
  assert(not SPLIT_ART:match("%f[%w_]" .. bad .. "%f[^%w_]"), "split art uses blocked " .. bad)
end
assert(loadstring("return function() " .. SPLIT_ART .. "\n end"), "split art code doesn't compile")

-- Action button glow sized from a frame 18% bigger than the icon on each side, so its ring sits
-- outside the border and the whole icon stays visible, and without its intro flash. ForeverAuras sizes the glow from the frame
-- the glow element is anchored to and has no offset setting for this glow, so this re-anchors the
-- element (its OnSizeChanged restarts the glow at the new size). No blocked functions.
local EXPAND = [[
-- warrior-hud: glow outside the icon
do
  local r = aura_env.region
  local w = r and r.GetWidth and r:GetWidth()
  if w and not (issecretvalue and issecretvalue(w)) and w > 1 and r.subRegions then
    local k = math.floor(w * 0.18 + 0.5)
    for _, s in ipairs(r.subRegions) do
      if s.type == "subglow" and s.ClearAllPoints then
        s:ClearAllPoints()
        s:SetPoint("TOPLEFT", r, "TOPLEFT", -k, k)
        s:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", k, -k)
        -- No flash: when the glow starts, skip its intro and go straight to the steady glow
        -- (the library's own end-of-intro step). Re-wrapped if the glow type is set again.
        if s.glowStart and s.glowStart ~= s.warriorHudStart then
          local start = s.glowStart
          s.warriorHudStart = function(frame, ...)
            start(frame, ...)
            local g = frame and frame._ButtonGlow
            local intro = g and g.animIn
            if intro and intro:IsPlaying() then
              local done = intro:GetScript("OnFinished")
              intro:Stop()
              if done then done(intro) end
            end
          end
          s.glowStart = s.warriorHudStart
        end
      end
    end
  end
end
-- warrior-hud: end glow outside the icon
]]
local function stripExpand(code)
  return (code or ""):gsub("%-%- warrior%-hud: glow outside the icon\n.-%-%- warrior%-hud: end glow outside the icon\n", "")
end
-- The split Heroic Strike / Cleave art only runs on the Lite filler auras (ids start with "Filler").
local SPLIT_GUARDED = 'if aura_env.id and aura_env.id:find("^Filler") then\n' .. SPLIT_ART .. "\nend\n"
for _, code in ipairs({ EXPAND, SPLIT_GUARDED }) do
  for _, bad in ipairs({ "pcall", "xpcall", "loadstring", "getfenv", "setfenv" }) do
    assert(not code:match("%f[%w_]" .. bad .. "%f[^%w_]"), "uses blocked " .. bad)
  end
  assert(loadstring("return function() " .. code .. "\n end"), "action code doesn't compile")
end

local function colour(d, c, name)
  for _, s in ipairs(d.subRegions or {}) do
    if s.type == "subglow" then s.useGlowColor, s.glowColor = true, copy(c) end
  end
  io.stderr:write(("  ~ %s: %s glow\n"):format(d.id, name))
end
local function findTrigger(d, event, spell)
  for k, tr in ipairs(d.triggers) do
    if tr.trigger.event == event and tr.trigger.spellName == spell then return k, tr end
  end
end
-- Adds "and not t[k]" for a new trigger to a "function(t) return ... end" logic.
local function excludeWhen(d, tr, label)
  local spell = tr.trigger.spellName
  if findTrigger(d, tr.trigger.event, spell) then return end
  local k = #d.triggers + 1
  d.triggers[k] = tr
  local body = assert(d.triggers.customTriggerLogic:match("^function%(t%) return (.+) end$"), d.id .. ": unexpected logic")
  d.triggers.customTriggerLogic = ("function(t) return %s and not t[%d] end"):format(body, k)
  io.stderr:write(("  ~ %s: hidden while %s\n"):format(d.id, label))
end

local t = decode(io.open(infile):read("*a"))
local byId = {}
for _, d in ipairs(t.c) do byId[d.id] = d end
local spec = t.d.id:match("^Fury") and "Fury HUD" or "Prot HUD"

for _, d in ipairs(t.c) do
  local base = d.id:gsub(" %(.*$", "")
  if base == "Reckless Swings" or base == "Berserker Rage" or d.id:match("^Bloodrage cue") then colour(d, RED, "red") end
  if d.id:match("^Heroic Strike cue") or d.id:match("^Cleave cue") then
    local isHS = d.id:match("^Heroic Strike cue") ~= nil
    colour(d, isHS and ORANGE or GREEN, isHS and "orange" or "green")
    d.xOffset, d.yOffset = 0, 0
    d.iconSource, d.displayIcon = 0, isHS and HS_ICON or CLEAVE_ICON
    d.actions = d.actions or {}
    d.actions.init = { do_custom = true, custom = SPLIT_GUARDED }
    d.actions.start = d.actions.start or {}
    d.actions.start.do_custom, d.actions.start.custom = true, SPLIT_GUARDED
    local _, hsQueued = findTrigger(d, "Queued Action", "Heroic Strike")
    local _, clQueued = findTrigger(d, "Queued Action", "Cleave")
    local template = assert(hsQueued or clQueued, d.id .. ": no queued trigger")
    if d.id:match("^Heroic Strike cue") then
      local tr = copy(template); tr.trigger.spellName = "Cleave"
      excludeWhen(d, tr, "Cleave is queued")
    else
      local tr = copy(template); tr.trigger.spellName = "Heroic Strike"
      excludeWhen(d, tr, "Heroic Strike is queued")
      if spec == "Fury HUD" then
        local _, ex = findTrigger(byId["Heroic Strike cue (Fury HUD)"], "Action Usable", "Execute")
        excludeWhen(d, copy(assert(ex, "no Execute trigger on the Heroic Strike cue")), "Execute is usable")
      end
    end
  end
end
-- Glow style. Plain icons: Proc glow drawn BEHIND the icon (the glow element moved before the
-- background, so the icon covers its inner half and only the outside shows), offset pulled in
-- (-12.5 on a 64px icon, scaled to the icon size), no start animation. Aura (Modern) displays can't
-- reorder their elements (the background is always rebuilt first), so they keep the action button
-- glow pushed outside the icon by EXPAND. Colours as above.
local function isModern(d) return d.blizzardAuraDisplay ~= nil end
local function procOffset(w) return -math.floor(12.5 * (w or 64) / 64 * 2 + 0.5) / 2 end
-- Moves glow elements before the background and renumbers every "sub.N.*" condition change.
local function glowBehind(d)
  local subs, bgAt, firstGlow = d.subRegions or {}, nil, nil
  for i, sr in ipairs(subs) do
    if sr.type == "subbackground" and not bgAt then bgAt = i end
    if sr.type == "subglow" and not firstGlow then firstGlow = i end
  end
  if not (bgAt and firstGlow) or firstGlow < bgAt then return false end
  local order = {}
  for i, sr in ipairs(subs) do if sr.type == "subglow" then order[#order + 1] = i end end
  for i, sr in ipairs(subs) do if sr.type ~= "subglow" then order[#order + 1] = i end end
  local newIndex, list = {}, {}
  for n, old in ipairs(order) do newIndex[old] = n; list[n] = subs[old] end
  d.subRegions = list
  for _, c in ipairs(d.conditions or {}) do
    for _, ch in ipairs(c.changes or {}) do
      local n, rest = tostring(ch.property):match("^sub%.(%d+)%.(.+)$")
      if n then ch.property = ("sub.%d.%s"):format(assert(newIndex[tonumber(n)], d.id .. ": bad sub index"), rest) end
    end
  end
  return true
end
local behind, modern = 0, 0
for _, d in ipairs(t.c) do
  local has = false
  for _, sr in ipairs(d.subRegions or {}) do if sr.type == "subglow" then has = true end end
  if has then
    if not isModern(d) then glowBehind(d) end
    for _, sr in ipairs(d.subRegions) do
      if sr.type == "subglow" then
        if not sr.useGlowColor then sr.useGlowColor, sr.glowColor = true, { 1, 0.82, 0, 1 } end -- yellow
        sr.glowColor[4] = GLOW_ALPHA
        sr.glowThickness, sr.glowLines, sr.glowLength, sr.glowFrequency, sr.glowBorder = 3, 8, 10, 0.25, false
        if isModern(d) then
          sr.glowType, sr.glowStartAnim, sr.glowDuration = "buttonOverlay", true, 1
          sr.glowXOffset, sr.glowYOffset = 3, 3
        else
          local o = procOffset(d.width)
          sr.glowType, sr.glowStartAnim, sr.glowDuration = "Proc", false, 1
          sr.glowXOffset, sr.glowYOffset = o, o
        end
      end
    end
    -- EXPAND on every glow: it anchors the glow element 18% of the icon size outside the icon. For
    -- the Proc glow behind the icon that is what keeps a ring visible around the edge (without it,
    -- the -12.5 offset shrinks the glow to the icon's size and the icon hides it all).
    d.actions = d.actions or {}
    d.actions.init = d.actions.init or {}
    local init = d.actions.init
    local rest = stripExpand(init.custom)
    if not init.do_custom then rest = (rest == SPLIT_GUARDED) and rest or "" end
    init.custom, init.do_custom = EXPAND .. rest, true
    if isModern(d) then modern = modern + 1 else behind = behind + 1 end
  end
end
io.stderr:write(("  ~ %d icons: Proc glow behind the icon; %d Modern displays: button glow outside\n"):format(behind, modern))

-- No queued Heroic Strike / Cleave icons: the queue cue simply hides once you queue.
local QUEUED = { ["Heroic Strike (Fury HUD)"] = true, ["Cleave (Fury HUD)"] = true,
  ["Heroic Strike (Prot HUD)"] = true, ["Cleave (Prot HUD)"] = true }
local keep = {}
for _, d in ipairs(t.c) do
  if QUEUED[d.id] then io.stderr:write(("  - %s removed\n"):format(d.id)) else keep[#keep + 1] = d end
end
for _, d in ipairs(keep) do
  assert(not (d.anchorFrameFrame and QUEUED[d.anchorFrameFrame:gsub("^WeakAuras:", "")]), d.id .. " is anchored to a removed icon")
end
for _, d in ipairs({ t.d, unpack(keep) }) do
  if d.controlledChildren then
    local cc = {}
    for _, id in ipairs(d.controlledChildren) do if not QUEUED[id] then cc[#cc + 1] = id end end
    d.controlledChildren = cc
  end
end
t.c = keep

local out = encode(t)
assert(#decode(out).c == #t.c, "round trip failed")
io.stderr:write(("ok: %s, %d chars\n"):format(t.d.id, #out))
io.write(out)
