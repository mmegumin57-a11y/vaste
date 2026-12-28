#!/bin/bash
# bash tools/tout_verifier.sh : contrôle complet de la carte livrée (scripts, eau, trous, marches, obstacles, terre sur les dalles, une voiture sur chaque route). Environ deux minutes.
cd "$(dirname "$0")/.."; export PYTHONIOENCODING=utf8; D=build/controle; mkdir -p $D; bash tools/verif.sh || exit 1
for k in carte trous marches obst terre surface gabarit arbres; do N=${N:-4} python -W ignore tools/world/verif_$k.py > $D/$k.txt 2>&1 & done; wait
echo "trous dans la chaussée : $(tail -1 $D/trous.txt)"; echo "marches de plus de 10 cm : $(tail -1 $D/marches.txt)"; echo "objets sur une chaussée (hors circuit et carrefours) :"; grep -vE "^circuit|^gabarit|infra (ASPHALT|PAINT|YELLOW|GRAVEL|PAVING)" $D/gabarit.txt | cut -c1-90; echo "obstacles : $(tail -1 $D/obst.txt)"; head -1 $D/terre.txt; grep "^==" $D/carte.txt $D/surface.txt | cut -d: -f2-
tail -1 $D/arbres.txt; grep -l "Traceback" $D/*.txt; bash tools/tour_routes.sh; echo "détails dans $D"
