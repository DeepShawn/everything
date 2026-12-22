#!/bin/bash
# finish.sh -- join the chunks, add the score, encode. usage: finish.sh OUT.mp4 KBPS [h264|hevc|crf]   (crf: the second argument is the CRF value) [AUDIO_KBPS] ; environment: PRE=preset VOL=gain, e.g. -0.8dB
set -e; O=$1; K=$2; C=${3:-h264}; A=${4:-256}; L=build/list.$C.$$; T=build/pass.$C.$$; N=11280; S=0
for ((f=0; f<N; )); do s=$(printf build/seg/%05d.mkv $f); [ -f $s ] || { echo "missing $s"; exit 1; }; echo "file '$PWD/$s'"; c=$(ffprobe -v error -count_packets -select_streams v -show_entries stream=nb_read_packets -of csv=p=0 $s | tr -d ','); f=$((f+c)); done > $L
IN="-f concat -safe 0 -r 60 -i $L"; COL="-color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv"; AU="-i build/score.wav -map 0:v -map 1:a ${VOL:+-af volume=$VOL} -c:a aac -b:a ${A}k -ar 48000 -movflags +faststart -shortest"
META=(-metadata title="无中生有 / Everything From Nothing" -metadata artist="Claude" -metadata comment="Every pixel and every note is computed.")
case $C in
h264) P="-c:v libx264 -preset ${PRE:-slower} -profile:v high -pix_fmt yuv420p -b:v ${K}k -maxrate $((K*5))k -bufsize $((K*8))k -g 120 -bf 5 -x264-params aq-mode=3:aq-strength=0.8:psy-rd=0.9,0.0:deblock=0,0:rc-lookahead=80 $COL"
  ffmpeg -y -v error $IN $P -pass 1 -passlogfile $T -an -f null /dev/null; ffmpeg -y -v error $IN $AU $P -pass 2 -passlogfile $T "${META[@]}" $O;;
hevc) P="-c:v libx265 -preset ${PRE:-medium} -pix_fmt yuv420p10le -tag:v hvc1 -b:v ${K}k $COL"; X="aq-mode=3:psy-rd=1.6:psy-rdoq=1.0:rc-lookahead=50:bframes=6:keyint=240:vbv-maxrate=$((K*6)):vbv-bufsize=$((K*9)):log-level=error"
  ffmpeg -y -v error $IN $P -x265-params pass=1:stats=$T.x265:$X -an -f null /dev/null; ffmpeg -y -v error $IN $AU $P -x265-params pass=2:stats=$T.x265:$X "${META[@]}" $O;;
crf) ffmpeg -y -v error $IN $AU -c:v libx264 -preset ${PRE:-slow} -profile:v high -pix_fmt yuv420p -crf $K -g 120 -x264-params aq-mode=3 $COL "${META[@]}" $O;;
esac; rm -f $L $T*; ls -la $O; ffprobe -v error -show_entries format=duration,bit_rate:stream=codec_name,width,height,r_frame_rate,nb_frames,duration -of compact $O
