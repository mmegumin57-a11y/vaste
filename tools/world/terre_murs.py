# Au pied d'un mur de soutènement, le terrain situé derrière la pierre (sous la route du haut, donc caché) descend au niveau du pied : sinon la grille fait sortir des pointes de roche devant le mur.
# Appelé par v3/assembler.py sol, pour le relief du PC (un point tous les 2 m) et celui du téléphone (tous les 4 m). Se contrôle avec verif_murs.py.
import struct
import numpy as np
def murs(vpak): # faces des murs des routes (pierre, matière 6) : [pied A, pied B, haut B, haut A]
    b = open(vpak, 'rb').read(); L = []
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i == 3 or not ni: continue
        P = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3).astype(float); m = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]; I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).astype(np.int64); I = I[m[I[:, 0]] == 6]
        for v in np.unique(I.min(1)):
            if v + 4 <= nv and (m[v:v + 4] == 6).all(): L.append(P[v:v + 4])
    return np.array(L)
def lire(H, x, z): # hauteur entre les points
    k = len(H); u, v = (x + 6144) * k / 12288, (z + 6144) * k / 12288; i, j = int(min(max(u, 0), k - 2)), int(min(max(v, 0), k - 2)); a, b = u - i, v - j; return (H[j, i] * (1 - a) + H[j, i + 1] * a) * (1 - b) + (H[j + 1, i] * (1 - a) + H[j + 1, i + 1] * a) * b
def corriger(H, vpak, dire=True): # H : 6144 ou 3072 points de côté
    M = len(H); pas = 12288. / M; ret = pas * 1.45; n = 0; av = H.copy()
    for A, B, tb, ta in murs(vpak):
        t = np.array([B[0] - A[0], B[2] - A[2]]); lg = np.hypot(*t)
        if lg < .3 or min(ta[1], tb[1]) - max(A[1], B[1]) < .3 and (ta[1] + tb[1] - A[1] - B[1]) < 1.6: continue
        t /= lg; d = np.array([ta[0] - A[0], ta[2] - A[2]]) + np.array([tb[0] - B[0], tb[2] - B[2]]); r = np.array([-t[1], t[0]]); r = r if d @ r > 0 else -r; run = abs(d @ r) / 2 # r : du pied vers la route du haut
        if run < .15: continue # mur vertical ou parapet
        pr = 0. # pente du terrain devant le mur : on la prolonge derrière la pierre, sans creux ni pointe
        for f in (0., .5, 1.):
            y0 = A[1] + (B[1] - A[1]) * f + .3; x_, z_ = A[0] + (B[0] - A[0]) * f, A[2] + (B[2] - A[2]) * f
            for w in (pas, ret): pr = max(pr, (y0 - lire(av, x_ - r[0] * w, z_ - r[1] * w)) / w)
        pr = min(pr, .8 * (ta[1] + tb[1] - A[1] - B[1]) / 2 / run)
        n += 1; q = np.array([A[[0, 2]] - r * 2, B[[0, 2]] - r * 2, A[[0, 2]] + r * (run + ret), B[[0, 2]] + r * (run + ret)]); i0, j0 = np.floor((q.min(0) + 6144) / pas).astype(int); i1, j1 = np.ceil((q.max(0) + 6144) / pas).astype(int); i0, j0 = max(i0, 0), max(j0, 0)
        X, Z = np.meshgrid(np.arange(i0, i1 + 1) * pas - 6144, np.arange(j0, j1 + 1) * pas - 6144); s = (X - A[0]) * t[0] + (Z - A[2]) * t[1]; e = (X - A[0]) * r[0] + (Z - A[2]) * r[1]
        m = (s > -.35) & (s < lg + .35) & (e > -2.) & (e < run + ret); lim = A[1] + (B[1] - A[1]) * np.clip(s / lg, 0, 1) + np.where(e < -.05, 2., .3 + pr * np.maximum(e, 0)); # juste devant : pas de colonne de roche plus haute que le pied
        w = np.s_[j0:j1 + 1, i0:i1 + 1]; H[w] = np.where(m, np.minimum(H[w], lim), H[w])
    d = av - H
    if dire: print('terre derrière les murs (%d m) : %d pans, %d points baissés, %.1f m au plus' % (pas, n, (d > .02).sum(), d.max()))
    return H
