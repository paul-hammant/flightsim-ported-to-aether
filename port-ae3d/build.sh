#!/bin/sh
# build.sh: the game, to build/propflight. Stops on a compile error.
cd "$(dirname "$0")"
. ./aether.sh
"$AE" build src/main.ae -o build/propflight 2>&1 | grep -v '^Overriding' > build/last-build.log
status=$?
if grep -q "Compilation failed\|error\[" build/last-build.log; then cat build/last-build.log; exit 1; fi
tail -1 build/last-build.log
