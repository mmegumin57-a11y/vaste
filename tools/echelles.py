"""Place les échelles de service contre les immeubles de Port-Solane -> game/assets/decor/echelles.json
Entrée : murs verticaux dégagés relevés dans le jeu (liste [x, y, z, nx, nz, [hauteurs du toit], _]). Un emplacement est gardé si rien
de dessiné (balcon, store, enseigne) ne dépasse dans le passage ; on relève aussi la corniche et le tour du toit, pour les rendre solides.
1. T=300 bash tools/jeu.sh tools/jeux/echelles_murs1.json tools/jeux/echelles_murs2.json tools/jeux/echelles_murs3.json  (relevé, écrit ech_*.json dans le dossier utilisateur de Godot)
2. python tools/echelles.py ech_-100.json ech_284.json ech_668.json
À refaire si les immeubles de la ville changent."""
import json, math, sys, numpy as np
D = open('game/assets/world/ville.vpak', 'rb').read(); n = int.from_bytes(D[4:8], 'little'); T = []
for i in range(n):
    o = 8 + i * 36; idn = int.from_bytes(D[o:o + 4], 'little'); nv, ni, of = map(int, np.frombuffer(D, '<u4', 3, o + 12))
    if idn not in (0, 1, 2) or ni == 0: continue
    V = np.frombuffer(D, '<f4', nv * 3, of).reshape(-1, 3); I = np.frombuffer(D, '<u4', ni, of + nv * 40).reshape(-1, 3); T.append(V[I])
T = np.concatenate(T); lo, hi = T.min(1), T.max(1); print('triangles', len(T))
G = {}; C0 = np.floor(lo[:, [0, 2]] / 16).astype(int); C1 = np.floor(hi[:, [0, 2]] / 16).astype(int)
for k in range(len(T)):
    for a in range(C0[k, 0], min(C1[k, 0], C0[k, 0] + 12) + 1):
        for b in range(C0[k, 1], min(C1[k, 1], C0[k, 1] + 12) + 1): G.setdefault((a, b), []).append(k)
