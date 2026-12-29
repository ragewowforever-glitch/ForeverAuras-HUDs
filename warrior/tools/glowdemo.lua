-- Usage: luajit glowdemo.lua <libdir> <warrior/import.txt> > glow-demo/import.txt
-- "Warrior HUD Glow Demo": a grid of always-on sample icons, one per glow style, thickness and
-- speed, each labeled underneath, to pick a glow for the HUD. Built from the HUD's own icon and
-- group templates. Delete it in /fa when done.
local libdir, infile = arg[1], arg[2]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local src = decode(io.open(infile):read("*a"))
local iconT, groupT, textT
for _, d in ipairs(src.c) do
  if d.id == "Whirlwind (Fury HUD)" then iconT = d end
  if d.id == "Fury HUD - Ability Lane" then groupT = d end
  for _, s in ipairs(d.subRegions or {}) do if s.type == "subtext" and not textT then textT = s end end
end
assert(iconT and groupT and textT, "templates missing")

local YELLOW, RED, TURQ = { 1, 0.82, 0, 1 }, { 1, 0.15, 0.1, 1 }, { 0.1, 0.95, 0.85, 1 }
-- Each row: label, glow settings. Labels say what you'd ask for.
local ROWS = {
  { "Pixel, by thickness", {
    { "Pixel 1px", { glowType = "Pixel", glowThickness = 1 } },
    { "Pixel 2px (now)", { glowType = "Pixel", glowThickness = 2 } },
    { "Pixel 3px", { glowType = "Pixel", glowThickness = 3 } },
    { "Pixel 4px", { glowType = "Pixel", glowThickness = 4 } },
    { "Pixel 5px", { glowType = "Pixel", glowThickness = 5 } },
  } },
  { "Pixel, by line count / length (3px)", {
    { "4 long", { glowType = "Pixel", glowThickness = 3, glowLines = 4, glowLength = 20 } },
    { "8 medium", { glowType = "Pixel", glowThickness = 3, glowLines = 8, glowLength = 10 } },
    { "12 short", { glowType = "Pixel", glowThickness = 3, glowLines = 12, glowLength = 6 } },
    { "16 dots", { glowType = "Pixel", glowThickness = 3, glowLines = 16, glowLength = 3 } },
    { "3px + border", { glowType = "Pixel", glowThickness = 3, glowBorder = true } },
  } },
  { "Pixel, by speed (3px)", {
    { "Very slow", { glowType = "Pixel", glowThickness = 3, glowFrequency = 0.08 } },
    { "Slow", { glowType = "Pixel", glowThickness = 3, glowFrequency = 0.15 } },
    { "Normal (now)", { glowType = "Pixel", glowThickness = 3, glowFrequency = 0.25 } },
    { "Fast", { glowType = "Pixel", glowThickness = 3, glowFrequency = 0.5 } },
    { "Very fast", { glowType = "Pixel", glowThickness = 3, glowFrequency = 1 } },
  } },
  { "Button glow (old) and Proc glow", {
    { "Button", { glowType = "buttonOverlay", glowFrequency = 0.25 } },
    { "Button slow", { glowType = "buttonOverlay", glowFrequency = 0.12 } },
    { "Proc + burst", { glowType = "Proc", glowStartAnim = true, glowDuration = 1 } },
    { "Proc", { glowType = "Proc", glowStartAnim = false, glowDuration = 1 } },
    { "Proc slow", { glowType = "Proc", glowStartAnim = false, glowDuration = 2 } },
  } },
  { "Autocast shine (sparkles)", {
    { "Shine 1x", { glowType = "ACShine", glowScale = 1, glowLines = 8 } },
    { "Shine 1.5x", { glowType = "ACShine", glowScale = 1.5, glowLines = 8 } },
    { "Shine 2x", { glowType = "ACShine", glowScale = 2, glowLines = 8 } },
    { "Shine 4 dots", { glowType = "ACShine", glowScale = 1.5, glowLines = 4 } },
    { "Shine fast", { glowType = "ACShine", glowScale = 1.5, glowLines = 8, glowFrequency = 0.5 } },
  } },
  { "Colours (Pixel 3px)", {
    { "Red", { glowType = "Pixel", glowThickness = 3, color = RED } },
    { "Yellow", { glowType = "Pixel", glowThickness = 3, color = YELLOW } },
    { "Turquoise", { glowType = "Pixel", glowThickness = 3, color = TURQ } },
    { "Turq. Proc", { glowType = "Proc", glowStartAnim = true, glowDuration = 1, color = TURQ } },
    { "Red shine", { glowType = "ACShine", glowScale = 1.5, glowLines = 8, color = RED } },
  } },
}

