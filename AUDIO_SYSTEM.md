# Audio System

Thunder Clapping synthesizes every sound at build time and plays it through a
fixed, bounded mixer graph. This document describes the routing, the generation
pipeline, the player pools, what was measured, and how to listen for problems.

## 1. Architecture at a glance

```
                 ┌──────────── Master (compressor → hard limiter) ────────────┐
                 │                                                            │
   Music ────────┤  crossfaded A/B voices                                     │
   Ambience ─────┤  crossfaded A/B voices + 6 positional 2D loops              │
   SFX ──────────┤  world/economy one-shots (pool of 10)                       │
   Combat ───────┤  hits, swings, dodges, boss cues (same pool, category bus)  │
   Footsteps ────┤  surface footsteps (dedicated pool of 4)                    │
   Weather ──────┤  thunder and weather cues                                   │
   UI ───────────┤  interface clicks (dedicated pool of 4)                     │
   Cinematics ───┤  cutscene cues (heartbeat, sparks, story hits)              │
                 └────────────────────────────────────────────────────────────┘
```

`src/core/audio.gd` is an autoload (`Audio`). It creates the buses idempotently
in `_ready`, so scene reloads cannot duplicate them, and every category bus
sends to Master.

## 2. Bus routing, trims and defaults

| Bus | Static trim | Default level | Runtime owner |
| --- | --- | --- | --- |
| Master | 0 dB | 100% | final compressor + limiter |
| Music | −4 dB | 35% | two crossfading players |
| Ambience | −9 dB | 70% (Environment) | two crossfading players + positional pool |
| SFX | −3 dB | 50% | general one-shot pool |
| Combat | −6.5 dB | 80% | same pool, `p.bus` switched per shot |
| Footsteps | −9 dB | 60% | dedicated 4-voice pool |
| Weather | −9 dB | 80% | thunder and weather cues |
| UI | −6 dB | 80% | dedicated 4-voice pool |
| Cinematics | −3 dB | 90% | cutscene cues |

Every non-master bus is trimmed below unity, so a typical stack of music,
ambience and a few hits arrives at Master with headroom instead of at 0 dBFS.
Master then runs a compressor (bypassed unless Night mode is on) and an
`AudioEffectHardLimiter` with a −1 dBFS ceiling and no pre-gain.

Category routing is name-based in `bus_for_sound()`:

- `ui_*` → UI
- `footstep_*` → Footsteps
- `cine_*` → Cinematics
- combat names (`hit_flesh`, `whiff`, `dodge`, `boss_*`, `spark`, …) → Combat
- weather names (`thunder`, `rain`, `wind`, …) → Weather
- everything else → SFX

Call sites can also pass an explicit bus (the cutscene player uses this for
heartbeat and story hits).

## 3. Asset generation

Both generators run at **44.1 kHz, 16-bit mono**:

- `tools/gen_audio.py` — music, ambience, effects, footsteps.
- `tools/gen_phase7_audio.py` — Phase 7 regional music, swamp/wind/city beds,
  heartbeat, spark and lore stingers.

Key pipeline rules:

- `norm(x, peak)` normalises every buffer below full scale (loudest delivered
  asset peaks at −0.92 dBFS).
- `env()` gives every transient a short attack and a real release, so no sound
  starts or ends on a non-zero sample.
- `loopify(x, fade)` crossfades the tail into the head, drops the tail and then
  applies a 4 ms de-click notch at both splice sides. Loop seams now measure
  0.0000 instead of up to 0.21, without the old 0.6–1.2 s fade dip.
- Surface footsteps (`grass`, `dirt`, `stone`, `wood`, `wet`, `snow`, `sand`,
  three variants each) are filtered noise bursts plus a small resonant body;
  each surface has its own brightness and weight.
- Positional beds: `amb/campfire.wav` (ember rumble, band-limited ticks, no
  insects) and `amb/water.wav` (filtered wash plus bubble chirps).
- The village fire bed uses band-limited ember ticks at 0.03–0.10 amplitude
  over a low rumble; the earlier version used 150 full-band bursts up to 0.2,
  which was the harsh static-like layer.

