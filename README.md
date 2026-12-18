# Prop Flight, ported to Aether and ae3d

Prop Flight is Harry Herbig's browser flight simulator, written and verified end to end by the Qwen4-35B-A3B model (its README is kept in full [below](#the-original-readme)). This branch ports it to [ae3d](https://github.com/aether-lang-dev/ae3d), a 3D engine written in [Aether](https://github.com/aether-lang-dev/aether), as a native program in [`port-ae3d/`](port-ae3d/). The original's `index.html` and `lib/` are untouched.

![The island from the air, Vulkan](port-ae3d/shots/final-landscape-vk.png)

## The two versions, side by side

Measured on one machine (Apple M6, 32 GB, macOS 27.4).

| | Original (three.js) | Port (Aether + ae3d) |
|---|---|---|
| Language | JavaScript, one HTML file | Aether, compiled through C to a native binary |
| Runs in | a browser, over WebGL2 | its own window, on Vulkan (MoltenVK on macOS) or OpenGL 4.1 |
| Game code | 711 lines in one file | 2,393 lines in 15 modules |
| Tests | none (checked by driving a headless browser with real keys) | 10 suites, 159 cases, 1,500 lines |
| Engine underneath | three.js r187 and simplex-noise, vendored (2.1 MB) | ae3d at 50256be3 (a submodule) |
| Build | none: serve the folder | `./build.sh`, 35 s from clean |
| What ships | 5 files, 2.1 MB | one 9.5 MB binary, plus ae3d's `resources/` folder at run time |
| Memory | a 46 MB JavaScript heap, inside a browser | 425 MB resident on Vulkan, 324 MB on OpenGL (600 frames, hidden) |
| Frame rate | 36 fps in the app's embedded browser pane at 1024 x 768 | Vulkan 120 fps (the vsync cap), OpenGL 137 fps, at 1280 x 720 |
| Asset files | none | none |

How to read those numbers:

- **Lines.** The port is longer, not shorter. The original is dense (several statements a line) and lets three.js do the drawing; the port keeps every constant under its original name, splits the work into modules, and builds by hand the shapes the engine lacked at the time (cone, torus, tapered cylinder), since added to ae3d.
- **Memory is not like for like.** The browser figure is the page's JavaScript heap only; the browser itself is not counted. The port's figure is the whole program.
- **Frame rate is not like for like either.** The original was measured in an embedded browser pane, which may cap the rate; it was not measured in Chrome or Safari.

## What is different in the port

- **The flight model is a pure module.** `flight.model` takes the state, the controls, the time step and the ground height, and returns the next state: the original's attempt-14 numbers (thrust 14, drag 0.012 v squared, the x1.6 gravity term, the 16 m/s stall), each under its own name. Three suites hold it with no engine at all.
- **The engine's own sky, clouds, cloud shadows and ocean** replace the original's gradient shader, sprite clouds and normal-mapped plane. The horizon is a little greyer than the original's.
- **The engine's synth** makes the drone, the 2.02x partial, the prop chop and the wind. The chop is frequency modulation rather than an LFO on the gain, because the engine's LFO rate cannot change while playing.
- **Controls are axes**, and a gamepad is bound to the same actions.
- **Debug starts and demos.** `FLIGHT_*` environment variables start anywhere, at any attitude and speed; `FLIGHT_DEMO=1..6` take off, thread rings, land on grass, crash and stall.
- **Tests.** About 150 deliberate breaks of the code were run to show the suites fail; suites and demo runs together run 98.9% of the lines.
- **Not checked:** nobody has flown it with a keyboard, no gamepad was connected, and the sound was only checked by its rendered spectrum, never heard.

## The builder style

The port was written to Aether's [closures and builder DSL](https://github.com/aether-lang-dev/aether/blob/main/docs/closures-and-builder-dsl.md) ideal: where code describes a thing, the call site should read like a description of it, with bare setters inside a trailing block and no constructor noise or threaded parameters. How well it got there:

- **Best example: the plane.** [`flight/plane`](port-ae3d/src/flight/plane/module.ae#L56-L95) builds the aircraft as five solids, each a block of the parts in it: `shapes.solid(e, "Plane white", WHITE, 0.5) { box(...) cone(...) }`, with a comment naming what each block makes. It reads as the parts list of a model kit.
- **Also met:** [`flight/demos`](port-ae3d/src/flight/demos/module.ae#L69) is the six demos as one table, `demo(3, "glides down and lands on the grass beside the runway") { start_air(...) hold_speed(...) hold_sink(...) }`, so the table is the demos' documentation too; the HUD is laid out in `hudvg` blocks in [`flight/panel`](port-ae3d/src/flight/panel/module.ae#L158).
- **Not used, on purpose:** the flight model, the ring placement and the island's heights are plain functions over plain values. They compute rather than describe, and a pure `step(state, controls, dt)` is easier to test than a block.
- **Short of the ideal:** the shapes take long runs of bare numbers (`frustum(0.0, 0.0, 0.0, 0.28, 0.5, 3.6, 14, ...)`) where named setters would read better, and a few models are still set up by calls after their block (`core.model_set_pbr`, `core.model_glass`) rather than inside it.

The phase-by-phase record is [`port-ae3d/PROGRESS.md`](port-ae3d/PROGRESS.md); what the engine lacked is in [`port-ae3d/ENGINE_GAPS.md`](port-ae3d/ENGINE_GAPS.md).

## Build and run the port

You need Aether v0.989.0 or later on your `PATH`, and on macOS `brew install glfw molten-vk vulkan-loader`. Then:

```bash
git submodule update --init --recursive
cd port-ae3d
./build.sh
AE3D_ROOT=ext/ae3d ./build/propflight
```

`AE3D_API=opengl` uses OpenGL; `./run_tests.sh` runs the suites; `./shoot.sh <name> ENV=...` takes a screenshot on both renderers.

---

# The original README

# Prop Flight

A small browser 3D flight simulator in **one HTML file**: taxi down a runway, take off,
fly over a procedurally generated island with water, hills, trees and clouds, thread glowing
rings for points, and land again wherever you like. No build step, no server-side code,
no external assets — everything (geometry, textures, sound) is generated at runtime.

![Landscape: smooth high-resolution terrain with lakes, trees and clouds](screenshots/landscape.png)

![Ring challenge: the next hoop glowing ahead of the plane](screenshots/ring-challenge.png)

## Run it

Any static file server works; the page must be served over HTTP (ES modules + import map):

```sh
python3 -m http.server 8901 --bind 127.0.0.1
# then open http://127.0.0.1:8901/index.html
```

Requires a browser with WebGL2. The three.js r187 build and simplex-noise are vendored
under `lib/` (import map maps `"three"` → `./lib/three/build/three.module.js`), so nothing
is fetched from a CDN.

## Controls

| Key | Action |
| --- | --- |
| `W` / `S` (or `Shift` / `Ctrl`) | throttle up / down |
| `ArrowUp` / `ArrowDown` | pitch nose up / down |
| `ArrowLeft` / `ArrowRight` (or `A` / `D`) | bank left / right |
| `Space` | wheel brake (on the ground) |
| `R` | reset to the runway (also resets the ring challenge) |
| `M` | mute / unmute the engine sound |

## Game features

- **Take off and land again, leniently.** Rolling on the ground or off-island is never
  judged; touchdown is only evaluated when the plane comes down *from the air*. Sink rates
  below 12 m/s land smoothly, harder than that crashes. After a landing the plane simply
  keeps rolling — throttle up and pull up to take off again, no auto-reset.
- **Energy-realistic speed model.** The flight path follows the nose (`vy = speed · sin(pitch)`),
  and speed trades against altitude: holding the nose up bleeds ~9–15 m/s² into drag and
  gravity until the plane stalls (below 16 m/s it sinks and the nose drops); diving hands
  the speed back fast.
- **Ring challenge.** One glowing hoop exists at a time, always **over land**, 500–900 m
  away in *any* direction (so the next ring may require up to a 180° turn). Fly through it
  to pop it (+100 points), the next ring spawns immediately, every fifth ring pays a +500
  set bonus, goal 10 000 points. A top-right indicator arrow shows the ring's bearing and
  distance.
- **Synthesized engine sound.** Pure WebAudio (no samples): a sawtooth drone plus a square
  partial at 2.02×, amplitude-modulated by a 0.25×-RPM LFO for prop-blade chop, and
  low-passed white noise for wind. Pitch and volume follow RPM (`45 + throttle·85 + speed·0.7`);
  the engine dies on crash and on mute (`M`). The AudioContext is created on the first
  key press to satisfy browser autoplay policies.
- **HUD.** Speed (km/h and m/s), altitude, throttle, mode, score, position — plus the ring
  direction panel above.

## Internal functionality

All code lives in `index.html`; the sections are:

- **Terrain** — a 5200 m plane subdivided 640×640 (indexed, so `computeVertexNormals()`
  gives smooth per-vertex normals; ~524 k triangles). Heights come from fBm simplex noise
  with an island falloff (`smoothstep(1600, 2500, radius)` sinks the edges below the
  waterline) and a flattened plateau around the runway. Vertex colours are noise-warped
  bands (grass → dirt → rock → sand) computed per vertex, with an inland height floor so
  sand only appears where terrain crosses the waterline. `groundHeightAt(x, z)` is the
  single sampling function used by physics, the runway and ring placement.
- **Water** — one 24 km plane at y = 0 with `polygonOffset` against the terrain, translucent
  deep-blue material and an animated procedural normal map (128², repeat 160) for moving
  sparkle.
- **Runway** — a 36 × 0.6 × 640 m slab raised 0.2 m above the terrain (kills z-fighting),
  procedural asphalt texture, painted centreline and thresholds at slab top + 0.04 m.
- **Scenery** — ~650 instanced low-poly trees placed by height/slope rules, 42 sprite cloud
  groups, gradient sky shader, hemisphere + directional sun with PCF shadows.
- **Flight model** — arcade but energy-coupled: thrust 14, quadratic drag 0.012·v²,
  attitude-driven vertical motion, gravity component along the flight path scaled ×1.6
  (climb costs speed, dive returns it), stall sink + forced nose-down below 16 m/s,
  banked turns via roll, touchdown/crash rules as above.
- **Ring challenge** — `landSpot()` rejection-samples up to 80 candidate points 500–900 m
  away in any direction and keeps the first over land (`terrainHeight > 4`), falling back to
  samples on the island itself; the ring's altitude is clamped to terrain+35…450 m and the
  torus is oriented to face the plane. Pass test is a sphere around the ring centre
  (radius 16 m); popping grows and fades the hoop over 0.35 s while the next ring spawns.
- **Audio** — oscillator/noise graph described above, per-frame `setTargetAtTime` smoothing
  of gain and frequency.
- **Debug** — `window.__debug.state` exposes mode, speed, altitude, throttle, attitude,
  position, camera, score, ring position and terrain heights under plane/ring for
  automated checks.

## How it was created

- Started fresh in an empty directory; three.js r0.187 and simplex-noise were vendored from
  a local library folder (CDN use is forbidden by the project conventions), licenses kept.
- Every feature and bugfix follows a logged protocol in `attempts.md`: one line per attempt
  describing the observed problem (or request), the evidence, and the change.
- Verification is behavioural, not assumed: headless Chromium driven with **real key events**
  (playwright-cli), canvas grabs taken inside `requestAnimationFrame` after render, and
  `canvas-check.py` for page errors/canvas presence. Rendering bugs get a red screenshot
  before the fix and a green one after (`checks/`); the two images above come from those runs.
- The terrain seed is random per page load, so every session is a different island.

## Repository layout

```
index.html            the whole game
lib/                  vendored three.js (build) and simplex-noise, with licenses
screenshots/          the two images above
attempts.md           change log, one line per attempt
checks/               verification screenshots and grabs (not committed)
```

---

*Built, flown and verified end-to-end by* **Qwen4-35B-A3B-oQ4e-mtp** *(mlx-community, served
locally via mlx) — one HTML file, no external assets, and every number above observed in a
real browser before it was written down. Proud of what this file does: a whole flight sim,
terrain and rings and engine sound included, that a model wrote, flew with real key presses
and landed.*