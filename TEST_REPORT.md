# Test Report

## Environment

| Item | Value |
| --- | --- |
| OS | Windows (win32), Git Bash shell |
| Engine | Godot 4.7.2-stable, official build (GL Compatibility) |
| Display | 640 × 360 viewport, 1280 × 720 window |
| Mode | Headless (`--headless`) for automated checks; windowed only for startup, visual QA and the graceful-quit probe |
| Date | 3 December 2026 |

## Automated suite

Command:

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Latest run after the stability patch:

```
checks: 180   failures: 0
  state      21
  content    44
  assets      9
  combat     13
  farming     8
  economy     2
  guild       6
  save        9
  patch      21
  expansion  26
  world      18
RESULT: PASS
```

The runner prints `RESULT: PASS` and quits with status 0 on success, or lists each failed check and
quits with status 1. It runs as a normal scene, so autoloads, physics and rendering servers are
initialised exactly as in the game. It now calls `Audio.shutdown()` and waits one frame before
quitting so stopped playbacks are released deterministically.

### Coverage by group

| Group | Checks | What is asserted |
| --- | --- | --- |
| State | 21 | autoload registration (`Game`, `Audio`, `SaveManager`, `Router`), new-run defaults, inventory stacking/removal limits, coin add/spend/overspend, XP and levels, skill unlock, midnight rollover, daily contract refresh |
| Content data | 44 | crop seed/yield/stage data, recipe outputs and materials, item icons on disk for every item |
| Assets | 9 | player idle/walk/diagonal/heavy animations, walk frame count, eight tile atlases, eight grass variants, attack animations for all four monster kinds |
| Combat | 13 | sprite frames, spawn health, damage and hurt state, stamina cost, dodge state and i-frames, goblin health, lethal damage, kill registration, player death and `Game.deaths` |
| Farming | 8 | tilling, planting and seed consumption, watering, harvest, plot clearing, harvest counter, persistence |
| Economy | 2 | supply contract delivery consumes goods and pays coins |
| Guild | 6 | five commissions posted, accept, single-active rule, kill tracking, turn-in, guild XP, active id cleared |
| Save | 9 | write, coin/inventory/flag/death/equipment/position restoration, deletion |
| Patch (new) | 21 | fresh-install volume defaults (35% music, 50% effects), preservation of existing audio preferences, settings round-trip, applied music dB, save round-trip on a temporary path, backup rotation, corrupt-main fallback, corrupt-without-backup rejection, incomplete payload rejection, newer-schema rejection, cleanup of main and backup |
| Expansion | 26 | rank F start and E at 150 XP, equipment bonuses, irrigation purchase and no double-buy, gathering commission flow, tool animations, receptionist sprite, prologue scene, goblin loot, fantasy prop metadata |
| World | 18 | 14 plots, player spawn, HUD/dialogue, ≥8 monsters, guild/market anchors, camera limits, five-raider raid wave, receptionist spawn, ambient layer, shop/notice/craft/inventory/guild panels, rightward movement from real input, dialogue-driven guild registration reaching rank F and opening the board |

Total: 180.

### Stability patch checks

- **Warnings:** static audit removed the unused `fringes` local, the unused `_st_label`/`_hp_label`
  HUD members, the unused `_last_slotted` dictionary, the unused `paused_by_menu` flag and the unused
  `_nearest_checkpoint` function. Parameters shadowing `Node.name` were renamed (`Audio.play_sfx`,
  `Game.has_skill`, `HUD.show_boss`). The unused enemy `_handle_attack(delta)` parameter was renamed
  to `_delta`. No global warning suppression was added.
- **Integer division:** `Game.clock_text()` now uses `floori(minutes / 60.0)` and tile-atlas
  dimensions use `floori(float(pixels) / float(TILE))`; sprite vertical offset uses float math. The
  intended whole-number results are unchanged.
- **`patrol_radius`:** removed from `World._spawn_enemy`; the parameter was vestigial because
  `Enemy` maintains its own spawn-centred ±70/±50 patrol. No caller passed a value.
- **ObjectDB leaks:** headless runs previously leaked three WAV streams and their playbacks because
  the dummy audio driver never mixes. Headless now keeps the player nodes and volume path but skips
  playback. Real audio quits through `Router.quit_game()`, which stops audio and waits a frame;
  window close is routed through the same path. A windowed quit probe with music, ambience and SFX
  active exited with no leaked instances.
- **Save reliability:** writes go to a temp file, previous save rotates to `.bak`, then the temp
  replaces the main file. Loads validate schema types and finite positions, reject newer versions,
  and fall back to `.bak` when the main file is unreadable. A corrupt save without a backup leaves
  the live run untouched. "Save & Main Menu" now actually saves; a new run clears any stale loaded
  position.
- **Settings:** defaults are constants (0.35/0.5); `load_settings` only overwrites values present in
  an existing config, and an invalid file leaves current values intact. The settings panel re-syncs
  its sliders and checkbox each time it opens.

### Notes and warnings observed

- A clean reimport produces no script errors. The headless run now exits without the previous
  "ObjectDB instances were leaked" warning.
- `--check-only --script` is still not used: it does not load project autoloads and reports false
  missing-symbol errors for `Game`, `Audio` and `SaveManager`. Scene-based execution is the
  supported path.

## Scene and startup validation

- `godot --headless --path . --import` — clean.
- `godot --headless --editor --quit` — clean.
- Title scene windowed for 240 frames — clean.
- World scene headless for 180 frames — clean.
- Prologue scene headless for 180 frames — clean.
- Windowed graceful quit probe with active music, ambience and SFX — no leaked instances.

## Manual / visual verification

Frames captured earlier from the running world and inspected (`.tools/`, ignored by git):

1. **Village:** market stall, notice board, workbench, well, campfire, lantern, NPCs, HUD.
2. **Guild forecourt:** guild hall façade, Karim, Lina, tree-free yard.
3. **Pond:** animated water, spaced canopies, slime, rocks, mushroom.
4. **Prologue:** night rain, moon, title rule, first story card.

No new visual changes were made in this patch, so no new frames were required.

## Not covered

The following were **not** executed and are not claimed as working:

- Manual walking/clicking through the full prologue, intro chain, raid, boss fight,
  game-over/respawn, or the pause-to-menu save flow (movement, registration and the panels are
  covered programmatically).
- Browser-style interaction with every button in the shop, crafting and guild lists.
- Audio quality/listening checks; only stream loading, volume application and clean shutdown are
  asserted.
- Performance profiling on low-end hardware, alternate resolutions, fullscreen toggling and
  controller input.
- A real corrupted save on disk was simulated with temporary files, not by interrupting a write.

## Reproduce

```bash
godot --headless --path . --import
godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . res://src/main.tscn --quit-after 180
godot --path . res://src/world/world.tscn -- --shot
```