def pres(x, z, r):
    S = set()
    for a in range(int((x - r) // 16), int((x + r) // 16) + 1):
        for b in range(int((z - r) // 16), int((z + r) // 16) + 1): S.update(G.get((a, b), ()))
    return np.fromiter(S, int)
def coupe(t, axe, v, s):  # découpe d'un polygone par un plan : garde s*(p[axe]-v) >= 0
    o = []
    for i in range(len(t)):
        a, b = t[i], t[(i + 1) % len(t)]; da, db = s * (a[axe] - v), s * (b[axe] - v)
        if da >= 0: o.append(a)
        if da * db < 0: o.append(a + (b - a) * (da / (da - db)))
    return o
def relief(x, b, z, nx, nz, t):
    """avancée maximale devant le mur dans une bande de 70 cm, en bas et à la corniche ; hauteur de la corniche"""
    K = pres(x, z, 3); q = T[K]; d = q - np.array([x, 0, z]); u = d[..., 0] * nx + d[..., 2] * nz; l = d[..., 0] * -nz + d[..., 2] * nx; P = np.stack([u, q[..., 1], l], -1)
    m = (P[..., 0].max(1) > .06) & (P[..., 0].min(1) < 1.05) & (P[..., 2].max(1) > -.36) & (P[..., 2].min(1) < .36) & (P[..., 1].max(1) > b + .35) & (P[..., 1].min(1) < t + 2.5)
    bas = 0.0; cor = 0.0; top = t; av = 0.0
    for p in P[m]:
        c = list(p)
        for ax, v, s in ((2, -.36, 1), (2, .36, -1), (1, b + .35, 1), (0, 1.05, -1), (0, -.02, 1)):
            c = coupe(c, ax, v, s)
            if not c: break
        if not c: continue
        c = np.array(c); h = c[:, 1].max(); w = c[:, 0].max()
        if c[:, 1].min() < t - .3 and w > .06: bas = max(bas, w)
        if h > t + .05: top = max(top, h); cor = max(cor, w)
    return bas, cor, top
def degage(x, z, nx, nz, y):
    """le toit est libre sur 6 m derrière le bord, sur 3 m de large, à hauteur d'homme"""
    K = pres(x, z, 9); q = T[K]; d = q - np.array([x, 0, z]); P = np.stack([-(d[..., 0] * nx + d[..., 2] * nz), q[..., 1], d[..., 0] * -nz + d[..., 2] * nx], -1)
    m = (P[..., 0].max(1) > .7) & (P[..., 0].min(1) < 6) & (P[..., 2].max(1) > -1.5) & (P[..., 2].min(1) < 1.5) & (P[..., 1].max(1) > y + .35) & (P[..., 1].min(1) < y + 2)
    for p in P[m]:
        c = list(p)
        for ax, v, s in ((0, .7, 1), (0, 6, -1), (2, -1.5, 1), (2, 1.5, -1), (1, y + .35, 1), (1, y + 2, -1)):
            c = coupe(c, ax, v, s)
            if not c: break
        if c: return False
    return True
def tour(x, z, y):
    """tour du toit : côtés extérieurs du dessus de la corniche, à la hauteur y"""
    K = pres(x, z, 70); q = T[K]; m = (np.abs(q[..., 1] - y) < .02).all(1); q = q[m]
    if not len(q): return []
    cle = lambda p: (round(float(p[0]), 1), round(float(p[2]), 1)); A = {}
    for i, t in enumerate(q):
        for p in t: A.setdefault(cle(p), []).append(i)
    d = np.hypot(q[..., 0] - x, q[..., 2] - z)
    def dist(t):
        r = 9e9
        for i in range(3):
            a, b = t[i][[0, 2]], t[(i + 1) % 3][[0, 2]]; ab = b - a; s = np.clip(np.dot(np.array([x, z]) - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1); r = min(r, float(np.hypot(*(a + ab * s - [x, z]))))
        return r
    g = min(range(len(q)), key=lambda i: dist(q[i]))
    if dist(q[g]) > .6: return []
    vu = {g}; F = [g]
    while F:
        i = F.pop()
        for p in q[i]:
            for j in A[cle(p)]:
                if j not in vu: vu.add(j); F.append(j)
    S = []
    for i in vu:  # le plus long bord de chaque triangle de bande donne un côté
        t = q[i]; L = [(float(np.hypot(*(t[k] - t[(k + 1) % 3])[[0, 2]])), k) for k in range(3)]; L.sort(); e1, e2 = t[1] - t[0], t[2] - t[0]; aire = abs(float(e1[0] * e2[2] - e1[2] * e2[0])) / 2
        if L[-1][0] > .8 and aire / L[-1][0] < .5: S.append([[round(float(p[0]), 2), round(float(p[2]), 2)] for p in t])
    return S
def largeur(M):  # épaisseur du muret
    r = []
    for t in M:
        p = np.array(t); L = max(float(np.hypot(*(p[k] - p[(k + 1) % 3]))) for k in range(3)); e1, e2 = p[1] - p[0], p[2] - p[0]; r.append(abs(e1[0] * e2[1] - e1[1] * e2[0]) / L)
    return round(float(np.median(r)), 3) if r else 0.0
if __name__ == '__main__':
    L = []
    for f in sys.argv[1:]: L += json.load(open(f))
    C = []
    for x, b, z, nx, nz, R, _ in L:
        h = R[0] - b
        if max(abs(v - R[0]) for v in R) < .15 and 4 < h < 21: C.append((h if h < 13 else h + 3, x, b, z, nx, nz, R[0]))
    C.sort(); S = []; vus = 0
    for c in C:
        _, x, b, z, nx, nz, t = c
        if any(math.hypot(x - s['w'][0], z - s['w'][2]) < 78 for s in S): continue
        vus += 1; bas, cor, top = relief(x, b, z, nx, nz, t)
        if bas > .16 or cor > .5 or top - t > 1.3: continue
        if not degage(x, z, nx, nz, t): continue
        mu = tour(x + nx * cor * .5, z + nz * cor * .5, top) if top > t + .3 else []
        if top > t + .3 and not mu: continue
        S.append(dict(w=[round(x + nx * cor, 3), b, round(z + nz * cor, 3)], n=[nx, nz], t=round(top, 3), toit=t, la=largeur(mu), mur=mu))
    print('vus', vus, 'gardes', len(S), 'hauteurs', sorted(float(round(s['t'] - s['w'][1], 1)) for s in S)); print(sorted({(s['la'], round(s['t'] - s['toit'], 2)) for s in S}))
    json.dump(S, open('game/assets/decor/echelles.json', 'w'), separators=(',', ':'))
