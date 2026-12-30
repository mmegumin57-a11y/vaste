# V3, étape 1 : nouveau relief et nouvelles routes. Part toujours de la V2 corrigée (build/v4/base, build/v4/h4096_base.f32), donc relançable.
# Écrit build/v4/h4096_relief.f32, build/v4/w/roads.json, build/v4/neuf_relief.u8 (zones refaites), build/v4/bio.npy (régions) et build/v4/routes_relief.json (routes ajoutées) ; voies.py y ajoute ensuite l'autoroute, les liaisons et les pistes.
import json, math, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')); sys.path.insert(0, 'tools/world/v3')
from bruit import bruit, dedans, dist, edt, fbm, spline, ss
from sites import ABYSSE, CHATEAU, CAPITALE, ILE, PERCHOIRS, SITES, TERRASSES
M = 6144; H0 = np.fromfile('build/v4/h4096_base.f32', np.float32).reshape(M, M); S0 = np.fromfile('build/v4/base/height_hi.bin', np.uint16).reshape(M, M) / 65535 * 1600 - 310; H = H0.copy().astype(np.float64); BIO = {}; NEUF = np.zeros((M, M), np.uint8); L = []; log = lambda s: print('  ' + s)
R0 = {r['id']: r for r in json.load(open('build/v4/roads_base.json', encoding='utf8'))}; RF = {r['id']: r for r in json.load(open('build/v4/base/roads.json', encoding='utf8'))}
from replis import couper
for r in R0.values(): couper(r)
OC = np.fromfile('build/v4/occupe.u8', np.uint8).reshape(3072, 3072) > 0; rm = np.zeros((3072, 3072), bool)
for r in RF.values():
    for a, b in zip(r['p'][:-1], r['p'][1:]):
        for t in (0, .5): rm[int((a[2] + (b[2] - a[2]) * t + 6144) / 4), int((a[0] + (b[0] - a[0]) * t + 6144) / 4)] = True
c_ = 'build/v4/cache_dist.npy'; DO, DR = np.load(c_) if os.path.exists(c_) else (edt(OC), edt(rm)); np.save(c_, np.stack([DO, DR])) # distances aux objets et aux routes de la V2 (m)
def fen(x0, x1, z0, z1): i0, i1, j0, j1 = [int(np.clip((v + 6144) // 2, 0, M)) for v in (x0, x1, z0, z1)]; X, Z = np.meshgrid(np.arange(i0, i1) * 2. - 6144, np.arange(j0, j1) * 2. - 6144); return np.s_[j0:j1, i0:i1], X, Z
def agr(A, s): j, i = s; u = np.clip(np.arange(i.start, i.stop) / 2, 0, 3070.99); v = np.clip(np.arange(j.start, j.stop) / 2, 0, 3070.99); a, b = u.astype(int), v.astype(int); u, v = (u - a)[None], (v - b)[:, None]; g = lambda q, p: A[np.ix_(b + q, a + p)]; return (g(0, 0) * (1 - u) + g(0, 1) * u) * (1 - v) + (g(1, 0) * (1 - u) + g(1, 1) * u) * v
def flou(a, r):
    for ax in (0, 1):
        for _ in range(2): c = np.cumsum(np.concatenate([np.repeat(np.take(a, [0], ax), r + 1, ax), a, np.repeat(np.take(a, [-1], ax), r, ax)], ax), ax); n = a.shape[ax]; a = (np.take(c, range(2 * r + 1, 2 * r + 1 + n), ax) - np.take(c, range(0, n), ax)) / (2 * r + 1) if False else (np.take(c, np.arange(n) + 2 * r, ax) - np.take(c, np.arange(n) - 0, ax) + 0 * a) / (2 * r)
    return a
def route(id, nom, t, w, P, **k): L.append(dict(id=id, name=nom, t=t, w=w, p=[[round(float(v), 2) for v in p[:3]] + [str(p[3]) if len(p) > 3 else ''] for p in P], **k))
def sol(x, z): u, v = (x + 6144) / 2, (z + 6144) / 2; i, j = int(u), int(v); a, b = u - i, v - j; return float((H[j, i] * (1 - a) + H[j, i + 1] * a) * (1 - b) + (H[j + 1, i] * (1 - a) + H[j + 1, i + 1] * a) * b)
def profil(P, pente=.09, fin=None, lis=9): # altitude d'une route posée sur le relief : sol lissé, pente limitée, extrémités imposées
    P = np.asarray(P, float); y = np.array([sol(a, b) for a, b in P[:, [0, -1]]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, [0, -1]], axis=0).T))]; f = fin or (y[0], y[-1])
    y[0], y[-1] = (f[0] if f[0] is not None else y[0]), (f[1] if f[1] is not None else y[-1]); e0, e1 = y[0], y[-1]
    for _ in range(60):
        q = np.pad(y, lis, 'edge'); y = np.convolve(q, np.ones(2 * lis + 1) / (2 * lis + 1), 'valid') * .5 + y * .5; y = np.minimum(np.maximum(y, np.maximum(e0 - pente * s, e1 - pente * (s[-1] - s))), np.minimum(e0 + pente * s, e1 + pente * (s[-1] - s)))
        for _ in range(3):
            for i in range(1, len(y)): y[i] = np.clip(y[i], y[i - 1] - pente * (s[i] - s[i - 1]), y[i - 1] + pente * (s[i] - s[i - 1]))
            for i in range(len(y) - 2, -1, -1): y[i] = np.clip(y[i], y[i + 1] - pente * (s[i + 1] - s[i]), y[i + 1] + pente * (s[i + 1] - s[i]))
        y[0], y[-1] = e0, e1
    return np.stack([P[:, 0], y, P[:, -1]], 1)

