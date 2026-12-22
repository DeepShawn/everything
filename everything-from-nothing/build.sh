#!/bin/bash
# build.sh -- incremental parallel build
set -e; cd "$(dirname "$0")"; mkdir -p build; B=build
declare -A T=( [post]=avx512spr-x16 [particles]=avx512spr-x16 [fractal]=avx512spr-x32 ); [ -f src/targets.sh ] && source src/targets.sh
pids=(); 
for f in src/*.ispc; do n=$(basename $f .ispc); if [ ! -f $B/$n.o ] || [ $f -nt $B/$n.o ] || [ src/common.isph -nt $B/$n.o ] || [ tools/split_decl.py -nt $B/$n.o ]; then ( mkdir -p $B/gen; python3 tools/split_decl.py $f $B/gen/$n.ispc; ispc -O3 -Isrc --target=${T[$n]:-avx512spr-x16} --opt=fast-math $B/gen/$n.ispc -o $B/$n.o -h $B/${n}_ispc.h > $B/$n.log 2>&1 || { grep -E "Error|error" -A5 $B/$n.log | head -40; rm -f $B/$n.o; exit 1; } ) & pids+=($!); fi; done
for p in "${pids[@]}"; do wait $p; done; pids=()
for f in src/*.cpp; do n=$(basename $f .cpp); if [ ! -f $B/c_$n.o ] || [ $f -nt $B/c_$n.o ] || [ -n "$(find src/*.h $B/*_ispc.h -newer $B/c_$n.o 2>/dev/null | head -1)" ]; then ( g++ -std=c++17 -O2 -march=native -fopenmp -I$B -Isrc -c $f -o $B/c_$n.o 2> $B/c_$n.log || { grep -E "error" -A3 $B/c_$n.log | head -40; rm -f $B/c_$n.o; exit 1; } ) & pids+=($!); fi; done
for p in "${pids[@]}"; do wait $p; done
g++ -fopenmp $B/c_*.o $B/{$(ls src/*.ispc | xargs -n1 basename | sed 's/.ispc//' | paste -sd,)}.o -o $B/film 2>/dev/null || g++ -fopenmp $B/c_*.o $(ls src/*.ispc | xargs -n1 basename | sed "s|\(.*\).ispc|$B/\1.o|") -o $B/film
echo built
