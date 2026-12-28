# Terre qui dépasse au-dessus d'une dalle (place, rue, piste, quai) : PYTHONIOENCODING=utf8 python tools/world/verif_terre.py
import numpy as np
from verif_pose import NOMS, STY, charger
from verif_carte import sol
from verif_surface import Couches
P, I, m, Q = charger(); T0 = I; SOLS = [STY.index(k) for k in ('ASPHALT', 'PAVING', 'GRASS', 'GRAVEL', 'STONE', 'MARBLE', 'CONCRETE', 'LIMESTONE', 'WOOD') if k in STY]; I = I[np.isin(m[I[:, 0]], SOLS) & ~((Q[I[:, 0]] == 0) & (m[I[:, 0]] == STY.index('GRAVEL')))]; V = P[I]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); A = np.linalg.norm(n, axis=1) / 2; g = (np.abs(n[:, 1]) > 1.8 * A) & (A > .5); I, V, A = I[g], V[g].astype(float), A[g]; q = np.minimum(400, np.ceil(A / 1.5)).astype(int); i = np.repeat(np.arange(len(I)), q); r = np.random.default_rng(1); u, v = r.random(len(i)), r.random(len(i)); f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]
X = V[i, 0] + (V[i, 1] - V[i, 0]) * u[:, None] + (V[i, 2] - V[i, 0]) * v[:, None]; h = sol(X[:, 0], X[:, 2]) - X[:, 1]; g = np.nonzero((h > .03) & (h < 2.))[0]; Z = X[g].copy(); Z[:, 1] += h[g]; K = Couches(P, T0); ii, _, _ = K.toutes(Z, 0., 2.5); vu = np.ones(len(g), bool); vu[ii] = False; g = g[vu]; C = {} # rien au-dessus : on la voit
for x, e, p, w in zip(X[g], h[g], Q[I[i[g], 0]], (A / q)[i[g]]): C.setdefault((NOMS[p], round(x[0] / 40), round(x[2] / 40)), []).append((e, w, x))
print('surface recouverte de terre : %d m²' % sum(w for L in C.values() for _, w, _ in L))
for k, L in sorted(C.items(), key=lambda q: -sum(w for _, w, _ in q[1]))[:25]: b = max(L, key=lambda q: q[0]); print('  %-10s %5.0f m²  +%.2f m' % (k[0], sum(w for _, w, _ in L), b[0]), b[2].round(1).tolist())
