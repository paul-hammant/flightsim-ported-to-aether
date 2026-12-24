# Prop Flight on ae3d: progress

The port of the three.js game in `../index.html` (design target: `../README.md`
and `../attempts.md`; plan: `../PORTING_PLAN.md`) to ae3d, pinned as the
submodule `ext/ae3d` at 50256be3 (moved to 940dca81 on 2026-12-21, see below), written in Aether (v0.989.0).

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
4. **The pin:** the same ae3d commit as Amberwick, 50256be3 (re-pinned to 940dca81 on 2026-12-21).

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

## Phase 4: the plane and the camera (done)

- `flight.plane`: the original's aeroplane, ~20 primitives in four
  `shapes.solid` blocks by colour (red fuselage, tips and fin; white wing,
  tailplane and spinner; dark cowl and gear; the glass canopy), the prop
  (two blades turning at 2 + throttle x 55 + speed x 0.4 rad/s) and its blur
  disc (alpha (speed - 6) / 70, to 0.32), every part parented to one root
  model turned Ry(-heading) Rx(pitch) Rz(roll).
- The chase camera: 9.5 m behind, 3.1 m up, eased at 1 - e^(-5 dt), looking
  6 m ahead and 1.2 m up; pure functions of the flight.
- `flight.controls`: throttle (W/S, Shift/Ctrl, the right stick), pitch
  (Up/Down, the left stick, pulled back nose up), bank (Left/Right, A/D, the
  left stick), brake (Space, pad A), reset (R, pad Y), mute (M, Back): six
  actions of the flight's own names, none of the engine's.
- `flight.game`: the state and the frame; dt clamped to 0.05 s as the
  original; R resets; the news printed (the panel comes in phase 5).
- Debug: `FLIGHT_POS`, `_HEADING`, `_SPEED`, `_THROTTLE`, `_PITCH`, `_ROLL`
  start in the air; `FLIGHT_HOLD=throttle,pitch,roll` holds the controls
  (for shots); `FLIGHT_LOG=1` prints the original's debug state each second;
  `FLIGHT_FLY=1` the engine's fly camera; `FLIGHT_CAM`/`_LOOK` a still one.
- Shots: shots/p4-runway (on the threshold), p4-takeoff (FLIGHT_HOLD=1,0.3,0
  for 4 s: airborne at 2.2 s, climbing at 21 m/s), p4-banked (a held left
  bank at 120 m, 51 degrees), p4-side (the plane close, from the side), -vk
  and -gl; the renderers agree.
- tests/test_chase.ae (8): the drawn nose on the velocity at any heading,
  pitch and bank (attempt 7), the left wing down in a left bank, the camera's
  offsets and easing, the prop's rate, the blur's alpha.
  tests/test_controls.ae (21): every name the flight's own, six actions, each
  key and pad button read as the model's controls, D not cancelled by the
  engine's strafe, R once a press. All seen failing against broken copies.

## Phase 5: rings and the HUD (done)

- `flight.dice`: the one seeded generator (Park-Miller), from the island's
  seed, so every test and demo repeats.
- `flight.rings`: one hoop at a time over land (ground > 4 m), 500 to 900 m
  away in any direction, else on the island when far offshore, height the
  plane's +-60 m kept within ground + 35 .. 450 m, facing the plane; a pass
  within 16 m: +100, +500 every fifth, the goal 10,000 once; the popped hoop
  grows 2.2 a second and fades over 0.35 s while the next appears. The hoop
  is a `shapes` torus, amber, emissive; the engine's bloom
  (`engine_set_post`) makes it glow a little, which the original cannot.
- `flight.panel` (`ae3d.hudvg`): the original's text panel top left (the
  stall warning in amber), the ring arrow and distance top right, the big
  message (AIRBORNE 1.6 s, LANDED 4 s, CRASHED 3 s, +100, the set bonus 2 s,
  the goal 6 s) and the help line; the sums are pure functions.
- Debug: `FLIGHT_RING=x,y,z`, `FLIGHT_RINGS=n` (n already taken), `FLIGHT_HUD=0`.
- Shots: shots/p5-ring-ahead (a ring 200 m ahead), p5-set-bonus (the fifth
  ring's message), -vk and -gl; the renderers agree.
- tests/test_rings.ae (18), tests/test_panel.ae (14). Every case seen failing
  against a broken copy (about 40 mutants; three tests were strengthened
  after mutants survived them: the height spread, the offshore fallback,
  the seed).

## Phase 6: scenery (done)

- `flight.scenery`: 650 trees by the original's rules and generator (ground
  3.5 to 15 m, not steep, clear of the runway's area, 0.7 to 1.5 x, turned at
  random), a tapered trunk and a flat-shaded cone from `flight.shapes`, one
  instanced model each, made instanced before being added (Amberwick's GL
  gap). They stand on the ground as drawn.
- The clouds are the engine's (`engine_set_clouds`), their shadows crossing
  the island (`engine_set_cloud_shadows`); the original's 42 sprite groups
  are not rebuilt.
- The island had too little relief against the original's shots (5% over
  20 m): the mountains' fBm now uses the Perlin noise at 2.2 x, summed, then
  held to +-1 (rock and snow on the tops, highest 42 to 52 m over six seeds);
  the other noises stay at 1.4 x clamped. The grade's saturation is back to
  1.0 (the grass read too saturated).
- Shots: shots/p6-landscape (seed 14, from where the original's
  landscape.png was taken), -vk and -gl. Against screenshots/landscape.png:
  the same kind of island (green lowland, rock and snow tops, the coast and
  sea beyond, trees), our sky's horizon greyer, no inland lakes (the
  original's shot predates attempt 8's inland floor, which removes them).
