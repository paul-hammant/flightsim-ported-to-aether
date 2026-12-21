# aether.sh: sourced by build.sh and run_tests.sh. The Aether this port builds
# with is the release on the PATH (v0.989.0 or later: std.spec's assert_near,
# and an assertion's message is optional). AE=... overrides it.
AE=${AE:-ae}
if ! command -v "$AE" >/dev/null 2>&1; then
  echo "No Aether at $AE (install a release, or set AE)" >&2
  exit 1
fi

