# Thunder Clapping

A 2D pixel-art fantasy life-and-adventure RPG made with **Godot 4** and typed GDScript.

Ashraful is an unemployed master's graduate who has run out of options. One stormy night a
lightning bolt strikes him beside a road. He wakes in an unfamiliar forest, is found by a farmer
called Talukdar, and is carried to the remote village of **Ashmara**. There he learns to farm,
chop wood, trade, and eventually to fight — first to defend the village from a goblin raid, then
as a commissioned adventurer of the guild.

The forest, village, farm and boss clearing form one continuous outdoor map with an elevated,
Pokémon-style camera. The Adventurers' Guild hall and the three dungeons are separate interiors
entered through the hall door and the cave mouth, ruin arch and barrow gate.

## Requirements

- **Godot 4.7** (developed and tested with 4.7.2-stable, GL Compatibility renderer).
- Windows was the primary target; the project itself is platform-neutral.
- No external assets or plugins are required to play.

## Running

```bash
# from the project root, with Godot on PATH
godot --path .

# or open project.godot in the Godot editor and press F5
```

The game boots to the title menu. **New Game** starts the intro; a save file enables **Continue**.

## Controls

| Action | Keys |
| --- | --- |
| Move | `W A S D` / arrow keys |
| Sprint | `Shift` (drains stamina) |
| Light attack | `J` |
| Heavy attack | `K` |
| Dodge (i-frames) | `Space` |
| Block / parry | `L` (hold; tap just before a hit to parry) |
| Interact / talk / use | `E` |
| Inventory | `I` or `Tab` |
| World map / fast travel | `M` |
| Story journal | `N` |
| Storm power | `Q` (once the campaign unlocks one) |
| Pause menu | `Esc` |
| Quick save / load | `F5` / `F9` |

Panels (shop, crafting, guild, notices, inventory) are mouse- and keyboard-navigable; `Esc` closes
the top panel.

## What is in the build

- Continuous 80 × 56 tile world: forest, village of Ashmara, farm field, guild hall façade,
  eastern woods with a boss clearing.
- Cinematic prologue rebuilt for Phase 7: the last street night in a pixel city, a month of
  unemployment and begging, the strike, a blackout with thunder and heartbeat, and the forest
  awakening where Talukdar finds him. Skippable, with letterboxing, portraits, fades and weather.
- Guided opening: Talukdar stands beside Ashraful in the clearing, greets him by name, then walks
  the road to Ashmara at a pace the player can follow. He waits when you fall behind, pauses at
  two checkpoints, faces you when he speaks, carries a name label and a gold marker, and the HUD
  points to him when he leaves the frame. Monsters near the awakening and the road are passive
  until the escort ends; the shift to normal danger happens on arrival.
- Seven-chapter campaign (The Man Who Fell from the Sky → The Mystery of the Thunder) driven by
  real milestones: village work, first harvest, the raid, guild registration, first contract,
  regional travel and the three storm inscriptions. Chapters gate roads, powers and rewards and
  never re-pay.
- Five new playable regions plus the capital: Mistwood Swamp (fog, reeds, mire toads), Frostveil
  Mountains (snowfall, ice spires, frost wolves and giants), Emberfall Valley (ash fall, ember
  rocks, magma brutes), the Forgotten Ruins (rune pillar puzzle, stone choir) and Stormhold, the
  capital (city gates, banners, lanterns, no wilderness spawns). Each has its own monsters,
  gatherables, music, ambience, weather and lore, and each is generated from one parameterised
  region scene so no map is an empty shell.
- Exploration: world map with discovery and waystones, fast travel gated by chapter/rank, five
  regional roads, hidden hollows, a three-rune puzzle, books/journals/inscriptions and a story
  journal that only reveals what has been reached.
- Lightning powers: Static Spark (chapter 2), Storm Sight (chapter 4) and Thunder Step (chapter 6).
  They cost stamina, cool down in in-game minutes and scale gently with level, so a good weapon
  stays competitive.
- Living NPCs: six relationship profiles with four trust levels, daily greetings, gifts (liked
  items count double), level-specific dialogue, Talukdar as mentor with an XP bonus, Rafi's
  90–97% friendship discount and four seasonal village festivals with real bonuses.
- Farming: nine crops (rice, wheat, potato, carrot, tomato, cabbage, onion, pumpkin and moonbell),
  each with its own seed price, stage count and seasons. Till, plant, water, fertilize and harvest;
  soil quality, compost, irrigation, hoe tier and Green Thumb change growth speed, while season,
  weather and tool tier roll each harvest into plain, Fine or Prime grades. The original 14 plots
  are joined by 14 southern plots bought for 450 coins.
