#!/bin/bash
# build.sh -- incremental parallel build (headers are only touched when their content changes)
set -e; cd "$(dirname "$0")"; mkdir -p build/gen; B=build
declare -A T=( [post]=avx512spr-x16 [particles]=avx512spr-x16 [fractal]=avx512spr-x32 [deep]=avx512spr-x8 ); [ -f src/targets.sh ] && source src/targets.sh
pids=()
for f in src/*.ispc; do n=$(basename $f .ispc); if [ ! -f $B/$n.o ] || [ $f -nt $B/$n.o ] || [ src/common.isph -nt $B/$n.o ] || [ tools/split_decl.py -nt $B/$n.o ]; then ( python3 tools/split_decl.py $f $B/gen/$n.ispc; ispc -O3 -Isrc --target=${T[$n]:-avx512spr-x16} --opt=fast-math $B/gen/$n.ispc -o $B/$n.o -h $B/gen/${n}_ispc.h > $B/$n.log 2>&1 || { grep -E "Error|error" -A5 $B/$n.log | head -40; rm -f $B/$n.o; exit 1; }; cmp -s $B/gen/${n}_ispc.h $B/${n}_ispc.h || cp $B/gen/${n}_ispc.h $B/${n}_ispc.h ) & pids+=($!); fi; done
for p in "${pids[@]}"; do wait $p; done; pids=()
stale(){ [ ! -f $B/c_$1.o ] || [ ! -f $B/c_$1.d ] && return 0; for d in $(sed -e 's/^[^:]*://' -e 's/\\$//' $B/c_$1.d); do [[ $d == /* ]] && continue; [ $d -nt $B/c_$1.o ] && return 0; done; return 1; }
for f in src/*.cpp; do n=$(basename $f .cpp); if stale $n; then ( g++ -std=c++17 -O2 -march=native -fopenmp -MMD -I$B -Isrc -c $f -o $B/c_$n.o 2> $B/c_$n.log || { grep -E "error" -A3 $B/c_$n.log | head -40; rm -f $B/c_$n.o; exit 1; } ) & pids+=($!); fi; done
for p in "${pids[@]}"; do wait $p; done
g++ -no-pie -fopenmp $B/c_*.o $(ls src/*.ispc | xargs -n1 basename | sed "s|\(.*\).ispc|$B/\1.o|") -o $B/film.new || { echo 'LINK FAILED'; exit 1; }
mv $B/film.new $B/film; echo built
