# Cherche ce qui flotte : morceaux qui ne touchent ni le sol ni un autre ouvrage, et bas de murs ou de plateformes ouverts au-dessus du sol. Lancer : PYTHONIOENCODING=utf8 python tools/world/verif_pose.py [paquet…]
# Détail complet dans build/audit/pose.json.
import sys, os; sys.path.insert(0, 'tools/world'); from paquets import NEUFS
import json, os, struct, sys
import numpy as np
from verif_carte import W, sol, eau
NOMS = ['infra', 'voies', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'v3o', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS]; STY = 'ASPHALT PAINT YELLOW GRAVEL CONCRETE METAL STONE FACADE GLASS SHOP ROOF LAMP NEON PAVING SANDSTONE BASALT WOOD PAINTED TILES BRICK MARBLE GOLD SNOWROCK GRASS WATER BONE LIMESTONE TUNNELLAMP SIGN FEU MIRROR PANEL GOTHIC LAVA THATCH TISSU'.split()
def charger(): # sommets, triangles, matière, paquet
    P, I, M, Q = [], [], [], []; n = 0
    for q, f in enumerate(NOMS):
        b = open(W + f + '.vpak', 'rb').read()
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
            if i == 3: continue
            P.append(np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3)); M.append(np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]); I.append(np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).astype(np.int64) + n); Q.append(np.full(nv, q, np.uint8)); n += nv
    return np.concatenate(P).astype(np.float64), np.concatenate(I), np.concatenate(M), np.concatenate(Q)
def racines(n, A, B): # composantes connexes
    L = np.arange(n)
    while True:
        a, b = L[A], L[B]; m = a != b
        if not m.any(): return L
        lo, hi = np.minimum(a, b)[m], np.maximum(a, b)[m]; np.minimum.at(L, hi, lo)
        while True:
            N = L[L]
            if (N == L).all(): break
            L = N
