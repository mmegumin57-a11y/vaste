#!/bin/bash
# bash tools/tout_verifier.sh : contrôle complet de la carte livrée (scripts, eau, rivière, trous, marches, obstacles, terre sur les dalles, objets qui flottent, accès aux villages, une voiture sur chaque route), puis la liste des défauts dans docs/DEFAUTS_CARTE.md. Environ quatre minutes.
cd "$(dirname "$0")/.."; export PYTHONIOENCODING=utf8; D=build/controle; mkdir -p $D; T0=$SECONDS; bash tools/verif.sh || exit 1
# deux vagues, pour ne pas étouffer l'ordinateur : la voiture et le gabarit, puis tout le reste
J=8 L=600 bash tools/tour_routes.sh > $D/tour.txt 2>&1 & python -W ignore tools/world/verif_gabarit.py > $D/gabarit.txt 2>&1 & wait
for k in carte trous marches obst terre surface arbres pose riviere; do N=${N:-60} python -W ignore tools/world/verif_$k.py > $D/$k.txt 2>&1 & done; python tools/world/villages.py > $D/villages.txt 2>&1 & wait
echo "trous dans la chaussée : $(tail -1 $D/trous.txt)"; echo "marches de plus de 10 cm : $(tail -1 $D/marches.txt)"; echo "$(tail -1 $D/gabarit.txt)"; echo "obstacles : $(tail -1 $D/obst.txt)"; head -1 $D/terre.txt; grep -h "^==" $D/carte.txt $D/surface.txt $D/pose.txt; tail -1 $D/arbres.txt; tail -1 $D/villages.txt; tail -1 $D/riviere.txt; grep "^TOUR" $D/tour.txt
grep -l "Traceback" $D/*.txt; python tools/world/bilan.py; echo "détails dans $D, $((SECONDS-T0)) s"
