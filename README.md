# WildRacer

An open-world arcade racing game in the spirit of Forza Horizon, built with
**Godot 4.8**: one big valley, a festival site with ramps and boost pads, a loop
of glowing ring gates, three rival cars, drift-happy arcade physics, and a
menu → race → results loop with persistent best times.

## Controls

| Input                | Action                     |
| -------------------- | -------------------------- |
| `W` / `↑`            | Accelerate                 |
| `S` / `↓`            | Brake / reverse            |
| `A` `D` / `←` `→`    | Steer                      |
| `SPACE`              | Handbrake (drift)          |
| `SHIFT`              | Boost (drains boost meter) |
| `R`                  | Reset car                  |
| `ESC`                | Pause                      |
| Gamepad              | Left stick + triggers also work |

Drive through the highlighted ring gate; the arrow at the top of the HUD points
to the next one. Passing gates refills 30% of your boost meter. Boost pads
around the festival site refill 45%. Beat your best lap — it is saved to
`user://save.cfg`.

## Project layout

- `project.godot` — GL Compatibility renderer (works in browsers), 1280×720.
- `scenes/Main.tscn` — empty root; everything is built procedurally at runtime.
- `scripts/world.gd` (autoload `World`) — analytic terrain height field shared by
  visuals, physics and AI; gate layout and spawn helpers.
- `scripts/game.gd` (autoload `Game`) — game states (menu/countdown/race/pause/
  results), input registration, synthesized-audio playback, best-time persistence.
- `scripts/main.gd` — builds environment, terrain, props, gates, cars, camera, UI.
- `scripts/terrain.gd` — 171×171 vertex-colored terrain mesh + trimesh collision.
- `scripts/props.gd` — festival site: stage, containers, arch, ramps, boost pads,
  multimeshed trees/rocks, flags, hot-air balloons.
- `scripts/car.gd` — player `VehicleBody3D` arcade tuning; `scripts/car_mesh.gd`
  builds the low-poly car; `scripts/ai_car.gd` — rubber-banding rivals.
- `scripts/ring.gd` — gate rings; `scripts/car_camera.gd` — chase camera;
  `scripts/ui.gd` — HUD, menu, pause, results screens.
- `assets/sfx/*.wav` — sounds synthesized by `tools/gen_audio.py` (no external
  assets needed; regenerate with `python3 tools/gen_audio.py`).
- `tests/probe.gd` + `tests/Probe.tscn` — dev-only ClassDB/API dump.

## Building / running

The game needs a Godot 4.8 editor (or export template) binary. This repository
was developed against a from-source build:

```sh
git clone --depth 1 --branch 4.8-stable https://github.com/godotengine/godot
cd godot
scons platform=linux arch=x86_64 x11=no wayland=no tools=yes target=editor debug_symbols=no -j2
```

Run the game:

```sh
godot --path .            # editor
godot --path . scenes/Main.tscn
```

Headless smoke tests (CI-friendly):

```sh
godot --headless --path . --import
godot --headless --path . --quit-after 600                      # 10 s sim, zero errors
godot --headless --path . res://tests/RaceTest.tscn             # drives all 13 gates to the finish
```

The project pins `physics/3d/physics_engine = "Jolt Physics"` in
`project.godot`.

## Engine patches used for this build

Two small patches were applied to the engine source used here (not part of the
repo; documented for reproducibility):

1. **Jolt trimesh winding** (`modules/jolt_physics/shapes/jolt_concave_polygon_shape_3d.cpp`):
   the Godot→Jolt vertex swizzle made every upward-facing triangle read as a
   back face in this vendored Jolt version, which rejected all ray casts from
   above and all mesh contacts (cars fell through the terrain). The vertices
   are now passed through unswizzled.
2. **Omitted doc/editor translations** (`editor/translations/doc_translations.gen.cpp`,
   `editor/translations/editor_translations.gen.cpp`): the generated files were
   stubbed to keep compilation within memory limits; the editor simply runs in
   English.

## Web build

The project targets the `gl_compatibility` renderer and ships an export preset
(`export_presets.cfg`) for Godot's **Web** platform with threads disabled, so
the build runs without cross-origin isolation headers and works on shared
hosting. Export with:

```sh
mkdir build
godot --headless --path . --export-release "Web" build/index.html
python3 tools/serve_web.py build 8600      # http://localhost:8600
```