# ---------- 1. l'île du grand prix, dans la baie devant la ville
J = json.load(open('tools/world/v3/circuit.json', encoding='utf8')); T = np.array([[ILE['x0'] + n, ILE['z0'] + e] for n, e in J['ne'][:-1] if True]); GP = spline(T, 4., True)
s, X, Z = fen(-1560, 1060, 2880, 4096); h = H[s]; m = (h > -4) & (np.abs(np.hypot((X + 560) / 335, (Z - 3230) / 400) - 1) < .22) & (X > -1010) & (X < -190) & (Z > 2985); mf = m * ss(-1000, -890, X + 30 * fbm(X / 60, Z / 60, 3, 23)) * ss(-190, -230, X) * ss(2985, 3030, Z); v = h.copy()
for ax in (0, 1): v = np.minimum(v, np.minimum(np.roll(v, 6, ax), np.roll(v, -6, ax)))
h = h + (np.minimum(h, np.minimum(v, -5.5)) - h) * mf # la fine crête de sable qui traçait un cercle dans la baie
r = np.hypot(X + 900, Z - 3700); h = np.where(r < 330, np.minimum(h, -7 - 6 * ss(150, 330, r)), h + np.minimum(0, -13 - h) * (1 - ss(330, 560, r)) * ss(-1, -5, h)); h = np.where((r >= 330) & (h > -5), np.minimum(h, np.maximum(-5, -13 + np.maximum(0, r - 330 + 26 * fbm(X / 60, Z / 60, 3, 21) + 8 * fbm(X / 17, Z / 17, 2, 22)) * 1.7)), h) # falaise de la jungle : pente rocheuse, pas une coupe au couteau
# l'îlot de jungle laisse la place à l'île ; plus loin, le fond remonte en pente douce au lieu d'une marche de 7 m
d = dist(GP, X, Z, 420); ins = dedans(GP, X, Z); n = 16 * fbm(X / 190, Z / 190, 3, 5) + 5 * fbm(X / 40, Z / 40, 2, 6); sud = ss(3420, 3700, Z); t = np.where(ins, np.maximum(d, 60), 0) + np.where(ins, 0, 78 + 62 * sud - d) + n # distance signée au rivage
bas = np.array([[ILE['x0'] + a, ILE['z0'] + b] for a, b in ILE['bassin']]); db = dist(np.vstack([bas, bas[:1]]), X, Z, 260); ib = dedans(bas, X, Z); port = np.where(ib, db, -db); ch = dist([[ILE['x0'] + a, ILE['z0'] + b] for a, b in ILE['chenal']], X, Z, 200); port = np.maximum(port, 19 - ch); pad = np.array([[ILE['x0'] + a, ILE['z0'] + b] for a, b in ILE['paddock']]); dp = dist(np.vstack([pad, pad[:1]]), X, Z, 300); t = np.maximum(t, np.where(dedans(pad, X, Z), dp, -dp) + 30); AC = spline([[ILE['x0'] + a, ILE['z0'] + b] for a, b in ILE['acces']], 5.); t = np.maximum(t, np.where(X < 850, 46 + 9 * fbm(X / 70, Z / 70, 3, 7) - dist(AC, X, Z, 200), -400)) # de la terre des deux côtés de la digue : elle enfermait un trou d'eau au milieu de l'île
t = np.where(port > -40, np.minimum(t, -port), t); plage = ss(3500, 3750, Z) * ss(500, 100, X) * (port < -40); y0 = ILE['y']; terre = np.where(t > 0, y0 * (1 - plage * ss(46, 0, t) * .75), np.maximum(y0 + t * np.where(plage > .3, .13, .95), -400)); terre = np.where((t <= 0) & (plage > .3), y0 * .25 + t * .10, terre); terre = np.where(t < -45, terre + (t + 45) * 2.2, terre)
ph = ss(858, 900, X) * ss(3380, 3420, Z); g = np.maximum(h, terre); H[s] = np.where(S0[s] > .5, np.where(X > 840, np.maximum(H0[s], np.where(t > 0, terre, -99)), g), g); L_ILE = (t > -2) & (H[s] > -1) & (X < 850); BIO['ile'] = (s, L_ILE); NEUF[s] |= (np.abs(H[s] - H0[s]) > .05).astype(np.uint8); log('île du grand prix : %.2f km², tour de %d m' % (L_ILE.sum() * 4e-6, sum(math.dist(a, b) for a, b in zip(GP[:-1], GP[1:]))))
route('nacre', 'Circuit de l’Île de Nacre', 'track', 14, [[x, y0 + .45, z] for x, z in GP], v3=1)
A = spline([[ILE['x0'] + a, ILE['z0'] + b] for a, b in ILE['acces']], 5.); P0 = min(RF['phare']['p'], key=lambda q: math.dist((q[0], q[2]), A[0])); A = np.vstack([[P0[0], P0[2]], A[1:]]); y = y0 + .4 + (P0[1] - y0 - .4) * ss(120, 0, np.arange(len(A)) * 5.); route('nacre_acces', 'Digue de Nacre', 'road', 9.5, np.stack([A[:, 0], y, A[:, 1]], 1), v3=1)

