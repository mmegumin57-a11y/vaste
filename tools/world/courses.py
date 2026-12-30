# Tracés des courses : trajectoire idéale (extérieur-corde-extérieur), couloirs, portiques, panneaux de virage, barrières.
# Sortie : game/assets/world/courses.json (centimètres). Lancer : python tools/world/courses.py
import json, math, heapq, sys, os
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
W = 'game/assets/world/'
R = {r['id']: r for r in json.load(open(W + 'roads.json', encoding='utf8'))}; V = json.load(open(W + 'ville.json', encoding='utf8')); M = json.load(open(W + 'monuments.json', encoding='utf8'))
H = np.fromfile(W + 'height_lo.bin', '<u2').reshape(3072, 3072).astype(np.float64) / 65535 * 1600 - 310
LAC = np.kron(np.fromfile(W + 'lake.bin', 'u1').reshape(768, 768), np.ones((4, 4), 'u1'))
def haut(x, z):
    u = np.clip((np.asarray(x) + 6144) / 4, 0, 3070.999); v = np.clip((np.asarray(z) + 6144) / 4, 0, 3070.999); i = u.astype(int); j = v.astype(int); a = u - i; b = v - j
    return (H[j, i] * (1 - a) + H[j, i + 1] * a) * (1 - b) + (H[j + 1, i] * (1 - a) + H[j + 1, i + 1] * a) * b
def lisse(P, pas, boucle=False):
    P = np.array(P, float); Q = np.vstack([P, P[:1]]) if boucle else P; d = np.linalg.norm(np.diff(Q, axis=0), axis=1); ok = np.r_[True, d > 1e-3]; Q = Q[ok]; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; n = max(4, int(round(s[-1] / pas))); t = np.linspace(0, s[-1], n + 1)[:-1] if boucle else np.linspace(0, s[-1], n + 1)
    return np.stack([np.interp(t, s, Q[:, k]) for k in range(Q.shape[1])], 1)
def normales(P, boucle):
    a = np.roll(P, 1, 0); b = np.roll(P, -1, 0)
    if not boucle: a[0] = P[0]; b[-1] = P[-1]
    d = (b - a)[:, [0, 2]]; d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9; return np.stack([-d[:, 1], d[:, 0]], 1), d  # droite, avant
def ligne(P, demi, boucle): # trajectoire de courbure minimale dans le couloir (moindres carrés bornés, ensemble actif, pas réel de la trajectoire)
    n = len(P); N, _ = normales(P, boucle); C = P[:, [0, 2]]; I = np.arange(n); D2 = np.zeros((n, n)); D2[I, I] = -2; D2[I, (I + 1) % n] = 1; D2[I, (I - 1) % n] = 1; fixe = np.zeros(n, int); e = np.zeros(n)
    if not boucle: D2[0] = 0; D2[-1] = 0
    for tour in range(5):
        X = C + N * e[:, None]; ds = np.linalg.norm(np.roll(X, -1, 0) - np.roll(X, 1, 0), axis=1) / 2; ds = np.clip(np.convolve(np.r_[ds[-2:], ds, ds[:2]], np.ones(5) / 5, 'valid'), 1.2, 9)
        if not boucle: ds[:2] = 4; ds[-2:] = 4
        L = D2 * ((4 / ds) ** 1.75)[:, None]; Q = L.T @ L; K = (Q * np.outer(N[:, 0], N[:, 0]) + Q * np.outer(N[:, 1], N[:, 1])) + np.eye(n) * 2e-5; r = -(N[:, 0] * (Q @ C[:, 0]) + N[:, 1] * (Q @ C[:, 1])); e0 = e.copy()
        if not boucle: K[0, 0] += 10; K[-1, -1] += 10
        for it in range(25):
            F = fixe == 0; b = np.where(F, 0, fixe * demi); x = b.copy(); x[F] = np.linalg.solve(K[np.ix_(F, F)], r[F] - K[np.ix_(F, ~F)] @ b[~F]) if F.any() else 0
            new = fixe.copy(); new[F & (x > demi)] = 1; new[F & (x < -demi)] = -1; g = K @ x - r; new[(fixe == 1) & (g > 1e-7)] = 0; new[(fixe == -1) & (g < -1e-7)] = 0; e = np.clip(x, -demi, demi)
            if (new != fixe).sum() < 2: break
            fixe = new
        if tour: e = .5 * (e + e0)
    k = np.array([1, 2, 3, 2, 1]) / 9.0; return np.clip(np.convolve(np.r_[e[-2:], e, e[:2]] if boucle else np.r_[e[[0, 0]], e, e[[-1, -1]]], k, 'valid'), -demi, demi)
