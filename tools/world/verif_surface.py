# Compare la chaussée dessinée avec tout ce qui l'entoure : surfaces superposées, marches, trous, objets posés dessus. Lancer après verif_pose.py : PYTHONIOENCODING=utf8 python tools/world/verif_surface.py [route…]
import json, os, sys
import numpy as np
from verif_carte import R, trace, suites, sol, eau
from verif_pose import NOMS, STY, Grille, charger
class Couches(Grille): # toutes les surfaces à la verticale d'un point, entre y-b et y+h
    def toutes(s, X, b, h):
        k = np.floor((X[:, 2] + 6144) / s.C).astype(int) * 6144 + np.floor((X[:, 0] + 6144) / s.C).astype(int); a = np.searchsorted(s.k, k, 'left'); n = np.searchsorted(s.k, k, 'right') - a; O = []
        for q in np.array_split(np.arange(len(X)), max(1, int(n.sum() // 4e6) + 1)):
            i = np.repeat(q, n[q]); r = np.arange(n[q].sum()) - np.repeat(np.cumsum(n[q]) - n[q], n[q]); t = s.t[a[i] + r]; A, B, C = s.V[t, 0], s.V[t, 1], s.V[t, 2]; x, z = X[i, 0], X[i, 2]; d = (B[:, 2] - C[:, 2]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 2] - C[:, 2]); ok = np.abs(d) > 1e-5; d = np.where(ok, d, 1); u = ((B[:, 2] - C[:, 2]) * (x - C[:, 0]) + (C[:, 0] - B[:, 0]) * (z - C[:, 2])) / d; v = ((C[:, 2] - A[:, 2]) * (x - C[:, 0]) + (A[:, 0] - C[:, 0]) * (z - C[:, 2])) / d; y = u * A[:, 1] + v * B[:, 1] + (1 - u - v) * C[:, 1] - X[i, 1]; ok &= (u >= 0) & (v >= 0) & (u + v <= 1) & (y > -b) & (y < h); O.append(np.stack([i[ok], t[ok], y[ok]], 1))
        O = np.concatenate(O); return O[:, 0].astype(int), O[:, 1].astype(int), O[:, 2]
if __name__ == '__main__':
    P, I, M, Q = charger(); V = P[I]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12; G = V.mean(1); occ = np.zeros((257, 257), bool)
    for r in R: p = np.array([q[:3] for q in r['p']]); [np.logical_or.at(occ, (np.clip(((p[:, 2] + 6144) / 48).astype(int) + i, 0, 256), np.clip(((p[:, 0] + 6144) / 48).astype(int) + j, 0, 256)), True) for i in (-1, 0, 1) for j in (-1, 0, 1)]
    g = occ[np.clip((G[:, 2] + 6144) / 48, 0, 256).astype(int), np.clip((G[:, 0] + 6144) / 48, 0, 256).astype(int)] | (np.ptp(V[:, :, 0], axis=1) > 30) | (np.ptp(V[:, :, 2], axis=1) > 30); I, V, n = I[g], V[g], n[g]; C = Couches(P, I); mt = M[I[:, 0]]; pq = Q[I[:, 0]]; SOLS = [STY.index(k) for k in ('ASPHALT', 'PAVING', 'GRAVEL', 'STONE', 'MARBLE', 'CONCRETE', 'LIMESTONE', 'GRASS')]; hori = np.abs(n[:, 1]) > .8; PEINT = np.isin(mt, [STY.index('PAINT'), STY.index('YELLOW')]); B = []
    for r in R:
        if len(sys.argv) > 1 and r['id'] not in sys.argv[1:]: continue
        S, c, D, k = trace(r); hw = r['w'] / 2 - .35; U = np.linspace(-hw, hw, 7); X = np.stack([c[:, :1] - D[:, 1:] * U, np.repeat(c[:, 1:2], 7, 1), c[:, 2:] + D[:, :1] * U], -1).reshape(-1, 3); i, t, y = C.toutes(X, 1.6, 2.4); m = ~PEINT[t]; i, t, y = i[m], t[m], y[m]; N = len(X)
        haut = np.full(N, -9.); np.maximum.at(haut, i, y); sl = np.isin(mt[t], SOLS) & hori[t]; route = np.full(N, -9.); q = sl & (np.abs(y) < 1.2); np.maximum.at(route, i[q], y[q]); bas = np.full(N, 9.); np.minimum.at(bas, i[q & (mt[t] != STY.index('CONCRETE'))], y[q & (mt[t] != STY.index('CONCRETE'))])
        F = lambda a: a.reshape(-1, 7); add = lambda quoi, ii, v, w, **o: B.append(dict(quoi=quoi, route=r['id'], s=[int(S[ii[0]]), int(S[ii[-1]])], v=round(float(v), 2), n=int(w), en=[round(float(a), 1) for a in c[ii[len(ii) // 2]]], **o))
        e = np.where((route > -5) & (bas < 5), route - bas, 0); 
        for ii in suites(F(e > .07).any(1), 4): add('deux surfaces', ii, F(e)[ii].max(), F(e > .07)[ii].sum())
        ob = F(haut) > np.maximum(F(route), 0) + .12
        for ii in suites(ob.sum(1) > 0, 4):
            j = np.nonzero(np.isin(i // 7, ii) & (y > .12))[0]; j = j[y[j] >= haut[i[j]] - .01]; add('objet dessus', ii, F(haut)[ii].max(), ob[ii].sum(), quoi_=NOMS[int(np.bincount(pq[t[j]]).argmax())] + ' ' + STY[int(np.bincount(mt[t[j]]).argmax())] if len(j) else '')
        sy = X[:, 1] - np.maximum(sol(X[:, 0], X[:, 2]), -99)
        for ii in suites((F((route < -.25) & (sy > .30)).sum(1) > 0) & (r['t'] != 'dirt') & (k != 'tunnel'), 4): add('trou', ii, F(sy)[ii].max(), len(ii))
        lat = F(np.where(route > -5, route, np.nan)); 
        for ii in suites(np.nan_to_num(np.nanmax(np.abs(np.diff(lat, axis=0)), axis=1) > .10), 3): add('marche en long', ii, np.nanmax(np.abs(np.diff(lat, axis=0))[ii]), len(ii))
    json.dump(B, open('build/audit/surface.json', 'w', encoding='utf8'), ensure_ascii=False)
    for q in ('deux surfaces', 'marche en long', 'trou', 'objet dessus'):
        L = sorted((b for b in B if b['quoi'] == q), key=lambda b: -b['v'] * b['n']); print(f'== {q} : {len(L)}'); [print('  %-13s %5d-%-5d %6.2f n%-4d %s %s' % (b['route'], *b['s'], b['v'], b['n'], b['en'], b.get('quoi_', ''))) for b in L[:int(os.environ.get('N', 40))]]
