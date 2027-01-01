# Debug screen

While `global.Debug` is enabled, a compact overlay appears automatically during gameplay. **F11** toggles it, showing FPS, internal danger, enemy bodies/cap/reservations, threat budget, encounter number/time remaining and last-minute pacing (kills and XP per minute, average live enemies, average spawn-to-kill time) in the right HUD rail.

**F10** opens the full inspector and pauses gameplay. F10, Start or CLOSE returns to the previous compact visibility and restores the previous pause state. A pre-existing pause menu remains paused. Full view consumes gameplay/menu input; close it before using combat cheats. Screen transitions, disabling debug or freeing the owner release only pauses acquired by the inspector.

Keyboard navigation in full view: Left/Right or Tab/Shift-Tab cycle tabs, wrapping at either end; Up/Down scroll the current page; PageUp/PageDown scroll by a page; Home/End jump to the top/bottom; Escape closes the inspector with the same pause restoration as F10. Held scroll keys repeat, while tab changes require a fresh press. These controls leave compact-mode gameplay input unchanged. Mouse tabs, scrolling and buttons remain available.

## Pages

| Page | Information |
| --- | --- |
| Run | Seed, mode, simulation state, survival/regular time, danger/offset, score/combo, encounter ID/history/time, threat budget/rate, formation timing, occupied/reserved slots, recorded spawns and removals, last-minute pacing with spawn-to-kill time per family, scaling, elite chance/counts, boss health/phase/attack/pattern/adds and next milestone |
| Enemies | Alive/exploding bodies, elites, cap usage, per-family counts and remaining health, current formation rules, lane ranges, threat costs, selection weights and available family capacity |
| Players | Both players' controllers, state, position, health, shield, movement/weapon stats, fire readiness, hit protection, beam damage and state, and upgrade ranks |
| Perf | Engine version, FPS, process/physics time, memory, node/resource/orphan counts, draw calls, collision pairs, logical viewport, active/parked projectiles, pool buckets and read-only RNG states |
| Events | Last 64 encounter, player-loss, upgrade, elite-spawn and boss start/phase/defeat notifications, newest first |

**COPY** copies the current snapshot as JSON for bug reports. Rich-text pages scroll and retain their scroll position during refresh. The event page is a gameplay journal, not a replacement for Godot's error console.

In compact mode, existing debug controls remain active: F1/F2 lower/raise danger; N skips regular encounters; F3 speed, F4 damage, F5 side shots, F6 shield, F7 fire rate, F9 maximum stats.

**L** grants exactly the remaining XP for the next level and opens the normal personal upgrade choices, including both living players in co-op. Confirm the choices to resume, then press L again for another level. It requires `global.Debug`, active gameplay and at least one living player. Held-key repeats, pauses, transitions, the full inspector, pending/open/closing choices and cancelled runs cannot queue additional levels. It changes no enemy scheduling or build directly.

**F12** launches the next eligible boss immediately during active regular gameplay. Close F10 or the pause menu first. It cancels normal pending formations, clears enemies/projectiles through the usual boss-entry path, and preserves player upgrades, score, survival/regular time and danger. Repeated/held presses cannot overlap a boss; boss/recovery states, stopped runs, pause, screen transitions and disabled debug block the shortcut. The Pyre Wyrm only comes after a first victory: press K, then F12, to fight it straight away. A forced boss retains normal solo/co-op health, rewards, recovery and subsequent five-minute scheduling.

**K** jumps straight to act 2 during act 1 regular gameplay. It clears enemies and shots, moves the run clock to the first boss milestone (five minutes) and counts one boss victory, so density, enemy health and XP match a real act 2. Player upgrades are unchanged: use L to build up first. It does nothing during a boss fight or once act 2 has started.

## Data and limits

The panel requests scalar/container snapshots through `Events` at **4 Hz while either view is visible**. World, spawner, player and pool owners produce their own snapshots. The inspector does not read player nodes directly, consume RNG values, spend budgets or mutate combat state. Main screen flow owns the full-view pause. Screen transitions close it; a disabled debug flag hides it and stops requests.

Enemy capacity includes mounted turrets and deferred reservations. Active projectile counts exclude shots marked as pooled. Recorded spawns include immediate mounted turrets; the rolling-minute count uses 60 one-second simulation-time buckets. Spawn/removal counters and the bounded event journal record only while debug is enabled, so enabling it mid-run does not reconstruct earlier activity. Parent-disposed mounted turrets count as other removals; a destroyed enemy leaving the screen is not counted again as an escape.

Elite promotion and boss combat are integrated. The Run page exposes `BOSS_APPROACH` and its remaining calm window (0.5 seconds after the last enemy or enemy shot exits). Natural milestones preserve the arena; F12 remains the immediate cleanup shortcut. During a boss, the page shows its actual health, phase, attack, individual left/right cannon health and destruction state, and active/reserved reinforcements near the top. Boss phases are journaled once rather than flooding history on every hit. XP remains pending. Rendering monitors may report zero in headless or unsupported renderer configurations; fixed-FPS preview captures are not performance benchmarks.

## Level shortcut validation — 2026-10-21

`tests/test_debug_level_up.gd`: **44 checks PASS** in headless and native Compatibility runs. Real viewport L input covers the binding, missing-XP grant, one deferred selection, solo/co-op participants, normal personal confirmation/resume, HUD updates, unchanged encounter/drop RNG, repeated presses before deferral, held-key repeats, disabled debug, title/transition/menu/inspector guards, open/closing selection, no living participants, cancelled progression and world teardown. The native run exits cleanly; headless retains the previously observed shutdown warning (three objects/one resource).

## Validation — 2026-10-17

- `tests/test_debug_screen.gd`: **66 checks, 0 failures** in headless and native Compatibility runs, covering F10/F11/guards, pages, both players, compact/live and full/paused behavior, pause-menu restoration, Start/CLOSE, hidden sampling, RNG/budget invariance, bounded logs, upgrades, projectile pooling, kill/escape accounting and teardown. Mouse and keyboard checks inject events through the viewport with the main input handler enabled, covering all tabs, wraparound, Shift-Tab, held-tab suppression, every scrolling shortcut, Escape and compact-mode isolation. The former full-view filter reproduced five failures by consuming clicks before GUI dispatch.
- Encounter spawning **6,004 checks PASS**, progression/records **638 checks PASS**, Alpha 9 combat regression **161 checks PASS**, beam regression PASS and screen transitions PASS. Fire-input regression PASS on an isolated rerun after wall-clock-sensitive assertions failed during concurrent headless runs. The debug test now awaits physics ticks rather than a wall-clock delay when checking live simulation.
- Native Compatibility preview: compact live overlay and all five full-view tabs visually inspected in co-op, with automatic pause/resume and successful return to game over. Local captures: `.godot/phase_2_runtime_validation/debug_compact.webp` and `debug_screen_0.webp` through `debug_screen_4.webp`.
- The previously recorded intermittent MP3 shutdown resource warning remains in some headless suites; the native preview completes without runtime errors.