def rayon(P, boucle, k=3):
    a = np.roll(P, k, 0); b = np.roll(P, -k, 0)
    if not boucle: a[:k] = P[0]; b[-k:] = P[-1]
    u = (P - a)[:, [0, 2]]; w = (b - P)[:, [0, 2]]; an = np.arctan2(u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0], (u * w).sum(1)); return an / (np.linalg.norm(u, axis=1) + 1e-6) # courbure signée (+ = vers la droite)
# --- ville
NO = np.array(V['nodes'], float); ADJ = {}
for a, b, w, nm, *un in V['edges']:
    l = math.dist(NO[a], NO[b]); ADJ.setdefault(a, []).append((b, l, w)); ADJ.setdefault(b, []).append((a, l + (1e6 if un else 0), w))
OKN = np.array(sorted(ADJ))
def noeud(x, z): return int(OKN[np.argmin(((NO[OKN, :2] - [x, z]) ** 2).sum(1))])
def plus_court(a, b):
    D = {a: 0}; P = {}; Q = [(0, a)]
    while Q:
        d, u = heapq.heappop(Q)
        if u == b: break
        if d > D[u]: continue
        for v, l, w in ADJ[u]:
            if d + l < D.get(v, 1e18): D[v] = d + l; P[v] = u; heapq.heappush(Q, (d + l, v))
    r = [b]
    while r[-1] != a: r.append(P[r[-1]])
    return r[::-1]
def larg(a, b): return next(w for v, l, w in ADJ[a] if v == b)
def ville(wps, boucle=False):
    ns = []; w2 = [noeud(*p) for p in wps]; w2 += [w2[0]] if boucle else []
    for a, b in zip(w2, w2[1:]): s = plus_court(a, b); ns += s if not ns else s[1:]
    if boucle: ns = ns[:-1]
    n = len(ns); pts = []; dem = []; bar = []; use = set(); y = V['y']
    for i in range(n if boucle else n - 1): use.add(frozenset((ns[i], ns[(i + 1) % n])))
    for i, k in enumerate(ns):
        p = NO[k, :2]; av = i > 0 or boucle; ap = i < n - 1 or boucle
        if not (av and ap): pts.append([*p]); dem.append(larg(k, ns[i + 1] if ap else ns[i - 1]) / 2 - 2.2); continue
        a = ns[i - 1]; b = ns[(i + 1) % n]; u = p - NO[a, :2]; v = NO[b, :2] - p; lu = np.linalg.norm(u); lv = np.linalg.norm(v); u /= lu; v /= lv; wa = larg(a, k); wb = larg(k, b); an = abs(math.atan2(u[0] * v[1] - u[1] * v[0], u @ v)); de = min(wa, wb) / 2 - 2.2
        if an < .12: pts.append([*p]); dem.append(de)
        else:
            t = min((wa + wb) / 2 * .5 * min(an / 1.2, 1.25) + 9, lu * .48, lv * .48)
            for s in np.linspace(0, 1, 9): q = (1 - s) ** 2 * (p - u * t) + 2 * s * (1 - s) * p + s * s * (p + v * t); pts.append([*q]); dem.append(max(2.2, de - 1.2))
        wm = max(wa, wb)
        for m, l, w in ADJ[k]:
            if frozenset((k, m)) in use or l % 1e6 < 24: continue
            l = l % 1e6
            d = NO[m, :2] - p; d /= np.linalg.norm(d); bar.append((p, d, wm / 2 + 4.0, l * .6, w + 3.4))
    P = np.array([[x, y, z, d] for (x, z), d in zip(pts, dem)]); Q = lisse(P, 2, boucle); B2 = []
    for p, d, d0, d1, w in bar: # la barrière recule jusqu'à dégager le couloir, sinon elle se raccourcit
        t = np.array([-d[1], d[0]]); mieux = None
        for k in np.arange(d0, max(d1, d0 + .1), 1.5):
            c = p + d * k; u = np.linspace(-w / 2, w / 2, 21); S = c + t * u[:, None]; di = (np.linalg.norm(S[:, None] - Q[None, :, [0, 2]], axis=2) - Q[None, :, 3]).min(1); ok = di > 3.0
            if ok.all(): mieux = (c, w); break
            if ok.sum() > 7 and (mieux is None or ok.sum() * w / 21 > mieux[1]): v = u[ok]; mieux = (p + d * k + t * (v.min() + v.max()) / 2, float(v.max() - v.min()))
        if mieux: c, w2 = mieux; B2.append([c[0], y + .02, c[1], math.atan2(-d[0], -d[1]), w2])
    return P, B2
