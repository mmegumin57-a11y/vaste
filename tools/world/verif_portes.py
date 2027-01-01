# Peut-on vraiment marcher de la rue jusqu'à chaque porte où l'on entre ? PYTHONUTF8=1 python -W ignore tools/world/verif_portes.py [nom de salle]
# Un marcheur part de la porte et avance par pas de 40 cm : il monte 45 cm au plus, descend 2 m au plus, et tout mur entre le genou et la tête l'arrête. Il doit rejoindre une route ou s'éloigner de 45 m.
import json, os, struct, sys
from collections import deque
from concurrent.futures import ProcessPoolExecutor
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); sys.path[:0] = ['tools/world', 'tools/world/v3']
from verif_carte import W, sol
from verif_pose import NOMS
R, P = 52., .4; N = int(2 * R / P)
def triangles(c):
    L = []
    for nom in NOMS:
        f = W + nom + '.vpak'; b = np.memmap(f, 'u1', 'r'); h = bytes(b[:8]); n = struct.unpack_from('<I', h, 4)[0]; H = bytes(b[8:8 + n * 36])
        for k in range(n):
            i, a, d, nv, ni, off = struct.unpack_from('<IiiIII', H, k * 36)
            if i != 3 or not nv: continue
            V = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3, 3); lo, hi = V.min(1), V.max(1); g = (hi[:, 0] > c[0] - R) & (lo[:, 0] < c[0] + R) & (hi[:, 2] > c[2] - R) & (lo[:, 2] < c[2] + R) & (hi[:, 1] > c[1] - 25) & (lo[:, 1] < c[1] + 12)
            if g.any(): L.append(V[g].astype(float))
    return np.concatenate(L) if L else np.zeros((0, 3, 3))
def points(T, pas): # points serrés sur chaque triangle
    O = []
    e = np.maximum(np.linalg.norm(T[:, 1] - T[:, 0], axis=1), np.maximum(np.linalg.norm(T[:, 2] - T[:, 0], axis=1), np.linalg.norm(T[:, 2] - T[:, 1], axis=1))); n = np.minimum(np.ceil(e / pas).astype(int) + 1, 700)
    for k in np.unique(n):
        Q = T[n == k]; u, v = np.meshgrid(np.linspace(0, 1, k + 1), np.linspace(0, 1, k + 1)); g = u + v <= 1.0001; u, v = u[g], v[g]
        for m in range(0, len(Q), max(1, int(3e6 / len(u)))): q = Q[m:m + max(1, int(3e6 / len(u)))]; O.append((q[:, None, 0] + (q[:, None, 1] - q[:, None, 0]) * u[None, :, None] + (q[:, None, 2] - q[:, None, 0]) * v[None, :, None]).reshape(-1, 3))
    return np.concatenate(O) if O else np.zeros((0, 3))
def une(q):
    c = np.array(q[:3], float); T = triangles(c); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); l = np.linalg.norm(n, axis=1) + 1e-9; plat = np.abs(n[:, 1]) / l > .55; o = c - [R, 0, R]
    def cases(X):
        i = np.floor((X[:, 0] - o[0]) / P).astype(int); j = np.floor((X[:, 2] - o[2]) / P).astype(int); g = (i >= 0) & (j >= 0) & (i < N) & (j < N); return i[g] * N + j[g], X[g, 1]
    S, M = {}, {}
    k, y = cases(points(T[plat], .22)); y = np.round(y / .06).astype(int); u = np.unique(np.stack([k, y], 1), axis=0)
    for a, b in u.tolist(): S.setdefault(a, []).append(b * .06)
    k, y = cases(points(T[~plat], .18)); y = np.round(y / .15).astype(int); u = np.unique(np.stack([k, y], 1), axis=0)
    for a, b in u.tolist(): M.setdefault(a, []).append(b * .15)
    G = o[[0, 2]] + (np.stack(np.meshgrid(np.arange(N), np.arange(N), indexing='ij'), -1).reshape(-1, 2) + .5) * P; hs = sol(G[:, 0], G[:, 1]); mur = lambda a, h: any(h + .5 < y < h + 1.35 for y in M.get(a, ())) or any(h + .5 < y < h + 1.5 for y in S.get(a, ()))
    ro = np.zeros(N * N, bool)
    for r in ROUTES:
        d = np.abs(r[:, :2] - c[[0, 2]]).max(1) < R + 12
        for x, z, w in r[d]: ro |= (G[:, 0] - x) ** 2 + (G[:, 1] - z) ** 2 < (w / 2 + 1.5) ** 2
    d0 = N // 2 * N + N // 2; F = deque([(d0, c[1])]); vu = {(d0, round(c[1] / .3))}; loin = 0.
    while F:
        a, h = F.popleft(); i, j = divmod(a, N); d = np.hypot(G[a, 0] - c[0], G[a, 1] - c[2]); loin = max(loin, d)
        if d > 45 or ro[a] and abs(h - hs[a]) < 1.5: return q, True, loin
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            u, v = i + di, j + dj
            if not (0 <= u < N and 0 <= v < N): continue
            b = u * N + v; Y = [y for y in S.get(b, ()) if h - 2 < y < h + .46] + ([hs[b]] if h - 2 < hs[b] < h + .46 else [])
            if not Y: continue
            y = max(Y); e = (b, round(y / .3))
            if e in vu or mur(b, max(y, h - .3) if d > .9 else y + .3) and d > .5: continue
            vu.add(e); F.append((b, y))
    return q, False, loin
ROUTES = [np.array([[p[0], p[2], r.get('w', 6)] for p in r['p']]) for r in json.load(open(W + 'roads.json', encoding='utf8'))]
if __name__ == '__main__':
    PO = json.load(open(W + 'monuments.json', encoding='utf8'))['portes']; PO = [q for q in PO if len(sys.argv) < 2 or q[4] in sys.argv[1:]]; k = 0
    with ProcessPoolExecutor(8) as ex:
        for q, ok, loin in ex.map(une, PO):
            if not ok: k += 1; print('  porte hors d’atteinte : %-28s %s en %.1f, %.1f, %.1f — on ne s’en éloigne que de %.1f m' % (q[5], q[4], *q[:3], loin))
    print('portes : %d contrôlées, %d hors d’atteinte' % (len(PO), k)); sys.exit(1 if k else 0)
