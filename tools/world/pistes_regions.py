"""Compte les pistes, chemins et sentiers de chaque région, et dit où mène chacun (les deux bouts : autre route, village, lieu). Étape A5 : trois au moins par région.   python tools/world/pistes_regions.py"""
import json, os
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'
BIOMES = ['Plaines d’Émeline', 'Port-Solane', 'Mer d’Ambre', 'Couronne Blanche', 'Lac Sélène', 'Hautes-Dorées', 'Côte Céladon', 'Sylve d’Émeraude', 'Terres de Cendre'] # même ordre que world.gd
B = np.fromfile(W + 'surf.bin', np.uint8)[:262144].reshape(512, 512); bi = lambda x, z: B[np.clip(((z + 4096) / 16).astype(int), 0, 511), np.clip(((x + 4096) / 16).astype(int), 0, 511)]
R = json.load(open(W + 'roads.json', encoding='utf8')); P = {r['id']: np.array([p[:3] for p in r['p']], float) for r in R}; O = {}; bouts = []
for r in R:
    if r['t'] not in ('dirt', 'track'): continue
    p = P[r['id']]; l = np.hypot(*np.diff(p[:, [0, 2]], axis=0).T); b = bi(p[:-1, 0], p[:-1, 2]); au = lambda q: min((float(np.hypot(P[k][:, 0] - q[0], P[k][:, 2] - q[2]).min()), k) for k in P if k != r['id'])
    a, z = au(p[0]), au(p[-1]); bouts.append((r.get('n') or r['id'], round(l.sum()), a, z))
    for k in np.unique(b):
        if l[b == k].sum() > 250: O.setdefault(int(k), []).append('%s %d m' % (r.get('n') or r['id'], l[b == k].sum()))
for k, n in enumerate(BIOMES): print('%-20s %d : %s' % (n, len(O.get(k, [])), ', '.join(O.get(k, []))))
print('bouts qui ne touchent aucune route :'); [print('  %s (%d m) : début à %.0f m de %s, fin à %.0f m de %s' % (n, l, a[0], a[1], z[0], z[1])) for n, l, a, z in bouts if a[0] > 12 or z[0] > 12]
