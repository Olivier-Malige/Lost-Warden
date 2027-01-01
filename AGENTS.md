# Agent guide — The-lost-jedi

Godot **4.8** shmup. Follow this file for layout, naming, and runtime rules. Keep changes small (KISS, DRY, YAGNI).

Reply to the maintainer in **French**. All repo docs, new comments, and `class_name` docs are **English**.

## Active roadmap

The approved dynamic gameplay roadmap lives in [`docs/gameplay_rework_plan.md`](docs/gameplay_rework_plan.md).

- Treat the roadmap as the source of truth for this refactor.
- Implement only the phase explicitly requested by the maintainer.
- Finish and verify each phase before starting the next.
- Keep meta-progression planning-only until its separate roadmap is approved.

## Layout

Do **not** bring back `src/`, `Scripts/`, `Scenes/`, `Prefabs/`, `Fonts/`, `Sounds/`, or a Unity-style split.

| Path | Role |
|------|------|
| `scenes/<domain>/` | Scene + script together (`player.tscn` + `player.gd`) |
| `data/<domain>/` | `.tres` resources + their scripts |
| `core/` | Autoloads with no scene (`global`, `Events`, `save_service`) |
| `assets/` | Media, grouped like scenes (`sprites/player`, `audio/sfx/…`) |

Editable sources (Aseprite, GIMP, FL Studio, art references, Lua generators) live in the private `analog-sorcery-sources` repository, cloned next to this one. Paths under `assets/sources/`, `assets/art/` or `scripts/art/*.lua` found in docs and JSON files are relative to its `lost-warden/` folder; superseded ones only remain in this repository's history, at `88866f8`. Commit only exported files here.

Main scene: `res://scenes/main/main.tscn`.  
Committed autoloads: `global` → `core/global.gd`, `Events` → `core/events.gd`, `Sfx` → `core/sfx.gd`, `PostHog` → `addons/posthog/posthog.gd` (third-party SDK), `Telemetry` → `core/telemetry.gd` (only caller of `PostHog`; see [`docs/telemetry_plan.md`](docs/telemetry_plan.md)).

## Naming

- Files and folders: `snake_case` (`player_shot.tscn`, `hi_score.gd`)
- Scene **nodes**: `PascalCase` (`Player`, `WaveSpawner`) — do not rename existing nodes to snake_case
- `class_name`: `PascalCase` (`Player`, `Enemy`, `Shot`)
- Do not mass-rename GDScript identifiers (`id_Player`, `goto_Next_Wave`) unless asked

## Architecture

- HUD, combat, and screen flow talk through `Events` (`score_changed`, `wave_changed`, `energy_changed`, `player_died`, `game_over_requested`, `powerup_collected`, `world_requested`, `hiscore_requested`, `start_screen_requested`, `resume_requested`, `restart_requested`, `quit_requested`). Do not recouple HUD to player nodes. Coop mode lives on `global.coop`.
- Waves: edit `data/waves/*.tres` / `wave_catalog.tres`; runtime is `scenes/waves/wave_spawner.gd`.
- Weapons and upgrades are resources (`WeaponDefinition`, `UpgradeDefinition`, `PlayerLoadout`). Prefer data over hardcoded stats.
- Player logic stays split: `player.gd`, `player_weapons.gd`, `player_vitals.gd`, `player_loadout.gd`.
- Frequent one-shot sounds (player shots, impacts, explosions, enemy shots) go through `Sfx.play_from()`, which caps voices per family. Plan: [`docs/audio_rework_plan.md`](docs/audio_rework_plan.md).
- Interface controls take their look from the project theme, `data/ui/forged_theme.tres`. Use its variations instead of local fonts, sizes or frames. Rules: [`docs/display_layout.md`](docs/display_layout.md#interface-style).
- Shots go through `ProjectilePool` (`scenes/combat/projectile_pool.gd`).
- Collision layers are named in `project.godot` (`player`, `enemy`, `player_shot`, `enemy_shot`, `pickup`, `asteroid`). Scripts preload `core/collision_layers.gd` instead of raw bitmasks.
- Keep `global.Debug` and F1–F6 debug actions.

`global.gd` preloads save with `const _Save := preload("res://core/save_service.gd")` — do not put `class_name` on that autoload helper if parse order breaks.

## Physics and pooling

Godot forbids removing or freeing a `CollisionObject2D` during a physics callback (`area_entered`, etc.).

- Pool shots with deferred reparent (`call_deferred` / `_park`). Never `remove_child` / `queue_free` an `Area2D` inside `area_entered`.
- Ignore a second `despawn` while a shot is already pooled (`pooled` meta). `screen_exited` must not recycle a hidden parked shot.
- On enemy explode / player death: `set_deferred("disabled", true)` on the shape (and monitoring), not `queue_free()` on the collider during the flush.
- After a pooled shot is back in the tree, play animations with `play()`, not `set_autoplay()`.

## Resources and editor

Godot may rewrite `.tres` and drop export values equal to script defaults. If that happens, restore the explicit values from git — do not commit stripped data by accident.

Leave `default_bus_layout.tres` at the repo root.

## Code style

- Comment in English, and only above a function (or `class_name`) or on genuinely ambiguous code. Explain **why**, never what the next line already says (`# UP`, `# Shooting`, `# Member variables`).
- Do not leave commented-out code. Do not add per-file license headers; `LICENSE.txt` is enough.
- Leave comments in `addons/godot_ai/` alone.
- Prefer a few clear lines over clever abstractions.
- Do not add features that were not requested.

## Git

Commits follow [Conventional Commits](https://www.conventionalcommits.org/), in **English**:

```
<type>(optional-scope): <imperative summary>
```

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `chore`.

- One concern per commit (do not mix a player fix with a docs rewrite)
- Subject: English, imperative, lowercase after the colon, no trailing period
- Body: explain why when it is not obvious, still English
- License is MIT ([LICENSE.txt](LICENSE.txt)). Do not relicense. Keep the copyright year range current when doing substantial work
- The Godot AI MCP addon is local and ignored (`addons/godot_ai/`, updater `addons/.godot_ai_update/`). Keep its `_mcp_game_helper` autoload and editor plugin activation in the ignored root `override.cfg`, not `project.godot`.
- Do not squash or merge this work to `master` until the maintainer says so
- When the maintainer asks to merge a feature branch into `master`, squash it into one Conventional Commit for the feature. An independent fix made on the branch (for example `fix(web): ...`) stays its own commit, placed before the squashed one. Check that `master` ends up with the same tree as the branch, then push only when asked
- Do not commit unless asked. Never force-push `master`
