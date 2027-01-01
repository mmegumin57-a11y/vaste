#!/bin/bash
# bash tools/tout_verifier.sh : contrôle complet de la carte livrée (scripts, eau, rivière, trous, marches, obstacles, terre sur les dalles, objets qui flottent, accès aux villages, murs droits du relief, une voiture sur chaque route), puis la liste des défauts dans docs/DEFAUTS_CARTE.md. Environ quatre minutes.
cd "$(dirname "$0")/.."; export PYTHONIOENCODING=utf8; D=build/controle; mkdir -p $D; T0=$SECONDS; bash tools/verif.sh || exit 1; python tools/world/verif_cellules.py || echo "ATTENTION : sol solide ou détails mal rangés"
# plusieurs vagues, pour ne pas étouffer l'ordinateur : la voiture et le gabarit, puis tout le reste
J=${J:-8} L=600 bash tools/tour_routes.sh > $D/tour.txt 2>&1 & python -W ignore tools/world/verif_gabarit.py > $D/gabarit.txt 2>&1 & wait
un() { local k=$1 f=tools/world/verif_$1.py; [ $k = villages ] && f=tools/world/villages.py; for e in 1 2 3; do N=${N:-60} python -W ignore $f > $D/$k.txt 2>&1 && return; grep -q "MemoryError\|Unable to allocate" $D/$k.txt || return; sleep 5; done; } # mémoire pleine : on recommence
python tools/world/verif_noye.py | tail -${NOYE:-6}
echo "bâti sur une piste de ski ou un tracé de course : $(N=200 PYTHONIOENCODING=utf8 python tools/world/verif_obst.py traces | tee $D/traces.txt | grep OBSTACLES)"
for v in "carte trous marches obst" "terre surface arbres" "pose riviere villages droites rues chevauche"; do for k in $v; do un $k & done; wait; done
echo "trous dans la chaussée : $(tail -1 $D/trous.txt)"; echo "marches de plus de 10 cm : $(tail -1 $D/marches.txt)"; echo "$(tail -1 $D/gabarit.txt)"; echo "obstacles : $(tail -1 $D/obst.txt)"; head -1 $D/terre.txt; grep -h "^==" $D/carte.txt $D/surface.txt $D/pose.txt; tail -1 $D/arbres.txt; tail -1 $D/villages.txt; tail -1 $D/riviere.txt; tail -1 $D/droites.txt; grep "^TOUR" $D/tour.txt
for k in detail invisible; do python -W ignore tools/world/verif_$k.py > $D/$k.txt 2>&1; grep -h "^==" $D/$k.txt | cut -c1-150; done # détails (plantes, herbe, passants, surfaces qui clignotent) et sols que l'on ne voit pas ; après « pose », qui range la géométrie
python -W ignore tools/world/verif_portes.py | tee $D/portes.txt | tail -6; python tools/world/verif_bouts.py | tee $D/bouts.txt | tail -8; PYTHONUTF8=1 python tools/world/verif_murs_bout.py | tee $D/murs_bout.txt | tail -6; python tools/verif_sinon.py | tail -3 # portes que l'on peut atteindre à pied, routes sans but, piège du « else »
python tools/world/bilan.py; r=$?; echo "détails dans $D, $((SECONDS-T0)) s"; exit $r
