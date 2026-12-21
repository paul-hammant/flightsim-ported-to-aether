# Engine gaps found while porting

Each with what showed it and what the port does instead. ae3d is pinned at
50256be3 and is not edited.

## 1. aephysics defines articulation_dof_count twice

Amberwick's ENGINE_GAPS #7: `aephysics/articulation/module.ae` defines the
name twice and Aether v0.989 refuses it. `aether.sh` copies aephysics to
`build/deps/aephysics` without the second definition; `aether.toml`'s
`[patch]` points there. The pin is untouched.

- **Resolved (2026-12-21):** the aephysics ae3d 940dca81 pins (73bc59bf)
  defines it once; the copy and its `[patch]` are gone, and aephysics is
  read from `ext/ae3d/deps/aephysics` as it stands.

## 2. The loader has no cone, no torus, no tapered cylinder, no half sphere

`ae3d.loader` at the pin has cube, sphere, cylinder (about x, one radius),
capsule, plane, quad and grid. The original needs a cone (the trees' crowns,
the spinner), a tapered cylinder (the fuselage, the cowl, the trunks), a half
sphere (the canopy), a disc (the prop's blur) and a torus (the ring).

- **Workaround:** `flight.shapes` builds them with `core.mesh_push_vertex` /
  `mesh_push_triangle` in one module (a trailing-block builder), so they can
  be swapped for the engine's own when `loader.cone` / `loader.torus` land.
- **In ae3d:** being added by another agent (`loader.cone`, `loader.torus`,
  a radius pair on `cylinder`, a sphere's slice).

## 3. The engine's own input bindings are not exported

Amberwick's #6, again: `engine.default_input()` is not exported, so
tests/test_controls.ae makes an engine without running it and reads its input
to check the flight's action names against the engine's.

## 4. A synth LFO's rate cannot be moved live

`ae3d.synth`'s `lfo(hz, depth)` fixes its rate when the voice is made:
`set()` moves the stage's own value, `set_pitch()` every oscillator's (and
FM source's) frequency, but not an LFO's rate, and the stage type that holds
the LFO is not exported (`dsp.lfo_set_rate` exists underneath). The
original's prop chop is the drone's gain moved by a sawtooth LFO at 0.25 x
the revs, so its rate follows the throttle.

- **Workaround:** `flight.voice` makes the chop as an FM pair (carrier at the
  revs, modulator at 0.25 x, index 1.6), whose frequencies follow
  `set_pitch` like the drone's; it puts sidebands at f +- f/4 round the drone,
  as amplitude modulation at f/4 does. tests/test_voice.ae finds them in the
  rendered sound.
- **In ae3d:** an LFO rate that follows the voice's pitch (`lfo(..., pitched)`),
  or `set_rate(v, tag, hz)`.
