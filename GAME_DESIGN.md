# Thunder Clapping — Game Design

## 1. High concept

A cozy-but-dangerous fantasy life sim about a graduate who lost everything, rebuilt a life in a
remote village, and discovered he can fight. Farm by day, take guild commissions by night, and
push into the wilds beyond Ashmara.

- **Genre:** top-down action RPG / farming life sim.
- **Perspective:** elevated 2D top-down, Pokémon-inspired; 640 × 360 internal resolution, 2× window.
- **Tone:** warm village life, muted danger, a hero who is genuinely surprised to be useful.
- **Session shape:** 10–20 minute loops of chores, trading and one outing; the story gates open as
  the farm and the guild progress.

## 2. Story beats

0. **The prologue.** A short cinematic card sequence: no work for a master's degree, no rent, the
   road; the storm breaks and lightning takes him. Skippable, then the game fades into the forest.
1. **The storm.** Ashraful, broke and sleeping rough, is struck by lightning beside a road.
2. **The forest.** He wakes in Ashmara Wood. Talukdar the farmer finds him, gives him water, and
   walks him west to the village.
3. **The village.** Elder Rahima takes him in, gives him a hoe, a watering can and seeds, and points
   him at the untended field south of the houses.
4. **A new life.** Farming, woodcutting, crafting and market trade establish the daily loop; the
   supply contract board gives the first economic goal.
5. **The raid.** After the second harvest, goblins and an ogre fall on the village. Ashraful fights
   them off and is hurt doing it.
6. **The invitation.** The villagers, surprised by his stand, send him to Guildmaster Karim. At the
   guild hall, Receptionist Lina registers him at rank F and explains hunts and deliveries.
7. **The wilds.** Commissions and rank-ups open the eastern woods, where the horned ogre **Gorehorn**
   waits in a clearing.

The intro is delivered through the existing dialogue box, objectives in the HUD, and camera work;
no cutscene video is used.

## 3. World

One continuous map, 80 × 56 tiles at 32 px (2560 × 1792 px).

```
  north        guild hall ---- notice board
               |        village green + well
  west  farm --+-- market stall -- east road -- Ashmara Wood -- boss clearing
               |                                  (trees, rocks, slimes,
             player's hut                          goblins, ogres)
  south             farm field (14 plots)
```

- **Ashmara Wood (east/spawn):** dense trees, rocks, fibre, roaming monsters, Talukdar at the
  roadside. Player spawn and checkpoint.
- **Ashmara village (centre):** five buildings (player's hut, Talukdar's house, a third cottage,
  the guild hall, market stall), well, campfire, notice board, workbench, lanterns, banners, fence
  and flower details. NPCs: Elder Rahima, Merchant Rafi, Guildmaster Karim, Mitu.
- **Farm (west/south):** 14 tilled plots, scarecrow, fences, workbench and a track back to the
  village. Watered plots advance one growth stage every 16 seconds.
- **Boss clearing (far east):** frozen until the player steps into the trigger; then Gorehorn wakes.
- **Interiors and expeditions:** the guild hall is a separate walk-in interior in the village. The
  cave mouth east of the pond, the ruin arch in the east wood and the barrow gate in the far east
  each load a procedurally laid out dungeon; a mossy shrine behind the pond and the reeds at the
  water's edge hide secrets.

Ground is a hand-painted tile mix: grass with seven variants, forest floor, packed dirt, cobbled
stone, water. Edges are eroded stochastically so paths read as worn rather than drawn with a ruler.

## 4. Core loop

```
wake -> chores (water/plant/fertilize/harvest, feed animals, chop, mine, fish, forage)
     -> sell / daily orders / supply contract -> coins + XP
     -> craft tools, food and gear -> upgrade the farm and house
     -> take guild contracts -> hunt or dungeon -> turn in -> renown + reputation
     -> pass the rank trial -> harder contracts and dungeons -> repeat with better gear
```

