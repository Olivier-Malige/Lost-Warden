# Lost Warden 64 color palette

`Lost Warden 64` is the shared source of truth for new UI and sprite work as of 2026-09-12. It extends the original palette with intermediate material shades and complete energy ramps. The first 24 entries keep their exact RGB values and indices; `lost_warden_24.gpl` remains a historical reference.

- Importable palette: `assets/palettes/lost_warden_64.gpl`.
- Plain hex list: `assets/palettes/lost_warden_64.hex`.
- Labeled swatches: `assets/palettes/lost_warden_64.svg`.
- Current export audit and remaining exceptions: `docs/palette_audit.md`.

## Shared colors

Transparency is separate from the 64 RGB colors. Different sprites use different subsets of this library; consistency means shared material ramps and color roles, not identical subsets everywhere.

| ID | Name | Hex |
|---:|---|---|
| 00 | Void | `#06070C` |
| 01 | Deep Space | `#101522` |
| 02 | Hull Shadow | `#222735` |
| 03 | Gunmetal | `#464A52` |
| 04 | Steel | `#74777D` |
| 05 | Pale Steel | `#B8B6AE` |
| 06 | Star White | `#F3EBDD` |
| 07 | Oxblood | `#3A0D14` |
| 08 | Warden Red | `#9C2020` |
| 09 | Ember | `#E15A43` |
| 10 | Dark Bronze | `#442D18` |
| 11 | Amber | `#9E6B2D` |
| 12 | Solar | `#D6D653` |
| 13 | Deep Ion | `#102A4A` |
| 14 | Ion Blue | `#2D6594` |
| 15 | Ice Blue | `#78B7CF` |
| 16 | Neon Red | `#FF5A4D` |
| 17 | Neon Gold | `#FFD35A` |
| 18 | Plasma Cyan | `#72E0D1` |
| 19 | Shield Violet | `#B979C8` |
| 20 | Pickup Green | `#72C95C` |
| 21 | Hazard Orange | `#FF9D32` |
| 22 | Laser Pink | `#F05A9D` |
| 23 | Flash White | `#FFF8E8` |
| 24 | Recess | `#171C2A` |
| 25 | Dark Plate | `#323846` |
| 26 | Brushed Steel | `#5D626D` |
| 27 | Silver Plate | `#92969C` |
| 28 | Ivory Edge | `#D6D1C5` |
| 29 | Crimson Depth | `#621521` |
| 30 | Pulse Red Shadow | `#8F1625` |
| 31 | Pulse Red | `#C82436` |
| 32 | Pulse Red Light | `#FF3D45` |
| 33 | Pulse Coral | `#FF6842` |
| 34 | Umber Depth | `#2C211B` |
| 35 | Aged Bronze | `#654325` |
| 36 | Warm Copper | `#BF883D` |
| 37 | Hot Amber | `#EDB64B` |
| 38 | Pale Gold | `#FFE6A0` |
| 39 | Cobalt Hull | `#1D466D` |
| 40 | Pulse Blue Shadow | `#113A75` |
| 41 | Pulse Blue | `#216BC2` |
| 42 | Pulse Blue Light | `#42B8FF` |
| 43 | Pulse Ice | `#7AD9FF` |
| 44 | Abyss Teal | `#0D3039` |
| 45 | Reactor Teal | `#185460` |
| 46 | Oxidized Teal | `#287F88` |
| 47 | Ion Teal | `#48ADB0` |
| 48 | Pale Cyan | `#B4F1DF` |
| 49 | Void Violet | `#21182E` |
| 50 | Violet Shadow | `#3C2A4D` |
| 51 | Violet Plate | `#60436E` |
| 52 | Violet Midlight | `#8C619B` |
| 53 | Pale Violet | `#D8A5DC` |
| 54 | Forest Shadow | `#172B24` |
| 55 | Moss Plate | `#2C4B35` |
| 56 | Muted Green | `#476F43` |
| 57 | Leaf Green | `#5B984C` |
| 58 | Pale Green | `#B2E58B` |
| 59 | Wine Shadow | `#35182C` |
| 60 | Wine Plate | `#61263F` |
| 61 | Magenta Midtone | `#963758` |
| 62 | Rose Light | `#C9477B` |
| 63 | Pale Pink | `#FFA5C6` |

