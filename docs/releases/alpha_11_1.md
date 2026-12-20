# Release Notes Alpha 11.1

Version: 0.11.1  
Date: 2026-12-20  
Engine: Godot 4.8 stable

## Improvements

- Hold the fire button (Space or A) for half a second to confirm an upgrade. A gauge fills on the CONFIRM button; releasing early or moving to another card cancels it. Fire held when the menu opens never picks a card. In co-op, each pilot holds their own fire button. Enter and Start still confirm instantly.
- The hull now starts at 3 and repairs can raise it up to 6 (it used to grow up to 12).
- The repair card only appears on a damaged hull, with a chance equal to the missing share of the hull, and its text shows the real amount and cap.
- Escort drones deal more damage per bolt: 1 / 1.25 / 1.5 by rank (was 0.6 / 0.75 / 0.9).

## Bug Fixes

- A gamepad stick resting near its threshold no longer skips several options in the menus or several upgrade cards at once: each push moves one step.

## Compatibility

- Records and settings from Alpha 11 are kept.

## Validation

- Full headless suite: every suite passes except two failures already present on `master` (`test_collision_alignment`, `test_screen_fades`); the long economy simulations were not run.
- New `test_menu_stick.gd` covers a stick wobbling around the deadzone in the start menu; `test_upgrade_selection.gd` covers the hold-to-confirm gauge, early release and card stick wobble.
