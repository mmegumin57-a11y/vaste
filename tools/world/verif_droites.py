"""Cherche les marches de terrain parfaitement droites (bord d'un rectangle de calcul), que la nature ne fait jamais.
Usage : python tools/world/verif_droites.py [longueur minimale en m] ; sortie : endroit, longueur, hauteur."""
import json, sys, numpy as np
M = 6144; L = int(float(sys.argv[1]) if len(sys.argv) > 1 else 84) // 2
H = np.fromfile('game/assets/world/height_hi.bin', np.uint16).reshape(M, M) / 65535 * 1600 - 310; R = []
for ax, nom in ((0, 'est-ouest'), (1, 'nord-sud')):
    A = H if ax == 0 else H.T; d = np.diff(A, axis=0); s = np.abs(d); vois = np.maximum(np.pad(s, ((2, 0), (0, 0)))[:-2], np.pad(s, ((0, 2), (0, 0)))[2:]) # marche nette : bien plus raide que deux cases plus loin
    m = (s > 3) & (s > 2.2 * vois + 1)
    for j in np.nonzero(m.sum(1) >= L)[0]:
        q = np.nonzero(m[j])[0]; c = np.split(q, np.nonzero(np.diff(q) > 3)[0] + 1)
        for k in c:
            if len(k) >= L: a, b, y = int(k[0]) * 2 - 6144, int(k[-1]) * 2 - 6144, int(j) * 2 - 6144; R.append((b - a, nom, (a, y) if ax == 0 else (y, a), (b, y) if ax == 0 else (y, b), round(float(s[j, k].mean()), 1), round(float(A[j, k].mean()))))
for r in sorted(R, reverse=True)[:40]: print('%4d m %s de %s à %s, marche %.1f m, altitude %d' % r)
print(len(R), 'marches droites'); sys.exit(len(R) > 0)
