#!/bin/bash
# bash tools/jeu.sh scenario1.json [scenario2.json ...] : parties rejouées en parallèle, captures dans build/jeu/<scenario>/ + planche. GL=1 : rendu téléphone.
cd "$(dirname "$0")/.."; . tools/godot.sh; P="$(cygpath -w "$PWD/game")"; T0=$SECONDS
C=game/.godot/global_script_class_cache.cfg; if [ -n "$(find game/scripts game/assets game/shaders -newer $C -type f 2>/dev/null | head -1)" ]; then timeout 120 "$G" --headless --path "$P" --import > /tmp/imp.log 2>&1; touch $C; E=$(timeout 60 "$G" --headless --path "$P" res://scenes/verif.tscn 2>&1 | grep -E "Parse Error|Compile Error|gd:[0-9]+\)" | head -14); if [ -n "$E" ]; then echo "ERREURS DE SCRIPT"; echo "$E" | cut -c1-240; exit 1; fi; fi
un() { local n=$(basename "$1" .json); local D="$(cygpath -m "$PWD")/build/jeu/$n"; mkdir -p "$D"; rm -f "$D"/[0-9][0-9]_*.png "$D"/_planche.jpg; local D0=$(date +%s); python tools/jeu_aide.py liste "$1" "$D"
echo "== $n"; timeout ${T:-110} "$G" --path "$P" ${GL:+--rendering-method gl_compatibility} --audio-driver Dummy --position ${POS:--4000,100} $MOTEUR --disable-vsync --fixed-fps 60 -- --jeu="$D/_s.json" --neuf $PLUS 2>&1 | grep -v "^$\|^Vulkan\|^Godot Eng\|^OpenGL\|BUG: Unref\|string_name\|   at: " | cut -c1-260 | head -${N:-30}
python tools/jeu_aide.py planche "$D" $D0 ${COLS:-2}; }
for s in "$@"; do un "$s" > /tmp/jeu_$(basename "$s" .json).log 2>&1 & done; wait; for s in "$@"; do cat /tmp/jeu_$(basename "$s" .json).log; done; echo "total $((SECONDS-T0)) s"
