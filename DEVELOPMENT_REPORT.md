# Development Report

## 1. Starting point

The repository held a top-down action prototype built around a jungle setting: a 48 px skeletal
character rig, a runtime sprite/tile library, a combat model (hurtboxes, hit-stop, camera shake),
autoloads for state and saves, code-built UI panels, a procedural audio pipeline, and a pixel
art generator. The theme was dinosaur / vehicle / post-apocalyptic and had no farming, economy,
NPC relationships or guild structure.

## 2. Audit and what was preserved

Preserved without rewrite:

- Godot 4 project configuration: 640 × 360, GL Compatibility, nearest filtering, pixel snapping,
  layer names, autoload order and input actions.
- `SpriteLibrary` / `TileLibrary` runtime builders and the JSON manifests behind them.
- `Game`, `Audio`, `Router`, `Saves` autoloads, including the save serialization format.
- Combat infrastructure: `Hurtbox`, `ShakeCamera`, `CombatFX`, the player state machine, enemy
  wind-up/attack behaviour and health bars.
- UI framework: modal panel base, dialogue box, HUD, inventory, shop, pause and settings menus.
- Asset generators: `tools/gen_actors.py`, `tools/gen_world.py`, `tools/gen_audio.py`.
- `WorldBuilder` approach (one scene, data-driven terrain and props) and the weather system.

Replaced or removed:

- All dinosaur / vehicle / apocalypse references in copy, objectives, cast and world layout.
- The linear "arena" map and its story triggers.
- Obsolete actor sheets (`thug`, `skirmisher`, `brute`, `npc_elder`, `npc_hunter`) were removed
  from `assets/sprites/`; the generator still knows the body archetypes but no longer ships them.

## 3. Delivered milestones

The requested priority order was followed end to end.

1. **Audit** — completed; see section 2.
2. **Roadmap** — the old direction was deleted from `ROADMAP.md` and replaced with the fantasy
   milestone list.
3. **Forest and remote village** — a single 80 × 56 map built by `WorldBuilder`: stochastically
   placed forest with clearing, worn dirt and cobble paths, a village of five buildings, well,
   market, notice board, workbench, lanterns, banners, fences, flowers and a farm track. Ground
   edges are eroded per cell so paths do not read as rectangles.
4. **Intro storyline** — spawn beside the road, Talukdar's rescue dialogue, a walk-to-village
   objective, Elder Rahima's welcome, and the gift of hoe, watering can and seeds. Story beats are
   flag-driven so reloading resumes at the right step.
5. **Farming and gathering** — 14 plots with till/plant/water/grow/harvest; rice, carrot and
   cabbage; trees, rocks and fibre with depletion and respawn; workbench crafting.
6. **Village economy** — coins, buy/sell prices, a merchant panel and a rotating daily supply
   contract that consumes crops or wood for a coin and XP bonus.
7. **Monster attack** — after two harvests, five raiders (goblins plus an ogre) attack the village
   with combat music, a locked camera shake, an objective and a raid-cleared flag. If the game is
   saved mid-raid, `_restore_raid_if_needed()` reinstates the raiders.
8. **Adventurers' guild** — Guildmaster Karim, a guild hall panel, three commissions per day, one
   active commission, kill tracking through `Game.register_kill`, turn-in rewards and four ranks.
9. **Hunting and progression** — XP curve, levels, four skills that now all have mechanical
   effects (Power Strike, Nimble Step, Green Thumb, Thunder Fist), guild ranks and the Gorehorn
   boss encounter in the eastern clearing.
10. **Testing and debugging** — a 106-check headless suite, two visual QA passes, and the fixes
    listed below.

## 4. Technical decisions

- **Runtime asset assembly.** `SpriteLibrary` and `TileLibrary` build `SpriteFrames` and `TileSet`
  from PNGs and JSON at load time. This kept the pivot fast: re-skinning the cast required no
  editor work and no fragile `.tres` files.
- **One world scene.** `WorldBuilder` paints terrain arrays, then instantiates props, resource
  nodes, plots and NPCs from metadata. Position anchors (`guild`, `market`, `board`, ...) are
  exported for the world script, so story code never hard-codes pixel offsets.
- **Y-sorting.** The `Entities` node is Y-sorted. Props are plain `Node2D` containers. An earlier
  bug where actors always drew on top was traced to props also having `y_sort_enabled` set; a
  nested sorter on each prop removed its subtree from the parent's sort. Removing that flag fixed
  occlusion (buildings now hide the player when he walks behind them).
- **Save model.** A single JSON payload assembled in `Game.save_data()` and restored in
  `Game.load_data()`; `Saves` handles the file and position. Unknown keys are ignored so old saves
  survive content changes.
- **Damage flow.** Attacks query hurtbox areas rather than relying on physics callbacks, so a
  single swing can hit several enemies exactly once via a per-swing target set.
- **UI in code.** Panels are built from `PanelContainer`/`VBoxContainer` with a shared theme; no
  scene files to maintain, and the whole UI scales with the 640 × 360 viewport.

## 5. Defects found and fixed during this pass

| Defect | Cause | Fix |
| --- | --- | --- |
| Actors rendered above roofs | props had `y_sort_enabled` nested under the sorted entity root | removed the per-prop flag |
| Duplicate "Talk to Elder Rahima" prompt | a leftover interaction station duplicated the NPC zone | deleted the station |
| Empty objective panel always visible | panel was created visible and never hidden | panel now hides when the objective string is empty |
| Stone plaza dominated the village | one large cobble rectangle | plaza reduced to worn discs, stone only around the well and guild steps |
| Checkerboard grass | grass variants included the two forest-floor tiles | grass limited to variants 0–5, forest mixes 6–7 |
| Missing `iron_axe` icon | generator list omitted it | icon generated and imported |
| Farm plots merged into one slab | soil tiles had no edging | soil now has a dark border and top highlight |
| `Thunder Fist` skill had no effect | only declared in `Game.SKILLS` | light attacks gain +4 damage when learned |
| `Game.deaths` undefined | player death incremented a property that was never declared | declared, reset per run, saved and restored, covered by tests |
| Save autoload name mismatch | registered as `Saves` while tooling/expectations referenced `SaveManager` | renamed to `SaveManager`, all 13 call sites updated, registration asserted by tests |
| `Game` ↔ `Audio` mutual dependency | `Game._apply_settings()` called `Audio.apply_volumes()` while `Audio` reads `Game` | `Game` emits `settings_changed`; `Audio` connects to it. Dependency is now one-way |
| Stale editor cache | `.godot` carried import state from earlier asset passes | removed and reimported from scratch; no script errors afterwards |

Earlier fixes carried in the same codebase: duplicate sprite animation names, a `ready` name clash
on `FarmPlot`, a missing `metal` palette key, tuple literals where `Vector2` was required, and an
empty `Tween` in `Audio.play_music`.

## 6. Verification

- Headless integration suite: **113 checks, 0 failures** (see `TEST_REPORT.md` for the breakdown).
- World scene boots headless with no script errors; the title scene boots headless with no errors.
- Visual QA frames: village (depth sorting, HUD, interaction prompt, NPC placement) and farm
  (plots, path, scarecrow, workbench, fences). Both reviewed during development; the frames live in
  `.tools/` (ignored by git).
- The test runner leaves 8 `ObjectDB` instances at exit in headless mode, a known Godot shutdown
  artefact from dynamically created nodes; it does not appear in normal scene runs.