The **daily supply contract** and the **guild commission board** are the two explicit goal setters.
Both rotate: contracts each in-game day, commissions each turn-in.

## 5. Systems

### Farming
- Nine crops: rice, wheat, potato, carrot, tomato, cabbage, onion, pumpkin and moonbell. Each has
  its own seed price, stage count, season window and base value.
- Steps: till → plant → water → (compost) → grow → harvest. Unwatered crops stall.
- Growth is a product of season (in season 1.15×, out 0.55×), weather (clear 1.06×, rain 0.92×,
  fog 0.82×, storm 0.70×), soil quality, compost (1.25×), irrigation (1.15×), hoe tier and Green
  Thumb. The Manor greenhouse lifts out-of-season crops back to normal speed.
- Harvest quality rolls plain / Fine / Prime from soil, compost, season, hoe tier, Green Thumb,
  weather and luck. Grades are separate items worth more at the stall and in daily orders.
- The original 14 plots can be doubled with the 450-coin south field. Hoe, can, axe, pickaxe and
  rod upgrade tiers come from the forge.
- Harvesting increments the count that drives the goblin raid; plot state, soil and fertilizer are
  serialized with the save.

### Gathering and crafting
- Trees, rocks, fibre bushes and herb patches have node health, tool requirements, fine-material
  odds and respawn timers (95/75/45/38 s). Iron and steel tools break them faster and improve the
  fine drop chance; herbs feed the kitchen.
- Four pond fishing spots use a weather-based catch table and a better-rod upgrade roll.
- 30 recipes across three stations. Workbench: firewood, planks, flour, feed, compost, rods, iron
  tools, weapons and armour. Kitchen: bread, stew, fish soup, pumpkin pie, moonbell tea. Forge:
  ingots, iron cuirass, iron pickaxe, steel axe/hoe/sword and the fine rod.
- Recipes unlock with crafting XP; each craft validates station, level, materials and output space
  before changing state.
- Equipment slots for weapon and armour; the sword adds +6 attack, the vest +2 defence, which is
  subtracted from every incoming hit (minimum 1 damage).

### Economy
- Coins come from produce, fish, animal goods, meals, monster drops, daily orders and commissions;
  they go into seeds, compost, feed, animals, buildings, land, storage upgrades and gear.
- Rafi's stall has finite stock that refills by 60% of the gap each day. Supply/demand heat raises
  buy prices and lowers sell prices, then halves overnight, so dumping 30 pumpkins in one day is a
  bad trade.
- Two daily orders ask for crops, fish, animal goods or cooked food and pay 1.55× base value; the
  separate supply contract still pays a flat bonus for a listed good.
- Every buy and sell is atomic and capacity-checked, and the home ledger records the day's income,
  expenses and net profit.

### Combat
- Real-time, 8-directional. Light and heavy strings with different reach, damage and stamina cost.
- Dodge grants brief invulnerability and costs stamina; sprint drains it.
- Enemies telegraph with a wind-up, then a hurtbox; hit-stop and camera shake sell impact.
- Damage numbers, floating health bars, boss bar at the top of the screen.
- Enemy types: goblin, slime, ogre and Gorehorn in the village and wood; cave slime, cave bat,
  goblin archer, cave guardian, ruin sentinel, ruin wraith, ogre brute, barrow wraith, storm
  champion, dungeon warden, Thunder Herald, world-breaker and exam champion in expeditions and
  trials. Each drops coins and themed materials: goblin fang, slime gel, ogre horn, cave crystal,
  beast hide, ruins tablet, wraith essence, ancient relic and Gorehorn's horn.

### Progression
- XP thresholds every 45 XP; each level raises max health and attack slightly.
- Skills unlock at levels 2–5: Power Strike, Nimble Step, Green Thumb, Thunder Fist.
- Guild renown (`guild_xp`) makes a rank **eligible**; `guild_rank` is certified only by passing that
  rank's practical trial. Requirements are renown, completed contracts, character level and gear
  score, so neither farming nor renown alone can promote the player.