# ---------- 2. le désert : côte avancée, mer de dunes, plateau des pyramides, grand canyon
s, X, Z = fen(1380, 4096, -1960, 1560); h = H[s]; av = h.copy(); w = ss(1330, 1000, Z) * ss(-560, -260, Z); cx = 3560 + 400 * w + 34 * fbm(Z / 260, Z * 0 + 3.3, 4, 31); t = cx - X + 26 * fbm(X / 120, Z / 120, 3, 33); g = np.where(t > 0, 2 + 96 * ss(0, 300, t) ** .8, 2 + t * .10); g = np.maximum(np.where(t > -400, g, -99), h); h = h + (g - h) * ss(.0, .5, w) * ss(3260, 3470, X) * ss(8, 60, agr(DO, s)); BIO['desert'] = (s, (w > .02 + .10 * np.maximum(0, fbm(X / 90, Z / 90, 3, 36))) & (t > -6) & (X > 3400 + 75 * fbm(X / 150, Z / 150, 4, 35)) & (h > -1)) # bord irrégulier : une limite droite se voyait dans le sable
do, dr = agr(DO, s), agr(DR, s); lib = ss(34, 100, do) * ss(38, 130, dr)
u = (X * .93 + Z * .37 + 150 * fbm(X / 620, Z / 620, 3, 51) + 26 * fbm(X / 150, Z / 150, 2, 52)) / 285; f = u - np.floor(u); a = 1 - (2 * f - 1) ** 2; a = np.where(f < .78, (f / .78) ** 1.35, 1 - ss(0, 1, (f - .78) / .22)); amp = 30 + 44 * np.clip(.5 + 1.1 * fbm(X / 540, Z / 540, 2, 53), 0, 1); amp *= np.clip(.55 + .9 * bruit(X / 210, Z / 330, 54), .22, 1.15); D = amp * a + 1.4 * fbm(X / 34, Z / 90, 2, 55)
z1 = ss(2620, 2760, X) * ss(190, 330, Z) * ss(1180, 1010, Z) * np.where(X < 3500, 1, 1); base = np.minimum(flou(h, 45), 116); T2 = base * .55 + 48 + D; k = z1 * lib * ss(0, 160, cx - X); h = h * (1 - k) + T2 * k; log('dunes : crêtes à %.0f m' % h[k > .9].max())
px0, px1, pz0, pz1 = TERRASSES['pyramides']; e = np.maximum(np.maximum(px0 - X, X - px1), np.maximum(pz0 - Z, Z - pz1)); e = np.where(e > 0, np.hypot(np.maximum(0, np.maximum(px0 - X, X - px1)), np.maximum(0, np.maximum(pz0 - Z, Z - pz1))), e); k = ss(130, 0, e) * ss(20, 70, dr) * (1 - ss(60, 26, do) * (np.hypot(X - 2262, Z - 1206) < 200)); yp = TERRASSES['y_pyramides'] + .08 * fbm(X / 70, Z / 70, 3, 61); h = h * (1 - k) + yp * k
xs = np.arange(1700, 3800, 12.); CA = np.stack([xs, -760 + 190 * np.sin(xs / 350 + .6) + 85 * np.sin(xs / 141 + 1.3) + .10 * (xs - 2600)], 1); d, _, sc = dist(CA, X, Z, 1100, True); d1 = d + 62 * fbm(X / 170, Z / 170, 3, 71) + 20 * fbm(X / 46, Z / 46, 3, 72); d1 = np.maximum(d1, d * .55); d2 = d1 * 1.0
pr = np.interp(d2, [0, 20, 30, 62, 74, 108, 118, 152, 164, 206, 217, 262, 272, 330, 560, 850], [-4, -4, 1.5, 6, 34, 41, 78, 85, 122, 129, 160, 166, 186, 190, 60, -60]); q = ss(2650, 2790, X) * ss(3600, 3380, X) * ss(26, 120, dr); hc = np.where(d2 < 272, np.minimum(pr, np.maximum(h, 190)), np.maximum(h, pr)); hc += np.where((d2 > 62), 2.2 * fbm(X / 28, Z / 28, 3, 73), 0)
for bx, bz, br, bh in ((2860, -640, 40, 128), (3120, -590, 52, 160), (3330, -760, 36, 122), (3010, -742, 26, 92)): e = np.hypot(X - bx, Z - bz) + 12 * fbm(X / 40, Z / 40, 3, 74); hc = np.maximum(hc, np.interp(e, [0, br * .72, br * .82, br, br * 1.1, br * 1.5, br * 1.62, br * 2.6], [bh, bh - 1, bh * .72, bh * .70, bh * .40, bh * .36, 8, -9]))
h = h * (1 - q) + hc * q
# embouchure : rives irrégulières en pente, pas une bande droite
tq = np.maximum(0, d - (20 + 26 * ss(3400, 3560, X) + 26 * fbm(X / 60, Z / 60, 3, 75) + 9 * fbm(X / 16, Z / 16, 2, 76))); te = ss(3390, 3490, X + 34 * fbm(X / 40, Z / 40, 3, 77)) * ss(200, 130, d); h = h + (np.minimum(h, -4 + tq * .22 + tq * tq * .004) - h) * te; log('grand canyon : bord à %.0f m, fond à %.0f m' % (h[(q > .9) & (d2 > 280) & (d2 < 320)].mean(), h[(q > .9)].min())); H[s] = h; NEUF[s] |= (np.abs(h - av) > .05).astype(np.uint8)

