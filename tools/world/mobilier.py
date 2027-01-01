# Hitbox du mobilier : bancs, tables, poubelles, poteaux, jardinières… dessinés dans le monde mais sans collision. Ne change pas la carte : écrit seulement game/assets/world/mobilier.bin, lu par sol.gd.
# À relancer après chaque nouvelle carte : PYTHONUTF8=1 python tools/world/mobilier.py (environ 1 min), puis PYTHONUTF8=1 python tools/alleger.py geo
import json, os, struct, sys, numpy as np
from multiprocessing import Pool
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'; NOM = ['infra', 'voies', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'vie', 'vie2', 'vie3', 'vie4', 'voies2', 'val', 'cendre', 'sel', 'celadon', 'delta', 'landes', 'cite', 'stade', 'haltes', 'neige', 'cimes', 'alpes', 'volcan', 'hanami', 'grands', 'bouts', 'attraits', 'secrets']
MOU = {0, 1, 2, 3, 13, 24, 33, 35} # chaussées, peinture, pavés, eau, lave, tissus : rien à heurter
C4 = 4.0
def composantes(T, n): # numéro de morceau de chaque sommet
    p = np.arange(n)
    while True:
        a = p[T].min(1); q = p.copy()
        for k in range(3): np.minimum.at(q, p[T[:, k]], a); np.minimum.at(q, T[:, k], a)
        while True:
            r = q[q]
            if (r == q).all(): break
            q = r
        if (q == p).all(): break
        p = q
    return np.unique(p, return_inverse=True)[1].ravel()
def cellules(f):
    b = open(W + f + '.vpak', 'rb').read(); return b, [struct.unpack_from('<IiiIIIffI', b, 8 + i * 36) for i in range(struct.unpack_from('<I', b, 4)[0])]
def ilots(f): # morceaux séparés de chaque maillage → boîtes orientées
    b, E = cellules(f); R = []
    for id_, cx, cz, nv, ni, o, y0, y1, sz in E:
        if id_ == 3 or not ni: continue
        P = np.frombuffer(b, '<f4', nv * 3, o).reshape(-1, 3).astype(np.float64); st = np.frombuffer(b, 'u1', nv * 4, o + nv * 36).reshape(-1, 4)[:, 0]; I = np.frombuffer(b, '<u4', ni, o + nv * 40).reshape(-1, 3)
        q = np.round(P * 100).astype(np.int64); q -= q.min(0); k = (q[:, 0] * 2000003 + q[:, 1]) * 2000003 + q[:, 2]; _, u = np.unique(k, return_inverse=True); u = u.ravel(); I = I[~np.isin(st[I[:, 0]], list(MOU))]
        if not len(I): continue
        T = u[I]; n = u.max() + 1; lab = composantes(T, n); lt = lab[T[:, 0]]
        A, B, C = P[I[:, 0]], P[I[:, 1]], P[I[:, 2]]; ar = np.linalg.norm(np.cross(B - A, C - A), axis=1) / 2; m = lt.max() + 1; lo = np.full((m, 3), 1e9); hi = np.full((m, 3), -1e9)
        for X in (A, B, C): np.minimum.at(lo, lt, X); np.maximum.at(hi, lt, X)
        d = hi - lo; ok = (np.maximum(d[:, 0], d[:, 2]) < 16) & (d[:, 1] > .10) & (np.maximum(d[:, 0], d[:, 2]) > .05); aire = np.bincount(lt, ar, m); od = np.argsort(lt, kind='stable'); s = np.searchsorted(lt[od], np.arange(m + 1))
        for c in np.nonzero(ok)[0]:
            j = od[s[c]:s[c + 1]]; v = np.concatenate([A[j], B[j], C[j]]); h = v[:, [0, 2]]; e = np.concatenate([(B - A)[j], (C - B)[j], (A - C)[j]])[:, [0, 2]]; l = np.hypot(e[:, 0], e[:, 1]); e = e[l > .02]; best = None
            if not len(e): continue
            for a in np.unique(np.round(np.arctan2(e[:, 1], e[:, 0]) % (np.pi / 2), 2))[:12]:
                ca, sa = np.cos(a), np.sin(a); x = h[:, 0] * ca + h[:, 1] * sa; z = -h[:, 0] * sa + h[:, 1] * ca; w = (x.max() - x.min()) * (z.max() - z.min())
                if best is None or w < best[0] - 1e-6: best = (w, a, (x.max() + x.min()) / 2, (z.max() + z.min()) / 2, (x.max() - x.min()) / 2, (z.max() - z.min()) / 2)
            _, a, x, z, hx, hz = best; ca, sa = np.cos(a), np.sin(a); H = hi[c, 1] - lo[c, 1]; cote = 4 * (hx + hz) * H + 4 * hx * hz
            R.append((x * ca - z * sa, lo[c, 1], x * sa + z * ca, a, hx, H, hz, aire[c] / max(cote, 1e-6)))
    return np.array(R, np.float64).reshape(-1, 8)