- Trials spawn a real exam monster beside the guild and must be won without dying: two goblins
  (Bronze), an ogre (Iron), a ruin sentinel (Silver), a dungeon warden (Gold), the Thunder Herald
  (Platinum), and the world-breaker for S. Dying or abandoning clears the attempt.
- Achievements (16) span harvesting, kills by family, contracts, dungeon clears, rank and secrets.
  Titles (7) are equipped from the satchel; five grant +5–20% quest coins, Deep Delver grants +15%
  dungeon loot, and the story title Edge Walker grants +20% quest coins.
- Five regional reputation tracks (Ashmara, Eastwood, Deeps, Ruins, Barrow) rise from quests and
  add a small coin bonus at turn-in; they also colour the guild ID card.

### Property and livestock
- House tiers: Camp (30 storage), Cottage (350 c, 60), Farmhouse (900 c, 100) and Manor (1800 c,
  160, greenhouse). The chest stores goods to free satchel space.
- The south field (450 c), chicken coop (260 c) and barn (480 c) are bought from the home panel.
- Chickens (90 c, 4 per coop) lay eggs, cows (320 c, 2 per barn) give milk and goats (240 c, 3 per
  barn) give cheese. Each animal must be fed once a day; production appears at midnight and is
  collected from the pen or the home panel.

### Time and weather
- A day lasts 180 s (07:00 start); eight days make a season, and the season changes crop viability,
  growth speed and quality.
- Night darkens the world via a CanvasModulate and lights from lanterns, the campfire, the market
  and the guild.
- Weather cycles clear / rain / fog / storm with particles, tint and looping ambience; it also
  modifies crop growth and, for storms, harvest quality.

### NPCs and dialogue
- Dialogue box with speaker name, paged text and a typewriter reveal; choices are supported by the
  box API.
- Relationship-flavoured lines vary by story flags (before/after raid, guild member, rank).
- Rin, Sable and Bram follow a four-point daily schedule between the guild, plaza, market and pond,
  with personality lines, rivalry lines keyed to rank, and a persisted renown/contract ladder that
  advances at midnight. Other villagers are stationary interact zones with prompt labels.
- Secrets at the shrine and pond reeds open hidden quests; the guild board carries rumors that point
  at those places and at dungeon entrances.

## 6. Content tables

### Crops

| Crop | Seed cost | Sell | Stages | Season | Notes |
| --- | --- | --- | --- | --- | --- |
| Rice | 14 | 20 | 4 | Spring, summer | Contract favourite |
| Wheat | 12 | 18 | 4 | Spring, summer, autumn | Flour and feed |
| Potato | 15 | 23 | 3 | Spring, autumn | Stew ingredient |
| Carrot | 10 | 16 | 4 | Spring, summer | Fast early cash |
| Tomato | 18 | 27 | 4 | Summer | High-value summer crop |
| Cabbage | 12 | 24 | 3 | Spring, autumn | Tonic ingredient |
| Onion | 11 | 19 | 3 | Spring, summer, autumn | Stew and soup |
| Pumpkin | 22 | 42 | 4 | Autumn | Pie ingredient, slow |
| Moonbell | 40 | 80 | 3 | Autumn | Delicacy, tea ingredient |

### Guild commissions (rotating)

| Type | Target | Reward |
| --- | --- | --- |
| Hunt: goblins | 3 goblins | 70 coins, 25 XP, 60 guild XP |
| Hunt: slimes | 4 slimes | 55 coins, 20 XP, 50 guild XP |
| Hunt: ogre | 1 ogre | 120 coins, 45 XP, 110 guild XP |
| Delivery: firewood | 8 wood | 60 coins, 20 XP, 45 guild XP |
| Delivery: carrots | 5 carrots | 65 coins, 18 XP, 40 guild XP |

Five offers are posted each in-game day; only one may be active at a time. Deliveries consume the
goods at turn-in; hunts track kills automatically.

### Guild ranks