# ---------- 3. le piton du château du lac
cx, cz = CHATEAU['c']; s, X, Z = fen(cx - 760, cx + 760, cz - 760, cz + 760); r = np.hypot(X - cx, Z - cz); an = np.arctan2(Z - cz, X - cx); n = 15 * fbm(np.cos(an) * 5 + 9, np.sin(an) * 5 + 9, 4, 81) + 7 * fbm(X / 22, Z / 22, 3, 82); av = H[s].copy(); lit = np.minimum(H[s], 22.5) * (r < 300) + H[s] * (r >= 300); y1, y2 = CHATEAU['y1'], CHATEAU['y2']; k = ss(CHATEAU['r2'] - 2, CHATEAU['r2'] + 14, r); g = np.where(r < CHATEAU['r2'] + 20, y2 * (1 - k) + y1 * k, y1); fa = np.interp(r + n * ss(CHATEAU['r1'] - 4, CHATEAU['r1'] + 24, r), [0, CHATEAU['r1'], CHATEAU['r1'] + 9, CHATEAU['r1'] + 30, CHATEAU['r1'] + 40, CHATEAU['r1'] + 64, CHATEAU['r1'] + 78, CHATEAU['r1'] + 104, CHATEAU['r1'] + 150, CHATEAU['r1'] + 230], [y1, y1, y1 - 20, 60, 45, 39, 27, 22, 17, -40]); g = np.where(r > CHATEAU['r1'], fa, g); H[s] = np.where(r < CHATEAU['r1'] + 230, np.maximum(g, lit if False else np.where(r < 300, -99, H[s])), H[s])
for px, pz, pr_, py in CHATEAU['pitons']: q = np.hypot(X - px, Z - pz) + 9 * fbm(X / 26, Z / 26, 4, 84); H[s] = np.maximum(H[s], np.interp(q, [0, pr_, pr_ + 10, pr_ + 26, pr_ + 44, pr_ + 70, pr_ + 170], [py, py, py - 18, 40, 25, 15, -60]))
NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8); m = r < CHATEAU['r1'] + 6; NEUF[s] |= (m * 2).astype(np.uint8)
def rampe(): # du bout de la digue à la cour haute : une montée autour du piton, la ville basse, puis la rampe de la cour
    lac = R0['lac']; P = [p for p in lac['p'] if math.hypot(p[0] - cx, p[2] - cz) > CHATEAU['porte'] or p[3] != 'causeway' if len(p) > 3]; lac['p'] = P; e = P[-1]; a0 = math.atan2(e[2] - cz, e[0] - cx); r0 = math.hypot(e[0] - cx, e[2] - cz); O = [(e[0], e[1], e[2])]; N = 260; t1 = CHATEAU['tour1']; y0 = e[1]
    for i in range(1, N + 1): t = i / N; a = a0 + t * t1 * 2 * math.pi; y = min(y1, y0 + (y1 - y0) * (t / .9)); rr = CHATEAU['r1'] + np.interp(y, [31, 48, 64, 80, 90, 96], [74, 40, 27, 8, 3, -4]); rr = r0 + (rr - r0) * ss(0, .13, t); rr += (CHATEAU['r1'] - 34 - rr) * ss(.84, 1, t); O.append((cx + rr * math.cos(a), y, cz + rr * math.sin(a)))
    a1 = a0 + t1 * 2 * math.pi; r3 = CHATEAU['r1'] - 34; N = 200; r4 = CHATEAU['r2'] + 34; t2 = CHATEAU['tour2']
    # la fin de la première rampe arrive à r1 + 2 : raccord vers le boulevard de la ville basse
    for i in range(1, N + 1): t = i / N; a = a1 + t * t2 * 2 * math.pi; rr = r3 + (r4 - r3) * ss(.0, .30, t) - 62 * ss(.85, 1, t); O.append((cx + rr * math.cos(a), y1 + (y2 - y1) * float(np.mean(np.clip((t + np.linspace(-.05, .05, 11) - .08) / .72, 0, 1))), cz + rr * math.sin(a)))
    return spline(np.array(O)[::3], 4.)
P = rampe(); route('academie', 'Rampe de l’Académie', 'road', 9, P, v3=1); log('château : cour à %d m, rampe de %d m' % (y2, sum(math.dist(a, b) for a, b in zip(P[:-1], P[1:]))))

# ---------- 4. la capitale : ville basse en pente douce autour de l'ancienne enceinte
cx, cz = CAPITALE['c']; s, X, Z = fen(cx - 700, cx + 700, cz - 700, cz + 700); r = np.hypot(X - cx, Z - cz); av = H[s].copy(); cone = CAPITALE['y'] - (r - 250) * CAPITALE['pente']; k = ss(CAPITALE['r'] + 95, CAPITALE['r'] + 12, r); dr = agr(DR, s); k = k * (1 - ss(62, 40, np.abs(X - cx)) * (Z > cz) * ss(345, 325, r)); g = np.where(r > 252, H[s] * (1 - k) + cone * k, H[s]); H[s] = np.where((r > CAPITALE['r'] - 6), H[s] + (g - H[s]) * ss(14, 46, dr), g); NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8) | ((r > 256) & (r < CAPITALE['r'] + 10)) * np.uint8(2)