## Shading ramps

Read each row from shadow to highlight. Select adjacent shades as needed; do not use every shade in every sprite.

| Material or effect | Palette IDs, dark to light |
|---|---|
| Neutral hull | 00, 01, 24, 02, 25, 03, 26, 04, 27, 05, 28, 06 |
| Red hull | 07, 29, 08, 09, 06 |
| Red pulse | 30, 31, 32, 33, 23 |
| Bronze / rock | 34, 10, 35, 11, 36, 37, 38 |
| Blue hull | 13, 39, 14, 15, 06 |
| Blue pulse | 40, 41, 42, 43, 23 |
| Teal / reactor | 44, 45, 46, 47, 18, 48, 23 |
| Violet / shield | 49, 50, 51, 52, 19, 53, 23 |
| Green / pickup | 54, 55, 56, 57, 20, 58 |
| Pink / exotic energy | 59, 60, 61, 62, 22, 63, 23 |
| Explosion | 07, 08, 09, 21, 17, 38, 23 |

## Production rules

- Use about 8-16 colors for a standard ship, selected from the shared ramps. Smaller effects can use 3-6; larger bosses and scenery can use more when their materials need it. These are working ranges, not hard limits.
- Use at least a shadow, a midtone and a highlight for a readable material. Keep deeper recesses and narrow structural edges distinct.
- Keep bright emissive accents localized, generally under ten percent of a normal hull. Preserve dark hulls against the space background.
- Use hard pixel clusters and deliberate dithering. Do not add arbitrary RGB shades through antialiasing or smooth gradients.
- Keep combat sprite alpha binary. Background layers may use partial alpha; their visible source RGB must still come from the palette. Runtime blending, lighting and modulation can produce other screen colors and are not assessed by an export RGB audit.
- Keep the current red/blue Nomad team markings. Red and blue pulse colors 30-33 and 40-43 are taken exactly from the current player projectile exports, making those existing effects part of the common library.
- Palette membership does not by itself guarantee faction readability. Compare the player, enemies, projectiles and background together at gameplay scale.
- Load the shared palette in each editable source and verify its matching PNG after export. Merely loading a palette does not recolor existing RGB pixels.
- Do not batch-quantize existing artwork. Correct a source and its matching export together, preserving clusters, alpha, frame layout, tags and pivots.

## Combat effects style guide

Phase 6 rules for per-item effects (spawn, telegraph, hit, death, elite). Proposed in 6a, pending maintainer approval.

### Role colors

| Role | Ramp (IDs) | Use |
|---|---|---|
| Player 1 | Red pulse 30-33, 23 | Shots, muzzle, impact sparks, team-owned upgrade effects |
| Player 2 | Blue pulse 40-43, 23 | Same as player 1 |
| XP orbs | Green 57, 20, 58 | Orb, halo, trail and pickup sparks; green because no shot uses it, unlike gold |
| Shared player reward | Neon Gold 17, Pale Gold 38, Hot Amber 37 | XP bar, level-up, upgrade confirmation only |
| Enemy heat | Explosion 07, 08, 09, 21, 17, 38, 23 | Enemy fire, enemy deaths, hull damage |
| Enemy threat | Hazard Orange 21, Ember 09, Flash White 23 | Telegraphs and danger zones; never on player-owned effects |
| Enemy energy | Pink / exotic 60-63, 22 | Boss and energy-cored enemies (beams, orbs, drone cores) |
| Elite | Violet / shield 50-53, 19 | Elite marker and elite-only death accents |
| Rock and debris | Bronze / rock 34-38, Neutral hull 02-05 | Asteroids and hull fragments |
| Repair pickups | Teal 46, 18, Star White 06 | Med kit, crate core and life bar; kept apart from the green XP orbs |
| Repair crate shell | Hazard Orange 21, Ember 09 | Claw tips, warning lamps and halo on a dark hull: the crate hurts on contact and must be shot open |
| Defense | Violet 19/53 (reflector), Leaf/Pickup Green 57-58 (Reactive Armor repair) | Player defensive feedback |