# --- mer : A* avec marge
def mer(ctrl, boucle=True, marge=5, fond=1.7):
    nav = (-H[::2, ::2] > fond) & (LAC[::2, ::2] == 0); cl = nav.astype(int); E = nav.copy()
    for _ in range(12):
        F = E.copy(); F[1:] &= E[:-1]; F[:-1] &= E[1:]; F[:, 1:] &= E[:, :-1]; F[:, :-1] &= E[:, 1:]; E = F; cl += E
    c = lambda x, z: (int((z + 6144) / 8), int((x + 6144) / 8)); K = ctrl + ctrl[:1] if boucle else ctrl; out = []
    for p, q in zip(K, K[1:]):
        A = c(*p); B = c(*q); D = {A: 0}; P = {}; Q = [(0, A)]
        while Q:
            f, u = heapq.heappop(Q)
            if u == B: break
            for dj in (-1, 0, 1):
                for di in (-1, 0, 1):
                    v = (u[0] + dj, u[1] + di)
                    if v == u or not (0 <= v[0] < 1536 and 0 <= v[1] < 1536) or cl[v] < 2: continue
                    g = D[u] + math.hypot(dj, di) * (1 + max(0, marge - cl[v]) * 1.5)
                    if g < D.get(v, 1e18): D[v] = g; P[v] = u; heapq.heappush(Q, (g + math.dist(v, B), v))
        r = [B]
        while r[-1] != A: r.append(P[r[-1]])
        out += r[::-1][:-1]
    P = np.array([[i * 8 - 6140, 0, j * 8 - 6140] for j, i in out], float); P = lisse(P, 6, boucle)
    for it in range(400):
        Q = P + .5 * ((np.roll(P, 4, 0) + np.roll(P, -4, 0)) / 2 - P)
        if not boucle: Q[:4] = P[:4]; Q[-4:] = P[-4:]
        ii = ((Q[:, 2] + 6144) / 8).astype(int); jj = ((Q[:, 0] + 6144) / 8).astype(int); ok = cl[ii, jj] >= 4; P[ok] = Q[ok]
    return lisse(P, 4, boucle)
def rom(C, boucle, pas=4):
    C = np.array(C, float); n = len(C); o = []
    for i in range(n if boucle else n - 1):
        g = lambda k: C[k % n] if boucle else C[min(max(k, 0), n - 1)]; a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.linspace(0, 1, 40, endpoint=False): o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not boucle: o.append(C[-1])
    return lisse(o, pas, boucle)
