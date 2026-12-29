"""Relève la commande que tient chaque main de Rato : python tools/vehicles/prises.py (après un changement de volant, de guidon ou de manche).
Écrit game/assets/models/prises.json : {véhicule: {"G" et "D": [centre x, y, z, axe x, y, z (vers le pouce), rayon]}}, au repère du jeu.
Le jeu s'en sert pour aligner la main et fermer les doigts jusqu'au contact (perso.gd, os_rato.gd). Les volants de voiture se calculent en jeu."""
import json, os, sys
import numpy as np
from feux import D, lire
MAT = 'PAINT PAINT2 GLOSS RUBBER CHROME METAL GLASS LAMP TAIL TURN LEATHER ACCENT 12 13 14 15 16 17 18 NEON CARBON HOT JET WHITE PLASTIC CLEAR ECRAN'.split() + ['?'] * 9
ORDRE = ['RUBBER', 'LEATHER', 'WHITE', 'METAL', 'CHROME']
def morceaux(n, o=(0, 0, 0)): # pièces séparées d'un modèle
    R = []
    for v, m, f in lire(n):
        if not len(f): continue
        q = np.round(v * 1e4).astype(np.int64); _, k = np.unique(q, axis=0, return_inverse=True); k = k.ravel(); p = np.arange(k.max() + 1)
        def r(i):
            while p[i] != i: p[i] = p[p[i]]; i = p[i]
            return i
        for a, b, c in k[f]:
            x, y, z = r(a), r(b), r(c); p[y] = x; p[r(z)] = r(x)
        g = np.array([r(i) for i in range(len(p))])[k[f[:, 0]]]
        for i in np.unique(g): t = f[g == i]; R.append((v[t] + np.float32(o), int(m[t[0, 0]])))
    return R
def cylindre(T, c, l=.045): # axe, centre et rayon de la pièce autour du point c
    P = T.reshape(-1, 3); a = T[:, 1] - T[:, 0]; b = T[:, 2] - T[:, 0]; n = np.cross(a, b); s = np.linalg.norm(n, axis=1); C = T.mean(1); w = s * np.exp(-((C - c) ** 2).sum(1) / (2 * l * l)); n = n / np.maximum(s, 1e-12)[:, None]
    if w.sum() < 1e-9: return None
    e, V = np.linalg.eigh((n * w[:, None]).T @ n / w.sum()); ax = V[:, 0] # l'axe est perpendiculaire à toutes les faces
    U = V[:, 1:]; q = C @ U; nn = n @ U; A = np.concatenate([np.stack([nn[:, 0] * 0 + 1, nn[:, 0] * 0, nn[:, 0]], 1), np.stack([nn[:, 0] * 0, nn[:, 0] * 0 + 1, nn[:, 1]], 1)]); W = np.sqrt(np.concatenate([w, w])); x = np.linalg.lstsq(A * W[:, None], np.concatenate([q[:, 0], q[:, 1]]) * W, rcond=None)[0]
    o = U @ x[:2]; o = o + ax * ((c - o) @ ax); return o, ax, abs(float(x[2])), float(e[0])
