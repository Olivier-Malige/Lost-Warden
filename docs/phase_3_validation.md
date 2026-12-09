# Phase 3 validation evidence

The detailed task notes this file used to link (plans, contracts and validation evidence under `aidd_docs/`) were removed in commit `50a87c5`; their titles stay as plain text and the files remain in git history.

## Status — 2026-10-29

Phase 3 **steps 1-4 and 6-13 are implemented**. The maintainer accepted returning ricochets and authorized local commit `a4108bb`, then requested step 14. Current final-verification checkpoint records exhaustive current legal-build checks, isolated progression/audio regressions and the refreshed XP projection. Step 14 remains in progress: economy acceptance, reference-build measurements, native stress/presentation and human listening/playtest items are not waived. Earlier sections below are historical evidence; current roadmap/contracts supersede their counts and stop points. Phase 4 is not started.

**Step 8 delivered 2026-10-21:** micro-missiles have three personal offensive ranks, authored damage 0.9/1.1/1.3 and cadence 1.10/0.95/0.80 s before common modifiers. Autonomous targeting works alongside manual cannon/plasma use, with deterministic visible acquisition, 240 px/s speed, 240 degrees/s turn limit, one reacquisition, 1.8-second lifetime and three active/reserved missiles per owner. Physical impacts support criticals and chains, with no intrinsic piercing/ricochet/splash. Complete Aseprite hull/thrust/impact and card/miniature exports pass exact palette/parity checks. Missile evidence: **261 native missile checks**, **2,133 offer checks**, **76 native progression checks**, **132 chain checks**, **708 critical/legacy checks**, **111 beam-piercing checks**, **42 selection checks** and **41 accepted-hit checks PASS**. Native missile/activation runs exit cleanly; selected headless fixtures retain the documented audio-resource shutdown warning. Stop for review before step 9, the escort drone.

**Electric chains delivered 2026-10-21:** one offensive family, 1/2/3 nearest visible targets, 72/88/104 px per jump, 45% modified pre-critical damage and a shared 0.5-second personal cooldown. Actual main/side contacts, rejected sources, pause, reuse, owner death, independent co-op cooldowns, normal secondary rewards and boss grouping/armor are verified. Editable four-frame Aseprite art, red/blue links and updated 64px cards/16px miniatures ship together. Chain evidence: **129 native chain checks**, **2,133 offer checks**, **76 native progression checks**, **42 selection checks**, **41 accepted-hit checks**, **708 critical/legacy checks** and **111 beam-piercing checks PASS**. Native chain/progression runs exit cleanly. No new audio or numerical balancing is included. Stop for review before micro-missiles.

See initial step 7 evidence: **708 native combat checks**, **1,993 offer checks**, focused regressions and exact source/export/palette audits PASS. This historical cannon-piercing delivery is superseded by the maintainer's revision below; critical hits remain available.

**Beam revision checkpoint:** piercing is now a utility for the manual signature beam, crossing 1/2/3 extra targets with +20/+30/+40% initial damage and 10/11/12 px normal width (20/22/24 px overdrive). Each crossed target reduces subsequent width and damage to 80%. Armor still blocks; each boss group accepts one contact per tick. Plasma cost remains unchanged and the unmodified beam keeps its base stats. Live offers replace `piercing` with `beam_piercing`; updated Aseprite cards/miniatures show plasma rather than a cannon bolt. Beam evidence: **118 native beam checks**, **2,125 offer checks**, **36 charge-upgrade checks**, **41 accepted-hit checks**, **18 beam-impact checks** and beam-effect regression PASS. Progression activation passes **67 headless checks**, retaining its existing two-object/one-resource shutdown warning. Actual native captures show the taper and both owner variants. The subsequent electric-chain delivery is recorded above; micro-missiles remain pending.

Maintainer-approved step-7 readability follow-up: the gameplay HUD now shows shared **ELIMINATIONS** instead of points/combo, and world score/multiplier popups are removed. Player-owned enemy kills count once; hazards and optional boss parts do not. Internal score/records remain intact. Critical impacts now use 24px owner-colored cells for 300 ms, plus a longer local target flash. **25 native follow-up checks PASS**, **708 combat checks PASS**, **76 native progression checks PASS**, **73 boss-part checks PASS**, **41 accepted-hit checks PASS**. Actual native captures are `critical_hud_{0,1,3,5}.webp` in the ignored runtime; all critical source/export pixels, binary alpha and Lost Warden 64 colors match. Full economy/performance and human acceptance remain deferred.

See step 6 hit-contract evidence: **41 headless / 42 native contact checks** and **1,641 reproducibility/lifetime checks PASS**, with focused encounter/boss/weapon regressions. That checkpoint preserved existing art and exposed no new offensive family. The evidence records transient timer-test sensitivity and known historical suite limitations.

See step 5 economy evidence: **800 simulations / 16,324 checks PASS**, closed XP accounting, complete percentile/censor reporting and a verified reward-only candidate replay. Solo perfect-collection medians are 23.00 s to first choice, followed by 21.73/26.47/33.07/35.50 s intervals. The early cadence misses the 35-50 s target. No tested reward candidate satisfies all declared solo missed-profile targets, and no gameplay tuning is retained. Seeds 69/29/4 are prepared for actual solo feedback; human co-op balance remains deferred.

The maintainer approved the silent interactive preview, with **Arsenal déployé** selected; the corresponding native Godot UI is now implemented and captured. Solo has three horizontal cards; co-op has independent stacked choices. The maintainer supplies dedicated selection sounds/music; existing menu cues remain temporary selection cues. The requested XP pickup ping uses the agent-authored prototype recorded below; human listening acceptance is pending. Human co-op balance acceptance remains deferred to roadmap Phase 6.

