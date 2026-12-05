# Thunder Clapping — Roadmap

The previous dinosaur / mech / post-apocalyptic direction is retired. Only reusable technical
systems were kept (engine setup, sprite and tile libraries, state autoloads, combat, UI framework,
save system, procedural asset pipeline, world builder). This roadmap covers the fantasy farming
adventure direction only.

## Milestone 1 — Re-grounding (done)

- [x] Audit the old build and list systems worth keeping.
- [x] Replace the cast and art direction with Ashraful, Talukdar, Elder Rahima, Merchant Rafi,
      Guildmaster Karim, Mitu; goblin, slime, ogre, Gorehorn boss.
- [x] Rewrite the world as one continuous forest / village / farm / boss-clearing map.
- [x] Keep the 48 px skeletal actor generator, tile/prop generator and audio generator.
- [x] Update menu, HUD, dialogue and the scene router to the new theme.

## Milestone 2 — Story and village (done)

- [x] Intro: storm, waking in the wood, Talukdar, walk to Ashmara, Elder Rahima's welcome.
- [x] Objectives in the HUD, story flags, checkpoint at the forest spawn.
- [x] Village with five buildings, well, market, notice board, workbench, lanterns, banners,
      campfire, fences and vegetation detail.
- [x] Depth-sorted props and actors (buildings occlude the player correctly).
- [x] NPC dialogue with story-aware lines.

## Milestone 3 — Farming and gathering (done)

- [x] Till / plant / water / grow / harvest loop with 14 field plots.
- [x] Rice, carrots and cabbage with per-crop growth stages and art.
- [x] Tree felling with axes, rock mining, fibre gathering, node respawn.
- [x] Workbench crafting: iron axe, iron sword, herbal tonic.
- [x] Farm state saved and restored.

## Milestone 4 — Economy (done)

- [x] Coins, per-item buy/sell prices, merchant shop panel.
- [x] Daily rotating supply contract with coin + XP reward.
- [x] Selling harvested crops and gathered materials.

## Milestone 5 — Raid and guild (done)

- [x] Goblin raid event after two harvests: five raiders, combat music, objective.
- [x] Guild invitation after the raid; guild hall commission board.
- [x] Three rotating commissions, one active at a time, kill tracking, coin/XP/guild XP rewards.
- [x] **F → E → D → C → B → A → S** guild rank progression.
- [x] Boss encounter: Gorehorn in the eastern clearing, gated by a trigger zone.

## Milestone 6 — Verification and documentation (done)

- [x] Headless integration suite (206 checks) covering autoloads, state, data, assets, combat,
      farming, economy, guild, equipment, save reliability, settings, movement and world assembly.
- [x] Visual QA of the village and farm via captured frames; fixed depth sorting, plaza layout,
      empty objective panel and missing icon.
- [x] README, design document, roadmap, asset licences, development report, test report.

## Milestone 7 — Playable expansion (done)

- [x] Opening cinematic prologue (unemployment, poverty, storm, strike) leading into the forest.
- [x] Dedicated hoe, chop and interaction animations plus swing timing.
- [x] Equipment slots (sword, leather vest), defence, and monster loot drops.
- [x] Guild ranks F–S, Receptionist Lina, registration flow and five rotating commissions
      including resource-delivery missions with inventory tracking.
- [x] Irrigation farm upgrade with automatic watering and double growth.
- [x] Character statistics (attack, defence, guild rank, kills, deaths) and equipment controls
      in the satchel panel.
- [x] Animated water tiles, spaced forest canopies, drifting leaves and night fireflies.
- [x] Fixed a pipeline regression where `gen_world.py` overwrote fantasy prop metadata, which
      had made the guild hall, market, notice board and workbench invisible.

## Stability patch (done)

- [x] Recoverable checkpoint tag `checkpoint-v0.8.0-audit` before changes.
- [x] Removed unused locals, members, functions and the vestigial `patrol_radius` parameter.
- [x] Fixed `name` parameter shadowing and unused-parameter warnings without global suppression.
- [x] Made intentional integer division explicit in clock and tile calculations.
- [x] Eliminated shutdown ObjectDB leaks via headless playback skip and a graceful audio-aware quit.
- [x] Hardened saves: atomic writes, rotated backup, schema validation, corrupt-file fallback and
      a real save on "Save & Main Menu".
