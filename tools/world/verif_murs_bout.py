"""Cherche les routes qui butent sur un mur : devant chaque bout de route, le sol solide monte-t-il d'un coup ? python tools/world/verif_murs_bout.py"""
import json, struct, glob, math, numpy as np
R = json.load(open('game/assets/world/roads.json', encoding='utf8')); E = []
for r in R:
    P = [p[:3] for p in r['p']]
    if r.get('loop') or math.dist(P[0], P[-1]) < 5: continue
    for a, b in ((P[0], P[min(3, len(P) - 1)]), (P[-1], P[max(-4, -len(P))])):
        d = math.hypot(a[0] - b[0], a[2] - b[2]) or 1; E.append((r['id'], a, ((a[0] - b[0]) / d, (a[2] - b[2]) / d)))
Q = np.array([[a[0] + d[0] * k, a[2] + d[1] * k] for _, a, d in E for k in range(1, 9)]); haut = np.array([a[1] for _, a, _ in E for k in range(1, 9)]); best = np.full(len(Q), -999.); mur = np.zeros(len(Q), bool); cel = {}
for i, q in enumerate(Q): cel.setdefault((int(q[0] // 128), int(q[1] // 128)), []).append(i)
S = [[] for _ in Q]
for f in glob.glob('game/assets/world/*.vpak'):
    b = open(f, 'rb').read()
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i != 3 or not nv: continue
        T = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3, 3).astype(float); lo, hi = T.min(1), T.max(1); m0 = lo.min(0); m1 = hi.max(0)
        for key, I in cel.items():
            if m1[0] < key[0] * 128 or m0[0] > key[0] * 128 + 128 or m1[2] < key[1] * 128 or m0[2] > key[1] * 128 + 128: continue
            for j in I:
                x, z = Q[j]; g = (lo[:, 0] <= x) & (hi[:, 0] >= x) & (lo[:, 2] <= z) & (hi[:, 2] >= z)
                if not g.any(): continue
                A, B, C = T[g, 0], T[g, 1], T[g, 2]; D = (B[:, 2] - C[:, 2]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 2] - C[:, 2]); ok = abs(D) > 1e-6; A, B, C, D = A[ok], B[ok], C[ok], D[ok]
                u = ((B[:, 2] - C[:, 2]) * (x - C[:, 0]) + (C[:, 0] - B[:, 0]) * (z - C[:, 2])) / D; v = ((C[:, 2] - A[:, 2]) * (x - C[:, 0]) + (A[:, 0] - C[:, 0]) * (z - C[:, 2])) / D; m = (u >= 0) & (v >= 0) & (u + v <= 1); S[j] += (u * A[:, 1] + v * B[:, 1] + (1 - u - v) * C[:, 1])[m].tolist()
n = 0
for e, (i, a, d) in enumerate(E): # de mètre en mètre, la marche la plus haute entre 0,5 et 12 m
    y = a[1]; pire = 0
    for k in range(8):
        H = [h for h in S[e * 8 + k] if h > y - 1.5]
        if not H: continue
        bas = [h for h in H if h < y + .5]
        if bas: y = max(bas); continue
        h = min(H) - y
        if h < 12: pire = h; break # au-dessus de 12 m ou rien de solide au niveau de la route : un toit, un pont
    if pire: n += 1; print('MUR %-14s %5.1f m à %d m du bout (%.0f, %.0f, %.0f)' % (i, pire, k + 1, *a))
print('murs au bout des routes :', n, 'sur', len(E))