Latest chain movement follow-up: links and impact sprites follow their accepted enemies, including translation, recoil and rotation, through weak references and local offsets. Removed targets leave their last known endpoint; pause freezes the animation and attachment together. **144 native chain checks** and **41 accepted-hit regression checks PASS**, with clean shutdowns and inspected `energy_chains_follow_{0,2}.webp` captures. Combat values and resolved target order remain unchanged.

Latest missile playtest revision: smaller native small/medium/large hull sprites now accompany **1/2/3 missiles per volley**, with matching independent 3x6 / 4x8 / 5x10 collisions. The three-active/reserved cap remains; partial volleys use free capacity without a backlog. Missiles retain criticals but cannot trigger electric chains or consume the cannon's chain cooldown. **440 native missile checks**, **2,133 offer checks**, **132 chain checks** and **67 progression checks PASS**. Source/export palette/parity checks pass; native rank-1/rank-3 and co-op captures are inspected. This supersedes the original missile chain compatibility and art layout recorded above.

Forward-only missile follow-up: a 90-degree screen-up cone now governs acquisition, retention and the single reacquisition. Closer rear/lateral enemies are ignored; passed enemies cannot pull missiles backward. **447 native missile**, **423 headless missile**, **132 chain** and **2,133 offer** checks PASS. Native exits cleanly; headless missile teardown retains the known two-object/one-resource warning. The shared targeting defaults leave cannon chains unchanged.

## Step 1 — inspected evidence

The verified inventory records each active source/export/grid/tag, pivots, alpha footprints, collision shapes, team colors and target checkpoint. The audio brief assigns provided files, preparation, bus/mute behavior and listening acceptance.

| Inspection | Actual result |
| --- | --- |
| Scene/resource dependency scan | Primary/side resources point to scenes/player projectiles. Beam and shield are instanced by player.tscn. HUD is in world.tscn. PlasmaCell references legacy power_up.png frame 7. |
| PNG metadata and per-cell alpha bounds using Pillow | Primary 80x16 (16x8 cells), side 30x16 (6x8), beam 320x16 (16x8), shield 96x40 (16x10), pickups 128x16 (16x16). Actual bounds recorded in inventory. |
| Aseprite binary headers, layers and tag chunks | Existing primary/side/beam/shield/pickup masters exist and have 5/5/20/24/8 frames, respectively. Primary source is flattened; side and beam retain team layers. |
| Animation-library JSON and reference scan | Primary/side library cells are 8x16 / 4x16 rather than active 16x8 / 6x8. Beam library packs 16x16 cells into 128x48 rather than live shader layout. Shield library has 72 frames versus active 24. None of these four library sheets is referenced by scenes/data. |
| Beam runtime/source discrepancy | Source frames authored at 80 ms; active ContinuousBeam uses 160 ms flow frames and only tiers 2/4. Preserve active timing unless a measured change is explicitly accepted. |
| Shield scene/instance discrepancy | Standalone shield root scale 4 is overridden to 1 in player.tscn. Preserve the active instance and existing fractional offsets/collisions during art work. |
| Native layout and palette | project.godot declares 640x400 and nearest sampling; Lost Warden 64 palette exists. Current HUD uses slkscr.ttf at size 12. Historical x4 rules are not Phase 3 production targets. |
| Production coverage | Foundation sources/exports, sixteen stable icon indices, card/slot/XP components and all eight new offensive families have assigned destinations and steps. These targets are not files already produced. |
| Legacy dependency migration | Dedicated plasma_cell source/export is assigned to step 4 before removing the legacy atlas dependency. Its 16x16 footprint and 14x14 collision remain explicit. |
| Audio library | Existing menu cues and gameplay track present; no dedicated selection files supplied. Proposed source/export paths, null-stream behavior and listening gate documented. |
| Working diff hygiene | `git diff --check` passes. This checkpoint changes documentation only; prior phase-2/roadmap edits remain in the working tree. |

Inspection was read-only for assets and runtime. No engine tests were run because this step changes no game behavior. Source metadata does not establish source/export pixel equality, art quality, musical continuity or gameplay correctness.

## Step 2 — dormant progression, loadouts and offers

Implemented 2026-10-20. `ProgressionConfig` and `RunProgression` own detached authored limits and shared XP/level/FIFO state. Eight detached foundation definitions and `foundation_catalog.tres` supply five permanent families, repeatable repair/shield and automatic score fallback. `PlayerLoadout.initialize_foundation` explicitly enables personal stable-ID ranks, category slots and derived stats; ordinary construction still follows the legacy path. Foundation rewards return a vital-state update for a future controller; they do not mutate player nodes or the caller's vital snapshot.

`UpgradeTable` validates stable IDs, unique effects, category/rank consistency and weights, then generates unique weighted offers from personal snapshots. It reserves offensive/utility choices at first selection and acquired/new families when both exist. `generate_player_offers` snapshots both participants and consumes the explicit offer RNG in P1/P2 order. Returned dictionaries/arrays are detached from owner state and authored rank arrays. Confirmation validation, eligibility of living participants and pause coordination remain step 3/controller work.

### Actual validation

Godot **4.7.2**, existing addon-free `.godot/phase_2_runtime_validation/` project, separate ignored APPDATA directories (`qa_phase3_*`) for each suite. Data/core/scenes/tests junctions resolve to current repository files; personal save data is not used. Commands use `C:/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path .godot/phase_2_runtime_validation --script res://tests/<suite>.gd` after editor import.

