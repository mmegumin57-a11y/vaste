#!/bin/bash
# Refait les routes de la carte livrée après un changement dans infra.mjs. Repart toujours des données de la version v2 (git), donc relançable. Ne marche que sur le PC qui a build/world.
[ -f "$(dirname "$0")/../../game/assets/world/v3.vpak" ] && { echo "Carte V3 : ce script effacerait les nouvelles zones. Utiliser : bash tools/world/v3/tout.sh"; exit 1; }
set -e -o pipefail; cd "$(dirname "$0")/../.."; W=game/assets/world; E=build/monde_essai; mkdir -p $E/w $E/o; cp build/world/{h4096.f32,roads.json,rdist2048.f32,river.json} $E/w/
[ -f $E/hfinal0_v1.f32 ] || cp build/world/hfinal0.f32 $E/hfinal0_v1.f32
git checkout ${BASE:-v2} -- $W/{road.png,surf.bin,height_hi.bin,height_lo.bin,infra.vpak,lamps.bin,minmax.bin,monuments.vpak,normal.png,retouches.json,roads.json,trees.bin,veg_far.bin}
MONDE=$E/w SORTIE=$E/o node tools/world/infra.mjs | grep -E "lac|remblais|murs|marche|lames|falaises"; PYTHONIOENCODING=utf8 python -W ignore tools/world/poser_routes.py ecrire
PYTHONIOENCODING=utf8 python -W ignore tools/world/poser_sols.py ecrire
PYTHONIOENCODING=utf8 python -W ignore tools/world/poser_bords.py
