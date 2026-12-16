# aether.sh: sourced by build.sh and run_tests.sh. The Aether this port builds
# with is the release on the PATH (v0.989.0 or later: std.spec's assert_near,
# and an assertion's message is optional). AE=... overrides it.
AE=${AE:-ae}
if ! command -v "$AE" >/dev/null 2>&1; then
  echo "No Aether at $AE (install a release, or set AE)" >&2
  exit 1
fi

# aephysics, as the ae3d pin has it, with one fix: articulation/module.ae
# defines articulation_dof_count twice. Aether up to v0.987 kept the first and
# never ran the second; v0.989 refuses the file (a name declared twice is an
# error). The copy under build/deps drops the second clause, so it behaves as
# it always did, and aether.toml's [patch] points aephysics at it. The pin
# itself is not touched. ENGINE_GAPS.md #7.
PHYS_SRC=ext/ae3d/deps/aephysics
PHYS=build/deps/aephysics
mkdir -p "$PHYS"
rsync -a --delete --exclude bench --exclude docs --exclude examples \
  --exclude tests --exclude tools --exclude .git "$PHYS_SRC/" "$PHYS/"
awk '
  /^articulation_dof_count\(a: \*Articulation\) -> int \{/ { seen++; if (seen == 2) { skip = 1; next } }
  skip { if ($0 ~ /^\}/) skip = 0; next }
  { print }
' "$PHYS_SRC/aephysics/articulation/module.ae" > "$PHYS/aephysics/articulation/module.ae"