| Suite/check | Result and scope |
| --- | --- |
| `tests/test_run_progression.gd` | **102 checks, 0 failures**: exact rounded thresholds through level 60, rejected nonpositive XP/configuration, multi-level grants, excess, FIFO, detached snapshots, grant partition invariance and reset. |
| `tests/test_upgrade_offers.gd` | **1,853 checks, 0 failures**: enum/legacy compatibility, catalog validation, exact foundation stats and caps, all four three-utility combinations, four-offensive cap via test-only future-family fixtures, repeatable/clamped rewards, copied snapshots, first-choice/acquired-new guarantees, exact 10:5 weighting, one/two/zero candidates, score fallback, zero/one/two participants, fixed P1/P2 drawing, stream isolation, reversed confirmation order, ten deterministic co-op traces and queued-level recomputation. Synthetic future-family definitions exist only inside tests and do not enter the detached catalog. |
| `tests/test_alpha_9_balance.gd` | **161 checks PASS**: legacy damage/ranks, direct rewards, player health, pooled shots and combat behavior. |
| `tests/test_debug_screen.gd` | **71 checks, 0 failures** on final run. An earlier run reproduced the known two-instance/one-resource shutdown warning; no assertion failed. |
| `tests/player/test_fire_input.gd` | **PASS**. |
| `tests/player/test_beam_effect.gd` | **PASS**. |
| `tests/player/test_shield_throwback.gd` | **PASS**. |
| Main scene, 120 headless frames | Exit 0; known four-instance/two-resource shutdown warning remains. No new script/startup error. |
| Editor import | Exit 0 and new script classes/UIDs load. Existing Windows safe-save warning reproduced; no script parse errors. |
| Diff/data boundary | `git diff --check` PASS; original upgrade_table.tres, six direct-pickup definitions, PlayerStats script/resource, enemy rewards, events and gameplay initialization are unchanged. New catalog/configuration have no ordinary gameplay caller. |

The foundation tests exit cleanly. No visual or listening acceptance is claimed for these pure models, and the passing selected regressions do not imply that all repository tests pass. Audio-resource shutdown behavior and historical enemy-feedback assertions remain separate baseline limits.

## Step 3 — native paused selection

Step 3 verified before step 4 activation on 2026-10-20: `test_upgrade_selection.gd` **33 headless / 39 native checks PASS**, `test_selection_presentation.gd` **7 checks PASS**, inspector **71 PASS** and screen fades **PASS**. Main now composes transition/menu/inspector/selection pause reasons. Input tests cover held fire, independent cursors, P2-first and duplicate/stale confirmations, controller reassignment, queued levels and cancellation. Fade tests cancel a real selection during actual screen navigation. Audio tests check same-player playback preservation, independent mutes, one session and null-stream/cancellation behavior. Windows safe-save and intermittent headless audio shutdown warnings remain separately recorded; native selection exits cleanly.

Native captures in the ignored validation project: `phase3_selection_coop_opening.webp`, `phase3_selection_coop.webp`, `phase3_selection_coop_ready.webp`, `phase3_selection_solo.webp`, `phase3_selection_solo_wide.webp`. Reviewed crisp type/rank/body hierarchy, team/selected/ready distinction, native margins and centered wide core; applicable TYPE-ROLE-TOKEN, TYPE-FACE-CAP, TYPE-NUM-TABULAR, COLOR-ONLY, ICON-SIL and COMP-SAFE-EDGE checks scored 2/2. The pulse, dim and card reveal settle without layout clipping. Source/export equality and palette membership PASS for the combined UI atlas. Dedicated selection music remains unsupplied; current cues are existing menu sounds, not final audio acceptance.

## Step 4 — first playable foundation

Delivered 2026-10-20. World startup explicitly resets its run, registers players and then starts its controller with the run offer stream. Every accepted enemy defeat resolves XP then plasma independently; elite/boss guarantees remain, fragments suppress XP through spawn context, and legacy direct-power-up spawning is removed. Native players initialize the foundation catalog: four offensive/three utility slots, authored ranks, common gun damage once, separate additive plasma damage, outer side pair at rank four and three shield charges. HUD/debug snapshots reflect those values. Legacy save/profile data remains unchanged.

XP pools reserve before deferred materialization, cap active plus reserved at 128 and merge overflow into the oldest entry. Collection is latched, collision changes and parking are deferred, P1 wins distance ties, targets persist/reacquire correctly, and optional collection audio is owned outside recycled nodes. Cancellation invalidates reservations and queued choices. Monotonic selection IDs prevent old-world confirmations from applying to replacements. Queued score-only fallback levels close the last visible selection correctly.

### Final focused verification

Godot **4.7.2**, addon-free isolated runtime with separate `qa_phase3_*` APPDATA directories. Native Compatibility runs use the NVIDIA RTX 3060. Root-project editor import also completes with registered classes and no script errors; 120 root-project startup frames exit zero. The existing Windows safe-save warning and root startup's four-instance/two-resource audio shutdown warning remain. No personal records were used.

