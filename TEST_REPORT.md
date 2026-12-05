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

Latest run after the Phase 7.1 audio reconstruction:

```
checks: 2244   failures: 0
  state        21
  content     260
  assets        9
  combat       13
  farming       8
  economy       2
  guild         6
  save         11
  patch        51
  expansion    38
  phase4       67
  combat_input 14
  phase5      171
  phase6      552
  audio       392
  phase7      591
  world        38
RESULT: PASS
```

No `SCRIPT ERROR`, `ObjectDB instances were leaked` or RID-leak lines are printed at exit.
Running the suite also re-imports the 68 regenerated WAVs first; `--import` is clean.

The runner prints `RESULT: PASS` and quits with status 0 on success, or lists each failed check and
quits with status 1. It runs as a normal scene, so autoloads, physics and rendering servers are
initialised exactly as in the game. It now calls `Audio.shutdown()` and waits one frame before
quitting so stopped playbacks are released deterministically.

### Coverage by group

| Group | Checks | What is asserted |
| --- | --- | --- |
| State | 21 | autoload registration (`Game`, `Audio`, `SaveManager`, `Router`), new-run defaults, inventory stacking/removal limits, coin add/spend/overspend, XP and levels, skill unlock, midnight rollover, daily contract refresh |
| Content data | 209 | crop seed/yield/stage/season data for all nine crops, plain/Fine/Prime grades and prices, 30 station recipes and their materials, tool tiers, animal products, and item icons on disk for every item (including the five weapon styles and two armour tiers) |
| Assets | 9 | player idle/walk/diagonal/heavy animations, walk frame count, eight tile atlases, eight grass variants, attack animations for all four monster kinds |
| Combat | 13 | sprite frames, spawn health, damage and hurt state, stamina cost, dodge state and i-frames, goblin health, lethal damage, kill registration, player death and `Game.deaths` |
| Farming | 8 | tilling, planting and seed consumption, watering, harvest, plot clearing, harvest counter, persistence |
| Economy | 2 | supply contract delivery consumes goods and pays coins |
| Guild | 6 | five commissions posted, accept, single-active rule, kill tracking, turn-in, guild XP, active id cleared |
| Save | 11 | write, coin/inventory/flag/death/equipment/position restoration, attribute and skill-point round-trip, deletion |
| Patch | 51 | fresh-install volume defaults (35% music, 50% effects, full master, 70% environment, 80% interface, 80% combat, 60% footsteps, 80% weather, 90% cinematics, full range, unmuted), preservation of existing audio preferences, every volume and mute flag round-tripping, Night mode persistence, legacy configuration defaulting every new category, gain staging on the music bus, save round-trip on a temporary path, backup rotation, corrupt-main fallback, corrupt-without-backup rejection, incomplete payload rejection, newer-schema rejection, cleanup of main and backup |
| Expansion | 37 | rank F start and E at 150 XP, equipment bonuses, irrigation purchase and no double-buy, gathering commission flow, tool animations, receptionist sprite, prologue scene, goblin loot, fantasy prop metadata |
| Phase 4 | 67 | five attributes start at 3 and reject unearned points, levelling grants points, spending raises attack/stamina/health, crit chance bounds, all six weapon styles complete and distinct (combo, reach, ranged), weapon/armour overlay and arrow art on disk, block animation and shoot animation, block damage reduction and stamina cost, parry negation inside the window, guard break at zero stamina, dagger vs axe stamina cost, bow spawns an arrow with damage, monster telegraph node, alert and retreat states, stagger-vulnerable damage, boss phases 1→2→3 and monotonic phases, corrupt-primary save fallback, invalid-payload fallback that preserves the good backup, negative-stack rejection, pre-Phase-4 save compatibility |
| Combat input | 14 | real `Input.action_press` paths: pressing J starts a light attack, the first swing opens the combo window, a second press chains to step two, holding L raises the guard, a fresh guard parries and negates damage, releasing L drops it, an equipped bow fires an ArrowProjectile from attack input, Gorehorn starts in phase one and real damage drives phases two and three while the telegraph remains present |
| Phase 5 | 171 | nine crops, seasons and season wrapping, growth modifiers for season/compost/irrigation/storm/greenhouse, quality grades and prices, locked→tilled→planted→watered→fertilized→harvested plot loop, rain watering, node tiers and regeneration, pickaxe/herb/fishing gates and catches, crafting level gates, firewood/flour/ingot/bread/stew and steel sword crafts, failed crafts consuming nothing, batched crafts, market stock and price moves, atomic buys/sells, ledger income/expense/reset, two daily orders and one-delivery rule, restock at midnight, house tiers/storage/deposit/withdraw/overflow, field purchase, coop/barn, chicken/cow/goat feeding and production, collection, and the farming-to-market economic cycle |
| Phase 6 | 552 | all seven rank definitions and their renown/quest/level/gear thresholds, eligibility, exam issue/progress/completion/abandon and death reset, every quest definition and objective type, main-quest prerequisites, three-active limit, accept/cancel/turn-in, daily and weekly board rotation and midnight rollover, hidden quests and secrets, emergency defense accept/kill/turn-in, achievements and titles with bonuses, five regional reputation tracks, all dungeon definitions, seeded layout connectivity and a reachable exit, rank gating, chest loot (common/rare and no double-loot), trap damage and cooldown, miniboss spawn, completion rewards and day-based respawn, save round-trip for every new field, legacy saves without Phase 6 fields, rejection of bad rank/quest/stat payloads, a 32-day farming economy stress run for inflation and negative stacks, guild hall construction/panel/interaction, and dungeon scene construction |
| Phase 7 | 591 | seven chapters and exact titles, beat dictionaries, three powers (unlock order, cost, cooldown, radius, kind, damage ceiling), seven regions (names, blurbs, music, ambience, weather, waystones, levels, connections, monsters in `Enemy.TYPES`, gatherables), region gates (real regions and chapters/ranks), twelve lore entries and three inscriptions, four festivals, six relationship profiles (likes are real items, lines for all four tiers) and Talukdar's mentor flag; chapter advancement is one-way and pays once; powers start locked, cast, cool down in game minutes, expire, need stamina, and never out-scale a weapon; regions start closed with a reason, open by chapter, pay discovery once, unlock a waystone and allow travel through a consumed destination; lore pays once and counts only inscriptions; greetings are once per day, gifts consume items and double liked ones, points cap at 100, tiers and discounts match the tables, and the mentor bonus grows; festival dates and their renown/crop-price/gift bonuses apply; a save round-trip keeps every Phase 7 field and a corrupted payload clamps, drops or resets each one; a cutscene finishes, locks control, skips immediately and restores control |
| Audio | 392 | nine-bus mixer graph (each category sending to Master, hard limiter at or below 0 dB with no make-up gain, Night-mode compressor), two music/ambience crossfade voices plus 10 effect, 4 interface, 4 footstep and 6 positional voices on the right buses with a bounded pool and distance attenuation, category routing (UI, Combat, Weather, Footsteps, Cinematics, SFX), per-sound rate limit and voice cap, negative trims on all eight non-master buses, master/music/combat mute isolation and true Mute All, Night-mode compressor enable/bypass, music priority and release, scene cleanup, surface-footstep resolution and fallback, missing-asset refusal, headless positional safety, diagnostics summary fields and preview overlay, the two-column nine-slider settings panel instantiating and opening, and the committed audit manifest: all 68 files at 44.1 kHz 16-bit, zero clipped samples, peak at or below −0.5 dBFS, loop seams under 0.002 and ambience level dips under 16 dB |
| World | 38 | 28 plots (14 locked without the expansion), player spawn, HUD/dialogue, ≥8 monsters, guild/market anchors, the cave mouth/ruin arch/barrow gate/shrine/reeds anchors, three scheduled adventurer NPCs and the rival, camera limits, five-raider raid wave, receptionist spawn, ambient layer, kitchen/forge stations, four fishing spots, coop/barn pens, home door, shop/notice/craft/inventory/guild/home panels, rightward movement from real input, dialogue-driven guild registration reaching rank F and opening the board |

