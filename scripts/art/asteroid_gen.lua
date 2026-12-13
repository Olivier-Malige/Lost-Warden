-- Asteroid hulls: faceted slate rocks lit from the top left, with craters and a few amber veins that
-- match the rock break-up (rock_gen.lua). One frame per variant, laid out as a horizontal sheet.
-- Globals: CFG = {sheet, source, size, radius, rough, squash, ramp, cells, variants, seed, craters, crater_scale, bold_craters, veins, dark, span}
local function col(h) return Color{r=tonumber(h:sub(1,2),16), g=tonumber(h:sub(3,4),16), b=tonumber(h:sub(5,6),16)} end
local function hash(x, y, s)
  local n = math.sin(x * 127.1 + y * 311.7 + (s + CFG.seed) * 74.7) * 43758.5453
  return n - math.floor(n)
end

-- Lost Warden 64 entries only (docs/color_palette.md): Void outline, the slate ramp from Recess to
-- Silver Plate, then a muted bronze vein ramp.
local OUTLINE = col("06070C")
local RAMP = {col("171C2A"), col("222735"), col("323846"), col("464A52"), col("5D626D"), col("74777D"), col("92969C")}
local COPPER, AMBER, GOLD = col("654325"), col("9E6B2D"), col("BF883D")
if CFG.ramp then
	RAMP = {}
	for _, h in ipairs(CFG.ramp) do RAMP[#RAMP + 1] = col(h) end
end
local LIGHT = {-0.62, -0.68, 0.55}
local len = math.sqrt(LIGHT[1] ^ 2 + LIGHT[2] ^ 2 + LIGHT[3] ^ 2)
LIGHT = {LIGHT[1] / len, LIGHT[2] / len, LIGHT[3] / len}

local S, R, N = CFG.size, CFG.radius, CFG.variants
local spr = Sprite(S, S, ColorMode.RGB)
for i = 2, N do spr:newEmptyFrame() end
spr.layers[1].name = "rock"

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

local function inside(px, py, poly)
  local inn, j = false, #poly
  for i = 1, #poly do
    local xi, yi, xj, yj = poly[i][1], poly[i][2], poly[j][1], poly[j][2]
    if ((yi > py) ~= (yj > py)) and (px < (xj - xi) * (py - yi) / (yj - yi) + xi) then inn = not inn end
    j = i
  end
  return inn
end

for v = 1, N do
  local cx, cy = S / 2 - 0.5, S / 2 - 0.5
  -- Silhouette: a jittered polygon gives flat facets and a few chipped corners.
  local poly = {}
  local nv = 9 + math.floor(hash(v, 1, 1) * 4)
  local spin = hash(v, 2, 1) * 6.28
  for k = 1, nv do
    local a = spin + (k / nv) * 6.2832 + (hash(v, k, 2) - 0.5) * 0.35
    local r = R * (1 - CFG.rough + hash(v, k, 3) * CFG.rough)
    poly[k] = {cx + math.cos(a) * r, cy + math.sin(a) * r * (1 - CFG.squash + hash(v, 3, 1) * CFG.squash)}
  end
  local craters = {}
  for k = 1, CFG.craters do
    local a = hash(v, k, 6) * 6.28
    local d = R * (0.15 + hash(v, k, 7) * 0.5)
    craters[k] = {cx + math.cos(a) * d, cy + math.sin(a) * d, R * (0.13 + hash(v, k, 8) * 0.12) * (CFG.crater_scale or 1)}
  end

  -- Height field: a dome, low rolling bumps and crater bowls with raised lips. Normals come from its
  -- slope, so light falls on real relief instead of a smooth ball.
  local height = {}
  for y = -1, S do
    height[y] = {}
    for x = -1, S do
      local dx, dy = (x - cx) / R, (y - cy) / R
      local h = math.sqrt(math.max(0, 1.1 - dx * dx - dy * dy)) * R * 0.6
      h = h + (vnoise(x, y, R * 0.45, v) - 0.5) * R * 0.16 + (vnoise(x, y, R * 0.2, v + 7) - 0.5) * R * 0.04
      for _, c in ipairs(craters) do
        local d = math.sqrt((x - c[1]) ^ 2 + (y - c[2]) ^ 2) / c[3]
        if d < 1 then h = h - (1 - d * d) * c[3] * 0.55
        elseif d < 1.5 then h = h + (1.5 - d) * c[3] * 0.25 end
      end
      height[y][x] = h
    end
  end
  local shade = {}
  for y = 0, S - 1 do
    shade[y] = {}
    for x = 0, S - 1 do
      if inside(x + 0.5, y + 0.5, poly) then
        local nx, ny, nz = height[y][x - 1] - height[y][x + 1], height[y - 1][x] - height[y + 1][x], 2.0
        local l = math.sqrt(nx * nx + ny * ny + nz * nz)
        local lit = (nx * LIGHT[1] + ny * LIGHT[2] + nz * LIGHT[3]) / l
        local step = math.floor((lit - CFG.dark) / CFG.span * #RAMP) + 1
        shade[y][x] = math.max(1, math.min(#RAMP, step))
      end
    end
  end
  -- Majority pass: drops single-pixel speckles so the shading stays in clean bands.
  for y = 1, S - 2 do
    for x = 1, S - 2 do
      local s = shade[y][x]
      if s then
        local same, counts = 0, {}
        for _, o in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
          local n = shade[y + o[2]][x + o[1]]
          if n then
            counts[n] = (counts[n] or 0) + 1
            if n == s then same = same + 1 end
          end
        end
        if same == 0 then
          local best, bestc = s, 0
          for n, c in pairs(counts) do if c > bestc then best, bestc = n, c end end
          shade[y][x] = best
        end
      end
    end
  end

  -- Plates: the rock splits into a few chunky faces, each a ramp step lighter or darker, with dark seams
  -- between them, so it reads as hand-cut pixel art rather than a smooth render.
  local seeds, seam = {}, {}
  for k = 1, (CFG.cells or 0) do
    local a, d = hash(v, k, 14) * 6.28, R * (0.2 + hash(v, k, 15) * 0.7)
    seeds[k] = {cx + math.cos(a) * d, cy + math.sin(a) * d, math.floor(hash(v, k, 16) * 3) - 1}
  end
  if #seeds > 1 then
    for y = 0, S - 1 do
      seam[y] = {}
      for x = 0, S - 1 do
        if shade[y][x] then
          local best, second, owner = 1e9, 1e9, 1
          for k, sd in ipairs(seeds) do
            local d = math.sqrt((x - sd[1]) ^ 2 + (y - sd[2]) ^ 2)
            if d < best then best, second, owner = d, best, k elseif d < second then second = d end
          end
          shade[y][x] = math.max(1, math.min(#RAMP, shade[y][x] + seeds[owner][3]))
          seam[y][x] = second - best < 0.9
        end
      end
    end
  end

  -- Bold craters, stamped over the plates: a dark floor shadowed under the lit-side wall, the far wall lit in a
  -- crescent, a bright lip on the lit side and a shadowed lip opposite.
  if CFG.bold_craters then
    for _, c in ipairs(craters) do
      for y = 0, S - 1 do
        for x = 0, S - 1 do
          if shade[y][x] then
            local ex, ey = (x - c[1]) / c[3], (y - c[2]) / c[3]
            local d = math.sqrt(ex * ex + ey * ey)
            local facing = -(ex * LIGHT[1] + ey * LIGHT[2]) / math.max(d, 0.01)
            if d < 1 then
              shade[y][x] = (facing > 0.3 and d > 0.5) and #RAMP or ((facing < -0.2 and d > 0.4) and 1 or 2)
              if seam[y] then seam[y][x] = false end
            elseif d < 1.45 then
              shade[y][x] = facing < -0.2 and #RAMP or (facing > 0.4 and 2 or shade[y][x])
              if seam[y] then seam[y][x] = false end
            end
          end
        end
      end
    end
  end

  local img = Image(S, S, ColorMode.RGB)
  for y = 0, S - 1 do
    for x = 0, S - 1 do
      if shade[y][x] then
        local s = shade[y][x]
        -- The lit edge stays two steps under the brightest face, so the border reads dark and never glows.
        local edge = not (shade[y - 1] and shade[y - 1][x]) or not shade[y][x - 1]
        if edge then s = math.min(s, #RAMP - 2) end
        if seam[y] and seam[y][x] then s = math.max(1, s - 2) end
        img:drawPixel(x, y, RAMP[s])
      elseif (shade[y - 1] and shade[y - 1][x]) or (shade[y + 1] and shade[y + 1][x]) or shade[y][x - 1] or shade[y][x + 1] then
        img:drawPixel(x, y, OUTLINE)
      end
    end
  end
  -- Amber veins: short cracks that run across the lit faces, glinting where they catch the light.
  for k = 1, CFG.veins do
    local a = hash(v, k, 9) * 6.28
    local px, py = cx + math.cos(a) * R * 0.45 * hash(v, k, 10), cy + math.sin(a) * R * 0.45 * hash(v, k, 10)
    local dir = hash(v, k, 11) * 6.28
    local steps = math.floor(R * (0.35 + hash(v, k, 12) * 0.3))
    for i = 0, steps do
      local x, y = math.floor(px + 0.5), math.floor(py + 0.5)
      local s = shade[y] and shade[y][x]
      if s and s > 1 then
        local glint = s >= #RAMP - 2 and i % 3 == 0
        img:drawPixel(x, y, glint and GOLD or (s >= 4 and AMBER or COPPER))
      end
      dir = dir + (hash(v, k * 31 + i, 13) - 0.5) * 0.45
      px, py = px + math.cos(dir), py + math.sin(dir)
    end
  end
  spr:newCel(spr.layers[1], v, img, Point(0, 0))
end
spr:saveAs(CFG.source)
local sheet = Image(S * N, S, ColorMode.RGB)
for v = 1, N do sheet:drawImage(spr.layers[1]:cel(v).image, Point((v - 1) * S, 0)) end
sheet:saveAs(CFG.sheet)
print("ok " .. N)
