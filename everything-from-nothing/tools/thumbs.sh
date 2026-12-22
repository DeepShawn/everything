#!/bin/bash
# thumbs.sh [F1=9360] -- shrink the finished chunks into the little screens of the finale: every 4th frame, 216x216, rgb24 -> build/thumbs.bin
F1=${1:-9360}; T=$(mktemp -d build/th.XXXX); one(){ o=$2/$(basename $1 .mkv).raw; ffmpeg -v error -y -threads 1 -i $1 -vf "select='not(mod(n,4))',scale=384:216:flags=area:in_color_matrix=bt709:in_range=tv:out_range=pc,crop=216:216" -vsync 0 -pix_fmt rgb24 -f rawvideo $o; }; export -f one
for f in $(ls build/seg/*.mkv | grep -v tmp); do n=$(basename $f .mkv); [ $((10#$n)) -lt $F1 ] && echo $f; done | xargs -P 4 -I{} bash -c "one {} $T"
cat $(ls $T/*.raw | sort) > $T/all; s=$(stat -c %s $T/all); n=$((s/139968)); [ $((n*4)) -ge $((F1-3)) ] && mv $T/all build/thumbs.bin && echo "thumbs.bin: $n screens" || echo "only $n screens, expected $((F1/4)): keeping the old file"; rm -rf $T
