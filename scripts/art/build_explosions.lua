-- Regenerates every shared explosion source and its runtime sheet. Run from the repository root:
--   aseprite -b --script scripts/art/build_explosions.lua
-- Sources land in assets/sources/effects/explosion_<id>.aseprite, single-row sheets in
-- assets/sprites/effects/explosions/explosion_<id>.png. Frame counts must match the durations in
-- data/effects/explosion_<id>.tres. The debris sheet (explosion_debris) is hand-edited, not built here.
-- Power-up blasts (impact_explosion_*, micro_missile_impact_*) are exported next to their weapon sprites.
-- Optional globals: ROOT (repository path, for runs from another folder) and ONLY = {id = true} to
-- rebuild a subset.
local ROOT = ROOT or ""
local FIRE = ROOT .. "scripts/art/explosion_gen.lua"
local ROCK = ROOT .. "scripts/art/rock_gen.lua"
local SRC = ROOT .. "assets/sources/effects/"
local OUT = ROOT .. "assets/sprites/effects/explosions/"
local WEAPONS = ROOT .. "assets/sprites/player/weapons/"

local function export_sheet(src, out)
  local spr = app.open(src)
  local sheet = Image(spr.width * #spr.frames, spr.height, ColorMode.RGB)
  for i = 1, #spr.frames do
    local cel = spr.layers[1]:cel(i)
    if cel then sheet:drawImage(cel.image, Point((i - 1) * spr.width + cel.position.x, cel.position.y)) end
  end
  sheet:saveAs(out)
  spr:close()
end

local function build(id, gen, cfg, out_dir)
  local name = out_dir and id or "explosion_" .. id
  if ONLY and not ONLY[id] then return end
  cfg.out = SRC .. name .. ".aseprite"
  CFG = cfg
  dofile(gen)
  app.activeSprite:close()
  export_sheet(cfg.out, (out_dir or OUT) .. name .. ".png")
end

local M_PUFFS = {
  {a=0,    d=0,  r=14, heat=0.15, cd=0, sd=0},
  {a=-2.3, d=11, r=9,  heat=0.05, cd=0, sd=1},
  {a=-0.7, d=12, r=9,  heat=0.0,  cd=1, sd=0},
  {a=0.6,  d=12, r=8,  heat=-0.05,cd=1, sd=-1},
  {a=1.7,  d=11, r=9,  heat=-0.05,cd=0, sd=1},
  {a=2.8,  d=12, r=8,  heat=0.0,  cd=1, sd=0},
  {a=-1.5, d=15, r=7,  heat=-0.1, cd=2, sd=2},
}
local S_PUFFS = {
  {a=0,    d=0,  r=14, heat=0.15, cd=0, sd=0},
  {a=-2.2, d=11, r=10, heat=0.05, cd=0, sd=0},
  {a=-0.4, d=12, r=9,  heat=0.0,  cd=1, sd=-1},
  {a=1.6,  d=11, r=10, heat=-0.05,cd=0, sd=1},
}
local L_PUFFS = {}
for _, p in ipairs(M_PUFFS) do L_PUFFS[#L_PUFFS + 1] = p end
L_PUFFS[#L_PUFFS + 1] = {a=-2.9, d=19, r=8, heat=-0.1, cd=2, sd=1}
L_PUFFS[#L_PUFFS + 1] = {a=0.2,  d=20, r=8, heat=-0.1, cd=2, sd=2}
L_PUFFS[#L_PUFFS + 1] = {a=2.2,  d=19, r=7, heat=-0.15,cd=3, sd=0}
L_PUFFS[#L_PUFFS + 1] = {a=-0.9, d=21, r=6, heat=-0.15,cd=3, sd=3}
local PLAYER_PUFFS = {
  {a=0,    d=0,  r=13, heat=0.25, cd=0, sd=0},
  {a=-2.4, d=11, r=9,  heat=0.1,  cd=0, sd=1},
  {a=-0.8, d=12, r=8,  heat=0.05, cd=1, sd=0},
  {a=0.7,  d=12, r=8,  heat=0.0,  cd=1, sd=-1},
  {a=2.0,  d=11, r=9,  heat=0.0,  cd=0, sd=1},
  {a=3.0,  d=13, r=7,  heat=-0.05,cd=1, sd=2},
}
local S_TIMING = {grow = 3, cool = 2, cool_len = 3.5, collapse = 4, collapse_len = 3, rise = 3, rise_speed = 1.6}
local S_DUR = {30, 40, 40, 50, 50, 50, 60, 60}

build("s", FIRE, {size = 32, scale = 0.5, seed = 3, flash = {5, 11}, sparks = 6,
  durations = S_DUR, timing = S_TIMING, puffs = S_PUFFS})
build("m", FIRE, {size = 64, flash = {5, 12}, sparks = 10,
  durations = {40, 40, 50, 50, 60, 60, 60, 70, 70, 80, 90},
  timing = {grow = 4.5, cool = 3, cool_len = 5.5, collapse = 6, collapse_len = 4, rise = 4, rise_speed = 1.4},
  puffs = M_PUFFS})
build("l", FIRE, {size = 128, scale = 1.75, seed = 7, flash = {6, 14}, sparks = 16,
  durations = {40, 40, 50, 50, 60, 60, 60, 70, 70, 70, 80, 80, 90, 100},
  timing = {grow = 5.5, cool = 4, cool_len = 6.5, collapse = 8, collapse_len = 5, rise = 5, rise_speed = 1.0},
  puffs = L_PUFFS})
build("energy", FIRE, {size = 40, scale = 0.6, seed = 5, flash = {5, 12}, sparks = 8,
  ramp = {"FFF8E8", "FFA5C6", "F05A9D", "C9477B", "963758", "61263F", "35182C"},
  smoke = {"8C619B", "60436E", "3C2A4D", "21182E"},
  durations = S_DUR, timing = {grow = 3, cool = 2, cool_len = 3.5, collapse = 3.5, collapse_len = 2.5, rise = 9, rise_speed = 0},
  puffs = S_PUFFS})
build("rock", ROCK, {size = 56, scale = 1.1, seed = 11, shards = 6, gravel = 12,
  durations = {40, 40, 50, 50, 60, 60, 70, 80}})
build("rock_l", ROCK, {size = 96, scale = 1.5, seed = 17, shards = 10, gravel = 24,
  durations = {40, 40, 50, 50, 60, 60, 70, 70, 80, 90}})
for team, ramp in pairs({
  red = {"FFF8E8", "FF6842", "FF3D45", "C82436", "9C2020", "8F1625", "3A0D14"},
  blue = {"FFF8E8", "7AD9FF", "42B8FF", "216BC2", "2D6594", "113A75", "101522"},
}) do
  build("player_" .. team, FIRE, {size = 96, scale = 1.25, seed = 21, flash = {7, 20}, sparks = 14, ramp = ramp,
    durations = {40, 40, 50, 50, 60, 60, 60, 70, 70, 80, 90, 100},
    timing = {grow = 4.5, cool = 3.5, cool_len = 5.5, collapse = 6.5, collapse_len = 4.5, rise = 4.5, rise_speed = 1.2},
    ring = {frames = 6, start = 12, reach = 36, width = 1.6}, puffs = PLAYER_PUFFS})
end

-- Team-colored power-up blasts: no smoke rise and no baked ring, since the runtime ShockRing tracks
-- the damage front. Impact explosions are drawn natively per rank and their fireball nearly fills the
-- 24/30/36 px reach, so the blast still reads as the damaged area.
local BLAST_PUFFS = {
  {a=0,    d=0,  r=14, heat=0.3,  cd=0, sd=0},
  {a=-2.2, d=10, r=9,  heat=0.1,  cd=0, sd=0},
  {a=-0.4, d=11, r=8,  heat=0.05, cd=1, sd=-1},
  {a=1.6,  d=10, r=9,  heat=0.0,  cd=0, sd=1},
}
for team, ramp in pairs({
  red = {"FFF8E8", "FF6842", "FF3D45", "C82436", "9C2020", "8F1625", "3A0D14"},
  blue = {"FFF8E8", "7AD9FF", "42B8FF", "216BC2", "2D6594", "113A75", "101522"},
}) do
  for rank, reach in ipairs({24, 30, 36}) do
    build("impact_explosion_" .. team .. "_" .. rank, FIRE, {size = reach * 2, scale = reach / 27, seed = 29,
      flash = {6, 16}, sparks = 8, ramp = ramp, durations = {30, 40, 40, 50, 50, 50, 60, 60},
      timing = {grow = 3, cool = 2.5, cool_len = 4, collapse = 4, collapse_len = 3.5, rise = 9, rise_speed = 0},
      puffs = BLAST_PUFFS}, WEAPONS)
  end
  build("micro_missile_impact_" .. team, FIRE, {size = 24, scale = 0.4, seed = 13, flash = {3, 6}, sparks = 0,
    ramp = ramp, durations = {30, 40, 40, 50, 50},
    timing = {grow = 2, cool = 1.5, cool_len = 2.5, collapse = 2.5, collapse_len = 2, rise = 9, rise_speed = 0},
    puffs = BLAST_PUFFS}, WEAPONS)
end
print("explosions rebuilt")