# ---------- 5. le domaine skiable
from sites import SKI
import montagne
s, X, Z = fen(-2700, 520, -4096, -1960); av = H[s].copy(); H[s], cir, rp = montagne.massif(X, Z, av, agr(DR, s), SKI)
for _ in range(2): q = H[s]; q[1:-1, 1:-1] = (4 * q[1:-1, 1:-1] + q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:]) / 8
vx0, vx1, vz0, vz1 = SKI['village']; e = np.hypot(np.maximum(0, np.maximum(vx0 - X, X - vx1)), np.maximum(0, np.maximum(vz0 - Z, Z - vz1))); k2 = ss(40, 0, e); H[s] = H[s] * (1 - k2) + SKI['bas'] * k2; PI_ = {}
k3 = ss(-150, -118, X) * ss(vx0 + 12, vx0 - 6, X) * ss(vz0 - 170, vz0 - 90, Z) * ss(vz1 + 70, vz1 + 20, Z); H[s] = np.maximum(H[s], H[s] * (1 - k3) + (SKI['bas'] - .4) * k3) # l'ancien ravin, coincé entre la place du village et le pied de la montagne, est comblé
for nom, d in SKI['pistes'].items():
    C = np.array(d['p'], float); P = spline(C, 6.); y = np.array([sol(a, b) for a, b in P]); sq = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; f = sq / sq[-1]; y0_, y1_ = y[0], d.get('bas', SKI['y'] + .6); lin = y0_ + (y1_ - y0_) * (f * 1.12 - .12 * f ** 2 if False else f); q = np.pad(y, 14, 'edge'); lis = np.convolve(q, np.ones(29) / 29, 'valid'); y = lin * .25 + lis * .75; y[0], y[-1] = y0_, y1_
    for _ in range(40): y[1:-1] = y[1:-1] * .5 + .25 * (y[:-2] + y[2:])
    y = np.minimum.accumulate(y - .02 * f); P3 = np.stack([P[:, 0], y, P[:, 1]], 1); dd, yy, ab = dist(P3, X, Z, 90, True); w2 = d['l'] / 2; k = ss(w2 + 40, w2 - 2, dd); bosse = d.get('bosses', 0) * np.maximum(0, np.sin(ab / 26)) ** 3 * (dd < w2) * ss(60, 120, ab) * ss(sq[-1] - 40, sq[-1] - 160, ab); H[s] = H[s] * (1 - k) + (yy + bosse) * k; PI_[nom] = dict(d, p=[[round(float(v), 1) for v in p] for p in P3], L=round(float(sq[-1])), pente=round(float((y[0] - y[-1]) / sq[-1] * 100)))
    log('piste %s : %d m, pente moyenne %d %%, dénivelé %d m' % (nom, sq[-1], PI_[nom]['pente'], y[0] - y[-1]))
json.dump(PI_, open('build/v4/pistes.json', 'w')); c = min(RF['col']['p'], key=lambda q: math.dist((q[0], q[2]), SKI['route'][0])); C = np.array([[c[0], c[2]]] + SKI['route'][1:]); P = spline(C, 5.); iv = int(np.argmax(P[:, 1] < vz1 - 44)); P = np.vstack([profil(P[:iv + 1], .085, (c[1], SKI['bas'] + .12), 3)[:-1], np.c_[P[iv:, 0], np.full(len(P) - iv, SKI['bas'] + .12), P[iv:, 1]]]); # la rue du village est à plat, au ras des maisons
LA, EP, sens = montagne.lacets(H[s], X[0, 0], Z[0, 0], SKI, SKI['bas']); FIN = SKI['lacets'].get('fin', [])
if FIN: e = LA[-1]; q = spline(np.array([LA[-3][[0, 2]], e[[0, 2]]] + [list(v) for v in FIN]), 5.); q = q[np.argmin(np.hypot(q[:, 0] - e[0], q[:, 1] - e[2])) + 1:]; d = np.r_[0, np.cumsum(np.hypot(*np.diff(np.vstack([e[[0, 2]], q]), axis=0).T))][1:]; LA = np.vstack([LA, np.c_[q[:, 0], np.minimum(SKI['y'] + .3, e[1] + .08 * d), q[:, 1]]])
P = np.vstack([P[:-1], LA]); y = P[:, 1].copy()
for _ in range(12): y[1:-1] = .5 * y[1:-1] + .25 * (y[:-2] + y[2:])
P[:, 1] = y; H[s] = montagne.tailler(H[s], X, Z, P[len(P) - len(LA):], 9.5); H[s] = montagne.sans_lames(H[s], X, Z, P[len(P) - len(LA):]); route('cimes', 'Route des Cimes', 'road', 9.5, P, v3=1); lon = np.hypot(*np.diff(P[:, [0, 2]], axis=0).T).sum(); log('route des Cimes : %.0f m, %d épingles, arrivée %s sens %d' % (lon, len(EP), np.round(LA[-1], 1).tolist(), sens)); SKI['epingles'] = [[round(float(v), 1) for v in e] for e in EP]
# paroi au-dessus de la route du col : le raccord entre l'ancienne et la nouvelle montagne était une dalle lisse de 400 m ; couloirs, éperons et vires, sans toucher aux routes
h = H[s]; gz, gx = np.gradient(flou(h, 5), 2.); pe = np.hypot(gx, gz); lo = np.minimum(agr(DR, s), dist(P[:, [0, 2]], X, Z, 300)); mk = flou((pe > 1.05).astype(np.float32), 5) * ss(12, 44, lo) * ss(-1270, -1180, X) * ss(-735, -800, X) * ss(-2580, -2500, Z) * ss(-2240, -2285, Z)
qa = X * .975 + Z * .22 + 16 * fbm(X / 90, Z / 90, 3, 140); cou = lambda f, g, k_: np.maximum(0, 1 - np.abs(fbm(qa / f, Z / g, 3, k_)) / .30); re_ = 84 * cou(74, 620, 141) ** 1.4 + 34 * cou(27, 340, 142) ** 1.2 - 40 - 10 * fbm(X / 30, Z / 30, 3, 143); H[s] = h - mk * re_ + mk * 7 * np.sin(h / 8.5 + 4 * fbm(X / 70, Z / 70, 3, 144)); log('paroi sculptée : %.2f km²' % ((mk > .4).sum() * 4e-6)); del h, gx, gz, pe, lo, mk, qa, re_
NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8); BIO['ski'] = (s, (np.abs(H[s] - av) > .5) & (X < 110) & (H[s] > 2)); log('montagne : sommet %.0f m, pente médiane du cirque %.0f %%, neuf %.1f km²' % (H[s].max(), 100 * np.median(np.hypot(*np.gradient(H[s], 2.))[cir & ~rp]), (np.abs(H[s] - av) > .5).sum() * 4e-6))

