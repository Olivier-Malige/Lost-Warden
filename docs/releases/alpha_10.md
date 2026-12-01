# Release Notes Alpha 10

Version: 0.10.0  
Date: 2026-11-30  
Engine: Godot 4.7.2 stable

## New Features

- None. This is a bug-fix update.

## Bug Fixes

- Keep post-boss enemy hulls facing the player when they move laterally.
- Keep the gameplay soundtrack playing while choosing a power-up.
- Show the Alpha 10 release label on the title screen.
- Restore XP progression and upgrade slots in exported builds, which lost upgrade rank data during export.

## Compatibility

- Existing saves remain compatible.

## Validation

- `test_encounter_spawning.gd`: 6,537 checks, 0 failures.
- `test_selection_presentation.gd`: 9 checks, 0 failures.
- `test_phase_four_survival.gd`: 13,604 checks, 0 failures.
- Godot 4.7.2 exports completed for Windows x86_64, Linux x86_64 and Web.
- The exported PCK wave-rule diagnostic reported `invalid=0`.
- The exported Web PCK loads every foundation upgrade with its rank data, and XP fills the level bar in the browser.
- The Windows x86_64 headless launch smoke check exited with code 0.
- The public itch.io Web build launched and displayed the Alpha 10 title screen in its 960x600 embed.

## Builds

- Windows x86_64: extract the archive and run `lost-warden.exe` beside `lost-warden.pck`.
- Linux x86_64: extract the archive, make `lost-warden.x86_64` executable if needed, then run it beside `lost-warden.pck`.
- Web: serve the extracted directory over HTTP(S), opening `index.html`.
