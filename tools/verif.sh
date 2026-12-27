#!/bin/bash
# Importe le projet et vérifie que tous les scripts compilent (sans fenêtre). Code de sortie 1 en cas d'erreur.
cd "$(dirname "$0")/.."; . tools/godot.sh; P="$(cygpath -w "$PWD/game")"
sed -i 's/^\(\t\+\) \+/\1/' game/scripts/*.gd
C=game/.godot/global_script_class_cache.cfg; [ -n "$(find game/scripts game/assets game/shaders game/scenes -newer $C -type f 2>/dev/null | head -1)" ] || exit 0
timeout 120 "$G" --headless --path "$P" --import > /tmp/imp.log 2>&1
E=$(timeout 60 "$G" --headless --path "$P" res://scenes/verif.tscn 2>&1 | grep -E -A1 "Parse Error|Compile Error" | grep -v "^--" | awk '!v[$0]++' | head -${N:-14} | cut -c1-240)
if [ -n "$E" ]; then echo "ERREURS DE SCRIPT"; echo "$E"; exit 1; fi; touch $C; echo "scripts OK"
