# Arbres, plantes, cactus et rochers : squelettes par colonisation d'espace, 2 niveaux de détail. python trees.py
import numpy as np, sys
from concurrent.futures import ProcessPoolExecutor
from meshbin import write, normals
unit = lambda v: v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True)); UP = np.array([0, 1., 0])
def cellq(k): return np.array([(k % 4) / 4, (k // 4) / 4])
def grow(rng, trunk, crown, natt=1100, step=.45, infl=4.2, kill=.95, it=95, grav=.0): # trunk : points ; crown(rng, n) : attracteurs
    P = [np.array(p, float) for p in trunk]; par = [-1] + list(range(len(P) - 1)); A = crown(rng, natt)
    for _ in range(it):
        N = np.array(P); d = np.linalg.norm(A[:, None] - N[None], axis=2); j = d.argmin(1); m = d[np.arange(len(A)), j]; ok = m < infl
        if not ok.any(): j = np.array([d.min(0).argmin()]); new = [(j[0], unit(A[d[:, j[0]].argmin()] - N[j[0]]))]
        else: D = unit(A - N[j]); S = np.zeros_like(N); np.add.at(S, j[ok], D[ok]); q = np.unique(j[ok]); new = [(k, unit(unit(S[k]) + rng.normal(0, .16, 3) + UP * grav)) for k in q]
        n0 = len(P)
        for k, dr in new:
            p = N[k] + dr * step
            if np.linalg.norm(N - p, axis=1).min() > step * .45: P.append(p); par.append(int(k))
        if len(P) == n0: break
        A = A[np.linalg.norm(A[:, None] - np.array(P)[None], axis=2).min(1) > kill]
        if len(A) < 6: break
    return np.array(P), np.array(par)
def radii(P, par, tip, e=2.25, base=None):
    r = np.zeros(len(P)); kids = np.zeros(len(P), int); acc = np.zeros(len(P))
    for i in range(len(P) - 1, -1, -1):
        r[i] = max(tip, acc[i] ** (1 / e))
        if par[i] >= 0: acc[par[i]] += r[i] ** e; kids[par[i]] += 1
    if base: r = tip + (r - tip) * (base - tip) / max(1e-6, r[0] - tip)
    return r, kids
def tubes(P, par, r, rmin, sides, flare=0, vt=1.0, butt=0, rng=None, H=10.): # un tube continu par branche
    ch = [[] for _ in P]; [ch[p].append(i) for i, p in enumerate(par) if p >= 0]; V, N, U, C, F = [], [], [], [], []; base = 0; st = [(0, None)]
    while st:
        s, pr = st.pop(); path = [pr, s] if pr is not None else [s]; c = s
        while ch[c]: k = sorted(ch[c], key=lambda i: -r[i]); [st.append((q, c)) for q in k[1:] if r[q] >= rmin]; c = k[0]; path.append(c); 
        path = [q for i, q in enumerate(path) if r[q] >= rmin * .8 or i < 2]
        if len(path) < 2: continue
        Q = P[path]; R = r[path].copy()
        if pr is not None: R[0] = min(R[0], R[1] * 1.15)
        if len(Q) > 3: Q[1:-1] = (Q[:-2] + 2 * Q[1:-1] + Q[2:]) / 4
        T = unit(np.gradient(Q, axis=0)); k = max(3, sides if R[0] > .16 else sides - 2 if R[0] > .07 else 3); a = np.linspace(0, 2 * np.pi, k + 1); x = unit(np.cross(T[0], [1, .13, .2] if abs(T[0][0]) < .8 else [0, 0, 1.])); L = 0; tw = max(1, round(2 * np.pi * R[0] / vt)) if R[0] > .1 else 1
        for i in range(len(Q)):
            x = unit(x - T[i] * x.dot(T[i])); y = np.cross(T[i], x); L += np.linalg.norm(Q[i] - Q[i - 1]) if i else 0; rr = np.full(k + 1, R[i]); h = Q[i][1]
            if s == 0 and flare: rr = rr * (1 + flare * np.exp(-h * 1.6)) * (1 + (butt * np.exp(-h * .42) * np.clip(np.cos(a * 5 + 1.) , 0, 1) ** 1.5 if butt else 0) + .07 * np.sin(a * 3 + h))
            dr = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; V.append(Q[i] + dr * rr[:, None]); N.append(dr); U.append(np.stack([a / (2 * np.pi) * tw, np.full(k + 1, L / vt)], 1)); C.append(np.tile([min(1, .45 + h / 2.5), 0, min(1, max(0, h / H)) ** 1.5, 1.], (k + 1, 1)))
            if i: o = base + (i - 1) * (k + 1); F += [[o + j, o + j + k + 1, o + j + 1] for j in range(k)] + [[o + j + 1, o + j + k + 1, o + j + k + 2] for j in range(k)]
        base += len(Q) * (k + 1)
    v, f = np.concatenate(V), np.array(F); return dict(mat='bark', v=v, n=np.concatenate(N), uv=np.concatenate(U), c=np.concatenate(C), f=f[:, [0, 2, 1]])
def merge(a, b):
    a['uv'] = a['uv'] + [0, 100.]; n = len(a['v']); return dict(mat='tree', **{q: np.concatenate([a[q], b[q]]) for q in ('v', 'n', 'uv', 'c')}, f=np.concatenate([a['f'], b['f'] + n]))
def cards(rng, B, D, size, cell, ctr, rad, H, sph=.75, cross=True, bend=.18, lit=1., seg=2): # cartes de feuillage courbées, normales de couronne
    n = len(B); D = unit(D); s = np.cross(D, UP) + rng.normal(0, .45, (n, 3)); s = unit(s - D * (s * D).sum(1, keepdims=True)); m = np.cross(s, D); Vs, Ns, Us, Cs, F = [], [], [], [], []; base = 0; q0 = cellq(cell); hue = rng.random(n); fl = rng.random(n)
    for c in range(2 if cross else 1):
        S, M = (s, m) if c == 0 else (m, -s); g = np.array([[x, y] for y in np.linspace(0, 1, seg + 1) for x in (-.5, .5)]); z = -bend * g[:, 1] ** 2; q = len(g); V = B[:, None] + size[:, None, None] * (g[None, :, 0:1] * S[:, None] + g[None, :, 1:2] * D[:, None] + z[None, :, None] * M[:, None]); W = V.reshape(-1, 3)
        o = unit((W - ctr) / rad); fn = np.repeat(M, q, 0); fn = np.where((fn * o).sum(1, keepdims=True) < 0, -fn, fn); Ns.append(unit(o * sph + fn * (1 - sph))); Vs.append(W); Us.append(np.tile(q0 + np.stack([.004 + (g[:, 0] + .5) * .242, .246 - g[:, 1] * .242], 1), (n, 1))); dep = np.linalg.norm((W - ctr) / rad, axis=1); ao = np.clip(.30 + .70 * np.clip((dep - .30) / .62, 0, 1) ** 1.2, 0, 1) * np.clip(.72 + .28 * (W[:, 1] - ctr[1]) / rad[1] + .15, .5, 1); Cs.append(np.stack([ao * lit, np.repeat(fl, q) * np.tile(g[:, 1] * .8 + .2, n), np.clip(W[:, 1] / H, 0, 1) ** 1.5, np.repeat(hue, q)], 1)); k = np.arange(n)[:, None, None] * q + base; F.append((np.array([f for i in range(seg) for f in ([2 * i, 2 * i + 1, 2 * i + 2], [2 * i + 1, 2 * i + 3, 2 * i + 2])])[None] + k).reshape(-1, 3)); base += n * q
    return dict(mat='leaf', v=np.concatenate(Vs), n=np.concatenate(Ns), uv=np.concatenate(Us), c=np.concatenate(Cs), f=np.concatenate(F))
def ell(c, r, lumps=9, fill=.35):
    c, r = np.array(c, float), np.array(r, float)
    def f(rng, n):
        L = unit(rng.normal(size=(lumps, 3))) * [1, .85, 1]; L[:, 1] = np.abs(L[:, 1]) * .9 - .25; k = rng.integers(0, lumps, n); p = L[k] * .62 + unit(rng.normal(size=(n, 3))) * rng.random((n, 1)) ** (1 / 3) * .46; g = rng.random(n) < fill; p[g] = unit(rng.normal(size=(g.sum(), 3))) * rng.random((g.sum(), 1)) ** (1 / 2.2) * .9; return c + p * r
    return f
def tree(name, seed, H, trunk_h, c, r, cell, size, ncard, natt=1000, tip=.014, base=.26, step=.5, kill=1.0, lumps=9, lean=.25, flare=.7, butt=0, vt=1.0, grav=0., droop=0., sides=9, sph=.72, infl=4.5, fill=.35):
    rng = np.random.default_rng(seed); k = max(3, int(trunk_h / step)); t = np.linspace(0, 1, k); w = np.cumsum(rng.normal(0, lean * step * .22, (k, 2)), 0); T = np.stack([w[:, 0], t * trunk_h - .35, w[:, 1]], 1); T[0, [0, 2]] = 0; P, par = grow(rng, T, ell(c, r, lumps, fill), natt, step, infl, kill, grav=grav); R, kids = radii(P, par, tip, base=base); ctr, rad = np.array(c, float) - [0, r[1] * .25, 0], np.array(r, float) * 1.08; Dn = unit(P - P[np.maximum(par, 0)] + 1e-6); th = np.sort(R[R > 0])[int(len(R) * .72)]; J = np.where((R <= max(th, tip * 1.01)) & (P[:, 1] > trunk_h * .75))[0]; out = []
    for lod, (nc, sc, rm, sd) in enumerate(((int(ncard * 1.3), .84, .022, sides), (int(ncard * .36), 1.42, .07, 4))):
        j = rng.choice(J, nc, replace=len(J) < nc); d = unit(Dn[j] * .8 + unit(P[j] - ctr) * .8 + rng.normal(0, .55, (nc, 3)) + UP * (.10 - droop)); B = P[j] - d * size * sc * .30 + rng.normal(0, .12, (nc, 3)); out.append(write(name + '_%d' % lod, [merge(tubes(P, par, R, rm, sd, flare, vt, butt, rng, H), cards(rng, B, d, size * sc * rng.uniform(.8, 1.2, nc), cell, ctr, rad, H, sph, cross=True, seg=2 - lod))]))
    return name, out
def spruce(name, seed, H, base, w0, cell=3):
    rng = np.random.default_rng(seed); out = []
    for lod, (dy, nb, seg) in enumerate(((.42, 7, 3), (.95, 5, 2))):
        P = np.stack([np.cumsum(rng.normal(0, .012, 18)), np.linspace(-.3, H, 18), np.cumsum(rng.normal(0, .012, 18))], 1); R = base * (1 - np.linspace(0, 1, 18)) ** .85 + .015; bark = tubes(P, np.arange(-1, 17), R, .001, 8 if lod == 0 else 5, .5, 1.0, H=H); V, N, U, C, F = [], [], [], [], []; b = 0; y = H * .10
        while y < H * .985:
            t = y / H; L = (w0 * (1 - t) ** .82 + .22) * (1 if t > .16 else .72); a0 = rng.random() * 6.28; k = nb if t < .8 else nb - 2
            for i in range(k):
                a = a0 + i * 2 * np.pi / k + rng.normal(0, .16); l = L * rng.uniform(.80, 1.12); d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); w = l * (.40 if lod == 0 else .62) + .12; up = .32 - .62 * (1 - t); hue = rng.random(); fl = rng.random(); y1 = y + rng.normal(0, dy * .25)
                for q in range(seg + 1):
                    f = q / seg; p = np.array([0, y1, 0]) + d * l * f * (1 - .10 * f) + UP * l * (up * f - .30 * f * f * (1.15 - t))
                    for side in (-1, 0, 1): v = p + s * side * w * (1 - .15 * f) - UP * abs(side) * w * .38; V.append(v); N.append(unit(d * .55 + UP * .75 + s * side * .35)); U.append(cellq(cell) + [.125 + side * .121, .246 - f * .242]); dep = f * .8 + .2; C.append([np.clip(.22 + .78 * dep ** 1.1, 0, 1) * (.78 + .22 * t), fl * f, t ** 1.5, hue])
                    if q: o = b + (q - 1) * 3; F += [[o, o + 1, o + 3], [o + 1, o + 4, o + 3], [o + 1, o + 2, o + 4], [o + 2, o + 5, o + 4]]
                b += (seg + 1) * 3
            y += dy * (1.05 - .55 * t) * rng.uniform(.85, 1.15)
        out.append(write(name + '_%d' % lod, [merge(bark, dict(mat='leaf', v=np.array(V), n=np.array(N), uv=np.array(U), c=np.array(C), f=np.array(F)))]))
    return name, out
def fronds(rng, org, n, L, w, cell, up0, up1, sag, seg, vfold=.35, H=1., hub=.05, col=1.):
    V, N, U, C, F = [], [], [], [], []; b = 0; q0 = cellq(cell)
    for i in range(n):
        a = i * 2.39996 + rng.normal(0, .12); f0 = i / max(1, n - 1); e = up0 + (up1 - up0) * f0 + rng.normal(0, .07); d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); l = L * rng.uniform(.84, 1.1); p = org + d * hub; dirv = unit(d * np.cos(e) + UP * np.sin(e)); hue = rng.random(); fl = rng.random()
        for q in range(seg + 1):
            t = q / seg; nr = unit(np.cross(s, dirv)); nr = nr if nr[1] > 0 else -nr
            for side in (-1, 0, 1): V.append(p + s * side * w * l * .5 - nr * abs(side) * w * l * vfold * .5); N.append(unit(nr + s * side * .4 + UP * .35)); U.append(q0 + [.125 + side * .121, .247 - t * .244]); C.append([col * np.clip(.45 + .55 * min(1, t * 2.2), 0, 1) * (.72 + .28 * (1 - f0)), fl * t, np.clip(p[1] / H, 0, 1) ** 1.5 * .8 + .2 * t, hue])
            if q: o = b + (q - 1) * 3; F += [[o, o + 1, o + 3], [o + 1, o + 4, o + 3], [o + 1, o + 2, o + 4], [o + 2, o + 5, o + 4]]
            p = p + dirv * l / seg; dirv = unit(dirv - UP * sag / seg * (1 + t))
        b += (seg + 1) * 3
    return dict(mat='leaf', v=np.array(V), n=np.array(N), uv=np.array(U), c=np.array(C), f=np.array(F))
def palm(name, seed, H):
    rng = np.random.default_rng(seed); out = []; a = rng.random() * 6.28; t = np.linspace(0, 1, 14); lean = H * rng.uniform(.10, .24); P = np.stack([np.cos(a) * lean * t ** 1.8, t * H - .3, np.sin(a) * lean * t ** 1.8], 1); R = .17 * (1 - .32 * t) + .10 * np.exp(-t * 14)
    for lod, (n, seg, sd) in enumerate(((26, 6, 9), (17, 3, 5))): out.append(write(name + '_%d' % lod, [merge(tubes(P, np.arange(-1, 13), R, .001, sd, .2, 1.0, H=H), fronds(rng, P[-1] + [0, -.05, 0], n, 3.7, .36 if lod == 0 else .46, 4, -.55, 1.25, 1.75, seg, .5, H))]))
    return name, out
def cactus(name, seed, H):
    rng = np.random.default_rng(seed); out = []
    for lod, k in enumerate((24, 10)):
        S = []
        def col(Q, r0):
            n = len(Q); a = np.linspace(0, 2 * np.pi, k + 1); T = unit(np.gradient(Q, axis=0)); x = unit(np.cross(T[0], [0, .1, 1.])); V, N, U, C, F = [], [], [], [], []
            for i in range(n):
                x = unit(x - T[i] * x.dot(T[i])); y = np.cross(T[i], x); u = i / (n - 1); r = r0 * (.80 + .2 * np.sin(np.pi * min(1, u * 1.3))) * np.sqrt(max(0, 1 - max(0, (u - .90) / .10) ** 2)) ; rib = 1 + (.11 * np.cos(a * 12) if lod == 0 else 0); dr = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; V.append(Q[i] + dr * np.broadcast_to(r * rib, (k + 1,))[:, None]); N.append(unit(dr * (.3 if u > .97 else 1) + T[i] * (.95 if u > .93 else 0))); U.append(np.stack([a * 1.91, np.full(k + 1, 300 + u * H)], 1)); C.append(np.stack([np.clip(.5 + .5 * np.cos(a * 12), 0, 1) if lod == 0 else np.full(k + 1, .6), np.zeros(k + 1), np.zeros(k + 1), np.ones(k + 1)], 1))
                if i: o = (i - 1) * (k + 1); F += [[o + j, o + j + 1, o + j + k + 1] for j in range(k)] + [[o + j + 1, o + j + k + 2, o + j + k + 1] for j in range(k)]
            S.append(dict(v=np.concatenate(V), n=np.concatenate(N), uv=np.concatenate(U), c=np.concatenate(C), f=np.array(F)))
        rng = np.random.default_rng(seed); m = 22 if lod == 0 else 8; t = np.linspace(0, 1, m); col(np.stack([.06 * np.sin(t * 3), t * H - .2, 0 * t], 1), .27)
        for i in range(rng.integers(2, 5)): a = rng.random() * 6.28; h0 = H * rng.uniform(.32, .55); L = H * rng.uniform(.22, .42); d = np.array([np.cos(a), 0, np.sin(a)]); w = rng.uniform(.55, .8); n = 16 if lod == 0 else 6; u = np.linspace(0, 1, n); g = np.clip(u * 3, 0, 1); Q = np.array([0, h0, 0]) + d * (w * np.sin(g * np.pi / 2))[:, None] + UP * (w * .8 * (1 - np.cos(g * np.pi / 2)) + np.clip(u - 1 / 3, 0, 1) * 1.5 * L)[:, None]; col(Q, .175)
        b = 0; M = dict(mat='tree', v=[], n=[], uv=[], c=[], f=[])
        for s in S: [M[q].append(s[q]) for q in ('v', 'n', 'uv', 'c')]; M['f'].append(s['f'] + b); b += len(s['v'])
        out.append(write(name + '_%d' % lod, [{q: (np.concatenate(M[q]) if q != 'mat' else 'tree') for q in M}]))
    return name, out
def bush(name, seed, r, h, cell, n, size, sph=.8):
    rng = np.random.default_rng(seed); out = []
    for lod, (k, sc) in enumerate(((n, 1.), (max(4, int(n * .36)), 1.5))): d = unit(rng.normal(size=(k, 3)) * [1, .75, 1] + [0, .55, 0]); d[:, 1] = np.abs(d[:, 1]); B = d * [r * .35, h * .25, r * .35] * rng.uniform(.3, 1, (k, 1)); out.append(write(name + '_%d' % lod, [cards(rng, B, d + UP * .35, size * sc * rng.uniform(.8, 1.2, k), cell, np.array([0, h * .25, 0]), np.array([r, h, r]), h * 3, sph)]))
    return name, out
def plant(name, seed, n, L, w, cell, a, b, sag, seg): rng = np.random.default_rng(seed); return name, [write(name + '_0', [fronds(rng, np.zeros(3), n, L, w, cell, a, b, sag, seg, .25, L)]), write(name + '_1', [fronds(rng, np.zeros(3), max(5, n // 2), L, w * 1.35, cell, a, b, sag, 2, .25, L)])]
def n3(P, f, s): r = np.random.default_rng(s).random(4096) * 2 - 1; q = P * f + 100; i = np.floor(q).astype(int); d = q - i; w = d * d * (3 - 2 * d); h = lambda a, b, c: r[((i[:, 0] + a) * 73 + (i[:, 1] + b) * 179 + (i[:, 2] + c) * 283) % 4096]; l = lambda a, b, t: a + (b - a) * t; return l(l(l(h(0, 0, 0), h(1, 0, 0), w[:, 0]), l(h(0, 1, 0), h(1, 1, 0), w[:, 0]), w[:, 1]), l(l(h(0, 0, 1), h(1, 0, 1), w[:, 0]), l(h(0, 1, 1), h(1, 1, 1), w[:, 0]), w[:, 1]), w[:, 2])
def ico(sub):
    p = (1 + 5 ** .5) / 2; V = [unit(np.array(v, float)) for v in [(-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1)]]; F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(sub):
        M, G = {}, []
        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in M: M[k] = len(V); V.append(unit(V[a] + V[b]))
            return M[k]
        for a, b, c in F: x, y, z = mid(a, b), mid(b, c), mid(c, a); G += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        F = G
    return np.array(V), np.array(F)
def boulder(name, seed, dim, cuts, ang, rnd, subs=(4, 2)):
    out = []
    for lod, sub in enumerate(subs):
        V, F = ico(sub); r = np.random.default_rng(seed)
        for _ in range(cuts): d = unit(r.normal(size=3)); lim = r.uniform(1 - ang, .97); t = V @ d; V = V - np.outer(np.maximum(0, t - lim) * (1 - rnd), d)
        e = unit(V); V = V + e * (.10 * n3(V, 1.9, seed) + .05 * n3(V, 4.3, seed + 1) + .022 * n3(V, 9.5, seed + 2))[:, None]; V = V * np.array(dim); V[:, 1] = np.maximum(V[:, 1], -dim[1] * .45) + dim[1] * .22; N = normals(V, F); ao = np.clip(.45 + .55 * np.clip(V[:, 1] / (dim[1] * .7), 0, 1) + .25 * N[:, 1], .3, 1); out.append(write(name + '_%d' % lod, [dict(mat='rock', v=V, n=N, uv=V[:, [0, 2]], c=np.stack([ao, 0 * ao, 0 * ao, ao * 0 + 1], 1), f=F)]))
    return name, out
JOBS = [(tree, ('oak', 3, 13, 3.4, (0, 8.4, 0), (6.2, 4.9, 6.2), 0, 1.75, 620)), (tree, ('oakb', 11, 10.5, 2.6, (.6, 6.6, 0), (5.2, 4.0, 4.8), 0, 1.6, 480)), (tree, ('birch', 5, 15, 4.6, (0, 9.6, 0), (2.7, 5.6, 2.7), 1, 1.35, 430, 750, .010, .15, .45, .8, 8, .18, .3, 0, 1.0, .12, .45)), (tree, ('maple', 8, 12, 2.9, (0, 7.6, 0), (5.1, 4.8, 5.1), 2, 1.55, 560)), (tree, ('mapleb', 21, 15, 4.0, (0, 9.8, 0), (4.6, 5.8, 4.6), 2, 1.6, 580)),
        (tree, ('kapok', 13, 36, 21, (0, 29.5, 0), (13, 5.4, 13), 5, 3.6, 640, 900, .03, .85, 1.1, 2.2, 12, .16, .5, 1.5, 1.6, .05, 0., 14, .78, 10.)), (tree, ('jungle', 17, 19, 7.5, (0, 13.2, 0), (6.6, 5.4, 6.6), 5, 2.4, 560, 900, .018, .34, .6, 1.2, 9, .3, .8, .4, 1.0)), (tree, ('pin', 19, 13.5, 8.2, (0, 11.6, 0), (6.0, 1.9, 6.0), 14, 1.7, 460, 800, .014, .30, .5, .95, 11, .5, .4, 0, 1.0, .15)), (tree, ('acacia', 23, 7.5, 2.6, (0, 6.3, 0), (5.2, 1.15, 5.2), 8, 1.35, 400, 700, .012, .22, .4, .8, 9, .5, .4, 0, 1.0, .1)),
        (spruce, ('spruce', 1, 19, .30, 3.5)), (spruce, ('spruceb', 2, 12.5, .22, 2.7)), (palm, ('palm', 4, 10.5)), (palm, ('palmb', 9, 7.4)), (cactus, ('cactus', 6, 6.2)), (cactus, ('cactusb', 15, 4.0)), (bush, ('bush', 7, 1.0, 1.1, 9, 40, .82)), (bush, ('dry', 8, .7, .7, 10, 9, .95, .4)), (plant, ('fern', 5, 13, 1.25, .62, 7, 1.15, .45, 1.5, 4)), (plant, ('banana', 6, 9, 2.7, .42, 6, 1.35, .75, 1.45, 5)), (tree, ('dead', 31, 9.5, 3.0, (0, 6.4, 0), (4.4, 3.6, 4.4), 10, .9, 3, 420, .012, .24, .5, 1.2, 7, .5, .7)),
        (boulder, ('rocka', 1, (1.25, .85, 1.0), 26, .42, 0.)), (boulder, ('rockb', 2, (1.0, 1.15, .9), 20, .40, .15)), (boulder, ('rockc', 3, (1.7, .62, 1.3), 30, .45, 0.)), (boulder, ('galet', 4, (1.1, .75, 1.0), 9, .25, .7)), (boulder, ('caillou', 5, (1.2, .8, 1.), 10, .4, .2, (1, 1)))]
def run(j): return j[0](*j[1])
if __name__ == '__main__':
    with ProcessPoolExecutor(10) as ex:
        for n, t in ex.map(run, JOBS): print(n, t, end='  ')