local ROOT = "Warrior HUD Glow Demo"
local ICON, DX, DY = 44, 92, 78
local top = copy(groupT)
top.id, top.uid, top.parent, top.controlledChildren = ROOT, "WarriorHUDGlowDemo01", nil, {}
top.xOffset, top.yOffset = 0, 120
top.load = { size = { multi = {} } }
top.conditions = {}

local children, n = {}, 0
local cols = #ROWS[1][2]
for r, row in ipairs(ROWS) do
  local y = (#ROWS + 1) / 2 * DY - r * DY
  -- Row title on the left.
  local title = copy(iconT)
  title.id = ("%s: %d %s"):format(ROOT, r, row[1])
  title.parent, title.xOffset, title.yOffset, title.width, title.height = ROOT, -((cols + 1) / 2) * DX - 70, y, 1, 1
  title.triggers = { { trigger = { type = "unit", event = "Conditions", unit = "player" }, untrigger = {} }, activeTriggerMode = -10 }
  title.conditions, title.actions = {}, { init = {}, start = {}, finish = {} }
  title.load = { size = { multi = {} } }
  title.iconSource, title.displayIcon, title.alpha = 0, "Interface\\Icons\\INV_Misc_QuestionMark", 1
  local tt = copy(textT)
  tt.text_text, tt.text_fontSize, tt.text_anchorPoint, tt.text_justify = row[1], 12, "INNER_RIGHT", "RIGHT"
  tt.text_color = { 1, 1, 1, 1 }
  title.subRegions = { tt }
  title.desaturate, title.color = false, { 1, 1, 1, 0 }
  children[#children + 1] = title; top.controlledChildren[#top.controlledChildren + 1] = title.id
  for c, cell in ipairs(row[2]) do
    local label, g = cell[1], cell[2]
    local d = copy(iconT)
    d.id = ("%s: %d.%d %s"):format(ROOT, r, c, label)
    d.parent = ROOT
    d.xOffset, d.yOffset = (c - (cols + 1) / 2) * DX, y
    d.width, d.height = ICON, ICON
    d.triggers = { { trigger = { type = "unit", event = "Conditions", unit = "player" }, untrigger = {} }, activeTriggerMode = -10 }
    d.conditions, d.actions = {}, { init = {}, start = {}, finish = {} }
    d.load = { size = { multi = {} } }
    d.iconSource, d.displayIcon = 0, "Interface\\Icons\\Ability_Rogue_Ambush"
    d.alpha, d.desaturate, d.color = 1, false, { 1, 1, 1, 1 }
    local subs = {}
    for _, s in ipairs(iconT.subRegions or {}) do if s.type ~= "subglow" and s.type ~= "subtext" then subs[#subs + 1] = copy(s) end end
    local glow = { type = "subglow", glow = true, useGlowColor = true, glowColor = copy(g.color or YELLOW),
      glowType = g.glowType, glowLines = g.glowLines or 8, glowFrequency = g.glowFrequency or 0.25,
      glowDuration = g.glowDuration or 1, glowLength = g.glowLength or 10, glowThickness = g.glowThickness or 1,
      glowScale = g.glowScale or 1, glowBorder = g.glowBorder or false, glowXOffset = 0, glowYOffset = 0,
      glowStartAnim = g.glowStartAnim or false }
    subs[#subs + 1] = glow
    local tt = copy(textT)
    tt.text_text, tt.text_fontSize, tt.text_anchorPoint, tt.text_justify = label, 10, "OUTER_BOTTOM", "CENTER"
    tt.text_color = { 1, 1, 1, 1 }
    subs[#subs + 1] = tt
    d.subRegions = subs
    children[#children + 1] = d; top.controlledChildren[#top.controlledChildren + 1] = d.id
    n = n + 1
  end
end

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local function stableUid(id)
  local h1, h2 = 5381, 52711
  for i = 1, #id do local c = id:byte(i); h1 = (h1 * 33 + c) % 4294967296; h2 = (h2 * 31 + c * 7) % 4294967296 end
  local out = {}
  for i = 1, 11 do local h = i <= 6 and h1 or h2; local k = math.floor(h / 64 ^ ((i - 1) % 6)) % 64; out[i] = ALPHABET:sub(k + 1, k + 1) end
  return table.concat(out)
end
local seen = { [top.uid] = true }
for _, d in ipairs(children) do d.uid = stableUid(d.id); assert(not seen[d.uid], "uid collision " .. d.id); seen[d.uid] = true end

local out = encode({ m = "d", d = top, c = children, v = src.v, s = src.s })
assert(decode(out).d.id == ROOT, "round trip failed")
io.stderr:write(("ok: %s, %d samples in %d rows, %d chars\n"):format(ROOT, n, #ROWS, #out))
io.write(out)
