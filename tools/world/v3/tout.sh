#!/bin/bash
# Refait la carte de 12 km dans le jeu. bash tools/world/v3/tout.sh [etape]... ; sans mot : tout, dans l'ordre. Il faut build/v4 (préparé par preparer.sh, puis etendre.py) et build/world.
# terres : relief des terres nouvelles | voies : tracés | sol : chaussées et sol | socles : terrain modelé autour des grands monuments (grands.json) | courses | bati : bâtiments de la carte d'origine | neufs : paquets des terres nouvelles (TERRES="cite stade" pour quelques-uns) | fin : assemblage (6 min) | tel : données légères
set -o pipefail; cd "$(dirname "$0")/../../.."; export PYTHONIOENCODING=utf8; V=tools/world/v3; L=build/v4; [ $# = 0 ] && set -- terres voies sol socles courses bati neufs fin tel
lance() { local j=$1; shift; "$@" > "$L/journal_$j.txt" 2>&1 || { tail -8 "$L/journal_$j.txt" | cut -c1-500; echo "échec : $j"; exit 1; }; }
assemble() { local k; for k in 1 2 3; do python -W ignore $V/assembler.py $1 > $L/journal_$1.txt 2>&1 && return; sleep 4; done; tail -8 $L/journal_$1.txt | cut -c1-500; exit 1; } # l'antivirus tient parfois un fichier : on recommence
neuf() { MONDE=$L/w node $V/terres_bat.mjs $1 > $L/journal_t_$1.txt 2>&1 || echo "échec : $1"; }
for e in "$@"; do S=$SECONDS; case $e in
	terres) lance terres python -W ignore $V/terres.py;;
	voies) lance boucle python -W ignore $V/voies.py boucle; lance chemins node $V/chemins.mjs; lance voies python -W ignore $V/voies.py; grep -hE "IMPOSS|CROIS|GABARIT" $L/journal_chemins.txt $L/journal_voies.txt | cut -c1-200;;
	sol) SOL=1; MONDE=$L/w SORTIE=$L/o lance infra node tools/world/infra.mjs; assemble sol; cp game/assets/world/{infra,voies,voies2}.vpak $L/origine/; lance graphe python -W ignore tools/world/graphe.py;;
	socles) lance socles python -W ignore $V/socles.py $([ -n "$SOL" ] && echo garder);;
	courses) lance courses python -W ignore tools/world/courses.py;;
	bati) MONDE=$L/w lance batir node $V/batir.mjs;;
	neufs) for n in ${TERRES:-val cendre sel celadon delta landes cite stade}; do neuf $n & done; wait; [ -z "$TERRES" ] && { neuf haltes; neuf neige; neuf cimes; neuf alpes; neuf volcan; neuf hanami; neuf grands; neuf bouts; neuf attraits; neuf secrets; }; grep -h "triangles," $L/journal_t_*.txt | cut -c1-160;; # haltes et neige évitent ce que les autres ont construit : elles passent après
	fin) cp $L/origine/*.vpak game/assets/world/; assemble fin; lance net python -W ignore tools/world/nettoyer.py; bash tools/verif.sh;; # réimporte les images du sol, sinon le jeu montre les anciennes
	tel) python tools/alleger.py;;
	*) echo "étape inconnue : $e"; exit 1;;
esac; echo "$e : $((SECONDS-S)) s"; done; true