- Gathering: trees, rocks, fibre bushes and herb patches, each with node health and a respawn
  timer; iron and steel tools speed gathering and improve fine-material odds, and four pond spots
  yield fish by weather and rod tier. Chopping, mining, fishing and foraging have their own swing
  animation and sound.
- Crafting: 30 recipes across the workbench, kitchen and forge. Logs split into firewood and
  planks, wheat mills into flour, crops cook into bread, stew, soup, pie and tea, and the forge
  smelts ingots and upgrades hoes, axes, pickaxes, rods and weapons. Recipes unlock with crafting
  XP earned by making things.
- Economy: Rafi's stall has finite stock that restocks by 60% of the gap each day, supply/demand
  heat that raises buy prices and lowers sell prices, two rotating daily orders and the existing
  supply contract. Every purchase and sale is atomic; the home panel keeps a daily income and
  expense ledger.
- Property: four house tiers (Camp, Cottage, Farmhouse, Manor) with 30–160 storage, a purchasable
  south field, a coop and barn, and chickens, cows and goats that must be fed before they produce
  eggs, milk and cheese. The Manor adds a greenhouse that ignores season.
- Interfaces: merchant, kitchen/forge/workbench, inventory, home/ledger and HUD screens show
  stock, prices, growth progress, recipe requirements, storage and the day's earnings.
