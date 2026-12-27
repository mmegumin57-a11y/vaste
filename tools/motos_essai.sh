#!/bin/bash
# bash tools/motos_essai.sh : quatre essais de moto en pilotage automatique, en parallèle (~30 s)
cd "$(dirname "$0")/.."; bash tools/verif.sh || exit 1; export JEU=game SEUL=seul L=9
for v in faucon spectre lumen; do VEH=$v T=${T:-28} bash tools/courses_essai.sh corniche > /tmp/z_$v.txt 2>&1 & done; VEH=vagabonde T=${T2:-40} bash tools/courses_essai.sh selene > /tmp/z_vagabonde.txt 2>&1 & wait
for v in faucon spectre lumen vagabonde; do echo "== $v"; grep "suivi\|COURSE\|remis\|arr" /tmp/z_$v.txt | cut -c1-${N:-520}; done