Warm (enemy) and team (player) colors never swap. Gold stays reserved for player rewards; an enemy effect must not end on a gold frame that reads as a reward.

### Telegraph rules

- Every attack that can damage the player has a telegraph of at least 0.35 s (aimed shots) or 0.6 s (area or charge attacks).
- A telegraph is drawn with Hazard Orange 21 on a dark ring or lane at least 2 px wide, then brightens to Flash White 23 during the last 0.15 s. 1 px vector lines are not enough at gameplay scale.
- Danger areas show their final footprint from the first telegraph frame; only intensity changes, never the size.
- Telegraphs sit above explosions (`z_index` 0 or higher) and are not reduced in `REDUCED` mode.

### Explosion tiers

| Tier | Enemies (score) | Fireball diameter | Duration | Debris | Light | Shake |
|---|---|---|---|---|---|---|
| S | Fodder, < 60 pts (Razor Wing, small rock) | 16-24 px | 0.3-0.4 s | 0-1 | 40 px, 0.25 s | 8 |
| M | 60-300 pts (fighters, Phase 4 roles, port turret) | 32-48 px | 0.45-0.6 s | 2-3 | 64 px, 0.3 s | 12-16 |
| L | > 300 pts (Grave Carrier, Siege Turret) | 64-96 px | 0.7-0.9 s | 4-5 + secondary pops | 96 px, 0.4 s | 20-26 |
| Boss | Dread Ark | Chain + 192 px final | 3-4 s | Spinning hull plates | Two flashes max | 52 + hit-stop |

Variants: rock (no fireball: a brief crack flash, slate shards, gravel and see-through grey-brown dust; a larger cut for the big asteroid), energy (pink/teal core, no smoke), elite (one violet ring and violet sparks on top of the tier). Smoke always cools through Gunmetal 03 and Hull Shadow 02, stays semi-transparent and tears apart into ragged wisps rather than shrinking as round puffs.

### Budgets

- `CPUParticles2D` only; no `GPUParticles2D` (web build).
- Per effect: S ≤ 12 burst particles, M ≤ 18, L ≤ 28; `REDUCED` halves them.
- Lights: only short `PixelLight.flash` calls inside existing caps; no new permanent `PixelLight` and no new full-screen pass.
- Sprite sheets: one row, ≤ 12 frames, cell ≤ 96 px (boss ≤ 192 px). Prefer one shared sheet per tier over one sheet per enemy.
- Reuse existing shaders (`enemy_hit_flash`, `pixel_glow`, `shock_ring`, `lightning_bolt`).
- Web target: dense scene ≤ 4 ms main thread in `FULL`; `REDUCED` no costlier than Phase 5.

## Export validation

Requires Python and Pillow. Run from the repository root:

```sh
python scripts/art/audit_palette.py assets/sprites/player/nomad-red.png assets/sprites/player/nomad-blue.png assets/sprites/player/player_shot.png assets/sprites/player/player_side_shot.png
python scripts/art/audit_palette.py
```

Exit code 0 means every visible RGB value belongs to the palette; 1 reports exceptions. Fully transparent pixels are ignored. The checker does not modify files or validate editable sources, animation, alpha rules, scene reachability, or visual quality.

## Historical benchmark

The following records the earlier 24-color pass. The 64-color specification above supersedes its palette-size constraint.

## Dark Space Application — Accepted Benchmark

The 2026-09-07 harmonization retains all 24 palette entries. On Dominion hulls, prioritize Deep Space and Hull Shadow over broad Steel/Pale Steel surfaces. Keep brighter edges short and structural. Elite violet appears in localized markings rather than complete outlines; red aura layers remain hidden in the revised sources.

Asteroids use the original-shape Dark Slate variant with sparse bronze/amber minerals. Scenery uses muted rings, low-alpha blue and Warden-red nebula layers, and restrained warm stars. Preserve bright projectile cores, impacts, and interaction cues instead of darkening every asset uniformly.

The produced Nomad variants retain their existing red/blue team markings and projectile colors. This pass does not implement the separate proposed change to allied-fire color semantics. See `dark_space_art_review.md` for the current scope and validation limits.
