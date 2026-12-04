# Full Game Audit — Phase 7.2

Date: 4 December 2026
Branch: `phase-7.2/full-game-repair` (from `phase-7.1/audio-overhaul`, `220a7cd`)
Engine: Godot 4.7.2-stable, GL Compatibility, 640 × 360 viewport at 1280 × 720.

## 1. How this audit was carried out

- Read `AGENTS.md`, `README.md`, `ROADMAP.md`, `GAME_DESIGN.md`,
  `DEVELOPMENT_REPORT.md`, `TEST_REPORT.md`, `AUDIO_SYSTEM.md`, `ASSET_LICENSES.md`.
- Verified the repository: branch, HEAD, remote, working tree, save folder, import cache.
- Ran a clean import, the full automated suite, a headless boot and a windowed boot.
- Reproduced the reported opening defect by reading the code path rather than guessing:
  `prologue.gd → world.gd → npc.gd → world_builder.gd → enemy.gd`.
- Drove the opening with real movement input in a new integration test
  (`tests/test_runner.gd::_test_phase72`, stage `phase72`).
- Captured the repaired opening frames with the existing `--shot` harness:
  `docs/screenshots/phase72_awakening.png`, `phase72_escort.png`, `phase72_arrival.png`.
- Measured a windowed frame-time sample with the new `--perf-probe`
  (see `PERFORMANCE_REPORT.md`).

Nothing in this document is a claim of hand-played fun or balance. The honest
list of what was and was not verified is in section 6 and in
`MANUAL_PLAYTEST_CHECKLIST.md`.

## 2. Baseline findings

| Area | Finding |
| --- | --- |
| Branch | `phase-7.1/audio-overhaul` at `220a7cd`, remote equal, `main` untouched. |
| Working tree | Only a pre-existing local `project.godot` modification was present; it was left uncommitted. |
| Tests | 2,244 checks, 0 failures, `RESULT: PASS`. |
| Import | Clean, no parse errors before the repair. |
| Boot | Headless and windowed boots succeeded, no script errors. |
| **Opening** | **Critical defect reproduced by inspection and by test.** See below. |

### The reported opening defect, root cause

1. `src/ui/prologue.gd::_finish()` set `intro_done = true`, `met_farmer = true`
   and the objective "Follow Talukdar west to Ashmara village".
2. `src/world/world.gd::_ready()` only plays `_play_intro()` when
   `intro_done` is false. Because the prologue had just set it true, **the
   forest half of the intro never ran**: no greeting, no hand-off, no escort.
3. Talukdar was a plain `Npc` spawned at tile `(72, 46)`: a static body with a
   talk volume and no movement at all. The objective asked the player to follow
   someone who could not walk.
4. `_spawn_regular_monsters()` placed a goblin at tile `(73, 47)`, 143 px from
   the player's spawn `(69, 45)`. Goblin detection is 185 px, so it aggroed
   within the first seconds — before the player had even seen a line of dialogue.
5. `WorldBuilder` scattered vegetation **before** it marked spawn clearings
   (`_scatter_vegetation()` then `_block_spawn_clearings()`), and the post-hoc
   blocking had no effect on already placed nodes. Framing trees at `(73, 43)`
   and `(70, 49)` could canopy over the awakening spot and Talukdar.
6. Enemies had no notion of dialogue or cutscenes: they kept attacking while
   the player was movement-locked, so any conversation could be interrupted by
   damage the player could not answer.

This is one player-facing symptom with five separate causes. All five are
repaired; the fix is recorded as BUG-7201 to BUG-7205 in `BUG_TRACKER.md`.

## 3. Systems inspected

### Opening and story
- Prologue flow, skip path, story flags, chapter 1–2 hand-off.
- Talukdar spawn, dialogue, escort, village arrival, tool grant, Rafi intro.
- Chapter trigger guards (`_advance_chapter_to`) and one-time rewards.

### World generation and navigation
- Terrain painting, path painting, prop placement, collision footprint
  (`_mark_blocked`), vegetation scattering, canopy reservation, spawn clearings.
- Reachability of the awakening clearing and the escort road using the builder
  grid and the new reserved mask; the village threshold was confirmed by the
  input-driven walk. Market, farm, guild and dungeon anchors were only
  spot-checked through the existing world checks and earlier captures, not by a
  fresh navigation pass.