def dehors(K): # K : boîtes d'une case ; garde celles qu'on peut heurter et qui n'ont pas déjà de collision
    J, idx = K; T = np.load('build/mob_t.npy', mmap_mode='r')[idx]; r = []
    A, B, C = T[:, 0], T[:, 1], T[:, 2]; N = np.cross(B - A, C - A); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; mn, mx = T.min(1), T.max(1)
    for q in J:
        x, y, z, a, hx, H, hz, _ = q; g = (mn[:, 0] <= x) & (mx[:, 0] >= x) & (mn[:, 2] <= z) & (mx[:, 2] >= z); s = float(sol(x, z))
        if g.any():
            a_, b_, c_ = A[g], B[g], C[g]; D = (b_[:, 2] - c_[:, 2]) * (a_[:, 0] - c_[:, 0]) + (c_[:, 0] - b_[:, 0]) * (a_[:, 2] - c_[:, 2]); ok = np.abs(D) > 1e-6; a_, b_, c_, D = a_[ok], b_[ok], c_[ok], D[ok]
            u = ((b_[:, 2] - c_[:, 2]) * (x - c_[:, 0]) + (c_[:, 0] - b_[:, 0]) * (z - c_[:, 2])) / D; v = ((c_[:, 2] - a_[:, 2]) * (x - c_[:, 0]) + (a_[:, 0] - c_[:, 0]) * (z - c_[:, 2])) / D; m = (u >= 0) & (v >= 0) & (u + v <= 1); Y = u * a_[:, 1] + v * b_[:, 1] + (1 - u - v) * c_[:, 1]; Y = Y[m]; Y = Y[Y < y + max(.35, H * .3)]
            if len(Y): s = max(s, Y.max()) if s < y + .35 else Y.max()
        if y > s + 1.25 or y + H < s + .32 or y + H < s: r.append(0); continue # en l'air, trop bas ou enterrée
        k = max(min(hx, hz) - .10, .03); y0, y1 = max(y, s) + .12, y + H - .06
        if y1 <= y0: y0 = y1 = (y0 + y1) / 2
        R = np.hypot(max(hx - .1, .03), max(hz - .1, .03)); g = (mn[:, 0] < x + R) & (mx[:, 0] > x - R) & (mn[:, 2] < z + R) & (mx[:, 2] > z - R) & (mn[:, 1] < y1) & (mx[:, 1] > y0)
        if g.any(): # le plan du triangle coupe-t-il vraiment la boîte ?
            n = N[g]; ca, sa = np.cos(a), np.sin(a); e = np.abs(n[:, 0] * ca + n[:, 2] * sa) * max(hx - .1, .03) + np.abs(-n[:, 0] * sa + n[:, 2] * ca) * max(hz - .1, .03) + np.abs(n[:, 1]) * (y1 - y0) / 2; d = np.abs(((np.array([x, (y0 + y1) / 2, z]) - A[g]) * n).sum(1))
            if (d < e).any(): r.append(2); continue
        r.append(1)
    return r
