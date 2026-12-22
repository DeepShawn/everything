#!/bin/bash
# make_all.sh -- from nothing to everything. about 8 hours on 4 cores with AVX-512; needs ~14 GB RAM and ~25 GB disk.
set -e; cd "$(dirname "$0")/.."; mkdir -p build
./build.sh; python3 tools/make_text.py build/text.bin src/captions.py; python3 tools/make_signs.py build/signs.bin
[ -f build/cosmo.bin ]  || build/film --bake cosmo 256      # 16.7 M particles under gravity
[ -f build/galaxy.bin ] || build/film --bake galaxy 27      # 2^27 stars
[ -f build/sky.bin ]    || build/film --bake sky            # that galaxy seen from inside
[ -f build/world.bin ]  || build/film --bake world 1.0      # a planet: land, climate, weather, light, cities
[ -f build/deep.bin ]   || build/film --bake deep 7168      # 43 decades of the Mandelbrot set on one log-polar strip
# the film plays itself -- inside its first pixel, on the towers of the city, on 14,651 screens at the end -- so a rough cut has to exist before the real one
[ -f build/thumbs.bin ] || { tools/draft.sh build/film 0 9360 4 384 216 0.4 build/draft.mp4 build/thumbs.tmp; mv build/thumbs.tmp build/thumbs.bin; }
tools/render.sh build/film 360 4560; tools/render.sh build/film 5760 9360           # everything that shows no screens
tools/render.sh build/film 4560 5760; tools/render.sh build/film 0 360; tools/thumbs.sh 9360; rm -f build/seg/0{4560,4680,4800,4920,5040,5160,5280,5400,5520,5640}.mkv build/seg/00{000,120,240}.mkv
tools/render.sh build/film 4560 5760; tools/render.sh build/film 0 360; tools/render.sh build/film 9360 11280   # and once more, now that the screens can show the real film
python3 tools/scan.py 0 11280                               # look at every frame: dead blocks, frozen or missing frames
python3 tools/cuts.py 0 11280 20; python3 tools/flash.py 0 11280   # sudden changes; flashing after ITU-R BT.1702
build/film --bake curve > audio/zoom.csv; python3 audio/score.py; python3 audio/mix.py
tools/deliver.sh                                            # one file below 100 MB, and the full-quality one in four parts
