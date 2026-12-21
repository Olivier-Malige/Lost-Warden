# Sound effects rework plan

Every sound effect is remade in FL Studio: about 75 short files in 5 batches, on the `feat/audio-rework` branch, tracked in [issue #8](https://github.com/Olivier-Malige/Lost-Warden/issues/8).

The rule that saves the most time: **mixing happens in FL Studio, not in Godot.** The web build is exported without threads, so Godot plays audio as browser samples and skips bus effects (compressor, limiter). See the [Godot audio bus docs](https://docs.godotengine.org/en/4.8/tutorials/audio/audio_buses.html). Godot only handles volume, pitch and voice limits, which work on every platform.

## Why

An audit against the Mothershmupper article "The sound of a shmup: rhythm, identity and audio clarity" found:

- Only two buses (`Music`, `Sounds`) and no voice limit: every enemy owns its hit and explosion players, so dense phase 7 scenes turn into noise. File loudness ranges from -14 dB to -28 dB mean.
- One gameplay track loops for the whole run, boss included. The upgrade selection music hooks (`sting_stream`, `loop_stream`, `return_stream`) are empty.
- The player shot restarts one player on every shot and gets cut off.
- Four hit sounds for the whole game, with no critical, elite or absorbed variant.
- The 7 phase 4 enemies reuse Interceptor or Drone sounds; elites share their tier's sound; the Dread Ark reuses Mother Ship sounds.
- Orange telegraphs are visual only; the boss warning reuses `menu_start.wav`.
- The XP orb has two pitches and no rising chime; there is no level-up sound.
- Silent: micro-missiles, escort drone, satellites, ricochets, energy chain, retaliation pulse, guard blades, shield break and return.
- Options only offer music and sound mute toggles.

## Work order

Each batch is produced in FL Studio, wired in Godot, then validated in a playtest before the next one starts.

1. **Batch 0, foundation (code only).** A `Sfx` autoload plays every sound: per-family voice limits, minimum delay between two plays of the same sound, random pitch. Enemies and weapons go through it instead of owning players. Music and sound volume sliders. Current sounds stay until replaced.
2. **Batch 1, player and impacts.** Heard 90% of the time, so it sets the style and the reference level for everything else.
3. **Batch 2, enemies.** Deaths by size, phase 4 enemy signatures, enemy shots.
4. **Batch 3, telegraphs and boss.** Charges synced to the orange telegraphs, Dread Ark sounds.
5. **Batch 4, rewards and UI.** XP, level-up, power-ups, menus.
6. **Batch 5, music (later).** Boss track and act 2 intensity, once sound effects are done.

## FL Studio to Godot pipeline

1. **Template project.** One mixer track per family (Player, Impacts, Explosions, Enemy shots, Telegraphs, Rewards, UI), each with EQ and a light compressor. Master: Fruity Limiter with a -1 dB ceiling, summed to mono.
2. **One pattern per sound.** The pattern name is the final file name, for example `enemy_death_small`. Variations are neighbouring patterns: `_01`, `_02`, `_03`.
3. **Reference music track.** Retro-Futurist Drive loops in the project, muted on export: every sound is tuned over it, as in game.
4. **Export.** WAV, 44.1 kHz, 16-bit, mono, one file per pattern, tail cut as soon as the sound drops under the noise floor. Drop files into the matching `assets/audio/sfx/` folder.
5. **Check.** Each incoming file is measured (loudness and length) and flagged if it breaks the norms.

### Export norms

Starting points, adjusted after batch 1. The gap between families creates the hierarchy: the more frequent a sound, the quieter it is.

| Family | Max length | Target loudness | Variations | Frequency in game |
| --- | --- | --- | --- | --- |
| Player shot | 0.12 s | -24 LUFS | 1 (pitch varied in Godot) | Very high |
| Impacts | 0.15 s | -22 LUFS | 3 | Very high |
| Secondary weapons | 0.3 s | -24 LUFS | 2 | High |
| Enemy shots | 0.25 s | -24 LUFS | 2 | High |
| Small explosions | 0.4 s | -20 LUFS | 3 | High |
| Medium and heavy explosions | 1 s | -18 LUFS | 2 | Medium |
| Rewards | 0.3 s | -22 LUFS | 1 | Medium |
| Telegraphs | animation length | -18 LUFS | 1 | Low |
| Boss, warnings, level-up | 3 s | -16 LUFS | 1 | Rare |
| Music | loop | -16 LUFS | | Continuous |

Measure with Youlean Loudness Meter (free) or FL's master meter.

## Sounds to produce

75 files, 31 of them high priority. Explosions are built in layers (size + signature), so the 14 enemy families do not each need a full sound.

| Batch | Sound | Files | Role | Priority |
| --- | --- | --- | --- | --- |
| 1 | Player shot | 1 | Steady, discreet percussion; player 2 is slightly lower | High |
| 1 | Normal impact | 3 | Confirms a hit without looking | High |
| 1 | Critical, elite and absorbed impacts | 3 | Tells important cases apart | High |
| 1 | Player hit, player death | 2 | Must cut through everything | High |
| 1 | Beam start, loop, stop | 3 | Loop must not click | High |
| 1 | Missiles (launch, impact), drone, satellites, ricochet, chain | 8 | Currently silent weapons, 1 or 2 files each | Medium |
| 1 | Retaliation, guard blades, shield (up, break, return) | 5 | Defensive weapons | Medium |
| 2 | Small, medium, heavy explosions | 7 | Shared base, scaled like the phase 6 explosions | High |
| 2 | Elite low layer | 1 | Played on top of the normal explosion | High |
| 2 | Signature per enemy family | 12 | Short layer (0.1 to 0.2 s) played with its size's explosion | Medium |
| 2 | Small and large asteroids | 3 | Duller and rockier than ships | Medium |
| 2 | Light and heavy enemy shots | 4 | Threat readable by ear | Medium |
| 2 | Repair cache break | 1 | Replaces the asteroid sound | Low |
| 3 | Telegraph charge, short and long | 2 | Wind-up, pause, impact, synced to the orange | High |
| 3 | Boss warning | 1 | Replaces the title menu sound | High |
| 3 | Dread Ark: beam charge and fire, cannons, hit | 5 | Replace the Mother Ship sounds | High |
| 3 | Dread Ark: chained explosions, final blast | 3 | 3 to 4 s agony, Steredenn rhythm | Medium |
| 4 | XP chime | 1 | Pitch rises on chained orbs, handled in Godot | High |
| 4 | Level-up, upgrade choice opening | 2 | Clear reward | High |
| 4 | Offensive, defensive, core power-up; repair | 4 | One sound colour per category | Medium |
| 4 | Menus: move, confirm, start, game over | 4 | Consistent with the rest | Low |

## Optimisations

### Less work in FL Studio

- **Reusable layers.** Each explosion = attack + body + tail. The 3 sizes share attacks, the elite only adds the low layer, and the 12 signatures are 0.1 to 0.2 s ornaments.
- **Variations done by Godot.** Godot varies pitch and volume on each play (about ±5%). Three files per sound is enough, even for the most frequent ones.
- **Custom presets.** One synth preset per family (in Sytrus or 3x Osc) keeps a batch consistent.
- **One batch per session.** Listen in game before producing the next batch: a style issue gets fixed on 10 files, not 75.

### Godot integration

- **`AudioStreamRandomizer`.** Built into Godot: picks a random variation and applies pitch variation. One `.tres` per sound in `data/audio/`.
- **Voice limits.** The `Sfx` autoload keeps, for example, 4 impacts and 3 explosions at once and ignores the same sound replayed within 40 ms. This is what keeps dense scenes readable.
- **Import.** Short WAV files are compressed at import (QOA), so no MP3 or OGG export from FL is needed. Music moves to OGG, which loops without a gap, unlike MP3.
- **Cleanup.** Duplicated audio players in every enemy scene go away, along with old files once replaced.

## Sound design recipes

Starting values, to be tuned by ear over the music. Plugins are bundled with FL Studio (Producer edition or above). ADSR is written A / D / S / R, with A, D and R in milliseconds and S in percent.

### Style direction: between synthwave and 16-bit

Decided on 2026-12-20. Frequent sounds lean 16-bit (dry, short, gritty); rare, big sounds lean synthwave (wide, reverberant, bright). The split also serves the hierarchy: what repeats constantly stays discreet, big moments take space.

| Side | Sounds | FL ingredients |
| --- | --- | --- |
| 16-bit | Player shot, impacts, enemy shots, small explosions, XP, menus | Square and pulse (12 to 25% width), 2-operator Mega Drive style FM in Sytrus, very short envelopes, no reverb. Fruity Squeeze or Fruity Waveshaper: rate brought down near 22 kHz and 12 bits for grit. Fast arpeggios instead of chords. |
| Synthwave | Beam, boss warning, Dread Ark, level-up, upgrade opening, player death, heavy explosions | Detuned saws (3 to 5 voices), chorus, slow filter sweeps, long Fruity Reeverb 2, Fruity Delay 3 synced to the music tempo, slightly softer attacks. |
| Both | Power-ups, secondary weapons, enemy signatures | 16-bit body (square or FM) with a light synthwave layer on top (filtered saw, chorus), no long reverb. |

- **Common thread:** the same Fruity Squeeze grit on the 16-bit bus, and the same reverb on every synthwave sound. That is what makes it all sound like one game.
- **Mono:** detuned synthwave saws lose thickness in mono. Compensate with an oscillator one octave down rather than more unison.
- **Reference:** Retro-Futurist Drive is already synthwave. Synthwave sounds should feel like they come out of that track; 16-bit sounds should feel like they play on top of it.

### Shared principles

#### FL tools

| Tool | Used for | Why |
| --- | --- | --- |
| 3x Osc | Shots, blips, noise, menus | Fast: 3 oscillators (sine, triangle, square, saw, noise); pitch and filter set in the channel's ENV/LFO tab |
| Sytrus | Metallic sounds, bells, critical impacts | FM synthesis: non-integer ratios (1:1.41 or 1:3.5) sound metallic |
| FLEX or Harmless | Pads, beam loop, warning | Rich presets, easy unison |
| Edison | Trim, fade, reverse, click-free loops | Essential for tails and the beam |
| Fruity Love Philter | Filter with drawn envelope | Filter sweeps do half the work |
| Fruity Squeeze or Fruity Waveshaper | Retro grit, saturation | A bit of downsampling suits the pixel style |
| Fruity Blood Overdrive | Aggression for player damage and the boss | Quick, soft distortion |
| Fruity Parametric EQ 2, Fruity Limiter | Frequency placement, -1 dB ceiling | On each family track and on the master |
| Fruity Reeverb 2, Fruity Delay 3 | Rare sounds only | Reverb on frequent sounds muddies the mix |

#### Vital: the main synth on the synthwave side

Vital replaces FLEX, Harmless and Sytrus for every synthwave sound and most hybrid ones. It is faster to tune because everything is visible and modulation is drag and drop. 3x Osc stays simpler for small 16-bit blips.

| Where | Vital setting |
| --- | --- |
| Beam, boss warning, Dread Ark, level-up, upgrade opening | Saw oscillator (Basic Shapes wavetable), Unison 3 to 5 voices, Detune 10 to 20 |
| Every pitch envelope ("pew", drops, rises) | Drag ENV 2 onto the oscillator's Transpose and set the amount in semitones. Shape the decay with the envelope's curve handle. |
| Telegraph rises and boss charges | LFO in Envelope mode (one pass), synced to the target length. Mod Remap to speed up the end of the rise. |
| Energy chain, crackles | Random LFO (sample and hold) on Transpose and filter |
| Metallic sounds (critical impacts, Bastion, Sniper) | Oscillator FM or RM warp mode with a non-integer ratio |
| Noise (impacts, explosions, whooshes) | Vital's Sample source with white or pink noise, plus filter and envelope |
| Effects | Vital's own Distortion, Chorus, Delay and Reverb instead of FL plugins, so a preset holds the whole sound |

- **Mono is mandatory:** set unison Stereo Spread to 0 on every patch, or a sound that feels wide in FL thins out once summed to mono in game.
- **Custom presets:** save one Vital preset per family (Player, Impacts, Synthwave, Telegraphs) to keep each batch consistent.

#### Build in 3 layers

Almost every action sound uses the same recipe: an **attack** (0 to 20 ms, a click or noise, gives the punch), a **body** (50 to 300 ms, tonal, gives the identity) and a **tail** (filtered noise or reverb, gives the weight). Save each good layer as a preset: it will serve other sounds.

#### What each setting communicates

- **Falling pitch:** power, impact, loss. The "pew" of a shot is a 12-semitone drop in 30 to 60 ms.
- **Rising pitch:** charge, reward, incoming danger.
- **0 ms attack:** percussive, immediate. A slower attack (20 to 100 ms) softens the sound and pushes it back.
- **Sustain at 0** for any one-shot sound: only attack and decay. Sustain is kept only for loops (beam).
- **Unison:** thickens, but the game is mono. Beyond 2 or 3 voices and 10 to 15 cents of detune, unison partly cancels in mono. Always check with the master in mono.
- **Waveform:** sine = soft and pure, triangle = soft but present, square = retro and hollow, saw = bright and aggressive, noise = whoosh, explosion, impact.

#### One frequency slot per family

This is the key to the hierarchy: two sounds playing together must not share the same band.

| Family | Main band | Low cut (EQ) |
| --- | --- | --- |
| Explosions, boss | 40 to 500 Hz | none |
| Enemy shots | 400 Hz to 2 kHz | 200 Hz |
| Player shot | 1 to 4 kHz | 300 Hz |
| Impacts | 2 to 6 kHz | 400 Hz |
| Rewards, menus | 1 to 8 kHz | 300 Hz |

#### Other rules

- **Music key: E-flat minor** (Eb, F, Gb, Ab, Bb, Cb, Db). Tonal sounds must stay in this key. Reference notes, in FL naming (one octave above scientific pitch): player shot D#6 (about 622 Hz), player 2 C#6, enemy shots A#4 to F#5, XP chime D#7 (about 1.2 kHz), level-up as a Gb major arpeggio (the relative major), power-ups rising Eb, Gb, Bb, Eb, damage falling Bb, Gb, Eb. Godot's random pitch stays within ±3% on tonal sounds, as ±5% nears a semitone and clashes with the music.
- **No silence at the start of a file.** Even 10 ms of delay is felt on a shot. Trim to the start of the waveform in Edison.

### Batch 1 — Player, impacts, weapons

#### Player shot (`player_shot`, 80 to 120 ms)

The most heard sound in the game: it must be crisp but as untiring as possible.

- **Instrument:** 3x Osc. Osc 1 square, Osc 2 saw at -12 semitones and 40% volume, Osc 3 white noise at 15%.
- **Unison:** none, or 2 voices at 8 cents max.
- **Volume ADSR:** 0 / 70 / 0% / 20.
- **Pitch:** envelope from +12 to 0 semitones in 40 ms. This is the "pew".
- **Filter:** low-pass falling from 8 kHz to 2 kHz in 60 ms, low resonance. Low cut at 300 Hz.
- **Effects:** light Fruity Squeeze for grit. No reverb.
- **Player 2:** same sound transposed -2 semitones, or Osc 1 as saw: each player recognises their ship without thinking.
- **Pitfall:** if the sound is longer than the interval between two shots, they step on each other. Keep it shorter than the maximum fire rate.

#### Normal impact (`impact_01` to `_03`, 60 to 100 ms)

- **Layers:** white noise (attack) + small triangle "ping" around 1.2 kHz (body).
- **ADSR:** noise 0 / 30 / 0% / 10; ping 0 / 80 / 0% / 20.
- **Ping pitch:** 5-semitone drop in 30 ms.
- **Filter:** band-pass on the noise around 3 kHz.
- **Variations:** move the band-pass (2.5 / 3 / 3.5 kHz) and the ping note. Godot does the rest.

#### Critical impact (`impact_critical`, 120 ms)

- Normal impact + metallic Sytrus "tink": operator ratio 1:3.5, modulation index falling in 80 ms.
- 2 dB louder than the normal impact, higher note. The player must hear it as a bonus.

#### Elite impact (`impact_elite`, 120 ms)

- Normal impact + armoured "clonk": 120 Hz sine falling to 70 Hz in 60 ms, plus a bit of Fruity Waveshaper.
- Message: "this is tough, keep hitting".

#### Absorbed shot (`impact_absorbed`, 100 ms)

- No attack: noise low-passed around 1.5 kHz (muffled) + high sine with fast vibrato (LFO at 20 Hz).
- Message: "no damage". Must sound duller than every other impact.

#### Player hit (`player_hit`, 250 ms)

Must cut through everything: it is the most important information in the game.

- **Layers:** low square between 200 and 400 Hz (body) + crunchy noise (attack) + short square alarm beep around 1.5 kHz.
- **ADSR:** 0 / 200 / 0% / 50.
- **Pitch:** one-octave drop in 150 ms.
- **Effects:** strong Fruity Blood Overdrive. No other sound in the game uses this timbre.

#### Player death (`player_death`, 1.2 s)

- Rare sound: reverb is fine.
- **Layers:** noise with a low-pass falling from 6 kHz to 200 Hz over 1 s + sub sine from 60 to 30 Hz + the heavy explosion layer from batch 2.
- **Trick:** a 200 ms reversed reverb (Edison: reverse, reverb, reverse) right before the impact creates a suction effect.

#### Beam (`beam_start`, `beam_loop`, `beam_stop`)

- **Loop:** FLEX or 3x Osc. Saw + square, 3 unison voices at 12 cents. Sustain 100%. LFO on the filter at 4 Hz for the hum, band 150 Hz to 3 kHz.
- **Click-free loop:** render a length that is an exact multiple of the LFO period (2 s with a 4 Hz LFO), then crossfade the seam in Edison.
- **Start (150 ms):** pitch from 0 to +12 semitones, opening filter, noise whoosh.
- **Stop (200 ms):** pitch falls and filter closes.
- **Feel:** the beam slows the ship, so it must sound heavy, but stay above 150 Hz to leave the lows to explosions.

#### Secondary weapons

| Sound | Recipe | Length |
| --- | --- | --- |
| Missile launch | Noise with a low cut rising from 500 Hz to 6 kHz (whoosh) + small click | 200 ms |
| Missile impact | Mini explosion: noise low-passed at 2 kHz, ADSR 0 / 150 / 0% / 30 | 150 ms |
| Escort drone shot | Tiny laser: sine dropping from +24 semitones in 30 ms, higher and quieter than the player shot | 50 ms |
| Satellites | Sytrus "clink", ratio 1:1.41, 100 ms decay | 100 ms |
| Ricochet | Sine with a downward pitch glide over 200 ms + Fruity Delay 3, 1 repeat at 40 ms | 200 ms |
| Energy chain | Saw + noise, random (sample and hold) LFO at 30 Hz on pitch and filter, Fruity Squeeze | 150 ms |
| Retaliation | Sine from 80 to 40 Hz + low noise, "whoomp" | 400 ms |
| Guard blades | Band-pass noise swept from 2 to 8 kHz ("shing") + Sytrus FM ring | 150 ms |
| Shield up | Rising triangle chord with chorus | 400 ms |
| Shield break | Noise + FM with many non-integer partials falling (glass) | 500 ms |
| Shield return | Shield up reversed, more shimmer | 400 ms |

### Batch 2 — Enemies

#### Layered explosions

Godot plays together: the size's explosion + the elite layer when needed + the family signature. A shared attack layer serves all 3 sizes: white noise + small square kick, 8 ms.

| Size | Body | Low end | Filter and effects | Length |
| --- | --- | --- | --- | --- |
| Small (`death_small_01` to `_03`) | Noise, ADSR 0 / 250 / 0% / 50 | Sine from 150 to 60 Hz in 100 ms | Low-pass from 4 kHz to 500 Hz over 250 ms, low cut at 80 Hz, light Fruity Squeeze | 300 to 400 ms |
| Medium (`death_medium_01`, `_02`) | Noise, ADSR 0 / 500 / 0% / 100 | Sine from 100 to 40 Hz in 200 ms | Low-pass from 3 kHz to 300 Hz, light Fruity Blood Overdrive | 600 ms |
| Heavy (`death_heavy_01`, `_02`) | Noise + crackles (Fruity Granulizer on noise, or random LFO on volume) | 50 Hz sub held 300 ms | Low-pass from 3 kHz to 200 Hz over 800 ms, small reverb | 1 s |

- **Elite layer (`death_elite_layer`):** sine from 55 to 35 Hz over 400 ms, slight saturation. This is why the small explosion cuts below 80 Hz: the elite layer owns the sub.
- **Variations:** change the low-pass start and the low-end note between `_01`, `_02` and `_03`.

#### Family signatures (0.1 to 0.2 s each)

A small tonal layer that says who just died. Each has its own waveform and gesture, echoing the enemy's behaviour.

| Enemy | Signature | Recipe |
| --- | --- | --- |
| Razor Wing | Chirp | Square, 2 rising notes (third), 0 / 60 / 0% / 20 each |
| Razor Fighter | Falling blip | Saw, 7-semitone drop in 80 ms |
| Talon Interceptor | Metallic ping | Sytrus, ratio 1:2.76, 150 ms decay |
| Siege Turret | Mechanical clack | Noise band-passed at 800 Hz + click, 2 pulses 40 ms apart |
| Grave Carrier | Low horn | Saw, 3 unison voices at 10 cents, drops a fifth over 200 ms |
| Carrier turret | Small clack | Like Siege Turret, one octave higher, single pulse |
| Dive Hunter | Rising whistle | Sine, one-octave upward glide in 150 ms (it dives) |
| Bomber | Low "bloop" | Sine from 200 to 80 Hz in 120 ms |
| Sniper | Glass "ting" | Sine at 3 kHz + partial at 2.76×, 200 ms decay, short reverb |
| Rear Stalker | Reversed blip | Any short blip, reversed in Edison (it comes from behind) |
| Bastion | Armoured gong | Sytrus, ratio 1:2.76, long 200 ms decay, a bit of Waveshaper |
| Assault Commander | Two-note order | Square, 2 falling notes (fourth), like a command signal |

#### Asteroids (`asteroid_small`, `asteroid_large_01`, `_02`)

- Must sound **rocky**, with no pitch at all: this sets them apart from ships.
- Pink or brown noise, low-pass at 1.5 kHz, crumbled with Fruity Granulizer (short random grains).
- Small: 300 ms. Large: 600 ms, with a sine "thud" from 80 to 50 Hz underneath.

#### Enemy shots (`enemy_shot_light_01`, `_02`, `enemy_shot_heavy_01`, `_02`)

- Must differ from the player shot in timbre and pitch: the player is bright and high, enemies are lower and "wetter".
- **Light:** saw between 400 and 900 Hz, low-pass with a small "wah" (filter envelope from 300 Hz to 2 kHz and back in 100 ms), ADSR 0 / 120 / 0% / 30.
- **Heavy:** FM growl (Sytrus, high index falling) or low square dropping a fifth, 250 ms.
- Quieter than the player shot: Godot plays at most 3 at once.

#### Repair cache (`repair_cache_break`, 300 ms)

- Light wood or metal breaking: noise band-passed at 1.2 kHz with 3 or 4 small random clicks + a very short reward chime at the end, to announce that something dropped.

### Batch 3 — Telegraphs and boss

#### Telegraph charges (`telegraph_short`, `telegraph_long`)

In code, telegraphs last 0.28 to 0.7 s (turrets, Carrier) and 0.85 to 1.2 s (Dive Hunter dive, Bomber bomb). Two files are enough: Godot adjusts pitch so the end of the sound lands on the shot.

- **Render lengths:** 0.4 s for the short one, 1 s for the long one.
- **Structure, as in the article:** a rise (wind-up), then 60 to 100 ms of silence right before the shot (the pause). The impact is the shot sound itself.
- **Instrument:** saw or square, 2 unison voices at 10 cents, in the 1 to 2 kHz band so it sits above explosions.
- **Pitch:** automation clip from 0 to +12 semitones over the whole rise.
- **Volume:** tremolo (LFO on volume) accelerating from 6 to 20 Hz: the player feels it coming.
- **Filter:** low-pass opening from 800 Hz to 5 kHz during the rise.
- **Consistency:** every orange telegraph shares this sound, as they share the colour. The player learns its meaning once.

#### Boss warning (`boss_warning`, 2.5 s)

- Square siren alternating two notes (for example 880 and 660 Hz) at 4 Hz, 3 cycles, then a low brass hit (saw, 5 unison voices, minor chord) that holds.
- Fruity Reeverb 2 with 1.5 s decay: a rare sound can take space.
- The music can duck during the warning: handled in Godot.

#### Dread Ark

| Sound | Recipe | Length |
| --- | --- | --- |
| Beam charge (`boss_beam_charge`) | Noise riser + 5-voice unison saw, rising low cut, pitch up one octave, reversed reverb at the end for suction. In code the charge lasts 0.96 s | 1 s |
| Beam fire (`boss_beam_loop`) | Loop: low saw (around 65 Hz) with 7 unison voices + Fruity Blood Overdrive + 6 Hz LFO on the filter. Same click-free loop method as the player beam, one octave lower | 2 s loop |
| Cannons (`boss_cannon`) | Like a kick: sine from 120 to 50 Hz in 80 ms + short noise + metallic click | 300 ms |
| Hit (`boss_hit`) | "Clang" lower than the elite impact: Sytrus, ratio 1:2.76, 150 ms decay, low cut at 150 Hz to leave room for explosions | 150 ms |
| Chained explosions (`boss_chain_01` to `_03`) | Batch 2 medium explosions with more reverb and a different pitch each, played in bursts | 600 ms |
| Final blast (`boss_final_blast`) | 1) 100 ms of near silence, 2) flash: very short high white noise, 3) 40 Hz sine sub held 1.5 s, 4) debris crackles, 5) long reverb (3 s). Target rhythm: the Steredenn trailer | 3 s |