HD = None
def sol(x, z):
    global HD
    if HD is None: b = np.fromfile(W + 'height_hi.bin', '<u2'); n = int(len(b) ** .5); HD = b.reshape(n, n)
    n = len(HD); f = 12288 / (n if n % 2 == 0 else n - 1); i, j = (np.asarray(x) + 6144) / f, (np.asarray(z) + 6144) / f; i0 = np.clip(np.floor(i).astype(int), 0, n - 2); j0 = np.clip(np.floor(j).astype(int), 0, n - 2); u, v = i - i0, j - j0; g = lambda a, b: HD[b, a] * (1600 / 65535) - 310.
    return (g(i0, j0) * (1 - u) + g(i0 + 1, j0) * u) * (1 - v) + (g(i0, j0 + 1) * (1 - u) + g(i0 + 1, j0 + 1) * u) * v
def inutile(K): # boîtes contenues dans une plus grande, ou trop petites pour gêner quelqu'un
    B, n = K; v = B[:, 4] * B[:, 5] * B[:, 6]; out = (np.maximum(np.maximum(B[:, 4], B[:, 6]) * 2, B[:, 5]) < .30); ca, sa = np.cos(B[:, 3]), np.sin(B[:, 3])
    for i in range(n):
        if out[i]: continue
        dx, dz = B[:, 0] - B[i, 0], B[:, 2] - B[i, 2]; g = (v > v[i] * 1.02) & (np.hypot(dx, dz) < 9) & (B[:, 1] < B[i, 1] + .12) & (B[:, 1] + B[:, 5] > B[i, 1] + B[i, 5] - .12)
        if not g.any(): continue
        g = np.nonzero(g)[0]; m = np.ones(len(g), bool)
        for s in (-1, 1):
            for t in (-1, 1):
                x = B[i, 0] + ca[i] * B[i, 4] * s - sa[i] * B[i, 6] * t - B[g, 0]; z = B[i, 2] + sa[i] * B[i, 4] * s + ca[i] * B[i, 6] * t - B[g, 2]; m &= (np.abs(x * ca[g] + z * sa[g]) < B[g, 4] + .10) & (np.abs(-x * sa[g] + z * ca[g]) < B[g, 6] + .10)
        out[i] = m.any()
    return out[:n]