### Combat and enemies
- Detection, alert, chase, wind-up, attack, retreat, stagger, boss phases.
- New global rule: a monster only hunts a live, controllable player.
- Hostile behaviour returns everywhere once the escort ends.

### Farming, economy, guild, dungeons, campaign
- Re-read the farm plot state machine, resource nodes, market/ledger, guild
  registration and commissions, dungeon generation and exit, chapter gates.
- The 2,244 existing checks already cover these paths; this phase added the
  opening regression coverage instead of duplicating them.

### UI, saves, audio
- Movement-lock ownership audited; a safety net now releases a stray lock.
- Save payload confirmed to include `objective`, `flags` (and therefore
  `tutorial_step`, `escort_started`, `escort_done`) alongside position, farm,
  quests, chapter and inventory.
- Audio architecture preserved untouched (nine buses, limiter, pools).

## 4. Changes made in this phase

| Change | Files |
| --- | --- |
| Real escort guide: route, waiting, checkpoints, facing, recovery, name label, objective marker | `src/world/escort_guide.gd`, `src/world/escort_guide.tscn` |
| Prologue no longer marks the forest intro done | `src/ui/prologue.gd` |
| World opens with Talukdar beside the player, starts the escort, resumes it from saves, restart on death | `src/world/world.gd` |
| Passive opening corridor; monsters cannot hunt a locked player; damage breaks passivity | `src/actors/enemy.gd`, `src/world/world.gd` |
| Monsters relocated out of the awakening clearing; spawn passivity by road proximity | `src/world/world.gd` |
| Reserved-mask world generation: clearings, escort corridor and canopy overhang rejected before scattering | `src/world/world_builder.gd` |
| Tutorial steps driven by real plot, gathering and ledger events | `src/world/farm_plot.gd`, `src/world/resource_node.gd`, `src/world/world.gd` |
| Off-screen guide arrow on the HUD | `src/ui/hud.gd` |
| Movement-lock safety net | `src/world/world.gd` |
| Windowed `--perf-probe`, opening shot modes | `src/world/world.gd` |
| 27 new regression checks, including an input-driven walk to the village | `tests/test_runner.gd` |

## 5. Verification actually performed

- Clean import: pass.
- Full suite: **2,271 checks, 0 failures, `RESULT: PASS`** (`phase72` stage: 27).
- Headless boot (`--quit-after 240`): pass, no script errors.
- Windowed boot (main scene, 240 frames): pass.
- Opening shots captured and visually inspected: Talukdar beside the player at
  the clearing, guiding on the road, and at the village with the tutorial
  objective. Name label and gold objective marker are visible in the first two.
- Input-driven test: the player presses movement actions and follows the guide
  from the awakening clearing into Ashmara; arrival grants the tools once and
  advances to chapter 2.
- Save-resume test: rebuilding the world with `intro_done` and
  `village_reached = false` restores a walking guide near the player.
- Passive-monster test: a passive goblin adjacent to the player neither chases
  nor damages them; damage taken during a dialogue lock is also zero.
- Movement-lock recovery test: a lock with no owner is released after ~2 s.

## 6. Not verified / remaining limits

- No human play session. Balance, pacing and whether the escort feels pleasant
  are not judged here.
- The prologue cinematic was not watched start to finish in this phase; its
  skip path and flag hand-off are covered by code and tests.
- The full new-game loop beyond village arrival (two harvests, raid, guild,
  first commission) is covered by the pre-existing automated checks, not by a
  single uninterrupted input-driven session. See `E2E_TEST_REPORT.md`.
- Camera framing was checked in still captures, not by playing at several
  resolutions.
- UI and visual consistency across every panel and region was not re-audited in
  this phase. Only the settings panel and the three opening frames were looked
  at; the rest of the interface and the five Phase 7 regions were left to their
  existing captures and checks.
- Economy, crafting, guild and dungeon balance was re-read, not re-simulated by
  hand. Their automated coverage is unchanged.
- The village plaza itself is not part of Talukdar's route: he stops at the
  threshold because the plaza is dense with market props. Documented in
  `GAME_DESIGN.md`.