- [x] Lowered default audio to 35% music / 50% effects while preserving existing settings.

## Phase 3 — graphics and environment overhaul (done)

- [x] Unified palette and pixel density across terrain, props and characters; layered lighting
      built on a three-tone ramp plus a lit top-left.
- [x] Ashmara redesign: plaster-and-timber cottages with shutters and flower boxes, a rebuilt guild
      hall, a scalloped market awning, and a decorated plaza with lanterns, fences, benches, planters
      and signage.
- [x] Forest and farm art: layered grass and dirt, animated water with glints, soft shorelines,
      faceted boulders, re-seeded tree canopies, reworked soil and three distinct crop growth sets.
- [x] Lighting and weather: eleven-keyframe day/night grading, warm rain and storm tints, rain
      splashes, and lantern light pools at night.
- [x] Character polish: warmer player palette, belt buckle, cloth folds, boot soles, hair strands,
      brows and rim light, shared with NPC and monster sheets.
- [x] Fixed active guild commissions being wiped at midnight and the dialogue-driven movement-lock
      conflict; both covered by regression checks.
- [x] 206 automated checks passing, before/after screenshots in `docs/screenshots/`, reports updated.

## Phase 4 — character, animation and combat overhaul (done)

- [x] Five attributes (strength, agility, vitality, endurance, intelligence) with one skill point
      per level, spent from the satchel panel; health, stamina, speed, crit and XP scale from them.
- [x] Ashraful animation pass: block and shoot clips, eight-directional movement with acceleration,
      speed-matched walk/run playback, dodge, hurt and death timing, and camera look-ahead.
- [x] Visible equipment progression: held-weapon overlays for sword, dagger, war axe, spear and bow,
      plus leather and iron shoulder layers, with new crafting recipes and shop prices.
- [x] Five weapon styles with distinct reach, speed, stamina cost, combo length, knockback and crit;
      the bow fires real arrow projectiles.
- [x] Blocking, a 0.2 s parry window, guard breaks and stamina management; stamina gates attacks,
      dodges and guarding, and regenerates after a delay.
- [x] Critical hits, weak-point damage on staggered monsters, hit-stop and camera shake.
- [x] Monster AI: alert delay, patrol, chase, pursuit steering with sidestep recovery, telegraphed
      wind-ups, retreat-and-recover at low health, and readable ground warning markers.
- [x] Gorehorn: three health-gated phases, slam/charge/quake attacks with open windows afterwards,
      camera-lean introduction and a held defeat beat.
- [x] Save hardening: validation now rejects negative stacks and non-finite values, falls back to
      the backup when the primary is invalid (not only unreadable), and never rotates a corrupt
      primary over a good backup.
- [x] 300 automated checks passing (67 new Phase 4 checks), four new gameplay captures in
      `docs/screenshots/`, all reports updated.

## Phase 5 — advanced farming, crafting and economy (done)

- [x] Nine crops (rice, wheat, potato, carrot, tomato, cabbage, onion, pumpkin, moonbell) with
      per-crop seed prices, stage counts, seasons, yields and quality grades.
- [x] Growth modifiers: soil quality, compost, irrigation, hoe tier, Green Thumb, season and
      clear/rain/fog/storm weather; storm lowers both growth and quality.
- [x] Four seasons of eight days, a Manor greenhouse that ignores season, 28 field plots with the
      southern 14 bought for 450 coins, and hoe/axe/pickaxe/rod/can upgrade tiers.
- [x] Gathering expansion: node health and respawn for trees, rocks, fibre and herbs; iron and
      steel tools improve fine-material odds; four fishing spots with weather/rod catch tables.
- [x] Crafting: 30 workbench, kitchen and forge recipes, crafting XP and level-gated recipes that
      turn logs into firewood/planks, wheat into flour, and crops and fish into meals.
