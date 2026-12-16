# Porting Prop Flight to ae3d

A plan for porting this three.js flight simulator to the ae3d engine, written
in Aether, with the same choices as the Amberwick Farm port
(`~/qwen-4-35b-swarm-amberwick-farm/port-ae3d`). Written 2026-12-16 from a read
of `index.html` (712 lines), `README.md` and `attempts.md`. Nothing has been
ported yet.

## The rules, carried over from Amberwick

- **The design target is `README.md`** ("Game features" and "Internal
  functionality") plus the fourteen entries of `attempts.md`, which record what
  each number is for. `index.html` is reference for numbers only: the port is
  written for ae3d, not transliterated.
- **Aether only.** No C, no other languages, no external libraries, no asset
  files. Everything (terrain, textures, the plane, the sound) is made at run
  time, as it is in the original.
- **The engine's own feature for each job.** Where ae3d has the thing (a sky by
  the hour, clouds, a height field, water, a synth), the port uses it and does
  not rebuild the three.js version of it.
- **Trailing-block builders** for anything that reads as a description (the
  plane's parts, the runway's markings, the sound's voices, a demo's plan), per
  aether's `docs/closures-and-builder-dsl.md`.
- **ae3d is pinned** as a submodule under `port-ae3d/ext/ae3d`, at the same
  commit Amberwick uses (50256be3) unless it has been moved forward by then. It
  is not moved from inside the port, and ae3d is edited only if really needed.
- **Every step ends with screenshots on both renderers**: Vulkan by default,
  OpenGL with `AE3D_API=opengl`. A step that passes its numbers but looks wrong
  is not done.
- **Tests in `tests/`** (`std.spec`), run after every change, at more than one
  level, with mocks at the seams. A new test is shown to fail before it is
  trusted (break the code, watch it fail).
- **Debug starts through environment variables**, never through code edits.
- **Commit after every working step**, locally. This repository is a clone of
  `harryherbig/qwen4-flightsim`: nothing is pushed and no pull request is
  opened.
- **Three failed approaches, then write it up** in `ENGINE_GAPS.md` (or
  `AETHER_GAPS.md` for the language) with the smallest program that shows it,
  work around it, and move on.
- `PROGRESS.md` is kept current: what each phase did, what it does not do yet,
  the shots, the tests.

## Size

| | Amberwick Farm | Prop Flight |
|---|---|---|
| Original JavaScript | about 52,000 lines | 712 lines, one file |
| Port | about 43,000 lines of Aether, 24 suites | expect 1,500 to 2,500 lines, 6 to 8 suites |

This is a small port. Most of the work is the look (terrain, water, sky) and
getting the flight model's feel exactly as the original's, which is where the
tests go.

## Layout

```
port-ae3d/
  aether.toml  aether.sh  build.sh  shoot.sh  run_tests.sh  coverage.sh
  ext/ae3d/                 the pin (submodule)
  src/main.ae               the engine's settings, the script's start and update
  src/flight/model/         the flight model: state, controls in, state out
  src/flight/island/        heights, colours, the height field, the water
  src/flight/runway/        the slab, its markings, groundHeightAt
  src/flight/scenery/       trees, the far sea
  src/flight/plane/         the aeroplane's model, the prop, the chase camera
  src/flight/rings/         the ring challenge
  src/flight/voice/         the engine's sound and the wind
  src/flight/panel/         the HUD, the ring arrow, the messages
  src/flight/demos/         scripted flights, by number
  src/flight/debug/         the environment variables
  tests/  shots/
  PROGRESS.md  ENGINE_GAPS.md  AETHER_GAPS.md
```

The scripts are Amberwick's with the names changed. `aether.sh` keeps its
aephysics workaround (ENGINE_GAPS #7 there: a name declared twice, refused by
Aether v0.989) for as long as the pin needs it.

## What maps to what