| Suite / inspection | Actual result |
| --- | --- |
| Run progression | **102 checks PASS**. |
| Upgrade offers / loadouts | **1,853 checks PASS**. Legacy data compatibility assertions intentionally distinguish the activated 240/0.12 limits from old authored increments. |
| Upgrade selection | **35 headless / 41 native checks PASS**. Includes mapped keyboard and both gamepad button events, held input, menu remapping, stale/duplicate requests (including fading old-panel callbacks), queued levels and composed pause. |
| Selection presentation/audio | **8 headless and native checks PASS**, with no retained audio after the fixture allows the mixer to complete teardown. Includes null streams, playback position, nested pause resumption, independent mutes and a locally looping copy that preserves its supplied master. No dedicated audio is supplied. |
| XP orbs | **20 checks PASS**, including real Area2D collection callbacks, double-release protection, target tie/retention/reacquisition, falling/offscreen loss, active+reserved saturation/conservation, reuse, cancellation and audio surviving immediate recycling. |
| XP rewards | **2,526 checks PASS** across all ordinary families, elite and Dread Ark override, exact XP/plasma roll order, fragment contexts, repeated lethal hits, uncredited collisions and escapes. |
| Progression activation | **65 headless / 73 native checks PASS**. Actual turret defeats lead through attracted orbs into a level-up; technical co-op resolves five queued levels in either personal confirmation order. Covers excess XP, same-tick DYING exclusion, zero living participants, solo automatic fallback, world replacement, stale old-world confirmations, maximum stats and exact main/side/outer/plasma damage. Five further replacements cancel saturated pending orbs with a stable scene-node count. |
| Alpha 9 durability/combat regression, intentionally migrated | **130 checks PASS**. Enemy health remains unchanged; damage/rank/drop/side-pair assertions now follow the foundation. |
| Elites | **3,280 checks PASS**; guaranteed direct-power-up assertion replaced with guaranteed six-XP/large-plasma behavior. |
| Encounter director / spawning | **860 / 6,122 checks PASS**. |
| Boss encounters / parts / patterns / pressure / beam damage | **396 / 73 / 1,035 / 61 / 22 checks PASS**. |
| Hunters / inspector / survival records and legacy saves | **914 / 71 / 638 checks PASS**. |
| Player fire, normal beam, beam impact, shield reflection | **PASS**; beam impact has **18 checks**. Reflection retains the one-second charge window and now exercises all three attainable charges. |
| Native scale, screen fades, pickup audio | **PASS**. |
| Foundation collision subset | `tests/player/test_collision_alignment.gd -- --foundation-only` **PASS**: dedicated plasma plus primary/side animated collision alignment and shield protection. The optional test-only filter does not change the default broad suite. |
| Paired art exports | Fresh Aseprite exports exactly match UI, XP, dedicated plasma and refreshed primary/side PNGs. All authored colors are in Lost Warden 64. Laser PNG dimensions and every alpha byte match the pre-step baseline. Plasma's 14x14 visible bounds match its unchanged collision. |
| Diff / production boundaries | `git diff --check` PASS. No new offensive effect, permanent progression, rarity, enemy-pressure redesign, global MusicDirector or dedicated audio production is enabled. |

The **unfiltered** broad collision-alignment suite is not green: it reports hunter/interceptor/carrier/enemy-shot and retired direct-pickup assertions, including obsolete frame indices, on scene/atlas files outside this change. These unrelated fixtures are not repaired by this checkpoint. The changed foundation's focused subset passes after import. The historical enemy-feedback suite also remains outside the selected green baseline. Audio-owning headless world fixtures may still show the previously observed shutdown-retention warning; native activation/selection runs exit cleanly. Do not report the entire repository test suite as passing.

### Native visual evidence

Reviewed files in `.godot/phase_2_runtime_validation/`:

- `phase3_playable_coop_choices.webp`, `phase3_playable_coop_hud.webp`, `phase3_playable_coop_hud_wide.webp`: real shared progression, personal cards/builds and centered wide core.
- `phase3_playable_coop_projectiles.webp`: actual owner-specific red/blue cannon and side-shot volleys.
- `phase3_playable_solo_maximum.webp`: valid three-utility maximum, four-rank side shots, three-charge shield and full energy/plasma.
- `phase3_playable_plasma_normal.webp`, `phase3_playable_plasma_overdrive.webp`: preserved manual signature, distinct native widths and unchanged beam art/flow.
- `phase3_playable_xp_and_plasma.webp`: distinct low/high gold XP silhouettes and cyan plasma battery against gameplay, alongside refreshed red/blue projectiles.

Source/frame mappings are in the art inventory. Native composition, pixel sampling, team/choice state labels and HUD separation were inspected; applicable TYPE-ROLE-TOKEN, TYPE-NUM-TABULAR, COLOR-ONLY, ICON-PIXEL-LOCK, ICON-SIL and COMP-SAFE-EDGE checks scored 2/2. These are technical visual checks; final subjective play/balance and audio listening remain human acceptance.

### Playable review

Run `res://scenes/main/main.tscn` (F5 in Godot), choose SOLO or CO-OP and collect enemy XP. Controls follow the configured player bindings; during selection use directional controls and FIRE (or Enter on keyboard), or click a card then CONFIRM. Escape/Start opens the menu without losing the pending choice. F10 retains the inspector; stat cheats are blocked while selection is outstanding. F9 produces a valid available foundation maximum while preserving occupied slots.

The currently playable catalog includes speed, damage, fire rate, attraction and side shots, plus repair/shield and automatic score fallback. The signature beam remains native/manual with plasma. The eight later offensive families are not playable yet. No elapsed-time target or balance claim is made from the scripted fixture; actual collected-XP calibration is step 5.

## Remaining acceptance

- Steps 5-13: measured economy, accepted-hit ownership and each bounded offensive family with its matching art/source/export/native evidence.
- Step 14: full selected regressions, build comparisons, native/wide visual review, performance/restart evidence and supplied audio listening approval or explicit deferral.

## Playable follow-ups — miniatures, plasma charge and XP audio

Implemented on the maintainer's request on 2026-10-20. Personal `beam_capacity` and `beam_recharge` utility families have three authored ranks: +25/+50/+75 capacity and +25%/+50%/+75% cell yield. Capacity grows from 100 to 175 and recovery from x1 to x1.75. Each consumes one of the existing three utility slots, persists only during the run, and grants no charge on acquisition. Shared pickup base amounts are credited once with each living player's own multiplier, then clamped to their own limit. Overdrive requires the new full reserve; 10-point activation, 20/second drain and separate beam damage remain unchanged. HUD and debug snapshots report the personal limits.