- [x] Economy: finite merchant stock with partial daily restock, supply/demand heat with half-life
      decay, two rotating daily orders, atomic buys/sells and a daily income/expense ledger.
- [x] Property: Camp → Cottage → Farmhouse → Manor house tiers and storage, coop and barn,
      chickens/cows/goats with daily feeding and production, purchased with earned coins.
- [x] Interfaces: market, home/ledger, kitchen/forge/workbench, inventory and HUD updates showing
      stock, values, growth progress, requirements and the day's profit.
- [x] 630 automated checks passing (171 Phase 5 and 14 input-driven combat checks), four new
      gameplay captures in `docs/screenshots/`, all reports updated.

## Phase 6 — Adventurers' guild, quests and RPG progression (done)

- [x] Walk-in guild hall interior: reception, guildmaster station, quest board, quartermaster,
      benches, six NPCs and a door back to the village.
- [x] Personal adventurer ID card with rank, completed missions, renown, regional reputation,
      achievements, titles, rival standing and the next promotion checklist.
- [x] Seven certified ranks F–S with renown/quest/level/gear requirements and practical trials
      (goblins, ogre, ruin sentinel, dungeon warden, Thunder Herald, world-breaker); trial monsters
      spawn into the world and dying fails the attempt.
- [x] Quest board: 9 story chapters, 12 dailies, 6 weeklies, 4 hidden quests and emergency defense
      contracts; hunt/gather/deliver/travel/explore/clear/defend objectives, three active slots,
      reward previews, a live HUD tracker and reputation penalties for abandoning work.
- [x] Three seeded procedural dungeons with rooms, corridors, lights, chests, traps, minibosses,
      completion rewards, day-based respawns, an always-reachable exit and revive-at-entrance.
- [x] 13 monster types, 7 materials, 6 rare equipment pieces and 6 recipes; achievements, titles
      with coin/loot bonuses, and five regional reputation tracks.
- [x] Living world: three scheduled adventurer NPCs with personalities, a rival ladder, rumors,
      guild conversations, shrine/pond secrets and dynamic village defense events.
- [x] 1,227 automated checks passing (552 Phase 6 checks), four new gameplay captures, all reports
      updated. Branch `phase-6/guild-adventure`; `main` untouched.

## Phase 7 — World expansion, isekai storyline and immersion (done)

- [x] Cinematic prologue rebuilt: street night, unemployment and begging, the lightning strike,
      thunder/heartbeat blackout and the forest awakening, with portraits, letterboxing, fades,
      Ken Burns drift, struck-flash and full skip support.
- [x] Seven-chapter campaign with exact brief titles, milestone triggers, one-way advancement and
      one-time rewards, plus a journal that never shows an unreached chapter.
- [x] Five new playable regions and the capital, each with its own terrain recipe, tint, props,
      monsters, gatherables, weather, music and ambience, all built from one region scene.
- [x] World map with discovery, regional gates (chapter and rank), waystones and fast travel;
      hidden hollows, a three-rune puzzle, and books/journals/inscriptions to collect.
- [x] Living villagers: six relationship profiles, four trust levels, daily greetings, gifts with
      liked-item bonuses, level-specific lines, Talukdar's mentor bonus, Rafi's discount and four
      seasonal festivals with real bonuses.
- [x] Lightning powers unlocked by story milestones (spark, sight, dash), balanced by stamina,
      long cooldowns and modest scaling against weapons.
- [x] Presentation: portraits and expressions, chapter cards, camera fades/shake/flash, snow and
      ash weather, region music/ambience and a skippable cinematic player that restores input.
- [x] 1,827 automated checks passing (585 Phase 7 checks), nine new gameplay captures, all reports
      updated. Branch `phase-7/world-story`; `main` untouched.

## Phase 8 — audio repair and quality (done)

- [x] Root cause measured, not guessed: every sound played on one unmodified Master bus, so a
      boss pile-up summed to **+0.72 dBFS** and clipped. A windowed `--audio-probe` now reports the
      real mixer peak per scenario (`-2.9 dBFS` worst case after the fix).
