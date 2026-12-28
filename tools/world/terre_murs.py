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
    k = len(H); u, v = (x + 4096) * k / 8192, (z + 4096) * k / 8192; i, j = int(min(max(u, 0), k - 2)), int(min(max(v, 0), k - 2)); a, b = u - i, v - j; return (H[j, i] * (1 - a) + H[j, i + 1] * a) * (1 - b) + (H[j + 1, i] * (1 - a) + H[j + 1, i + 1] * a) * b
def corriger(H, vpak, dire=True): # H : 4096 ou 2048 points de côté
    M = len(H); pas = 8192. / M; ret = pas * 1.45; n = 0; av = H.copy()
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
        n += 1; q = np.array([A[[0, 2]] - r * 2, B[[0, 2]] - r * 2, A[[0, 2]] + r * (run + ret), B[[0, 2]] + r * (run + ret)]); i0, j0 = np.floor((q.min(0) + 4096) / pas).astype(int); i1, j1 = np.ceil((q.max(0) + 4096) / pas).astype(int); i0, j0 = max(i0, 0), max(j0, 0)
        X, Z = np.meshgrid(np.arange(i0, i1 + 1) * pas - 4096, np.arange(j0, j1 + 1) * pas - 4096); s = (X - A[0]) * t[0] + (Z - A[2]) * t[1]; e = (X - A[0]) * r[0] + (Z - A[2]) * r[1]
        m = (s > -.35) & (s < lg + .35) & (e > -2.) & (e < run + ret); lim = A[1] + (B[1] - A[1]) * np.clip(s / lg, 0, 1) + np.where(e < -.05, 2., .3 + pr * np.maximum(e, 0)); # juste devant : pas de colonne de roche plus haute que le pied
        w = np.s_[j0:j1 + 1, i0:i1 + 1]; H[w] = np.where(m, np.minimum(H[w], lim), H[w])
    d = av - H
    if dire: print('terre derrière les murs (%d m) : %d pans, %d points baissés, %.1f m au plus' % (pas, n, (d > .02).sum(), d.max()))
    return H
if __name__ == '__main__': # essai sans rien écrire
    import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import verif_murs as v
    T, A = v.murs()
    for n in ('hi', 'lo'):
        H = v.relief(n); S0 = (v.percees(H, T, A)[2].mean(1) * A).sum(); H = corriger(H, 'game/assets/world/infra.vpak'); print(n, 'murs couverts : %.0f m2 avant, %.0f après' % (S0, (v.percees(H, T, A)[2].mean(1) * A).sum()))
