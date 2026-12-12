# Gameplay roadmap

Updated: 2026-12-09.

**Goal:** a continuous survival shmup with varied builds, enemies and formations, increasing pressure over time, solo and local co-op.

**Current Side Shots contract (2026-10-28):** the maintainer requested the final-rank outer pair earlier and selected rank two. Ranks now emit 2/4/4/4 side projectiles plus the main cannon. The outer pair uses small native shots at rank two, medium native shots at rank three and the existing full size at rank four, with matching authored collision shapes. A subsequent rank-three visual request adds bright lateral glints and a short colored tail to its inner projectile's native frame, for both teams, without changing gameplay values or collision geometry. Outer damage remains 60% of the inner pair's per-shot 0.4/0.6/0.8/1 base; flight speed, spread, common modifiers and main-only lightning policy are unchanged. Cards show counts, pair damage and outer size/damage. Implementation and validation: 187 headless and 278 native targeted checks pass, with affected combat, offer, selection and balance regressions verified. Earlier final-rank-only outer-pair notes are historical. Await maintainer playtest.

**Current satellite contract (2026-10-28):** three Orbiting Satellites are granted at rank one and remain three at every rank. Upgrades grow their visual size to 100/125/150%, their matching core contact radii to 4/5/6px, and direct damage to 1/1.5/2. The 32px orbit, 1.25s orbit period, independent 0.625s spin and shared owner/group contact cooldown are unchanged. Menu descriptions show size and damage rather than additional satellite count. Implementation and validation: 315 headless and 408 native satellite checks pass, with offer/explosion/selection regressions verified. Earlier satellite counts and damage checkpoints below are historical.

**Current defensive contract (2026-10-26):** distinct defensive roles supersede earlier sphere contact protection. Reflection handles projectiles only; actual enemy/asteroid contact breaks it without absorbing damage, and beams bypass it. Retaliation independently protects against enemy or asteroid body contact and can trigger on the same collision. Projectiles and beams never trigger it. Updated selection copy, native ship icons and owner-colored reflection/golden explosion effects distinguish the roles. Reflection now restores its original red/blue sphere colors and icons at the maintainer's request. The maintainer rejected the generated mirror/starburst style. Later size feedback reduces rank one's radius to 48px (ranks two/three remain 80/96px) and replaces magnified explosion pixels with a native-size golden animation.

The split is implemented locally. Validation: 142 targeted reflector checks, 343 native defensive checks, affected combat/offer regressions and native presentation pass. Seventy-two unrelated atlas cells remain pixel-identical and both editable atlas exports match the updated PNGs. The selection suite passes its assertions but retains a documented MP3 shutdown warning. Await maintainer playtest.

**Selection input safety (2026-10-26):** firing no longer confirms upgrade choices. Enter/keypad Enter confirms for the keyboard owner, and Start confirms for the assigned gamepad owner. Held confirmation must be released before accepting the next queued choice. Start still pauses ordinary gameplay. Solo and co-op hints show these controls. See input and missile follow-up validation.

**Current Reactive Armor contract (2026-10-28):** the maintainer approved replacing extra injury invulnerability with delayed hull repair. A nonfatal hull injury starts one repair: restore one energy point after 8/6/4 seconds without further hull damage. New damage restarts the delay; one completed recovery restores only one point. Reflected or Retaliation-protected hits do not start or reset it. Ordinary one-second injury grace remains. A green personal HUD progress bar/countdown and `REPAIRED +1` feedback explain the effect, with explicit hull-damage and quiet-delay copy on the card. Implementation and validation: 74 headless and 122 native repair checks pass, plus affected defense, collision, offer and selection regressions. Earlier extra-grace checkpoints below are historical. Await maintainer playtest.

**Next step:** Step 14 verification remains in progress after maintainer acceptance of returning ricochets and local commit `a4108bb`. The maintainer explicitly retains the current XP cadence provisionally. Current evidence records 10,080 legal builds, 800 economy simulations, 48 combat cases, 28 native card layouts and five-minute native solo/co-op samples. Remaining gates are human XP/audio feedback and the documented performance limitations; no Phase 4 or balancing changes are included.

## Progress and delivery order

| Phase | Scope | Status |
| --- | --- | --- |
| Preparation, Phase 1 and art | Original identity, display, core combat, controls, plasma and graphics | Complete |
| 2 — Continuous survival | Seeded encounters, elites, first boss, survival UI and records | Complete; solo accepted, co-op playtest deferred |
| 3 — Experience and power-ups | XP, personal builds, original weapon sprites and audiovisual level-up choices | In progress; steps 1-4 and 6-13 implemented; plasma piercing, criticals, chains, micro-missiles, escort drones, orbiting satellites, impact explosions, guard blades and ricochet shards playable; human XP acceptance deferred |
| 4 — Enemies and density | Six combat roles, multidirectional entries, obstacle passages and escalating endless survival | Implemented for playtest; solo/co-op gameplay and XP pacing acceptance pending |
| 5 — Combat effects | Impacts, explosions, collections, upgrade feedback, UI motion, dynamic lighting and effects quality | Complete (2026-12-08); 5a to 5e accepted, merged to `master` on 2026-12-09 |
| 6 — Per-item visual identity | Distinct spawn, telegraph, hit and death visuals for every enemy, power-up and pickup, a shared explosion library and a spectacular Dread Ark death | In progress; 6a audit delivered, 6b explosion library approved; 6c telegraph look approved |
| 7 — Final balance | Complete solo/co-op runs, performance and regression checks | Planned; includes deferred co-op gameplay acceptance after power-up and balance rework |
| T — Player telemetry | Anonymous PostHog events for runs, builds, deaths and abandons on web, Linux and Windows | Complete (2026-12-04); release events confirmed in PostHog and the itch.io notice is published; feeds Phase 7 balance |

