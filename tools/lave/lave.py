"""Relève la lave de la carte (lac du cratère, coulées, bouches) : python tools/lave/lave.py, après un changement de monuments.vpak.
Écrit game/assets/decor/lave.json, lu par lave.gd : c = coulées [[x, y, z, demi-largeur], ...], d = disques [x, y, z, rayon]. Ne change rien à la carte."""
import json, struct, sys
import numpy as np
sys.path.insert(0, 'tools/world')
from verif_pose import STY
b = open('game/assets/world/monuments.vpak', 'rb').read(); T, U = [], []
for k in range(struct.unpack_from('<I', b, 4)[0]):
    i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
    if i != 0 or not ni: continue # 0 : dehors, visible de loin ; les braseros sont ailleurs
    p = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); uv = np.frombuffer(b, '<f4', nv * 2, off + nv * 24).reshape(-1, 2); s = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]; t = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3); t = t[s[t[:, 0]] == STY.index('LAVA')]
    T.append(p[t]); U.append(uv[t])
T = np.concatenate(T).astype(float); U = np.concatenate(U).astype(float); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); plat = np.ptp(T[..., 1], axis=1) < 1e-3
# disques : triangles plats qui partagent un centre
D = []; R = np.ones(len(T), bool)
S, inv, nb = np.unique(T.reshape(-1, 3).round(2), axis=0, return_inverse=True, return_counts=True); inv = inv.reshape(-1, 3)
for j in np.argsort(-nb):
    f = (inv == j).any(1) & plat & R
    if f.sum() < 10: continue
    c = S[j]; q = T[f].reshape(-1, 3); D.append([*c, float(np.linalg.norm((q - c)[:, [0, 2]], axis=1).max())]); R &= ~f
T, U = T[R], U[R]
# coulées : rangées de six points tous les 5 m ; v = distance le long, u = écart à l'axe
P = np.concatenate([T.reshape(-1, 3), U.reshape(-1, 2)], 1); P = np.unique(P.round(3), axis=0); C = []; libre = np.ones(len(P), bool); rang = {}
for v in np.unique(P[:, 4].round()): 
    Q = P[np.abs(P[:, 4] - v) < .1]
    while len(Q): # une rangée : points à moins de 30 m
        m = np.linalg.norm(Q[:, [0, 2]] - Q[0, [0, 2]], axis=1) < 30; r = Q[m]; Q = Q[~m]; w = np.abs(r[:, 3]).max(); a, c = r[r[:, 3].argmin()], r[r[:, 3].argmax()]; mi = r[np.abs(np.abs(r[:, 3]) - .2 * w) < .02 * w + .01]
        o = [*((a[[0, 2]] + c[[0, 2]]) / 2), float(mi[:, 1].mean() if len(mi) else r[:, 1].max()) , float(w)]
        for L in C:
            if abs(L[-1][4] - (v - 5)) < .1 and np.hypot(L[-1][0] - o[0], L[-1][2] - o[1]) < 9: L.append([o[0], o[2], o[1], o[3], v]); break
        else: C.append([[o[0], o[2], o[1], o[3], v]])
# lacs des Champs de Cendre et de Roc-Ardent (volcan.vpak, grands.vpak) : surfaces plates, notées en cases de 4 m [hauteur, [i, j, i, j, ...]]
Lc = {}
for nom in ('volcan', 'grands'):
    b = open('game/assets/world/%s.vpak' % nom, 'rb').read()
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i != 0 or not ni: continue
        p = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); q = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]; t = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3); V = p[t[q[t[:, 0]] == STY.index('LAVA')]].astype(float)
        for A in V[np.ptp(V[..., 1], axis=1) < .05] if len(V) else []:
            x, z = A[:, 0], A[:, 2]; ar = (x[1] - x[0]) * (z[2] - z[0]) - (x[2] - x[0]) * (z[1] - z[0])
            if abs(ar) < 4: continue # grilles et fours : trop petits pour y tomber
            for u in range(int(np.floor(x.min() / 4)), int(np.floor(x.max() / 4)) + 1):
                for v in range(int(np.floor(z.min() / 4)), int(np.floor(z.max() / 4)) + 1):
                    X, Z = u * 4 + 2, v * 4 + 2; w1 = ((x[1] - X) * (z[2] - Z) - (x[2] - X) * (z[1] - Z)) / ar; w2 = ((x[2] - X) * (z[0] - Z) - (x[0] - X) * (z[2] - Z)) / ar
                    if w1 >= -.01 and w2 >= -.01 and w1 + w2 <= 1.01: Lc.setdefault(round(float(A[0, 1]), 2), set()).add((u, v))
Lc = {h: c for h, c in Lc.items() if len(c) > 12}; print('lacs', {h: len(c) for h, c in Lc.items()})
json.dump(dict(l=[[h, [n for q in sorted(c) for n in q]] for h, c in Lc.items()], c=[[[round(float(x), 2) for x in p[:4]] for p in L] for L in C if len(L) > 3], d=[[round(float(x), 2) for x in d] for d in D]), open('game/assets/decor/lave.json', 'w'), separators=(',', ':'))
print('coulées', [(len(L), L[0][:4], L[-1][:4]) for L in C]); print('disques', D)
