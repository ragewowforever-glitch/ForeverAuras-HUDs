-- Usage: luajit merge.lua <libdir> <fury.txt> <protection.txt> > warrior.txt
-- Puts both spec HUDs under one "Warrior HUD" group. Each spec group keeps its own
-- specialization load option, so only the matching HUD shows.
-- The health and rage bars are shared: the Fury string's bars move up into "Warrior HUD" as
-- "Warrior HUD - Health" / "Warrior HUD - Rage", and the Protection copies are dropped.
local libdir, furyFile, protFile = arg[1], arg[2], arg[3]
strmatch, strsub, strbyte, strchar, tinsert, tremove, wipe = string.match, string.sub, string.byte, string.char, table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
dofile(libdir .. "/LibStub.lua"); dofile(libdir .. "/LibDeflate.lua"); dofile(libdir .. "/LibSerialize.lua")
local LD, LS = LibStub("LibDeflate"), LibStub("LibSerialize")
local function decode(s) local ok, t = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(s:match("^!WA:2!(%S+)")))); assert(ok, "decode failed"); return t end
local function encode(t) return "!WA:2!" .. LD:EncodeForPrint(LD:CompressDeflate(LS:SerializeEx({ errorOnUnserializableType = false }, t), { level = 9 })) end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copy(x) end return r end

local ID = "Warrior HUD"
-- Stable uid so re-importing updates the same group.
local UID = "WarriorHUD01"
local specs = { decode(io.open(furyFile):read("*a")), decode(io.open(protFile):read("*a")) }

local top = copy(specs[1].d)
top.id, top.uid, top.parent = ID, UID, nil
top.load = { use_class = true, class = { single = "WARRIOR", multi = {} }, size = { multi = {} } }
top.xOffset, top.yOffset = specs[1].d.xOffset, specs[1].d.yOffset
top.controlledChildren = {}

-- Shared bars: taken from the Fury string, dropped from both spec groups.
local SHARED = { Health = true, Rage = true }
local shared = {}
for si, s in ipairs(specs) do
  local prefix = si == 1 and "Fury HUD - " or "Prot HUD - "
  local kept = {}
  for _, d in ipairs(s.c) do
    local kind = d.id:sub(1, #prefix) == prefix and d.id:sub(#prefix + 1)
    if kind and SHARED[kind] and d.parent == s.d.id then
      if si == 1 then
        d.id, d.parent = ID .. " - " .. kind, ID
        local load = d.load or {}
        load.use_forever_spec, load.forever_spec = nil, nil
        d.load = load
        shared[#shared + 1] = d
      end
      for i, n in ipairs(s.d.controlledChildren) do
        if n == prefix .. kind then table.remove(s.d.controlledChildren, i); break end
      end
    else
      kept[#kept + 1] = d
    end
  end
  s.c = kept
end
assert(#shared == 2, "expected the Fury health and rage bars")

-- The shared bars sit in their own group, so they can be shown or hidden as one part.
local BARS = ID .. " - Resource Bars"
local barsGroup = copy(specs[1].d)
barsGroup.id, barsGroup.parent, barsGroup.xOffset, barsGroup.yOffset = BARS, ID, 0, 0
barsGroup.controlledChildren, barsGroup.conditions = {}, {}
barsGroup.load = { size = { multi = {} } }
local children, seen = { barsGroup }, { [ID] = true, [BARS] = true }
top.controlledChildren[#top.controlledChildren + 1] = BARS
for _, d in ipairs(shared) do
  d.parent = BARS
  barsGroup.controlledChildren[#barsGroup.controlledChildren + 1] = d.id
  seen[d.id] = true
  children[#children + 1] = d
end
for _, s in ipairs(specs) do
  assert(s.d.xOffset == top.xOffset and s.d.yOffset == top.yOffset, "spec HUDs must share a position")
  s.d.parent = ID
  s.d.xOffset, s.d.yOffset = 0, 0
  top.controlledChildren[#top.controlledChildren + 1] = s.d.id
  for _, d in ipairs({ s.d, unpack(s.c) }) do
    assert(not seen[d.id], "duplicate id " .. d.id); seen[d.id] = true
    children[#children + 1] = d
  end
end

-- Every aura gets its own uid, derived from its id so it stays the same on every rebuild.
-- The spec strings were generated with the same uid sequence, so Fury and Protection
-- auras collided (Sunder Armor (Prot HUD) had the Fury group's uid).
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
local uids = { [top.uid] = top.id }
for _, d in ipairs(children) do
  d.uid = stableUid(d.id)
  assert(not uids[d.uid], "uid collision: " .. d.id .. " and " .. tostring(uids[d.uid]))
  uids[d.uid] = d.id
end

local out = encode({ m = "d", d = top, c = children, v = 2000, s = specs[1].s })
local back = decode(out)
assert(back.d.id == ID and #back.c == #children, "round trip failed")
io.stderr:write(("ok: %s, %d auras (%s), %d chars\n"):format(ID, #children, table.concat(top.controlledChildren, ", "), #out))
io.write(out)
