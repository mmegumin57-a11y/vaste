#!/bin/bash
# Refait la carte V3 dans le jeu à partir de la V2 corrigée. bash tools/world/v3/tout.sh [sol] [courses] [bati] [fin] [tel] ; sans mot : tout. Il faut build/v3 (voir preparer.sh) et build/world.
set -e -o pipefail; cd "$(dirname "$0")/../../.."; export PYTHONIOENCODING=utf8; V=tools/world/v3; [ $# = 0 ] && set -- sol courses bati fin tel
for e in "$@"; do case $e in
	sol) python -W ignore $V/relief.py; python -W ignore $V/voies.py boucle | tail -1; node $V/chemins.mjs; python -W ignore $V/voies.py | grep -E "CROISEMENT|GABARIT|ECHANGEUR|voies"; # boucle : tracé de l'autoroute et carte des obstacles ; chemins : tracé des liaisons, pistes et sentiers
		 MONDE=build/v3/w SORTIE=build/v3/o node tools/world/infra.mjs | grep -E "murs|jupes|pente max" | cut -c1-600; python -W ignore $V/assembler.py sol | cut -c1-400; python -W ignore tools/world/graphe.py;; # graphe : réseau lu par le guidage et la circulation
	bati) python tools/textures/panneaux.py | tail -1; MONDE=build/v3/w node $V/batir.mjs;;
	fin) for k in 1 2 3 echec; do [ $k = echec ] && exit 1; python -W ignore $V/assembler.py fin && break; sleep 3; done; bash tools/verif.sh;; # l'antivirus tient parfois un fichier : on recommence ; réimporte les images du sol, sinon le jeu montre les anciennes
	courses) python -W ignore tools/world/courses.py | tail -30;;
	tel) python tools/alleger.py;;
esac; done
