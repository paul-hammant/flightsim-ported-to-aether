# Prop Flight on ae3d: progress

The port of the three.js game in `../index.html` (design target: `../README.md`
and `../attempts.md`; plan: `../PORTING_PLAN.md`) to ae3d, pinned as the
submodule `ext/ae3d` at 50256be3, written in Aether (v0.989.0).

Build, play, look:

    ./build.sh && AE3D_ROOT=ext/ae3d ./build/propflight
    ./shoot.sh <name> [ENV=value ...]     # shots/<name>-vk.png and -gl.png, hidden, silent
    ./run_tests.sh                        # every suite in tests/

## Decisions (the plan's "decisions to make", each its recommended option)

1. **The hour and the look:** one fixed bright afternoon hour, as the README's
   shots show (`FLIGHT_HOUR` moves it for a look, it does not run).
2. **Noise:** the engine's (`ae3d.noise`, Perlin fBm), scaled to the
   original simplex's range; the island's character, not its exact shape.
3. **Gamepad:** in. The left stick pitches and banks, the triggers are the
   throttle, A brakes, the same actions as the keys.
4. **The pin:** the same ae3d commit as Amberwick, 50256be3.

## Phase 1: skeleton (done)

- `aether.toml`, `aether.sh` (Amberwick's aephysics copy, ENGINE_GAPS #1),
  `build.sh`, `shoot.sh` (hidden, `AE3D_AUDIO=0`), `run_tests.sh`.
- A window, the engine's sky at a fixed afternoon hour, its clouds, distance
  fog from 600 to 3,600 m, the engine's ocean (`ae3d.water`) at y = 0, the
  engine's fly camera.
- Shots: shots/p1-skeleton-{vk,gl}.png, the same on both renderers.

## Phase 2: the island (done)

- `flight.island`: the original's heights (fBm to ~50 m over a +2.4 m inland
  floor, rolling hills, the edge sunk between 1,600 and 2,500 m, the runway's
  plateau at 6 m graded over 120 m) from the engine's Perlin noise scaled
  and clamped to the simplex's range. Sampled once onto a 641 x 641 grid
  8.125 m apart: the engine's height field is made from the grid and drawn,
  and `island.height` reads the grid's own triangles (split as the field
  splits them), so the wheels and the rings stand on what is drawn.
- The colours (sea floor, sand, grass to forest, rock, snow, rock on slopes,
  warped edges, jitter) painted into a 2048 x 2048 picture
  (`ae3d.picture`), not vertex colours (Vulkan-only in ae3d).
- `flight.runway`: the slab (a cube scaled 36 x 0.6 x 640, top 0.2 m over the
  plateau), its asphalt painted speckle by speckle at ~15 cm a texel, the
  markings laid in a `shapes.solid` block; `runway.ground` is the slab's top
  over its footprint (attempt 6's `groundHeightAt`).
- `flight.shapes`: the shapes the pinned loader lacks (cone, tapered
  cylinder, half sphere, disc, torus) and boxes, in one trailing-block
  builder, to be swapped for the engine's later (ENGINE_GAPS #2).
- The sea: `ae3d.water` 40 km across at y = 0, a narrow shore fade and foam.
- The look: a `skypalette` key at the fixed hour (15:00) pulling the engine's
  sky toward a clear blue, the fog matched to the sky drawn at the horizon,
  600 to 3,600 m as the original's.
- `FLIGHT_SEED` fixes the island (`propflight: island seed n` is printed);
  `FLIGHT_CAM` / `FLIGHT_LOOK` stand a still camera anywhere.
- Shots (seed 42): shots/p2-threshold (from the runway's end), p2-coast (300 m
  over the south coast), p2-high (1,500 m), -vk and -gl; the renderers agree.
- tests/test_island.ae (12): the plateau flat under the corridor, the slab's
  top, the sea past 2,500 m, inland lowlands above the beach band, hills
  between 12 and 60 m, the grid's heights at and between its points, a seed
  one island. Every case seen failing against a broken copy.
- Not yet: from 1,500 m the fog (600 to 3,600 m, as the original) leaves the
  island pale; the original does the same. The sea's sparkle is strong.

## Phase 3: the flight model, headless (done)

- `flight.model`: the state (mode, position, heading, pitch, roll, speed, vy,
  throttle, the reset timer, and what the step said: AIRBORNE, LANDED,
  CRASHED, RESET), the controls as numbers (throttle, pitch, roll, brake:
  keys, a stick and a demo all make the same), and `step(f, c, dt, ground,
  ctx)` over a ground given as a function. Every constant keeps its original
  name and value; the sign conventions of attempt 7 are written once, in the
  module's head. No engine in it.
- One difference of form: the throttle, pitch and roll are axes (-1..1), so a
  stick or a demo can give half; full keys are exactly the original.
- tests/test_model_ground.ae (15), test_model_air.ae (16), test_touchdown.ae
  (10). Each case seen failing against a broken copy of the model (40 or so
  mutants: rates, limits, signs, the 1.6 scale, the crash threshold, the
  reset time, auto-reset after a landing, judging the roll, ...).
- Numbers worth knowing, from the suites: full throttle with the nose held up
  from rest lifts off after 2.2 s and 11.5 m; level at full throttle the
  speed settles at 34.2 m/s; seven seconds of full nose-up at full throttle
  end in the stall; three seconds of full nose-down gain over 10 m/s.
