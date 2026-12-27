#!/bin/bash
# bash tools/banc.sh <commande…> : fige une copie des scripts dans build/banc (les données restent partagées) et y lance la commande avec JEU=build/banc.
cd "$(dirname "$0")/.."; B=build/banc; mkdir -p $B/.godot; W="$(cygpath -w "$PWD")"
for d in assets; do [ -e $B/$d ] || cmd //c mklink //J "$W\\build\\banc\\$d" "$W\\game\\$d" > /dev/null; done; [ -e $B/.godot/imported ] || cmd //c mklink //J "$W\\build\\banc\\.godot\\imported" "$W\\game\\.godot\\imported" > /dev/null
cp -r game/scripts game/shaders game/scenes game/project.godot $B/; cp game/*.svg game/*.png $B/ 2>/dev/null; cp game/.godot/*.cfg game/.godot/*.bin $B/.godot/ 2>/dev/null; JEU=$B exec "$@"
