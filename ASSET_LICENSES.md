# Asset Licences and Provenance

## Summary

Every sprite, tile, icon, music track and sound effect in Thunder Clapping was generated for this
project by the Python scripts in `tools/`. No third-party art, audio, texture or model packs are
included. The only third-party files are the font and the engine itself.

| Asset group | Files | Origin | Licence |
| --- | --- | --- | --- |
| Actor sprite sheets | `assets/sprites/*.png`, `*.json` | `tools/gen_actors.py` | Original work, generated for this project |
| Guild receptionist sheet | `assets/sprites/npc_receptionist.png` | `tools/gen_actors.py` | Original work |
| Trophies, leather vest, leaf particle | `assets/art/ui/items/*.png`, `assets/art/fx/leaf.png` | `tools/gen_fantasy_art.py`, `tools/gen_world.py` | Original work |
| Animated water frames | `assets/art/tiles/water.png` | `tools/gen_world.py` | Original work |
| Terrain tiles, props, FX, UI atlases | `assets/art/tiles/`, `props/`, `fx/`, `ui/` | `tools/gen_world.py` | Original work |
| Village bench, flower planter, wood stack, field gate, animated lantern frames | `assets/art/props/bench.png`, `flowerbox.png`, `wood_stack.png`, `gate.png`, `lantern_*.png` | `tools/gen_world.py` | Original work |
| Rain splash particle | `assets/art/fx/splash.png` | `tools/gen_world.py` | Original work |
| Crops, soil, scarecrow, market, board, workbench, guild hall, item icons | `assets/art/crops/`, `assets/art/ui/items/`, `assets/art/props/` | `tools/gen_fantasy_art.py` | Original work |
| Music, ambience, SFX | `assets/audio/**/*.wav` | `tools/gen_audio.py` | Original work |
| Font | `assets/fonts/PressStart2P-Regular.ttf` | CodeMan38 / Google Fonts | SIL Open Font License 1.1 (`assets/fonts/OFL.txt`) |
| Engine | Godot 4.7.2 | Godot Engine contributors | MIT |

## Notes on generated content

No third-party art or audio was downloaded during the expansion or Phase 3 graphics passes. The requested asset sites
(itch.io, OpenGameArt, Kenney) were not needed: the existing procedural pipeline already provides a
single consistent visual style, and keeping everything code-generated avoids licence mixing and
attribution gaps. If external packs are added later, record each pack, its author, its licence and
any modifications in this file before committing.

- The generators are deterministic: they seed their own RNG per file, so re-running them produces
  the same assets (modulo deliberate code changes).
- The Phase 3 overhaul changed only the drawing code and the regenerated PNGs; no new pack, font,
  texture or sample entered the repository.
- Actors are drawn from a single skeletal rig (48 px cell, 8 directions, idle / walk / run / punch /
  kick / dodge / hurt / death). The same rig produces the player, NPCs and monsters with different
  proportions and palettes.
- Audio is synthesized with NumPy: square/triangle/noise oscillators, simple envelopes and
  procedural reverb-free mixing. No samples were used.
- No AI image or audio services were used; everything is code-drawn.

## Redistribution

Because all original assets were produced for this project, they may be redistributed with the
game. If you reuse the generators outside the project, credit is appreciated but not required.
The font must keep its `OFL.txt` and may not be sold on its own, per the OFL 1.1 terms.

## Font licence (summary, see OFL.txt for the binding text)

Press Start 2P is licensed under the SIL Open Font License, Version 1.1. It may be used, studied,
modified and redistributed freely as part of a larger work; it may not be sold by itself; any
derivative must not use the reserved font name without permission.

## Third-party code

The project uses only Godot's built-in classes and GDScript; there are no addons, plugins or
vendored libraries. The test runner and asset generators are plain GDScript and Python using
Pillow and NumPy (development-time only, not shipped).