## 6b. Error-repair pass (3 December 2026)

The reported twenty editor errors did not reproduce on a clean import with Godot 4.7.2. The
following was audited and fixed anyway:

- **Autoloads.** `Game`, `Audio`, `Router` and `SaveManager` are registered in that order; the save
  singleton was previously named `Saves` and has been renamed to `SaveManager` everywhere.
- **Missing identifier.** `Game.deaths` was read on player death but never declared. It now exists,
  resets on a new run, persists through save/load and is asserted by the test suite.
- **Circular dependency.** `Game` called into `Audio` while `Audio` reads `Game`. Volume updates now
  flow through the `settings_changed` signal, leaving a single direction.
- **Type inference.** `save_manager.gd` now types the save payload and position array explicitly;
  `audio.gd` casts cache hits to `AudioStream`.
- **Godot AI GIFs.** The bundled `addons/godot_ai` contains no `.gif` references and the repository
  contains no `.gif` files, so there are no missing GIF resources to restore. The addon is not
  enabled by `project.godot` and does not affect game startup.
- **Main scene.** `run/main_scene` points at `res://src/main.tscn`, which exists and boots.
- **Validation.** `--headless --import`, `--headless --editor --quit`, the test runner, the title
  scene (`--quit-after 180`) and the world scene all complete without script errors, both before
  and after deleting `.godot`. The title screen was also launched windowed for 300 frames without
  errors or warnings.

`--check-only --script` still prints "Identifier not found: Game/Audio" for individual scripts. That
is a known limitation of that mode (autoloads are not registered), not a project defect; scene-based
execution is the supported check.

## 7. Known issues and risks

- **Not played end-to-end by a human in this session.** The intro chain, raid completion, boss
  fight, menus and settings were built and unit/integration tested where possible, but no automated
  input test drives the full sequence. This is the main outstanding verification gap.
- **Enemy movement** is direct steering with obstacle avoidance only through physics collisions;
  dense tree clusters can trap a chasing monster.
- **NPCs are static.** They have walk animations but no schedules or patrol routes.
- **Balance is first-pass.** XP, coin rewards and monster health were chosen for a short demo.
- **Terrain still reads blocky in places.** Paths are cell-eroded but remain 32 px quantised; a
  decor overlay pass would soften them further.
- **No profiling.** Frame time was not measured on low-end hardware; the scene is small enough that
  no performance problem was observed, but this is not a measurement.
- **Audio was not auditioned** in this session beyond confirming files load and the mixer runs.
- **One save slot**, no migration version field beyond tolerant key handling.

## 8. Expansion pass (December 2026)

Completed on top of the repaired build:

- **Prologue cinematic** (`src/ui/prologue.gd/.tscn`): rain, lightning flash, four story cards and a
  skip control, then a fade into the forest. New Game now routes through it; the world intro skips
  its duplicate storm cards when the prologue has run.
- **Tool animations**: the actor rig gained `hoe`, `chop` and `interact` clips, and the player gained
  a timed one-shot action layer so farming swings and tree chops are visible instead of being
  overwritten by idle on the next frame.
- **Guild**: ranks changed from Bronze–Gold to F–S, Receptionist Lina added with a registration flow
  and a dedicated generated sprite sheet, five rotating commissions covering hunts and resource
  deliveries, delivery progress derived from the inventory, and turn-in consuming goods.
- **Equipment and loot**: weapon/armour slots, `Game.weapon_bonus()` and `Game.defense()`, leather
  vest recipe and icon, trophies for every monster, gear controls and a full stat line in the
  satchel.
- **Farm upgrade**: 300-coin irrigation that auto-waters and doubles growth.
- **Visuals**: animated four-frame water, drifting leaf particles, night fireflies, a tree-free guild
  forecourt, spaced forest canopies (5-tile footprint), relocated cottage to open the plaza, and new
  trophy/receptionist/leaf art.
- **Stability**: fixed the `props.json` pipeline regression (world generator now merges instead of
  overwriting), fixed a tile-animation setup error, and added regression checks for prop metadata.

Modified files include `game.gd`, `player.gd`, `enemy.gd`, `farm_plot.gd`, `resource_node.gd`,
`item_db.gd`, `tile_library.gd`, `world.gd`, `world_builder.gd`, `guild_panel.gd`,
`inventory_panel.gd`, `craft_panel.gd`, `main_menu.gd`, `prologue.gd/.tscn`, `gen_actors.py`,
`gen_world.py`, `gen_fantasy_art.py`, `tests/test_runner.gd`, `project.godot` and the documentation.

Validation: 153 headless checks pass; import, editor load, title and world scenes run without script
errors; village, guild, pond and prologue frames were inspected. Not yet tested: input-driven
prologue playback and skip, registration dialogue, equipment button presses, and the full raid →
guild → boss chain.

## 9. Stability and code-quality patch (December 2026)

Audited the playable v0.8.0 build before expanding further, with a recoverable checkpoint tag
(`checkpoint-v0.8.0-audit`) at commit `9ff9eac`.

### Findings and fixes

- **Unused symbols:** removed the unused `fringes` local in `WorldBuilder._draw_edges`, the unused
  `_st_label` and never-assigned `_hp_label` in `HUD`, the unused `_last_slotted` save cache, the
  unused `paused_by_menu` flag, and the unreferenced `World._nearest_checkpoint`.
- **Unused parameter:** `World._spawn_enemy` accepted `patrol_radius`, which was never read and
  never supplied. Enemy AI already patrols around its spawn point, so the parameter was removed
  rather than inventing a second, conflicting radius.
- **Shadowing:** renamed parameters that shadowed `Node.name` in `Audio.play_sfx`,
  `Game.has_skill` and `HUD.show_boss`. Renamed the unused `delta` parameter in
  `Enemy._handle_attack`.
- **Integer division:** made the intentional whole-hour and tile-count calculations explicit with
  `floori(float / float)`; the sprite offset now uses float math. Results are unchanged.
- **ObjectDB leaks:** the leaks were three `AudioStreamWAV` resources and their playbacks. The
  headless dummy driver never mixes, so started playbacks stayed alive at exit. Headless now skips
  playback while retaining players and volume application; the test runner stops audio and waits a
  frame before quitting. The real game quits through `Router.quit_game()`, which stops audio, waits
  one frame, then quits; window-close requests use the same path. A windowed probe with music,
  ambience and SFX exited cleanly.
- **Save reliability:** replaced the direct overwrite with a temp-write + rotated `.bak` + rename
  flow, added schema/type/finite-position validation, rejection of newer save versions, backup
  fallback on corrupt JSON, and full cleanup of main/backup/temp. A rejected save leaves the live
  run untouched. A new run clears the stale loaded-position hint.
- **Save UI bug:** the pause entry labelled "Save & Main Menu" now saves before leaving the world.
- **Audio defaults:** music defaults to 35% and effects to 50% through named constants. Existing
  `settings.cfg` values are still loaded and preserved; only missing keys fall back. The settings
  panel re-syncs sliders/checkbox when opened instead of keeping its construction-time values.

### Verification

- Headless suite extended from 153 to **180 checks, 0 failures**, including fresh-install volume
  defaults, preservation and round-trip of existing preferences, applied music volume, temporary
  save round-trip, backup rotation/fallback, corrupt/incomplete/newer save rejection, real-input
  movement and dialogue-driven guild registration.
