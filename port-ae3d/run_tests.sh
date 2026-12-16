#!/bin/sh
# run_tests.sh: build and run every std.spec suite in tests/. Stops at the
# first suite that fails to build or fails a case; its exit status says so.
cd "$(dirname "$0")"
. ./aether.sh
mkdir -p build
for t in tests/test_*.ae; do
  name=$(basename "$t" .ae)
  if ! "$AE" build "$t" --lib src -o "build/$name" > "build/$name.build.log" 2>&1; then
    grep -E "error|-->" "build/$name.build.log" | head -20
    echo "$name: did not build"
    exit 1
  fi
  "./build/$name" > "build/$name.log" 2>&1
  status=$?
  # the cases that failed and the summary, or just the summary
  grep -E "FAIL|✗|passing|failing|skipped" "build/$name.log" | sed "s/^/$name: /"
  [ $status -eq 0 ] || { echo "$name: FAILED (see build/$name.log)"; exit 1; }
done
echo "all suites passed"
