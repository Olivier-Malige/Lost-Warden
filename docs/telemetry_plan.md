# Player telemetry plan

Created: 2026-12-02. Status: **complete** (2026-12-04), track T of the [gameplay roadmap](gameplay_rework_plan.md). Steps T1-T6 are implemented; the maintainer confirmed release events in PostHog and the published itch.io notice. Maintainer decisions are recorded at the end.

**Goal:** learn how real players play (survival time, deaths, builds, abandons) on itch.io web, Linux and Windows, with readable events that answer concrete balancing questions. Free and anonymous.

## Tool choice

**PostHog Cloud** (free tier: about 1 M events per month) with the official **[posthog-godot](https://github.com/PostHog/posthog-godot)** addon.

- Pure GDScript, Godot 4.5+, MIT: works on web exports, Linux and Windows.
- Built-in batching, persisted offline queue (`user://posthog`), retry with backoff, `flush_on_quit`, sessions (30 min inactivity), automatic error capture, `before_send` filter, opt-out.
- **Risk:** the SDK is labeled Beta in PostHog docs and "experimental, not production-ready" in its README (0.1.x). Only Chromium was tested for web. Step T1 validates it on our three targets before anything else.
- **Fallback:** if T1 fails (web CORS, crashes, queue issues), keep the same `Telemetry` API and replace the SDK with a small `HTTPRequest` sender to PostHog's `/batch/` endpoint. Event design below does not change.

Volume estimate: about 100 events per run, so the free tier covers about 10,000 runs per month.

## Architecture

```
Events (existing signals) ──► Telemetry autoload (core/telemetry.gd) ──► PostHog autoload (addon)
                                     │
                                     └─► readable console line in debug builds
```

- `addons/posthog/`: the SDK, pinned to one release ZIP and committed (third-party, MIT).
- `core/telemetry.gd`, autoload `Telemetry`: the **only** script that calls `PostHog`. It listens to `Events`, keeps the current run context and sends events. Gameplay code never calls PostHog.
- `data/telemetry/telemetry_config.tres` (`PostHogConfig`): EU host, batching values, `app_version` from `application/config/version`. **No API key.**
- `data/telemetry/posthog_key.cfg`: git-ignored file holding only the project API key (`phc_…`), read at startup. Without it, telemetry stays off. Godot still packs it into exports, which is expected: a project key is write-only and ships inside every client build.
- Gameplay changes are limited to new `Events` signals where data does not exist yet (see T4).

## Readable event rules

1. Event names are `snake_case`, object then past-tense verb: `run_started`, `upgrade_picked`, `player_died`.
2. Every event carries the same **context properties**, so any event can be read on its own:

   | Property | Example | Source |
   |---|---|---|
   | `$app_version` | `0.10.0` | added by the SDK |
   | `$os` | `Web` / `Linux` / `Windows` | added by the SDK |
   | `distribution` | `release` / `preview` (web preview of `master`); missing on events sent before Alpha 12 | `application/config/distribution`, set by the preview workflow; also on the SDK's own events |
   | `mode` | `solo` / `coop` | `global.coop` |
   | `run_id` | short random id | `Telemetry` |
   | `run_time_s` | `312` (integer seconds) | `run_time_changed` |
   | `wave` | `7` | `wave_changed` |
   | `encounter_id` | `hunter_pincer` | `encounter_started` |
   | `level` | `9` | `progression_changed` |
   | `score` | `48210` | `score_changed` |
   | `act` | `1` / `2` (2 after the first boss victory) | `boss_defeated` |

3. Builds are sent twice: a readable string `build = "plasma_pierce:2, satellites:3, reactive_armor:1"` for reading, plus flat fields `build_offensive_count`, `build_utility_count` for filtering. No nested dictionaries.
4. Numbers are rounded (seconds as integers, ratios to 2 decimals). No per-frame or per-kill events.
5. Co-op events carry `player_id` (`player1` / `player2`) when they concern one ship.
6. In debug builds, `Telemetry` also prints one line per event, for example:
   `[telemetry] run_ended run_id=3b2d01d5 mode=solo run_time_s=65 wave=1 encounter_id=hunter_pincer level=3 score=1200 reason=death eliminations=14 max_combo=7 real_time_s=61 is_new_record=false`

## Event catalog

| Event | When | Specific properties | Question it answers |
|---|---|---|---|
| `run_started` | `world_requested` (Solo / Co-op chosen) | `controls_p1` (and `controls_p2` in co-op: `keyboard`, `gamepad1`…), `sound`, `music`, `fullscreen`, `reduced_effects` (Alpha 11) | How many runs per player and session? (PostHog counts per user) |
| `encounter_started` | `encounter_started` | `encounter_number` | How far do players get? |
| `upgrade_offered` | `upgrade_selection_requested` | `player_id`, `offers` (ids), `selection_level` | Which upgrades are shown most? |
| `upgrade_picked` | `upgrade_choice_applied` | `player_id`, `picked`, `rejected`, `choice_time_s`, `build` after pick | Pick rate per upgrade; slow, hard choices |
| `salvage_recovered` | `salvage_recovered` (empty offer hand) | `player_id` | Do builds cap out too early? |
| `player_hit` | `player_damaged` (hull damage, including the killing blow) | `player_id`, `source`, `energy_left`, `contact` | What hurts players most? |
| `player_died` | `player_damaged` with `energy_left = 0` | `player_id`, `hit_by`, `build` | Where and why do players die? |
| `player_revived` | `player_revived` (co-op, a pilot takes a hull cell from the partner) | `player_id`, `donor_id` | How often do duos use the revival? |
| `boss_started` | `boss_started` | `boss_id` | How many reach the boss? |
| `boss_phase_changed` | phase changes in `boss_health_changed` | `boss_id`, `phase`, `boss_time_s` | Which phase blocks players? |
| `boss_defeated` | `boss_defeated` | `boss_id`, `boss_time_s` | Boss length and win rate |
| `run_heartbeat` | every 60 s of unpaused play | `kills_per_min`, `xp_per_min`, `enemies_avg` (live enemies), `ttk_avg_s` (spawn-to-kill seconds) over the last minute, `in_boss` (Phase 7a); `fps_avg`, `fps_min` over the minute and co-op `players_alive` (Alpha 11) | Abandons where `run_ended` never arrives (closed web tab); pacing per minute of play |
| `run_ended` | game over, menu exit, restart, window close or Exit button | `reason` (`death`, `quit_to_menu`, `restart`, `app_closed`), `eliminations`, `max_combo`, `real_time_s` (wall clock, pauses included), `is_new_record` (deaths only); solo: `build` and counts, co-op: `build_player1`, `build_player2`. Alpha 11: `act`, `act2_time_s`, `fps_avg`, `fps_min` (whole run), `repair_caches_spawned`, `repair_caches_opened`, `repair_hull_restored`, and per ship (`_p1`, `_p2`) `kills`, `hits`, `hull`, `beam_share` (share of run time firing the beam), `death_s`; co-op `solo_survival_s` (time between the two deaths) | Survival distribution, abandon reasons, final builds |
| `$exception` | automatic (SDK) | stack | Crashes and script errors per platform |

The SDK's automatic lifecycle events (application opened, backgrounded) cover sessions; no custom `session_started` event.

## Abandon detection

- Menu exit, restart and desktop window close send `run_ended` with their `reason`. The `Telemetry` autoload is listed before `PostHog`, so it hears `NOTIFICATION_WM_CLOSE_REQUEST` first and its `run_ended` joins the SDK's quit flush. The desktop Exit button emits `Events.quit_requested`; `Telemetry` ends the run, then calls `PostHog.quit()` (flush, up to 3 s) or `get_tree().quit()` when telemetry is off.
- Closing a web tab gives no reliable callback. The run's last `run_heartbeat` (with persisted queue sent on the next visit) shows when it stopped. In PostHog: runs with `run_started` but no `run_ended`.

## Privacy

- Anonymous random id stored by the SDK under `user://` (IndexedDB on web). No name, no hardware id, no IP-based person profiles (`person_profiles = NEVER`).
- Always on in release builds, with **no in-game toggle** (maintainer decision, 2026-12-03).
- Telemetry sends nothing from editor runs and debug exports (`OS.is_debug_build()`), so test sessions do not pollute data; they only print events.
- The itch.io page and the release notes state what is collected.
- Host: PostHog **EU** cloud.

## Dashboards (PostHog)

1. **Progression funnel:** `run_started` → wave 3 → wave 6 → `boss_started` → `boss_defeated`, split by `mode` and `game_version`.
2. **Deaths:** `player_died` count by `wave`, `encounter_id` and `hit_by`.
3. **Upgrades:** pick rate (`upgrade_picked` / `upgrade_offered`) per upgrade id; median `run_time_s` at `run_ended` per upgrade held.
4. **Survival:** `run_time_s` distribution at `run_ended`, per version (to compare balance patches).
5. **Abandons:** `run_ended` by `reason`, plus runs without `run_ended`.
6. **Health:** `$exception` by platform and version.

## Delivery steps

Do one step, verify it, then stop for review, as with the gameplay roadmap.

| Step | Scope | Verification |
|---|---|---|
| T1 | Install the SDK, project key, EU host; the SDK's `Application Opened` lifecycle event is the test event | Event visible in PostHog from a desktop run, Windows export, Linux export and an itch.io web build (private page), including offline then online |
| T2 | `Telemetry` autoload: context properties, `run_started`, `encounter_started`, `run_heartbeat`, `run_ended` with all reasons, debug console line | Each reason produced once by hand; console lines readable |
| T3 | Progression events: `upgrade_offered`, `upgrade_picked`, `salvage_recovered`, readable build string | Solo and co-op selection produce one event per player with correct `rejected` lists |
| T4 | Combat events: add `Events.player_damaged(player_id, source, energy_left, contact)` emitted from `player_vitals.gd`, then `player_hit`, `player_died`, boss events | Deaths by asteroid, regular shot, hunter contact and boss beam show the right `hit_by` |
| T5 | itch.io notice text (debug/editor and missing-key disable already done in T1/T2) | Notice drafted below; published with the next release |
| T6 | Build the six dashboards; first playtest export | Dashboards show the playtest runs |

## T1 progress — 2026-12-03

- posthog-godot **0.1.4** installed in `addons/posthog/` (release ZIP, SHA-256 matched `SHA256SUMS`). Autoloads `PostHog` and `Telemetry` (order changed in T2); the editor plugin is not enabled and `posthog/config` is unused, so `Telemetry` alone calls `setup()`.
- `data/telemetry/telemetry_config.tres`: EU host, `person_profiles = NEVER`, feature flags off, no exception capture in the editor.
- Key file `data/telemetry/posthog_key.cfg` is git-ignored and listed in every export preset's `include_filter` (Godot skips non-resource files otherwise). Without it, or when `api_key` is empty or does not start with `phc_`, `Telemetry` logs `disabled`, never calls `setup()`, and nothing is sent or queued (verified headless for missing file, empty key and wrong prefix). Setup is documented in the README.
- Headless Windows run (Godot 4.7.2 console, `-s` smoke script): `setup()` succeeds, `Application Installed`, `Application Opened` and `telemetry_smoke_test` flush with HTTP 2xx.
- Web release export (Godot 4.7.2, single-threaded) served from `localhost` in Chromium: the key and SDK are packed, the SDK persists its state in IndexedDB (`/userfs/.../posthog`), and the 30-second flush posts to `https://eu.i.posthog.com/batch/` with HTTP 200 (cross-origin fetch allowed). The pane must be visible: a hidden browser tab pauses the game loop and delays sending.
- HTTP 200 from `/batch/` proves nothing: PostHog answers `{"status":"Ok"}` even for an invalid key or the wrong region. The first key belonged to a US Cloud project and its events never showed up; it was replaced by an EU Cloud project key. The re-exported web build's events were then confirmed in the EU project's Activity view. Always confirm arrival in PostHog itself.
- The same web build uploaded to itch.io sends events that the maintainer confirmed in PostHog.
- Remaining T1 checks: Windows export, Linux export, other browsers, offline then online.
- Editor and debug runs no longer send events (done early from T5, see T2 progress).

## T2 progress — 2026-12-03

- `core/telemetry.gd` sends `run_started`, `encounter_started`, `run_heartbeat` (pausable 60 s timer) and `run_ended` with the shared context, and prints each event as one readable line in debug builds, with or without a key.
- New `Events.quit_requested`; the menu's desktop Exit button emits it instead of quitting directly.
- Autoload order is now `Telemetry` before `PostHog`; `Telemetry` defers `setup()` by one call so `PostHog` is in the tree.
- Headless keyless run: every event and each `run_ended` reason (`death`, `quit_to_menu`, `restart`, `app_closed` from window close and from `quit_requested`) prints correctly; a 61 s wait produced one heartbeat with updated context.
- Headless run with the key: `quit_requested` after a run leaves no pending event files under `user://posthog`, so the final `run_ended` is sent before the app closes.
- Debug gate pulled forward from T5 at the maintainer's request: `Telemetry` never calls `setup()` when `OS.is_debug_build()` (editor runs, debug exports, headless `-s` scripts) and only prints events. Verified headless (`disabled: debug build`) and with a release web export, which still posts to PostHog EU.
- Not yet checked in a real played run: in-game values (`run_time_s`, `wave`, `level`, `score`, `is_new_record`) and the restart flow that reloads the main scene.

## T3 and T4 progress — 2026-12-03

- `Telemetry` keeps one build per player from `build_changed`: a readable `build` string (`damage:1, satellites:2`, acquisition order) plus `build_offensive_count` and `build_utility_count`. `upgrade_picked`, `player_died` and solo `run_ended` carry them.
- `upgrade_offered` and `upgrade_picked` come from the existing selection signals. The picked id is read from `upgrade_choice_requested`, which `Telemetry` hears before the progression controller confirms it.
- New `Events.salvage_recovered(player_id)` from the progression controller when a hand is empty.
- New `Events.player_damaged(player_id, source, energy_left, contact)` from `PlayerVitals.hit()` after hull damage. Shield or pulse absorbs send nothing. `source` is the damaging scene's file name (`tie_shot`, `asteroid`, `bomber`) through `PlayerVitals.source_of()`, or `dread_ark_beam` for the boss beam. `player_died` is sent on the hit that leaves `energy_left = 0`.
- Boss events: `boss_started`, `boss_phase_changed` (only when the phase goes up), `boss_defeated`, with `boss_time_s` counted in run time.
- Events outside a run are dropped, so every event has a `run_id`.
- Verified headless: every T3/T4 event with signal-level data, solo and co-op `run_ended` builds, and a real solo run from the main scene where forced hits on the ship produce three `player_hit`, one `player_died` (`hit_by=tie_shot`) and `run_ended reason=death`.
- Not yet checked: natural deaths by asteroid, hunter contact and boss beam in a played run, and a real co-op selection.

## T6 progress — 2026-12-03

PostHog EU dashboard **Lost Warden - balance** (project 380585, dashboard 1177539) holds one insight per question, last 30 days:

| Insight | Query |
|---|---|
| Progression - how far runs go | Funnel `run_started` → `encounter_started` (number ≥ 3) → (≥ 6) → `boss_started` → `boss_defeated`, by `mode` |
| Deaths - what killed the ship | `player_died` count by `hit_by` |
| Deaths - by wave | `player_died` count by `wave` |
| Deaths - by encounter | `player_died` count by `encounter_id` |
| Upgrades - most picked | `upgrade_picked` count by `picked` |
| Survival - median run time by version | median `run_time_s` of `run_ended`, by `$app_version` |
| Survival - run time distribution (seconds) | `run_ended` count by `run_time_s`, 10 histogram bins |
| Abandons - how runs end | `run_ended` count by `reason` (pie) |
| Abandons - runs without an end (closed tab) | SQL: runs per day whose `run_id` has a `run_started` but no `run_ended` (runs still in progress count too) |
| Activity - runs and players per day | `run_started` count and unique users |
| Health - script errors by platform | `$exception` count by `$os` |
| Platforms - runs by OS | `run_started` count by `$os` (pie) |
| Runs launched (last 30 days) | `run_started` total (number) |
| Enemies killed per day | sum of `eliminations` on `run_ended` (bars); runs closed without `run_ended` are missing |
| Enemies killed - average per run | average `eliminations` on `run_ended` (number) |

- Built from the T2 web build's data: progression, abandons, activity and health already show runs. Death and upgrade insights stay empty until a release build with T3/T4 is played.
- Pick rate (picked / offered per upgrade) is not an insight yet: `offers` is one comma-separated string, so it needs a SQL insight once real data exists.
- First health signal: the itch.io web build reported `ParticlesShaderGLES3: Vertex shader compilation failed` (critical, 3 occurrences) and one `Method/function failed`.

## Web preview — 2027-01-01

The web preview of `master` sends events to the same project, marked `distribution = preview`.

- **Lost Warden - balance** (dashboard 1177539) excludes them, so it only shows release players.
- **Lost Warden - Preview web** (dashboard 1269291) shows only them.
- SQL insights follow a dashboard's filters only when their query contains `{filters}`.

## itch.io notice (T5)

Paste on the itch.io page and in release notes:

> **Anonymous play statistics.** Release builds of Lost Warden send anonymous gameplay events to PostHog (EU servers) to help balance the game: run length, wave reached, upgrades offered and picked, what hit your ship, boss progress and how runs end. Events use a random id stored in your browser or game folder. No name, account, email or hardware id is collected, and no personal profile is built. Nothing is sent from development builds.

## Maintainer decisions — 2026-12-03

1. Host: PostHog EU cloud.
2. Consent: always on by default, no in-game toggle.
3. The SDK addon is committed; the project API key is never committed.
4. Co-op: one `player_died` per ship, one `run_ended` per run.