## Phase 2 — Continuous survival foundation

Closed on 2026-10-19: the maintainer accepts solo gameplay and explicitly defers the co-op gameplay playtest until after the power-up and balance rework. Automated solo/co-op regressions and native presentation checks pass; they do not replace the deferred human co-op acceptance. See the [validation checkpoint](phase_2_validation.md#phase-2-closure--2026-10-19).

Done: continuous seeded encounters, threat budgets, formations, enemy caps, survival timer, solo/co-op duration records, game-over and hiscore screens. Deterministic elites now have approved markings, a small health bar and a three-elite cap. Danger stays internal. F1/F2 adjust danger; N skips a regular encounter in debug mode.

New runs leave three seconds before the first formation, in solo and co-op. Pause freezes this opening respite; subsequent encounters retain their normal timing.

The Dread Ark has two phases, switching at 50% health. Phase one cycles rings, aimed salvos, spirals, aimed salvos and drones; phase two adds a dedicated beam attack. Rings keep a 30-degree opening; spirals alternate rotation with 16 / 20 emissions, and circular missiles travel more slowly than aimed salvos. Core health remains 650 solo / 1,040 co-op; cannons have 90 / 144 HP. Faster seeded repositioning combines acceleration, braking, short rests and height changes; beams lock its position. Its health bar has two segments without numeric health or phase text. Five-minute milestones and eight-second recovery remain in place.

Natural milestones enter `BOSS_APPROACH`: stop new formations, preserve existing enemies, asteroid fragments and enemy shots, then wait for an empty arena and 0.5 seconds of calm. Survival time continues; regular scheduling and the calm window respect pause. F12 retains immediate debug cleanup.

Rings and spirals emit round red energy balls from the central cannon mouth, with a local charge/fire/recovery effect and continuous phase hull animation. Aimed salvos retain elongated missiles. The new editable Aseprite assets use Lost Warden 64 exclusively. Attacks retain their charging animations without projected ring guides or beam-lane indicators.

Two optional destructible cannons have independent health, local shader hit feedback and persistent wrecks. Each destroyed cannon loses its targeted salvos and lateral beam; the core retains circular patterns and its wide central beam. Drone launches contain four solo / six co-op hunters, capped at eight / twelve including reservations; incomplete groups are skipped. Phase changes cancel pending launches and active boss missiles. Defeat chains hull explosions into a large final blast and strong screen shake.

Boss beams deal one energy point on contact and every 0.35 seconds of continued exposure, with independent player cooldowns. Leaving the damage core stops further drain.

Six regular encounter types now mix formation drones with hunters using distinct arrowhead interceptor sprites, dark neutral hulls and red sensors matching the boss palette; elites have amber armor. Their hull and exhausts face their actual velocity. Hunters pursue at 175 px/s, commit to a straight attack 64 pixels before reaching the player, then progressively turn downward after crossing the height locked at commitment. Boss reinforcements share this behavior and appearance.

Unmodified player beams stop at the first impact, damage only that obstacle and extend to the next target when it is destroyed. Phase 3's optional piercing utility extends this behavior; armor still blocks it. Boss armor, core and cannons use their own collision surfaces.

Debug tools: **F11** toggles compact metrics; **F10** opens the [paused full inspector](debug_screen.md); **F12** starts a boss immediately during active gameplay.

No implementation remains in Phase 2. Carry the deferred co-op gameplay acceptance into Phase 7, after the power-up and balance rework.

## Phase 3 — Create varied survival builds

The detailed plan and its delivery contract record the maintainer's direction and prototype values. Steps 1-4, 6-10 and standalone 12 are implemented. Automated XP measurement exists; human calibration acceptance and later offensive families remain pending. Execute only the requested numbered step, then verify and stop for review.

Replace direct drops with pooled XP and paused choices inspired by Vampire Survivors / Megabonk. Share XP in co-op with personal offers and three offensive plus three utility family slots per player. Acquired families stay for the run; rarity remains deferred.

Nomad retains its native manual secondary plasma beam and reserve, outside the offensive slots. Future ship signatures remain planning-only; no ship selection or permanent progression is included.

Prepare dormant models and a complete animated selection screen before activating XP, rewards, foundation ranks and HUD together. Deliver each offensive family in bounded checkpoints with editable sources, runtime sprites and native visual verification. Following the maintainer's playtest, piercing belongs to the manual plasma beam as a utility. The cannon's nearest-target electric arc is now playable: 1/2/3 other targets within 72/88/104 px, 45% pre-critical damage per jump and a 0.5-second personal cooldown. Obstacles block the links; secondary effects cannot recurse. Impact explosions are playable; ricochet shards remain pending. See chain evidence.

The three beam-piercing ranks cross 1/2/3 extra targets, add 20/30/40% initial damage and raise normal width from 8 to 10/11/12 px (overdrive 20/22/24 px). Each crossed target reduces subsequent damage and width to 80%. These prototype bonuses apply only with this utility, occupy one utility slot, grant no plasma and preserve manual drain and armor blocking. See beam verification.

Include refreshed player lasers, XP and dedicated plasma-cell sprites, upgrade icons and a strong level-up opening. Plan one musical sting/selection loop session per queued-level batch, with gameplay music resuming at its previous position. Follow the [selection audio scope](sound_design_plan.md#phase-3-selection-moment--brief-verified-2026-10-20) for production/listening; the full MusicDirector workstream remains separate.

First playable feedback (2026-10-20): XP orbs now use visible pulsing gold halos, with larger halos for high-value pickups. Retain the shared level and its progress bar in the HUD, without a numeric XP counter. Halos fade radially from ivory through gold to transparent amber; XP thresholds and selection information are unchanged.

Further approved follow-ups: 64px Nomad effect illustrations and matching 16px team miniatures; two three-rank utility families for plasma capacity (+25 per rank, up to 175) and cell recovery (+25% per rank, up to x1.75). They share the three utility slots, preserve current charge on acquisition, and retain manual beam drain/full-reserve overdrive. XP collection now plays a short dedicated procedural ping on Sounds, with bounded burst playback. These additions are playable prototypes; economy calibration and human audio/balance acceptance remain pending.

Verify that different choices produce different, useful builds before redesigning enemy pressure.

Micro-missiles fire autonomously at nearby visible targets, including during manual cannon or plasma use. Three ranks provide 1/2/3 missiles per volley, increasing native sprite sizes, damage 0.9/1.1/1.3 and intervals 1.10/0.95/0.80 seconds before common DAMAGE/FIRE_RATE adjustments. Each owner has at most three active/reserved missiles, speed 240 px/s, turn limit 240 degrees/s and 1.8-second lifetime. Physical impacts can critically strike but cannot trigger electric chains, piercing or ricochet; no intrinsic splash. Dedicated body/thrust/impact and card art ship together. See missile evidence.

Latest missile targeting revision (2026-10-26): launches retain their 90-degree screen-up cone. After missing or losing a target, missiles choose the nearest visible, unobstructed enemy strictly above their current position within the existing 220px range, including upper targets outside the launch cone. Further losses can retarget again; previously missed logical groups stay excluded, and targetless searches retry at 100ms intervals. Replacement guidance remains in the upper half-plane, without a downward U-turn or renewed lifetime. Cannon chains retain their existing targeting. See follow-up validation.

### Step 9 escort checkpoint — 2026-10-21

Escort drones fire straight aimed bolts independently of manual cannons/plasma. Ranks provide one / one / two companions (second drone at rank three), damage 0.6 / 0.75 / 0.9 and intervals 0.65 / 0.55 / 0.45 s before the common stat factors. Six active/reserved bolts are shared per owner; range is 180 px within a 90-degree screen-up cone (+/-45 degrees), speed 360 px/s and lifetime one second. Hulls bank with Nomad movement; reduced copies of its twin reactor effect share the current smoothed movement response and team palette. Visual emitters tuck inside the arena at the edges while player movement bounds remain unchanged. Drone impacts cannot trigger electric chains or consume the cannon chain cooldown; direct criticals remain available. Pause freezes support/flight; DYING removes both companions and cancels new owned emissions/procs. See escort evidence. Balancing remains deferred.

### Step 10 satellite checkpoint — 2026-10-21

Ranks provide one / two / three contact orbiters at radius 32 px, fixed period 2.5 seconds and contact radius 4 px. Direct damage is 1 / 1.25 / 1.5 before common DAMAGE; FIRE_RATE only scales the 0.50-second owner/group cooldown. All boss parts share one group, while P1/P2 keep independent timers and critical streams. Satellites do not block enemy shots; criticals and impact explosions remain compatible; the final 2026-10-22 revision restricts electric chains to the main cannon only. Dedicated Aseprite orbit/contact art, cards and miniatures ship together. Pause and deferred DYING cleanup are verified through actual physics. See satellite evidence. The preceding escort checkpoint is published as `f20c148`; this checkpoint remains local for playtest.

## Phase 4 — Redesign enemies, formations and density

- Revisit every existing enemy family and asteroid hazards; define clear roles and varied movement/attack patterns.
- Add the dive hunter, bomber and sniper. Expand formations with diagonals, pincers, escorts and coordinated mixed groups, keeping dodge openings.
- Increase spawn pressure as survival time passes. Tune density against the completed power-up system, with readable attacks and measured solo/co-op performance.

The first Dread Ark victory unlocks an authored side pincer and an endless catalog of fleet, ambush, debris, elite hunt and crossfire encounters. Regular combat time drives three-minute tiers after the first victory. Bosses return after five minutes of regular combat and preserve the attained tier. The six new families are the dive hunter, bomber, sniper, rear stalker, bastion and assault commander. Rear entries reserve a slot before showing their one-second warning, and commander reinforcements wait for its signal. Three debris rows share an opening, and advanced debris passages add a bomber on the opposite side. Elite hunts recur within five encounters and carry an unfulfilled promotion forward if all three elite slots are occupied.

The Phase 4 headless suite exercises deferred spawning, seed reproducibility and one hour of scheduling in solo and co-op with simulated kills and boss defeats. Native gameplay acceptance and an in-game XP-per-minute comparison remain open.

## Phase 5 — Combat effects

Delivered on `feat/phase-5-vfx` in sub-steps. Each one is restated before work and stops for a maintainer playtest.

- **5a — Combat feedback:** accepted by the maintainer on 2026-12-06.
  - Effects: impact sparks, enemy explosions, white hit flashes, a plasma beam energy shader with overdrive pulse, and a dedicated boss beam shader whose side lanes start at the cannons.
  - Power-ups: lightning bolts, impact rings, missile and ricochet trails, blade afterimages, satellite wakes, a pulse ring and sphere effects.
  - Player hits get a hit-stop with steel chips.
  - Remaining player particles were converted to `CPUParticles2D` for the web build.
  - Validation: targeted headless suites pass and GL Compatibility captures were checked. Failures in `test_alpha_9_balance`, `test_boss_pressure`, `test_boss_parts`, `test_progression_activation` and `test_enemy_feedback` predate the change.
- **5b — Orbs and level-up:** accepted by the maintainer on 2026-12-06.
  - Orbs: a pulsing pixel halo shader with a per-orb phase taken from the spawn position, so no seeded randomness is used. A gold trail shows only while an orb is attracted, and collection spawns a small gold burst.
  - HUD: the gold XP fill zooms and brightens on each gain while the empty track stays still. On level-up the bar flashes and the level label pops in gold, even while the upgrade screen pauses the game.
  - Upgrades: gold sparks rise from the ship that took one. They replace the planned level-up ring, which the maintainer rejected for player hits.
  - Validation: XP orb, HUD, level-up, selection and regression suites pass. Failures in `test_upgrade_offers`, `test_progression_activation` and `test_xp_economy` predate the change.
- **5c — UI motion:** accepted by the maintainer on 2026-12-06.
  - Upgrade screen: the selected card gets a rounded pixel outline shader in team color, with two runners circling it. It turns gold once the choice is confirmed, and changing card pops it. Cards slide in one after another.
  - Screens: the shared `UiMotion` helper slides the HUD columns in at run start. Menus grow in with staggered buttons, the pause overlay fades in with a dropping header, and the game-over title stamps down before its stats.
  - Boss banner: a hazard-striped WARNING banner inside the playfield on boss start, and a gold DESTROYED variant on defeat.
  - Validation: selection, HUD, boss, debug, native-scale and start-screen suites pass. Failures in `test_screen_fades` and `test_wave_progression` predate the change.
- **5d — Dynamic lighting:** accepted by the maintainer on 2026-12-06.
  - Ambience: a subtractive light limited to a light-mask bit shades ships, enemies and the boss. Shots, pickups and effects keep full brightness, so threats stay readable. `CanvasModulate` was dropped because it dims everything on its canvas. A `Shade` modulate darkens only the gameplay background.
  - Lights: capped `PixelLight` points with a stepped, dithered texture light reactors, the plasma beam muzzle and impact, explosions and the boss death. Magenta columns follow the boss beam lanes. Background clouds, planets and debris catch the lights without the ambience, and explosion frames leave the ambience as light sources.
  - Bloom: the Compatibility renderer has no 2D glow. Shots, missiles and beams are drawn again into a quarter-resolution capture, blurred there and added over the world. The glow stays off beam bodies, which keep their colors.
  - Cost on desktop: about 0.1 ms per frame for lights and 0.2–0.3 ms for bloom; 5e measures the web build. Normal maps stay optional until the maintainer approves their art cost.
  - Validation: every suite matches a baseline run of the branch before 5d.
- **5e — Performance and effects quality:** accepted by the maintainer on 2026-12-08.
  - Effect caps: the eight effects that scanned their whole group on every spawn now keep a static counter, updated on tree entry and exit. With 40 bursts alive, a cap check drops from about 0.68 µs to 0.10 µs.
  - Option: `EFFECTS: FULL / REDUCED` in the options menu, saved as `config.reduced_effects`. Old saves load as `FULL`. A static `EffectsQuality` flag keeps effect scripts free of autoload identifiers. A group call applies a change at once, even mid-fight from the pause menu.
  - Reduced mode removes the bloom (both captures stop rendering), all lights including the ambience, trails and blade afterimages. It halves burst particles, screen shake and full-screen flash strength. Hit flashes, shots, warnings and the boss banner do not change.
  - Bloom: softened to intensity 0.8 and spread 0.85 after playtest feedback.
  - Cost on desktop, in a dense scene: 1.93 ms per frame in `FULL` and 1.62 ms in `REDUCED` (−16%).
  - Web, debug build in a Chromium browser on a 120 Hz screen: 120 FPS in menus, waves and a dense boss fight. The engine uses about 3.3 ms of main-thread time per frame in both modes. A few isolated 33–42 ms hitches appear when the boss first shows up, probably first-use shader compilation. Low-end devices and co-op remain unmeasured.
  - The web build stays single-threaded: threads would not move game logic or rendering off the main thread, and they need cross-origin isolation on itch.io.
  - Validation: every suite matches a baseline run. The new `test_effects_quality` covers persistence, old saves, live switching and counters.

All particles use `CPUParticles2D`, because GPU particle shaders fail on the web build.

## Phase 6 — Per-item visual identity

Give each enemy, power-up and pickup its own readable look in every state (spawn, telegraph, hit, death, elite) instead of the shared Phase 5 effects. Scope: GitHub issue #6. Delivered on `feat/phase-6-vfx` in sub-steps; each one stops for a maintainer playtest.

- **6a — Audit and style guide:** one sheet per item with GL Compatibility captures, readability/identity/cost scores and a keep/tweak/redo decision, kept as a local working document (`docs/phase_6_vfx_audit.md`, untracked like other journals). Role colors, telegraph rules, explosion tiers and budgets extend the [color palette](color_palette.md). No gameplay code.
- **6b — Explosion library:** shared S/M/L explosions with ragged, see-through smoke, a fireless rock break-up in two sizes, energy and debris sheets, drawn in Aseprite (`assets/sources/effects/explosion_*.aseprite`). Each `EnemyDefinition` picks an `ExplosionStyle` (`data/effects/`), played by `SpriteExplosion`; it replaces the per-enemy `explode` frames and the Phase 5 disc fireball (`PixelExplosion`, removed). Enemy `explode` animations now only hide the hull and time the node. Each style also sets its screen shake; close explosions stack up to a cap of 20 (36 for one scripted heavy impact). Elites reuse their tier at 125% with a 40% stronger shake and flash. The Dread Ark death keeps its hull chain and shockwave but now uses the shared M blasts and a 2.25x L core (full rework stays in 6e). Approved by the maintainer in playtest captures.
- **6c — Base enemies:** Razor Wing, Razor Fighter, Talon Interceptor, Siege Turret, Grave Carrier and its turret, asteroids. Shared `ShotTelegraph` (`scenes/effects/shot_telegraph.gd`): a 2 px ring closes on each muzzle in Hazard Orange and turns Flash White before the shot. It follows the volley timer or an explicit charge and never changes firing timings: 0.35 s on the Razor Fighter, Talon Interceptor and carrier turrets, 0.6 s on the Siege Turret aim and the Grave Carrier fan, plus a wider ring for the Siege Turret volley. Mounted turrets tint only their hull. Hit flashes leave the ambient shading while they last, so they peak at true white instead of grey. Faster late-run and elite fire rates never cut a cue under 0.35 s (0.6 s for heavy attacks): shorter delays are stretched to that floor, longer ones keep their value. Arrivals from the top and sides get blue edge chevrons (Grave Carrier warp-in color) shortly before a queued spawn and while the ship is off the playfield, fading inward once it enters; spawn timings are unchanged. The Razor Wing has no attack beyond its contact path, so it only gets the entry cue. The Dive Hunter charge (Phase 4 enemy, done here on request) now shows a 2 px dashed lane with a small arrow head marching along the dive in the same orange-to-white style, and its hull sprite backs off 3 px during the 0.65 s wind-up; the collider and timing are unchanged. The Bomber area strike was invisible: a cosmetic `BomberMissile` salvo of five shells per zone (three in REDUCED) (`scenes/effects/bomber_missile.gd`, sprite in `assets/sources/effects/bomber_missile.aseprite`) now launch in a staggered fixed pattern from the Bomber, spread inside each zone and all land on the strike frame (one M blast with the shake, S blasts for the others, both from debris-free strike styles `explosion_strike_m/s.tres`). The Bomber hull is no longer flipped (nose toward the player) and, at the maintainer's request, it backs off at 40 px/s instead of 95 px/s after its strike, staying a target about 2.4 s instead of 1 s; it still strikes once per pass. The Sniper, Bastion and Assault Commander hulls are no longer flipped either, and the Rear Stalker climbs in nose first from behind the players, then turns to face them during its 0.35 s aim (sprite rotation only). The Grave Carrier hull is flipped too (nose toward the players), with its front cannons, turret mounts and reactor particles mirrored onto the flipped hull; firing directions and timings are unchanged. They have no hitbox and follow the Bomber countdown, so zones, damage and timing are unchanged; the zone rings move to the 2 px orange-to-white style. The Sniper, Rear Stalker and Bastion aim cues use the same compact arrow (70 px at most, 3 px head), and the Assault Commander ring follows the 2 px orange-to-white style. Readability pass: the foreground speed streaks draw under ships and shots, fewer (28, 14 in REDUCED) and fainter (peak alpha 0.32); the background drops its warm amber stars and keeps stars on the far layer only, while nebulae, stations and planets stay. Look approved by the maintainer; elites inherit everything.
- **6d — Phase 4 enemies and elites:** Dive Hunter, Bomber, Sniper, Rear Stalker, Bastion, Assault Commander (telegraphs, orientation and Bomber missiles landed in 6c). Elites of every family now trace their silhouette edge with a pulsing Pale Violet rim, drawn by the shared enemy hit-flash shader (no extra node or material; the hit flash still covers it; kept in REDUCED like other threat markers); style approved by the maintainer. Arrivals from behind the players (Rear Stalker) use the edge chevron in Hazard Orange, doubled, with the same 1 s lead as the old warning, instead of a separate 1 px marker. The Assault Commander reinforcement call sends two arrival-blue rings (one in REDUCED), tying it to the chevrons of the ships it calls. Hit reactions keep the shared white flash from 6c. Phase 4 hulls follow one continuous facing rule (hull sprite only, no hitbox change): they ease toward their path while moving (nose first from any side), toward their target while aiming and firing, then swing into their exit; slow drifts under 15 px/s keep the last heading, and a U-turn takes about 0.3 s. It replaces the 6c Rear Stalker turn. At the maintainer's request (gameplay change), hold positions now stay 72 px inside the playfield edge instead of 41–46 px (Sniper 41, others 46), and a Rear Stalker entering from a side no longer holds at its off-playfield entry column. No other gameplay or timing change.
- **6e — Dread Ark death:** in progress. A 3 s agony (orange seams opening across the hull, a white flicker that quickens, the wreck trembling and sinking, blasts walking from the wings to the core, each cannon still attached torn off and tumbling away while the hull switches to its damaged sheet), then the layered final blast: white flash, 2.25x L fireball, shock rings, a short slow-motion beat (x0.3 for 0.45 s real time, through the shared `HitStop`) and eight drawn hull debris pieces (`assets/sources/effects/dread_ark_debris.aseprite`) tumbling over the fireball. The DESTROYED banner and the reward orbs now wait for the final blast (`Events.boss_wreck_exploded`): the boss XP is scattered over 14 orbs (2 large, 12 small; 5 large in `REDUCED`) with the same total, plus the plasma cell. Score, kill credit and wave timing still follow the killing hit. `REDUCED` halves the agony blasts, drops the flicker and throws four debris pieces. The beam charge is now drawn in its lanes: dashed Hazard Orange edges of each damage corridor over the unchanged 0.96 s charge (above the 0.6 s heavy lead), sparks converging on the cannon mouths (2 in `REDUCED`), Flash White for the last 30 %. Original art only.
- **Asteroid pass (before 6f):** done. Asteroids redrawn from Lost Warden 64 entries only by `scripts/art/asteroid_gen.lua` (32 px chunky plates, dark seams, bold craters, dark border, one bronze vein; 3 small and 4 large variants), and rocks now bounce off each other: a deterministic circle bounce weighted by size, overlapping arrivals easing apart sideways above the screen, a 0.4 s grace for fresh fragments, and no contact inside one debris wall so its opening stays clear.
- **6f — Offensive power-ups:** accepted by the maintainer on 2026-12-12. Impact explosions use 6b-style team fireballs drawn natively per rank (48/60/72 px, `impact_explosion_<team>_<rank>`) that nearly fill the damage reach, replacing the 768x576 disc sheet. Micro-missile hits play a dedicated 24 px team pop (`micro_missile_impact_<team>`) with a random quarter turn and mirror. All are built by `scripts/art/build_explosions.lua`. Escort drones launch from the ship and grow into their slot over 0.3 s, then leave the same team pop when they go. `ShockRing` gains a soft mode (flat see-through fill and a smoothly fading 1 px ring instead of dithers), used by impact explosions and by the retaliation pulse, whose 1792x672 ring sheet is removed. Energy chains light up one jump after another (20 ms apart), glow through the bloom with a soft team halo and pop a short light at each target. Guard blades (done after 6g at the maintainer's request) are drawn as pixel sectors instead of the 1920x1152 sheet, now removed: a see-through team fill with a motion smear, a glowing outer edge, a white leading edge while they move, a spark and light where the arcs meet, and an edge that widens and sheds sparks as it fades. Their reach grows from 60/72/84 px to 80/96/112 px and each blade from 40° to 50° wide (start angles moved 5° in to stay in front of the ship); damage and cadence are unchanged. Critical hits, orbiting satellites and ricochet keep their Phase 5 look. Piercing is out of scope because it is not in the upgrade catalog. Apart from the guard blade reach, no damage, reach or timing change.
- **6g — Defensive and foundation power-ups, pickups:** accepted by the maintainer on 2026-12-12. Upgrades whose effect was invisible get short cues built from existing effects, without new sheets. SPEED lengthens the reactor flame per rank and flares it when taken. ORB_MAGNET shows a gold ring at the new attraction radius. FIRE_RATE adds a team muzzle flash that grows with the rank. DAMAGE gives shot impacts a few more sparks and a wider flash per tier. Reactive armor repairs pop a green pulse on the hull, BEAM_RECHARGE rings cyan on each plasma gain, and beam piercing throws a narrow spray along the beam at each target it passes. These one-shot rings use a new `ShockRing.pulse` in soft mode, drawn behind the ship. Plasma cells pop like XP orbs, in plasma colors. The legacy `power_up` pickup is no longer spawned in game and is left as is. Shield, side shot, energy, score and beam capacity keep their current look. No gameplay change.
- **6h — Web performance and `REDUCED` check.**

Web budget: a dense scene in `FULL` stays at or under 4 ms of main-thread time (5e reference: 3.3 ms), and `REDUCED` costs no more than today. `CPUParticles2D` only, existing caps, no new permanent `PixelLight`, no new full-screen pass, shaders reused. Bonus: prewarm shaders to remove the 33–42 ms boss-appear hitches.

## Track T — Player telemetry

A parallel track that measures real play to guide Phase 7 balance. The [telemetry plan](telemetry_plan.md) defines the tool (PostHog with the experimental posthog-godot SDK, with a plain HTTP fallback), the readable event catalog, privacy rules, dashboards and steps T1-T6. A single `Telemetry` autoload listens to `Events`; gameplay code never calls the analytics SDK. Gameplay changes are limited to the `player_damaged` and `salvage_recovered` signals and a damage `source` passed along hit calls. Telemetry stays anonymous, is always on in release builds (no in-game toggle), uses the PostHog EU host, and is off in debug and editor runs. The project API key lives in a git-ignored file.

Closed on 2026-12-04: the maintainer confirms release telemetry arrives in PostHog and the itch.io notice is published. Maintainer decisions (2026-12-03) are recorded in the telemetry plan.

## Delivery rules

- Implement only the requested step, verify it, then stop for maintainer review.
- Complete the power-up rework before the full enemy/formation redesign and density tuning.
- Keep seeded gameplay reproducible, collision/pooling operations safe, and old saves compatible. A run ends when every player is dead; upgrades reset for each run.
- Permanent progression remains deferred to a separate approved roadmap. Audio follows its own plan.

## Detailed references

The detailed task notes this roadmap used to link (plans, contracts and validation evidence under `aidd_docs/`) were removed in commit `50a87c5`; their titles stay as plain text and the files remain in git history.

- [Technical requirements and history](gameplay_rework_reference.md): retained numerical rules and acceptance criteria. This concise roadmap controls current status and ordering.
- [Phase 2 validation](phase_2_validation.md): implementation evidence and known issues.
- [Sound design plan](sound_design_plan.md): separate audio workstream.
- [Telemetry plan](telemetry_plan.md): track T, player analytics.

### Step 11 impact explosion checkpoint — 2026-10-21

The first accepted compatible direct impact can create one explosion: radius 24/30/36 px with real collision-shape overlap, 70/90/110% modified pre-critical damage and every additional hull reached by the brief expanding disk. Cannons, missiles, drone bolts and satellite contacts share a 0.30-second owner cooldown unaffected by FIRE_RATE. Secondary damage cannot recurse or critically strike; per-effect histories allow chain/blast stacking on ordinary hulls, while direct-target and boss exclusions remain shared. Dedicated eight-frame Aseprite explosions, cards and miniatures preserve Lost Warden 64 and personal ownership. Explosion evidence records the initial tuning checks; the wave correction adds 263 native checks after the approved expanding-wave revision and affected regressions. Cards show +25% / +50% radius over rank one. Broader final balancing and new audio remain deferred. Stop for playtest before step 13.

### Explosion reach and effect compatibility revision — 2026-10-22

The maintainer requested more effective splash and percentage-based descriptions. Explosion radii increase from 20/26/32 to 32/40/48px; a physics circle now intersects actual enemy hulls instead of filtering center positions. Ray checks preserve obstacle/armor occlusion and boss-group exclusions. The visual source/export grows to native 96px cells. Selection cards show base blast / +25% / +50% radius relative to rank one, without pixel units.

`PlayerHitSnapshot` owns the explicit source/modifier policy. Electric chains are allowed only for main/side cannon hits. Missile, drone and satellite snapshots discard the chain modifier, while explosion/critical support remains separately authorized. Plasma, reflected, secondary and unregistered sources receive no combat effects by default. Queue guards use the same policy; future effects/sources must opt in. This fixes the remaining satellite lightning path without per-weapon exclusion patches. See the updated explosion and chain evidence.

### Final playtest tuning — 2026-10-22

The maintainer also excludes side shots from electric chains. Main and side emissions now have distinct source kinds under the same centralized policy, including both extra side shots at the final rank. Only the main cannon can trigger lightning; main-only wording appears on its card. Explosion radii shrink by 25% at every rank and damage doubles: 24/30/36px, 70/90/110% pre-critical damage. Percentage-based radius descriptions and real hull-overlap detection remain. Native explosion (171), chain (200), selection (48) and activation (76) checks pass; affected regressions and 93 editor diagnostic documents are clean. Stop for playtest before step 13.

### Approved expanding-wave correction — 2026-10-22

The latest maintainer-approved plan replaces the instant capped splash with a physics-timed wave. Radius begins at 25%, reaches its authored 24/30/36 maximum in 120ms, damages all overlapping additional hulls once through 160ms, then leaves inactive fragments until 320ms. Damage stays 70/90/110% pre-critical; owner cooldown stays 0.30s. Ordinary hulls no longer shield their neighbors. Chain and blast damage stack on ordinary enemies, while direct-origin and boss-group exclusions stay shared. Main-only lightning and the centralized source policy are preserved.

Current wave evidence records 263 clean native checks, six moving enemies, both synergy orders, lifecycle/saturation, refreshed Aseprite art and clean diagnostics. Cards now describe an area rather than four targets. Stop for maintainer playtest before step 13; no commit/push is requested.

### Steel satellite revision — 2026-10-22

After accepting explosions for now, the maintainer approved metallic spiked satellites with a 1.25-second orbit and an independent 0.625-second spin. The first flat art draft was rejected during implementation; the delivered Aseprite MCP replacement has beveled steel cores, four tapered decorative spikes, asymmetric team inserts and separate editable source layers. Both icons match. Counts, radius-four core contacts, damage, cooldowns and main-only lightning remain unchanged. Final satellite **364 native checks**, affected regressions and **93 clean diagnostic documents** pass. See current satellite evidence. Stop for this playtest; no ricochet work or commit/publication is included.

### Satellite rotation simplification — 2026-10-22

The maintainer requested one canonical satellite sprite per player, rotated by script. The runtime now rotates only Sprite2D continuously, retains reflection/contact frames and leaves the core collider unchanged. The Aseprite source has two team rows (16x32 frames, 128x32 sheet) rather than eight directions per team. Periods and combat remain unchanged. Native satellite 364 / explosion 263 checks and 93 clean diagnostic documents pass. See current evidence. Stop for satellite playtest.

### Defensive utility pack checkpoint — 2026-10-22

The maintainer-approved defensive plan is implemented locally. The former shield reward is now a three-rank sphere: 3/5/7 charges, recharge 8/6/4 seconds, radius 20, reverse-trajectory reflection, body and continuous-beam protection. Reactive armor adds +25/50/75% ordinary injury grace without longer slowdown/flash. Retaliation triggers on rupture/nonfatal injury: damage 2/3/4, radius 32/40/48, four-second owner cooldown, a synchronized 160ms active wave and inactive fragments through 320ms. It clears hostile shots without recursive effects. All three share existing utility slots; the catalog has 19 entries.

Original Aseprite art, both team cards/miniatures, compact event-driven HUD state and safe ownership/pooling ship together. Evidence: 292 native defensive checks, affected weapon/progression/boss regressions, 102 clean diagnostic documents and exact asset audits. The full historical collision sweep retains documented preexisting failures; targeted foundation geometry passes. Stop for maintainer playtest. No commit/push, extra slots, broad balance or ricochet work is included.

### Retaliation emergency countermeasure — 2026-10-26

Historical checkpoint: the current defensive contract above supersedes its asteroid exclusion and shield priority.

The maintainer approved a defensive rework of Retaliation Pulse, then restricted its activation to direct enemy body contact: a ready charge cancels the next enemy collision threatening the hull, including a lethal one, and grants brief protection while releasing a stronger 360-degree counterattack. Enemy projectiles, beams and asteroid bodies cannot trigger it. Once activated, its short protection still covers all incoming damage. The reflector sphere takes priority; its rupture preserves the pulse for the next enemy hull collision. Initial playtest values are damage 4/6/8, radius 64/80/96, cooldown 12/10/8 seconds and 0.6 seconds of protection. This is a scoped Phase 3 utility revision; broad balance and ricochet remain deferred. See the implementation and acceptance contract.

Implemented locally with ready/protected indicators, a larger synchronized wave and updated selection copy. The contact-only correction passes 263 headless and 350 native defensive checks, hull-contact and player-hit regressions, and native solo/co-op/wide captures. Validation also retains the preceding combat/progression regression results. Await maintainer playtest of the provisional values.

A follow-up collision investigation reproduced brief enemy overlaps discarded before the post-movement contact query, including while the pulse was ready or cooling. Enemy callbacks now preserve confirmed unshielded contacts, and boss parts retain their actual surface identity. Hull-contact checks pass 75 headless / 81 native, with the 263 / 350 defensive checks and player-hit/boss-part regressions still passing. Protection duration and balance values are unchanged.

### Hull contact and build capacity checkpoint — 2026-10-22

The maintainer-approved contact reliability plan fixes the hunter's undersized stationary collision hull and prevents shield body cooldown from granting immunity after rupture. The player's forgiving central hitbox and last-impact absorption remain. Three offensive plus three utility slots now apply in data, offers, debug, personal co-op builds, selection and HUD; owned ranks remain upgradeable. No weapon category, damage, speed or sprite changes are included.

Validation: 5,401 native checks pass, 104 diagnostic documents are clean and native contact/selection states are inspected. Seven historical hunter geometry failures disappear; 31 unrelated historical assertions remain, with no new errors. Playtest a fresh defensive build with the reduced offensive capacity before ricochet.

### Guard blades checkpoint — 2026-10-24

The maintainer-approved guard blades plan adds the final requested close-range defensive attack as an ordinary offensive family. Two screen-up, player-following blades sweep the front over 280ms, then leave 120ms of inactive fragments. Ranks deal 2/3/4 damage at 3/2.5/2-second intervals; common DAMAGE applies once, FIRE_RATE does not. Both blades share one accepted hit per hull/boss group, clear covered hostile shots and respect armor. Crits, chains, explosions and ricochet never trigger. Reflected/friendly shots and continuous beams remain intact.

Original Aseprite effects, paired team cards/miniatures, ordinary offers/HUD slots, debug state and an optional empty audio hook are implemented locally. The live catalog has 20 entries and still enforces three offensive/three utility families. Evidence: 228 dedicated native checks, 5,323 native checks including affected regressions, 106 clean diagnostic documents, exact source/export/runtime texture parity and all nineteen prior atlas columns preserved. Stop for guard-build playtest before ricochet; no new commit/push or broad balancing is requested.

Guard-blade size playtest revision: outer reach is now 60 instead of 44 (+36.4%), with the inner gap still 16 and unchanged damage/timing. MCP Aseprite effects and guard icons match the new geometry. The refreshed dedicated fixture passes 240 native checks, including hull damage and hostile-shot clearing in the added reach; palette/export/import audits pass. Stop for the next maintainer playtest.

The next maintainer-requested guard revision supersedes that fixed reach: ranks now reach 60/72/84 (+0/+20/+40%) at 3/2/1.5-second start intervals, preserving the inner gap and damage. A tiny personal bar fills above the ship in the last 0.6 seconds before activation, including acquisition; recurring warnings fit inside the interval. It has no numeric time or text. Native rank art, card percentages and tests are updated. Fresh 280 guard, 3,781 offer and 51 selection checks pass; 106 diagnostic documents and art/export/import audits are clean. Stop for playtest before ricochet.

Guard convergence follow-up (2026-10-25): both arcs end at -90 degrees, superimposing screen-up instead of crossing beyond each other. Their geometry and animation share this new endpoint; other values stay unchanged. All 286 refreshed native guard checks pass, including equal final rotation/center/frame at every rank, with inspected convergence/cooling captures. Stop for playtest before ricochet.

Visible meeting correction after playtest feedback: the endpoint-only change aligned the arcs too late, when the bright edge vanished. They now converge in 160ms and remain identically superimposed, bright and active for 120ms. MCP Aseprite terminal/cooling frames and right-hand mirroring match this hold; damage/cadence/reach and total lifetimes stay unchanged. Fresh 300 guard and 3,781 offer checks pass, 106 diagnostic documents are clean, and palette/source/export/import audits pass. A native before/after preview is recorded in the guard evidence. Stop for the next maintainer playtest.

### Upgrade category choices — 2026-10-25

The maintainer requests visible categories and an offensive/utility choice at every level. All cards now identify OFFENSIVE or UTILITY; consumable energy identifies RECOVERY. Every personal hand reserves an eligible offensive and utility whenever both categories remain available, including rank upgrades at full slot capacity. Existing acquired/new guarantees, three distinct offers, slot limits, weighted draws and co-op RNG isolation remain. Exhausted categories yield only the remaining eligible offers. See category validation. Stop for playtest before ricochet.

### Ricochet propagation playtest revision — 2026-10-29

The maintainer requested more rebounds and more shards per rank after finding the original effect too close to lightning. Ranks now emit 1/2/3 independently traveling shards with 3/4/5 accepted-target budgets each, shared root/boss exclusions, distinct initial targets and partial volleys under the unchanged four-shard owner cap. Native 16px travel/impact art is more visible. The missing player-one selection icon is corrected in both source atlases and imported textures. See current ricochet evidence. Stop for playtest before step 14.

### Returning ricochets — 2026-10-29

Approved after the selection illustration revision: ricochets prefer new targets but can return to previously hit surviving ordinary hulls after an intervening hit. Two enemies support alternating physical returns; a lone enemy cannot self-loop. Existing 3/4/5 impact budgets, decay, flight limits and shared boss exclusions remain. Lightning retains unique-target propagation. See return validation. Await playtest before step 14.
