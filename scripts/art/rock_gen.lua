-- Asteroid break-up: a brief crack flash, angular slate shards and gravel flung outward,
-- and a see-through grey-brown dust cloud. Globals: CFG = {out, size, scale, seed, durations, shards, gravel}
local function col(h, a) return Color{r=tonumber(h:sub(1,2),16), g=tonumber(h:sub(3,4),16), b=tonumber(h:sub(5,6),16), a=a or 255} end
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
local function ease(t) return 1 - (1 - math.min(math.max(t, 0), 1)) ^ 2.2 end

local WHITE, GOLD, AMBER, COPPER = col("F3EBDD"), col("FFE6A0"), col("EDB64B"), col("BF883D")
local EDGE, LIGHT, MID, DARK, SHADOW = col("B8B6AE"), col("92969C"), col("5D626D"), col("323846"), col("171C2A")
local DUST = {"92969C", "654325", "5D626D", "442D18"}

local S = CFG.size
local K = CFG.scale or 1
local NF = #CFG.durations
local cx, cy = S / 2 - 0.5, S / 2 - 0.5
local spr = Sprite(S, S, ColorMode.RGB)
for i = 2, NF do spr:newEmptyFrame() end
spr.layers[1].name = "rock"

local shards = {}
for k = 1, CFG.shards do
  local a = (k / CFG.shards) * 2 * math.pi + (hash(k, 1, 3) - 0.5) * 0.9
  local verts = {}
  local nv = 3 + math.floor(hash(k, 2, 3) * 3)
  local r = (2.2 + hash(k, 3, 3) * 3.2) * K
  for v = 1, nv do
    local va = (v / nv) * 2 * math.pi + (hash(k, v, 4) - 0.5) * 1.2
    verts[v] = {va, r * (0.55 + hash(k, v, 5) * 0.45)}
  end
  shards[k] = {a = a, d0 = (2 + hash(k, 4, 3) * 5) * K, v = (9 + hash(k, 5, 3) * 13) * K,
    spin = (hash(k, 6, 3) - 0.5) * 1.6, rot = hash(k, 7, 3) * 6.28, verts = verts,
    life = NF - 2 + math.floor(hash(k, 8, 3) * 3), ore = hash(k, 9, 3) < 0.35}
end
local gravel = {}
for k = 1, CFG.gravel do
  gravel[k] = {a = hash(k, 1, 7) * 6.28, v = (12 + hash(k, 2, 7) * 18) * K, c = hash(k, 3, 7),
    life = 3 + math.floor(hash(k, 4, 7) * (NF - 3))}
end

local function inside(px, py, poly)
  local inn = false
  local j = #poly
  for i = 1, #poly do
    local xi, yi, xj, yj = poly[i][1], poly[i][2], poly[j][1], poly[j][2]
    if ((yi > py) ~= (yj > py)) and (px < (xj - xi) * (py - yi) / (yj - yi) + xi) then inn = not inn end
    j = i
  end
  return inn
end

