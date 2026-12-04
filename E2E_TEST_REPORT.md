# End-to-End Test Report — Phase 7.2

Command:

```bash
./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_runner.tscn
```

Latest result: **2,271 checks, 0 failures, `RESULT: PASS`**.
Stage `phase72`: 27 checks.

## What is genuinely input-driven

`_test_phase72()` instantiates the real `world.tscn`, plays the real forest
intro and then holds `move_left` / `move_right` / `move_up` / `move_down` while
the real `Player._physics_process` runs. No position is assigned during the walk.

Covered by that run:

1. World boots with the intro pending.
2. The intro dialogue completes (lines advanced programmatically — see gaps).
3. Control returns and the escort starts.
4. Talukdar is within 220 px, not inside scenery, and his route is on open road.
5. The player follows him with movement input for up to 1,400 physics frames
   (time scale ×3) and reaches the village trigger.
6. The arrival scene grants the hoe, watering can, axe and seeds exactly once.
7. Chapter 2 is reached and the tutorial objective is live.

That is the reported defect path, end to end, with real input.

## Seeded and integration scenarios

| Scenario | Type | Evidence |
| --- | --- | --- |
| Intro → escort → village arrival | Input-driven integration | `phase72`, `phase72_arrival.png` |
| Save loaded mid-escort | Integration | `phase72` resumed-guide checks |
| Passive opening corridor | Integration | `phase72` passive-monster checks |
| Dialogue damage safety | Integration | `phase72` locked-player checks |
| Movement-lock recovery | Integration | `phase72` self-healing lock check |
| Farming plot loop | Direct API + input in earlier stages | existing `farming`/`phase5` stages |
| Market buy/sell, ledger | Direct API | `economy`, `phase5` |
| Raid spawn and clear | Direct API | `world`, `phase6` |
| Guild registration, commissions | Direct API | `phase6`, `world` |
| Dungeon generation, completion, respawn | Direct API | `phase6` |
| Boss phases and rewards | Direct API + input | `combat_input`, `phase4` |
| Cutscene finish and skip | Integration with a stub actor | `phase7` |
| Save round-trip and legacy payloads | Integration | `save`, `phase6`, `phase7` |
| Audio mixer and asset manifest | Integration | `audio` (392 checks) |

## The requested "new game playthrough" — coverage and gaps

The brief asks for one uninterrupted sequence: menu → prologue → forest →
Talukdar → village → tools → farm → wood → firewood → sell → buy → combat
tutorial → raid → guild → commission → save → menu → reload.

Delivered end to end with real input: **menu-adjacent world boot, prologue flag
hand-off, forest intro, escort, village arrival, tool grant, chapter 2**.

Not delivered as one continuous input-driven session:

- Menu clicks and prologue watching/skipping (the prologue is a separate scene
  with timed captions; its finish path is covered by code and by `phase7`).
- Till/plant/water/harvest by pressing `E` at a plot in the real world. The plot
  state machine and its inputs are covered by `farming` and `phase5` through
  `FarmPlot._on_used`, which is the exact handler the interaction calls.
- Chopping, crafting firewood, selling and buying through the panels. Covered by
  `economy`, `phase5` and `_test_world` (panels open and run their real code).
- The two-harvest raid and the guild commission chain. Covered by `phase6` and
  `world`, not by a single continuous session.

This is a real gap and it is not described as covered. Adding a fully scripted
20-minute playthrough would need a deterministic input recorder and a much
longer budget; the honest status is: the **critical opening path is now
input-tested**, the mid-game is integration-tested through the same handlers.

## New regression checks in `phase72`

```
Talukdar spawns as an escort guide
the escort carries the full road route
the escort has checkpoints
the awakening clearing is reserved
the escort road is reserved
the village approach is reserved
every escort waypoint is walkable
the old goblin spawn is inside the reserved corridor
the forest intro completes
Talukdar begins walking after the dialogue
control returns before the escort starts
the objective names Talukdar
Talukdar is beside the player at the awakening
Talukdar does not stand inside scenery
monsters near the opening are passive during the escort
a passive monster does not chase the player
a passive monster cannot damage the player
monsters cannot attack during dialogue or a menu lock
input-driven following reaches Ashmara
the village hands over the starter tools
the farming tutorial starts on arrival
arrival advances to chapter two
a save loaded mid-escort restores the guide
the restored guide appears near the player
a resumed escort does not skip the village arrival
a stray movement lock heals itself
time scale is restored after the playthrough
```

## Reproducing the captures

```bash
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --shot --awaken
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --shot --escort
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --shot --arrival
```

The shots are staged states framed for documentation, not a recorded session.
They show the real UI, the real guide node, the real marker and the real world.
