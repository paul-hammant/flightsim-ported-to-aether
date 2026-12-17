#!/bin/zsh
# coverage.sh [suites|game|report|all]: line coverage of the flight's code (src/)
# by the suites and by the game played through its demos.
#
#   suites   every tests/test_*.ae built with --coverage and run
#   game     the game built with --coverage and run through every demo
#            (FLIGHT_DEMO=1..6, island seed 42, hidden, silent) and a few
#            debug starts (the log and mute, a held bank through a ring,
#            a still camera, the fly camera)
#   report   the table: per module, its lines, and the share the suites run,
#            the demo runs run, and either; then the functions with the most
#            lines neither runs
#   all      the three (the default)
#
# Lines are what gcov counts in src/flight/*/module.ae and src/main.ae (the
# generated C carries #line directives back to them). The denominator is
# every line either build compiles: Aether leaves out what a program never
# calls, so a suite alone would only count what it reaches. A demo run
# counts as run, not as checked: the suites assert, the demos only play.
# Reports go to build/cov/.

cd "$(dirname "$0")"
. ./aether.sh
OUT=build/cov
what=${1:-all}
setopt null_glob

gcov_into() {   # gcov_into <dir>: its counts written beside it, sources read from here
  local d=$1
  rm -f $d/*.gcov
  for g in $d/*.gcda; do gcov -p -o $d $g > /dev/null 2>&1; done
  for f in ./*.gcov; do mv $f $d/; done
}

suites() {
  rm -rf $OUT/suites; mkdir -p $OUT/suites
  for t in tests/test_*.ae; do
    n=$(basename $t .ae); d=$OUT/suites/$n; mkdir -p $d
    if ! "$AE" build $t --lib src --coverage -o $d/$n > $d/build.log 2>&1; then echo "$n: did not build"; continue; fi
    ./$d/$n > $d/run.log 2>&1 || echo "$n: failed (see $d/run.log)"
    gcov_into $d
  done
}

game() {
  rm -rf $OUT/game; mkdir -p $OUT/game
  B=$OUT/game/propflight
  "$AE" build src/main.ae --coverage -o $B > $OUT/game/build.log 2>&1 || { echo "the game did not build"; return 1; }
  play() { env "$@" FLIGHT_SEED=42 AE3D_AUDIO=0 AE3D_API=vulkan AE3D_ROOT=ext/ae3d AE3D_HIDDEN=1 AE3D_TICK=60 AE3D_WIDTH=320 AE3D_HEIGHT=180 FLIGHT_TEXELS=512 ./$B > /dev/null 2>&1; }
  for n in 1 2 3 4 5 6; do play AE3D_FRAMES=1500 FLIGHT_DEMO=$n; done
  play AE3D_FRAMES=200 FLIGHT_LOG=1 FLIGHT_MUTE=1
  play AE3D_FRAMES=200 FLIGHT_POS=0,120,300 FLIGHT_RING=0,120,250 FLIGHT_RINGS=4 FLIGHT_HOLD=0,0,1
  play AE3D_FRAMES=100 FLIGHT_CAM=0,40,620 FLIGHT_LOOK=0,6,560
  play AE3D_FRAMES=100 FLIGHT_FLY=1
  gcov_into $OUT/game
}

report() {
  # one record a line of source either build compiled: set (s or g), file, line, run or not
  for f in $OUT/suites/*/*.gcov(N) $OUT/game/*.gcov(N); do
    set=g; [[ $f == */suites/* ]] && set=s
    awk -v set=$set -F: '
      NR == 1 { src = $4; gsub(/^ +/, "", src) }
      src !~ /^src\/(flight\/[a-z0-9_]+\/module|main)\.ae$/ { exit }
      $2 + 0 > 0 && $1 !~ /^ *-$/ {
        c = $1; gsub(/ /, "", c); gsub(/\*/, "", c)
        print set, src, $2 + 0, (c == "#####" || c == "=====" || c == "0") ? 0 : 1
      }' $f
  done > $OUT/lines.txt
  awk '
    { k = $2 ":" $3; seen[k] = $2; if ($4) { if ($1 == "s") s[k] = 1; else g[k] = 1 } }
    END {
      for (k in seen) {
        m = seen[k]; n[m]++; N++
        if (k in s) { ns[m]++; NS++ }
        if (k in g) { ng[m]++; NG++ }
        if ((k in s) || (k in g)) { ne[m]++; NE++ }
      }
      for (m in n) {
        name = m; sub(/^src\/flight\//, "", name); sub(/\/module\.ae$/, "", name)
        printf "%-12s %6d  %6.1f%%  %6.1f%%  %6.1f%%\n", name, n[m], 100*ns[m]/n[m], 100*ng[m]/n[m], 100*ne[m]/n[m]
      }
      printf "~ALL         %6d  %6.1f%%  %6.1f%%  %6.1f%%\n", N, 100*NS/N, 100*NG/N, 100*NE/N
    }' $OUT/lines.txt | sort -t% -k1,1 -k2n > $OUT/table.txt
  printf "%-12s %6s  %7s  %7s  %7s\n" module lines suites demos either
  sort -k3n $OUT/table.txt | grep -v '^~ALL' ; grep '^~ALL' $OUT/table.txt | sed 's/^~ALL/ALL /'
  echo
  echo "the functions with the most lines neither runs:"
  awk '
    { k = $2 ":" $3; seen[k] = 1; if ($4) run[k] = 1 }
    END { for (k in seen) if (!(k in run)) print k }' $OUT/lines.txt | sort -t: -k1,1 -k2n > $OUT/unrun.txt
  awk -F: '
    FNR == NR { want[$1 ":" $2] = 1; files[$1] = 1; next }
    END {
      for (f in files) {
        fn = ""; ln = 0
        while ((getline line < f) > 0) {
          ln++
          if (match(line, /^[a-z_][a-z0-9_]*\(/)) fn = substr(line, 1, RLENGTH - 1)
          if ((f ":" ln) in want) miss[f " " fn]++
        }
        close(f)
      }
      for (k in miss) { split(k, p, " "); name = p[1]; sub(/^src\/flight\//, "", name); sub(/\/module\.ae$/, "", name); printf "%5d  %s.%s\n", miss[k], name, p[2] }
    }' $OUT/unrun.txt /dev/null | sort -rn | head -15
}

case $what in
  suites) suites ;;
  game) game ;;
  report) report ;;
  all) suites; game; report ;;
  *) echo "coverage.sh [suites|game|report|all]"; exit 1 ;;
esac