The ten live entries have 64px menu illustrations in a 640x128 atlas and refined 16px miniatures in a 160x32 atlas, each with red/blue ownership rows and editable Aseprite sources. Definition icons, HUD builds and menu slots use the dedicated miniature atlas. Menu categories now use snapshot family metadata, so charge utilities are grouped correctly. The original eight 64px columns are pixel-identical to the prior checkpoint. The full atlas uses 37 exact Lost Warden 64 colors and the miniature atlas 36; both have binary alpha. Native `phase3_beam_upgrades_choices.webp` and `phase3_beam_upgrades_hud.webp` show the new cards, miniatures and personal reserves. ICON-SIL, ICON-PIXEL-LOCK and COMP-SAFE-EDGE score 2/2 in these captures.

XP collection now defaults to `xp_orb_collect.wav`: a reproducible agent-authored 75 ms PCM16 mono ping on Sounds, generated by `assets/sources/audio/xp_orb_collect.py`. High-value orbs use x1.12 pitch. A shared 60 ms cue interval and two-voice limit bound simultaneous pickups without dropping XP credits. Playback belongs to the pool, survives orb recycling and finishes across level-up pause; teardown stops and releases it. Null cues remain supported. Sample validation finds zero endpoints, no clipping and peak -16.6 dBFS before the player's -2 dB gain. Human listening acceptance remains pending; dedicated selection music is unchanged.

| Focused verification | Result |
| --- | --- |
| Upgrade offers | **1,957 checks PASS**; all twenty three-utility combinations, three beam ranks, no compounding, caps/reset, eligibility and deterministic streams |
| Beam upgrades | **38 native checks PASS**; real plasma-cell collision, personal co-op recovery, no free fill, new-capacity overdrive/drain, HUD/inspector values, invalid/dead credit, restart and new card/miniature presentation |
| Upgrade selection | **42 headless / 48 native checks PASS** after the catalog expansion |
| Progression activation | **76 native checks PASS**, including actual enemy XP collection with the default sound and queued choices/restarts |
| XP orbs | **30 checks PASS**; default Sounds cue, high-value pitch, shared burst playback, all XP credits, pause-independent tail, null stream and teardown alongside existing pool invariants |
| Beam effect / impact | **PASS / 18 checks PASS** |
| Inspector | **71 checks PASS** |

Known headless selection/inspector shutdown-retention warnings remain; the native beam/activation/selection runs exit cleanly. Economy/build calibration remains step 5 and later offensive families remain unimplemented. No commit or save-schema change was made.

Existing phase-2 evidence remains in [phase_2_validation.md](phase_2_validation.md). Its selected passing suites do not imply that all repository tests pass, and do not validate unimplemented Phase 3 mechanics.

## First playable feedback — XP visibility and HUD

Implemented 2026-10-20 following the maintainer's playtest: ordinary/high-value XP orbs now have 28/36 px additive gold halos behind the unchanged diamond cores. Opacity pulses between 0.65 and 0.95 over 1.2 seconds, follows gameplay pause and resets on pool reuse. Overflow merging updates the high-value halo without creating extra nodes. Following the maintainer's follow-up, a scene-shared radial gradient now fades from ivory through gold to transparent amber. Projectile glow resources remain unchanged, as do collection distance, XP values and sprite sources/exports.

Following the maintainer's clarification, the HUD keeps the shared level and its 84x5 px progress bar without the numeric XP counter. The right-rail progression block is 28 px tall. Selection-screen XP information is preserved.

The headless activation run retains the previously recorded shutdown warning (three ObjectDB instances / one resource); the native run exits cleanly.

### Upgrade icons and beam recharge artwork

**Current menu-art checkpoint:** the maintainer replaced the 32px direction with **64px effect illustrations authored through the Aseprite MCP**, using actual Nomad, main/side shots, XP diamonds and reflector art. A 512x128 atlas has eight family columns and separate red/blue team rows, with four editable layers in its Aseprite master. Native 64px card icons show each effect around the ship; co-op text moves to x76, and compact HUD/build miniatures remain 16px. `test_upgrade_selection.gd` passes **48 native checks** with correct ownership rows and native source/display sizes. All sixteen cells have transparent margins and binary alpha; all 36 opaque colors match Lost Warden 64 exactly; fresh source exports are pixel-identical. Native solo/co-op/wide captures were inspected: ICON-PIXEL-LOCK, ICON-SIL and COMP-SAFE-EDGE score 2/2 for these states. The following 32px checkpoint is retained as superseded history. See the current 64px art inventory.

Follow-up: the maintainer selected **native 32x32 menu icons** after reviewing a more detailed equipment concept. A dedicated eight-cell 256x32 atlas and editable Aseprite source now supply the choice cards, with steel/bronze hardware silhouettes and energy accents. Solo displays them at integer x2, co-op at x1; text positions are adjusted to preserve separation. Existing 16px HUD/build miniatures and pickups retain their footprints. `test_upgrade_selection.gd` passes **48 native checks**, including 32px source regions, crisp sampling, solo x2 and existing input/pause behavior. Palette validation finds 23 exact Lost Warden 64 colors with binary alpha; source/export parity and diff checks pass. Native solo/co-op/wide captures show clear icon/text separation: ICON-PIXEL-LOCK, ICON-SIL and COMP-SAFE-EDGE score 2/2 in these states. See the 32px menu art inventory.

The maintainer's subsequent art review replaces all eight active foundation icons and the plasma-cell sprite, preserving native grids, resource indices, source tags and collision footprints. Side shots now show a forward-facing ship with two upward bolts above its wings; the recharge pickup is a cyan plasma cartridge with an ivory energy core. Opaque colors match Lost Warden 64 exactly, alpha is binary, fresh source exports match runtime pixels, and atlas rows below the eight active icons remain byte-identical. Native menu/HUD/pickup captures were inspected: ICON-SIL and ICON-PIXEL-LOCK score 2/2 for the revised symbols in the captured states. Native activation remains **76 checks PASS** and the foundation collision subset passes. The existing editor safe-save warning occurs during isolated import; import completes and native runtime exits cleanly. See the art review.

