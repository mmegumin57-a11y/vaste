# Cherche les tranchées étroites aux parois verticales, creusées par erreur (zone aplatie à côté d'un ancien ravin). python tools/world/verif_ravins.py [base.f32] : avec une base, ne montre que celles qui n'y étaient pas.
import json, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
def ravins(H, large=24, creux=9.): # ce qui se remplit quand on ferme le relief sur `large` mètres
    r = int(large / 8 + .5); h = H[::2, ::2]; gl = lambda a, f, n: f.reduce([np.roll(np.roll(a, i, 0), j, 1) for i, j in [(i, 0) for i in range(-n, n + 1)]]); car = lambda a, f, n: gl(gl(a, f, n).T, f, n).T; F = car(car(h, np.maximum, r), np.minimum, r); return (F - h) > creux, F - h
def dilater(m, n):
    for _ in range(n): m = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)
    return m
def groupes(m): # composantes connexes, par remplissage
    Z, X = np.nonzero(m); S = set(zip(Z.tolist(), X.tolist())); G = []
    while S:
        q = [S.pop()]; g = [q[0]]
        while q:
            z, x = q.pop()
            for c in ((z + 1, x), (z - 1, x), (z, x + 1), (z, x - 1)):
                if c in S: S.remove(c); q.append(c); g.append(c)
        G.append(np.array(g))
    return G
if __name__ == '__main__':
    H = np.fromfile('build/v4/w/hfinal1.f32', np.float32).reshape(6144, 6144); M, D = ravins(H)
    if len(sys.argv) > 1: B = np.fromfile(sys.argv[1], np.float32).reshape(6144, 6144); M &= ~dilater(ravins(B, creux=6.)[0], 2)
    M &= H[::2, ::2] > 1.; R = []
    for g in groupes(dilater(M, 1)):
        g = g[M[g[:, 0], g[:, 1]]]; a = len(g) * 16
        if a < 250: continue
        z, x = g[:, 0], g[:, 1]; R.append((a, float(D[z, x].max()), x.mean() * 4 - 6144, z.mean() * 4 - 6144, np.ptp(x) * 4 + 4, np.ptp(z) * 4 + 4))
    R.sort(reverse=True); print('ravins étroits :', len(R))
    for r in R[:40]: print('  %5d m²  creux %3.0f m  en (%5.0f, %5.0f)  étendue %d x %d m' % r)
