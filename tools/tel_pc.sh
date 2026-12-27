#!/bin/bash
# bash tools/tel_pc.sh scenario.json : même partie en rendu téléphone (gauche) et PC (droite) -> build/jeu/cmp.jpg
cd "$(dirname "$0")/.."; n=$(basename "$1" .json); rm -f build/jeu/cmp.jpg; bash tools/verif.sh || exit 1
GL=1 PLUS="--tel" WIN=${WIN:-1280x591} N=60 bash tools/jeu.sh "$1" 2>&1 | grep -i "error" | grep -v "still in use" | head -${E:-6} | cut -c1-220
rm -f build/jeu/${n}_gl/[0-9][0-9]_*.png; mkdir -p build/jeu/${n}_gl; cp build/jeu/$n/[0-9][0-9]_*.png build/jeu/${n}_gl/
PLUS="--tel" WIN=${WIN:-1280x591} N=60 bash tools/jeu.sh "$1" 2>&1 | grep -i "error" | grep -v "still in use" | head -4 | cut -c1-220; python tools/cote.py build/jeu/${n}_gl build/jeu/$n build/jeu/cmp.jpg
