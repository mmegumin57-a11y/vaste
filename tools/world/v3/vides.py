# V3 : cherche les coins de terre nue au milieu des lieux construits (château du lac, capitale) → tools/world/v3/vides.json {lieu: [[x, z, rayon, pente, direction de la descente]]}. Utilisé par jardins.mjs. À relancer si ces lieux changent.
import sys, os; sys.path.insert(0, 'tools/world'); from paquets import NEUFS
import json, struct, sys
import numpy as np
P_ = json.load(open('build/v4/plan.json', encoding='utf8')); A, B = P_['CHATEAU'], P_['CAPITALE']; LIEUX = {'chateau': (*A['c'], A['r2'] + 4, A['r1'] - 7), 'capitale': (*B['c'], 266, 412)} # centre, rayons
H = np.memmap('build/v4/w/hfinal.f32', np.float32, 'r', shape=(6144, 6144)); W = 'game/assets/world/'
def geometrie(x0, z0, n):
    occ = np.zeros((n, n), bool)
    for f in ('infra', 'voies', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS):
        b = np.memmap(W + f + '.vpak', np.uint8, 'r'); t = bytes(b[:8 + 36 * struct.unpack_from('<I', b[4:8].tobytes())[0]])
        for k in range(struct.unpack_from('<I', t, 4)[0]):
            i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', t, 8 + k * 36); a, c = cx * sz - 6144, cz * sz - 6144
            if i == 3 or not nv or a > x0 + n + 60 or a + sz < x0 - 60 or c > z0 + n + 60 or c + sz < z0 - 60: continue
            p = np.frombuffer(b[off:off + nv * 12].tobytes(), np.float32).reshape(-1, 3); I = np.frombuffer(b[off + nv * 40:off + nv * 40 + ni * 4].tobytes(), np.uint32).reshape(-1, 3); q = p[I][..., [0, 2]] - [x0, z0]
            l, h = q.min(1), q.max(1); m = (h > 0).all(1) & (l < n).all(1); q, l, h = q[m], l[m], h[m]; pt = (h - l).max(1) < 1.6
            c_ = np.clip(q[pt].reshape(-1, 2).astype(int), 0, n - 1); occ[c_[:, 1], c_[:, 0]] = True; u, v = np.maximum(l[~pt].astype(int), 0), np.minimum(h[~pt].astype(int), n - 1)
            for t3, e, g in zip(q[~pt], u, v):
                X, Y = np.meshgrid(np.arange(e[0], g[0] + 1) + .5, np.arange(e[1], g[1] + 1) + .5); d = [(t3[(j + 1) % 3, 0] - t3[j, 0]) * (Y - t3[j, 1]) - (t3[(j + 1) % 3, 1] - t3[j, 1]) * (X - t3[j, 0]) for j in range(3)]
                occ[e[1]:g[1] + 1, e[0]:g[0] + 1] |= ((d[0] >= 0) & (d[1] >= 0) & (d[2] >= 0)) | ((d[0] <= 0) & (d[1] <= 0) & (d[2] <= 0))
    return occ
R = {}
for nom, (cx, cz, r0, r1) in LIEUX.items():
    n = 2 * r1; x0, z0 = cx - r1, cz - r1; occ = geometrie(x0, z0, n); v, u = np.mgrid[0:n, 0:n] + .5; d = np.hypot(u - r1, v - r1); occ |= (d < r0) | (d > r1); L = []
    for r in (15, 12, 9.5, 7.5, 6, 4.8):
        k = int(np.ceil(r)); yy, xx = np.mgrid[-k:k + 1, -k:k + 1]; m = np.hypot(yy, xx) <= r; S = np.pad(occ.astype(np.int32).cumsum(0).cumsum(1), ((1, 0), (1, 0))); q = int(r * .7); s = S[2 * q:, 2 * q:] - S[:-2 * q, 2 * q:] - S[2 * q:, :-2 * q] + S[:-2 * q, :-2 * q]
        for j, i in np.argwhere(s == 0)[::3] + q:
            if j < k or i < k or j >= n - k or i >= n - k or occ[j, i] or (occ[j - k:j + k + 1, i - k:i + k + 1] & m).any(): continue
            occ[j - k:j + k + 1, i - k:i + k + 1] |= m; X, Z = x0 + i + .5, z0 + j + .5; h = lambda a, b: float(H[int((Z + b + 6144) / 2), int((X + a + 6144) / 2)]); gx, gz = (h(r, 0) - h(-r, 0)) / 2 / r, (h(0, r) - h(0, -r)) / 2 / r
            L.append([round(X, 1), round(Z, 1), r, round(float(np.hypot(gx, gz)), 3), round(float(np.arctan2(-gz, -gx)), 3)])
    R[nom] = L; A = np.array(L); print(nom, len(L), 'coins vides', {float(r): int((A[:, 2] == r).sum()) for r in np.unique(A[:, 2])}, 'pente médiane', np.median(A[:, 3]).round(2))
json.dump(R, open('tools/world/v3/vides.json', 'w'), separators=(',', ':'))