- Import, headless editor load, title (windowed), world and prologue scenes run without script
  errors. Headless test exit reports zero leaked ObjectDB instances.
- Not verified: a manual input playthrough of the prologue, raid, boss, death/respawn and
  pause-menu save flow; listening checks; and interrupted-write corruption on a real disk (the
  corruption cases were simulated).

### Modified files

`src/core/game.gd`, `audio.gd`, `save_manager.gd`, `scene_router.gd`, `sprite_library.gd`,
`tile_library.gd`, `src/actors/enemy.gd`, `src/ui/hud.gd`, `main_menu.gd`, `settings_menu.gd`,
`src/world/world.gd`, `world_builder.gd`, `tests/test_runner.gd`, plus this report and
`TEST_REPORT.md`.

## 10. Phase 3 — graphics and environment overhaul

The visual layer was rebuilt from the generators rather than patched over: every tile, prop,
character sheet and weather effect is still produced by `tools/gen_world.py`,
`tools/gen_fantasy_art.py` and `tools/gen_actors.py`, so the whole look can be reproduced and
edited in one place. Nothing was downloaded; all new art is original code-drawn work.

### Visual direction

- A single warm, slightly desaturated palette now drives terrain, props and characters
  (moss greens, clay reds, warm timber, teal water) so the village and forest share one identity.
- Consistent pixel density: 32 px terrain, 48 px characters, 64 px boss, with 1 px dark outlines
  reserved for interactive props and actors and no outlines on terrain.
- Depth comes from layering: dark ground shadow, then body, then lit crown, then rim highlights.
  Trees, bushes, boulders, roofs and walls all use the same three-tone ramp plus a lit top-left.

### Ashmara village

- Cottages were redesigned as plaster-and-timber houses on stone footings, with shuttered lit
  windows, flower boxes, a chimney with smoke, tiled or thatched roofs and moss.
- The guild hall now has a coursed stone base, steps, arched double doors, shuttered windows,
  a tiled roof with barge boards, gable banners, a carved sign and lanterns.
- The market stall gained a scalloped awning, hanging produce strings, baskets, a sack and a crate.
- New props: village bench, flower planter, stacked firewood, field gate, and a three-frame
  animated lantern that casts a warm `PointLight2D` at night.
- The builder now decorates the plaza and guild forecourt: lantern posts along the roads, fence
  runs framing the square, benches, planters, wood stacks, barrels and signage; the pond gained
  reeds, rocks, flowers and shrubs.

### Forest and farming

- Grass, dirt, cobble, water, foam, fringe and cliff tiles were redrawn: layered tonal patches,
  blade clumps, wheel ruts with embedded stones, animated ripple bands with glints, and a soft
  shoreline instead of a dotted edge.
- Trees gained visible limbs, root flare, hanging vines and a re-seeded canopy per wind frame, so
  neighbouring trees no longer share one silhouette. Boulders are faceted with moss; bushes carry
  berries; stumps show growth rings.
- Soil was reworked twice: the first pass left repeating furrow lines that tiled into a woven mat,
  and a per-tile border that made the field read as a crate lid. The final version uses broken
  clods, straw and a shaded lower lip only, with no per-tile outline.
- Crops now show distinct growth: rice thickens into splayed blades and bends under golden ears,
  carrots build feathered tops and orange shoulders, cabbage grows from a seed leaf through
  wrapper leaves to a tight head.

### Lighting and atmosphere

- Day/night grading moved to eleven hand-picked keyframes: blue hour, warm sunrise, neutral noon,
  amber sunset, purple dusk and deep night, with separate rain, storm and fog tints.
- Rain now spawns ground splashes as well as streaks; storms keep the existing lightning flash that
  briefly lifts the canvas modulate. Fog, drifting leaves and night fireflies are unchanged in
  behaviour but read better against the new palettes.
- Rendering stays on GL Compatibility with `CanvasModulate` only, no blur or post-processing, so
  pixels remain crisp.

### Characters

- The player palette was warmed (ivory cloth, deeper red sash) and the rig gained a belt buckle,
  cloth folds, boot soles with a toe catch-light, a shinier satchel flap, hairline strands, brows,
  cheek warmth and a rim light along the skull.
- NPC and monster sheets inherit the same rig improvements, so the farmer, merchant, receptionist,
  goblins, ogre and Gorehorn all gained definition without changing their silhouettes or frames.

### Stability fixes carried in this pass

- **Commissions across midnight.** `Game._refresh_commissions()` now carries the accepted commission
  into the new day's board instead of clearing the list and orphaning `active_commission_id`.
  Progress, id and turn-in all survive the rollover; a full fresh board is posted alongside it.
- **Movement locks.** `World._release_movement()` only returns control when no panel is visible and
  no dialogue is running. `_talk_to`, `_guildmaster`, `_receptionist` and `_on_panel_closed` now use
  it, which stops the player walking around behind an open guild board.

### Verification

- **206 checks, 0 failures** (was 180); the ten new Phase 3 checks are described in
  `TEST_REPORT.md`, and no script errors or leaks are printed at exit.
- Import, headless suite and four windowed `--shot` runs (village, farm, guild, pond) all completed.
  Before/after frames are committed under `docs/screenshots/`.
- Save schema is unchanged (`SAVE_VERSION = 2`), so existing saves still load; collisions, walkable
  paths, farm plots, NPC placement, guild registration and economy are untouched by the new props.
- Not verified: a full input-driven playthrough after the art pass, audio listening, fullscreen
  toggling and controller input. New props are decorative or small colliders; no gameplay metric
  was measured beyond the automated checks.

## 11. Phase 4 — character, animation and combat overhaul

### Attributes and progression

Ashraful now has five attributes (strength, agility, vitality, endurance, intelligence), all starting
at 3, and earns one skill point per level. Points are spent in the satchel panel, which shows each
attribute's exact effect: +0.9 attack, +2.2% speed and +1.2% crit, +5 max health, +8 stamina, or +4%
experience. The multipliers are deliberately small — a level 1 character still dies to two ogre hits —
and nothing is hidden behind an opaque "power" stat. Base attack is `7 + strength * 0.9 + level * 0.7`,
so early weapons remain meaningful. Crit chance is capped at 60%. The F–S guild ranks, commission
flow and farming economy are untouched; new weapons cost 140–380 coins or mid-tier materials, which
keeps selling crops and trophies relevant to combat upgrades.

### Weapon styles

`ItemDB.STYLES` defines six profiles: fists, sword, dagger, war axe, spear and bow. A style changes
damage, stamina cost, reach, hit radius, knockback, combo length, crit chance, animation speed and
whether the attack is ranged. The dagger is a fast four-hit flurry with +14% crit; the axe is a slow
two-hit cleave with heavy knockback; the spear outranges every monster; the bow fires `ArrowProjectile`
instances that reuse the same damage pipeline, including crits. Attack durations and hit windows are
divided by the style speed, so a dagger swing genuinely resolves faster rather than just looking fast.

### Movement and feel

Movement uses acceleration and friction instead of setting velocity directly, walk/run playback is
scaled by actual speed so footfalls match motion, and the camera adds a capped look-ahead offset. The
state machine is explicit (idle, move, attack, dodge, hurt, block, dead); attack, dodge and block all
commit for their duration, which removes the old slide-out-of-animation problem. Guarding shuffles
slowly and drains stamina; a 0.2 s parry window after raising the guard negates damage, staggers the
attacker and opens a damage window. Running out of stamina while blocking breaks the guard. Dodging
keeps its i-frames and now leaves a landing dust puff; sprinting kicks up dust on footfalls.