def bords(vpak): # accotements et murs : arêtes libres (un seul triangle), là où la route s'arrête et où le sol doit prendre le relais
    b = open(vpak, 'rb').read(); P, I, Mt = [], [], []; n = 0
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i == 3 or not ni: continue
        P.append(np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3)); Mt.append(np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]); I.append(np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).astype(np.int64) + n); n += nv
    P, I, Mt = np.concatenate(P).astype(float), np.concatenate(I), np.concatenate(Mt); inv = np.unique(np.round(P * 50).astype(np.int64), axis=0, return_inverse=True)[1].ravel(); V = np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]])
    _, ix, c = np.unique(np.sort(inv[V], 1), axis=0, return_index=True, return_counts=True); B = V[ix[c == 1]]; B = B[(Mt[B[:, 0]] == 3) | (Mt[B[:, 0]] == 6)]; A, C = P[B[:, 0]], P[B[:, 1]]; ok = np.hypot(A[:, 0] - C[:, 0], A[:, 2] - C[:, 2]) > .3; return A[ok], C[ok], P[Mt != 6], P[I[Mt[I[:, 0]] != 6]]
def appuyer(H, vpak, dire=True, voisins=()): # voisins : les autres paquets de routes, dont les chaussées ne doivent pas être recouvertes non plus ; un accotement sans mur dessous ne reste pas suspendu : le sol remonte juste sous son bord, sans jamais recouvrir une route plus basse
    M = len(H); pas = 12288. / M; A, C, S, T = bords(vpak); W = murs(vpak)
    for f in voisins: q = bords(f); S = np.concatenate([S, q[2]]); T = np.concatenate([T, q[3]])
    a, b = W[:, 3], W[:, 2]; cel = {}; av = H.copy(); n = 0; reste = 0
    for k in range(len(W)):
        for i in range(int((min(a[k, 0], b[k, 0]) - 1) // 8), int((max(a[k, 0], b[k, 0]) + 1) // 8) + 1):
            for j in range(int((min(a[k, 2], b[k, 2]) - 1) // 8), int((max(a[k, 2], b[k, 2]) + 1) // 8) + 1): cel.setdefault((i, j), []).append(k)
    bas = {}; gi, gj = ((S[:, 0] + 6144) // pas).astype(int), ((S[:, 2] + 6144) // pas).astype(int)
    for i, j, y in zip(gi, gj, S[:, 1]): bas.setdefault((i, j), []).append(y)
    for p, q in zip(A, C):
        m = (p + q) / 2; e = m[1] - .1 - lire(H, m[0], m[2])
        if e < .06: continue
        c = cel.get((int(m[0] // 8), int(m[2] // 8)))
        if c:
            d = b[c] - a[c]; f = np.clip(((m - a[c]) * d).sum(1) / np.maximum((d * d).sum(1), 1e-6), 0, 1)
            if np.linalg.norm(a[c] + d * f[:, None] - m, axis=1).min() < .45: continue
        if e > 2.6: reste += 1; continue # haut de mur ou de pont : rien à combler
        t = q - p; l2 = t[0] ** 2 + t[2] ** 2; n += 1
        for f in (0., .5, 1.):
            u, v = (p[0] + t[0] * f + 6144) / pas, (p[2] + t[2] * f + 6144) / pas
            for i in (int(u), int(u) + 1):
                for j in (int(v), int(v) + 1):
                    x, z = i * pas - 6144, j * pas - 6144; s = np.clip(((x - p[0]) * t[0] + (z - p[2]) * t[2]) / l2, -1.5, 2.5); y = p[1] + t[1] * s - .1; r = [w for di in (-1, 0) for dj in (-1, 0) for w in bas.get((i + di, j + dj), ()) if w < y + .1]
                    if r: y = min(y, min(r) - .12)
                    if y - av[j, i] < 3: H[j, i] = max(H[j, i], y) # au bord d'une falaise, on ne comble pas le vide
    for _ in range(3): # le sol relevé ne doit traverser aucune chaussée : là où il le ferait, il reprend sa hauteur d'avant
        r = H - av > .01; ci, cj = [np.clip(((T.mean(1)[:, k] + 6144) / pas).astype(int), 0, M - 1) for k in (0, 2)]; R = r.copy()
        for q in range(max(1, int(8 / pas))): R[1:] |= R[:-1].copy(); R[:-1] |= R[1:].copy(); R[:, 1:] |= R[:, :-1].copy(); R[:, :-1] |= R[:, 1:].copy()
        K = T[R[cj, ci]]; g = np.array([(a / 12, b / 12) for a in range(13) for b in range(13 - a)]); p = (K[:, None, 0] + g[None, :, :1] * (K[:, None, 1] - K[:, None, 0]) + g[None, :, 1:] * (K[:, None, 2] - K[:, None, 0])).reshape(-1, 3)
        u, v = (p[:, 0] + 6144) / pas, (p[:, 2] + 6144) / pas; i, j = np.clip(u.astype(int), 0, M - 2), np.clip(v.astype(int), 0, M - 2); a, b = u - i, v - j; h = lambda B: (B[j, i] * (1 - a) + B[j, i + 1] * a) * (1 - b) + (B[j + 1, i] * (1 - a) + B[j + 1, i + 1] * a) * b
        m = (h(H) > p[:, 1] - .03) & (h(H) - h(av) > .01) & (h(av) < p[:, 1] + .5)
        if not m.any(): break
        for dj in (0, 1):
            for di in (0, 1): H[j[m] + dj, i[m] + di] = av[j[m] + dj, i[m] + di]
    d = H - av
    if dire: print('accotements appuyés (%d m) : %d bords, %d points relevés, %.1f m au plus' % (pas, n, (d > .02).sum(), d.max()))
    return H
def raboter(H, vpak, dire=True): # ce qui dépasse encore devant la pierre : on baisse juste ce qu'il faut les points de la grille qui portent la pointe
    M = len(H); pas = 12288. / M; seuil = .22 * pas; av = H.copy(); W = [w for w in murs(vpak) if (w[2, 1] + w[3, 1] - w[0, 1] - w[1, 1]) > 2.4 and np.hypot(w[3, 0] - w[0, 0], w[3, 2] - w[0, 2]) > .15]; gu, gv = np.meshgrid(np.linspace(.04, .96, 9), np.linspace(.1, .97, 8)); gu, gv = gu.ravel()[:, None], gv.ravel()[:, None]
    p = np.concatenate([(w[0] * (1 - gu) + w[1] * gu) * (1 - gv) + (w[3] * (1 - gu) + w[2] * gu) * gv for w in W]); pied = np.concatenate([np.full(len(gu), min(w[0, 1], w[1, 1])) for w in W]); u, v = (p[:, 0] + 6144) / pas, (p[:, 2] + 6144) / pas; i, j = np.clip(u.astype(int), 0, M - 2), np.clip(v.astype(int), 0, M - 2); a, b = u - i, v - j; C = [(j, i, (1 - a) * (1 - b)), (j, i + 1, a * (1 - b)), (j + 1, i, (1 - a) * b), (j + 1, i + 1, a * b)]; q = sum(c[2] ** 2 for c in C)
    for _ in range(12):
        d = sum(H[c[0], c[1]] * c[2] for c in C) - p[:, 1] - seuil * .6; m = (d > seuil * .4) & (p[:, 1] > pied + .7)
        if not m.any(): break
        B = np.zeros_like(H)
        for c in C: np.maximum.at(B, (c[0][m], c[1][m]), (d * c[2] / q)[m])
        H = np.maximum(H - B, av - 6)
    if dire: print('pointes rabotées (%d m) : %d points, %.1f m au plus' % (pas, (av - H > .02).sum(), (av - H).max()))
    return H
def tout(H, vpak, voisins=()): return appuyer(raboter(corriger(H, vpak), vpak), vpak, voisins=voisins)
if __name__ == '__main__': # essai sans rien écrire
    import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import verif_murs as v
    T, A = v.murs()
    for n in ('hi', 'lo'):
        H = v.relief(n); S0 = (v.percees(H, T, A)[2].mean(1) * A).sum(); H = tout(H, 'game/assets/world/infra.vpak'); print(n, 'murs couverts : %.0f m2 avant, %.0f après' % (S0, (v.percees(H, T, A)[2].mean(1) * A).sum()))
