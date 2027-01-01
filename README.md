# Lost Warden

Pixel-art survival shmup for one player or two in local co-op. Survive a continuous, escalating assault, collect XP from destroyed ships, pick upgrades at each level-up and shape every run into your own build until the Dread Ark arrives.

**Current release:** Alpha 11 (`0.11.0`, 2026-12-19), see [release notes](docs/releases/alpha_11.md)  
**Play:** [arknoid.itch.io/lost-warden](https://arknoid.itch.io/lost-warden), in the browser or as Windows and Linux downloads  
**Engine:** Godot **4.8** (GL Compatibility)  
**Main scene:** `res://scenes/main/main.tscn`

Started at the OFFGame 2017 jam as an 8-bit shmup; the jam prototype was dropped and the game continued in Godot.

## Gameplay

- **Continuous survival:** seeded encounters, a survival timer, an elimination counter and survival-time records, solo and co-op kept separately.
- **XP and builds:** destroyed ships drop XP orbs. Each level-up pauses the action and offers upgrade cards. Every pilot has three offensive and three utility slots; picking a family again raises its rank. In co-op, XP is shared and each pilot picks their own upgrades.
- **Offensive families:** side shots, critical hits, energy chains, micro-missiles, escort drones, orbiting satellites, impact explosions, guard blades and ricochet shards.
- **Plasma beam:** always ready on its own button; it slows the ship while it fires and triggers energy chains and impact explosions.
- **Utilities:** speed, damage, fire rate, XP attraction, beam power, piercing beam, Reflector Sphere, Reactive Armor and Retaliation Pulse.
- **Two acts:** act 1 builds your loadout up to the Dread Ark, a two-phase boss with destructible cannons, hunter drone launches and a sustained beam. Its defeat opens act 2: a denser stretch under a red rift, with asteroid fields and indestructible wrecks that block every shot.
- **Repair caches:** destructible crates drift down during combat and release hull repair modules.
- **Enemies:** formation drones, hunters, dive hunters, bombers, snipers, rear stalkers, bastions, assault commanders, asteroids and elite variants, with harder encounters after the first boss victory.

Alpha 11 is experimental: upgrade strength, XP pacing, enemy health, boss difficulty and co-op pressure are still being balanced. The [gameplay roadmap](docs/gameplay_rework_plan.md) tracks what is done and what comes next.

## Controls

| Action | Keyboard | Gamepad |
|--------|----------|---------|
| Move | Arrows, WASD or ZQSD | Left stick / D-pad |
| Fire (hold) | Space, keypad `+` or Insert | A / Cross |
| Plasma beam (hold, slows the ship) | Left Shift | B / Circle |
| Pause | Enter or R | Start or Back |
| Confirm upgrade | Enter or keypad Enter | Start |

In co-op, P1 uses gamepad 1 and P2 uses the keyboard by default (`global.saveData.config`).

## Run from source

1. Install [Godot 4.8](https://godotengine.org/download).
2. Import this repo (or open `project.godot`).
3. Press F5: the main scene runs.

See [AGENTS.md](AGENTS.md) for layout, naming and coding conventions.

**Tests** are headless scripts in `tests/` (`extends SceneTree`), for example:

```sh
godot --headless -s tests/test_xp_orbs.gd
```

**Debug keys** (editor and debug builds only, off in release exports):

| Key | Action |
|-----|--------|
| F1 / F2 | Lower / raise danger |
| N | Skip the current encounter |
| L | Gain a level |
| F3–F7, F9 | Speed, damage, side shot, shield, fire rate, max stats |
| F10 | Paused full [debug inspector](docs/debug_screen.md) |
| F11 | Compact metrics |
| F12 | Start the boss now |
| K | Skip to act 2, as if the first boss was just beaten |

### Telemetry key (optional)

Release builds send anonymous play analytics to PostHog (EU) only when a project key is present. Without it, telemetry stays off and nothing is sent or queued.

1. In PostHog, copy the **Project API key** (Settings → Project → General). It starts with `phc_`. Never use a personal API key.
2. Create `data/telemetry/posthog_key.cfg`:

   ```ini
   [posthog]
   api_key="phc_..."
   ```

3. Make a **release** export: only release builds send events. Editor runs and debug exports print each event as a `[telemetry] ...` line in the output and send nothing, so playtests never pollute player data.

The file is git-ignored and never committed. Export presets include it explicitly, so builds made from a machine that has it ship with telemetry; builds made without it ship with telemetry off. See [docs/telemetry_plan.md](docs/telemetry_plan.md).

## Structure

```
scenes/main/        entry, loader, star field, lights
scenes/world/       playfield, background
scenes/menu/        menu, start, game over, hi-score
scenes/player/      ship, shield, beam
scenes/enemies/     enemy families, asteroids
scenes/bosses/      Dread Ark
scenes/combat/      shots, projectile pool, combat effects
scenes/effects/     hit flashes, critical impacts
scenes/progression/ XP orbs, progression controller
scenes/ui/          HUD, pause, upgrade selection, boss health
scenes/waves/       encounter spawner
scenes/debug/       debug inspector
data/               player, weapons, upgrades, progression, enemies, bosses, waves, telemetry
core/               autoloads, save, collision layers, seeded random
assets/             sprites, audio, fonts, ui, palettes
tests/              headless test scripts
docs/               roadmap, plans, validation, release notes
```

Scripts sit next to their scenes. Resource scripts (`class_name` + `.tres`) live in `data/`.

## Architecture

**Autoloads** (in `project.godot`):

| Name | Script |
|------|--------|
| `global` | `core/global.gd`: score, run state, config, save |
| `Events` | `core/events.gd`: event bus |
| `Telemetry` | `core/telemetry.gd`: anonymous play analytics, only caller of `PostHog` |
| `PostHog` | `addons/posthog/posthog.gd`: PostHog SDK (third-party) |

JSON save via `core/save_service.gd` (`user://data.json`).

**Event bus:** HUD, combat, progression and screen flow talk through `Events` signals (`score_changed`, `run_time_changed`, `energy_changed`, `player_damaged`, `upgrade_selection_requested`, `build_changed`, `boss_started`, `game_over_requested`, …). See `core/events.gd` for the full list.

**Data-driven content:** encounters in `data/waves/` (runtime `scenes/waves/wave_spawner.gd`); weapons and upgrades as `WeaponDefinition` / `UpgradeDefinition` resources, with the runtime `PlayerLoadout`.

**Player:** `player.gd` + `player_weapons.gd` + `player_vitals.gd` + `player_loadout.gd`.

**Projectiles:** pool in `scenes/combat/projectile_pool.gd`.

**Collision layers** (`project.godot`): `player`, `enemy`, `player_shot`, `enemy_shot`, `pickup`, `asteroid`.

## License

Lost Warden uses a mixed licensing approach:

- **Source code:** MIT License, see [LICENSE.txt](LICENSE.txt). Code may be studied, modified and redistributed, including commercially, subject to MIT terms.
- **Original artwork, sound, music, lore and branding:** not automatically included in the source code license. See [ASSETS-LICENSE.md](ASSETS-LICENSE.md) for the asset policy, exceptions and provenance review.
- **Official game builds:** the maintainer may distribute or sell Lost Warden (including on Steam), subject to rights in included materials. Players may install and play legitimately obtained official builds; separately reusing protected new creative assets or commercially redistributing the complete game requires permission. See [ASSETS-LICENSE.md](ASSETS-LICENSE.md).
- **Third-party resources:** governed by their own licenses and permissions.

**Important:** Previously granted MIT permissions are not revoked retroactively. Some pre-existing assets may have been distributed under MIT; their status must be checked individually. Content generated by AI may not be eligible for copyright protection in all jurisdictions.

Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

OFFGame jam 2017: Max, Dicard, Mike (O’clock). Godot continuation: Arknoid / Olivier Malige.

Godot logo © 2017 Andrea Calabró, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), shown unmodified in the web loader.