def surroute(B): # au milieu d'une chaussée ou d'un parcours : laissé sans collision, pour ne jamais bloquer la circulation
    S = []
    for r in json.load(open(W + 'roads.json', encoding='utf8')): p = np.array([q[:3] for q in r['p']], float); S.append(np.c_[p[:-1], p[1:], np.full(len(p) - 1, r['w'] / 2)])
    v = json.load(open(W + 'ville.json', encoding='utf8')) if os.path.exists(W + 'ville.json') else None
    if v and 'edges' in v: N = [[n[0], v.get('y', 6.12), n[1]] if len(n) == 2 else n[:3] for n in v['nodes']]; S.append(np.array([[*N[int(e[0])], *N[int(e[1])], float(e[2]) / 2] for e in v['edges']], float))
    S = np.concatenate(S); out = np.zeros(len(B), bool); g = {}
    for i, s in enumerate(S):
        L = max(1, int(np.hypot(s[3] - s[0], s[5] - s[2]) / 16))
        for t in np.linspace(0, 1, L + 1): g.setdefault((int((s[0] + (s[3] - s[0]) * t) // 32), int((s[2] + (s[5] - s[2]) * t) // 32)), set()).add(i)
    for k, b in enumerate(B):
        c = (int(b[0] // 32), int(b[2] // 32)); J = set()
        for i in (-1, 0, 1):
            for j in (-1, 0, 1): J |= g.get((c[0] + i, c[1] + j), set())
        if not J: continue
        s = S[list(J)]; dx, dz = s[:, 3] - s[:, 0], s[:, 5] - s[:, 2]; t = np.clip(((b[0] - s[:, 0]) * dx + (b[2] - s[:, 2]) * dz) / np.maximum(dx * dx + dz * dz, 1e-6), 0, 1); d = np.hypot(s[:, 0] + dx * t - b[0], s[:, 2] + dz * t - b[2]); y = s[:, 1] + (s[:, 4] - s[:, 1]) * t; out[k] = ((d < s[:, 6] + min(np.hypot(b[4], b[6]), .8) * .5) & (np.abs(y - b[1]) < 3)).any()
    for x, z, r in ((493, -1208, 6),): out |= np.hypot(B[:, 0] - x, B[:, 2] - z) < r # tronc couché au bord d'une épingle de la Piste Rousse : on le mord en tournant
    return out
if __name__ == '__main__':
    with Pool(6) as P:
        B = np.concatenate(P.map(ilots, NOM, 1)); n0 = len(B); T = []
        for f in NOM: b, E = cellules(f); T += [np.frombuffer(b, '<f4', e[3] * 3, e[5]).reshape(-1, 3, 3) for e in E if e[0] == 3 and e[3]]
        T = np.concatenate(T).astype(np.float64); np.save('build/mob_t.npy', T); creux = (B[:, 7] < .28) & (np.maximum(B[:, 4], B[:, 6]) > .7); B = B[~creux]
        s = sol(B[:, 0], B[:, 2]); B = B[(B[:, 1] + B[:, 5] > s - 2)]; print('morceaux', n0, 'trop creux', creux.sum(), 'à examiner', len(B))
        g = {}; lo = np.floor(T[:, :, [0, 2]].min(1) / 32).astype(int); hi = np.floor(T[:, :, [0, 2]].max(1) / 32).astype(int); d = hi - lo
        for i in np.nonzero((d > 0).any(1) | True)[0]:
            for x in range(lo[i, 0], hi[i, 0] + 1):
                for z in range(lo[i, 1], hi[i, 1] + 1): g.setdefault((x, z), []).append(i)
        kb = np.floor(B[:, [0, 2]] / 32).astype(int); u, inv = np.unique(kb, axis=0, return_inverse=True); inv = inv.ravel(); G = [np.nonzero(inv == i)[0] for i in range(len(u))]
        V = [np.array(sorted({t for i in (-1, 0, 1) for j in (-1, 0, 1) for t in g.get((c[0] + i, c[1] + j), [])}), int) if False else np.array(g.get((c[0], c[1]), []), int) for c in u]
        r = P.map(dehors, [(B[a], b) for a, b in zip(G, V)], 8); et = np.zeros(len(B), int)
        for a, q in zip(G, r): et[a] = q
        print('en l’air ou au ras du sol', (et == 0).sum(), 'déjà solides', (et == 2).sum()); B = B[et == 1]; G = {}
        for i, c in enumerate(map(tuple, np.floor(B[:, [0, 2]] / 16).astype(int))): G.setdefault(c, []).append(i)
        L = list(G); vo = [G[c] + [t for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j for t in G.get((c[0] + i, c[1] + j), [])] for c in L]; r = P.map(inutile, [(B[a], len(G[c])) for a, c in zip(vo, L)], 16); ut = np.ones(len(B), bool)
        for c, q in zip(L, r): ut[G[c]] = ~q
        print('emboîtées ou minuscules', (~ut).sum()); B = B[ut]; rt = surroute(B); print('sur une chaussée (ignorés)', rt.sum()); B = B[~rt]
    k = np.floor((B[:, [0, 2]] + 6144) / 128).astype(int); o = np.lexsort((k[:, 0], k[:, 1])); B, k = B[o], k[o]; c = k[:, 1] * 96 + k[:, 0]; tete = np.searchsorted(c, np.arange(96 * 96 + 1)).astype('<u4')
    h = lambda v: v.astype('<f4'); D = np.stack([h(B[:, 0]), h(B[:, 1]), h(B[:, 2]), h(B[:, 3]), h(B[:, 4]), h(B[:, 5]), h(B[:, 6])], 1); open(W + 'mobilier.bin', 'wb').write(tete.tobytes() + D.astype('<f4').tobytes()); q = np.diff(tete); print('boîtes', len(B), 'au plus par carré de 128 m', q.max(), 'fichier %.1f Mo' % (len(D) * 28 / 1e6))
    import bancs; bancs.bancs() # où l'on peut s'asseoir
