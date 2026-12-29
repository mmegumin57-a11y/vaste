"""Cherche ce qui dépasse sur le parcours des 21 courses, en mer comme sur terre (une épave en travers de la Régate, par exemple). Le parcours aérien est contrôlé en altitude.
python -W ignore tools/world/verif_courses.py [course…] ; une ligne « OBSTACLE » par endroit, « parcours libres » si tout va bien."""
import json, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); sys.path.insert(0, 'tools/world')
from verif_pose import charger, STY, NOMS
from verif_carte import sol
PLAT = [STY.index(k) for k in ('ASPHALT', 'PAINT', 'YELLOW', 'GRAVEL', 'PAVING', 'WOOD', 'GRASS') if k in STY]; CASE = 8.
def couloir(mer): return 5. if mer else 3. # demi-largeur contrôlée autour de la trajectoire
if __name__ == '__main__':
    J = json.load(open('game/assets/world/courses.json', encoding='utf8')); P, I, M, Q = charger(); T = P[I]; lo, hi = T.min(1), T.max(1); st = M[I[:, 0]]; nb = 0
    k = ~np.isin(st, PLAT) & (hi[:, 1] - lo[:, 1] > .25) & ((hi - lo).max(1) < 400); lo, hi, st, pq = lo[k], hi[k], st[k], Q[I[k, 0]]
    ordre = np.argsort(lo[:, 0]); lo, hi, st, pq = lo[ordre], hi[ordre], st[ordre], pq[ordre]; T = T[k][ordre]; large = float((hi[:, 0] - lo[:, 0]).max())
    for n, c in J.items():
        if sys.argv[1:] and n not in sys.argv[1:]: continue
        p = np.array(c['p']).reshape(-1, 3) / 100; w = np.array(c['w']) / 20; mer = c.get('gen') == 'mer' or n == 'regate'; vus = {}
        for i in range(0, len(p), 2):
            q = p[i]; r = min(couloir(mer), max(1., float(w[min(i, len(w) - 1)]) - .6)); a, b = np.searchsorted(lo[:, 0], [q[0] - r - large, q[0] + r]); s = slice(a, b)
            m = np.nonzero((hi[s, 0] > q[0] - r) & (lo[s, 2] < q[2] + r) & (hi[s, 2] > q[2] - r) & (lo[s, 1] < q[1] + 2.) & (hi[s, 1] > q[1] + (.1 if mer else .45)))[0] + a
            if not len(m): continue
            e = np.linspace(0, 1, 7); u, v = np.meshgrid(e, e); g = u + v <= 1.001; u, v = u[g], v[g]; X = T[m, 0][:, None] * (1 - u - v)[:, None] + T[m, 1][:, None] * u[:, None] + T[m, 2][:, None] * v[:, None] # points pris sur chaque triangle
            ok = (np.hypot(X[..., 0] - q[0], X[..., 2] - q[2]) < r) & (X[..., 1] > q[1] + (.1 if mer else .45)) & (X[..., 1] < q[1] + 2.)
            for t in m[ok.any(1)]: vus.setdefault((i // 12, NOMS[pq[t]], STY[st[t]]), (i, q.round().tolist()))
        for (_, f, s), (i, q) in vus.items(): nb += 1; print('OBSTACLE', n, 'point', i, 'sur', len(p), f, s, q)
    print('parcours libres' if not nb else '%d obstacles' % nb)