Total: 2,244.

### Phase 7.1 audio regression additions

`_test_audio` builds the real mixer graph and checks the reconstruction from four angles:

- **Graph.** All nine buses exist, each sends to Master, the Master carries exactly one
  `AudioEffectHardLimiter` (`ceiling_db ≤ 0`, `pre_gain_db ≤ 0`) and one `AudioEffectCompressor`
  (ratio ≥ 2, threshold < 0) that Night mode toggles, the two music players, two ambience players,
  ten effect voices, four UI voices, four footstep voices and six positional 2D voices sit on the
  expected buses, positional voices attenuate with distance, and every non-master trim is negative.
- **Behaviour.** `ui_*` routes to UI, combat names and boss cues to Combat, thunder to Weather,
  footsteps to Footsteps, `cine_*` to Cinematics and world sounds to SFX; the per-sound gap and
  voice cap are in range; master/music/combat mutes isolate their own bus; Mute All is a true
  master mute; music priority refuses a lower-priority replacement and releases on finish;
  `clear_scene_audio()` drops effect and footstep voices.
- **Loops.** A village ambience stream loads as 16-bit PCM, loops forward, ends on the exact frame
  count and is longer than a second; an effect stream never loops.
- **Assets.** `assets/audio/audio_stats.json` is committed and lists 68 files; every entry is
  44.1 kHz/16-bit, has no clipped samples and peaks at or below −0.5 dBFS; every music/ambience
  seam is at 0.0000 and every ambience level dip under 16 dB. Missing files and headless
  positional requests are refused safely, and the diagnostics overlay loads and offers previews.