| Rank | Title | Renown | Quests | Level | Gear | Trial |
| --- | --- | --- | --- | --- | --- | --- |
| F | Novice | 0 | 0 | 1 | 0 | Register at the guild desk |
| E | Bronze | 150 | 3 | 3 | 6 | Slay two goblins |
| D | Iron | 400 | 8 | 6 | 16 | Put down an ogre |
| C | Silver | 800 | 15 | 9 | 32 | Break a ruin sentinel |
| B | Gold | 1400 | 24 | 12 | 55 | Defeat a dungeon warden |
| A | Platinum | 2200 | 34 | 15 | 80 | Silence the Thunder Herald |
| S | Mythril | 3200 | 46 | 18 | 105 | Face the world-breaker |

### Quests and dungeons

- **Board:** up to two story chapters, three dailies (seeded per day, rank-filtered), two weeklies
  drawn per seven-day week, hidden quests after their secret, and emergency defense contracts that
  bypass the board. Three accepted contracts at once; abandoning one loses reputation.
- **Objective types:** hunt (kill a monster family), gather/deliver (hand over items), travel
  (escort a follower to a region), explore (visit a region), clear (finish a dungeon) and defend
  (kill raiders at the gate). Rows preview tracks, reward coins/XP/renown/reputation and the rank's
  threat description.
- **Dungeons:**

| Dungeon | Rank | Rooms | Miniboss | Rare drop | Respawn |
| --- | --- | --- | --- | --- | --- |
| The Whispering Cave | F | 6 | The Cave Guardian | Cave Crystal | 2 days |
| The Sunken Court | C | 6 | Court Warden | Ancient Relic | 3 days |
| The Storm Barrow | B | 6 | The Thunder Herald | Wraith Essence | 4 days |

- Layout: a 41 × 27 grid, six 9 × 6 chambers, three-tile gaps and L-corridors, seeded by dungeon
  and day. Chests (one rare in the last room), spike traps, a miniboss and an always-open exit;
  completion pays coins, XP, renown and the rare material, and enemies/chests re-arm after the
  respawn timer. Player death revives at the dungeon entrance, never outside it.

### Skills

| Level | Skill | Effect |
| --- | --- | --- |
| 2 | Power Strike | +damage on heavy attacks |
| 3 | Nimble Step | cheaper dodge |
| 4 | Green Thumb | +1 harvest, faster growth and better quality |
| 5 | Thunder Fist | +4 damage on light attacks |

## 7. Presentation

- 640 × 360 viewport, integer scaling, nearest-neighbour filtering, pixel snapping.
- Custom pixel font (Press Start 2P) at small sizes for HUD and dialogue; panel UI built from
  nine-patch style boxes drawn in code.
- Palette: warm wood and thatch, mossy greens, slate stone, storm blues for night and weather.
- Animated elements: four-frame swaying tree canopies, four-frame water tiles, drifting leaf
  particles in the forest, fireflies at night, rotating rain/fog/lightning, lantern and campfire
  point lights, soft character shadows, smoothed camera with trauma shake.
- Audio: nine shared themes covering menu/village, exploration, prologue/storm, boss fights and the
  five regions (also used in farming, market, guild and dungeon scenes); forest/village/rain/weather
  ambience beds plus positional fire and water; over 40 SFX for hits, tools, planting, crafting,
  fishing, coins, animals, UI and story beats. All 68 assets are 44.1 kHz and route through nine
  buses (Master, Music, Ambience, SFX, Combat, Footsteps, Weather, UI, Cinematics), each with its
  own trim, volume and mute; music and ambience crossfade between two voices and effects are
  throttled per sound so repeated hits cannot stack. Footsteps follow the surface underfoot, the
  plaza fire and pond are positional 2D emitters, and a Night mode compressor reduces dynamic range
  for headphones or late play.

## 8. UX rules

- The HUD shows health, stamina, level, coins, day/time, weather, up to three live contracts (plus
  an active promotion trial), the story objective when no contracts are tracked, interaction prompt,
  toasts and boss health.
