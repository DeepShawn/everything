#!/bin/bash
# render.sh BIN F0 F1 [CHUNK] -- render [F0,F1) at 1080p60 into resumable near-lossless 10-bit chunks (build/seg/NNNNN.mkv)
B=$1; F0=$2; F1=$3; C=${4:-120}; mkdir -p build/seg; for ((f=F0; f<F1; f=n)); do n=$(( (f/C+1)*C )); (( n>F1 )) && n=$F1; o=$(printf build/seg/%05d.mkv $f); [ -f $o ] && continue; t0=$(date +%s)
  $B $f $n -yuv 2>build/seg/err.$f | ffmpeg -y -v error -f rawvideo -pix_fmt yuv420p10le -s 1920x1080 -r 60 -i - -c:v libx264 -preset veryfast -crf 9 -x264-params threads=2 -pix_fmt yuv420p10le -color_primaries bt709 -color_trc bt709 -colorspace bt709 $o.tmp.mkv; c=$(ffprobe -v error -count_packets -select_streams v -show_entries stream=nb_read_packets -of csv=p=0 $o.tmp.mkv | tr -d ',')
  if [ "$c" = "$((n-f))" ]; then mv $o.tmp.mkv $o; rm -f build/seg/err.$f; echo "$(date +%T) seg $f-$n ok $(( $(date +%s)-t0 ))s"; else echo "$(date +%T) seg $f-$n FAILED ($c frames)"; tail -2 build/seg/err.$f; fi; done; echo "render $F0-$F1 finished"
