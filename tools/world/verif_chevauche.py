# Deux structures de paquets différents l'une dans l'autre : murs (pentes raides, plus de 2 m de haut) des deux dans les mêmes cases de 2 m.
# Usage : python tools/world/verif_chevauche.py [cases mini = 8]  → lignes « CHEV paquetA+paquetB x y z cases matières »
import json, os, struct, sys
import numpy as np
W = 'game/assets/world/'; MINI = int(sys.argv[1]) if len(sys.argv) > 1 else 8; H = np.memmap(W + 'height_lo.bin', '<u2', 'r').reshape(3072, 3072); D = {}; NN = 6144
NOMS = ['infra', 'voies', 'voies2', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'vie', 'vie2', 'vie3', 'vie4', 'val', 'cendre', 'sel', 'celadon', 'delta', 'landes', 'cite', 'stade', 'haltes', 'neige', 'cimes', 'alpes', 'volcan', 'hanami', 'secrets', 'grands', 'attraits', 'bouts']; NOMS = [n for n in NOMS if os.path.exists(W + n + '.vpak')]
SANS = {1, 2, 11, 12, 23, 24, 33} # peinture, lampes, néons, plantes, eau, lave
C_, V_ = [], []
for num, nom in enumerate(NOMS):
    b = open(W + nom + '.vpak', 'rb').read(); E = []
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i != 0 or not ni: continue
        P = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3); mt = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]; A = P[I]
        n = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]); l = np.linalg.norm(n, axis=1) + 1e-9; c = A.mean(1); g = H[np.clip((c[:, 2] + 6144) / 4, 0, 3071).astype(int), np.clip((c[:, 0] + 6144) / 4, 0, 3071).astype(int)] / 65535 * 1600 - 310
        q = (np.abs(n[:, 1]) / l < .35) & (np.ptp(A[..., 1], 1) > 1.8) & (A[..., 1].min(1) < g + 2.5) & (A[..., 1].max(1) > g + 1.8) & ~np.isin(mt[I[:, 0]], list(SANS)); A, m = A[q], mt[I[q, 0]]
        if not len(A): continue
        m_ = np.minimum(np.ceil(np.linalg.norm(A - np.roll(A, 1, 1), axis=2).max(1) / 1.2), 40).astype(int)
        for lim in np.unique(m_):
            j = m_ == lim; u = np.arange(lim + 1) / lim; uu, vv = np.meshgrid(u, u); o = uu + vv <= 1.0001; uu, vv = uu[o], vv[o]; S = (A[j][:, None, 0] * (1 - uu - vv)[None, :, None] + A[j][:, None, 1] * uu[None, :, None] + A[j][:, None, 2] * vv[None, :, None]).reshape(-1, 3); mm = np.repeat(m[j], len(uu))
            y = H[np.clip((S[:, 2] + 6144) / 4, 0, 3071).astype(int), np.clip((S[:, 0] + 6144) / 4, 0, 3071).astype(int)] / 65535 * 1600 - 310; o = (S[:, 1] > y + .6) & (S[:, 1] < y + 9); S, mm = S[o], mm[o]
            E.append(np.unique(np.stack([((S[:, 0] + 6144) // 2).astype(np.int64) * NN + ((S[:, 2] + 6144) // 2).astype(np.int64), mm.astype(np.int64), (S[:, 1] // 3).astype(np.int64)], 1), axis=0))
    if E: E = np.unique(np.concatenate(E), axis=0); C_.append(E); V_.append(np.full(len(E), num))
E = np.concatenate(C_); V = np.concatenate(V_); cle = E[:, 0] * 1000 + E[:, 2] + 200; o = np.argsort(cle, kind='stable'); E, V, cle = E[o], V[o], cle[o]; T = {}
dif = np.nonzero((cle[1:] == cle[:-1]) & (V[1:] != V[:-1]))[0]
for i in dif: x, z = int(E[i, 0] // NN) * 2 - 6143, int(E[i, 0] % NN) * 2 - 6143; T.setdefault((*sorted((int(V[i]), int(V[i + 1]))),), {}).setdefault((x, z), (int(E[i, 2]) * 3, int(E[i, 1]), int(E[i + 1, 1])))
VU = [q for q in json.load(open('tools/world/vus_en_photo.json', encoding='utf8')) if q.get('p') == 'chevauche']; n = 0; L = []
for (a, b), C in T.items():
    reste = set(C)
    while reste:
        g = [reste.pop()]
        for c in g:
            for v in [r for r in reste if abs(r[0] - c[0]) < 7 and abs(r[1] - c[1]) < 7]: reste.discard(v); g.append(v)
        if len(g) < MINI: continue
        x, z = np.mean(g, 0); y = np.mean([C[c][0] for c in g]); m = sorted({C[c][1:] for c in g})[:4]
        if any(np.hypot(q['x'] - x, q['z'] - z) < q['r'] for q in VU): continue
        L.append((len(g), f'CHEV {NOMS[a]}+{NOMS[b]} {x:.0f} {y:.0f} {z:.0f} {len(g)} {m}'))
for _, t in sorted(L, reverse=True): print(t)
print('structures l’une dans l’autre :', len(L))