| Original (three.js) | Port (ae3d) | Notes |
|---|---|---|
| 5,200 m plane, 640 x 640 quads, heights from simplex fBm with an island falloff and a runway plateau | `physics.heightfield` of 641 x 641 points 8.125 m apart, `field_from_function`, drawn with `heightfield_draw` | One function gives the heights for drawing, the wheels and the rings, as `groundHeightAt` does now. Amberwick's valley is 801 x 801, so the size is known to work. |
| `simplex-noise` (vendored) | `ae3d.noise` if its 2D noise is close enough in character; otherwise the same simplex written out in `flight.island` | The island's exact shape is not a requirement (the seed is random per load); its character is: mountains to about 50 m, rolling hills, a coast. |
| Vertex colours in noise-warped bands (sea, sand, grass, forest, rock, snow) | A 2,048 x 2,048 picture painted from the same bands (`ae3d.picture.register_rgba`), laid over the field | Vertex colours are drawn only by Vulkan in ae3d (Amberwick ENGINE_GAPS #2), so the colours go into a texture, as Amberwick's ground does. |
| 24 km water plane with a drifting procedural normal map | `ae3d.water` (the engine's ocean surface) at y = 0 | Calm settings: this is a sea seen from the air, with sparkle and no big swell. The original's z-fight fixes (attempt 8) are not needed if the engine's water and depth behave; check at the coast from 300 m up. |
| Gradient sky shader, sun sprite, hemisphere and directional light, PCF shadows | `engine_set_time_of_day` at a fixed mid-afternoon hour, the engine's sky, sun and cascaded shadows; `engine_set_shadow_distance` | No custom sky shader. The shadow following the plane is the engine's cascades. |
| 42 groups of cloud sprites drifting in x | `engine_set_clouds(cover, wind)` and `engine_set_cloud_shadows` | The engine's own clouds, lit by its sun. Sprites are not rebuilt. |
| Linear fog 600 to 3,600 m | `engine_set_fog(core.fog_distance(...))`, plus height fog if it reads well from altitude | |
| Runway: a 36 x 0.6 x 640 m slab 0.2 m proud, asphalt canvas texture, painted markings | A cube scaled to the slab, a painted picture for the asphalt, markings as thin boxes or a decal (`ae3d.decals`) | Keep the slab top as the wheels' height (`STRIP.top`), attempt 6. |
| 650 instanced trees (cylinder trunk, cone crown) placed by height and slope | One instanced model per part, placed by the same rules; or `ae3d.scatter` if its rules cover height and slope | The loader has cube, sphere, cylinder, capsule, plane, quad and grid: **no cone**. A cone is a small mesh built with `core.mesh_push_vertex` / `mesh_push_triangle`. |
| The plane: about 20 primitives in a group | `plane.model(e) { fuselage(...) wing(...) ... }`, a trailing-block builder over cubes, cylinders and a half sphere, parented so one transform moves it | The prop spins as its own model; the blur disc is a quad whose alpha follows speed. |
| The ring: a torus, emissive, popped by growing and fading over 0.35 s | A torus mesh built once in code, `core.model_set_emissive`, alpha and scale for the pop | **No torus in the loader** either. Bloom (`engine_set_post`) makes it glow, which the original cannot. |
| Chase camera: 9.5 m behind, 3.1 m up, eased, looking 6 m ahead | The same sums on the engine's camera in the script's update | Pure function of the flight state, so it is tested without a window. |
| HUD: a text panel, a ring arrow with distance, a big centred message, a help line | `ae3d.hud` text over `ae3d.hudvg` rounded panels; the arrow a rotated vector shape | |
| WebAudio: sawtooth drone, square partial at 2.02x, 0.25x LFO chop, low-passed noise for wind | `ae3d.synth` voices declared in a builder, parameters set each frame from throttle and speed | Not `ae3d.enginevoice`, which plays an engine from a recording: this game has no asset files. |
| Keyboard state (`keys[e.code]`) | `ae3d.input` actions bound in one place (`throttle_up`, `pitch_up`, `bank_left`, `brake`, `reset`, `mute`), with a gamepad bound to the same actions | Check the names against the engine's own bindings (Amberwick's `test_controls`): two of Amberwick's bugs were a name the engine already had. |
| `window.__debug.state` for automated checks | `FLIGHT_LOG=1` prints the same state each second; tests read the model directly | |

## The flight model is the port

The feel of this game is about sixty lines of `step(dt)`. It ports as a module
with no engine in it:

```
flight.model.step(state, controls, dt, ground)   // ground: fn(x, z) -> height
```

- `State`: mode (GROUND, AIR, CRASHED), position, heading, pitch, roll, speed,
  vy, throttle, reset timer.
- `Controls`: throttle up/down, pitch, roll, brake, as numbers. The keyboard,
  a gamepad and a demo's script all produce the same struct, so a demo flies
  the real model.
- Every constant keeps its original name and value (`THRUST` 14, `DRAG` 0.012,
  `V_STALL` 16, `PITCH_RATE` 1.15, `ROLL_RATE` 2.4, `MAX_PITCH` 1.15,
  `TOUCHDOWN_VS` 12, the 1.6 gravity scale, `BRAKE` 9).
- The sign conventions from attempt 7 (heading 0 faces -z; the model's yaw is
  minus the heading) are written down once, in this module, and tested.

## Phases

Each ends with shots on both renderers, the suites green, `PROGRESS.md`
updated and a commit.

1. **Skeleton.** `aether.toml`, the scripts, the pin, a window, the sky at the
   chosen hour, fog, the fly camera. Shot: an empty sky and sea.
2. **The island.** Heights, the height field, the painted colours, the water,
   the runway plateau and slab. Shots from the runway threshold, from 300 m
   over the coast, and from 1,500 m. `FLIGHT_SEED` fixes the island.
3. **The flight model, headless.** `flight.model` and its suite, before any
   aeroplane is drawn. No shot; this is the one phase that ends on numbers.
4. **The plane and the camera.** The model, the prop, the chase camera, the
   controls. Take off, turn, land. Shots on the runway, airborne, banked.
5. **Rings and the HUD.** `landSpot`, the ring, the pop, the score, the arrow,
   the messages. Shots of a ring ahead and of the set bonus message.
6. **Scenery.** Trees, clouds and their shadows, the final fog and grade.
   Compare against `screenshots/landscape.png` and `ring-challenge.png`.
7. **Sound.** The four voices, muting, silence on a crash. Listened to by a
   person; the suite checks the parameters only.
8. **Demos, coverage, polish.** Scripted flights, `coverage.sh`, the frame
   rate on both renderers, anything the hands-on pass turns up.

## Tests

| Suite | Level | What it holds |
|---|---|---|
| `test_model_ground` | pure | throttle and brake on the roll, rolling resistance, nose-wheel steering scaled by speed, lift-off only above 0.95 x `V_STALL` with the nose pulled up |
| `test_model_air` | pure | pitch and roll rates and limits, self-centring, banked turn rate, `vy = speed x sin(pitch)`, the stall (sink and nose drop under 16 m/s), speed traded for height at the 1.6 scale (attempt 14's numbers: full nose-up bleeds into the stall; a dive hands speed back) |
| `test_touchdown` | pure | judged only from the air: faster than 12 m/s down crashes and resets after 3 s; slower lands and keeps rolling (attempt 9: no auto-reset); level contact becomes GROUND with no message (attempt 4) |
| `test_island` | pure | the plateau is flat at `RUNWAY_Y` over the corridor, the slab top is 0.2 m above it, the island is under the sea past 2,500 m, inland lowlands stay above the beach band (attempt 8) |
| `test_rings` | pure, seeded | always over land (height above 4), 500 to 900 m off in any direction, altitude clamped to ground + 35 .. 450, the fallback when far offshore, 100 a ring, 500 more every fifth, the goal at 10,000, reset clears the score |
| `test_panel` | pure | the arrow's angle wrapped to +/-180 degrees relative to the heading, the distance, the stall warning, the km/h figure |
| `test_voice` | synth without a device | rpm = 45 + throttle x 85 + min(speed, 40) x 0.7, the partial at 2.02x, the chop at 0.25x, gains zero when muted or crashed |
| `test_controls` | headless engine | every action bound once, none colliding with the engine's own |
| `test_demos` | headless engine | each demo's plan flies the real model to its end state: airborne by a given time, a ring taken, a gentle landing, a crash, a stall |

The random seed (`Math.random` for rings, the noise seed for the island) is one
seeded generator in the port, so every test and every demo repeats.

## Debug starts

| Variable | Effect |
|---|---|
| `FLIGHT_SEED=n` | the island and the rings from seed n (default: random, as now) |
| `FLIGHT_POS=x,y,z` `FLIGHT_HEADING=deg` `FLIGHT_SPEED=m/s` | start in the air there |
| `FLIGHT_THROTTLE=0..1` | start with that throttle |
| `FLIGHT_RING=x,y,z` | the first ring there |
| `FLIGHT_DEMO=n` | fly demo n (1 take-off, 2 a ring, 3 a landing on grass, 4 a crash, 5 a stall and recovery) |
| `FLIGHT_LOG=1` | the old `__debug.state`, printed each second |
| `FLIGHT_MUTE=1` | start muted |

`shoot.sh name ENV=...` is Amberwick's: a frame after N fixed frames, as
`shots/name-vk.png` and `shots/name-gl.png`.

## Known engine gaps that will come up

From Amberwick's `ENGINE_GAPS.md`; each already has a workaround to copy.

- Vertex colours are Vulkan-only (#2): the island's colours go in a picture.
- OpenGL does not see instancing turned on after a model is added (#8): make
  the trees instanced before adding them to the engine.
- aephysics declares one name twice (#7): `aether.sh`'s patched copy.
- The loader has no cone and no torus: two small meshes built in code. Worth
  writing up as a gap (`loader.cone`, `loader.torus`) when the port starts.

Likely new ones to watch for: depth precision between the sea and the coast at
several kilometres (the original needed a near plane of 0.5 and a polygon
offset); the water's look from high altitude; shadow range at 400 m of height.

## Decisions to make before starting

1. **The hour and the look.** The original is a fixed bright afternoon. Keep
   one fixed hour (recommended, it is what the README shows), or let the day
   run as Amberwick's does?
2. **Noise.** The engine's noise for the island's shape (recommended if it
   looks right) or the original simplex ported exactly?
3. **Gamepad.** The original is keyboard only. Binding a stick to the same
   actions costs little; in or out?
4. **The pin.** The same ae3d commit as Amberwick, or whatever it has been
   moved to by the time this starts?

## Done means

- Every bullet of the README's "Game features" works and is seen in a shot or
  held by a test.
- A person has flown it: taken off, taken five rings, landed on grass, taken
  off again, stalled, crashed, and listened to the engine.
- Both renderers show the same picture at every phase's shots.
- The suites pass, and `coverage.sh` shows what neither the suites nor the
  demos run.
- `PROGRESS.md`, `ENGINE_GAPS.md` and `AETHER_GAPS.md` say what is and is not
  there.
