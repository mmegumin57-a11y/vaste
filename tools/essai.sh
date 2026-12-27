#!/bin/bash
# bash tools/essai.sh route route2 route3 air eau bosse : essais physiques sans affichage, en parallèle
cd "$(dirname "$0")/.."; . tools/godot.sh; P="$(cygpath -w "$PWD/game")"; F="^Godot\|^$\|BUG: Unref\|string_name\|leaked\|ObjectDB\|at: \|WARNING\|Please call\|Pages in use\|^Vulkan"
importe
E=$(timeout 60 "$G" --headless --path "$P" res://scenes/verif.tscn 2>&1 | grep -E "Parse Error|Compile Error|gd:[0-9]+\)" | head -${NE:-14}); if [ -n "$E" ]; then echo "ERREURS DE SCRIPT"; echo "$E" | cut -c1-240; exit 1; fi
for k in "$@"; do timeout ${T:-75} "$G" --headless --fixed-fps 60 --path "$P" -- --essai=$k > /tmp/essai_$k.log 2>&1 & done; wait
for k in "$@"; do echo "== $k"; grep -v "$F" /tmp/essai_$k.log | cut -c1-330 | head -${N:-16}; done