# ---------- 5 ter. sept sommets reconnaissables et un glacier (sommets.py)
import sommets, os
if os.environ.get('AVANT'): H.astype(np.float32).tofile(os.environ['AVANT']) # pour essayer les sommets seuls
so_, mk_ = sommets.sommets(H, fen, agr, DO, DR, [([[float(v) for v in p[:3]] for p in r['p']], r['w'] / 2) for r in list(R0.values()) + L if any(-3500 < float(p[0]) < 100 and float(p[2]) < -1800 for p in r['p'])] + [(d['p'], d['l'] / 2) for d in PI_.values()], log); NEUF[so_] |= mk_.astype(np.uint8); BIO['sommets'] = (so_, mk_ & (H[so_] > 2)); del mk_
# ---------- 5 bis. la mer profonde
import abysse
s, X, Z = fen(1200, 4096, 2700, 4096); av = H[s].copy(); H[s] = abysse.mer(X, Z, av, ABYSSE); NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8); log('fosse : %.0f m, %.1f km² sous -100 m' % (H[s].min(), (H[s] < -100).sum() * 4e-6))
# ---------- 6. petites et grandes structures posées dans la nature : sol aplani
for q in SITES:
    x, z, r = q['x'], q['z'], q['r']; b = q.get('b', 26); s, X, Z = fen(x - r - b - 4, x + r + b + 4, z - r - b - 4, z + r + b + 4); d = np.hypot(X - x, Z - z); y = q.get('y') or float(np.median(H[s][d < r])) + q.get('dy', 0); q['y'] = round(y, 2); av = H[s].copy(); k = ss(r + b, r, d) * ss(5, 20, agr(DR, s)); H[s] = av * (1 - k) + y * k; NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8)