for f = 1, NF do
  local img = Image(S, S, ColorMode.RGB)
  local t = (f - 1) / (NF - 1)
  local function put(x, y, c)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 0 and y >= 0 and x < S and y < S then img:drawPixel(x, y, c) end
  end

  -- Dust: expands then thins out; a checker mask plus torn noise keeps it see-through.
  if f >= 2 then
    local dr = (6 + 14 * ease((f - 2) / (NF - 2))) * K
    local thin = (f - 2) / (NF - 2)
    for y = 0, S - 1 do
      for x = 0, S - 1 do
        local dx, dy = x - cx, y - cy - thin * 2 * K
        local d = math.sqrt(dx * dx + dy * dy) / (dr * (0.75 + 0.5 * vnoise(x, y, 3 * K, 21)))
        if d < 1 then
          local n = vnoise(x, y + f * K, 2.4 * K, 22)
          local keep = n > 0.12 + thin * 0.5 + d * 0.12
          if keep and (thin < 0.45 or (x + y) % 2 == 0) then
            local shade = (1 - d) * 0.6 + n * 0.6 - (dx + dy) / dr * 0.15
            local h = shade > 0.75 and DUST[1] or shade > 0.5 and DUST[2] or shade > 0.3 and DUST[3] or DUST[4]
            put(x, y, col(h, thin < 0.5 and 170 or 120))
          end
        end
      end
    end
  end

  -- Shards: rotated polygons lit from the top-left, with an occasional amber mineral vein.
  for k, s in ipairs(shards) do
    if f <= s.life then
      local e = ease(t * 1.4)
      local px = cx + math.cos(s.a) * (s.d0 + s.v * e)
      local py = cy + math.sin(s.a) * (s.d0 + s.v * e) + (f - 1) * 0.25 * K
      local shrink = f > s.life - 2 and 0.6 or 1
      if f == 1 then px, py, shrink = cx + math.cos(s.a) * s.d0 * 0.5, cy + math.sin(s.a) * s.d0 * 0.5, 1 end
      local rot = s.rot + s.spin * (f - 1)
      local poly = {}
      local minx, miny, maxx, maxy = S, S, 0, 0
      for v, p in ipairs(s.verts) do
        local vx, vy = px + math.cos(p[1] + rot) * p[2] * shrink, py + math.sin(p[1] + rot) * p[2] * shrink
        poly[v] = {vx, vy}
        minx, miny = math.min(minx, vx), math.min(miny, vy)
        maxx, maxy = math.max(maxx, vx), math.max(maxy, vy)
      end
      for y = math.floor(miny), math.ceil(maxy) do
        for x = math.floor(minx), math.ceil(maxx) do
          if inside(x + 0.5, y + 0.5, poly) then
            local edge = not inside(x - 0.5, y + 0.5, poly) or not inside(x + 0.5, y - 0.5, poly)
            local under = not inside(x + 1.5, y + 0.5, poly) or not inside(x + 0.5, y + 1.5, poly)
            local c = MID
            if edge then c = f <= 2 and GOLD or EDGE elseif under then c = SHADOW
            elseif (x - px) + (y - py) < 0 then c = LIGHT end
            if s.ore and not edge and not under and hash(x, y, k) < 0.18 then c = f <= 3 and AMBER or COPPER end
            if f >= NF - 1 and not edge then c = under and SHADOW or DARK end
            put(x, y, c)
          end
        end
      end
    end
  end

  -- Gravel: single pixels flung past the shards.
  if f >= 2 then
    for k, g in ipairs(gravel) do
      if f <= g.life then
        local e = ease(t * 1.2)
        local c = g.c < 0.3 and COPPER or g.c < 0.7 and LIGHT or MID
        if f <= 2 and g.c < 0.5 then c = AMBER end
        put(cx + math.cos(g.a) * (3 * K + g.v * e), cy + math.sin(g.a) * (3 * K + g.v * e), c)
      end
    end
  end

  -- Crack flash: jagged hot lines on the first frame only, no fireball.
  if f == 1 then
    for k = 1, 5 do
      local a = k / 5 * 6.28 + hash(k, 1, 13)
      local len = (7 + hash(k, 2, 13) * 5) * K
      for step = 0, len do
        local jit = (hash(k, step, 14) - 0.5) * 1.6
        local x = cx + math.cos(a) * step - math.sin(a) * jit
        local y = cy + math.sin(a) * step + math.cos(a) * jit
        put(x, y, step < len * 0.45 and WHITE or GOLD)
      end
    end
    for dy = -1, 1 do for dx = -1, 1 do put(cx + dx, cy + dy, WHITE) end end
  elseif f == 2 then
    for dy = -1, 1 do for dx = -1, 1 do if dx == 0 or dy == 0 then put(cx + dx, cy + dy, AMBER) end end end
  end

  spr:newCel(spr.layers[1], f, img, Point(0, 0))
  spr.frames[f].duration = CFG.durations[f] / 1000
end
spr:saveAs(CFG.out)
print("ok " .. CFG.out)
