#!/bin/bash
# bash tools/persos/rato.sh [formes] [tissu] [final] : refait Rato (sans argument : tout). Il faut Blender 5.x.
cd "$(dirname "$0")/../.."; B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"; b() { "$B" -b --factory-startup -P tools/persos/rato_blender.py -- "$@" 2>&1 | grep -E "^(tissu|poids|ecrit)|Error|line [0-9]"; }
E="${*:-formes tissu final}"; T=$SECONDS
[[ $E == *formes* ]] && { python tools/persos/rato.py & python tools/persos/rato.py acc & wait; }; [[ $E == *tissu* ]] && { b jean & b sweat & wait; }; [[ $E == *final* ]] && b final; [[ $E == *voir* ]] && b voir; echo "total $((SECONDS-T)) s"