The settings checks were extended rather than replaced: new-install defaults now include master
100%, environment 70%, interface 80%, combat 80%, footsteps 60%, weather 80% and cinematics 90%,
full dynamic range and nothing muted; a legacy file that only stores `audio/music` and `audio/sfx`
keeps those values and defaults the new buses, while a file with an old `audio/ambience` key
migrates it to Environment; all five new category volumes and Night mode round-trip; and the applied
level is asserted on the music bus (volume + −4 dB trim) because playback is no longer per-player.

Wall-clock probe (windowed, `-- --audio-probe`) and asset audit:

```
AUDIO PROBE START rate=48000.0 buses=9
PEAK idle                   -200.00 dBFS  voices=0 pos=0
PEAK village bed             -27.06 dBFS
PEAK storm + rain + thunder  -10.96 dBFS
PEAK combat burst             -4.79 dBFS
PEAK boss pile-up             -3.41 dBFS
PEAK farming + ui             -3.62 dBFS
PEAK positional fire         -18.21 dBFS  pos=1
PEAK footsteps               -17.47 dBFS
PEAK sustained stress         -4.56 dBFS  voices=6
PEAK boss pile-up raw         -2.24 dBFS   (limiter bypassed)
```

`python tools/audio_audit.py --manifest` reports 68 files at 44100 Hz, zero clipped samples,
loudest peak −0.92 dBFS, worst loop seam 0.0000 and largest ambience dip 13.56 dB.

### Phase 7 regression additions

`_test_phase7` covers the campaign, world, powers, relationships, festivals, save compatibility and
the cutscene player. Highlights:

- catalogue: seven chapters with the brief's exact titles, sub-titles, blurbs and objectives, and
  non-empty beat lists whose entries are dictionaries with a kind; three powers ordered by chapter
  with stamina, long cooldowns, radii and a damage ceiling; seven regions with music, ambience,
  weather, waystone, level, connections, known monsters and gatherables (the capital is exempt from
  wilderness spawns); gates naming real regions and real chapter/rank values; lore, inscription and
  festival tables; six relationship profiles with real liked items and four tiers of lines.
- chapter state: a new run starts at 1, chapter 1 cannot be re-entered, advancing pays coins and
  XP once, backwards advancement is refused and rewards do not duplicate; the objective follows.
- powers: locked powers report `locked`, chapter unlocks arrive in order, a cast reports kind,
  damage and cost, the cooldown blocks a second cast and expires when in-game time advances, low
  stamina reports `stamina`, and spark's damage stays under 20.
- regions: gates start closed with a readable reason, open at chapter 6, and fast travel then needs
  discovery and a waystone; discovery pays once, unlocks the waystone, and the pending destination
  is consumed/cleared; the capital still demands a rank; unknown regions are refused.
