#!/bin/bash
# bash tools/essai_web.sh etapes.json [args du jeu] : exporte la version navigateur PC, la découpe et la joue dans un vrai navigateur (tools/nav.mjs). SANS=1 : ne réexporte pas. DPR, LENT, PC, T : voir nav.mjs
cd "$(dirname "$0")/.."; . tools/godot.sh
if [ -z "$SANS" ]; then timeout 110 "$G" --headless --path "$(cygpath -m "$PWD/game")" --export-release "Web essai PC" "$(cygpath -m "$PWD/build/web_essai/index.html")" > /tmp/web1.log 2>&1 || { echo "EXPORT RATÉ"; tail -5 /tmp/web1.log; exit 1; }; grep -i "^ *error\|SCRIPT ERROR" /tmp/web1.log | head -5; PYTHONIOENCODING=utf8 python tools/paquet_web.py build/web_essai build/web_pc; fi
for f in "$1"; do T=${T:-90} node tools/nav.mjs "build/web_pc?essai=${2:---tel}" "build/jeu/$(basename "$f" .json)" "$f"; done