Focused verification: `test_xp_orbs.gd` **24 checks PASS** (including additive mode, pulse, merge/reuse sizing and existing collection/pool checks); `test_progression_activation.gd` **76 native checks PASS** after the follow-up, including HUD assertions for the shared level, accurate progress bar and absence of the numeric XP counter. The preceding headless run passed 66 checks before this follow-up. Native captures `phase3_playable_xp_and_plasma.webp` and `phase3_playable_xp_contrast.webp` show both orb sizes against the dark playfield and the nebula/scenery respectively. Visual review: LIGHT-PLAY-SEP, LIGHT-BLOOM-ABUSE and COMP-SAFE-EDGE score 2/2 in these captures: halos separate the pickups, preserve the diamond cores and stay clear of HUD content. Dense combat readability remains part of subsequent playtest/economy calibration. No later Phase 3 step was started.

## Step 9 — reactive escort pairs

Implemented locally on 2026-10-21 following commit `30818a6`. The escort family provides one / one / two companions, with the second at rank three as explicitly selected by the maintainer. Dedicated left/right banks follow Nomad movement and reduced twin reactors share its existing smoothed forward/idle/braking response and team gradients. Six active/reserved straight bolts remain shared per owner; damage and cadence prototype values are recorded in the contract. Player bounds stay unchanged and outer support visuals tuck inside the arena.

Escort evidence: **344 native escort checks**, **2,133 offer**, **76 activation**, **458 missile**, **42 accepted-hit**, **144 chain** and **708 critical/piercing checks PASS**, with clean native exits. Fresh editor diagnostics find zero errors/warnings across 85 game scripts and four combat tests. Four Aseprite source/export pairs match exactly, use Lost Warden 64 with binary alpha and preserve all older icon columns. Solo/co-op/wide, both banks, thrust/braking/idle, arena-edge and personal choice captures were inspected. The checkpoint remains local for playtest; balancing, dedicated audio and human co-op acceptance remain deferred. Stop before step 10 satellites.

Forward-fire escort follow-up: targets are restricted to each actual muzzle's 90-degree screen-up cone (+/-45 degrees), retaining the 180px range, one / one / two companions and straight flight. **407 native escort**, **2,133 offer**, **434 headless missile** and **132 headless chain checks PASS**. Tests cover both owners and both rank-three shoulders, nearer rear/lateral enemies, cone boundaries and invalid resource angles.

Drone lightning exclusion follow-up: escort bolts retain criticals but no longer trigger electric chains, arc visuals or the cannon's chain cooldown. Modifier stripping and a source-kind guard cover normal and raw drone packets. **460 native drone**, **144 chain** and **458 missile checks PASS**, including both owners and immediate normal cannon chains after drone impacts.

## Step 10 — orbiting contact satellites

The maintainer accepted escort drones and requested commit/publication before this step. Commit `f20c148` is verified on `origin/codex/phase-3-survival-builds`. The new satellite checkpoint remains local: one / two / three orbiters, 32px radius, fixed 2.5s period, 4px contacts and 0.50s shared owner/group cooldown before common FIRE_RATE. Direct criticals and the completed chain family follow the approved contract; drone/missile lightning exclusions remain intact. Orbits preserve phase on rank changes and do not intercept enemy shots.

Satellite evidence: **269 native satellite**, **2,133 offer**, **76 activation**, **460 drone**, **48 selection**, **144 chain**, **42 accepted-hit** and **458 missile checks PASS**, with clean native exits. Editor diagnostics find zero errors/warnings in 86 game scripts and five combat tests. Aseprite/source PNG parity, Lost Warden 64, binary alpha and prior-atlas-column identity pass. Solo/co-op/wide hunter contacts, fixed orbit edges and card layouts were inspected. Stop for satellite playtest before step 11 impact explosions; balance and human XP/co-op acceptance remain deferred.

### Impact explosions — 2026-10-21

The maintainer authorized step 11 after the satellite checkpoint. Three offensive ranks now add 20/26/32px area damage at 35/45/55% modified pre-critical damage. Cannons, drone bolts, missiles and satellite contacts share one 0.30-second personal cooldown; at most four additional visible groups accept secondary damage. Origin boss groups and already visited root groups remain excluded across chains and explosions. Dedicated Aseprite explosion/card/miniature art ships with this local checkpoint. Detailed evidence: **145 native explosion checks**, **2,133 offer checks**, **41 accepted-hit checks**, **132 chain checks**, **434 missile checks**, **379 escort checks**, **228 satellite checks**, **118 native beam checks**, **48 native selection checks**, **76 native progression checks** and **73 native boss-part checks PASS**. Native runs exit cleanly. The three headless beam/selection/activation fixtures retain their previously documented two-object/one-resource exit warning; native reruns pass cleanly. Fresh diagnostics cover 87 game scripts and six combat fixtures, **93 documents / zero issues**. Exact palette/binary-alpha audits and source/export parity pass. Stop for explosion playtest before step 13; no new balancing/audio/commit/publication is included.

### Explosion reach and centralized chain policy — 2026-10-22

Maintainer-requested playtest corrections are implemented: larger 32/40/48px explosions query actual overlapping collision shapes; cards show base blast / +25% / +50% radius over rank one instead of pixels. Expanded native 96px Aseprite cells match the new footprint. Source/modifier compatibility is centralized in PlayerHitSnapshot and defaults to no effects for unregistered sources. Only main/side cannons trigger chains; satellites join missiles/drones in retaining criticals/explosions without lightning or cannon-cooldown consumption. Explosion secondary damage cannot recurse.

