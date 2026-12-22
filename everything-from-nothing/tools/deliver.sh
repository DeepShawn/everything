#!/bin/bash
# deliver.sh [single|full|check] -- the two films that are handed over: one file below GitHub's 100 MB, and a full-quality one cut into parts.
set -e; cd "$(dirname "$0")/.."; N=Everything_From_Nothing_1080p60; LIM=104857600; PART=94371840
single(){ PRE=${PRE:-slower} tools/finish.sh build/$N.mp4 ${K1:-4100} h264 256; s=$(stat -c %s build/$N.mp4); [ $s -lt $LIM ] || { echo "$s bytes: too big for one file"; exit 1; }; mv build/$N.mp4 $N.mp4; echo "single $s"; }
full(){ PRE=${PRE2:-slow} VOL=-0.8dB tools/finish.sh build/${N}_full.mp4 ${K2:-15700} h264 320; s=$(stat -c %s build/${N}_full.mp4); [ $s -le $((4*PART)) ] || { echo "$s bytes: more than four parts"; exit 1; }
  mkdir -p full_quality; rm -f full_quality/${N}_full.mp4.part*; split -b $PART -a 1 --numeric-suffixes=1 build/${N}_full.mp4 full_quality/${N}_full.mp4.part; echo "full $s"; }
check(){ a=$(sha256sum build/${N}_full.mp4 | cut -d' ' -f1); b=$(cat full_quality/${N}_full.mp4.part* | sha256sum | cut -d' ' -f1); [ $a = $b ] && echo "parts join to $b" || { echo "parts do not join"; exit 1; }
  for f in $N.mp4 build/${N}_full.mp4; do echo "$f $(stat -c %s $f) $(ffprobe -v error -show_entries format=duration,bit_rate:stream=codec_name,width,height,r_frame_rate,nb_frames -of compact=nk=1 $f | tr '\n' ' ')"; ffmpeg -v error -i $f -map 0:a -af astats=measure_perchannel=none:measure_overall=Peak_level:metadata=0 -f null - 2>&1 | head -2; ffmpeg -hide_banner -i $f -map 0:a -af astats=measure_perchannel=none:measure_overall=Peak_level -f null - 2>&1 | grep -i "peak level" | head -1; done; }
case ${1:-all} in single) single;; full) full;; check) check;; all) single; full; check;; esac
