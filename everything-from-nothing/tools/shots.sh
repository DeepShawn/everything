#!/bin/bash
# shots.sh out.png cols cellwidth W H q frame...   -> renders the given frames and tiles them
o=$1; c=$2; cw=$3; W=$4; H=$5; q=$6; shift 6; d=$(mktemp -d /tmp/claude-0/s/211615213012/scratchpad/sh.XXXX); cd "$(dirname "$0")/.."
for f in "$@"; do ./build/film $f $((f+1)) -w $W -h $H -q $q -ppm $d 2>&1 | grep -E "frame|rror|missing" | awk '{printf "%s ",$2"("$5")"}'; done; echo; python3 tools/sheet.py $o $c $cw $d; rm -rf $d