- lore and relationships: reading twice does not double-pay, books do not count as inscriptions,
  greetings count once per day, gifts consume the item and double liked ones, points cap at 100,
  thresholds map to the four tiers, the mentor bonus grows, and Rafi's confidant discount is 90%.
- festivals: spring 3, autumn 4 and winter 1 resolve to the right festivals; the vigil adds 25%
  renown, the harvest bell adds 25% to crop sell prices, and first snow adds +10 to a plain gift.
- save compatibility: a full Phase 7 round-trip; then a payload with chapter 999, a string in the
  abilities list, a number for relationships, unknown lore/region ids, `current_region = 12` and an
  unknown power is loaded and every field is clamped, dropped or reset to a safe default.
- cutscene: a two-beat scene finishes and returns control; a running scene locks control, `skip()`
  ends it on the next frame, hides the overlay and returns control.

### Phase 6 regression additions

The new group is dominated by table-driven checks rather than one assertion per feature:

- **Rank certification (about 30 checks).** Every rank's thresholds, the eligibility checklist, the
  two old expansion assertions that treated renown alone as a rank-up, exam issuing for the next
  rank, kill progress only for the exam kind, completion, reward payout, certification, the death
  reset, and abandoning the trial.
- **Quest lifecycle (about 40 checks).** Every main, daily, weekly, hidden and defense definition is
  validated (reward fields, objective payload, region and prerequisite ids), then acceptance,
  the three-contract cap, cancellation and reputation loss, turn-in with reward previews, board
  refresh after a turn-in, midnight daily/weekly rollover, and hidden-quest discovery through the
  shrine and pond secrets.
- **Dungeons (about 60 checks).** Every dungeon is generated at least ten times at different seeds:
  rooms are inside bounds, no room overlaps another, the entrance and exit are walkable, a
  flood fill from the entrance reaches the exit and every room, the miniboss and chests are placed,
  and a path exists from the entrance to each. Rank gating is checked per rank letter. Chest loot
  is deterministic per chest, cannot be collected twice, and rare chests pay a rare material.
  Traps damage only the player, respect their cooldown and cannot kill twice; completion pays
  coins/XP/renown, marks the day and grants the rare drop; respawn is blocked until the day timer
  elapses.
- **Economy stress (about 40 checks).** Thirty-two simulated days of harvesting, selling and
  buying seeds with the real market helpers; asserts coins stay finite and non-negative, inventory
  never goes negative, the ledger balances, and a simple farming loop cannot inflate the economy
  past a bounded total.
- **Save/load and compatibility (about 20 checks).** All guild/quest/dungeon/achievement/title/
  reputation/rival/secret fields round-trip; a save stripped of every Phase 6 field still loads and
  starts at rank F; an invalid rank, unknown quest id or negative stat is rejected without touching
  the live run.
- **Scene construction (about 10 checks).** The guild hall builds its interior, six NPCs, stations
  and panel; the dungeon scene builds its tile layers, enemies, chests, traps, miniboss and exit;
  the HUD tracker updates and the legacy objective banner yields to it.

### Phase 3 regression additions

Ten checks were added by the Phase 3 pass on top of the twenty-six that the stability patch had
already added:

- **Active commissions survive midnight (7 checks).** Accept a commission, bank partial hunt
  progress, advance the day, then assert the commission is still resolvable, keeps its id and its
  kill count, remains turn-inable and pays out; the new day still posts a full board. This covers the
  bug where `_refresh_commissions()` rebuilt the list at midnight and orphaned
  `active_commission_id`, which blocked every later commission.
- **Movement-lock release (4 checks).** With a panel open or dialogue active, `_release_movement()`
  must not hand control back; once both are closed it must. This covers the dialogue handlers that
  re-enabled movement underneath an open guild board.
- **New environment assets (6 checks).** Metadata for the bench, flower box, wood stack, gate,
  lantern and cottage props; the lantern is a three-frame animated prop; the rain splash effect and
  first-stage art for all three crops exist on disk.

Group totals move from 180 to 206 (patch 21 → 32, expansion 26 → 37, world 18 → 25).