if __name__ == '__main__':
    J = json.load(open(os.path.join(D, 'vehicules.json'), encoding='utf8')); O = {}
    for k, d in J.items():
        if 'main' not in d: continue
        N = [('v_' + k, (0, 0, 0))] + [(p['m'], p['p']) for p in d.get('pieces', []) if os.path.exists(os.path.join(D, p['m'] + '.vmsh'))] + ([('k_' + k, (0, 0, 0))] if os.path.exists(os.path.join(D, 'k_%s.vmsh' % k)) else [])
        gui = d.get('genre') in ('moto', 'quad', 'motovolante'); M = [(n, t, m) for n, o in N for t, m in morceaux(n, o)]
        for s, g in ((1, 'D'), (-1, 'G')):
            c = np.array([(0 if gui else d['siege'][0]) + s * d['main'][0], d['main'][1], d['main'][2]]); L = []
            for n, t, m in M:
                P = t.reshape(-1, 3); e = np.linalg.norm(P - c, axis=1).min()
                if e > .11 or np.ptp(P, axis=0).max() > 1.3 or MAT[m] not in ORDRE: continue
                q = cylindre(t, c)
                if q and .0095 < q[2] < .034 and np.linalg.norm(q[0] - c) < .06: L.append((ORDRE.index(MAT[m]) + (e > .062) * 10 + (np.ptp(P, axis=0).max() < .055) * 5 * (k != 'echassier') + n.startswith('v_') * (k not in ('mule',)) * 3 * any(x[0] == 'k_' + k for x in M), n, q, P))
            if not L: print(k, g, 'RIEN'); continue
            _, n, (o, ax, r, e), P = min(L, key=lambda x: x[0]); ax = ax * np.sign(ax @ (-s * .5, 1, -.2)) # le pouce va vers le haut, ou vers le milieu d'un guidon
            if k == 'martinet': o = o + ax * (.026 if s > 0 else -.058) # un seul manche : une main au-dessus de l'autre
            elif abs(ax[1]) > .8 and np.ptp(P, axis=0).max() < .8 and k not in ('echassier', 'riviera', 'ecume', 'lame', 'aero'): h = (P - o) @ ax; o = o + ax * min(0., h.max() - .046) # sous le bouton du manche
            r = round(float(r), 4); O.setdefault(k, {})[g] = [round(float(x), 4) for x in (*o, *ax)] + [r]; print(k, g, n, 'écart', (o - c).round(3), 'axe', ax.round(2), 'r', r)
    for k, d in J.items(): # levier de vitesses (boule) et frein à main des voitures
        if 'volant' not in d or not os.path.exists(os.path.join(D, 'k_%s.vmsh' % k)) or abs(d['siege'][0]) < .2: continue
        vo = d['volant']['p']; M = [(t.reshape(-1, 3), MAT[m]) for t, m in morceaux('k_' + k)]; e = {}
        for P, m in M:
            a, b = P.min(0), P.max(0); T = b - a; c = (a + b) / 2
            if abs(c[0]) < .02 and .040 < T[0] < .044 and .044 < T[1] < .050 and .040 < T[2] < .044: e['lev'] = [*c, .021]
            if m == 'LEATHER' and -.08 < c[0] < -.02 and T[0] < .035 and .07 < T[2] < .30 and c[2] > vo[2]: i = P[:, 2] < a[2] + T[2] * .35; q = P[i].mean(0); r = P[P[:, 2] > b[2] - T[2] * .35].mean(0); u = (q - r) / np.linalg.norm(q - r); e['frein'] = [*(q - u * .012), *u, .012]
        if e: O.setdefault(k, {}).update({x: [round(float(z), 4) for z in y] for x, y in e.items()}); print(k, O[k])
        else: print(k, 'ni levier ni frein')
    for n in sorted({d['volant']['m'] for d in J.values() if 'volant' in d}): # forme de la jante : 72 rayons, du bord droit vers le haut
        b = next(d['volant']['b'] for d in J.values() if d.get('volant', {}).get('m') == n); P = np.concatenate([v[f].reshape(-1, 3) for v, m, f in lire(n) if len(f)]); a = np.arctan2(P[:, 1], P[:, 0]); r = np.hypot(P[:, 0], P[:, 1]); R = []
        for i in range(72): q = abs((a - i * np.pi / 36 + np.pi) % (2 * np.pi) - np.pi) < .06; R.append(r[q].max() - b if q.any() else np.nan)
        R = np.array(R); ok = ~np.isnan(R); R = np.interp(np.arange(72), np.arange(72)[ok], R[ok], period=72); O[n] = dict(r=[round(float(x), 4) for x in R]); print(n, 'jante de', R.min().round(3), 'à', R.max().round(3))
    # l'Écume vue de dehors : son volant n'est pas celui de l'habitacle détaillé
    c0 = np.array([.165, 1.03, -.01]); O['ecume_ext'] = {}
    for s, g in ((1, 'D'), (-1, 'G')):
        c = c0 * (s, 1, 1); L = [(np.linalg.norm(q[0] - c), q) for t, m in morceaux('v_ecume') if MAT[m] == 'LEATHER' and np.ptp(t.reshape(-1, 3), axis=0).max() < .5 and np.linalg.norm(t.reshape(-1, 3) - c, axis=1).min() < .1 for q in [cylindre(t, c)] if q]; _, (o, ax, r, e) = min(L, key=lambda x: x[0]); ax = ax * np.sign(ax[1]); O['ecume_ext'][g] = [round(float(x), 4) for x in (*o, *ax, r)]; print('ecume_ext', g, O['ecume_ext'][g])
    json.dump(O, open(os.path.join(D, 'prises.json'), 'w'), separators=(',', ':'))