### Batch 4 — Rewards and UI

All these sounds are tonal: they must be in the key of the music (see shared principles).

#### XP chime (`xp_chime`, 150 ms)

- **Instrument:** soft Sytrus bell (ratio 1:2, low index falling in 100 ms), or 3x Osc with triangle + sine an octave up.
- **ADSR:** 0 / 150 / 0% / 50.
- **Note:** D#7 in FL (about 1.2 kHz), the music's tonic.
- **One file:** Godot raises the pitch on each chained orb, along the E-flat minor pentatonic (0, 3, 5, 7, 10, 12 semitones) to stay musical, then resets after a short pause.
- **Pitfall:** no reverb, or a shower of orbs turns to mush.

#### Level-up (`level_up`, 1 s)

- Rising major arpeggio (tonic, third, fifth, octave), square + triangle, one note about every 70 ms.
- The last note holds, with light vibrato and Fruity Delay 3 (2 repeats).
- A small rising filtered noise underneath for sparkle.

#### Upgrade choice opening (`upgrade_open`, 1.5 s)

- Swelling chord (300 ms attack), opening filter, high sparkle on top. The game pauses at this moment, so the sound can take space.
- The selection music (sting, loop, return) belongs to batch 5.

#### Power-ups (`powerup_offense`, `powerup_defense`, `powerup_core`, `repair`)

One colour per category, so the player knows what they picked without reading.

| Category | Sound colour | Recipe | Length |
| --- | --- | --- | --- |
| Offensive | Bright, aggressive | Saw, rising fifth, fast-opening filter | 400 ms |
| Defensive | Warm, round | Triangle with chorus, soft major chord, 30 ms attack | 500 ms |
| Core | Neutral | Square, 2 rising notes (third) | 300 ms |
| Repair | Healing | Sine with 8 Hz tremolo, 3 soft rising notes | 600 ms |

#### Menus

| Sound | Recipe | Length |
| --- | --- | --- |
| Move (`menu_move`) | Very short high square blip, ADSR 0 / 30 / 0% / 10 | 40 ms |
| Confirm (`menu_confirm`) | 2 rising notes, square + triangle | 120 ms |
| Start (`menu_start`) | Rising noise whoosh + major chord | 1 s |
| Game over (`game_over`) | Slow falling minor arpeggio, closing filter | 1.5 s |

## Open questions

- Roadmap placement: before the act 2 boss, or in parallel? Batch 0 is quick and can go first either way.
- Music: keep Retro-Futurist Drive as the main theme, or replace it too?
- Does audio need a web performance budget, like the 4 ms of phase 6?