PER = []; F4 = H[::4, ::4]; O4 = np.minimum(DO, DR)[::2, ::2] if DO.shape[0] == 3072 else np.minimum(DO, DR)[::4, ::4]; N4 = NEUF[::4, ::4] > 0; g8 = np.arange(1536) * 8. - 6144
for nom, px, pz, r in PERCHOIRS: # la place la moins raide à moins de 380 m, loin des routes et de ce qui est déjà bâti
    n = int(r // 8) + 1; k = int(380 // 8); ic, jc = int((px + 6144) / 8), int((pz + 6144) / 8); best = None
    for j in range(max(n, jc - k), min(1535 - n, jc + k), 2):
        for i in range(max(n, ic - k), min(1535 - n, ic + k), 2):
            if O4[j, i] < r + 16 or N4[j - n:j + n + 1, i - n:i + n + 1].any(): continue
            w = F4[j - n:j + n + 1, i - n:i + n + 1]
            if w.min() < 6 or any(math.hypot(g8[i] - a, g8[j] - b) < r + c + 70 for _, a, b, c, _ in PER): continue
            s = w.max() - w.min() + .03 * math.hypot(g8[i] - px, g8[j] - pz)
            if best is None or s < best[0]: best = (s, g8[i], g8[j], float(w.mean()))
    if best is None: print('perchoir sans place', nom, px, pz); continue
    _, x, z, y = best; b = 26 + .55 * best[0]; s, X, Z = fen(x - r - b - 8, x + r + b + 8, z - r - b - 8, z + r + b + 8); q = np.hypot(X - x, Z - z) + 5 * fbm(X / 22, Z / 22, 3, 91); k2 = ss(r + b, r + 4, q) * ss(10, 26, np.minimum(agr(DO, s), agr(DR, s))); a = H[s].copy(); H[s] = a * (1 - k2) + y * k2; NEUF[s] |= (np.abs(H[s] - a) > .05).astype(np.uint8); PER.append((nom, float(x), float(z), r, round(y, 2)))
log('terrasses : %d' % len(PER)); json.dump(SITES, open('build/v4/sites.json', 'w'), ensure_ascii=False); json.dump(dict(ILE=ILE, CHATEAU=CHATEAU, CAPITALE=CAPITALE, TERRASSES=TERRASSES, SKI=SKI, SITES=SITES, PERCHOIRS=PER, ABYSSE=ABYSSE), open('build/v4/plan.json', 'w'))
# ---------- 7. routes du désert
from sites import ROUTES
for q in ROUTES:
    C = [list(p) for p in q['p']]; f = [None, None]
    for b, k in ((0, 'de'), (-1, 'vers')):
        if k in q: g = RF.get(q[k]) or next(r for r in L if r['id'] == q[k]); e = min(g['p'], key=lambda v: math.dist((v[0], v[2]), (C[b][0], C[b][-1]))); C[b] = [e[0], e[2]]; f[b] = e[1] - .02
    P = spline(np.array(C, float), 5.); P = profil(P, q.get('pente', .10), tuple(f), 6) if 'y' not in q else np.stack([P[:, 0], np.interp(np.linspace(0, 1, len(P)), *zip(*q['y'])), P[:, 1]], 1); route(q['id'], q['nom'], q['t'], q['w'], P, v3=1); y = P[:, 1]; log('%s : %d m, de %.0f à %.0f m' % (q['id'], 5 * len(P), y.min(), y.max()))
RIV_ = json.load(open('game/assets/world/river.json', encoding='utf8'))['p']
for n0, n1, fondu in ((340, 384, 0), (138, 168, 5), (229, 259, 5)): # la rivière butait contre une colline de 80 m sous l'autoroute, et contre deux remblais de la Piste des Moulins : une gorge l'ouvre, et la route passe en pont
    RV = RIV_[n0:n1]; rx, rz = [p[0] for p in RV], [p[2] for p in RV]; bo_ = 150 if not fondu else 70; s, X, Z = fen(min(rx) - bo_, max(rx) + bo_, min(rz) - (bo_ if fondu else 0), max(rz) + (bo_ if fondu else 0))
    dr_ = np.full(X.shape, 1e9); wy = np.zeros(X.shape); hw = np.zeros(X.shape); ix = np.zeros(X.shape)
    for k_, (a, b) in enumerate(zip(RV[:-1], RV[1:])):
        vx, vz = b[0] - a[0], b[2] - a[2]; t = ((X - a[0]) * vx + (Z - a[2]) * vz) / (vx * vx + vz * vz); ho_ = t if k_ in (0, len(RV) - 2) else np.clip(t, 0, 1); t = np.clip(t, 0, 1); d_ = np.hypot(X - a[0] - vx * t, Z - a[2] - vz * t); m = d_ < dr_; dr_[m] = d_[m]; wy[m] = (a[1] + (b[1] - a[1]) * t)[m]; hw[m] = (a[3] + (b[3] - a[3]) * t)[m]; ix[m] = (k_ + ho_)[m]
    av = H[s].copy(); e_ = dr_ - hw + 3 * fbm(X / 34, Z / 34, 3, 41); fond_ = wy - 3.1 + 3.6 * ss(-5, 2.5, e_) + 1.25 * np.maximum(0, e_ - 2.5) + .55 * np.maximum(0, e_ - 30) + 2.2 * fbm(X / 13, Z / 13, 2, 42) * ss(4, 14, e_)
    f_ = ss(0, fondu, ix) * ss(len(RV) - 1, len(RV) - 1 - fondu, ix) if fondu else 1.; H[s] = av + (np.minimum(av, fond_) - av) * f_; NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8)
    for r_ in R0.values():
        for q_ in r_['p']:
            i_ = int((float(q_[2]) + 6144) / 2), int((float(q_[0]) + 6144) / 2); u_ = i_[0] - s[0].start, i_[1] - s[1].start
            if 0 <= u_[0] < X.shape[0] and 0 <= u_[1] < X.shape[1] and av[u_] - H[i_] > .4 and float(q_[1]) - H[i_] > .4:
                if len(q_) > 3: q_[3] = q_[3] or 'bridge'
                else: q_.append('bridge')
    log('gorge : %.0f m creusés au plus' % (av - H[s]).max())
# ---------- 9. rivages : une plage basse passait de +1 à -0,8 m d'une case à l'autre, ce qui dessinait des dents de scie dans l'eau
def ext(A, f):
    for ax in (0, 1):
        for q in (1, 2, 1): A = f(A, f(np.roll(A, q, ax), np.roll(A, -q, ax)))
    return A