The new hull-overlap regression failed at all three ranks before the fix and passes afterward, including offset/rotated/enclosing shapes and outside rejection. **168 native explosion**, **165 native chain**, **269 native satellite**, **48 native selection**, **76 native activation**, **434 missile**, **379 escort**, **41 accepted-hit**, **2,133 offer** and **73 boss-part checks PASS**. All cited runs exit cleanly. Editor diagnostics: **87 game scripts + six combat fixtures, 93 documents, zero errors/warnings**. Expanded source/export equality, exact palette and alpha pass; native solo/co-op/wide effects and percentage menus are inspected. See updated evidence. Stop for playtest before step 13; no commit or publication requested.

### Main-only lightning and concentrated explosions — 2026-10-22

The maintainer explicitly excludes side shots as well. GUN and appended SIDE_GUN now distinguish primary and inner/outer lateral emissions under the centralized policy. Only the primary can trigger lightning or consume its cooldown; lateral criticals/explosions remain compatible. Actual P1/P2 volleys at side ranks 1/4 prove no chain from any lateral bolt, followed by a working main shot. Explosion radii shrink 25% (24/30/36px); damage doubles (70/90/110% pre-critical). Real hull overlap and percent-based card bonuses remain; Aseprite frames match the smaller footprint.

Latest clean results: **171 native explosion**, **200 native chain**, **48 native selection**, **76 native activation**, **228 satellite**, **434 missile**, **379 escort**, **41 accepted-hit**, **2,133 offer** and **73 boss-part checks PASS**. Source/export equality, palette and alpha pass; refreshed native solo/co-op/wide sequences and menus are inspected. **93 diagnostic documents / zero errors or warnings**. This supersedes the earlier tuning above. Stop for playtest; no commit or publication requested.

### Approved expanding-wave correction — 2026-10-22

The maintainer-approved replacement plan is implemented locally. All additional hulls reached during the 160ms expanding disk receive one hit, with no four-target cap or ordinary-enemy shielding. The disk starts at 25% radius, reaches full size at 120ms, then leaves only inactive fragments through 320ms. The service owns both clocks. Chain and blast histories stack once each on ordinary enemies; initial direct targets and boss groups retain shared exclusions. Damage/radii/cooldown and main-only lightning are preserved. AREA replaces target-count wording.

Current evidence: **263 native wave**, **200 native chain**, **458 native missile**, **460 native escort**, **48 native selection**, **76 native activation**, **228 satellite**, **41 accepted-hit**, **2,133 offer** and **73 boss-part checks PASS**. Six real moving enemies, both effect orders, boss parts, temporal entry/re-entry, active/cooling cancellation and damage despite VFX saturation are covered. Native runs exit cleanly; headless missile/escort fixtures retain the documented two-object/one-resource exit warning and were rerun cleanly natively. Fresh Aseprite/export equality, exact palette/binary-alpha/tag checks and inspected solo/co-op/wide victim sequences pass. **93 editor diagnostic documents / zero issues**. Stop for a human playtest before step 13; no commit/publication requested.

### Refined steel satellites and independent spin — 2026-10-22

The approved revision is implemented: all ranks orbit in 1.25 seconds and spin on themselves in 0.625 seconds, clockwise, with deterministic individual offsets and preserved phases through ranking/pause. The maintainer rejected the first flat cross-like draft; the refined art is authored/exported through the Aseprite MCP with beveled metal cores, four tapered visual spikes, asymmetric team inserts, three editable source layers and matching 64px cards/16px miniatures. Other icon columns remain pixel-identical.

Current satellite evidence: **364 native satellite**, **263 native explosion**, **200 native chain**, **48 native selection** and **2,133 native offer checks PASS**, clean exits. Six moving real hulls prove actual HP loss at each rank for either owner. **93 editor diagnostic documents, zero errors/warnings** after correcting an integer-division warning in the new fixture assertion. Source/export parity, exact palette/binary alpha and animation tags/directions pass; native sequences and selection states are inspected. Counts, damage, core hitboxes and cooldowns remain unchanged. Stop for playtest before step 13; no commit/publication requested.

### One satellite hull per player, rotated in script — 2026-10-22

The maintainer's simplification is implemented: one canonical hull orientation for P1/P2, continuous Sprite2D rotation, unchanged reflection/contact frames and an unrotated contact collider. Aseprite source frames shrink to 16x32 and the sheet to 128x32; canonical art is pixel-identical and the UI illustrations are preserved. Native satellite **364** / explosion **263 checks PASS**, clean exits; **93 editor diagnostic documents, zero issues**. Updated native sequences, imported/raw pixel parity, exact palette/binary alpha and animation metadata pass. Current evidence supersedes the eight baked orientations above. Stop for playtest before step 13.

### Updated satellite selection illustration — 2026-10-22

The maintainer-requested card revision is complete through the Aseprite MCP. Both team colors use the current canonical steel satellite enlarged in the foreground, with Nomad and two smaller orbiters. Other icon columns and miniatures are preserved. Exact palette/binary alpha and source/export parity pass; native selection **48 checks PASS** with inspected solo/co-op captures. No gameplay or menu-layout change is included.

### Defensive close-range pack — 2026-10-22

The approved defensive plan is implemented: regenerating reflector sphere, reactive armor and retaliation wave, all in the existing three utility slots. Reflection uses actual sphere overlaps, original projectile damage/velocity and one owner; bodies and continuous beams consume charges at their own cadences. Injury grace is separated from slowdown/flash. Retaliation is a nonrecursive physics wave with shot clearing and shared boss exclusions. Pause/death/restart and pooled-source retirement are safe.

Authoritative evidence: **292 native defensive**, **263 explosion**, **364 satellite**, **200 chain**, **458 missile**, **460 escort**, **118 piercing beam**, **42 accepted-hit**, **79 focused reflection**, **3,173 offer**, **48 selection**, **76 activation**, **52 boss presentation**, **73 boss-part**, **22 continuous beam** and **130 Alpha 9 checks PASS**, clean exits. Targeted foundation collision alignment passes. **89 game scripts + 13 fixtures, 102 diagnostic documents, zero errors/warnings**. Four Aseprite/runtime pairs have exact visible parity, palette and binary alpha; every non-shield incoming atlas column is preserved. Native red/blue effects, real victims, recharge/return and solo/co-op/wide menus are inspected.

