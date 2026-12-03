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

Ground is a hand-painted tile mix: grass with seven variants, forest floor, packed dirt, cobbled
stone, water. Edges are eroded stochastically so paths read as worn rather than drawn with a ruler.

## 4. Core loop

```
wake -> chores (water/plant/harvest, chop, mine, gather)
     -> sell / fulfil supply contract -> coins + XP
     -> craft better tools -> fight monsters -> guild commission
     -> rank up -> new region/boss -> repeat with better gear
```

The **daily supply contract** and the **guild commission board** are the two explicit goal setters.
Both rotate: contracts each in-game day, commissions each turn-in.

## 5. Systems

### Farming
- Tools: hoe, watering can (given by Rahima); seeds bought from Rafi.
- Steps: till → plant → water → grow → harvest. Untended or unwatered crops stall.
- Growth: 16 s per stage while watered; rice and carrot 4 stages, cabbage 3. The 300-coin
  irrigation upgrade auto-waters planted crops and doubles growth speed.
- Harvest yields 1 produce (2 with Green Thumb) and increments the harvest counter, which drives the raid trigger.
- Plot state (tilled, crop, stage, watered, ready) is serialized with the save.

### Gathering and crafting
- Trees take several axe swings and drop wood; rocks drop stone and occasionally ore; fibre bushes
  drop fibre. Nodes deplete and respawn after a cooldown.
- Workbench recipes: Iron Axe (3 wood, 2 stone, 1 ore), Iron Sword (2 wood, 3 stone, 2 ore),
  Leather Vest (4 fibre, 2 wood), Herbal Tonic (2 fibre, 1 cabbage).
- Equipment slots for weapon and armour; the sword adds +6 attack, the vest +2 defence, which is
  subtracted from every incoming hit (minimum 1 damage).

### Economy
- Coins from selling produce, monster drops and contracts; spent on seeds, potions and materials.
- Merchant shop uses per-item buy/sell prices from `ItemDB`.
- Supply contract options: 4 carrots / 3 cabbage / 5 rice / 8 wood, paying 70–110 coins plus XP.

### Combat
- Real-time, 8-directional. Light and heavy strings with different reach, damage and stamina cost.
- Dodge grants brief invulnerability and costs stamina; sprint drains it.
- Enemies telegraph with a wind-up, then a hurtbox; hit-stop and camera shake sell impact.
- Damage numbers, floating health bars, boss bar at the top of the screen.
- Enemy types: goblin (fast, weak), slime (slow, tanky, low damage), ogre (heavy hitter), Gorehorn
  (boss; ground slam with a wide shockwave). Each drops coins and a themed trophy: goblin fang,
  slime gel, ogre horn, Gorehorn's horn.

### Progression
- XP thresholds every 45 XP; each level raises max health and attack slightly.
- Skills unlock at levels 2–5: Power Strike, Nimble Step, Green Thumb, Thunder Fist.
- Guild ranks: **F** (0), **E** (150), **D** (400), **C** (800), **B** (1400), **A** (2200), **S**
  (3200) guild XP. Each commission pays guild XP and coins; ranks gate later regions.

### Time and weather
- A day lasts 180 s (07:00 start). Night darkens the world via a CanvasModulate and lights from
  lanterns, the campfire, the market and the guild.
- Weather cycles clear / rain / storm with rain particles, darker tint and looping ambience.

### NPCs and dialogue
- Dialogue box with speaker name, paged text and a typewriter reveal; choices are supported by the
  box API.
- Relationship-flavoured lines vary by story flags (before/after raid, guild member, rank).
- NPCs are interact zones with prompt labels; no schedules yet.

## 6. Content tables

### Crops

| Crop | Seed cost | Sell | Stages | Notes |
| --- | --- | --- | --- | --- |
| Rice | 14 | 20 | 4 | Contract favourite |
| Carrot | 10 | 16 | 4 | Fast early cash |
| Cabbage | 12 | 24 | 3 | Tonic ingredient |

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

### Skills

| Level | Skill | Effect |
| --- | --- | --- |
| 2 | Power Strike | +damage on heavy attacks |
| 3 | Nimble Step | cheaper dodge |
| 4 | Green Thumb | better harvest yields |
| 5 | Thunder Fist | +4 damage on light attacks |

## 7. Presentation

- 640 × 360 viewport, integer scaling, nearest-neighbour filtering, pixel snapping.
- Custom pixel font (Press Start 2P) at small sizes for HUD and dialogue; panel UI built from
  nine-patch style boxes drawn in code.
- Palette: warm wood and thatch, mossy greens, slate stone, storm blues for night and weather.
- Animated elements: four-frame swaying tree canopies, four-frame water tiles, drifting leaf
  particles in the forest, fireflies at night, rotating rain/fog/lightning, lantern and campfire
  point lights, soft character shadows, smoothed camera with trauma shake.
- Audio: two exploration themes, a village theme and a boss theme; forest/village/rain ambience;
  ~17 SFX for hits, tools, coins, UI and level-ups.

## 8. UX rules

- The HUD shows health, stamina, level, coins, day/time, weather, tracked objective (hidden when
  empty), interaction prompt, toasts and boss health.
- `E` always means "do the obvious thing here": talk, shop, craft, read the board, till, plant,
  water, harvest, chop, mine, gather.
- Panels pause the world; `Esc` backs out one level at a time.
- Failure is soft: the player respawns at the last checkpoint with health restored, keeps coins and
  inventory, and loses nothing except time.

## 9. Save model

One JSON slot in `user://` plus settings in `user://settings.cfg`. Persisted: position, health,
stamina, coins, inventory, level/XP/skills, day/time/weather, story flags, farm plots, kill counts, deaths,
equipment slots, guild XP/commissions/active commission, supply contract and checkpoint. Quick save/load uses the
same slot.
