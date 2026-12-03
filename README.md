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
| Pause menu | `Esc` |
| Quick save / load | `F5` / `F9` |

Panels (shop, crafting, guild, notices, inventory) are mouse- and keyboard-navigable; `Esc` closes
the top panel.

## What is in the build

- Continuous 80 × 56 tile world: forest, village of Ashmara, farm field, guild hall façade,
  eastern woods with a boss clearing.
- Opening cinematic prologue (poverty, storm, lightning) that flows into the forest awakening,
  meeting Talukdar, walking to the village and receiving hoe, watering can and seeds.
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
- Day/night cycle (3-minute days) with dynamic lighting, plus clear / rain / storm weather with
  ambience, rain particles, drifting leaves, night fireflies and an animated pond.
- NPC dialogue with relationship-flavoured lines and gift/quest hooks.
- Save/load (single slot, plus quick save), pause menu, settings (volumes, fullscreen),
  game-over and respawn at the last checkpoint.
- All art, music and sound effects generated procedurally by the scripts in `tools/`, including
  dedicated hoe, chop and interaction animations for Ashraful.

## Project layout

```
project.godot          engine config, autoloads, input defaults
src/
  core/                Game state, audio, scene router, saves, item DB, sprite/tile libraries
  actors/              player, enemy and NPC scenes and scripts
  combat/              hurtboxes, camera shake, combat FX
  world/               world scene, world builder, farm plots, resource nodes, weather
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
```

They overwrite files in `assets/` deterministically (each generator seeds its own RNG), so the
repository can be rebuilt from source at any time.

## Tests

```bash
godot --headless --path . res://tests/test_runner.tscn
```

1,227 automated checks cover autoload registration, game state, content data, generated assets and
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
schedules. The runner exits 0 on success, 1 on failure. See `TEST_REPORT.md` for the latest results and what is not covered.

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
- `ASSET_LICENSES.md` — provenance and licences.

## Known limitations

- Combat, farming and economy balance is first-pass; prices and growth rates are tuned by
  arithmetic and automated checks, not by a long hand-played campaign.
- The full farming-to-market cycle is covered in code, but no one has played a multi-season farm
  by hand to judge whether the pacing feels right.
- The prologue and guild registration are written and load, but the full input-driven sequence has
  not been played end-to-end (see `TEST_REPORT.md`).
- NPC schedules are a small four-point daily route (guild, plaza, market, pond), not full
  pathfinding; villagers other than the three guild adventurers remain stationary.
- No one has hand-played the three dungeons, a full quest chain or a promotion exam from start to
  finish. Generation, state transitions and rewards are asserted headlessly, and the captures show
  prepared states, not a played session.
- The multi-season economy check is a 32-day arithmetic simulation of farming, selling and buying;
  it catches runaway inflation and negative inventories but does not judge fun or pacing.
- Enemy navigation is direct steering, not navmesh pathfinding, so dense tree clusters can snag them.
- One save slot; no cloud or per-character saves.
- Keyboard + mouse only; no gamepad mapping yet.
- The title screen and story event chain have not been exercised end-to-end by automated input tests
  (see `TEST_REPORT.md`).