- `E` always means "do the obvious thing here": talk, shop, craft, read the board, till, plant,
  water, harvest, chop, mine, gather.
- Panels pause the world; `Esc` backs out one level at a time.
- Settings offers Master, Music, Effects, Environment, Combat, Footsteps, Weather, Interface and
  Cinematics volume, each with its own mute, plus Mute All, Night mode and Reset; muting keeps the
  stored level so unmuting restores the player's choice. The panel shows all nine categories at
  once in two compact columns.
- Failure is soft: the player respawns at the last checkpoint with health restored, keeps coins and
  inventory, and loses nothing except time.

## 9. Save model

One JSON slot in `user://` plus settings in `user://settings.cfg`. Persisted: position, health,
stamina, coins, inventory, level/XP/skills, day/time/weather, story flags, farm plots (including
soil and fertilizer), kill counts, deaths, equipment slots, guild rank/renown/commissions/active
commission, supply contract, checkpoint, house level, farm expansion, buildings, storage,
livestock, market stock/heat, daily orders, ledger, crafting XP, the Phase 6 quest log and board,
completed quests, exam, achievements, titles, regional reputation, dungeon state (chests, rooms,
cleared day, runs, miniboss), stat counters, secrets, rival ladder, pending defense, visited
regions and escort, plus the Phase 7 chapter, seen chapters/story beats, discovered regions,
travel points, lore, relationships, powers/current power/cooldowns/uses and festivals seen.
Quick save/load uses the same slot; the schema version stays at 2 and every Phase 5, 6 and 7
field is optional on load.

## 10. Phase 7 — campaign, regions and relationships

### The campaign

Seven chapters, each a gate rather than a cut-scene counter:

| # | Title | Trigger | Opens |
| --- | --- | --- | --- |
| 1 | The Man Who Fell from the Sky | prologue completes | the forest and village road |
| 2 | A Second Chance | tools and field given in Ashmara | Static Spark, Mistwood's road hint |
| 3 | Life in Ashmara | first harvest | village trust work, forest discovery |
| 4 | The Night of Monsters | raid cleared | Storm Sight, guild invitation |
| 5 | The Adventurers' Guild | registration at rank F | quest board, promotion ladder |
| 6 | Beyond the Village | first contract turned in | all five regional roads |
| 7 | The Mystery of the Thunder | all three inscriptions read | the capital's rank gate, the answer |

Advancement is one-way and pays each chapter's coins/XP once. Chapters grant powers by chapter
number, so a skipped milestone cannot leave a power orphaned.

### Regions

| Region | Zone recipe | Level | Weather | Monsters | Hook |
| --- | --- | --- | --- | --- | --- |
| Ashmara Village | village | 1 | clear | raid goblins | home, market, guild |
| Ancient Whispering Forest | forest (existing world) | 3 | clear/rain | slimes, goblins | forest lore, shrine |
| Mistwood Swamp | swamp | 6 | fog | mire toad, bog wisp, swamp lurker | drowned road inscription, hollow |
| Frostveil Mountains | frost | 9 | snow | frost wolf, ice wraith, frost giant | trail marker, ice cave |
| Emberfall Valley | ember | 12 | ash | ember imp, ash hound, magma brute | vent cache |
| Forgotten Ruins | ruins | 14 | fog | ruin sentinel, ruin wraith, stone choir | three-rune puzzle, sky's debt inscription |
| Stormhold, the Capital | city | 16 | clear | none (safe city) | rank-gated gate, capital seal |

Every playable region is built by `RegionBuilder` from the same 48 × 34 recipe: a border, a
trail from the spawn to a landmark, terrain and overlay painting with per-zone tiles and tints,
water collision, prop scatter, resource nodes, monster spots and anchors (waystone, exit, spawn,
lore, secret, puzzle). A region therefore costs a data row plus props, not a hand-built map.

### Relationships

