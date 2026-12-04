# Manual Playtest Checklist — Phase 7.2 / Phase 8

Nothing in this repository claims these steps were performed by a human. They
are the pass a player or maintainer should run before calling the build
comfortable. Tick each line and note the time it took.

## A. Opening (the repaired path)

- [ ] Launch the game from the main menu. New Game.
- [ ] Watch the prologue to the end. Confirm: city night, the strike, the
  blackout, the forest card. No duplicated line, no missing portrait.
- [ ] Restart and skip the prologue. Confirm it lands in the same forest state.
- [ ] Talukdar is visible beside Ashraful, with a readable name label and a gold
  marker, not behind a tree or under the objective panel.
- [ ] Read the greeting. Confirm the speaker names are correct line by line.
- [ ] After the dialogue, Talukdar walks west. Follow him without sprinting.
- [ ] Stop walking. He should stop, turn and wait. Resume; he continues.
- [ ] Sprint far ahead, then walk back. He should still be on the road.
- [ ] Walk into the trees away from the road and return. No soft-lock, he is
  still reachable and the HUD arrow points at him when he is off-screen.
- [ ] Confirm no monster damages you before the village. A monster may be
  visible; it should not chase.
- [ ] Enter Ashmara. Confirm the arrival dialogue, the tool grant (hoe, watering
  can, axe, rice/carrot/cabbage seeds, 25 coins) and chapter 2.
- [ ] Walk back to the forest. Monsters should now chase and hit normally.

## B. Save and death during the opening

- [ ] Save mid-escort, quit to the main menu, Continue. Talukdar should be on
  the road near you, still walking to the village.
- [ ] Let a monster kill you after the escort. You should respawn at the village
  checkpoint, not the forest.
- [ ] Die before the escort ends (debug: engage a passive monster by hitting
  it). You should respawn in the awakening clearing and the escort should restart.

## C. Tutorial chain

- [ ] Follow the objective to the field, till with the hoe, plant rice, water it.
- [ ] Wait for the crop, harvest it. The objective should move to chopping wood.
- [ ] Chop a tree, split the logs at the workbench, sell at Rafi's stall, buy a
  seed. Each instruction should replace the last, never go backwards.
- [ ] Note whether the pacing feels like teaching or nagging.

## D. Combat, raid and guild

- [ ] Fight a goblin with light and heavy attacks, dodge, block and parry.
- [ ] Open the pause menu mid-fight. Confirm no damage lands while it is open.
- [ ] Harvest a second crop. Confirm the raid triggers, the village is defended
  and the guild invitation follows.
- [ ] Register with Lina, accept a commission, complete it and turn it in.

## E. Village life and presentation

- [ ] Talk to Talukdar after the raid, at night, in rain, and at rank E. Lines
  should differ and should not repeat the first greeting.
- [ ] Visit the market, kitchen, forge, workbench, home and guild panels. Check
  for clipped text at 640 × 360 and fullscreen.
- [ ] Fight at the pond and by the forge. Confirm positional loops stay bounded
  and do not stack when you run past repeatedly.
- [ ] Watch a full day/night transition and a weather change.

## F. Audio (human listening pass)

Use the ten-point checklist in `AUDIO_SYSTEM.md`. In particular: listen for
crackle at the rain loop seam, the boss pile-up, footsteps on grass/dirt/stone
and the interface clicks at low volume.

## G. Performance

- [ ] Play for 20 minutes with scene transitions, combat and menus. Watch for
  stutter or growing memory in the OS task manager.
- [ ] Record the in-game FPS overlay if the build has one (Phase 8 diagnostics:
  F11). Note the scene and the frame time.

## What to report

For every failure: what you did, what you expected, what happened, the scene and
the approximate in-game time. Do not adjust the build to hide a symptom; the
opening defect in 7.2 existed because the objective text was changed instead of
the experience.