- Equipment slots for weapon and armour, defence that reduces incoming damage, and monster loot
  (goblin fangs, slime gel, ogre horns, Gorehorn's trophy).
- Combat: light/heavy combos, stamina, dodge i-frames, hit-stop, screen shake, damage numbers,
  enemy wind-ups, health bars; goblins, slimes, ogres, the boss **Gorehorn**, and Phase 6's cave
  slimes, bats, goblin archers, ruin sentinels, wraiths, ogre brutes, storm champions, dungeon
  wardens and the Thunder Herald.
- Progression: XP and levels, five attributes and four unlockable skills, guild renown with
  **F → E → D → C → B → A → S** ranks, monster-kill tracking, achievements, titles and regional
  reputation.
- Adventurers' guild: Receptionist Lina handles registration at the hall and keeps the old
  five-commission board running (one active at a time).
- Guild hall interior: a walk-in hall with reception, the guildmaster's station, quest board,
  quartermaster and three adventurer NPCs. The personal ID card shows rank, missions, renown,
  reputation, achievements, titles and the next promotion checklist. Rank is certified, not
  bought: each trial spawns a real exam monster outside the hall and must be won without dying.
- Quest board: nine story chapters, twelve daily and six weekly commissions, four hidden quests
  and emergency village-defense contracts covering hunts, gathering, delivery, escort, dungeon
  clears, exploration and defense. Every offer previews difficulty, coin/XP/renown/reputation
  rewards; up to three contracts are tracked live in the HUD; abandoning one costs reputation.
- Dungeons: the Whispering Cave, the Sunken Court and the Storm Barrow, each a procedurally laid
  out room-and-corridor map with a fixed seed. Common and rare chests, spike traps, a miniboss and
  an always-open exit; clearing pays coins, XP, renown and a rare material, and chests, enemies and
  the miniboss return on a per-dungeon day timer.
- Living world: Rin the brash rival, Sable the nightblade and Bram the shield-bearer keep daily
  schedules between the guild, plaza, market and pond, comment on your rank, trade rumors and form
  a rival ladder. A mossy shrine and pond reeds hide secrets that open hidden quests.
- RPG depth: 13 new monster types with themed drops, seven crafting materials, six rare equipment
  pieces and six new workbench/forge recipes. Titles grant real coin or dungeon-loot bonuses, and
  regional reputation raises quest pay.
- Story events: goblin raid after two harvests (five raiders), guild invitation after the raid,
  boss encounter in the eastern clearing, region progression flags.
- Day/night cycle (3-minute days) with dynamic lighting, plus clear / rain / storm / fog / snow
  and drifting ash weather with ambience, particles, drifting leaves, night fireflies and an
  animated pond.
- NPC dialogue with relationship-flavoured lines and gift/quest hooks.
- Save/load (single slot, plus quick save), pause menu, settings (nine category volumes with an
  independent mute per bus, Mute All, Night mode and Reset alongside fullscreen), game-over and
  respawn at the last checkpoint.
- Accessibility options that persist: **Less shake** keeps a third of the camera trauma and
  **Fewer flashes** dims lightning and screen flashes. Both are presentational only.
- Development diagnostics on **F11** (debug builds, or `--diag`): scene, position, chapter,
  objective, tutorial and escort state, movement locks, enemy/node counts, frame time, memory and
  the master audio peak. Read-only — there are no cheats in it.
- All art, music and sound effects generated procedurally by the scripts in `tools/`, including
  dedicated hoe, chop and interaction animations for Ashraful.

## Audio

Everything is synthesized at 44.1 kHz by `tools/gen_audio.py` and `tools/gen_phase7_audio.py` and
imported as uncompressed PCM. Playback runs through nine buses (Master, Music, Ambience, SFX,
Combat, Footsteps, Weather, UI, Cinematics); each category has its own trim and volume/mute, and
Master carries a Night-mode compressor plus a hard limiter at −1 dBFS. Music and ambience crossfade
between two voices, music requests carry a priority so cinematics and bosses cannot be interrupted,
effects are capped per sound and rate-limited, and a full pool drops requests instead of cutting a
voice mid-decay. Footsteps are surface-specific, the plaza fire and pond use bounded 2D positional
loops, and scene changes clear one-shot voices. `tools/audio_audit.py` reports rate, peak, RMS,
clipped samples, DC offset, loop-seam step and loop dip for all 68 WAVs and refreshes
`assets/audio/audio_stats.json`, which the test suite reads. See `AUDIO_SYSTEM.md` for the full
architecture, diagnostics (`--audio-diag`, F10, `--audio-probe`) and a manual listening checklist.

## Project layout

```
project.godot          engine config, autoloads, input defaults
src/
  core/                Game state, audio, scene router, saves, item/skill/quest/story DBs, libraries
  actors/              player, enemy and NPC scenes and scripts
  combat/              hurtboxes, camera shake, combat FX
  world/               world, region and dungeon scenes, builders, cutscene player, weather
  ui/                  HUD, dialogue, menus, shop/craft/guild/notice/inventory panels
  main.gd/.tscn        boot scene -> main menu
assets/
  sprites/             actor sheets + JSON metadata
  art/                 tiles, props, crops, FX, item icons (PNG + JSON manifests)
  audio/               music, ambience, SFX (WAV)
  fonts/               Press Start 2P + OFL licence
tools/                 Python generators for every asset
tests/                 headless integration test runner
```

## Regenerating assets

The generators need Python 3 with Pillow and NumPy:

```bash
python tools/gen_actors.py       # actor sheets + JSON metadata
python tools/gen_world.py        # terrain, props, FX, UI atlases
python tools/gen_fantasy_art.py  # soil, crops, scarecrow, stall, board, workbench, icons
python tools/gen_audio.py        # music, ambience and SFX
python tools/gen_phase6_art.py   # guild/dungeon props, materials and rare gear
python tools/gen_phase7_art.py   # portraits, prologue cards, region props, map/journal icons
python tools/gen_phase7_audio.py # swamp/frost/ember/ruins/city/storm music and ambience
python tools/gen_phase7_fx.py    # lightning bolt frames and snowflake particle
python tools/gen_phase7_icons.py # regional material and gear icons
```

They overwrite files in `assets/` deterministically (each generator seeds its own RNG), so the
repository can be rebuilt from source at any time.

## Tests

```bash
godot --headless --path . res://tests/test_runner.tscn
```

2,289 automated checks cover autoload registration, game state, content data, generated assets and
per-item icons, combat (including player death, blocking, parries, guard breaks, weapon-style
stamina costs, arrow projectiles and input-driven combo/parry/bow/boss-transition paths), attributes
and skill points, monster alert/retreat states and boss phase escalation, the nine crops and their
seasons, soil/fertilizer/irrigation/weather growth modifiers and quality grades, gathering tiers and
regeneration, crafting stations, recipe gates and crafting XP, market stock/heat/orders and atomic
trades, property tiers, livestock feeding and production, farming-to-market cycles, F–S guild
commissions (hunts and deliveries), commissions surviving midnight, equipment, irrigation, save
reliability (backup rotation, corrupt or invalid primary fallback, transaction validation,
pre-Phase-4 and pre-Phase-5 saves), settings defaults and persistence, movement, guild registration,
panel and dialogue movement locks, panel construction and full world assembly. Phase 6 adds rank requirements and exam issuing,
completion and death, quest accept/cancel/turn-in, daily and weekly rollover, emergency defense,
hidden quests and secrets, dungeon generation and unlocks, chests, traps, minibosses, completion
and respawn, achievements/titles/reputation, save round-trip and legacy-save compatibility, a
32-day farming economy stress run, and world checks for the new expedition anchors and adventurer
schedules. Phase 7 adds the full campaign catalogue (seven chapters, beats, three powers, seven
regions, gates, lore/inscriptions, festivals and six relationship profiles), chapter advancement and
one-time rewards, power unlocking/cooldowns/stamina gating, region discovery, waystones and fast
travel gating, lore discovery, greeting/gift/level/discount/mentor behaviour, festival dates, a save
round-trip plus a corrupted Phase 7 payload, and cutscene finish/skip control restoration. Phase 8
adds the mixer graph (nine buses, sends, trims, limiter, Night-mode compressor), per-bus mute
behaviour, category routing for combat/weather/footsteps/cinematics, effect/interface/footstep/
positional pool limits, crossfade players, music priority, scene cleanup, sample-accurate loop
points, surface fallbacks, the two-column settings panel, settings round-trips and legacy migration
for the new keys, diagnostics summaries, and a manifest check that all 68 assets are 44.1 kHz
16-bit with no clipped samples, no fade dip and no loop step. The
runner exits 0 on success, 1 on failure. Phase 7.2 adds the input-driven opening stage (`phase72`):
real dialogue completion followed by real `move_*` input walking Ashraful to Ashmara, plus checks
for the reserved world mask, passive corridor, save-resume, death-resume and movement-lock net.
Phase 8 adds `phase8`: accessibility persistence, shake scaling, the diagnostics overlay and
contextual mentor lines. See `TEST_REPORT.md` for the latest results and what is not covered.

## Screenshots

Before/after gameplay frames from the Phase 3 graphics pass are in `docs/screenshots/`:
`before_*.png` were captured before the overhaul, `after_*.png` with it.

Phase 4 captures (also in `docs/screenshots/`):

- `phase4_equipment.png` — Ashraful close up with the iron sword and leather shoulder layer.
- `phase4_combat.png` — a telegraphed goblin engagement with hit spark, damage number and loot.
- `phase4_boss_phase3.png` — Gorehorn in phase 3 with the quake telegraph and the boss bar.
- `phase4_attributes.png` — the satchel's attribute and skill-point panel.

Phase 5 captures (also in `docs/screenshots/`):

- `phase5_farm.png` — mixed crops at different stages, chickens, a goat and a cow by the pens.
- `phase5_market.png` — Rafi's stall with finite stock, prices and the buy/sell controls.
- `phase5_kitchen.png` — the kitchen recipe list with ingredient counts and crafting level.
- `phase5_home.png` — the Cottage panel: house upgrade, south field, coop/barn and livestock.

Phase 7 captures (also in `docs/screenshots/`):

- `phase7_prologue.png` — the chapter card over the rain-soaked city street.
- `phase7_campaign.png` — Ashmara with the chapter/region tracker and storm-power status in the HUD.
- `phase7_mistwood.png` — Mistwood Swamp: reeds, drowned trees, water and the causeway waystone.
- `phase7_frostveil.png` — Frostveil Mountains under falling snow, with ice spires and snow pines.
- `phase7_emberfall.png` — Emberfall Valley with drifting ash and heated stone.
- `phase7_ruins.png` — the Forgotten Ruins court with columns and rubble.
- `phase7_stormhold.png` — Stormhold's banner-lined gate street.
- `phase7_map.png` — the world map with charted regions, gates and fast-travel buttons.
- `phase7_journal.png` — the story journal: chapters, powers and collected lore.

Phase 7.1 capture (also in `docs/screenshots/`):

- `phase71_settings.png` — the settings panel with all nine category sliders, one mute toggle per
  bus, Mute All, Night mode, Reset, fullscreen and Back in two compact columns.

Phase 7.2 captures (also in `docs/screenshots/`):

- `phase72_awakening.png` — Ashraful on the ground with Talukdar beside him, name label and
  objective marker visible, the road west ahead.
- `phase72_escort.png` — Talukdar walking ahead on the road, waiting for the player.
- `phase72_arrival.png` — the village threshold with the tool-grant objective and chapter 2.

Phase 8 captures (also in `docs/screenshots/`):

- `phase8_settings.png` — the settings panel with all nine categories, Mute All, Night mode,
  Reset, Less shake, Fewer flashes, Fullscreen and Back.
- `phase8_diagnostics.png` — the F11 overlay reporting scene, position, story, tutorial, escort,
  locks, counts, frame time, memory and audio peak over the awakening clearing.

Phase 6 captures (also in `docs/screenshots/`):

- `phase6_guild_exterior.png` — the guild hall front in Ashmara with the adventurer NPCs outside.
- `phase6_guild_hall.png` — the guild hall interior: reception desk, quest board, benches and three
  adventurers.
- `phase6_guild_panel.png` — the ID card, rank D promotion checklist, live contracts and rewards.
- `phase6_dungeon.png` — the Whispering Cave miniboss room with a chest, minions, the guardian and
  the exit objective.

## Documentation

- `GAME_DESIGN.md` — world, story, systems, progression and content tables.
- `ROADMAP.md` — what is finished and what comes next.
- `DEVELOPMENT_REPORT.md` — technical decisions, preserved systems, fixes and known issues.
- `TEST_REPORT.md` — exact commands, results and coverage gaps.
- `AUDIO_SYSTEM.md` — mixer architecture, generation pipeline, diagnostics and listening checklist.
- `ASSET_LICENSES.md` — provenance and licences.
- `FULL_GAME_AUDIT.md` — what was audited in Phase 7.2, findings and remaining limits.
- `BUG_TRACKER.md` — every repaired defect with cause, files, repair and regression check.
- `E2E_TEST_REPORT.md` — the input-driven opening test and what is still integration-only.
- `PERFORMANCE_REPORT.md` — the windowed 600-frame sample and what it does not prove.
- `MANUAL_PLAYTEST_CHECKLIST.md` — the human pass still owed to this build.

## Known limitations

- Combat, farming and economy balance is first-pass; prices and growth rates are tuned by
  arithmetic and automated checks, not by a long hand-played campaign.
- The full farming-to-market cycle is covered in code, but no one has played a multi-season farm
  by hand to judge whether the pacing feels right.
- The opening is now covered by an input-driven test (intro → escort → village arrival → tools →
  chapter 2), but the rest of a new game — farming, the raid, guild registration, a commission —
  is still covered through direct integration calls rather than one continuous session.
- No human has played the repaired opening yet; camera framing was judged from still captures.
- The escort stops at the village threshold, not inside the plaza, because the market and well
  props make the plaza a poor walking corridor.
- Phase 7 regions are generated from one builder, so they share a tile vocabulary and prop set;
  they differ by terrain recipe, tint, props, monsters, weather and music rather than bespoke maps.
  Mistwood, Frostveil, Emberfall, the Ruins and Stormhold have not been hand-explored for pacing.
- Region gates open by chapter (and the capital also by rank), so a first-time player must follow
  the campaign to see the whole world; free exploration is available from chapter 6 onward.
- Stormhold is a safe capital: it has gates, banners and lore but no wilderness spawns yet.
- Cutscene timing and the skip path are asserted headlessly; the cinematic was inspected through
  still captures, not watched start to finish.
- NPC schedules are a small four-point daily route (guild, plaza, market, pond), not full
  pathfinding; villagers other than the three guild adventurers remain stationary.
- No one has hand-played the three dungeons, a full quest chain or a promotion exam from start to
  finish. Generation, state transitions and rewards are asserted headlessly, and the captures show
  prepared states, not a played session.
- The multi-season economy check is a 32-day arithmetic simulation of farming, selling and buying;
  it catches runaway inflation and negative inventories but does not judge fun or pacing.
- Enemy navigation is direct steering, not navmesh pathfinding, so dense tree clusters can snag them.
- One save slot; no cloud or per-character saves.
- Basic gamepad mapping is installed at runtime (sticks and buttons for movement,
  combat, interaction, panels and the power); remappable bindings and on-screen
  glyph prompts are still missing.
- Audio quality was verified by measurement, not by ear: the mix was probed in a real windowed run
  (bus peaks and limiter output) and every asset was analysed for clipping, DC, loop seams and fade
  dips, but nobody has listened to a full session on speakers or headphones. `AUDIO_SYSTEM.md` has
  a ten-point listening checklist for a human pass.
- Positional audio now also covers monster deaths and animal pens; NPC chatter and
  crafting stations still play through the global pools.
- The title screen and story event chain have not been exercised end-to-end by automated input tests
  (see `TEST_REPORT.md`).