Every WAV is imported as **uncompressed PCM** (`compress/mode=0` in each
`.import`). Godot's default QOA compression added coding noise to exactly the
noisy beds where it is most audible.

`tools/audio_audit.py --manifest` measures rate, bit depth, channels, peak, RMS,
clipped samples, DC offset, loop-seam step, loop dip and writes
`assets/audio/audio_stats.json`, which the test suite reads. Regenerate with:

```bash
python tools/gen_audio.py && python tools/gen_phase7_audio.py
godot --headless --path . --import
python tools/audio_audit.py --manifest
```

## 4. Music transitions

- Two music players (`MusicA`, `MusicB`) crossfade; the outgoing player is
  stopped only after its fade completes.
- `_kill_tween()` is called before any new transition, so a rapid region change
  cannot leave two tweens fighting over the same player.
- `play_music(track, fade, priority)` refuses to replace a higher-priority
  track. Cutscenes and story beats call it with priority 1–3, then call
  `release_music_priority()` on finish so the scene regains control.
- Re-requesting the track that is already playing is a no-op, so per-frame or
  repeated scene setup cannot restart the song.
- Ambience follows the same two-voice pattern with a 0.9 s fade.
- `music_transition_state()` reports `crossfading` or `steady` for diagnostics.

## 5. Voice management

- 10 SFX voices, 4 UI voices, 4 footstep voices, 6 positional 2D voices.
- One sound may have at most 3 live copies and one request per 35 ms
  (`SFX_MIN_GAP_MS`); footsteps have a 90 ms guard in addition to movement
  timing.
- If every voice in the required pool is busy, the new request is **dropped**.
  Nothing is stolen mid-decay, so no click is produced by voice stealing.
- The effect pool switches `p.bus` to the category of the sound before playing;
  a combat hit therefore ducks with Combat while world sounds follow SFX.
- Lineage calls `clear_scene_audio()` when a world, region or dungeon starts:
  one-shot and positional voices from the previous scene are stopped, while
  music and ambience crossfade normally.
- Missing files push one warning and return `null`; playback is skipped safely.

## 6. Positional audio

`AudioStreamPlayer2D` voices are limited to six and live in the `Audio` autoload.
`loop_positional(key, sound, position, max_distance, volume_db)` is idempotent
per key, so re-entering an area retunes the existing emitter instead of
doubling it. Attenuation is 1.2 with a 200–260 px hearing radius by default.

Hooked today:

- Plaza campfire (`campfire`) — 210 px.
- Pond reeds (`water`) — 200 px.

Background music, ambience beds and interface sounds deliberately do **not**
use positional attenuation.

## 7. Cinematics

- Cutscene beats route sounds to the Cinematics bus and music with priority 1.
- `finish()` releases music priority; if the scene was skipped it also calls
  `stop_bus_sounds("Cinematics")`, so the heartbeat cannot ring over gameplay.
- Prologue: rain ambience + storm theme, thunder on the strike, heartbeat during
  the blackout, forest ambience on awakening, village theme at Talukdar's
  introduction.

## 8. Settings, persistence and migration

`Game` stores nine volumes and nine mute flags plus `night_mode` in
`user://settings.cfg`.

| UI label | Key |
| --- | --- |
| Master | `audio/master` + `master_muted` |
| Music | `audio/music` + `music_muted` |
| Effects | `audio/sfx` + `sfx_muted` |
| Environment | `audio/environment` (falls back to legacy `audio/ambience`) |
| Combat | `audio/combat` |
| Footsteps | `audio/footsteps` |
| Weather | `audio/weather` |
| Interface | `audio/ui` |
| Cinematics | `audio/cinematics` |
| Night mode | `audio/night_mode` |

`save_settings` writes both `environment` and the legacy `ambience` mirror, so
older builds can still read the file. Mute is a true bus mute, independent of
the slider value; Mute All uses the master mute so every per-bus choice is
remembered. Reset restores shipped defaults without touching video or saves.

## 9. Diagnostics