### Visible equipment

The player draws two extra sprite layers: a held weapon (sword, dagger, war axe, spear or bow,
rotated and offset per state and facing) and a shoulder/collar armour layer for leather or iron. Both
come from the existing procedural generators, so no external assets were introduced. Equipment
progression is therefore visible on the character itself, not only in a stat line.

### Monster intelligence

`Enemy` gained ALERT and RETREAT states, a ground telegraph sprite that pulses during wind-ups, and
stuck detection. Monsters now notice the player with a short alert delay, chase with steering that
probes both shoulders and commits to a sidestep when both are blocked, and break off below 30% health
to retreat and regenerate slowly. A `stagger()` hook is what a successful parry calls. Bosses ignore
the retreat rule and instead escalate through three phases at 66% and 33% health; each phase adds
attack choices (slam, charge, quake), and the special attacks end in a longer recovery with 1.5×
damage taken. Phases are monotonic, so healing cannot walk the fight back to an easier pattern set.

### Boss presentation

Entering Gorehorn's clearing now leans the camera in, shakes the ground, roars and holds control until
the dialogue closes; victory holds a zoomed beat before returning control. The HUD boss bar labels the
current phase. The fight is fast but readable: every special attack has a visibly longer wind-up and
leaves an explicit "OPEN" window.

### Save and transaction hardening

Two real edge cases were found and fixed. Loading fell back to the backup only when the primary file
was unreadable; a readable but invalid primary (an interrupted or hand-edited write) refused to load
even with a good backup present. Loading now tries the primary and then the backup, validating each.
More seriously, saving while the primary was corrupt rotated that corrupt file into the backup slot,
destroying the last good generation; rotation now only happens when the current primary is valid.
Validation also rejects negative inventory stacks, non-finite vitals, unknown equipment value types
and malformed attribute blocks, while treating Phase 4 fields as optional so older saves still load
with the starting attributes. `SAVE_VERSION` stays at 2.

### Verification

- **300 checks, 0 failures** (was 206); 67 new Phase 4 checks and 25 extra content checks from the new
  items. Details are in `TEST_REPORT.md`.
- Import, the full headless suite and windowed `--shot --gear/--combat/--boss` captures all completed;
  the four new frames are committed in `docs/screenshots/`.
- A screenshot watchdog was added after one capture run hung with a stale script parse error; shot
  runs now force-quit after 12 s instead of leaving a window alive.
- Not verified: a hand-played pass through parries, combos, the bow, monster pursuit and the boss
  fight; audio feel; controller input; and live difficulty tuning.

## 12. Phase 5 — advanced farming, crafting and economy

### Crop data and growth

`ItemDB.CROPS` is the single source of truth for the nine crops: rice, wheat, potato, carrot,
tomato, cabbage, onion, pumpkin and moonbell. Each entry stores stage count (3–4), seconds per
stage (12–24), seed price, base sell value and the seasons it tolerates. `Game.crop_growth_rate()`
multiplies a base rate by season (1.15 in season, 0.55 out), weather (clear 1.06, rain 0.92, fog
0.82, storm 0.70), soil (`0.78 + soil * 0.25`), compost (1.25), irrigation (1.15) and Green Thumb
(1.10); the Manor greenhouse raises an out-of-season crop back to at least 1.0. A 180-second day is
grouped into eight-day seasons, so a crop planted at the wrong time still grows, just slowly enough
to matter. The HUD shows the season and day.

Harvest quality is a clamped score built from soil, compost, season/greenhouse, hoe tier, Green
Thumb and a random 0.3, minus 0.1 in storms. Below 0.45 is the plain crop, 0.45–0.78 is Fine, and
0.78+ is Prime. Grades are separate item ids (`crop_wheat`, `crop_wheat_fine`,
`crop_wheat_prime`), which keeps the existing inventory, shop, recipe and save code unchanged while
still letting quality carry a real price and order premium. `farm_plot.gd` owns the visual stage,
growth bar, fertilizer sprite and the expansion lock; plots now persist soil and fertilizer as
optional fields.

### Land and tools

The field keeps its original 14 plots and adds 14 southern plots (rows 48/49) for 450 coins, gated
by `Game.farm_expansion`. Locked plots are visible but report "Land not cleared" instead of
accepting a seed. `Game.TOOL_TIERS` defines hoe, axe, pickaxe, fishing and watering-can ladders;
`tool_power()` feeds both resource-node damage and crop quality. Iron and steel tools are forge
recipes, so the crafting loop is what unlocks the faster farming and gathering loop.

### Gathering, foraging and fishing

`ResourceNode` now supports trees, rocks, fibre bushes and herb patches, each with node health, a
respawn timer (95/75/45/38 s), a tool requirement and a base/fine drop pair. Tool tier adds damage
and raises the fine-material chance; a depleted node hides its art and collision until it regrows.
Foraging herbs is a new no-tool node that also supplies the kitchen. `FishingSpot` adds four pond
interaction points with a per-weather catch table, a rod-tier upgrade roll, a short cooldown and a
"Cast line" prompt. Chopping, mining, fishing and foraging all play a swing plus their own SFX.

### Crafting and production

There are 30 recipes, split across three station ids: `workbench` (17), `kitchen` (5) and `forge`
(8). Recipes carry a crafting-level gate; crafting XP is awarded per craft and levels up through a
simple threshold, and the kitchen/forge panels show the current level and progress. The conversion
chain is deliberate: logs → firewood/planks, wheat → flour, compost from fibre and soil, feed from
wheat and fibre, then bread/stew/soup/pie/tea from crops, fish and flour. The forge consumes ore and
ingots for the tool ladder, iron armour and the steel weapons. Every craft validates station,
level, materials and output space before mutating state, so a failed craft cannot eat ingredients.

### Village economy

`VillageMarket` is a pure-data helper (no nodes), which is why the economy can be tested headlessly.
Rafi's stock is a per-item ceiling, refilled each day by 60% of the missing amount so a buying spree
leaves the stall thin. Supply/demand "heat" is capped at −0.35…+0.45, moves +0.018 per item bought
and −0.028 per item sold, and halves each day; it raises buy prices by the full heat and lowers sell
prices by 70% of it. Two daily orders are seeded from the day number, pay 1.55× base value and ask
for crops, fish, animal goods or crafted food, which gives quality grades and the kitchen a market.
Buying checks stock and coins, selling checks inventory, and every trade records income or expense
in the ledger shown in the home panel. The existing supply contract still runs alongside them.

### Property and livestock

`HOUSES` defines Camp, Cottage (350), Farmhouse (900) and Manor (1800) with 30/60/100/160 storage;
the Manor also enables the greenhouse. `Game.deposit_item`/`withdraw_item` enforce capacity and
never create or duplicate stacks, and the home panel exposes per-item Store/Take buttons. The south
field, coop (260) and barn (480) are one-time purchases. Chickens (90, coop, cap 4), cows (320,
barn, cap 2) and goats (240, barn, cap 3) are stored as `{id, kind, fed, ready}` dictionaries;
`feed_animals()` consumes one feed per hungry animal, `_tick_livestock()` turns "fed" into "ready"
at midnight, and `collect_animal_produce()` moves eggs, milk or cheese into the satchel. `AnimalPen`
rebuilds its sprites from that list, so the pens and the save cannot drift apart.

