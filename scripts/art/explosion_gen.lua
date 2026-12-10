-- Procedural fireball explosion in Lost Warden 64 colors, saved as one .aseprite source.
-- Run through build_explosions.lua, which sets the global CFG before each dofile:
-- CFG = {out, size, scale, seed, durations, timing, puffs, flash, sparks, ramp, smoke, ring}
local function col(h) return Color{r=tonumber(h:sub(1,2),16), g=tonumber(h:sub(3,4),16), b=tonumber(h:sub(5,6),16)} end
local R = CFG.ramp or {"FFF8E8", "FFE6A0", "FFD35A", "FF9D32", "E15A43", "9C2020", "3A0D14"}
local W, PG, NG, HO, EM, WR, OX = col(R[1]), col(R[2]), col(R[3]), col(R[4]), col(R[5]), col(R[6]), col(R[7])
local SM = CFG.smoke or {"5D626D", "464A52", "323846", "222735"}
local S1, S2, S3, S4 = col(SM[1]), col(SM[2]), col(SM[3]), col(SM[4])
local SEED = CFG.seed or 0
local function hash(x, y, s)
  local n = math.sin(x * 127.1 + y * 311.7 + (s + SEED) * 74.7) * 43758.5453
  return n - math.floor(n)
end
local function vnoise(x, y, sc, s)
  x = x / sc; y = y / sc
  local ix, iy = math.floor(x), math.floor(y)
  local fx, fy = x - ix, y - iy
  fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
  local a, b = hash(ix, iy, s), hash(ix + 1, iy, s)
  local c, d = hash(ix, iy + 1, s), hash(ix + 1, iy + 1, s)
  local top = a + (b - a) * fx
  return top + ((c + (d - c) * fx) - top) * fy
end
local function grow(t) return 1 - (1 - math.min(t, 1)) ^ 3 end

local S = CFG.size
local K = CFG.scale or 1
local NF = #CFG.durations
local PUFFS = CFG.puffs
local spr = Sprite(S, S, ColorMode.RGB)
for i = 2, NF do spr:newEmptyFrame() end
local layer = spr.layers[1]
layer.name = "explosion"
local cx, cy = S / 2 - 0.5, S / 2 + 0.5
local sparks = {}
for k = 1, (CFG.sparks or 10) do sparks[k] = {a = (k / (CFG.sparks or 10)) * 2 * math.pi + hash(k, 1, 9) * 0.6, v = 0.8 + hash(k, 2, 9) * 0.7} end
local FT = CFG.timing or {grow = 4.5, cool = 3, cool_len = 6, collapse = 7, collapse_len = 4, rise = 4, rise_speed = 1.2}

