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