- [x] Master / Music / SFX / Ambience / UI buses with static gain trims and a hard limiter at
      −1 dBFS; music and ambience crossfade on two voices instead of stop/restart, and the old
      overlapping fade tweens are killed before a new one starts.
- [x] Effect audio: 10 effect + 4 interface voices, at most 3 copies of one sound, a 35 ms gap per
      sound, and requests are dropped when the pool is full instead of stealing a voice mid-decay.
- [x] Assets regenerated at 44.1 kHz and imported as uncompressed PCM (they were silently QOA
      compressed on import). Loops are seam-crossfaded by `loopify()` instead of fading to silence,
      which removed the dip at every loop point; the village fire crackle was rebuilt with
      band-limited, quieter ember ticks and an ember rumble instead of raw noise bursts.
- [x] Settings: Master, Music, Effects, Ambience and Interface sliders, each with its own mute, and
      all values persisted; an existing settings file keeps the old music/effects values and gets
      the new defaults.
- [x] 2,090 automated checks passing (245 audio checks), plus a new `tools/audio_audit.py` that
      writes `assets/audio/audio_stats.json` for the suite. Branch `phase-8/audio-quality`;
      `main` untouched.

## Phase 7.1 — complete audio engine reconstruction (done)

- [x] Nine-bus mixer: Master, Music, Ambience, SFX, Combat, Footsteps, Weather, UI and
      Cinematics, each with its own trim and independent volume/mute; a Night-mode compressor and a
      hard limiter at −1 dBFS sit on Master.
- [x] Category routing by sound name (combat, weather, footsteps, interface, cinematics), a
      dedicated footstep pool, two crossfade voices for music/ambience, music priority for
      cinematic and boss cues, and scene cleanup so old one-shots cannot ring into a new scene.
- [x] Surface footsteps (grass, dirt, stone, wood, wet, snow, sand, three variants each), positional
      campfire and pond loops with distance attenuation, and a softer band-limited village fire bed.
- [x] Loop seams measured at 0.0000 after the de-clicked `loopify()`; all 68 assets regenerated at
      44.1 kHz and imported as PCM. Windowed stress peaks at −2.24 dBFS raw, −3.41 with the limiter,
      against +0.72 dBFS before the repair.
- [x] Settings panel rebuilt in two columns with nine categories, Mute All, Night mode, Reset,
      fullscreen and Back; old settings files migrate their ambience key and keep every saved value.
- [x] Development diagnostics overlay (`--audio-diag` / F10) with live peaks, pools, transition
      state and per-category previews, plus the non-interactive `--audio-probe`.
- [x] 2,244 automated checks (392 audio), screenshot refreshed, `AUDIO_SYSTEM.md` added. Branch
      `phase-7.1/audio-overhaul`; `main` untouched.

## Phase 7.2 — full-game repair and opening (done)

- [x] Root cause found instead of patching the text: the prologue marked the forest intro done, so
      the greeting and escort never ran; Talukdar was a static NPC; a goblin spawned 143 px from
      the awakening inside its detection range; vegetation was scattered before spawn clearings
      were protected; enemies ignored dialogue locks.
- [x] Real escort guide: road route, 88 px/s walk, waits at 150 px, resumes at 112 px, two
      checkpoints, name label, gold marker, HUD edge arrow, one-of-each arrival, saved-escort
      resume, death restart and stuck recovery.
- [x] Reserved world mask built before vegetation: awakening clearing, village thresholds and a
      three-tile road corridor. Canopies that would overlap a reserved cell are refused.
- [x] Passive opening corridor with normal aggression restored on arrival; monsters can no longer
      attack a player who is in dialogue, a cutscene or a menu.
- [x] Monotonic nine-step farming/gathering/trade tutorial driven by real plot, node and ledger
      events, plus a movement-lock safety net and a new `phase72` regression stage.
- [x] 2,271 checks with 0 failures, 27 of them new; input-driven walk from awakening to Ashmara;
      three inspected captures; a 600-frame windowed performance sample (6.94 ms average).
      Branch `phase-7.2/full-game-repair`; `main` untouched.