def canyon(): # suit le fond du canyon puis la côte
    A = (int((-900 + 6144) / 8), int((1850 + 6144) / 8)); B = (int((-880 + 6144) / 8), int((3640 + 6144) / 8)); h = H[::2, ::2]; D = {A: 0}; P = {}; Q = [(0, A)]
    while Q:
        f, u = heapq.heappop(Q)
        if u == B: break
        if f > D[u]: continue
        for dj, di in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            v = (u[0] + dj, u[1] + di); g = D[u] + math.hypot(dj, di) * (1 + (max(h[v], 0) / 22) ** 2.2)
            if g < D.get(v, 1e18): D[v] = g; P[v] = u; heapq.heappush(Q, (g, v))
    r = [B]
    while r[-1] != A: r.append(P[r[-1]])
    c = np.array([[i * 8 - 6140, 0, j * 8 - 6140] for j, i in r[::-1]], float); c = np.vstack([c, [[3760, 0, -700], [3800, 0, -350], [3790, 0, 60], [3770, 0, 420], [3700, 0, 760]]]); c = lisse(c, 8)
    for _ in range(160): c[1:-1] = c[1:-1] * .5 + .25 * (c[:-2] + c[2:])
    P2 = lisse(c, 4); y = np.maximum(haut(P2[:, 0], P2[:, 2]), 0)
    for _ in range(6): y = np.maximum(y, .5 * (np.roll(y, 5) + np.roll(y, -5)))
    k = np.ones(31) / 31; y = np.max(np.lib.stride_tricks.sliding_window_view(np.pad(y, 15, 'edge'), 31), 1); y = np.convolve(np.pad(y, 15, 'edge'), k, 'valid'); P2[:, 1] = y + 13; return P2
def route(i, a=0, b=None, inv=False): r = R[i]; p = [q[:3] + [r['w'] / 2 - 1.35] for q in r['p']][a:b]; return p[::-1] if inv else p
def milieu(i): return int(np.argmax([q[1] for q in R[i]['p']]))
S = {}; ci = route('circuit')[:-1]; k0 = min(range(len(ci)), key=lambda i: math.dist(ci[i][:3], M['grille'])); ci = ci[k0:] + ci[:k0]
def ajoute(i, P, boucle, dep=0, fin=0, bar=(), gen='route', pas_porte=0, larg_=None): S[i] = dict(P=np.array(P, float), b=boucle, dep=dep, fin=fin, bar=list(bar), gen=gen, pp=pas_porte)
ajoute('cala', ci, True); ajoute('formule', ci, True)
P, ba = ville([(520, 2340), (680, 2340), (930, 2338), (930, 2587), (930, 2811), (810, 2811), (624, 2587), (430, 2587), (-60, 2587), (-60, 2360), (300, 2345)], True); ajoute('nuit', P, True, bar=ba)
P, ba = ville([(430, 2463), (680, 2463), (680, 2703), (552, 2703), (552, 2587), (430, 2587)], True); ajoute('kart', P, True, bar=ba)
P, ba = ville([(-60, 2360), (300, 2345)]); ajoute('royale', route('pont') + [list(q) for q in P[1:]], False, 20, 62, [b for b in ba])
P, ba = ville([(500, 2338), (1171, 2338)]); ajoute('corniche', [list(q) for q in P] + route('cote'), False, 22, 14, [b for b in ba])
ajoute('cratere', route('cratere'), False, 20, 12); km = milieu('col'); ajoute('couronne', route('col', km), False, 20, 14); ajoute('dunes', route('piste_desert'), False, 20, 28); ajoute('erables', route('piste_dorees'), False, 20, 14)
pj = route('piste_jungle'); ajoute('lianes', pj[:int(len(pj) * .58)], False, 20, 14); ajoute('brumes', route('lac') + route('academie')[1:30], False, 20, 30); ajoute('selene', route('balcon'), False, 20, 14)
ajoute('regate', rom([(2170, 0, 3090), (2400, 0, 3104), (2540, 0, 3034), (2680, 0, 2996), (2820, 0, 3034), (2930, 0, 3070), (3030, 0, 3076), (3130, 0, 3066), (3222, 0, 3100), (3262, 0, 3230), (3110, 0, 3330), (2830, 0, 3330), (2700, 0, 3450), (2610, 0, 3580), (2440, 0, 3620), (2230, 0, 3490), (2040, 0, 3320), (1975, 0, 3200), (2030, 0, 3096)], True), True, gen='mer')
# entre l'enceinte du château et les quatre pitons, au-dessus des ponts
ajoute('ciel', rom([(-1700, 135, -60), (-2030, 120, 150), (-2330, 145, 210), (-2570, 185, 168), (-2900, 192, 182), (-3178, 196, -80), (-3192, 196, -420), (-2970, 200, -672), (-2650, 190, -708), (-2330, 165, -620), (-2060, 130, -560), (-1840, 125, -330)], True), True, gen='air'); ajoute('canyon', canyon(), False, 20, 14, gen='air')
# --- V3
na = route('nacre'); na = na[:-1] if math.dist(na[0][:3], na[-1][:3]) < 2 else na; ajoute('nacre', na, True); ajoute('nacre_nuit', na, True)
ajoute('pyramides', route('pyramides')[:-36], False, 16, 14) # le bout de la route sert à freiner
PI_ = json.load(open('build/v4/pistes.json'))['bleue']; ajoute('schuss', [[q[0], q[1] + .1, q[2], PI_['l'] / 2 - 8] for q in PI_['p']][3:-2], False, 14, 9)
a = np.array(M['piste']['a']); b = np.array(M['piste']['b']); u = (b - a) / np.linalg.norm(b - a); ajoute('duel', [[*(a + u * 20), 9], [*(b - u * 10), 9]], False, 12, 82)
O = {}; ims = {}
SEG = [(np.array([q[:3] for q in r['p']], float), r['w'] / 2) for r in R.values()]
def libre(x, y, z, Q=None, marge=.9): # hors de toute chaussée proche (même hauteur) et de la trajectoire
    for A, dw in SEG:
        a, c = A[:-1], A[1:]; m = (np.abs(a[:, 0] - x) < 40) & (np.abs(a[:, 2] - z) < 40) & (np.abs(a[:, 1] - y) < 4)
        if not m.any(): continue
        a, c = a[m][:, [0, 2]], c[m][:, [0, 2]]; d = c - a; t = np.clip(((np.array([x, z]) - a) * d).sum(1) / np.maximum((d * d).sum(1), 1e-6), 0, 1); q = a + d * t[:, None]
        if np.hypot(q[:, 0] - x, q[:, 1] - z).min() < dw + marge: return False
    return Q is None or np.hypot(Q[:, 0] - x, Q[:, 2] - z)[np.abs(Q[:, 1] - y) < 4].min(initial=99) > 2.7