### Interfaces

`home_panel.gd` is new: house upgrade, land, buildings, livestock buy/feed/collect, storage and
today/yesterday books. `shop_panel.gd` shows stock, buy and sell prices, held counts and affordable
quantities; buy/sell buttons disable correctly and every action re-reads the market. `craft_panel.gd`
shows station, level, XP to next level, ingredient counts in red/green and unlock text for gated
recipes. `inventory_panel.gd` groups items by category and shows values and equipment actions. The
HUD now includes the season; the farm prompt/growth bar reports the crop's next stage.

### Save compatibility and verification

`SAVE_VERSION` remains 2. New fields (soil, fertilizer, storage, livestock, market stock/heat,
ledger, orders, house level, farm expansion, buildings, craft XP) are written on save and treated
as optional on load, so pre-Phase-5 saves still open with defaults. Validation rejects negative
stacks, negative coins, unknown house levels and malformed livestock entries; a corrupt primary
still falls back to the backup before anything is rotated.

- **630 checks, 0 failures** (was 300): 171 Phase 5 checks, 14 input-driven combat checks and
  updated world/content counts. Details are in `TEST_REPORT.md`.
- Headless boot for 180 frames, the full suite, import and the `--shot --market/--home/--craft/
  --farm` captures all completed; the four new frames are in `docs/screenshots/`.
- The captures are direct viewport screenshots of a prepared demo state (coins, crops, animals and
  ledger), not mock-ups, and were inspected for clipped text and missing sprites; the kitchen and
  home layouts were adjusted after that inspection.
- Not verified: a hand-played multi-season farm, the feel of the economy's difficulty curve, audio
  mixing of the new SFX, controller input, and long-run balance. The automated farming-to-market
  cycle proves the arithmetic and state transitions, not that the pacing is fun.

## 13. Phase 6 — Adventurers' guild, quests and RPG progression

### Data and the rank model

`src/core/quest_db.gd` collects the Phase 6 static data: seven rank definitions, nine story quests,
twelve dailies, six weeklies, four hidden quests, three dungeons, a chest-loot table, sixteen
achievements, seven titles, three adventurers with schedules and lines, eight rumors and three
secrets. Keeping it in one `const` file means the quest board, guild panel, HUD and tests all read
the same source and a new contract needs no scene changes.

Rank is deliberately not a renown counter. `guild_xp` is renown, and renown alone only makes a
rank *eligible*; `Game.guild_rank` changes only when `complete_rank_exam()` certifies a practical
trial. The eligibility checklist also requires completed quests, character level and gear score
(the summed value of equipped weapon and armour), so a farm-only player cannot buy their way to
A rank. Two pre-existing expansion assertions that expected renown to promote a rank were rewritten
to assert the opposite, with the new exam checks covering promotion. A trial stores its target kind
and kill count in `Game.exam`; the world spawns that monster by the guild, and player death or
abandoning clears the trial. `rank_changed` drives the world's rank-exam cleanup and the HUD.

### Quest board and lifecycle

The board is rebuilt deterministically from the day number: main quests are offered for the next
unmet prerequisite and current rank (at most two at once), three dailies are drawn from a rank-
filtered pool with a seeded shuffle, two weeklies are drawn per seven-day `quest_week`, and hidden
quests appear only after their secret is discovered. `accept_quest` re-validates the offer, the
three-contract cap, duplicate and completed ids, and rank; `turn_in_quest` consumes delivery
goods, pays title- and reputation-scaled coins, adds renown/XP/reputation, records the completion
and refreshes the board. Cancelling removes the contract, records `quests_cancelled` and loses
reputation, so re-rolling for a better daily has a cost.

Objectives are handled by the existing state: hunts count through `register_kill`, `travel` sets an
escort follower with a region-delivery objective, `explore` counts region visits, `clear` reads the
dungeon completion flag, and `defend` uses the emergency contract created by
`start_defense_event()`. That contract is appended directly (it bypasses the three-slot and board
gates), tracks raider kills through `note_defense_kill()`, and is turn-inable at any rank. Midnight
rollover refreshes dailies/weeklies but never deletes an accepted contract, preserving the Phase 3
midnight regression.

### Dungeons

`dungeon_layout.gd` is pure data generation: a 41 × 27 grid, six 9 × 6 rooms in two rows, three-tile
gaps, L-corridors between consecutive rooms, an extra final corridor and, if needed, a carved exit
room. Every layout is seeded by the dungeon id plus the player's day, so retrying the same day gives
the same map while a new day gives a new one. The generator records the entrance, exit, room rects,
miniboss cell and chest cells; the tests flood-fill the walkable grid to prove the exit and every
room are reachable, which is the direct guard against the requested progression softlock. If a
chest or exit room came out unreachable, the room set could not be completed, but the layout always
keeps the exit corridor open and the dungeon scene additionally respawns the player at the entrance
rather than a checkpoint.

`dungeon.tscn` draws the layout into two `TileMapLayer`s (stone floor with per-cell variants, a
darker wall layer), adds wall and border collision, a player light and braziers, then spawns the
dungeon's three enemy kinds, chests (one rare in the last room), spike traps with a cooldown, the
miniboss with a name banner and the exit sigil. Chest state, cleared day, runs and miniboss state live
in `Game.dungeon_state`, so a half-cleared run survives save/load and chests cannot be farmed twice.
Completion pays the definition's coins, XP and renown plus its rare material; `dungeon_respawn_ready`
compares the cleared day against the definition's 2–4 day timer and re-arms enemies and chests when
the player re-enters.

### Guild hall, UI and living world

`guild_hall.tscn` is a separate interior with a reception counter, guildmaster station, quest board,
quartermaster, benches, six NPCs and a door back to the village. The ID card panel reads only game
state: rank and title, completed quests, renown, gear score, achievements, titles, regional
reputation, rival standing and the next promotion checklist with ticks. Quest rows show objective
progress, coin/XP/renown/reputation previews and a difficulty blurb per rank; buttons disable when
the player is not eligible. The HUD adds a three-line contract tracker and suppresses the old
single-objective banner while contracts are active, because both were showing the same instruction.

The world gains four expedition anchors (cave mouth, ruin arch, barrow gate, shrine/reeds), with
the first three entering dungeons and the last two granting secrets and hidden quests. Rin, Sable and
Bram are regular NPCs with a four-point daily schedule (`tick_schedule` moves them between guild,
plaza, market and pond), personality-flavored lines, rank-aware rival lines and rumor text. The
rival ladder is a persisted dictionary of their renown and contract count, ticked at midnight, so
the player is not the only one progressing. Achievements are checked from the existing stat counters;
titles are equipped in the satchel and apply real coin or dungeon-loot multipliers; reputation is
per region and adds a small coin bonus at turn-in.

### Content and balance

Thirteen enemy types were added by reusing existing sprite sheets with a per-type scale and tint
(`_sprite_scale`/`_sprite_tint` applied as `self_modulate`, so hit-flash still works): cave slime,
cave bat, goblin archer, cave guardian, ruin sentinel, ruin wraith, ogre brute, barrow wraith, storm
champion, dungeon warden, Thunder Herald, world-breaker and exam champion. They drop seven new
materials (slime gel, cave crystal, ogre horn, beast hide, ruins tablet, wraith essence, ancient
relic) used by six new recipes and six rare equipment pieces. The economy is not inflated by quest
payouts alone: a 32-day headless simulation harvests, sells and rebuys seeds with the real market
helpers and asserts bounded coins, a balanced ledger and no negative stacks. This is arithmetic
validation, not a fun-pass.

