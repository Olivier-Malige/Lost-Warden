# Release Notes Alpha 11

Version: 0.11.0  
Date: 2026-12-19  
Engine: Godot 4.8 stable

## New Features

- Runs are much denser: act 1 sends far more short-lived enemies and kills land several times faster, with a gentler first three minutes so more players reach the boss.
- The Dread Ark becomes a short build check: less health, thinner orb attacks and weak drone reinforcements that always drop XP.
- After the first boss victory, act 2 turns the background to the red rift and brings denser waves, new swarm and pincer patterns, asteroid field crossings and indestructible wrecks that block every shot and wreck the enemies that crash into them.
- The plasma beam is always ready: it no longer uses plasma, slows the ship while it fires and triggers energy chains and impact explosions. Plasma cells and the plasma gauge are gone; Plasma Reserve becomes Beam Power.
- Destructible repair caches drift down about every 90 seconds of combat and after each boss victory. Shoot one open to release one to three hull repair modules. In co-op, each pilot gets a cache.
- Every kill drops XP, split into more, smaller orbs.
- The carrier is redrawn, warps in and attacks one step at a time.
- A damaged hull now gets a repair card more often at level-up, and Shield, Reactive Armor and Retaliation Pulse come up more often.
- Destroyed asteroids count as eliminations.

## Balance

- Every enemy and boss shot flies at 0.9× its previous speed.
- Interceptors fire three small, slower shots and have less health. Bombers give more time to dodge, vary their strike zones and stay on screen until destroyed.
- Elites have less health (×2.5) and drop more XP (5× their base XP, at least 15).
- Act 2 enemies have less extra health and drop ×1.5 XP; its quietest encounters bring extra drones.
- The beam deals 1.5 damage per tick. Beam Power, Piercing Beam, XP attraction, orbiting satellites and repair are stronger.
- Co-op enemies scale less: ×1.1 encounter budget and ×1.1, ×1.25 or ×1.4 health for common, specialist and heavy enemies.

## Bug Fixes

- Large asteroids destroyed at the bottom of the screen no longer leave unseen fragments that kept warning chevrons on screen and stopped the boss from arriving.
- Muting sounds in the options now silences the Dread Ark too.
- A held gamepad stick moves one upgrade card per push instead of scrolling through them, and the hint names the buttons that choose and confirm.

## Telemetry

- Release builds send anonymous pacing measures to PostHog: kills, XP, live enemies and time to kill per minute.
- Runs also report the act reached and time spent in act 2, repair caches found and opened, how often the beam is used, the frame rate, each player's controls and settings, and per-ship kills, hits, hull and death time in co-op.

## Compatibility

- Records and settings from Alpha 10 are kept.

## Validation

- Full headless suite: every suite passes except two failures already present on `master` (`test_collision_alignment`, `test_screen_fades`) and the long economy simulations, which time out in the batch run. `test_xp_economy.gd` run alone: 19,768 checks, 0 failures.
- `test_combat_reproducibility.gd`: 2,565 checks, 0 failures. `test_encounter_spawning.gd`: 6,704 checks, 0 failures. `test_upgrade_offers.gd`: 5,243 checks, 0 failures.
- Godot 4.8 exports completed for Windows x86_64, Linux x86_64 and Web (12.7 MB pack; documentation and art sources are now excluded from exports).
- The exported pack loads with every wave rule valid (`invalid=0`), all 20 foundation upgrades with their rank data, version `0.11.0`, the telemetry key and the repair cache scene.
- A coop telemetry smoke run printed every new run, heartbeat and end-of-run field.
- Web performance (debug export, maintainer's browser): a steady 120 FPS through act 2 with up to 50 enemies on screen.

## Builds

- Windows x86_64: extract the archive and run `lost-warden.exe` beside `lost-warden.pck`.
- Linux x86_64: extract the archive, make `lost-warden.x86_64` executable if needed, then run it beside `lost-warden.pck`.
- Web: serve the extracted directory over HTTP(S), opening `index.html`.
