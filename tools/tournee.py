# Tournée de contrôle : photographie toute la carte, carré par carré, et range les images en planches de 16 (build/vues/<nom>_00.jpg…). python tools/tournee.py nom [pas=512] ; TOD=13 heure, GL=1 rendu du téléphone, ZONE=x0,x1,z0,z1
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'world'))
from vues import photos
from verif_carte import sol, eau
def points(pas, zone): # un point de vue par carré : de trois quarts, au-dessus du relief ; la mer sans rien est sautée
    L = []
    for i, z in enumerate(np.arange(zone[2] + pas / 2, zone[3], pas)):
        for x in np.arange(zone[0] + pas / 2, zone[1], pas):
            g = np.linspace(-pas / 2, pas / 2, 9); X, Z = np.meshgrid(x + g, z + g); X = np.clip(X, -4090, 4090); Z = np.clip(Z, -4090, 4090); h = sol(X.ravel(), Z.ravel()); e = eau(X.ravel(), Z.ravel())
            if (h > e - 1).mean() < .04: continue
            y = float(max(np.percentile(h, 60), np.median(e))); best = None
            for a in (180, 135, 225, 90, 270, 0): # caméra au sud de préférence
                d = np.array([math.sin(math.radians(a)), -math.cos(math.radians(a))]); cx, cz = np.clip(x + d[0] * pas * .62, -4090, 4090), np.clip(z + d[1] * pas * .62, -4090, 4090); t = np.linspace(0, .8, 24); q = sol(cx + (x - cx) * t, cz + (z - cz) * t); cy = max(y + pas * .36, float(q[0]) + 40, float((q - y * t).max() / max(1e-3, 1)) * 0 + float(q.max()) + 25)
                if best is None or cy < best[0] - 40: best = (cy, cx, cz)
            L.append(['%d %d' % (x, z), float(x), y, float(z), 0, 0, [round(float(best[1]), 1), round(float(best[0]), 1), round(float(best[2]), 1)]])
    return L
if __name__ == '__main__':
    nom = sys.argv[1]; pas = float(sys.argv[2]) if len(sys.argv) > 2 else 512.; zone = [float(v) for v in os.environ.get('ZONE', '-4096,4096,-4096,4096').split(',')]; L = points(pas, zone); print(len(L), 'points de vue')
    for k in range(0, len(L), 16):
        if os.environ.get('LOT') and str(k // 16) not in os.environ['LOT'].split(','): continue
        photos(L[k:k + 16], '%s_%02d' % (nom, k // 16), bool(os.environ.get('GL')), float(os.environ.get('TOD', 13)), 4, 480, 62., int(os.environ.get('PAR', 3)))
