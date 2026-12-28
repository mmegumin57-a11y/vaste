#!/bin/bash
# Prépare build/v3 (une seule fois) : données de la version v2-corrigee, relief et routes de départ, statues allégées. Ne marche que sur le PC qui a build/world et build/models.
set -e -o pipefail; cd "$(dirname "$0")/../../.."; export PYTHONIOENCODING=utf8; W=game/assets/world; mkdir -p build/v3/{base,w,o,wb,ob,wn}
for f in $(git ls-tree --name-only v2-corrigee $W/); do git show v2-corrigee:$f > build/v3/base/$(basename $f); done
cp build/world/{h4096.f32,roads.json,rdist2048.f32,river.json} build/v3/wb/; MONDE=build/v3/wb SORTIE=build/v3/ob node tools/world/infra.mjs > /dev/null
cp build/v3/wb/h4096.f32 build/v3/h4096_base.f32; cp build/v3/wb/hfinal0.f32 build/v3/hfinal0_base.f32; cp build/v3/wb/rdistf.f32 build/v3/rdistf_base.f32; cp build/v3/ob/lamps.bin build/v3/lampes_routes_base.bin; cp build/world/{rdist2048.f32,river.json} build/v3/w/
python tools/world/v3/convertir_alt.py; python tools/world/v3/alleger_modeles.py; echo "prêt : bash tools/world/v3/tout.sh"
