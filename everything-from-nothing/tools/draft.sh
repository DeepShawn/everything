#!/bin/bash
# draft.sh BIN F0 F1 STEP W H Q OUT.mp4 [THUMBS.raw] -> low-resolution animatic, plus square thumbnails for the finale
B=$1; F0=$2; F1=$3; ST=$4; W=$5; H=$6; Q=$7; O=$8; T=$9; R=$((60/ST))
if [ -n "$T" ]; then $B $F0 $F1 $ST -w $W -h $H -q $Q -yuv 2>/dev/null | ffmpeg -y -v error -f rawvideo -pix_fmt yuv420p10le -s ${W}x${H} -r $R -i - -map 0 -c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p $O -map 0 -vf "crop=ih:ih,scale=216:216:flags=area,format=rgb24" -f rawvideo $T
else $B $F0 $F1 $ST -w $W -h $H -q $Q -yuv 2>/dev/null | ffmpeg -y -v error -f rawvideo -pix_fmt yuv420p10le -s ${W}x${H} -r $R -i - -c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p $O; fi
