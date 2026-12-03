# Test Report

## Environment

| Item | Value |
| --- | --- |
| OS | Windows (win32), Git Bash shell |
| Engine | Godot 4.7.2-stable, official build (GL Compatibility) |
| Display | 640 × 360 viewport, 1280 × 720 window |
| Mode | Headless (`--headless`) for automated checks; windowed only for visual QA frames |
| Date | 3 December 2026 |

## Automated suite

Command:

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Latest run (after the error-repair pass):

```
checks: 113   failures: 0
RESULT: PASS
```

The runner prints `RESULT: PASS` and quits with status 0 on success, or lists each failed check and
quits with status 1. It runs as a normal scene, so autoloads, physics and rendering servers are
initialised exactly as in the game.

### Coverage by group

| Group | Checks | What is asserted |
| --- | --- | --- |
| State | 21 | autoload registration (Game, Audio, SaveManager, Router), new-run defaults, inventory stacking/removal limits, coin add/spend/overspend, XP and level-ups, skill unlock, midnight rollover, daily contract refresh |
| Content data | 35 | every crop has a valid seed and yield item, every recipe output and material exists in the item DB, an icon file exists for every item |
| Assets | 9 | player idle/walk/diagonal-attack animations, walk frame count, eight tile atlases, eight grass variants, attack animation for all four monster kinds |
| Combat | 13 | sprite frames assigned, spawn health, damage and hurt state, stamina cost, dodge state and i-frames, goblin health, lethal damage, kill registration, player death and `Game.deaths` bookkeeping |
| Farming | 8 | tilling, planting (and seed consumption), watering, harvest yield, plot clearing, harvest counter, persistence into `Game.farm` |
| Economy | 2 | supply contract delivery consumes the requested item and pays coins |
| Guild | 6 | three commissions posted, accept, single-active rule, kill tracking, turn-in, guild XP award, active id cleared |
| Save | 9 | file write, coin/inventory/flag/death-count/position restoration, deletion |
| World | 10 | 14 plots built, player spawn, HUD and dialogue creation, ≥8 monsters, guild and market anchors, camera limits, five-raider raid wave, time scale restored |

Total: 113.

### Notes and warnings observed

- The run ends with `WARNING: 8 ObjectDB instances were leaked at exit` and a few engine RID/static
  string shutdown messages in headless mode. These come from dynamically created UI/particles being
  freed during process teardown; they do not appear when the game runs normally and no test fails
  because of them.
- `--check-only --script` is not used: it does not load project autoloads and would report false
  missing-symbol errors for `Game`, `Audio`, `Router` and `Saves`. Scene-based execution is the
  supported validation path.

## Manual / visual verification

Two frames were captured from the running world and inspected:

1. **Village** (`.tools/shot_world.png`): HUD (health, stamina, level, coins, day/time, weather),
   village buildings, well, market stall, campfire, lanterns, flowers, NPCs, and a player standing
   *in front of* a building — confirming Y-sorted occlusion. The interaction prompt appears for the
   nearby Elder, and the empty objective panel is hidden.
2. **Farm** (`.tools/shot_farm.png`): 14 soil plots with edging, scarecrow, workbench, fence line,
   farm track and surrounding forest; player visible at the field entrance.

These frames are development artefacts under `.tools/` and are not committed.

## Not covered

The following were **not** executed and are not claimed as working:

- Input-driven end-to-end play: intro dialogue chain, walking to the village, raid completion,
  guild invitation, boss fight, game-over/respawn, shop/craft/guild/notice panels, pause and
  settings menus. These were built and code-reviewed, and the systems beneath them are tested, but
  no automated input script or human run-through was performed in this session.
- Audio playback was not auditioned; only file loading and the mixer path are exercised.
- Performance/frame-time profiling on low-end hardware.
- Multi-resolution and fullscreen behaviour.
- Controller input.
- Save compatibility with builds older than the current format (tolerant loading is implemented
  but not tested against real old files).

## Reproduce

```bash
# import (first run or after adding assets)
godot --headless --path . --import

# automated checks
godot --headless --path . res://tests/test_runner.tscn

# title screen smoke test
godot --headless --path . res://src/main.tscn --quit-after 120

# world screenshot (windowed, writes .tools/shot_world.png)
godot --path . res://src/world/world.tscn -- --shot

# farm screenshot
godot --path . res://src/world/world.tscn -- --shot --farm
```