- Launch with `--audio-diag`, or press **F10** in a debug build, to show the
  overlay: driver, mix rate, bus count, current music/ambience, transition
  state, active voices, positional count, pool utilisation, per-bus peak and
  level/mute state.
- Preview buttons play one Combat, Weather, Footstep, Ambience, Music and
  Cinematic cue; isolate buttons mute every other category.
- The overlay is only spawned in debug builds or with the flag; a release
  export never creates it.
- `-- --audio-probe` runs a non-interactive windowed probe: village bed, storm,
  combat burst, boss pile-up, farming + UI, positional fire, footsteps,
  sustained stress, and the same boss burst with the limiter bypassed to show
  the raw mix.

## 10. Measurements

Windowed probe at shipped defaults (`wasapi`, 48 kHz mixer, 9 buses):

| Scenario | Peak |
| --- | --- |
| Village bed | −27.06 dBFS |
| Storm + rain + thunder | −10.96 |
| Combat burst | −4.79 |
| Boss pile-up | −3.41 |
| Farming + UI | −3.62 |
| Positional fire | −18.21 |
| Footsteps | −17.47 |
| Sustained stress | −4.56 |
| Boss pile-up, limiter bypassed (raw mix) | −2.24 |

Before the repair the same boss burst produced **+0.72 dBFS** on one bus.
No scenario clips; the limiter is present as a final safeguard, not as the
primary gain control.

## 11. Performance and latency

- No buffer underruns were observed in the windowed probe or stress scenarios;
  the engine default output latency (15 ms) and 48 kHz mix rate were kept rather
  than raising latency.
- Cost is bounded: fixed pools, at most 68 cached streams (~35 MB source WAVs,
  imported PCM), no per-frame player creation, and no audio loading inside
  combat frames beyond the first use of a sound (cached afterwards).

## 12. Known limitations

- **Nobody has listened to the result.** All quality claims here are
  measurements; the final judgement of timbre, the ember bed and limiter
  behaviour needs human ears.
- The soundtrack is still procedural. It is original but not composed
  movement-by-movement; looping beds are 14–27 s long. The catalogue is nine
  music loops (village/menu, explore, storm/prologue, boss, and five regional
  themes: swamp, frost, ember, ruins, city) reused across contexts rather than a
  unique track for every scene.
- Weather and region ambience are one bed at a time (plus positional fire/water),
  not a multi-layer mixer that adds wind + rain + birds dynamically.
- Positional audio is implemented and hooked for the campfire and pond only;
  monsters, NPC chatter and crafting stations still use the global pools.
- No occlusion, reverb zones or 3D panning beyond Godot's 2D attenuation.
- Night mode is a single compressor preset, not a full loudness standard.

## 13. Manual listening checklist

Use headphones or speakers at a comfortable level, start a new run, and check:

1. **Main menu** — village theme fades in once, no restart when returning.
2. **Prologue** — rain and distant thunder are present but not painful; the
   strike is loud without crackling; heartbeat is audible over the storm; the
   skip key leaves no heartbeat or storm tail behind.
3. **Forest** — forest bed loops without a click or dip at the seam; footsteps
   change character on wet ground.
4. **Village** — plaza fire crackles softly when close and fades with distance;
   walking away from the pond removes the water, walking back restores it.
5. **Farming** — hoe, plant, water and harvest sounds are distinct, short and
   never stack into a buzz when held.
6. **Combat** — hits do not spike or clip; rapid light attacks are throttled;
   blocking and dodging are distinguishable; boss phase music takes over and
   exploration music returns after the fight.
7. **Weather** — rain and thunder follow the weather bus; muting Weather leaves
   music, footsteps and combat intact.
8. **Settings** — drag each slider; changes are immediate. Mute each bus in
   turn; muting one leaves the others audible. Enable Night mode and confirm
   loud hits are tamer without obvious pumping.
9. **Persistence** — back out (which saves), quit, relaunch; every slider, mute
   and Night mode value is restored.
10. **Scene transitions** — enter a dungeon and return; no hit or UI blip from
    the previous scene continues playing, and music crossfades instead of
    cutting.
