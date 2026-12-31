#!/bin/bash
# bash tools/persos/robe.sh [pli [noms]] [final [noms]] : garde-robe de Rato (patrons, tissu, fichiers). Sans argument : tout. Environ 4 min, Blender 5.x. Ensuite : python tools/alleger.py geo
cd "$(dirname "$0")/../.."; B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"; b() { "$B" -b --factory-startup -P tools/persos/rato_blender.py -- "$@" 2>&1 | grep -E "^(tissu|poids|ecrit)|Error|line [0-9]"; }
T=$SECONDS; [ -z "$1" ] && { python tools/persos/robe.py; set -- pli "" final ""; }
while [ -n "$1" ]; do
  if [ "$1" = pli ]; then L="${2:-combi cuir jogging salop chaud tshirt short}"; for n in $L; do while [ $(jobs -rp | wc -l) -ge 4 ]; do sleep .5; done; b pli:$n & done; wait; fi
  if [ "$1" = final ]; then L="${2:-doudoune combi teddy cuir salopette tshirt chaud,laine jogging,mitaines short,gants neige,moto montantes,bottines peau_bras,peau_jambes}"; for n in $L; do while [ $(jobs -rp | wc -l) -ge 4 ]; do sleep .5; done; b robe:$n & done; wait; fi
  shift 2; done; echo "total $((SECONDS-T)) s"
