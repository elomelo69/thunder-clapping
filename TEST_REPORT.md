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

Latest run (after the expansion pass):

```
checks: 153   failures: 0
  state      21
  content    44
  assets      9
  combat     13
  farming     8
  economy     2
  guild       6
  save        9
  expansion  26
  world      15
RESULT: PASS
```

The runner prints `RESULT: PASS` and quits with status 0 on success, or lists each failed check and
quits with status 1. It runs as a normal scene, so autoloads, physics and rendering servers are
initialised exactly as in the game.

### Coverage by group

| Group | Checks | What is asserted |
| --- | --- | --- |
| State | 21 | autoload registration (`Game`, `Audio`, `SaveManager`, `Router`), new-run defaults, inventory stack/removal limits, coin add/spend/overspend, XP and levels, skill unlock, midnight rollover, daily contract refresh |
| Content data | 44 | crop seed/yield/stage data, recipe outputs and materials, item icons on disk for **every** item including trophies, vest and new drops |
| Assets | 9 | player idle/walk/diagonal/heavy animations, walk frame count, eight tile atlases, eight grass variants, attack animations for all four monster kinds |
| Combat | 13 | sprite frames, spawn health, damage and hurt state, stamina cost, dodge state and i-frames, goblin health, lethal damage, kill registration, player death and `Game.deaths` |
| Farming | 8 | tilling, planting and seed consumption, watering, harvest, plot clearing, harvest counter, persistence |
| Economy | 2 | supply contract delivery consumes goods and pays coins |
| Guild | 6 | five commissions posted, accept, single-active rule, kill tracking, turn-in, guild XP, active id cleared |
| Save | 9 | write, coin/inventory/flag/death/equipment/position restoration, deletion |
| Expansion | 26 | rank F start and E at 150 XP, weapon and armour equip/bonuses, 300-coin irrigation purchase and no double-buy, gathering commission accept/progress/turn-in/consumption, hoe/chop/interact animations, receptionist sprite sheet, prologue scene existence, goblin loot table, fantasy prop metadata (guild hall, market, workbench, notice board) |
| World | 15 | 14 plots, player spawn, HUD/dialogue creation, ≥8 monsters, guild/market anchors, camera limits, five-raider raid wave, time scale, receptionist spawn, ambient layer, guild/craft/inventory panels open |

Total: 153.

### Notes and warnings observed

- A clean reimport after deleting `.godot` produces no script errors.
- The run ends with `WARNING: 8 ObjectDB instances were leaked at exit` and a few engine RID/static
  string shutdown messages in headless mode, from dynamically created UI/particles freed during
  teardown. They do not appear in normal scene runs and no test fails because of them.
- `--check-only --script` is not used: it does not load project autoloads and reports false
  missing-symbol errors for `Game`, `Audio` and `SaveManager`. Scene-based execution is the
  supported path.

## Scene and startup validation

- `godot --headless --path . --import` — clean.
- `godot --headless --editor --quit` — clean.
- Title scene (`--quit-after 180`) — clean.
- World scene (`--quit-after 180`) — clean.
- Title screen launched windowed for 300 frames — no errors or warnings.
- Prologue scene launched windowed with `--shot` — renders the rain, moon, title and first card.

## Manual / visual verification

Frames captured from the running world and inspected:

1. **Village** (`.tools/shot_world.png`): market stall, notice board, workbench, well, campfire,
   lantern, moved cottage, NPCs, HUD, interaction prompt; depth sorting intact.
2. **Guild forecourt** (`.tools/shot_guild.png`): guild hall façade with stone base, door, banner,
   Guildmaster Karim and Receptionist Lina, clear tree-free yard.
3. **Pond** (`.tools/shot_pond.png`): animated water surface, spaced tree canopies, slime, rocks,
   mushroom, visible player character.
4. **Prologue** (`.tools/shot_prologue.png`): night rain, moon, title rule, first story card,
   skip hint.

These frames live in `.tools/` (ignored by git).

## Not covered

The following were **not** executed and are not claimed as working:

- Input-driven end-to-end play: prologue playback and skip, intro dialogue chain, walking to the
  village, raid completion, guild registration through Lina, the boss fight, game-over/respawn,
  quick save/load and settings menus.
- Equipment button interaction in the inventory panel (the panel opens and builds; button presses
  were not simulated).
- Audio playback beyond file loading and the mixer path.
- Performance/frame-time profiling on low-end hardware.
- Multi-resolution and fullscreen behaviour, controller input.

## Reproduce

```bash
godot --headless --path . --import
godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . res://src/main.tscn --quit-after 180
godot --path . res://src/world/world.tscn -- --shot
godot --path . res://src/world/world.tscn -- --shot --farm
godot --path . res://src/world/world.tscn -- --shot --guild
godot --path . res://src/world/world.tscn -- --shot --pond
godot --path . res://src/ui/prologue.tscn -- --shot
```