B_ = H.astype(np.float32); mx, mn = ext(B_, np.maximum), ext(B_, np.minimum); u = ((mx < 4.5) & (mn > -7) & (mx > .3) & (mn < -.3)).astype(np.float32); u[:8] = u[-8:] = 0; u[:, :8] = u[:, -8:] = 0; u = np.clip(flou(u, 3) * 1.6, 0, 1); tout = (np.s_[0:M], np.s_[0:M]); u *= ss(6, 22, agr(np.minimum(DO, DR), tout)); H = H + (flou(B_, 4) - H) * u; log('rivages adoucis : %.2f km²' % ((u > .5).sum() * 4e-6)); del B_, mx, mn, u
# pied des falaises dans la mer : éboulis raides sur une vingtaine de mètres. À pic en un seul point de la grille, le téléphone dessinait des marches d'escalier au ras de l'eau
mer4 = H[::2, ::2] < -.3; dm4 = edt(mer4); rt4 = np.zeros((3072, 3072), bool)
for q_ in R0.values():
    p_ = np.array([[float(v) for v in p[:3]] for p in q_['p']]); a_ = np.r_[0, np.cumsum(np.hypot(*np.diff(p_[:, [0, 2]], axis=0).T))]; e_ = np.arange(0, a_[-1], 3.); rt4[np.clip(((np.interp(e_, a_, p_[:, 2]) + 6144) / 4).astype(int), 0, 3071), np.clip(((np.interp(e_, a_, p_[:, 0]) + 6144) / 4).astype(int), 0, 3071)] = True
lb4 = np.minimum(np.minimum(DO, DR), edt(rt4)); n_ = 0
for j_ in range(0, M, 768):
    for i_ in range(0, M, 768):
        s_ = (np.s_[j_:j_ + 768], np.s_[i_:i_ + 768]); d_ = np.maximum(0, agr(dm4, s_) - 2); h_ = H[s_].astype(float); z_ = 1.5 + 1.7 * d_ + .05 * d_ * d_ + .7 * np.maximum(0, d_ - 13) ** 2
        if not ((h_ > z_ - 14) & (d_ < 70) & (h_ > 6)).any(): continue
        X_, Z_ = np.meshgrid(np.arange(i_, i_ + 768) * 2. - 6144, np.arange(j_, j_ + 768) * 2. - 6144); z_ = z_ + (12 * fbm(X_ / 30, Z_ / 30, 4, 150) + 5 * fbm(X_ / 9, Z_ / 9, 3, 151)) * ss(2, 12, d_); u_ = ss(9, 24, agr(lb4, s_)) * ss(6, 10, h_); g_ = h_ + (np.minimum(h_, np.maximum(z_, 1.)) - h_) * u_; n_ += (h_ - g_ > .5).sum(); H[s_] = g_
log('pieds de falaise : %.2f km²' % (n_ * 4e-6)); del mer4, dm4, rt4, lb4
# ---------- 10. citadelle : la crypte sous la terrasse de l'arbre et les douves autour de la vieille enceinte (constructions : vie.mjs)
cx, cz = CAPITALE['c']; s, X, Z = fen(cx - 300, cx + 300, cz - 300, cz + 300); r = np.hypot(X - cx, Z - cz); av = H[s].copy(); plein = ss(18, 22, np.maximum(np.abs(X - cx), (cz + 43 - Z) + 20)) # 0 sous l'avenue, qui reste sur la terre pleine
cr = 470.35 + (473.65 - 470.35) * ss(105.5, 113, r); H[s] = np.where(r < 114.6, av + (np.minimum(av, cr) - av) * plein, H[s]); do = ss(254.4, 257.6, r) * ss(273.4, 270.2, r); H[s] = np.where((r > 254) & (r < 274), H[s] + (np.minimum(H[s], 465.) - H[s]) * do, H[s]); NEUF[s] |= (np.abs(H[s] - av) > .05).astype(np.uint8); log('citadelle : %.0f m creusés au plus' % (av - H[s]).max())
# ---------- 11. les deux kilomètres ajoutés autour de l'ancienne carte partent de ses nouveaux bords
from etendre import fond
A_ = np.ones((M, M), bool); A_[1024:5120, 1024:5120] = False; H[A_] = fond(H[1024:5120, 1024:5120])[A_]; NEUF[A_] |= (np.abs(H - H0)[A_] > .05).astype(np.uint8); del A_
H = np.clip(H, -309, 1285); H.astype(np.float32).tofile('build/v4/h4096_relief.f32'); NEUF.tofile('build/v4/neuf_relief.u8'); np.save('build/v4/bio.npy', {k: (np.array([v[0][0].start, v[0][0].stop, v[0][1].start, v[0][1].stop]), v[1]) for k, v in BIO.items()}, allow_pickle=True)
for i_, b_ in (('plateau', -1), ('col', 0)): # la place du Soleil est plate : les routes qui s'y rejoignent arrivent à la même hauteur
    p0 = R0[i_]['p'][b_]; c0 = (float(p0[0]), float(p0[2]))
    for q_ in R0[i_]['p']: d_ = math.dist((float(q_[0]), float(q_[2])), c0); q_[1] = float(q_[1]) + (460.62 - float(q_[1])) * float(ss(46, 20, d_)) if d_ < 46 else q_[1]
json.dump(list(R0.values()), open('build/v4/w/roads.json', 'w', encoding='utf8'), ensure_ascii=False); json.dump(L, open('build/v4/routes_relief.json', 'w', encoding='utf8', newline='\n'), ensure_ascii=False, separators=(',', ':')); print('relief écrit : %.1f km² modifiés' % ((NEUF > 0).sum() * 4e-6))