### Save compatibility and verification

`SAVE_VERSION` stays at 2. Every Phase 6 field (guild rank/renown, quests, board, completed ids,
exam, achievements, titles, reputation, dungeon state, stats, secrets, rival, pending defense,
visited regions, escort) is written when present and treated as optional on load, with explicit
sanitizers for rank range, quest ids, stat counters, reputation regions and dungeon chest ids. The
tests load a save stripped of all Phase 6 fields and assert rank F defaults, then write invalid rank,
unknown quest and negative-stat payloads and assert each is rejected without disturbing the live run.

- **1,227 checks, 0 failures** (was 630): 552 Phase 6 checks plus the new world anchors and
  adventurer checks. Details are in `TEST_REPORT.md`.
- Full headless suite, import, headless boot and four windowed captures completed. Captures are
  direct viewport screenshots of a seeded demo state and were inspected; the guild reward labels
  were re-wrapped and the dungeon camera re-framed after the first pass.
- Not verified: a hand-played quest chain, rank trial or dungeon clear; the feel of dungeon combat
  and respawn pacing; schedules observed across a full day; and whether the multi-season economy
  remains interesting rather than merely bounded.

## 14. Phase 7 — world expansion, isekai storyline and immersion

### Data first, scenes second

The whole phase hangs off `src/core/story_db.gd`, a static description of the seven chapters and
their cinematic beats, three powers, seven regions with terrain/tint/props/monsters/resources/
weather/music, gates, twelve lore entries (three of them inscriptions), four festivals and six
relationship profiles. `Game` owns only what the player has done: chapter, seen chapters, discovered
regions, waystones, lore, powers and cooldowns, relationship points and festivals seen. Because the
data is static, saves can always be validated against it, and the tests can walk every chapter and
region without loading a scene.

### One region builder instead of five custom maps

`RegionBuilder` produces a 48 × 34 map from a zone recipe (swamp, frost, ember, ruins, city):
borders, a trail from the spawn to a landmark, layered ground/overlay painting with per-zone tiles,
water collision, prop scatter, resource nodes, monster spots and named anchors (waystone, exit,
spawn, lore, secret, puzzle, region). `region.gd` then wires the same HUD, dialogue, inventory,
weather, music, map, journal and cutscene as the village, plus the region's stations: waystone
discovery, an exit road, a lore stone, a hidden hollow, and the three-rune pillar puzzle in the
ruins. The five playable regions therefore differ by recipe, palette, props, monsters, weather and
sound rather than by hand-placed rooms; this was the deliberate answer to "complete a smaller number
of polished regions rather than empty maps".

### Cinematics that cannot trap the player

`Cutscene` interprets beat dictionaries: `line` (speaker, portrait, expression, typewriter text),
`narrator`, `banner`, `fade`, `flash`, `shake`, `sfx`, `wait`, `camera`, `weather`, `music`,
`power`, `heartbeat` and `chapter`. Every cinematic saves and restores `player.controllable`, and
`_exit_tree` does the same, so a scene change mid-scene cannot leave input locked. Skipping now
finishes the scene immediately (`_aborted`) instead of waiting out the current hold; this was found
by the new skip regression, which initially left control false for the length of a five-second
beat. The prologue was rebuilt on the same engine: city card with rain and Ken Burns drift, the
poverty captions, strike flash and shake, a blackout with heartbeat, the forest awakening, and then
chapter 1's beats, all skippable with Space/Esc/E.

### Powers, relationships and festivals

Powers are data-driven and deliberately modest: Static Spark (chapter 2), Storm Sight (4) and
Thunder Step (6) cost stamina, cool down in in-game minutes on the day clock, and deal
`base + level × 0.8`. `use_power` refuses rather than going negative and reports the reason, which
the player turns into a message. Relationships store points per person, capped at 100, with four
tiers; `greet` is once per day, `gift` consumes one item and doubles liked items, and the world
appends level-specific lines after the usual conversation. Talukdar's tier adds XP, Rafi's
reduces buy prices to 97/94/90%, and the four festivals add renown, a market discount, crop prices
or gift value for their day.

### Bugs found and fixed while verifying

- `Game.region_discovered` was both a signal and a function, which is a parse error; the query
  became `region_known`.
- `var expected := [2, 0, 1][_puzzle_step]` cannot infer a type; annotated as `int`.
- In this engine build `String()` throws when handed a boxed String from an untyped Array or a
  `titles[0]`-style lookup. Save sanitizers now use `str()` for list elements; the failure only
  appeared with a deliberately corrupted payload, which is exactly the case sanitizers exist for.
- Region chapter advancement was firing a cutscene behind the guild board and stealing control from
  the panel tests; chapter 3/5/6 advances are now silent milestones, while 2, 4 and 7 keep their
  cinematics. `_advance_chapter_to` is guarded against double triggers.
- The HUD wallet was a fixed position and its new chapter line pushed off screen; it is now
  anchored to the top-right. The map and journal labels wrap instead of stretching their panels past
  the viewport, and Emberfall's ash reuses the snow emitter with a warm tint because the weather
  system has no ash mode.

### Verification

- **1,833 checks, 0 failures** (was 1,227): 585 catalogue/gameplay Phase 7 checks plus six festival
  bonus checks, on top of the preserved Phase 6 suite. `RESULT: PASS`, no `SCRIPT ERROR` and no
  leak lines.
- Clean `--import`, headless boot of the main scene, and a headless boot of `region.tscn` in all
  five regions (with `--region=`) with no errors.
- Nine windowed captures were taken from staged states and inspected: prologue card, village with
  the chapter tracker, all five regions, world map and journal. The first pass exposed the clipped
  wallet and stretched panels above, which were fixed and re-captured.
- Not verified: a hand-played chapter 1–7 run, region pacing on foot, the cinematics watched in
  motion (still captures only), and whether the storm powers feel balanced against weapons in real
  fights.

## 15. Phase 8 — audio repair and quality

### The distortion was measurable, not subjective

`Audio` created one `AudioStreamPlayer` per sound and every player used the default bus, so music,
ambience and every hit were summed on an unmodified Master with no limiter and no per-bus trim. A
windowed probe (`-- --audio-probe`) sampled `AudioServer.get_bus_peak_volume_left_db()` during
staged scenarios and proved it: a boss pile-up (music + rain + thunder + boss roar + eight hits in
one frame) peaked at **+0.72 dBFS**, i.e. hard clipping. Combat bursts reached −2.26 dBFS and a
farming + UI burst −5.78 dBFS, with only one bus in the project.

The WAVs themselves were clean: `tools/audio_audit.py` found zero clipped samples and no DC offset
across all 45 files. Two source-level problems contributed as well. Imported WAVs were silently
compressed to QOA (`compress/mode=2`) on import, which adds coding noise to exactly the noisy beds
that sound like hiss, and every music/ambience loop was generated with a fade-in/fade-out, so the
loop point dropped to silence and back once per cycle. The village bed was raw full-band noise
bursts at up to 0.2 amplitude with a 150-burst density: broadband ticks read as crackle/static.

