#!/bin/bash
# Refait la carte V3 dans le jeu à partir de la V2 corrigée. bash tools/world/v3/tout.sh [sol] [courses] [bati] [fin] [tel] ; sans mot : tout. Il faut build/v3 (voir preparer.sh) et build/world.
set -e -o pipefail; cd "$(dirname "$0")/../../.."; export PYTHONIOENCODING=utf8; V=tools/world/v3; [ $# = 0 ] && set -- sol courses bati fin tel
for e in "$@"; do case $e in
	sol) python -W ignore $V/relief.py; MONDE=build/v3/w SORTIE=build/v3/o node tools/world/infra.mjs | grep -E "murs|jupes|pente max" | cut -c1-600; python -W ignore $V/assembler.py sol | cut -c1-400;;
	bati) MONDE=build/v3/w node $V/batir.mjs;;
	fin) for k in 1 2 3 echec; do [ $k = echec ] && exit 1; python -W ignore $V/assembler.py fin && break; sleep 3; done; bash tools/verif.sh;; # l'antivirus tient parfois un fichier : on recommence ; réimporte les images du sol, sinon le jeu montre les anciennes
	courses) python -W ignore tools/world/courses.py | tail -30;;
	tel) python tools/alleger.py;;
esac; done
