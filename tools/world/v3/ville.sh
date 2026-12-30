#!/bin/bash
# Refait Port-Solane (city.mjs, batir.mjs) dans la carte V3, sans toucher aux arbres ni aux lampadaires : bash tools/world/v3/ville.sh, puis tout.sh fin tel. S'arrête si les arbres, les lampes ou le plan des rues changent (il faudrait alors poser_ville.py).
set -e -o pipefail; cd "$(dirname "$0")/../../.."; E=build/ville_essai; mkdir -p $E/w $E/o; cp build/v4/monde/{hfinal0.f32,coast2048.f32,roads_final.json,lamps_road.f32,signs.json} $E/w/
MONDE=$E/w SORTIE=$E/o node tools/world/city.mjs | tail -3 | cut -c1-300
cmp $E/w/citytrees.json $E/arbres_avant.json; cmp $E/w/lamps_city.f32 $E/lampes_avant.f32; cmp $E/o/ville.json game/assets/world/ville.json
cp $E/o/ville.vpak build/v4/base/ville.vpak; cp $E/o/ville.vpak game/assets/world/ville.vpak
PYTHONIOENCODING=utf8 python -W ignore - <<'P'
import json, sys; import numpy as np; from PIL import Image
sys.path.insert(0, 'tools/world'); from poser_ville import lumiere
I = np.array(Image.open('build/v4/base/lampmap_v2.png')); n = I.shape[0]; C, _, _ = lumiere([], json.load(open('build/ville_essai/w/glow_retire.json')), (0, n, 0, n)); m = C.max(-1) > 0
I[..., :3][m] = np.clip(np.sqrt(np.maximum((I[..., :3][m] / 255.) ** 2 * 2 - C[m], 0) / 2) * 255, 0, 255).astype(np.uint8); Image.fromarray(I).save('build/v4/base/lampmap.png'); print('lueurs retirées sur', int(m.sum()), 'points')
P