for i, s in S.items():
    P = lisse(s['P'], 4, s['b']); n = len(P); g = s['gen']; b = s['b']
    if g == 'route': de = np.maximum(P[:, 3], 1.4); serre = np.clip((np.abs(rayon(P, b)) - 1 / 30) / (1 / 12 - 1 / 30), 0, 1); serre = np.array([serre[max(0, k_ - 5):k_ + 6].max() for k_ in range(n)]); de = np.maximum(de - .9 * serre, 1.4); e = ligne(P, de, b) if i != 'duel' else np.zeros(n)
    else: de = np.full(n, 12.0 if g == 'mer' else 16.0); e = np.zeros(n)
    N, D = normales(P, b); Q = P[:, :3].copy(); Q[:, 0] += N[:, 0] * e; Q[:, 2] += N[:, 1] * e
    cc = rayon(P, b); L = float(np.linalg.norm(np.diff(np.vstack([Q, Q[:1]]) if b else Q, axis=0), axis=1).sum()); pan = []; fre = []; k = 0
    if g == 'route' and i != 'duel': # panneaux à chevrons à l'extérieur des virages serrés
        seuil = 1 / 75.0; act = np.abs(cc) > seuil; j = 0
        while j < n:
            if not act[j]: j += 1; continue
            f = j
            while f < n - 1 and (act[f] or act[min(f + 1, n - 1)]) and np.sign(cc[f]) == np.sign(cc[j]): f += 1
            if (f - j) * 4 >= 10 or abs(cc[j:f + 1]).max() > 1 / 30:
                sg = np.sign(cc[j:f + 1].sum()); r = abs(cc[j:f + 1]).max(); m = (j + f) // 2; a0 = max(j - 1, m - 5); a1 = min(f + 2, m + 6)
                for q in range(a0, a1, 2):
                    q2 = min(q, n - 1); w = de[q2] + 1.35 + 2.3; x = P[q2, 0] - N[q2, 0] * sg * w; z = P[q2, 2] - N[q2, 1] * sg * w; pan.append([x, P[q2, 1], z, math.atan2(D[q2, 0], D[q2, 1]) + sg * .45, sg])
                if r > 1 / 55:
                    for dd in (150, 100, 50):
                        q = j - dd // 4
                        if (b or q > s['dep'] + 6) and not any(math.dist(P[q % n, :3], t[:3]) < 14 for t in fre): q %= n; w = de[q] + 1.35 + 1.6; fre.append([P[q, 0] - N[q, 0] * sg * w, P[q, 1], P[q, 2] - N[q, 1] * sg * w, math.atan2(D[q, 0], D[q, 1]), dd])
            j = f + 1
    dep = s['dep']; fin = 0 if b else n - 1 - s['fin']; por = []
    if g == 'route' and i != 'duel': st = 175 if not b else max(60, n // 3); por = [q for q in range(dep + st, (n if b else fin) - 60, st)]
    elif g == 'mer': por = list(range(45, n - 10, 45))
    elif g == 'air': por = list(range(60, (n if b else fin) - 30, 62 if i == 'ciel' else 50))
    if g == 'mer': fo = np.array([[(-haut(Q[:, 0] + dx, Q[:, 2] + dz)).min() for dx in (-14, 0, 14)] for dz in (-14, 0, 14)]); print('   fond mini', round(float(fo.min()), 1), 'm à 14 m près', [Q[k][[0, 2]].round().tolist() for k in range(0, n, 3) if haut(Q[k, 0], Q[k, 2]) > -2][:6])
    if g == 'air': cl = Q[:, 1] - np.maximum(haut(Q[:, 0], Q[:, 2]), 0); print('   garde au sol', i, round(cl.min(), 1), 'pente max', round(np.degrees(np.arctan(np.abs(np.diff(Q[:, 1])).max() / 4)), 1))
    r_ = lambda A, f=100: [int(round(v * f)) for v in np.asarray(A).ravel()]
    pan = [q for q in pan if libre(q[0], q[1], q[2], Q)]; fre = [q for q in fre if libre(q[0], q[1], q[2], Q)]
    O[i] = dict(p=r_(Q), e=r_(e, 10), w=r_(de, 10), b=int(b), d=dep, f=fin, L=round(L), g=g, por=por, pan=[r_(q) for q in pan], fre=[r_(q[:4]) + [q[4]] for q in fre], bar=[r_(q) for q in s['bar']])
    print(f"{i:9s} {g:5s} {'boucle' if b else 'sprint'} {L:6.0f} m, {n} points, virage mini {1 / max(np.abs(rayon(Q, b)).max(), 1e-6):5.0f} m, {len(pan)} chevrons, {len(fre)} panneaux, {len(por)} portiques, {len(s['bar'])} barrières")
json.dump(O, open(W + 'courses.json', 'w'), separators=(',', ':')); print('courses.json', os.path.getsize(W + 'courses.json') // 1_024, 'Ko')
from PIL import Image, ImageDraw
I = Image.open('build/course_plan.png').convert('RGB') if os.path.exists('build/course_plan.png') else Image.new('RGB', (1500, 1500), (30, 34, 40)); d = ImageDraw.Draw(I); f = 1500 / 12288; col = [(255, 60, 60), (60, 255, 90), (90, 200, 255), (255, 230, 60), (255, 120, 255), (255, 160, 40)]
for k, (i, o) in enumerate(O.items()): p = np.array(o['p']).reshape(-1, 3) / 100; d.line([((x + 6144) * f, (z + 6144) * f) for x, y, z in p], fill=col[k % 6], width=3); q = p[o['d']]; d.text(((q[0] + 6144) * f + 6, (q[2] + 6144) * f), i, fill=(255, 255, 255)); d.ellipse([(q[0] + 6144) * f - 4, (q[2] + 6144) * f - 4, (q[0] + 6144) * f + 4, (q[2] + 6144) * f + 4], fill=(255, 255, 255))
I.save('build/courses.png')
