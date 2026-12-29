# Masque du sol (road.png, canal vert) : une piste reste en terre à côté d'une route goudronnée, sinon le terrain peint une flaque de goudron entre les deux. Appelé par v3/assembler.py ; seul : python tools/world/masque_pistes.py
import json, os
import numpy as np
from PIL import Image
W = 'game/assets/world/'; N = 2048
def grille(L): # distance au bord de la route la plus proche, seulement près des routes
    b = np.full((N, N), 99., np.float32)
    for r in L:
        P = np.array([[float(v) for v in p[:3]] for p in r['p']])
        for a, c in zip(P[:-1], P[1:]):
            i0, i1 = [int(np.clip((v + 4096) / 4, 0, N - 1)) for v in (min(a[0], c[0]) - 24, max(a[0], c[0]) + 28)]; j0, j1 = [int(np.clip((v + 4096) / 4, 0, N - 1)) for v in (min(a[2], c[2]) - 24, max(a[2], c[2]) + 28)]
            x, z = np.meshgrid(np.arange(i0, i1 + 1) * 4. - 4096, np.arange(j0, j1 + 1) * 4. - 4096); d = c - a; t = np.clip(((x - a[0]) * d[0] + (z - a[2]) * d[2]) / (d[0] ** 2 + d[2] ** 2 or 1), 0, 1); q = b[j0:j1 + 1, i0:i1 + 1]; np.minimum(q, np.hypot(x - a[0] - d[0] * t, z - a[2] - d[2] * t) - r['w'] / 2, out=q)
    return b
def corriger():
    R = json.load(open(W + 'roads.json', encoding='utf8')); T, D = grille([r for r in R if r['t'] == 'dirt']), grille([r for r in R if r['t'] != 'dirt']); im = np.array(Image.open(W + 'road.png')); m = (T < 14) & (T < D + 6); n = int((im[m, 1] < 255).sum()); im[m, 1] = 255; im[(D < T - 6) & (D < 16), 1] = 0
    A = np.minimum(T, D); d = im[..., 0] / 255. * 24 - 8; g = (d < 2) & (A > d + 6); k = int(g.sum()) # trace d'une route qui n'existe plus : le sol naturel revient
    if k:
        for _ in range(6): g |= np.roll(g, 1, 0) | np.roll(g, -1, 0) | np.roll(g, 1, 1) | np.roll(g, -1, 1)
        g &= A > d + 1.5; im[g, 0] = np.round((np.minimum(A[g], 16) + 8) / 24 * 255).astype(np.uint8); print('routes disparues effacées : %d cases' % k)
    Image.fromarray(im).save(W + 'road.png'); print('masque : %d points de piste rendus à la terre' % n)
if __name__ == '__main__': os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); corriger()