- tests/test_island.ae grows three cases for the trees' places (650; every
  rule; on the drawn ground), each seen failing.

## Phase 7: sound (done, not listened to)

- `flight.voice` (`ae3d.synth`): the drone (saw at the revs), the square
  partial at 2.02 x, the chop (FM pair at 0.25 x, ENGINE_GAPS #4), the wind
  (white noise through 500 Hz); revs 45 + throttle x 85 + min(speed, 40) x
  0.7; levels 0.04 + throttle x 0.10 and min(speed, 40) / 40 x 0.05; both 0
  muted (M, pad Back, `FLIGHT_MUTE=1`) or crashed; every change glided.
  The help line says "(muted)" when muted.
- tests/test_voice.ae (12): the numbers, the silence, the pitch, and the
  rendered spectrum (Goertzel at 100 Hz revs: the saw's third, the 202 Hz
  partial, the 75 and 125 Hz sidebands); each seen failing.
- **Not listened to by a person.** Every run here was silent
  (`AE3D_AUDIO=0`); the suite measures the parameters and the spectrum only.

## Phase 8: demos, coverage, polish

- `flight.demos`: the demos as one table (a builder block each): 1 take-off
  and climb, 2 seeks the rings and flies through them, 3 glides down onto
  the grass beside the runway, flares and brakes, 4 dives into a crash and
  the reset, 5 the stall and the way out, 6 take-off and a climbing left
  turn. Hands (throttle, pitch, roll, brake) and three that fly by what they
  see (hold_pitch, hold_speed, hold_sink with a flare, seek_rings). A demo
  gives the same Controls as the keys, so it flies the real model;
  `FLIGHT_DEMO=n` prints its words.
- tests/test_demos.ae (13): the table, and each demo flown over the island
  of seed 42: 1 airborne at 3.0 s; 2 four rings in two minutes; 3 lands at
  0.74 m/s down and stops; 4 crashes at 4.55 s and resets; 5 stalls at 2.8 s
  and flies out level above 21 m/s. Each case seen failing against a broken
  plan (two mutants, the nose-down push in demo 5 and the take-over guard,
  change nothing a run can see).
- Shots: shots/p8-demo2 (through a ring, +100), p8-demo3 (landed on the
  grass), p8-demo4 (crashed), p8-demo5 (nearing the stall at 375 m), -vk and
  -gl; the renderers agree. The big message moved down to a quarter of the
  height (the LANDED line ran over the panel).
- `coverage.sh`: Amberwick's, the game run through the six demos and four
  debug starts.
- Coverage (`./coverage.sh`): 1,509 lines; the suites run 48%, the demo
  runs 97.7%, either 98.9%. Not run by either: `game.reset` (the R key; no
  demo presses it) and a handful of single lines.
- Frame rate, 1280 x 720, demo 2 over the island: Vulkan 120 fps (the vsync
  cap; GPU shadows 1.8 ms, scene 4.3 ms), OpenGL 137 fps (shadows 2.1 ms,
  scene 3.6 ms), 57 draws.
- The sea calmed: swell 0.15, ripples' normals at 0.5, no foam (the white
  crests read as glitter from the air). `FLIGHT_SEA_SWELL`, `_RIPPLE`.
- Final shots: shots/final-runway, final-landscape (seed 14), final-coast
  (200 m off the south coast), final-rings (demo 2 through a ring), -vk and
  -gl; the renderers agree.

## What is and is not there, against the README

- In: taxi, take-off, landing anywhere judged only from the air (< 12 m/s
  lands and keeps rolling, harder crashes and resets after 3 s), the energy
  model (attempt 14's numbers), the ring challenge (over land, any
  direction, +100 / +500 a fifth / 10,000, the pop, the arrow and distance),
  the synthesized engine and wind with mute and silence on a crash, the HUD,
  R to reset, the island (fBm, falloff, plateau, colour bands), the sea, the
  runway with its asphalt and markings, 650 trees, clouds and their shadows,
  the chase camera, `FLIGHT_LOG` for the old `__debug.state`.
- Different, on purpose: the engine's own sky (tinted by a palette key), its
  clouds, sun, cascaded shadows and ocean instead of the original's shader
  sky, sprites, PCF and normal-mapped plane; the chop as FM (ENGINE_GAPS #4);
  the controls as axes so a stick (and a demo) can give part; a gamepad bound
  to the same actions; bloom on the ring.
- Not in: the sun sprite (the engine's sky draws its own sun); the
  original's "AudioContext on the first key" (the synth plays from the start,
  as a desktop program may).
- Not verified: nobody has flown it with a keyboard (every run here was
  hidden, driven by demos and FLIGHT_HOLD); no gamepad was connected; the
  sound was never heard (every run silent, `AE3D_AUDIO=0`); the R key in the
  running game is not run by any demo (the suites cover reset in the model
  and the rings, not `game.reset`).

Last verified on Aether 0.1023.0 (2026-12-24, tracking-only, no source change;
all suites pass, `build.sh` builds, the game not run). Before that, on Aether
0.1020.0 (2026-12-23, tracking-only, no source change;
all suites pass, `build.sh` builds, the game not run). Before that, on Aether
0.1010.0, ae3d 940dca81 (2026-12-21): all 10 suites
pass (141 cases) and `build.sh` builds `build/propflight`; the game itself was
not run (no window or GPU on that machine). v0.989.0 stays the floor.
