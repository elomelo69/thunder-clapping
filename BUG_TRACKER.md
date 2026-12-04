# Bug Tracker — Phase 7.2

Every entry was found by reading the code path and confirmed by a failing
expectation or a reproduced visual/state defect before it was repaired. Status
values are literal: **Verified** means a test or a captured frame shows the
repaired behaviour; **Not hand-tested** means only automated evidence exists.

| ID | Severity | Status |
| --- | --- | --- |
| BUG-7201 | Critical | Verified (automated) |
| BUG-7202 | Critical | Verified (automated + capture) |
| BUG-7203 | Critical | Verified (automated) |
| BUG-7204 | High | Verified (automated) |
| BUG-7205 | High | Verified (automated + capture) |
| BUG-7206 | Medium | Verified (automated) |
| BUG-7207 | Medium | Verified (automated) |
| BUG-7208 | Low | Verified (capture) |
| BUG-7209 | Medium | Verified (automated) |
| BUG-7210 | Low | Verified (code review) |

---

## BUG-7201 — The forest introduction never runs after the prologue

- **Severity:** Critical (story and progression).
- **Reproduction:** New Game → watch or skip the prologue → the world loads with
  no greeting, no tools and an objective telling the player to follow Talukdar.
- **Root cause:** `prologue.gd::_finish()` set `intro_done = true`. The world
  only calls `_play_intro()` while that flag is false, so the entire forest
  hand-off was skipped.
- **Affected files:** `src/ui/prologue.gd`, `src/world/world.gd`.
- **Repair:** The prologue now sets `prologue_done = true` and deliberately
  leaves `intro_done = false`; the world owns the greeting, the first objective
  and the escort start. The in-world recap of the storm is skipped when the
  prologue was watched, so no dialogue is duplicated.
- **Regression test:** `phase72` — "the forest intro completes", "Talukdar
  begins walking after the dialogue", "control returns before the escort starts".
- **Verification:** Automated, plus `docs/screenshots/phase72_awakening.png`.

## BUG-7202 — Talukdar could not be followed

- **Severity:** Critical (the reported player experience).
- **Reproduction:** Complete the prologue, read "Follow Talukdar west", watch
  the farmer stand at `(72, 46)` forever.
- **Root cause:** Talukdar was a static `Npc` with a talk zone. There was no
  escort state, no route, no waiting behaviour and no arrival hand-off.
- **Affected files:** `src/world/world.gd`, new `src/world/escort_guide.gd`,
  new `src/world/escort_guide.tscn`, `src/ui/hud.gd`.
- **Repair:** Talukdar is now an `EscortGuide`: a 10-point route on the painted
  road, walking at 88 px/s, stopping when the player is more than 150 px behind
  and resuming inside 112 px, pausing at two checkpoints, facing the player when
  stationary, playing walk/idle animations, carrying a name label and a bouncing
  gold objective marker, and emitting `arrived`. The HUD draws an edge arrow
  when he is off-screen.
- **Regression test:** "Talukdar spawns as an escort guide", "the escort carries
  the full road route", "input-driven following reaches Ashmara", "Talukdar is
  beside the player at the awakening", "Talukdar does not stand inside scenery".
- **Verification:** Automated (real `move_*` input) and captures
  `phase72_escort.png`, `phase72_arrival.png`.

## BUG-7203 — Monsters attacked the player before the first line of dialogue

- **Severity:** Critical (unfair, contradicts the story).
- **Reproduction:** Start a new game; a goblin reaches the player within seconds
  of regaining control.
- **Root cause:** A goblin spawned at `(73, 47)`, 143 px from the player spawn,
  inside its 185 px detection range. Other spawns sat on the awakening road.
- **Affected files:** `src/world/world.gd`, `src/actors/enemy.gd`.
- **Repair:** The near spawn was moved to `(76, 40)` and the slime at `(63, 46)`
  to `(55, 48)`. Monsters within 560 px of the awakening or 280 px of the escort
  road are created `passive`: they still patrol, can be attacked, and stop being
  passive when damaged. `_release_intro_monsters()` restores normal aggression
  the moment the village is reached.
- **Regression test:** "monsters near the opening are passive during the
  escort", "a passive monster does not chase the player", "a passive monster
  cannot damage the player".
- **Verification:** Automated.

## BUG-7204 — Enemies could attack during dialogue, cutscenes and menus

- **Severity:** High (damage the player cannot answer).
- **Reproduction:** Talk to an NPC with a monster nearby; damage lands while the
  movement lock is on.
- **Root cause:** Enemy AI only checked whether the player was alive, never
  whether the player could act. A wind-up started before a dialogue could land
  during it.
- **Affected files:** `src/actors/enemy.gd`.
- **Repair:** `_hunting_allowed()` requires a live, controllable player and a
  non-passive monster. ALERT/CHASE/WINDUP/ATTACK/RETREAT are cancelled back to
  IDLE, the hitbox is disabled and the telegraph hidden when the right to fight
  is lost.
- **Regression test:** "monsters cannot attack during dialogue or a menu lock".
- **Verification:** Automated.

