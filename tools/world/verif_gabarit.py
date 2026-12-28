# Tout ce qui se dresse sur une chaussée, de 0,3 à 4,5 m de haut (mur, pilier, rocher, décor) : PYTHONIOENCODING=utf8 python -W ignore tools/world/verif_gabarit.py
import sys; sys.path.insert(0, 'tools/world')
import numpy as np
from verif_pose import charger, STY, NOMS
from verif_carte import R, trace, sol
P, I, M, Q = charger(); I = I[np.linalg.norm(np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]), axis=1) > 1e-6]; T = P[I].astype(np.float32); lo, hi = T.min(1), T.max(1); n = 0
for r in R:
    S, c, D, k = trace(r); hw = r['w'] / 2 - .4; ob = {}
    g = (hi[:, 0] > c[:, 0].min() - 9) & (lo[:, 0] < c[:, 0].max() + 9) & (hi[:, 2] > c[:, 2].min() - 9) & (lo[:, 2] < c[:, 2].max() + 9); J = np.nonzero(g)[0]
    for a in range(0, len(c), 24): # tronçons d'une vingtaine de mètres
        q = c[a:a + 25]; d = D[a:a + 25]; L = J[(hi[J, 0] > q[:, 0].min() - 8) & (lo[J, 0] < q[:, 0].max() + 8) & (hi[J, 2] > q[:, 2].min() - 8) & (lo[J, 2] < q[:, 2].max() + 8) & (hi[J, 1] > q[:, 1].min() + .3) & (lo[J, 1] < q[:, 1].max() + 4.5)]
        if not len(L): continue
        V = T[L]; u = np.linspace(0, 1, 9); U, W = [x.ravel() for x in np.meshgrid(u, u)]; m = U + W <= 1.001; U, W = U[m], W[m]
        grand = np.linalg.norm(V.max(1) - V.min(1), axis=1) # grands triangles : découpés plus finement
        for part, sub in ((grand < 6, 1), (grand >= 6, 5)):
            if not part.any(): continue
            uu = np.linspace(0, 1, 8 * sub + 1); A, B = [x.ravel() for x in np.meshgrid(uu, uu)]; mm = A + B <= 1.001; A, B = A[mm], B[mm]
            for z in range(0, part.sum(), 400):
                v = V[part][z:z + 400]; X = (v[:, None, 0] + (v[:, None, 1] - v[:, None, 0]) * A[None, :, None] + (v[:, None, 2] - v[:, None, 0]) * B[None, :, None]).reshape(-1, 3); t = np.repeat(L[part][z:z + 400], len(A))
                e = X[:, None, [0, 2]] - q[None, :, [0, 2]]; i = (e ** 2).sum(2).argmin(1); e = e[np.arange(len(X)), i]; lat = e[:, 0] * -d[i, 1] + e[:, 1] * d[i, 0]; av = e[:, 0] * d[i, 0] + e[:, 1] * d[i, 1]; h = X[:, 1] - q[i, 1]
                b = (np.abs(lat) < hw) & (np.abs(av) < 1.2) & (h > .3) & (h < 4.5) & (k[a:a + 25][i] != 'tunnel')
                for x, tt, ll, hh, s in zip(X[b], t[b], lat[b], h[b], S[a:a + 25][i[b]]): w = ob.setdefault((round(float(s) / 12), NOMS[Q[I[tt, 0]]][:6] + ' ' + STY[M[I[tt, 0]]]), [0, 9e9, -9e9, x, ll]); w[0] += 1; w[1] = min(w[1], hh); w[2] = max(w[2], hh); w[4] = min(w[4], ll, key=abs)
    for (s, quoi), w in sorted(ob.items()): n += 1; print('%-13s s%-5d %-22s de %.1f à %.1f m de haut, à %+.1f m de l axe' % (r['id'], s * 12, quoi, w[1], w[2], w[4]), w[3].round(1).tolist())
print('gabarit :', n)