The unrestricted legacy geometry sweep still has 38 preexisting assertions on unchanged historical art/animation bounds; the committed baseline sweep reproduces the same 66 error messages. Details are recorded in the evidence; that unrelated redesign is excluded. Stop for a defensive-build playtest before ricochet. Dedicated audio and broad balancing remain deferred; no commit/publication is requested.

### Reliable hull contacts and three offensive families — 2026-10-22

The approved contact revision corrects the hunter's real hull shape/heading and separates shield contact cadence from unshielded hull injury eligibility. The player core, injury grace, final-charge absorption, zero automatic ram damage and authored combat values remain. All personal builds now have three offensive and three utility slots; live offers, debug, HUD and selection agree, while existing families remain upgradeable and the signature beam consumes no offensive slot.

Evidence: **5,401 native checks**, zero failures/warnings in targeted runs; **104 GDScript diagnostic documents**, zero issues. This includes all 35 offensive family triples, real enemy crossings at base/max player speed, shield rupture/return and armor/body contacts, native solo/co-op menus and weapon/boss regressions. The unrestricted historical geometry sweep still fails 31 unrelated assertions; seven hunter failures are resolved with no new errors. Stop for a fresh-run playtest before ricochet.

### Guard blades — 2026-10-24

The approved guard blades are implemented as the twentieth catalog entry and an ordinary offensive family. A shared secondary root enforces one hit per salvo across both forward blades and all boss parts. Damage 2/3/4 applies common DAMAGE once; intervals 3/2.5/2 seconds ignore FIRE_RATE. Physical swept hitboxes clear hostile shots while preserving reflected/ally shots and continuous beams. No criticals or recursive effects occur. Pause, rank progression, owner death and world teardown are safe.

Current evidence: **228 dedicated / 5,323 combined native checks PASS**, **106 diagnostic documents with zero errors/warnings**, three exact Aseprite/source/export/runtime texture pairs and nineteen existing atlas columns preserved. Native solo/co-op/wide effects, cards and slots are inspected; 24 hulls plus 24 shots verify bounded dense coverage. The historical unrestricted geometry-sweep failures remain separate. Stop for maintainer playtest before ricochet; dedicated sound and broad balancing remain deferred.

Guard size follow-up: the maintainer's feedback increases outer reach from 44 to 60 at every rank (+36.4%), preserving inner radius 16, damage and timing. MCP Aseprite redraws the matching effects and guard illustrations. **240 refreshed native checks PASS**, covering damage/shot clearing at radius 54, the new outer boundary and the existing guard behavior. Three source/export/runtime texture pairs, palette/alpha/tags and nineteen preserved icon columns pass; fresh native dual-color sequences and menus are inspected. This scoped adjustment does not rerun the earlier combined suite or language-server audit.

Guard rank/anticipation follow-up supersedes fixed reach: outer radii **60/72/84**, intervals **3/2/1.5 seconds**, unchanged damage/inner gap. A small team-colored bar fills for the final 0.6 seconds before each attack, without text or time numbers; recurring cadence includes it. MCP Aseprite rank variants match each salvo's snapshotted hitbox. **280 guard / 3,781 offer / 51 selection native checks PASS**, with clean exits; **106 diagnostic documents have zero issues**. Three source/export/runtime pairs, palette/alpha/tags and nineteen preserved old columns pass. Native bar-only warnings, rank-one/rank-three effects and updated menus were inspected. Stop for the next maintainer playtest before ricochet.

## Upgrade categories and personal choices — 2026-10-25

Every card now shows OFFENSIVE or UTILITY; energy recovery shows RECOVERY. Every selection reserves an eligible offensive and utility whenever both remain available, preserving acquired/new ranks, three unique cards, personal slots and deterministic co-op drawing. Exhausted categories never create invalid offers. Category evidence: **4,531 offer / 71 selection / 80 activation native checks PASS**, clean exits; **106 diagnostic documents / zero issues**. Inspected solo/co-op/wide cards have readable bounded category labels. Stop for playtest before ricochet.

## Step 13 ricochet checkpoint — 2026-10-29

The maintainer authorized ricochet shards after the guard checkpoint. Ricochet evidence: 101 headless / 103 native focused checks, 4,923 offer checks and affected combat/selection regressions pass. Editable exports match runtime PNGs and all previous icon columns remain unchanged. Catalog: 21 entries, three offensive/three utility slots. Human playtest and final balancing remain pending; stop before step 14. No commit or push requested.

Ricochet return revision (2026-10-29): maintainer-approved ordinary repeat contacts now alternate groups when fresh targets run out. Focused headless checks: 200 pass; chain/explosion/player-hit regressions: 188/203/41 pass. Rank budgets, decay and shared boss exclusions remain. See current evidence. Human playtest pending.

## Step 14 technical checkpoint — 2026-10-30

Current step 14 evidence records 10,080 maximal legal builds / 938,786 checks, the full 800-run economy replay / 16,324 checks, 48 actual collision reference-combat cases / 1,212 checks and 28 native catalog layouts / 2,312 checks, all with zero assertion failures. Native five-minute solo/co-op samples respect caps and return to three nodes after each of five teardown cycles. Timing spikes and different-day measurement limits remain explicit. The maintainer keeps the current XP cadence provisionally. Label geometry and two ricochet-only palette shades are corrected. Two real solo observations/qualitative feedback, final audio listening and performance acceptance remain pending; Phase 3 is not closed and Phase 4 is not started. The maintainer requested a local commit of this step 14 checkpoint on 2026-10-30; the phase remains open and no push is requested.
