# Aucune structure ajoutée ne doit recouvrir une rue de Port-Solane. verif_carte.py ne connaît que les routes de roads.json ; les rues de la ville sont dans ville.json.
# Usage : python tools/world/verif_rues.py [tout]  → lignes « RUE nom x y z m² paquet matière » ; dernière ligne : total
import json, os, struct, sys
import numpy as np
W = 'game/assets/world/'; v = json.load(open(W + 'ville.json', encoding='utf8')); N = [(n[0], n[-1]) for n in v['nodes']]; Y = v['y']; PAS = 1.
X0, X1, Z0, Z1 = -420, 1300, 1700, 3100; M = np.full((int((Z1 - Z0) / PAS), int((X1 - X0) / PAS)), -1, np.int16)
zz, xx = np.mgrid[Z0:Z1:PAS, X0:X1:PAS] + PAS / 2
for k, (a, b, w, *_) in enumerate(v['edges']): # la chaussée seule : les trottoirs peuvent porter du mobilier
    (ax, az), (bx, bz) = N[a], N[b]; m = w / 2 - .5; s = np.s_[max(0, int(min(az, bz) - m - Z0)):int(max(az, bz) + m - Z0) + 1, max(0, int(min(ax, bx) - m - X0)):int(max(ax, bx) + m - X0) + 1]
    dx, dz = bx - ax, bz - az; t = np.clip(((xx[s] - ax) * dx + (zz[s] - az) * dz) / (dx * dx + dz * dz + 1e-9), 0, 1); M[s][np.hypot(xx[s] - ax - t * dx, zz[s] - az - t * dz) < m] = k
SANS = () if 'tout' in sys.argv else ('ville.vpak', 'infra.vpak') # la ville elle-même, et le pont Royal qui descend au milieu de son avenue
VU = [q for q in json.load(open('tools/world/vus_en_photo.json', encoding='utf8')) if q.get('p') == 'rue']; n = 0
for f in sorted(os.listdir(W)):
    if not f.endswith('.vpak') or f in SANS: continue
    b = open(W + f, 'rb').read(); T = {}
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i == 3 or not ni: continue
        P = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3)
        if P[:, 0].max() < X0 or P[:, 0].min() > X1 or P[:, 2].max() < Z0 or P[:, 2].min() > Z1: continue
        I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3); mt = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]
        A = P[I]; q = (A[..., 1].max(1) > Y + .25) & (A[..., 1].min(1) < Y + 2.2) & (A[..., 0].max(1) > X0) & (A[..., 0].min(1) < X1) & (A[..., 2].max(1) > Z0) & (A[..., 2].min(1) < Z1); A, mm = A[q], mt[I[q, 0]]
        if not len(A): continue
        L = np.linalg.norm(A - np.roll(A, 1, 1), axis=2).max(1)
        for lim in np.unique(np.clip(np.ceil(L), 1, 60).astype(int)): # points assez serrés pour ne pas sauter une case
            j = np.clip(np.ceil(L), 1, 60).astype(int) == lim; u = np.arange(lim + 1) / lim; uu, vv = np.meshgrid(u, u); g = uu + vv <= 1.0001; uu, vv = uu[g], vv[g]
            S = A[j][:, None, 0] * (1 - uu - vv)[None, :, None] + A[j][:, None, 1] * uu[None, :, None] + A[j][:, None, 2] * vv[None, :, None]; mat = np.repeat(mm[j], len(uu)); S = S.reshape(-1, 3)
            o = (S[:, 1] > Y + .25) & (S[:, 1] < Y + 2.2) & (S[:, 0] > X0) & (S[:, 0] < X1) & (S[:, 2] > Z0) & (S[:, 2] < Z1); S, mat = S[o], mat[o]; e = M[((S[:, 2] - Z0) / PAS).astype(int), ((S[:, 0] - X0) / PAS).astype(int)]
            for p, r, c in zip(S[e >= 0], e[e >= 0], mat[e >= 0]): T.setdefault((int(r), int(p[0] // 24), int(p[2] // 24)), {})[(int(p[0]), int(p[2]))] = (float(p[1]), int(c))
    for (r, *_), C in sorted(T.items()):
        x, z = np.mean(list(C), 0); y = max(c[0] for c in C.values()); mt = max(set(c[1] for c in C.values()), key=[c[1] for c in C.values()].count)
        if any(np.hypot(q['x'] - x, q['z'] - z) < q['r'] for q in VU): continue
        n += 1; print('RUE', str(v['edges'][r][3]).replace(' ', '_'), round(x), round(y, 1), round(z), len(C), f[:-5], mt)
print('objets sur les rues de la ville :', n)