### What changed

- `audio.gd` now builds Music, SFX, Ambience and UI buses that send to Master, applies a static
  trim per bus (−4 / −3 / −9 / −6 dB) under the player's own volume, and installs an
  `AudioEffectHardLimiter` with a −1 dBFS ceiling on Master. (The legacy `AudioEffectLimiter` was
  tried first; it reports its own ceiling back through the bus peak meter and made the probe
  meaningless, so the modern hard limiter is used.)
- Music and ambience each own two players and crossfade: the outgoing voice fades to −80 dB and is
  stopped only after the fade completes, and the previous `Tween` is killed before a new one starts.
  The stop/restart path is gone, so changing region or weather no longer cuts a stream.
- Effect playback: 10 effect voices, 4 interface voices, at most 3 concurrent copies of one sound,
  a 35 ms minimum gap per sound, and a new request is dropped when the pool is full rather than
  stealing a voice mid-decay. Interface sounds (`ui_*`) route to the UI bus, everything else to SFX.
- Loop points are computed from the PCM frame count (`data.size() / 2` for mono 16-bit) instead of
  `get_length() * mix_rate`, so the seam lands on the exact last frame.
- The generators run at 44.1 kHz and use a new `loopify()` helper: the tail is crossfaded into the
  head and dropped, so the first and last sample continue the same waveform. All baked fades at
  music and ambience loop ends were replaced with it. The village fire bed was rebuilt with 90
  band-limited (≈300–2500 Hz) ticks at 0.03–0.10 amplitude over a low ember rumble, instead of 150
  full-band bursts up to 0.2.
- All 45 WAV imports were switched from QOA to uncompressed PCM, so what the tests audit is what
  the mixer plays.
- Settings gained Master, Ambience and Interface volumes plus five independent mute flags. `Game`
  keeps the old defaults (music 35%, effects 50%) and the old `audio/music` and `audio/sfx` keys,
  so existing `settings.cfg` files load unchanged and only the new keys fall back to their defaults.
  The panel is one row per bus: percentage label, slider and mute checkbox.

### Measurements after the fix

Windowed probe at the shipped defaults (48 kHz mixer, five buses):

| Scenario | Before | After |
| --- | --- | --- |
| Village bed | −39.44 | −21.93 |
| Storm + rain + thunder | −20.70 | −9.92 |
| Combat burst | −2.26 | −4.03 |
| Boss pile-up | **+0.72** | −4.81 |
| Farming + UI | −5.78 | −2.71 |
| Sustained stress (40 hits + thunder + rain + boss music) | n/a | −4.06 |
| Same pile-up with the limiter bypassed | n/a | −2.90 |

Peaks are bus peaks in dBFS; nothing reaches the limiter ceiling in normal play. Effect voices stay
between 1 and 7 during the stress run instead of stacking without bound. Asset audit after
regeneration: 45/45 files at 44.1 kHz 16-bit mono, zero clipped samples, loudest peak −0.92 dBFS,
worst loop seam 0.030 (a 3 % step, below the bed's RMS), largest ambience level dip 13.6 dB (wind
gusts, not a fade).

### Verification

- **2,090 checks, 0 failures** (was 1,833): 245 audio checks covering the bus graph and sends, the
  limiter and its ceiling, the four bus assignments, two crossfade voices, routing, voice caps,
  per-bus trims, mute isolation, loop mode/end and PCM format, the settings panel contents, new
  settings defaults/round-trips/legacy-file preservation, and the asset manifest.
- Clean `--import`, headless boot, windowed boot, and the windowed `--audio-probe` run all exit 0
  with no script errors. The forced `--quit-after` boot prints the known two-object audio teardown
  warning because it bypasses the graceful quit path; the normal quit path and the probe (which
  call `Audio.shutdown()` and wait a frame) do not leak.
- Not verified: nobody listened to the game. The repair is measured (peaks, clipping, seams, dips,
  QOA removal) but the final judgement of how the new crackle and the limiter sound needs a human
  listening pass.

## 16. Phase 7.1 — complete audio engine reconstruction

### From four buses to a category mixer

Phase 8 stopped the clipping, but a single effects bus could not separate combat hits from
footsteps or weather, and one footstep sample set played on every surface. The mixer now creates
nine buses — Master, Music, Ambience, SFX, Combat, Footsteps, Weather, UI and Cinematics — each
sending to Master with its own static trim (Music −4, Ambience −9, SFX −3, Combat −6.5, Footsteps
−9, Weather −9, UI −6, Cinematics −3 dB). Master carries a compressor that is bypassed unless Night
mode is on, then a hard limiter at −1 dBFS.

`bus_for_sound()` owns the mapping: `ui_*` → UI, `footstep_*` → Footsteps, `cine_*` → Cinematics,
a combat list (`hit_flesh`, `whiff`, `dodge`, `boss_*`, `spark`, …) → Combat, weather names →
Weather, everything else → SFX. The one-shot pool of ten switches `p.bus` per shot, so a combat hit
follows the Combat slider while a door creak follows SFX. A separate four-voice footstep pool and a
four-voice UI pool keep those categories from starving critical combat audio.

### Music and transitions

Two music voices crossfade; the outgoing voice is stopped only after the fade finishes and the
previous tween is killed before a new transition starts. `play_music` now takes a priority: a
cutscene or boss theme cannot be replaced by a village theme requested a frame later, and
`release_music_priority()` hands control back on finish. Requesting the already-playing track is a
no-op. Ambience uses the same two-voice pattern.

### Cleanup, positional audio and footsteps

`clear_scene_audio()` runs when a world, region or dungeon starts: effect, interface, footstep and
positional voices from the previous scene are stopped, while music and ambience crossfade. Six
`AudioStreamPlayer2D` voices provide idempotent looping emitters; the plaza campfire (210 px) and
the pond (200 px) use them today, with attenuation 1.2 and a bounded pool so dense scenes cannot
spawn unlimited 2D players.

Footsteps are chosen from the region and weather (`grass`, `wet`, `snow`, `stone`), with three
synthesized variants per surface and a fallback to the original three samples when a surface has no
assets. The movement timer only runs in free movement, so steps cannot play while dialogue locks
the player.

### Assets and loop quality

All 68 WAVs were regenerated at 44.1 kHz: seven surface footstep sets (3 variants each), a
positional campfire bed and a pond/stream bed, on top of the Phase 8 material. `loopify()` now
crossfades the tail into the head and then applies a 4 ms de-click notch at both splice sides; the
worst loop seam fell from 0.208 (rain) to **0.0000** across every music and ambience file. The
village fire keeps the Phase 8 band-limited ember treatment, with a separate insect-free campfire
bed for positional use.

### Settings and diagnostics

Settings grew to nine category volumes plus per-bus mutes, a true Mute All (master mute, so
per-bus choices survive), Night mode (compressor enabled on Master) and Reset. The panel is two
compact columns so all nine categories fit 640×360 without scrolling. Older files are migrated:
`audio/environment` falls back to `audio/ambience`, and `save_settings` writes both keys as a
mirror. Every value that existed before this phase is preserved.

The diagnostics overlay (`--audio-diag` or F10 in a debug build) reports driver, mix rate, buses,
current music/ambience, transition state, active/positional voices, pool use, per-bus peak and
mute/level state, and offers six category previews plus isolation. A release export never creates
it.

