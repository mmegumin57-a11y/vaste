# Contrôle de la rivière : lit barré par la terre, route ou piste sous l'eau ou trop basse, bâtiment, tente, clôture ou vache posés dans l'eau.   PYTHONIOENCODING=utf8 python tools/world/verif_riviere.py
# Une ligne « RIVIERE … » par défaut, lue par bilan.py.
import json, os, sys
import numpy as np
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), os.path.join(os.path.dirname(os.path.abspath(__file__)), 'v3')]
from verif_carte import R, sol, suites, trace
from verif_pose import NOMS, STY, charger
from riviere import FIN, RV, bord
n = 0
def dire(quoi, x, y, z, detail=''): global n; n += 1; print('RIVIERE %s | %.0f, %.0f, %.0f | %s' % (quoi, x, y, z, detail))
P = RV[:FIN + 1]; T = np.gradient(P[:, [0, 2]], axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; h = np.stack([sol(P[:, 0] - T[:, 1] * u * P[:, 3], P[:, 2] + T[:, 0] * u * P[:, 3]) for u in (-.4, 0, .4)]).min(0)
for i in suites(h > P[:, 1] - .5, 2): k = i[len(i) // 2]; dire('la terre barre la rivière', *P[k, :3], '%.1f m au-dessus de l’eau' % (h - P[:, 1])[i].max())
for r in R:
    S, C, D, k = trace(r, 2.); e, y, _ = bord(C[:, 0], C[:, 2], 12.); m = (e < r['w'] / 2) & (k != 'tunnel'); b = C[:, 1] - y
    for i in suites(m & (b < 1.2), 4): j = i[b[i].argmin()]; dire('route dans la rivière', *C[j], '%s, %.1f m par rapport à l’eau, sur %d m' % (r['id'], b[j], S[i[-1]] - S[i[0]] + 2))
    for i in suites(m & (b >= 1.2) & (k == ''), 4): j = i[len(i) // 2]; dire('route sans pont sur la rivière', *C[j], r['id'])
V, I, M, Q = charger(); I = I[(I[:, 0] != I[:, 1]) & (I[:, 1] != I[:, 2])]; G = V[I].mean(1); c = np.nonzero((G[:, 0] > P[:, 0].min() - 60) & (G[:, 0] < P[:, 0].max() + 60) & (G[:, 2] > P[:, 2].min() - 60) & (G[:, 2] < P[:, 2].max() + 60))[0]
e, y, _ = bord(G[c, 0], G[c, 2], 4.); lo = V[I[c]][:, :, 1].min(1); nom = np.array(NOMS, object)[Q[I[c, 0]]]; mat = np.array(STY, object)[M[I[c, 0]]]; g = (e < -1) & (lo < y + .6) & ~((nom == 'infra') | (nom == 'voies') | (nom == 'ville')); d = {} # les piles des ponts ont le droit d'être dans l'eau
for x, z, a, q, s in zip(G[c][g][:, 0], G[c][g][:, 2], y[g], nom[g], mat[g]): d.setdefault((q, round(x / 20), round(z / 20)), []).append((x, a, z, s))
for (q, _, _), L in sorted(d.items()):
    if q == 'v3' and np.hypot(L[0][0] - 334, L[0][2] + 1564) < 40: continue # la grotte d'où sort la rivière
    if q == 'vie3' and {t[3] for t in L} == {'STONE'} and np.hypot(L[0][0] + 499, L[0][2] - 585) < 25: continue # les piles du Grand Aqueduc, comme celles des ponts
    dire('objet dans la rivière', *np.mean([t[:3] for t in L], 0), '%s : %s, %d triangles' % (q, ' '.join(sorted({t[3].lower() for t in L})), len(L)))
print('rivière : %d défauts' % n)
