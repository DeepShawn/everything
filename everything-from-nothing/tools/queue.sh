#!/bin/bash
# queue.sh BIN FILE -- render every missing chunk of the ranges listed in FILE ("F0 F1" per line, multiples of 120). FILE is read again before each chunk, so priorities can change while it runs.
B=$1; Q=$2; declare -A bad
while :; do next=""; while read -r a b _; do [ -z "$a" ] && continue; for ((f=a; f<b; f+=120)); do [ -f "$(printf build/seg/%05d.mkv $f)" ] && continue; [ -n "${bad[$f]}" ] && continue; next=$f; break 2; done; done < "$Q"
  [ -z "$next" ] && break; tools/render.sh "$B" "$next" "$((next+120))" | grep -v finished; [ -f "$(printf build/seg/%05d.mkv $next)" ] || bad[$next]=1; done; echo "queue finished${bad[*]:+ (some chunks FAILED)}"