class Grille: # triangles rangés par cases de 4 m, pour lancer des rayons vers le bas
    C = 4.
    def __init__(s, P, I):
        V = P[I]; lo = np.floor((V[:, :, [0, 2]].min(1) + 6144) / s.C).astype(int); hi = np.floor((V[:, :, [0, 2]].max(1) + 6144) / s.C).astype(int); nx = hi[:, 0] - lo[:, 0] + 1; nz = hi[:, 1] - lo[:, 1] + 1; c = nx * nz; t = np.repeat(np.arange(len(I)), c); r = np.arange(c.sum()) - np.repeat(np.cumsum(c) - c, c); k = (lo[t, 1] + r // nx[t]) * 6144 + lo[t, 0] + r % nx[t]; o = np.argsort(k, kind='stable'); s.t = t[o]; s.k = k[o]; s.V = V
    def dessous(s, X, h=.05, sauf=None, groupe=False): # hauteur de la surface la plus haute sous chaque point (y + h)
        k = np.floor((X[:, 2] + 6144) / s.C).astype(int) * 6144 + np.floor((X[:, 0] + 6144) / s.C).astype(int); a = np.searchsorted(s.k, k, 'left'); n = np.searchsorted(s.k, k, 'right') - a; R = np.full(len(X), -1e9)
        for q in np.array_split(np.arange(len(X)), max(1, int(n.sum() // 4e6) + 1)):
            i = np.repeat(q, n[q]); r = np.arange(n[q].sum()) - np.repeat(np.cumsum(n[q]) - n[q], n[q]); t = s.t[a[i] + r]; A, B, C = s.V[t, 0], s.V[t, 1], s.V[t, 2]; x, z = X[i, 0], X[i, 2]; d = (B[:, 2] - C[:, 2]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 2] - C[:, 2]); ok = np.abs(d) > 1e-6; d = np.where(ok, d, 1); u = ((B[:, 2] - C[:, 2]) * (x - C[:, 0]) + (C[:, 0] - B[:, 0]) * (z - C[:, 2])) / d; v = ((C[:, 2] - A[:, 2]) * (x - C[:, 0]) + (A[:, 0] - C[:, 0]) * (z - C[:, 2])) / d; y = u * A[:, 1] + v * B[:, 1] + (1 - u - v) * C[:, 1]; ok &= (u > -.01) & (v > -.01) & (u + v < 1.01) & (y < X[i, 1] + h)
            if sauf is not None: ok &= (s.g[t] != sauf) if groupe else (t != sauf[i])
            np.maximum.at(R, i[ok], y[ok])
        return R
PLAT = [STY.index(k) for k in ('PAINT', 'YELLOW')]
def nuage(V, pas, n): # points répartis sur des triangles
    e1, e2 = V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]; L = np.maximum(np.maximum(np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1)), np.linalg.norm(e1 - e2, axis=1)); m = np.clip(np.ceil(L / pas).astype(int), 1, 60); O = []
    for mm in np.unique(m): t = m == mm; ij = np.array([(i, j) for i in range(mm + 1) for j in range(mm + 1 - i)]) / mm; O.append((V[t, 0][:, None] + e1[t][:, None] * ij[None, :, :1] + e2[t][:, None] * ij[None, :, 1:]).reshape(-1, 3))
    O = np.concatenate(O); return O if len(O) <= n else O[np.linspace(0, len(O) - 1, n).astype(int)]
def ecart(V, A, l, u): # distance d'un groupe à ce qui l'entoure (son support, son câble, son mur) ; A : les autres triangles
    lo, hi = A.min(1), A.max(1); A = A[((lo < u + 1.5) & (hi > l - 1.5)).all(1)]
    if not len(A): return 9.
    a, b = nuage(V, .3, 4000), nuage(A, .3, 400000); b = b[((b < u + 1.5) & (b > l - 1.5)).all(1)]; b = b[np.linspace(0, len(b) - 1, min(len(b), 40000)).astype(int)] if len(b) else b
    if not len(b): return 9.
    k = lambda c: ((c[..., 0] << 24) + (c[..., 1] << 12) + c[..., 2]); o = l - 3; ca, cb = np.unique(np.floor((a - o) / .25).astype(np.int64), axis=0), np.unique(k(np.floor((b - o) / .25).astype(np.int64))); D = np.stack(np.meshgrid(*[np.arange(-2, 3)] * 3), -1).reshape(-1, 3)
    if np.isin(k(ca[:, None] + D[None]), cb).any(): return .25 # à moins d'un demi-mètre environ : il est accroché
    a = a[np.linspace(0, len(a) - 1, min(len(a), 700)).astype(int)]; b = b[np.linspace(0, len(b) - 1, min(len(b), 9000)).astype(int)]; return min(float(np.sqrt(((q[:, None] - b[None]) ** 2).sum(-1).min())) for q in np.array_split(a, len(a) // 200 + 1))
def tuile(a): # une tuile de 1024 m, avec 60 m de marge
    tx, tz = a; P, I, M, Q = (np.load('build/audit/%s.npy' % k, mmap_mode='r') for k in 'PIMQ'); G = np.load('build/audit/G.npy', mmap_mode='r'); x0, z0 = tx * 1024 - 6144, tz * 1024 - 6144
    I = np.array(I[(G[:, 0] > x0 - 60) & (G[:, 0] < x0 + 1084) & (G[:, 1] > z0 - 60) & (G[:, 1] < z0 + 1084)])
    if not len(I): return [], []
    u, inv = np.unique(I, return_inverse=True); P, M, Q = np.array(P[u], float), np.array(M[u]), np.array(Q[u]); I = inv.reshape(-1, 3); r = np.round((P - [x0 - 200, -200, z0 - 200]) * 50).astype(np.int64); _, w = np.unique((r[:, 0] << 42) | (r[:, 2] << 21) | r[:, 1], return_inverse=True); J = w[I]; ok = (J[:, 0] != J[:, 1]) & (J[:, 1] != J[:, 2]) & (J[:, 0] != J[:, 2]); I, J = I[ok], J[ok]; n = int(w.max()) + 1
    c = racines(n, np.r_[J[:, 0], J[:, 1]], np.r_[J[:, 1], J[:, 2]]); uc, ct = np.unique(c[J[:, 0]], return_inverse=True); nc = len(uc); V = P[I]; e1, e2 = V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]; L = np.maximum(np.maximum(np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1)), np.linalg.norm(e1 - e2, axis=1)); m = np.clip(np.ceil(L / .5).astype(int), 1, 80); K = []
    for mm in np.unique(m): # morceaux qui passent dans la même case de 0,6 m
        t = np.nonzero(m == mm)[0]; ij = np.array([(i, j) for i in range(mm + 1) for j in range(mm + 1 - i)]) / mm
        for q in np.array_split(t, len(t) * len(ij) // 2000000 + 1):
            X = V[q, 0][:, None] + e1[q][:, None] * ij[None, :, :1] + e2[q][:, None] * ij[None, :, 1:]
            for d in (0, 1): k = np.floor((X + d * .3 - [x0 - 200, -200, z0 - 200]) / .6).astype(np.int64); K.append(np.unique((((k[..., 0] << 11 | k[..., 2]) << 12 | k[..., 1]) << 1 | d) << 24 | ct[q][:, None]))
    K = np.unique(np.concatenate(K)); a, b = K[:-1], K[1:]; s = (a >> 24) == (b >> 24); R = racines(nc, (a[s] & 0xffffff).astype(int), (b[s] & 0xffffff).astype(int))
    lo = np.full((nc, 3), 1e9); hi = -lo; np.minimum.at(lo, ct, V.min(1)); np.maximum.at(hi, ct, V.max(1)); mat = np.zeros((nc, len(STY)), int); np.add.at(mat, (ct, M[I[:, 0]]), 1); pq = np.zeros(nc, int); pq[ct] = Q[I[:, 0]]
    Gr = Grille(P, I); Gr.g = R[ct]; X = V.reshape(-1, 3); gx = np.repeat(R[ct], 3); bas = np.maximum(sol(X[:, 0], X[:, 2]), eau(X[:, 0], X[:, 2]) - .3); h = X[:, 1] - bas; mn = np.full(nc, 1e9); np.minimum.at(mn, gx, h); VO, OU = [], []; dans = lambda p: x0 <= p[0] < x0 + 1024 and z0 <= p[2] < z0 + 1024
    for g in np.nonzero((mn > .12) & (mn < 1e8))[0]: # groupe sans contact avec le sol : est-il posé sur une surface ?
        q = np.nonzero(R == g)[0]; l, u_ = lo[q].min(0), hi[q].max(0); ta = u_ - l
        if not dans((l + u_) / 2) or max(ta) < .5: continue
        x = X[gx == g]; x = x[np.argsort(x[:, 1])[:400]]; d = (x[:, 1] - Gr.dessous(x, .12, g, True)).min(); d = min(d, float(mn[g]))
        if d > .1: VO.append(dict(paquet=NOMS[pq[q[0]]], vide=round(float(d), 2), ecart=round(ecart(V[R[ct] == g], V[R[ct] != g], l, u_), 2) if d > .25 and max(ta) > 1.2 else 0., sol=round(float(mn[g]), 2), en=[round(float(v), 1) for v in (l + u_) / 2], taille=[round(float(v), 1) for v in ta], n=len(q), mat=STY[mat[q].sum(0).argmax()]))
    E = np.concatenate([J[:, [0, 1]], J[:, [1, 2]], J[:, [2, 0]]]); T3 = np.tile(np.arange(len(I)), 3); I3 = np.concatenate([I[:, [0, 1, 2]], I[:, [1, 2, 0]], I[:, [2, 0, 1]]]); k = np.minimum(E[:, 0], E[:, 1]).astype(np.int64) * n + np.maximum(E[:, 0], E[:, 1]); _, iv, cn = np.unique(k, return_inverse=True, return_counts=True); m = cn[iv] == 1; e, tt = I3[m], T3[m]; A, B, C = P[e[:, 0]], P[e[:, 1]], P[e[:, 2]]; X = (A + B) / 2; l = np.hypot(A[:, 0] - B[:, 0], A[:, 2] - B[:, 2]); plat = (np.abs(C[:, 1] - X[:, 1]) < .06 * np.linalg.norm(C - X, axis=1)); mur = C[:, 1] > np.maximum(A[:, 1], B[:, 1]) + .5
    hs = X[:, 1] - np.maximum(sol(X[:, 0], X[:, 2]), eau(X[:, 0], X[:, 2]) - 1.5); m = (plat | mur) & (l > .6) & (np.abs(A[:, 1] - B[:, 1]) < l * .5) & (hs > .15) & (hs < 40) & ~np.isin(M[e[:, 0]], PLAT); X, tt, l, e, hs, plat = X[m], tt[m], l[m], e[m], hs[m], plat[m]
    if len(X):
        d = np.minimum(X[:, 1] - Gr.dessous(X, .10, tt), hs); m = (d > .15) & (X[:, 0] >= x0) & (X[:, 0] < x0 + 1024) & (X[:, 2] >= z0) & (X[:, 2] < z0 + 1024); X, tt, l, e, d, plat = X[m], tt[m], l[m], e[m], d[m], plat[m]; gg = {}
        for i in range(len(X)): gg.setdefault((int(ct[tt[i]]), bool(plat[i])), []).append(i)
        for (g, p), q in gg.items(): q = np.array(q); j = q[(l[q] * np.minimum(d[q], 3)).argmax()]; OU.append(dict(paquet=NOMS[Q[e[j, 0]]], sorte='dalle' if p else 'mur', vide=round(float(d[j]), 2), long=round(float(l[q].sum()), 1), en=[round(float(v), 1) for v in X[j]], taille=[round(float(v), 1) for v in hi[g] - lo[g]], mat=STY[M[e[j, 0]]]))
    return VO, OU
if __name__ == '__main__':
    from multiprocessing import Pool
    os.makedirs('build/audit', exist_ok=True); P, I, M, Q = charger(); G = P[I][:, :, [0, 2]].mean(1); [np.save('build/audit/%s.npy' % k, v) for k, v in (('P', P), ('I', I), ('M', M), ('Q', Q), ('G', G))]; print('triangles', len(I))
    with Pool(min(10, os.cpu_count() or 4)) as p: res = p.map(tuile, [(x, z) for x in range(8) for z in range(8)], chunksize=1)
    VO = sum((r[0] for r in res), []); OU = sum((r[1] for r in res), []); json.dump(dict(flotte=VO, ouvert=OU), open('build/audit/pose.json', 'w', encoding='utf8'), ensure_ascii=False); n = int(os.environ.get('N', 60))
    VO.sort(key=lambda v: -max(v['taille'])); print('== flotte sans rien toucher :', len(VO)); [print('  ', *v.values()) for v in VO[:n]]
    for k in ('dalle', 'mur'): L = sorted((v for v in OU if v['sorte'] == k), key=lambda v: -v['long'] * min(v['vide'], 2)); print('== bord ouvert,', k, ':', len(L)); [print('  ', *v.values()) for v in L[:n]]