## Phase 8 — immersion polish (done)

- [x] Accessibility: **Less shake** scales camera trauma to 35%, **Fewer flashes** dims lightning
      and screen flashes, both persisted in the settings file and presentational only.
- [x] Read-only developer diagnostics on F11 (debug builds or `--diag`): scene, position, chapter,
      objective, tutorial step, escort leg and distance, movement locks, enemy/node counts, frame
      time, memory, audio peak and the last notification. No cheats or test shortcuts.
- [x] Contextual mentor dialogue: Talukdar's lines react to the escort, the raid, guild rank, the
      hour and the weather, and acknowledge the first harvest.
- [x] Mitu walks a daylight plaza routine and pauses during dialogue and chapter scenes; service
      NPCs stay at their stalls because their interaction volumes belong to those props.
- [x] 2,289 checks with 0 failures (18 new), settings and diagnostics captures inspected, and a
      windowed re-sample at 6.94 ms average frame time. Branch `phase-8/immersion-polish`;
      `main` untouched.

## Phase 8.1 — complete immersion and gameplay polish (done)

- [x] Fewer flashes now scales the world and region lightning pulses, the camera
      shake and the cutscene white flash.
- [x] NPC daily movement tests the next step against world geometry and the
      player before applying it.
- [x] Basic gamepad buttons and sticks are bound to every keyboard action at
      runtime.
- [x] Positional audio extended to monster deaths and animal pens through a new
      `Audio.play_sfx_at` one-shot API.
- [x] 2,292 automated checks passing (3 new Phase 8 checks), clean import and
      windowed launch verified. Branch `phase-8.1/complete-immersion`; `main`
      untouched.

## Next — deepening the life sim

1. **Villager routines.** Relationships and gifts now exist, but only the three guild adventurers
   walk a daily route. Give every villager working hours and a sleep schedule inside a home they
   actually enter.
2. **Artisan production.** A preserves jar and a cheese press that turn surplus crops and milk into
   higher-value goods with their own ageing timers, giving the late-game farm a second production
   chain.
3. **Festival games.** The four festivals currently grant a bonus and a banner; add the Harvest Bell
   crop contest and an Ember Night fire-lighting game on the plaza.
4. **Bespoke interiors.** Stormhold has streets and a gate; add a tavern, a guild branch and a
   market interior so the capital is explorable rather than a hub screen.

## Next — combat and adventure content

5. **More dungeons and biome variants.** A fourth and fifth layout family with new tilesets (moss,
   ice, lava) and room shapes beyond the current five-by-six grid.
6. **Dungeon modifiers.** Cursed (no healing), timed and elite variants that pay bonus renown, and
   a daily rotating "guild survey" that marks one dungeon for double reputation.
7. **Weapon upgrade tiers.** Named upgrade paths beyond steel for the five weapon styles and the
   armour tiers, with stat previews in the satchel; the tool tiers and forge are already in place.
8. **Boss summons.** A late Gorehorn phase that calls two goblins, and a Storm Barrow phase that
   raises wraiths, using the existing rail-free phase hooks and dungeon spawner.
9. **Escort and defense variety.** Escort carts that can be damaged, and siege nights with a gate
   to defend rather than only a kill count.
10. **Region-specific dungeons.** The five new regions share the existing dungeon layouts; add one
    dungeon family per biome (drowned causeway, ice chasm, ash vent) with their own hazards.

## Next — presentation and platform

9. **Controller support** and remappable input; on-screen prompts that swap glyphs.
10. **Audio pass.** Footsteps per surface, rain muffling, combat mix ducking, village chatter.
11. **Accessibility.** Larger UI scale option, reduced screen shake, damage-number toggle,
    hold-to-attack alternative.
12. **Performance and polish.** Object pooling for damage popups and particles, a frame-time budget
    check on low-end hardware, and a proper fade between regions.

## Explicitly out of scope

- Dinosaurs, vehicles, mechs, guns and the post-apocalyptic setting.
- Multiplayer, live service features, monetisation.
- 3D rendering.