### Bugs found and fixed while verifying

- The settings panel's first draft used a scrolling single column; nine rows overflowed the
  360 px viewport and cut the Weather row in half. It was rebuilt as two columns.
- The diagnostics overlay spawned visible in debug builds and covered the settings capture. It now
  starts hidden unless `--audio-diag` is passed.
- `clear_positional()` alone left one-shot effects and footsteps playing across a scene change;
  the new `clear_scene_audio()` stops those pools too.
- A surface-footstep draft used `+=` on a shorter buffer and crashed the generator; it now places
  the splash at an offset. The wet splash also had to be band-limited to avoid the crunchy
  full-band click the original fire bed suffered from.
- Cutscene skips left the cinematic heartbeat running; `finish()` now stops Cinematics voices when
  the scene was skipped and releases music priority.

### Verification

- **2,244 checks, 0 failures** (was 2,090): 392 audio checks, including the nine-bus graph and
  sends, limiter/compressor configuration, per-category routing, pool bounds and routing, music
  priority, scene cleanup, mute isolation, Night mode toggling, positional pool/attenuation,
  missing-file handling, surface fallbacks, the two-column settings panel, new settings
  round-trips, legacy ambience migration, diagnostics summary fields and the 68-file manifest.
- Windowed probe at shipped defaults: village −27.06, storm −10.96, combat −4.79, boss −3.41,
  farming+UI −3.62, positional fire −18.21, footsteps −17.47, sustained stress −4.56 dBFS; the raw
  (limiter-bypassed) boss pile-up is −2.24 dBFS, so no scenario clips. Peak voices stay ≤ 7.
- Clean import, headless boot, windowed boot, settings capture and probe all exit 0 without script
  errors.
- Not verified: a human listening pass. The checklist lives in `AUDIO_SYSTEM.md`.

## 17. Repository state

- Generated assets are committed (they are small and required to run).
- `.tools/` (Godot binaries, QA screenshots), `.godot/` and Python caches are ignored.
- `tests/test_runner.tscn` is the supported entry point for automated checks.
- The project is ready to open in Godot 4.7 and play with the controls in `README.md`.


## 18. Phase 7.2 — critical opening repair and full-game audit

Date: 4 December 2026. Branch `phase-7.2/full-game-repair`, created from the
verified `phase-7.1/audio-overhaul` head `220a7cd`. `main` was not touched.

### The defect

The player-reported opening was not a text problem. Four systems combined to
produce it:

1. `prologue.gd` set `intro_done = true` when it finished, so `world.gd` skipped
   the entire forest introduction.
2. Talukdar was a static `Npc` at `(72, 46)` with no route or escort state.
3. A goblin spawned at `(73, 47)`, 143 px from the awakening, inside its 185 px
   detection range.
4. `WorldBuilder` scattered vegetation before marking spawn clearings, so trees
   could canopy over the clearing, and enemies ignored dialogue locks.

### Repairs

- New `EscortGuide` (`src/world/escort_guide.gd` and `.tscn`): route on the
  painted road, 88 px/s walk, 150 px wait / 112 px resume distances, two
  checkpoints, facing and walk/idle animation, a name label, a gold objective
  marker, failure recovery, and an `arrived` signal.
- The prologue now hands off with `intro_done = false`. The world greets the
  player, starts the escort and returns control. Old saves that already have
  `intro_done` but not `village_reached` resume the escort from the nearest road
  point instead of replaying the intro.
- Monsters near the awakening and the escort road spawn passive. They patrol and
  can be attacked, wake when damaged, and normal aggression is restored on
  arrival. `Enemy._hunting_allowed()` also stops any monster from attacking a
  player who cannot act.
- `WorldBuilder` now fills a reserved mask before scattering: the awakening
  clearing, village thresholds and a three-tile corridor along the road. Trees
  whose two-tile canopy would overlap a reserved cell are refused.
- Tutorial objectives advance from real events (`FarmPlot.tended`,
  `ResourceNode.gathered`, the daily ledger) through a monotonic
  `tutorial_step`, so out-of-order play never rewinds an instruction.
- `HUD.set_guide_hint()` draws an edge chevron when the guide leaves the view.
- `_ensure_control()` releases a movement lock that nothing owns after two
  seconds; it is a net, not a replacement for correct unlocks.
- A windowed `--perf-probe` measures frame pacing, nodes and memory.

### Verification

Clean import, 2,271 checks with 0 failures, headless and windowed boots, and
three inspected captures (`phase72_awakening`, `phase72_escort`,
`phase72_arrival`). The `phase72` stage walks the player to the village with real
movement input. Measured windowed sample: 600 frames in 4.17 s, average 6.94 ms,
95th percentile 8.27 ms, 4,552 nodes, 74.7 MB static memory, nine monsters.

### Limits

No human play session, no full continuous new-game-to-commission input run, no
low-end hardware benchmark. The escort stops at the village threshold because the
plaza is dense with market props. These are documented in `FULL_GAME_AUDIT.md`,
`E2E_TEST_REPORT.md` and `PERFORMANCE_REPORT.md`.


## 19. Phase 8 — immersion polish within the verified base

Date: 4 December 2026. Branch `phase-8/immersion-polish`, created from the
verified `phase-7.2/full-game-repair` head `31f8f92`. Phase 7.2 acceptance checks
were confirmed first; `main` was not touched.

### Delivered

- **Accessibility settings.** `Game.reduce_shake` and `Game.reduce_flashes` are
  saved under an `accessibility` section of the settings file, default off, and
  exposed as "Less shake" / "Fewer flashes" in the settings panel next to
  Fullscreen. `ShakeCamera.shake()` scales trauma to 35%, `Router.flash()` dims
  the overlay to 35% alpha. Neither option changes damage, timing or content.
- **Read-only diagnostics overlay.** `src/ui/game_diagnostics.gd`, toggled with
  F11, created only in a debug build or with `--diag`. It reports scene, player
  position and tile, state and health, chapter, objective, tutorial step, escort
  leg and distance, movement locks, enemy and node counts, FPS, process time,
  memory, video memory, master bus peak and the last notification. There are no
  teleports, grants or chapter skips.
- **Contextual mentor.** Talukdar's lines now branch on whether the escort is
  active, the raid, guild rank, hour and weather, and mention the first harvest
  once the tutorial has progressed. The same call still serves the pre-raid and
  post-raid states.
- **A living villager.** Mitu walks a six-point plaza routine in daylight, at
  26 px/s, and pauses whenever the player is in dialogue or a chapter scene so
  she cannot walk through a mandatory conversation.

### Deliberately not attempted

- Full villager schedules for every NPC: Rahima, Rafi, Karim and Lina anchor
  interaction volumes (market, notice board, guild desk), and moving them would
  move those services. They remain stationary by design.
- Relationship scenes, festival mini-games, new dungeons, controller support and
  a bespoke capital interior are roadmap items, not part of this pass.
- Positional audio beyond the campfire and pond: no suitable loop asset exists
  for the forge, and generating one without a listening pass would be churn.

### Verification

2,289 checks with 0 failures; clean import; the settings and diagnostics frames
were inspected; the windowed probe was re-run (6.94 ms average, 4,558 nodes).
No human play session was performed. See `PERFORMANCE_REPORT.md` and
`MANUAL_PLAYTEST_CHECKLIST.md` for what remains unverified.
