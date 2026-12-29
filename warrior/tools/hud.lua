-- Usage: luajit hud.lua <libdir> <in.txt> [dump|recolor] > out
local libdir, infile, mode = arg[1], arg[2], arg[3] or "dump"
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LibDeflate, LibSerialize = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s)
  local ok, t = LibSerialize:Deserialize(LibDeflate:DecompressDeflate(LibDeflate:DecodeForPrint(s:match("^!WA:2!(.+)$"))))
  assert(ok, "decode failed"); return t
end
local function encode(t)
  return "!WA:2!" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(LibSerialize:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 }))
end
local t = decode(io.open(infile):read("*a"):gsub("%s+$", ""))
local function c4(c) return c and ("{%.2f, %.2f, %.2f, %.2f}"):format(c[1], c[2], c[3], c[4] or 1) or "nil" end
-- Green health and red rage (60% of pure) on a flat white texture.
-- Toned down 40% from pure (0, 1, 0) / (1, 0, 0).
local BRIGHT = { Health = { 0, 0.6, 0, 1 }, Rage = { 0.6, 0, 0, 1 } }
local TEXTURE = { Health = "Clean", Rage = "Clean" }
for _, d in ipairs(t.c) do
  if d.triggers and d.triggers[1] and d.triggers[1].trigger.type == "secretAura" then
    -- Modern aura list: no duration text, keep stack count and swipe.
    if mode == "recolor" then d.blizzardAuraDisplay = d.blizzardAuraDisplay or {}; d.blizzardAuraDisplay.duration = false end
    io.stderr:write(("%s: duration text %s, stacks %s\n"):format(d.id, tostring(d.blizzardAuraDisplay and d.blizzardAuraDisplay.duration), tostring(d.blizzardAuraDisplay and d.blizzardAuraDisplay.stacks)))
  end
  if d.regionType == "aurabar" then
    local kind = d.id:match("Health") and "Health" or d.id:match("Rage") and "Rage"
    if mode == "recolor" and kind then
      -- Pure white texture so the colour shows at full strength ("Clean" is a grey gradient, about 75% bright).
      d.barColor, d.texture = BRIGHT[kind], TEXTURE[kind]
      d.textureSource, d.textureInput = "Picker", "Interface\\AddOns\\ForeverAuras\\Media\\Textures\\Square_FullWhite"
      -- Elements draw in list order: the background must come before the fill (foreground), or
      -- its 60% black is drawn over the colour and the bar looks dim. Swap them if needed.
      local bg, fg
      for i, sr in ipairs(d.subRegions or {}) do
        if sr.type == "subbackground" then bg = i elseif sr.type == "subforeground" then fg = i end
      end
      if bg and fg and fg < bg then d.subRegions[bg], d.subRegions[fg] = d.subRegions[fg], d.subRegions[bg] end
      -- Out-of-combat fade (40%), like the icons: trigger 2 is the in-combat check.
      local combat
      for k, tr in ipairs(d.triggers) do if tr.trigger.event == "Conditions" and tr.trigger.use_incombat then combat = k end end
      local has = false
      for _, c in ipairs(d.conditions or {}) do
        if c.check and c.check.variable == "show" and c.check.value == 0 then has = true end
      end
      if combat and not has then
        d.conditions = d.conditions or {}
        d.conditions[#d.conditions + 1] = { check = { trigger = combat, variable = "show", value = 0 },
          changes = { { property = "alpha", value = 0.4 } } }
      end
    end
    io.stderr:write(("%s: bar %s, background %s, texture %s\n"):format(d.id, c4(d.barColor), c4(d.backgroundColor), tostring(d.texture)))
  end
end
if mode == "recolor" then
  local out = encode(t)
  local back = decode(out)
  assert(back.d.id == t.d.id and #back.c == #t.c, "round trip failed")
  io.stderr:write(("ok: %s, %d children, %d chars\n"):format(t.d.id, #back.c, #out))
  io.write(out)
end
