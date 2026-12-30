# Surfaces lumineuses trop grandes (matière LAMP sans graine « fenêtre habitée ») : la nuit elles font des blocs aveuglants. PYTHONIOENCODING=utf8 python tools/world/verif_lampes.py [aire mini en m²]
import sys, os; sys.path.insert(0, 'tools/world'); from paquets import NEUFS
import struct, sys
import numpy as np
W = 'game/assets/world/'; A0 = float(sys.argv[1]) if len(sys.argv) > 1 else 6.; tot = []
for f in ('infra', 'voies', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'v3o', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS):
    b = open(W + f + '.vpak', 'rb').read()
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i == 3: continue
        P = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3).astype(float); C = np.frombuffer(b, np.uint8, nv * 4, off + nv * 32).reshape(-1, 4); M = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4); I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).astype(np.int64); g = I[(M[I[:, 0], 0] == 11) & (M[I[:, 0], 1] <= 200) & (M[I[:, 0], 1] != 71) & (M[I[:, 0], 1] != 72)] # 71 : écran de cinéma, le film est peu lumineux
        if not len(g): continue
        T = P[g]; a = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2; q = np.round(T.mean(1) / 6).astype(int); u, v = np.unique(q, axis=0, return_inverse=True); s = np.bincount(v.ravel(), a)
        for j in np.nonzero(s > A0)[0]: m = v.ravel() == j; tot.append((round(float(s[j])), f, T[m].mean((0, 1)).round().astype(int).tolist(), C[g[m][0, 0], :3].tolist()))
tot.sort(key=lambda t: -t[0]); print(len(tot), 'zones de plus de %g m²' % A0)
for t in tot[:int(sys.argv[2]) if len(sys.argv) > 2 else 60]: print('  %4d m²  %-9s %s  couleur %s' % (t[0], t[1], t[2], t[3]))
