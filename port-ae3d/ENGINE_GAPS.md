# Engine gaps found while porting

Each with what showed it and what the port does instead. ae3d is pinned at
50256be3 and is not edited.

## 1. aephysics defines articulation_dof_count twice

Amberwick's ENGINE_GAPS #7: `aephysics/articulation/module.ae` defines the
name twice and Aether v0.989 refuses it. `aether.sh` copies aephysics to
`build/deps/aephysics` without the second definition; `aether.toml`'s
`[patch]` points there. The pin is untouched.