Six villagers (Talukdar, Rahima, Rafi, Karim, Lina, Mitu) have a role, likes and four tiers of
lines. Trust runs Stranger → Neighbour (20) → Friend (50) → Confidant (90), capped at 100.
Talking once a day grants 2 points; a gift grants 8, doubled when it is a liked item; quests and
festivals add their own. Talukdar's tier adds up to +6% XP; Rafi's tier cuts his prices to 97/94/90%.

### Storm powers

| Power | Chapter | Stamina | Cooldown | Effect |
| --- | --- | --- | --- | --- |
| Static Spark | 2 | 18 | 40 min | burst damage in a 96 px circle |
| Storm Sight | 4 | 10 | 60 min | reveals nearby points of interest and hidden lore |
| Thunder Step | 6 | 26 | 75 min | short dash with a lightning burst |

Damage is `base + level × 0.8`, so powers supplement a weapon rather than replace it. Cooldowns
are measured in in-game minutes on the day clock.

### Festivals

Four dates, one per season (spring 3, summer 5, autumn 4, winter 1), each with a blurb and a
bonus: renown, market discount, crop price and gift value. The HUD announces the day and the
bonus is applied at the market and in relationship gains.


## 11. Opening flow (Phase 7.2)

The opening is a guided sequence, not a spawn into a hostile map.

1. The prologue owns the city, the unemployment, the strike and the awakening
   card. Watching or skipping it both end with `intro_done = false`.
2. The world loads in the awakening clearing with Ashraful on the ground and
   Talukdar already beside him. The camera pushes in slightly so both are in
   frame, and Talukdar greets him by name before any control is handed over.
3. The escort begins. Talukdar walks the painted road west toward Ashmara at
   88 px/s — slower than Ashraful's 98 px/s walk — and waits when the player is
   more than 150 px behind. He resumes inside 112 px, pauses at two checkpoints,
   faces the player while stationary, and carries a name label and a gold marker.
   The HUD shows an edge arrow when he is off-screen.
4. Monsters within 560 px of the clearing or 280 px of the road are passive
   during the escort. They still patrol and can be attacked; hitting one wakes
   it. No monster may attack while the player is movement-locked.
5. Reaching the village threshold ends the escort. Talukdar turns, the arrival
   dialogue runs, and the starter kit (hoe, watering can, axe, rice/carrot/
   cabbage seed, 25 coins) is granted exactly once. Tools are tied to
   `tools_given`, so a reload cannot duplicate them.
6. Chapter 2 starts with the tutorial: till → plant → water → harvest → chop
   wood → split firewood → sell → buy. Each step is a short objective driven by
   the action itself. Steps only move forward; a player who skips ahead is not
   pushed back.
7. Normal aggression returns the moment the village is reached, including on the
   road back out.

Recovery rules: saving mid-escort and reloading puts Talukdar on the nearest road
point; dying before arrival respawns Ashraful in the clearing and restarts the
walk; if the player runs more than 640 px away the guide relocates to the road
ahead; a guide stuck for more than two seconds skips a route leg.

The route ends at the village threshold rather than inside the plaza. The market,
well and guild props make the plaza a poor escort corridor, and the arrival scene
is staged there instead.


### Accessibility (Phase 8)

Two optional settings sit beside Fullscreen: **Less shake** reduces camera trauma
to a third, and **Fewer flashes** dims lightning and screen flashes to roughly a
third of their alpha. Both persist in the settings file, default to off, and are
purely presentational. A read-only diagnostics overlay (F11, debug builds or
`--diag`) shows scene, position, chapter, objective, tutorial and escort state,
movement locks, counts, frame time and audio peak; it contains no cheats.

### Villager routines (Phase 8)

Mitu walks a six-point loop around the open plaza between 07:00 and 19:30 at
26 px/s and pauses whenever the player is in dialogue or a cutscene. Talukdar's
escort is a dedicated guide, not a schedule. The service NPCs (Rafi, Rahima,
Lina, Karim) stay at their stalls and desks so their interaction volumes do not
move away from the props they belong to.