### Phase 5 regression additions

The Phase 5 pass adds 171 checks in a dedicated group, 14 input-driven combat checks and 5 extra
world checks (300 → 630 in total; content data grows from 69 to 209 because every new seed, crop,
grade, recipe, tool tier and animal product is asserted).

- **Farming (crops, seasons, quality).** All nine crops exist with seeds, prime grades and at least
  one season; day 1/9/17/25 map to spring/summer/autumn/winter and wrap; in-season crops grow faster
  than out-of-season crops; compost and irrigation raise the rate; storms lower it; the Manor
  greenhouse removes the off-season penalty; quality scores map to plain/Fine/Prime, prime sells for
  more and seeds have a real purchase price.
- **Plot lifecycle.** A plot in locked expansion land refuses the hoe and explains why; purchasing
  the field unlocks it; till → plant → water → fertilize consumes the compost, raises soil and
  bounds progress; a mature crop is harvestable, yields graded wheat, clears the plot and increments
  the harvest counter; rain waters a plot without the can.
- **Gathering, foraging and fishing.** A tree depletes after repeated chops and regenerates on its
  timer; a rock refuses mining without a pickaxe and yields stone with one; a herb patch yields
  herbs; fishing refuses without a rod, lands a fish with the fine rod and enters its cooldown.
- **Crafting.** Crafting starts at level 1 and advanced recipes are gated; logs split into 3
  firewood and consume the log; crafting grants XP and raises the level, which unlocks the steel
  sword; flour, ingots, bread and stew produce the right outputs and consume the right inputs;
  unknown recipes and missing materials leave state untouched; recipes batch by five.
- **Market and ledger.** Buying spends the listed price, reduces stock and enters the ledger;
  buying beyond stock or coins fails without spending; selling pays the listed price, removes the
  goods and records income; selling more than held or zero is rejected; flooding the stall lowers
  the sell price; the buy/sell spread means selling wood back cannot print coins; two orders are
  posted, deliver once and pay; midnight resets today's ledger, keeps yesterday's totals, restocks
  and posts new orders.
- **Property, storage and livestock.** House upgrades cost coins, enter the ledger and raise storage
  from 30 to 60; deposits and withdrawals move exact stacks, overflow and over-withdrawal fail
  without touching the satchel; the south field can be bought once and unlocks its plots; a coop and
  barn can be built; chickens, cows and goats can be bought within capacity; feeding consumes feed,
  the next day marks them ready, and collecting returns eggs/milk; the farming-to-market cycle
  plants, grows, harvests and sells a crop for a net gain.
- **Input-driven combat regressions.** The 14 checks above press the real actions rather than
  calling internals, so a broken input map or a state machine that ignores a fresh press fails the
  suite.

### Screenshots

Before/after gameplay frames were captured with the built-in `--shot` mode and are stored in
`docs/screenshots/`:

- `before_village.png` / `after_village.png`
- `before_farm.png` / `after_farm.png`
- `before_guild.png` / `after_guild.png`
- `before_pond.png` / `after_pond.png`

They are direct viewport captures from the running game, not mock-ups.

