# Terre qui traverse les murs de soutènement (pointes de roche devant la pierre) : PYTHONIOENCODING=utf8 python -W ignore tools/world/verif_murs.py [surface minimale en m2] [hi : PC, lo : téléphone]
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from verif_pose import charger
M = 6144
def relief(n='hi'): V = np.fromfile('game/assets/world/height_%s.bin' % n, np.uint16); k = int(len(V) ** .5); return V.reshape(k, k).astype(np.float64) / 65535 * 1600 - 310
def hauteur(H, x, z): # comme le jeu : deux triangles par carré de 2 m
    k = len(H); u, v = (x + 6144) * k / 12288, (z + 6144) * k / 12288; i, j = np.clip(u.astype(int), 0, k - 2), np.clip(v.astype(int), 0, k - 2); a, b = u - i, v - j; return (H[j, i] * (1 - a) + H[j, i + 1] * a) * (1 - b) + (H[j + 1, i] * (1 - a) + H[j + 1, i + 1] * a) * b
def murs(): # triangles de pierre raides et hauts des routes : points répartis sur la face, normale vers la chaussée
    P, I, Mt, Q = charger(); T = P[I[(Mt[I[:, 0]] == 6) & (Q[I[:, 0]] == 0)]].astype(float); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); a = np.linalg.norm(n, axis=1); ok = (a > .4) & (np.abs(n[:, 1]) < .75 * a) & (np.abs(n[:, 1]) > .05 * a) & (np.ptp(T[:, :, 1], axis=1) > 1.2); return T[ok], a[ok] / 2
def percees(H, T, A): # part de chaque triangle couverte par la terre
    g = np.array([(i / 6 + .06, j / 6 + .06) for i in range(6) for j in range(6 - i)]); p = T[:, None, 0] + g[None, :, :1] * (T[:, None, 1] - T[:, None, 0]) + g[None, :, 1:] * (T[:, None, 2] - T[:, None, 0]); d = hauteur(H, p[..., 0].ravel(), p[..., 2].ravel()).reshape(p.shape[:2]) - p[..., 1]; bas = p[..., 1] - T[:, :, 1].min(1)[:, None]; return p, d, (d > .25) & (bas > .8)
if __name__ == '__main__':
    s = float(sys.argv[1]) if len(sys.argv) > 1 else 1.5; H = relief(sys.argv[2] if len(sys.argv) > 2 else 'hi'); T, A = murs(); p, d, m = percees(H, T, A); S = m.mean(1) * A; c = T.mean(1); print('%d triangles de mur, %.0f m2, couverts par la terre : %.0f m2' % (len(T), A.sum(), S.sum())); R = []
    for k in np.argsort(-S):
        if S[k] < .15: break
        q = next((r for r in R if abs(r[0] - c[k, 0]) + abs(r[2] - c[k, 2]) < 26), None)
        if q: q[3] += S[k]
        else: R.append([c[k, 0], c[k, 1], c[k, 2], S[k]])
    import terre_murs as t; F = [] # fentes : terre plus basse que le pied du mur, on voit le ciel dessous
    for a, b, tb, ta in t.murs('game/assets/world/infra.vpak'):
        if np.hypot(ta[0] + tb[0] - a[0] - b[0], ta[2] + tb[2] - a[2] - b[2]) < .3 or ta[1] + tb[1] - a[1] - b[1] < .6: continue
        for f in (.1, .5, .9):
            p = a + (b - a) * f; e = p[1] - t.lire(H, p[0], p[2])
            if e > .15: F.append((e, *p.round(0)))
    F.sort(reverse=True); print('fentes sous un mur : %d' % len(F), [(round(float(e), 1), int(x), int(y), int(z)) for e, x, y, z in F[:8]])
    R = [r for r in sorted(R, key=lambda r: -r[3]) if r[3] >= s]
    for r in R[:30]: print('  [%d, %d, %d] %.1f m2' % tuple(r))
    print(len(R), 'endroits'); sys.exit(len(R) > 0)
