# Cherche les puits oubliés : creux fermés que les remblais des routes ont laissés dans le terrain, absents du relief naturel. python tools/world/verif_puits.py [dossier]
import heapq, os, sys; import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); N = 6144
def glisse(a, r, ax, f): # maximum ou minimum sur 2r+1 cases, par doublements
    a = np.moveaxis(a, ax, 0); n = 2 * r + 1; p = np.pad(a, ((r, r),) + ((0, 0),) * (a.ndim - 1), mode='edge'); w = 1
    while w * 2 <= n: p = f(p[:-w], p[w:]); w *= 2
    if w < n: p = f(p[:-(n - w)], p[n - w:])
    return np.moveaxis(p, 0, ax)
def ferme(h, r): return glisse(glisse(glisse(glisse(h, r, 0, np.maximum), r, 1, np.maximum), r, 0, np.minimum), r, 1, np.minimum)
def puits(h, nat, route, r=9, prof=.8): # renvoie [(cases, niveau de débordement, profondeur)]
    dn = ferme(nat, r) - nat; c = (ferme(h, r) - h) > prof + np.where(dn < .5, 0, dn); vu = np.zeros(h.shape, bool); L = []
    for j, i in zip(*np.nonzero(c)):
        if vu[j, i]: continue
        pile = [(j, i)]; vu[j, i] = True; K = []
        while pile:
            a, b = pile.pop(); K.append((a, b))
            for d, e in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                u, v = a + d, b + e
                if 0 <= u < N and 0 <= v < N and c[u, v] and not vu[u, v]: vu[u, v] = True; pile.append((u, v))
        if len(K) > 900: continue
        # chaque fond du creux : montée de l'eau jusqu'au niveau où elle s'échappe
        pris = set()
        for a, b in sorted(K, key=lambda q: h[q]):
            if (a, b) in pris or not (0 < a < N - 1 and 0 < b < N - 1) or h[a, b] > h[a - 1:a + 2, b - 1:b + 2].min(): continue
            f = [(h[a, b], a, b)]; fait = {(a, b)}; niv = fond = float(h[a, b]); ins = []
            while f and len(ins) < 1500:
                z, a, b = heapq.heappop(f)
                if z < niv - .3: break # l'eau redescend de l'autre côté : bord franchi
                niv = max(niv, float(z)); ins.append((a, b))
                for d, e in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    u, v = a + d, b + e
                    if 0 <= u < N and 0 <= v < N and (u, v) not in fait: fait.add((u, v)); heapq.heappush(f, (h[u, v], u, v))
            C = [q for q in ins if h[q] < niv]; pris.update(C)
            if niv - fond > prof and C and not any(route[q] for q in C): L.append((C, niv, niv - fond))
    return L
def combler(h, nat, route, exclus=()): # petits creux sans eau ; exclus : [(x, z, rayon)], douves et fossés voulus
    h = h.copy(); n = 0
    for C, niv, p in puits(h, nat, route, prof=.5):
        a = np.mean(C, 0) * 2 - 6144; fond = niv - p
        if len(C) > 400 or p > 4 or fond < .4 or abs(fond - 26) < .5 or any(np.hypot(a[1] - x, a[0] - z) < r for x, z, r in exclus): continue
        n += 1
        for q in C: h[q] = max(h[q], niv - .12)
    return h, n
def lire(d):
    f = lambda n: np.fromfile(d + n, np.float32); h = f('hfinal.f32').reshape(N, N); nat = f('h4096.f32').reshape(N, N); r = f('rdistf.f32'); m = int(round(r.size ** .5)); r = r.reshape(m, m)
    k = N // m; return h, nat, (np.kron(r, np.ones((k, k), np.float32)) if k > 1 else r) < 1.5
if __name__ == '__main__':
    if len(sys.argv) > 2: h, na, ro = lire(sys.argv[1]); g, n = combler(h, na, ro); print('comblés', n, 'reste', len(puits(g, na, ro, prof=.5)), 'autour du phare', h[(3511 + 6144) // 2, (942 + 6144) // 2], g[(3511 + 6144) // 2, (942 + 6144) // 2]); sys.exit()
    L = puits(*lire(sys.argv[1] if len(sys.argv) > 1 else 'build/v4/w/')); L.sort(key=lambda q: -q[2] * len(q[0])); print(f'puits oubliés : {len(L)}')
    for C, n, p in L[:25]: a = np.mean(C, 0); print(f'  {a[1] * 2 - 6144:.0f}, {a[0] * 2 - 6144:.0f} : {len(C) * 4} m², {p:.1f} m sous le bord ({n:.1f} m)')
