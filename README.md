# Prop Flight, ported to Aether and ae3d

Prop Flight is Harry Herbig's browser flight simulator, written and verified end to end by the Qwen4-35B-A3B model (its README is kept in full on the [`upstream` branch](https://github.com/paul-hammant/flightsim-ported-to-aether/blob/upstream/README.md)). This branch ports it to [ae3d](https://github.com/aether-lang-dev/ae3d), a 3D engine written in [Aether](https://github.com/aether-lang-dev/aether), as a native program in [`port-ae3d/`](port-ae3d/). The original's `index.html` and `lib/` are untouched.

![The island from the air, Vulkan](port-ae3d/shots/final-landscape-vk.png)

## The two versions, side by side

Measured on one machine (Apple M6, 32 GB, macOS 27.4).

| | Original (three.js) | Port (Aether + ae3d) |
|---|---|---|
| Language | JavaScript, one HTML file | Aether, compiled through C to a native binary |
| Runs in | a browser, over WebGL2 | its own window, on Vulkan (MoltenVK on macOS) or OpenGL 4.1 |
| Game code | 711 lines in one file | 2,393 lines in 15 modules |
| Tests | none (checked by driving a headless browser with real keys) | 10 suites, 159 cases, 1,500 lines |
| Engine underneath | three.js r187 and simplex-noise, vendored (2.1 MB) | ae3d at 940dca81 (a submodule) |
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

You need Aether v0.989.0 or later on your `PATH` (last verified on 0.1023.0, ae3d 940dca81), and on macOS `brew install glfw molten-vk vulkan-loader`. Then:

```bash
git submodule update --init --recursive
cd port-ae3d
./build.sh
AE3D_ROOT=ext/ae3d ./build/propflight
```

`AE3D_API=opengl` uses OpenGL; `./run_tests.sh` runs the suites; `./shoot.sh <name> ENV=...` takes a screenshot on both renderers.

