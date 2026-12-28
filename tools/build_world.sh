#!/bin/bash
# Reconstruit le monde : routes → ouvrages → ville → monuments → végétation + lumières + export. Options : r (routes), v (ville), m (monuments), e (export), c (courses, surfaces et brume)
cd "$(dirname "$0")/world" || exit 1; W=${1:-rvmec}
[ -z "$FORCER" ] && [ -f ../../game/assets/world/v3.vpak ] && { echo "Carte V3 : ce script effacerait les nouvelles zones. Utiliser : bash tools/world/v3/tout.sh (FORCER=1 pour refaire quand même l'ancienne carte)"; exit 1; }
[[ $W == *r* ]] && { node roads.mjs | tail -2 || exit 1; node infra.mjs | tail -2 || exit 1; }
[[ $W == *v* ]] && { node city.mjs | tail -1 || exit 1; }
[[ $W == *m* ]] && { node monuments.mjs || exit 1; }
[[ $W == *[me]* ]] && { PYTHONIOENCODING=utf8 python degager.py ecrire | tail -1 || exit 1; } # le terrain ne dépasse jamais la chaussée
if [[ $W == *e* ]]; then node veg.mjs > /tmp/veg.log 2>&1 & A=$!; node lampmap.mjs & B=$!; wait $A || { cat /tmp/veg.log; exit 1; }; tail -1 /tmp/veg.log; wait $B; node export.mjs | tail -3; fi
if [[ $W == *c* ]]; then cd ../..; python tools/world/surf.py > /dev/null & python tools/world/brume.py > /dev/null & PYTHONIOENCODING=utf8 python tools/world/courses.py > build/courses.log & wait; grep -c virage build/courses.log; fi