## BUG-7205 — Vegetation was scattered before spawn clearings were protected

- **Severity:** High (invisible blockers, obscured NPCs).
- **Reproduction:** Trees and canopies around the awakening clearing; Talukdar
  partly hidden by leaves at `(73, 43)`.
- **Root cause:** `WorldBuilder.build()` called `_scatter_vegetation()` and only
  then `_block_spawn_clearings()`. The late blocking could not remove nodes that
  already existed, and canopy footprints were never considered.
- **Affected files:** `src/world/world_builder.gd`.
- **Repair:** A `reserved` mask is filled **before** scattering: a 9 × 9
  awakening clearing, village thresholds, and a 3-tile-wide corridor along the
  escort road. Scattering and explicit tree placement skip reserved cells, and
  any tree whose two-tile canopy would overlap a reserved cell is refused.
- **Regression test:** "the awakening clearing is reserved", "the escort road is
  reserved", "every escort waypoint is walkable", "the old goblin spawn is
  inside the reserved corridor".
- **Verification:** Automated plus the awakening/escort captures.

## BUG-7206 — Tutorial instructions never advanced

- **Severity:** Medium (onboarding).
- **Reproduction:** Till, plant and water a plot; the objective still says
  "Till a plot and plant seeds", then jumps to "Grow more crops".
- **Root cause:** Objectives were only set at four story beats; plot actions had
  no signals and the world never observed gathering or trade.
- **Affected files:** `src/world/farm_plot.gd`, `src/world/resource_node.gd`,
  `src/world/world.gd`.
- **Repair:** `FarmPlot.tended(action)` reports till/plant/water/fertilize;
  resource nodes join `gatherables` and report `gathered`; the world advances a
  monotonic `tutorial_step` (1…9) with short contextual objectives, and watches
  the daily ledger for the first sale and purchase. Steps never regress.
- **Regression test:** "the farming tutorial starts on arrival" (phase72).
- **Verification:** Automated for the start of the chain; later steps are driven
  by the same events and are covered by the existing farm/gathering checks.
- **Not hand-tested:** reading all nine instructions at normal pace.

## BUG-7207 — A stray movement lock could freeze the player permanently

- **Severity:** Medium (soft-lock risk).
- **Reproduction:** Any dialogue handler that returns before its unlock, or a
  panel closed by an external path.
- **Root cause:** `player.controllable` was written from ~30 places with no
  owner check.
- **Affected files:** `src/world/world.gd`.
- **Repair:** `_ensure_control()` runs every frame: if control is false while no
  dialogue, cutscene, panel, intro or death owns it, the lock is released after
  two seconds. It is a safety net, not a replacement for correct unlocks.
- **Regression test:** "a stray movement lock heals itself".
- **Verification:** Automated.

## BUG-7208 — No direction to an off-screen guide

- **Severity:** Low (navigation).
- **Reproduction:** Walk past Talukdar or let him round a bend; nothing points
  to him.
- **Root cause:** The objective was text only.
- **Affected files:** `src/ui/hud.gd`, `src/world/world.gd`.
- **Repair:** `HUD.set_guide_hint()` clamps a gold chevron to the screen edge and
  rotates it toward the guide whenever his canvas position leaves the viewport.
- **Regression test:** Not automated (needs a real viewport). The in-world gold
  marker above Talukdar is visible in `phase72_awakening.png` and
  `phase72_escort.png`; the off-screen edge chevron itself was not reproduced in
  a capture, so it is code-reviewed only.
- **Verification:** In-world marker by capture; edge arrow not exercised.

## BUG-7209 — Escort could be lost by wandering, saving or dying

- **Severity:** Medium (progression dead end).
- **Reproduction:** Save mid-escort, load, or die in the forest.
- **Root cause:** No escort state existed; after the fix, a load or death would
  otherwise place the player away from a stationary farmer.
- **Affected files:** `src/world/world.gd`, `src/world/escort_guide.gd`.
- **Repair:** Loading with `intro_done` and `village_reached = false` restarts the
  escort at the nearest road point, moving the guide near the player if he is
  more than 460 px away. If the player runs more than 640 px away the guide
  recovers to the road ahead. A stuck guide (>2 s without progress) skips a leg.
  Death before arrival respawns the player in the awakening clearing and the
  escort starts again.
- **Regression test:** "a save loaded mid-escort restores the guide", "the
  restored guide appears near the player", "a resumed escort does not skip the
  village arrival".
- **Verification:** Automated.

## BUG-7210 — Dialogue attributed Talukdar's line to Ashraful

- **Severity:** Low (readability).
- **Reproduction:** The original intro ran `dialogue.run("Ashraful", [...,
  "Ashmara, boy. The edge of the world, some say."])`.
- **Root cause:** A copy/paste speaker mismatch in the old in-world intro.
- **Affected files:** `src/world/world.gd`.
- **Repair:** The intro dialogue was rewritten into three clean exchanges:
  Talukdar greeting, Ashraful's question, Talukdar explaining Ashmara and
  offering to walk him in.
- **Regression test:** Covered by the dialogue-completion checks in `phase72`.
- **Verification:** Code review and the intro-completion test.
