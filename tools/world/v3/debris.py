# Les anciennes maisons de village sont ôtées par une carte (bourgs.json). Une maison à cheval sur le bord de cette carte était coupée : sa cheminée ou un pan de toit restait en l'air.
# entieres(b, BO, garde, H) : renvoie ({morceau: triangles à ôter en plus}, {morceau: triangles à remettre}) : chaque maison touchée part en entier, sauf les tours d'un lieu conservé, à peine mordues par la carte, qui restent en entier. b : paquet monuments ; BO : carte (pas de 2 m) ; garde : lieux conservés.
import struct
import numpy as np
def entieres(b, BO, garde, H, loin=5, voir=False): # H : relief (pas de 2 m)
    M = BO.shape[0]; F = BO.reshape(M // 4, 4, M // 4, 4).any((1, 3))
    for _ in range(loin): F = F | np.roll(F, 1, 0) | np.roll(F, -1, 0) | np.roll(F, 1, 1) | np.roll(F, -1, 1) # 8 m par tour
    V, K = [], []
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i == 3 or not ni: continue
        p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); T = np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3); c = p[T].mean(1); q = F[((c[:, 2] + 6144) / 8).astype(int).clip(0, M // 4 - 1), ((c[:, 0] + 6144) / 8).astype(int).clip(0, M // 4 - 1)]; j = np.nonzero(q)[0]
        if len(j): V.append(p[T[j]]); K.append(np.stack([np.full(len(j), k), j], 1))
    V, K = np.concatenate(V).astype(float), np.concatenate(K); c = V.mean(1); g = BO[((c[:, 2] + 6144) / 2).astype(int).clip(0, M - 1), ((c[:, 0] + 6144) / 2).astype(int).clip(0, M - 1)]
    ok = np.ones(len(V), bool); pres = np.zeros(len(V), bool)
    for x, z, r in garde: pres |= np.hypot(c[:, 0] - x, c[:, 2] - z) < r
    e1, e2 = V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]; L = np.maximum(np.maximum(np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1)), np.linalg.norm(e1 - e2, axis=1)); m = np.clip(np.ceil(L / .5).astype(int), 1, 60); A = []
    for mm in np.unique(m): # cases de 0,6 m traversées par chaque triangle
        t = np.nonzero((m == mm) & ok)[0]; ij = np.array([(i, j) for i in range(mm + 1) for j in range(mm + 1 - i)]) / mm
        for q in np.array_split(t, len(t) * len(ij) // 2000000 + 1): X = V[q, 0][:, None] + e1[q][:, None] * ij[None, :, :1] + e2[q][:, None] * ij[None, :, 1:]; k = np.floor((X + [6144, 400, 6144]) / .6).astype(np.int64); A.append(np.stack([np.repeat(q, len(ij)), ((k[..., 0] << 14 | k[..., 2]) << 13 | k[..., 1]).ravel()], 1))
    A = np.unique(np.concatenate(A), axis=0); tr, ce = A[:, 0], np.unique(A[:, 1], return_inverse=True)[1]; lab = np.arange(len(V)); nc = ce.max() + 1
    while True: # deux triangles dans la même case font partie du même bâtiment
        w = np.full(nc, len(V)); np.minimum.at(w, ce, lab[tr]); n = lab.copy(); np.minimum.at(n, tr, w[ce]); n = n[n]
        if (n == lab).all(): break
        lab = n
    s = np.unique(lab[g & ok]); q = np.isin(lab, s) & ~g & ok; rem = np.zeros(len(V), bool); R, REM = {}, {}; bas = V[:, :, 1].min(1) - H[((c[:, 2] + 6144) / 2).astype(int).clip(0, M - 1), ((c[:, 0] + 6144) / 2).astype(int).clip(0, M - 1)]
    for a in s: # rangs de culture, clôtures : trop longs pour une maison, on n'ôte que ce qui est en hauteur
        t = lab == a; v = V[t]
        if (t & pres).any() and (t & g).sum() < .4 * t.sum(): q &= ~t; rem |= t & g; continue
        if max(np.ptp(v[:, :, 0]), np.ptp(v[:, :, 2])) > 45: q &= ~t | (bas > 1)
    for k in np.unique(K[q, 0]): R[int(k)] = K[q & (K[:, 0] == k), 1]
    for k in np.unique(K[rem, 0]): REM[int(k)] = K[rem & (K[:, 0] == k), 1]
    if voir:
        for a in s:
            t = lab == a; h = (t & q).sum()
            if (t & rem).any(): print('  remis :', (t & rem).sum(), 'sur', t.sum(), V[t].min((0, 1)).round(), V[t].max((0, 1)).round())
            if h: lo, hi = V[t].min((0, 1)), V[t].max((0, 1)); print('  %5d ôtés, %5d de plus, de %s à %s' % ((t & g).sum(), h, lo.round(), hi.round()))
    return R, REM
