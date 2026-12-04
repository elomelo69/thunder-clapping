# Performance Report — Phase 7.2

## Method

A windowed probe was added to `src/world/world.gd` (`--perf-probe`). It boots
the real world, waits for the scene to settle, walks the player between three
village positions and records the wall-clock interval of 600 consecutive
frames, together with node count, static memory, video memory and enemy count.
It quits itself, so no window is left open.

```bash
./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --perf-probe
```

Machine: the development PC used for this phase, Windows, AMD Radeon RX 5500 XT
8 GB, GL Compatibility renderer, 640 × 360 viewport stretched to a 1280 × 720
window (the project's shipping window override).

## Result

```
PERF PROBE frames=600 seconds=4.17 avg_ms=6.94 p95_ms=8.27 worst_ms=8.56
           fps=144.0 nodes=4552 mem_mb=74.7 video_mb=71.9 enemies=9
```

A second run with a 1920 × 1080 window request, which the project's window
override clamps back to the 640 × 360 canvas scaled to the window, measured the
same frame pacing (`avg_ms=6.94`, `p95_ms=7.64`, `fps=144.0`, video memory
80.1 MB). The probe is limited by the monitor's 144 Hz presentation, so 144 FPS
is the ceiling, not a measured maximum.

## Reading the numbers honestly

- 6.94 ms average wall frame and 8.27 ms at the 95th percentile is comfortably
  inside a 16.6 ms (60 FPS) budget on this hardware while idle in the village
  with nine monsters alive. It does **not** prove 60 FPS at 1080p on weaker
  hardware: the game renders a 640 × 360 canvas and the GPU cost is dominated by
  scaling, and no low-end machine was available.
- 4,552 nodes is the whole Ashmara map: terrain layers, 28 plots, props,
  resources, NPCs, monsters, UI and particle layers.
- Static memory 74.7 MB and video memory ~72–80 MB are process totals reported
  by Godot, not a leak measurement. No long-session leak test was run in this
  phase.
- No per-frame allocation profiling was done. The new escort runs two distance
  checks and one `move_toward` per physics frame plus a marker bob; the tutorial
  ledger check runs twice a second.
- The new reserved mask adds one `PackedByteArray` of 4,480 bytes and a handful
  of extra checks during generation only.

## What changed for cost

| Change | Cost |
| --- | --- |
| `EscortGuide` node (sprite, label, marker, polygons) | One node tree while the escort runs; marker hidden afterwards |
| Passive corridor scan at spawn | O(enemies × route segments) once per spawn |
| `_distance_to_route` | Recomputed per spawn, ~10 segments |
| `_ensure_control` | A few boolean checks per frame |
| `HUD.set_guide_hint` | Only while the escort is active |
| `--perf-probe` | Development only |

## Not measured

- Combat-heavy 30-monster raids, dungeon rooms and all five Phase 7 regions.
- Long sessions, repeated scene transitions and memory growth.
- 1080p on hardware slower than the RX 5500 XT.
- Frame-time spikes from the cutscene player or the settings/audio panels.

Those remain open items for a performance pass with a profiler; no claim is made
that they are fine.


## Phase 8 re-sample

After the accessibility options, diagnostics overlay and villager routine:

```
PERF PROBE frames=600 seconds=4.17 avg_ms=6.94 p95_ms=8.14 worst_ms=9.37
           fps=144.0 nodes=4558 mem_mb=74.9 video_mb=73.9 enemies=9
```

The diagnostics overlay is hidden in this run and only samples every 0.25 s when
open. The node count rose by six (Mitu's schedule does not add nodes; the overlay
adds a panel and label). No meaningful change in frame pacing was measured.
