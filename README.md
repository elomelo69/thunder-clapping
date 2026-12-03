# Thunder Clapping

A 2D pixel-art fantasy life-and-adventure RPG made with **Godot 4** and typed GDScript.

Ashraful is an unemployed master's graduate who has run out of options. One stormy night a
lightning bolt strikes him beside a road. He wakes in an unfamiliar forest, is found by a farmer
called Talukdar, and is carried to the remote village of **Ashmara**. There he learns to farm,
chop wood, trade, and eventually to fight — first to defend the village from a goblin raid, then
as a commissioned adventurer of the guild.

The game is a single seamless map with an elevated, Pokémon-style camera: forest, village, farm and
a boss clearing beyond the eastern woods, all in one continuous world.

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

- Continuous 80 × 56 tile world: forest, village of Ashmara, farm field, guild hall, eastern
  woods with a boss clearing.
- Opening cinematic prologue (poverty, storm, lightning) that flows into the forest awakening,
  meeting Talukdar, walking to the village and receiving hoe, watering can and seeds.
- Farming: till, plant, water, four-stage growth (16 s per stage while watered), harvest; rice,
  carrots and cabbage; 14 field plots. Plots persist in the save.
- Gathering: trees (axe, multiple hits), rocks and fibre bushes respawn on a timer; wood, stone,
  fibre and iron ore feed crafting.
- Crafting at the workbench: iron axe, iron sword, leather vest, herbal tonic, plus a 300-coin
  irrigation upgrade that waters crops automatically and doubles their growth speed.
- Equipment slots for weapon and armour, defence that reduces incoming damage, and monster loot
  (goblin fangs, slime gel, ogre horns, Gorehorn's trophy).
- Economy: coins, buy/sell shop with per-item prices, a rotating daily **supply contract** that
  pays a bonus for delivering crops or wood.
- Combat: light/heavy combos, stamina, dodge i-frames, hit-stop, screen shake, damage numbers,
  enemy wind-ups, health bars; goblins, slimes, ogres and the boss **Gorehorn**.
- Progression: XP and levels, four unlockable skills, guild XP with **F → E → D → C → B → A → S**
  ranks, monster-kill tracking.
- Adventurers' guild: Receptionist Lina handles registration at the hall; five rotating
  commissions (monster hunts and resource deliveries), one active at a time, coin + XP + guild XP
  rewards and rank-ups.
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
```

They overwrite files in `assets/` deterministically (each generator seeds its own RNG), so the
repository can be rebuilt from source at any time.

## Tests

```bash
godot --headless --path . res://tests/test_runner.tscn
```

300 automated checks cover autoload registration, game state, content data, generated assets and
per-item icons, combat (including player death, blocking, parries, guard breaks, weapon-style
stamina costs and arrow projectiles), attributes and skill points, monster alert/retreat states and
boss phase escalation, farming, economy, F–S guild commissions (hunts and deliveries), commissions
surviving midnight, equipment, irrigation, save reliability (backup rotation, corrupt or invalid
primary fallback, transaction validation, pre-Phase-4 saves), settings defaults and persistence,
movement, guild registration, panel and dialogue movement locks, panel construction and full world
assembly. The runner exits 0 on success, 1 on
failure. See `TEST_REPORT.md` for the latest results and what is not covered.

## Screenshots

Before/after gameplay frames from the Phase 3 graphics pass are in `docs/screenshots/`:
`before_*.png` were captured before the overhaul, `after_*.png` with it.

Phase 4 captures (also in `docs/screenshots/`):

- `phase4_equipment.png` — Ashraful close up with the iron sword and leather shoulder layer.
- `phase4_combat.png` — a telegraphed goblin engagement with hit spark, damage number and loot.
- `phase4_boss_phase3.png` — Gorehorn in phase 3 with the quake telegraph and the boss bar.
- `phase4_attributes.png` — the satchel's attribute and skill-point panel.

## Documentation

- `GAME_DESIGN.md` — world, story, systems, progression and content tables.
- `ROADMAP.md` — what is finished and what comes next.
- `DEVELOPMENT_REPORT.md` — technical decisions, preserved systems, fixes and known issues.
- `TEST_REPORT.md` — exact commands, results and coverage gaps.
- `ASSET_LICENSES.md` — provenance and licences.

## Known limitations

- Combat and economy balance is first-pass; numbers are tuned for a short demo, not a long campaign.
- The prologue and guild registration are written and load, but the full input-driven sequence has
  not been played end-to-end (see `TEST_REPORT.md`).
- NPCs are stationary; there are no schedules or walk cycles in the village yet.
- Enemy navigation is direct steering, not navmesh pathfinding, so dense tree clusters can snag them.
- One save slot; no cloud or per-character saves.
- Keyboard + mouse only; no gamepad mapping yet.
- The title screen and story event chain have not been exercised end-to-end by automated input tests
  (see `TEST_REPORT.md`).