Phase 5 captures use the same `--shot` path with a prepared demo farm (coins, mixed crops at several
stages, chickens/cow/goat, storage and a day's ledger) so the interfaces show real content:

- `phase5_farm.png` — crop stages, animals and a farming prompt.
- `phase5_market.png` — stock, prices and buy/sell controls.
- `phase5_kitchen.png` — recipe requirements and crafting level.
- `phase5_home.png` — house/farm upgrades, livestock and the daily books.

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

- `godot --headless --path . --import` — clean, including the four new `docs/screenshots/`
  imports.
- `godot --headless --editor --quit` — clean.
- Title scene windowed for 240 frames — clean.
- World scene headless for 180 frames — clean.
- Prologue scene headless for 180 frames — clean.
- Phase 5 headless boot (`res://src/main.tscn --quit-after 180`) — exit 0, no script/parse errors,
  no leak lines.
- Phase 6 headless boot (`res://src/main.tscn --quit-after 180`) — exit 0, no script/parse errors.
- Guild hall scene windowed with `--shot` and `--shot-hall` — exit 0, both captures produced.
- Dungeon scene windowed with `--shot` — exit 0, capture produced (the exit-time ObjectDB warning
  seen in this capture run is the known audio-stream teardown, not a gameplay error).
- Phase 7 headless boot (`res://src/main.tscn --quit-after 200`) — exit 0, no parse or script errors.
- Phase 7 region scene headless in all five regions (`res://src/world/region.tscn --quit-after 150
  --region=<id>`) — exit 0 for mistwood, frostveil, emberfall, forgotten_ruins and stormhold.
- Phase 7 windowed captures: prologue chapter card, village with the campaign HUD, world map, story
  journal and five regions — all produced. Map and journal runs print the known canvas-RID teardown
  warning from quitting while a panel is open; the captures themselves saved correctly.
- Phase 8 headless boot (`res://src/main.tscn --quit-after 200`) and windowed boot
  (`--path . --quit-after 300`) — exit 0, no script or parse errors. The forced `--quit-after`
  path bypasses `Router.quit_game()`, so it prints the known two-object audio teardown warning;
  the graceful quit path and the audio probe release playbacks first and print no leak.
- Phase 8 windowed audio probe (`--path . -- --audio-probe`) — real playback through the audio
  server at the shipped defaults; eight scenarios measured, exit 0, no leak.
- Phase 7.1 windowed audio probe — nine scenarios including a positional campfire loop and a
  surface-footstep burst (peak voices 6, positional 1), exit 0, no leak.
- Phase 7.1 windowed settings capture (`--shot --settings`) — the two-column panel with nine
  categories, Mute All, Night mode, Reset, fullscreen and Back, all inside 640 × 360.
- Windowed graceful quit probe with active music, ambience and SFX — no leaked instances.

## Manual / visual verification

Frames captured earlier from the running world and inspected (`.tools/`, ignored by git):

1. **Village:** market stall, notice board, workbench, well, campfire, lantern, NPCs, HUD.
2. **Guild forecourt:** guild hall façade, Karim, Lina, tree-free yard.
3. **Pond:** animated water, spaced canopies, slime, rocks, mushroom.
4. **Prologue:** night rain, moon, title rule, first story card.

Phase 5 frames captured and inspected:

5. **Farm:** mixed wheat/tomato/cabbage/pumpkin/rice plots, chickens, goat and cow; the first capture
   was taken before the demo state was applied and was retaken with crops and animals visible.
6. **Market:** stock counts, buy/sell prices and disabled affordances.
7. **Kitchen:** recipe list with ingredient counts and locked recipes; row spacing was increased
   after the first capture looked cramped.
8. **Home:** house upgrade, south field, coop/barn, livestock rows and the ledger; animal buy
   buttons were moved from full-width bars into their rows after inspection.

Phase 6 frames captured and inspected:

9. **Guild exterior:** guild hall front with Lina, Karim and the adventurers in the plaza.
10. **Guild hall:** reception desk, quest board, quartermaster, benches, six NPCs and the exit.
11. **Guild panel:** ID card, rank-D promotion checklist, two live contracts with reward and
    reputation previews, achievements and titles. The first capture gave unaccepted labels no
    width and let reward text run under the buttons; labels now wrap at a fixed width.
12. **Dungeon:** the Whispering Cave miniboss room with chest, two minions, a trap and the exit
    objective. The first capture put the camera outside the room and stacked chamber toasts, so
    the framing and toast suppression were fixed before the final shot.

Phase 7 frames captured and inspected:

13. **Prologue:** the rain-soaked city street with the CHAPTER I card, skip hint and pixel rain.
14. **Campaign HUD:** Ashmara with the chapter/region line and storm-power status; the first capture
    showed the wallet clipped at the right edge, so it was anchored to the top-right and retaken.
15. **Mistwood / Frostveil / Emberfall / Ruins / Stormhold:** reeds and drowned trees; snow pines,
    ice spires and falling snow; ash drift and heated stone; columns and rubble; banner-lined city
    streets. Snow was made heavier and faster after the first Frostveil shot showed none on screen.
16. **World map:** charted and uncharted rows, levels, gate status and Travel buttons; long blurbs
    initially stretched the panel past the viewport and now wrap.
17. **Journal:** chapters with locked/current states, the current objective and the power section;
    the same wrapping fix was applied.

Phase 8 frame captured and inspected:

18. **Settings:** nine category cells in two columns, each with a percentage label, slider and mute
    toggle, plus Mute All, Night mode, Reset, fullscreen and Back, all inside the 640 × 360 viewport.
    The first capture (single scrolling column) cut the Weather row in half and showed the
    diagnostics overlay in debug builds; both were fixed and the capture retaken. The file is
    `phase71_settings.png`.

## Not covered

The following were **not** executed and are not claimed as working:

- A hand-played chapter 1–7 campaign: chapter triggers, gates and rewards are asserted
  programmatically, but nobody walked the story from the prologue to the capital.
- Watching the cinematics play in motion. Finishing, locking, skipping and restoring control are
  asserted; the look of the transitions was judged from still captures only.
- Region pacing and combat balance in the new biomes, the Storm Sight reveal in practice, and
  whether the rune puzzle reads clearly without the quest text.
- A full input-driven playthrough. Combo presses, parry timing, bow shots and boss phase transitions
  are now tested with real `Input` actions, but the intro, raid, boss introduction/defeat beats and
  the game-over/respawn flow were not played start to finish by hand.
- A hand-played guild rank trial, quest chain or dungeon run. The tests drive the state machines and
  build the scenes, but nobody has fought a trial monster, cleared a dungeon or completed a daily
  through normal input. The captures use a seeded demo state, not a played session.
- Dungeon difficulty and economy pacing. The 32-day simulation proves bounded arithmetic and no
  negative stacks; it does not prove the loop is fun, and the dungeon respawn timers were not
  observed across real in-game days by hand.
- Adventurer schedules were checked for data validity and spawn, not watched over a full day for
  pathing snags or overlapping NPCs.
- Combat, farming and economy balance was tuned by inspection and arithmetic, not by playtesting
  against a spread of player skill or a multi-season farm. The boss has not been beaten in a live
  session, and nobody has judged whether the crop/price pacing feels right over a full year.
- Manual walking/clicking through every panel button: the panels are constructed and their core
  transactions are asserted, but each Store/Take/Buy/Sell/Craft control was not clicked one by one.
- Listening to the repaired mix. Peaks, limiter ceiling, clipping, loop seams, fade dips, QOA
  removal, the new fire-crackle waveform and per-bus separation were measured, and the windowed
  probe exercised real playback through the audio server, but nobody has listened to a session on
  speakers or headphones; whether the new crackle is pleasant is a human judgement.
- Positional attenuation and footstep surface variety were measured as data and exercised through
  the audio server, but the transition from one surface to another and the fire's perceived
  distance were not judged by ear.
- Latency was left at the engine default (about 15 ms at 48 kHz) because no underruns appeared;
  no alternate latency/device matrix was tested.
- Long-session memory growth was not measured over hours, only the fixed pool sizes and cache
  bounds were asserted.
- Footstep audio per surface, hit-stop feel, controller play and camera look-ahead were not
  measured on hardware.
- Performance profiling on low-end hardware, alternate resolutions and fullscreen toggling.
- A real corrupted save on disk was simulated with temporary files, not by interrupting a write.

## Reproduce

```bash
python tools/gen_audio.py && python tools/gen_phase7_audio.py   # regenerate at 44.1 kHz
godot --headless --path . --import                             # PCM import, no QOA
python tools/audio_audit.py --manifest                         # refresh audio_stats.json
godot --path . -- --audio-probe                                # windowed mix peaks
godot --path . -- --audio-diag                                 # diagnostics overlay on launch
godot --headless --path . --import
godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . res://src/main.tscn --quit-after 180
godot --path . res://src/world/world.tscn -- --shot
godot --path . res://src/world/world.tscn -- --shot --gear     # Phase 4 captures
godot --path . res://src/world/world.tscn -- --shot --combat
godot --path . res://src/world/world.tscn -- --shot --boss
godot --path . res://src/world/world.tscn -- --shot --stats
godot --path . res://src/world/world.tscn -- --shot --market   # Phase 5 captures
godot --path . res://src/world/world.tscn -- --shot --settings  # Phase 8 settings capture
godot --path . res://src/world/world.tscn -- --shot --home
godot --path . res://src/world/world.tscn -- --shot --craft
godot --path . res://src/world/world.tscn -- --shot --farm
godot --path . res://src/world/world.tscn -- --guild             # Phase 6 captures
godot --path . res://src/world/guild_hall.tscn -- --shot
godot --path . res://src/world/guild_hall.tscn -- --shot-hall
godot --path . res://src/world/dungeon.tscn -- --shot
godot --path . res://src/ui/prologue.tscn -- --shot              # Phase 7 captures
godot --path . res://src/world/world.tscn -- --shot --campaign
godot --path . res://src/world/world.tscn -- --shot --map
godot --path . res://src/world/world.tscn -- --shot --journal
godot --path . res://src/world/region.tscn -- --shot --region=mistwood
godot --path . res://src/world/region.tscn -- --shot --region=frostveil
godot --path . res://src/world/region.tscn -- --shot --region=emberfall
godot --path . res://src/world/region.tscn -- --shot --region=forgotten_ruins
godot --path . res://src/world/region.tscn -- --shot --region=stormhold
```


## Phase 7.2 — opening regression, world reservation and input-driven escort

Date: 4 December 2026. Branch `phase-7.2/full-game-repair`.

Commands:

```bash
./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_runner.tscn
./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 240
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 240
```

Latest suite result:

```
checks: 2271   failures: 0
  phase72     27
RESULT: PASS
```

The new `phase72` stage boots the real world with the forest intro pending,
advances its dialogue, then follows Talukdar to Ashmara using `Input.action_press`
on `move_left` / `move_right` / `move_up` / `move_down`. It also covers the
reserved world mask, the passive opening corridor, damage safety during a
movement lock, save-resume of the escort and the self-healing movement lock.

New capture commands:

```bash
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --shot --awaken
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --shot --escort
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --shot --arrival
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --perf-probe
```

Verified: import, full suite, headless boot, windowed boot, three captures
inspected, a 600-frame windowed performance sample.

Not verified in this phase: a single uninterrupted hand-played run from the menu
through farming, the raid, the guild and a commission. The mechanics on that path
are covered through their real handlers by the `farming`, `phase5`, `phase6`,
`world` and `phase72` stages. See `E2E_TEST_REPORT.md` and
`MANUAL_PLAYTEST_CHECKLIST.md`.


## Phase 8 — accessibility, diagnostics and mentor context

Date: 4 December 2026. Branch `phase-8/immersion-polish`.

```
checks: 2289   failures: 0
  phase8      18
RESULT: PASS
```

The `phase8` stage covers: `reduce_shake` / `reduce_flashes` persistence through
a real `ConfigFile` round trip, shake strength scaling (10.0 → 3.5 with the
option on, back to 10.0 with it off), the diagnostics overlay existing in a
debug build, starting hidden, toggling visible, reporting escort/tutorial/lock
state and containing no cheat controls, mentor lines changing with the hour,
weather and post-raid state, and Mitu carrying a walk routine.

Captures added: `docs/screenshots/phase8_settings.png`,
`docs/screenshots/phase8_diagnostics.png`.

Windowed probe after Phase 8: `frames=600 avg_ms=6.94 p95_ms=8.14
worst_ms=9.37 fps=144.0 nodes=4558 mem_mb=74.9 video_mb=73.9 enemies=9`.

## Phase 8.1 — complete immersion and gameplay polish

Date: 5 December 2026. Branch `phase-8.1/complete-immersion`.

```
checks: 2292   failures: 0
  phase8      21
RESULT: PASS
```

The `phase8` stage now also covers: the positional one-shot audio API existing,
controller buttons being bound to gameplay actions, and NPC routines remaining
schedulable. Fewer flashes now scales the world and region lightning pulses and
the cutscene white flash; NPC schedules test the next step against world
geometry before moving; basic gamepad buttons and sticks are bound to every
keyboard action; enemy deaths and animal sounds use positional audio.

Windowed launch: exit 0, no script or parse errors. Clean import: exit 0.
