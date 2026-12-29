# Tout ce qui se dresse sur une chaussée, de 0,3 à 4,5 m de haut (mur, pilier, rocher, décor) : PYTHONIOENCODING=utf8 python -W ignore tools/world/verif_gabarit.py [route…]
# Se partage en quatre programmes (N=1 : un seul). Sans nom de route : toutes.
import os, subprocess, sys; sys.path.insert(0, 'tools/world')
if 'PART' not in os.environ and int(os.environ.get('N', 4)) > 1:
    n = int(os.environ.get('N', 4)); L = [subprocess.Popen([sys.executable, '-W', 'ignore', __file__, *sys.argv[1:]], env={**os.environ, 'PART': '%d/%d' % (i, n)}, stdout=subprocess.PIPE, text=True, encoding='utf8') for i in range(n)]; T = ''.join(p.communicate()[0] for p in L).splitlines(); t = 0
    for l in T:
        if l.startswith('gabarit :'): t += int(l.split(':')[1])
        else: print(l)
    print('gabarit :', t); sys.exit()
import numpy as np
from verif_pose import charger, STY, NOMS
from verif_carte import R, trace, sol
P, I, M, Q = charger(); I = I[np.linalg.norm(np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]), axis=1) > 1e-6]; plat = np.isin(M[I[:, 0]], [STY.index(k) for k in ('ASPHALT', 'PAINT', 'YELLOW', 'GRAVEL', 'PAVING')]) & np.isin(Q[I[:, 0]], [NOMS.index(k) for k in ('infra', 'voies')]); I = I[~plat]; T = P[I].astype(np.float32); lo, hi = T.min(1), T.max(1); n = 0
PA, PN = [int(v) for v in os.environ.get('PART', '0/1').split('/')]; R = [r for r in R if not sys.argv[1:] or r['id'] in sys.argv[1:]]; R.sort(key=lambda r: -len(r['p']))
for r in R[PA::PN]:
    S, c, D, k = trace(r); hw = r['w'] / 2 - (1.1 if r.get('dc') else .4); ob = {} # autoroute : les câbles des haubans s'accrochent au bord de la bande d'arrêt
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
                b = (np.abs(lat) < hw) & ((np.abs(lat) > 1.1) | (not r.get('dc'))) & (np.abs(av) < 1.2) & (h > .3) & (h < 4.5) & (k[a:a + 25][i] != 'tunnel') & ~((r['id'] in ('pont', 'nord')) & (S[a:a + 25][i] < 8) & (np.abs(lat) > 5.5)) # murette de la place du garage : l'entrée fait 11 m
                for x, tt, ll, hh, s in zip(X[b], t[b], lat[b], h[b], S[a:a + 25][i[b]]): w = ob.setdefault((round(float(s) / 12), NOMS[Q[I[tt, 0]]][:6] + ' ' + STY[M[I[tt, 0]]]), [0, 9e9, -9e9, x, ll]); w[0] += 1; w[1] = min(w[1], hh); w[2] = max(w[2], hh); w[4] = min(w[4], ll, key=abs)
    for (s, quoi), w in sorted(ob.items()): n += 1; print('%-13s s%-5d %-22s de %.1f à %.1f m de haut, à %+.1f m de l axe' % (r['id'], s * 12, quoi, w[1], w[2], w[4]), w[3].round(1).tolist())
print('gabarit :', n)