for f = 1, NF do
  local img = Image(S, S, ColorMode.RGB)
  local live = {}
  for i, p in ipairs(PUFFS) do
    local e = grow((f - 1) / FT.grow)
    local cool = math.max(0, (f - FT.cool - p.cd) / FT.cool_len)
    local collapse = math.min(1, math.max(0, (f - FT.collapse - p.sd) / FT.collapse_len))
    local r = p.r * K * (0.35 + 0.65 * e) * (1 - 0.45 * collapse)
    if f == 1 and i > 1 then r = 0 end
    local rise = math.max(0, f - FT.rise) * FT.rise_speed * K
    live[i] = {x = cx + math.cos(p.a) * p.d * K * e, y = cy + math.sin(p.a) * p.d * K * e - rise, r = r, cool = cool, heat = p.heat, collapse = collapse}
  end
  if f == 1 and CFG.flash then
    -- First frame: a hard white star so the hit registers before the fireball blooms.
    local fr, sp = CFG.flash[1] * K, CFG.flash[2] * K
    for y = 0, S - 1 do
      for x = 0, S - 1 do
        local dx, dy = math.abs(x - cx), math.abs(y - cy)
        local d = math.sqrt(dx * dx + dy * dy)
        if d <= fr then img:drawPixel(x, y, d <= fr * 0.6 and W or PG)
        elseif (dx < 1 and dy <= sp) or (dy < 1 and dx <= sp) then img:drawPixel(x, y, dy + dx > sp * 0.7 and NG or W)
        elseif math.abs(dx - dy) < 0.6 and d <= sp * 0.55 then img:drawPixel(x, y, PG) end
      end
    end
  else
    for y = 0, S - 1 do
      for x = 0, S - 1 do
        local best, bq = nil, 2
        for i, q in ipairs(live) do
          if q.r >= 1 then
            local dx, dy = x - q.x, y - q.y
            local wob = 1 + (0.18 + 0.5 * q.cool) * (vnoise(x, y, math.max(2.5, 3 * K), 5 + i) - 0.5)
            local qq = math.sqrt(dx * dx + dy * dy) / (q.r * wob) - (i == 1 and 0.15 or 0)
            if qq < 1 - (i == 1 and 0.15 or 0) and qq < bq then best, bq = q, qq end
          end
        end
        if best then
          local dx, dy = (x - best.x) / best.r, (y - best.y) / best.r
          local lit = 1 - math.sqrt((dx + 0.3) ^ 2 + (dy + 0.35) ^ 2) / 1.35
          local n = vnoise(x, y, math.max(2.5, 3 * K), 31) - 0.5
          local temp = lit + best.heat + n * 0.25 - best.cool * 1.25 + (f == 2 and 0.3 or 0)
          local c
          if CFG.rock and temp < 0.32 then temp = -1 end
          if temp > 0.85 and f <= 4 then c = W
          elseif temp > 0.68 and f <= 6 then c = PG
          elseif temp > 0.5 then c = NG
          elseif temp > 0.32 then c = HO
          elseif temp > 0.15 then c = EM
          elseif temp > 0.0 then c = WR
          elseif temp > -0.12 and best.cool < 0.6 then c = OX
          else
            -- Smoke tears apart along a drifting noise field instead of shrinking as round balls,
            -- and stays see-through so the background reads behind it.
            local tear = vnoise(x, y + f * 1.5 * K, math.max(2.2, 2.6 * K), 40)
            if tear < best.collapse * 0.8 + best.cool * 0.08 then
              c = nil
            else
              local s = lit + n * 0.3
              if s > 0.75 then c = S1 elseif s > 0.4 then c = S2 elseif s > 0.0 then c = S3 else c = S4 end
              local alpha = best.collapse > 0.5 and 110 or (best.collapse > 0 and 150 or 190)
              c = Color{r = c.red, g = c.green, b = c.blue, a = alpha}
            end
          end
          if c and (c == WR or c == OX or c == EM) and best.cool > 0.5 and vnoise(x, y + f * 1.5 * K, math.max(2.2, 2.6 * K), 40) < best.collapse * 0.7 + (best.cool - 0.5) * 0.4 then c = nil end
          if c then img:drawPixel(x, y, c) end
        end
      end
    end
  end
  if f >= 2 and f <= 8 then
    for k, s in ipairs(sparks) do
      if f <= 4 or k % 2 == 0 then
        local dist = (8 + 26 * s.v * grow((f - 1) / 6)) * K
        local px = math.floor(cx + math.cos(s.a) * dist + 0.5)
        local py = math.floor(cy + math.sin(s.a) * dist + 0.5 + (f - 2) * 0.6)
        local c = f <= 3 and W or (f <= 5 and NG or (f <= 6 and HO or EM))
        if px >= 0 and py >= 0 and px < S and py < S and img:getPixel(px, py) == 0 then img:drawPixel(px, py, c) end
        if f <= 5 then
          local bx = px - math.floor(math.cos(s.a) * 1.5 + 0.5)
          local by = py - math.floor(math.sin(s.a) * 1.5 + 0.5)
          if bx >= 0 and by >= 0 and bx < S and by < S and img:getPixel(bx, by) == 0 then img:drawPixel(bx, by, f <= 3 and NG or HO) end
        end
      end
    end
  end
  -- Optional team shockwave: a thin ragged ring that races out and breaks up behind the fireball.
  if CFG.ring and f >= 2 and f <= 2 + CFG.ring.frames - 1 then
    local age = (f - 2) / (CFG.ring.frames - 1)
    local radius = (CFG.ring.start + (CFG.ring.reach - CFG.ring.start) * grow(age)) * K
    local width = math.max(1, CFG.ring.width * (1 - age * 0.6))
    for y = 0, S - 1 do
      for x = 0, S - 1 do
        local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
        if math.abs(d - radius) < width and vnoise(x, y, 2.5 * K, 60 + f) > age * 0.75 then
          local c = age < 0.25 and W or (age < 0.55 and PG or NG)
          if img:getPixel(x, y) == 0 then img:drawPixel(x, y, c) end
        end
      end
    end
  end
  spr:newCel(layer, f, img, Point(0, 0))
  spr.frames[f].duration = CFG.durations[f] / 1000
end
spr:saveAs(CFG.out)
print("ok " .. CFG.out)
