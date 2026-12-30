"""Terres nouvelles du monde de 12 km (terres.json). Part du relief de relief.py (h_vieux.f32, bio_vieux.npy, neuf_vieux.u8), prolonge l'ancienne côte là où rien n'est construit, écrit h4096_relief.f32, bio.npy, neuf_relief.u8 et terres.npy.
python tools/world/v3/terres.py [noms…]   (sans nom : toutes ; ONLY=1 : aperçu au pas de 8 m, build/v4/apercu.f32)"""
import json, os, subprocess, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')); sys.path.insert(0, 'tools/world/v3')
from bruit import bruit, dedans, dist, edt, fbm, ss
D = 'build/v4/'; M = 6144; T = json.load(open('tools/world/v3/terres.json', encoding='utf8'))
def smax(a, b, k): t = np.clip(.5 + .5 * (b - a) / k, 0, 1); return a + (b - a) * t + k * t * (1 - t)
def smin(a, b, k): return -smax(-a, -b, k)
def terrasse(h, s, k): q = h / s; f = np.floor(q); t = q - f; return (f + np.where(t < k, .12 * t / k, .12 + .88 * ss(k, 1, t))) * s
def crete(X, Z, e, n, s): # bruit en arêtes, 0 à 1
    t = 0; a = .5; w = 1.
    for k in range(n): v = (1 - np.abs(bruit(X / e, Z / e, s + k * 7)) * 1.6).clip(0, 1) ** 2 * w; t = t + a * v; w = np.clip(v * 1.8, 0, 1); a *= .5; e /= 2.07
    return t
def ligne(P, l, X, Z): # distance à une ligne de largeur variable, comptée depuis sa rive (négatif : dedans)
    d = np.full(X.shape, 1e9)
    for a, b, u, v in zip(P[:-1], P[1:], l[:-1], l[1:]): dx, dz = b[0] - a[0], b[1] - a[1]; t = np.clip(((X - a[0]) * dx + (Z - a[1]) * dz) / (dx * dx + dz * dz), 0, 1); d = np.minimum(d, np.hypot(X - a[0] - dx * t, Z - a[1] - dz * t) - (u + (v - u) * t))
    return d
def boucher(h, k): # prolonge h hors de k par moyennes de plus en plus larges
    A = [np.where(k, h, 0.).astype(np.float32)]; W = [k.astype(np.float32)]
    while min(A[-1].shape) > 3:
        a, w = A[-1], W[-1]; p = [(0, s % 2) for s in a.shape]; a, w = np.pad(a, p), np.pad(w, p); f = lambda q: q[::2, ::2] + q[1::2, ::2] + q[::2, 1::2] + q[1::2, 1::2]; A.append(f(a)); W.append(f(w)); s = np.maximum(W[-1], 1e-9); m = np.minimum(1, W[-1]); A[-1] = A[-1] / s * m; W[-1] = m
    r = A[-1] / np.maximum(W[-1], 1e-9)
    for a, w in zip(A[-2::-1], W[-2::-1]):
        n = [np.clip((np.arange(s) - .5) / 2, 0, q - 1) for s, q in zip(a.shape, r.shape)]; i, j = [np.minimum(q.astype(int), s - 2) if s > 1 else q.astype(int) * 0 for q, s in zip(n, r.shape)]; fi, fj = (n[0] - i)[:, None], (n[1] - j)[None]; i1, j1 = np.minimum(i + 1, r.shape[0] - 1), np.minimum(j + 1, r.shape[1] - 1)
        g = (r[i][:, j] * (1 - fj) + r[i][:, j1] * fj) * (1 - fi) + (r[i1][:, j] * (1 - fj) + r[i1][:, j1] * fj) * fi; r = a + g * (1 - np.minimum(w, 1))
    return r
def fenetre(t, pas): P = np.array(t['poly'] + [[x + a * (r + 60), z + b * (r + 60)] for x, z, r, y in t.get('iles', []) for a in (-1, 1) for b in (-1, 1)]); q = [int(np.clip((v + 6144) // pas, 0, 12288 // pas)) // 2 * 2 for v in (P[:, 0].min() - 440, P[:, 0].max() + 440, P[:, 1].min() - 440, P[:, 1].max() + 440)]; return np.s_[q[2]:q[3], q[0]:q[1]]
def terre(nom, pas=4):
    t = T[nom]; g = t['graine']; s = fenetre(t, pas); ax = np.arange(12288 // pas) * float(pas) - 6144; X, Z = np.meshgrid(ax[s[1]], ax[s[0]]); n = pas // 2; Ho = np.fromfile(D + 'h_vieux.f32', np.float32).reshape(M, M)[::n, ::n][s].astype(float); F = lambda e, o, k: fbm(X / e, Z / e, o, g + k)
    lib = np.minimum(*[q[s[0].start * pas // 4:s[0].stop * pas // 4, s[1].start * pas // 4:s[1].stop * pas // 4] for q in np.load(D + 'cache_dist.npy', mmap_mode='r')])
    if pas != 4: k = pas // 4; lib = lib[::k, ::k]
    P = np.array(t['poly'], float); d = dist(np.vstack([P, P[:1]]), X, Z, 1e9); d = np.where(dedans(P, X, Z), d, -d); b = t['bosses']; c = d + b[0] * F(620, 3, 1) + b[1] * F(200, 4, 2) + b[2] * F(48, 3, 3)
    for x, z, r in t.get('baies', []): c = smin(c, np.hypot(X - x, Z - z) - r + 60 * F(150, 3, 4), 70)
    fi = np.full(X.shape, -1e9); hi = np.zeros(X.shape)
    for x, z, r, y in t.get('iles', []): an = x * .013 + z * .007; u, v = (X - x) * np.cos(an) + (Z - z) * np.sin(an), (Z - z) * np.cos(an) - (X - x) * np.sin(an); q = r - np.hypot(u * .72, v * 1.35) + .9 * r * F(150, 4, 9); hi = np.where(q > fi, y, hi); fi = np.maximum(fi, q) # îlots au large
    c = np.maximum(c, fi); ch = t.get('chenal') or t.get('fjord'); dc = None
    if ch: wx, wz = X + 46 * F(260, 2, 60) + 12 * F(60, 2, 61), Z + 46 * F(260, 2, 62) + 12 * F(60, 2, 63); dc = ligne(ch['p'], ch['l'], wx, wz); dc = np.minimum(dc, ligne(*ch['bras'], wx, wz)) if ch.get('bras') else dc
    terre0 = Ho > .4; di = edt(~terre0, pas) if terre0.any() else np.zeros(X.shape); K = terre0 & ((di > t.get('rive', 74)) | (lib < 42)) | (c < -330) & (lib < 1e8); de = edt(K & terre0, pas) if (K & terre0).any() else np.full(X.shape, 1e4) # K : ce qui ne bouge pas
    E = boucher(Ho, K & terre0); cu = np.maximum(c, np.where(terre0, di, -1e4)); cu = smax(cu, 150 - de, 60) # distance au nouveau rivage, vers la terre
    if dc is not None: cu = smin(cu, dc * (.9 if nom == 'sel' else 1.), 40)
    R = globals()['r_' + nom](X, Z, cu, F, t, g, E, de, dc); lar = t['plage'][0] + (t['plage'][1] - t['plage'][0]) * ss(-.12, .22, F(420, 2, 5)); R = np.where(fi > d + 60, hi * np.clip(fi / 60, 0, 1) ** .7 * (.8 + .8 * F(60, 3, 10)), R * ss(0, 1, np.clip(cu / lar, 0, 1) ** .8)) + 1.3 * ss(0, 14, cu)
    k = ss(0, 380, de + 150 * F(300, 4, 6) * ss(0, 120, de))
    if t.get('lac'): k = np.maximum(k, ss(90, 0, rive_lac(t['lac'], X, Z, F)))
    H = E * (1 - k) + R * k
    fo = np.where(cu < 0, np.maximum(cu * .11 - 1.2 * ss(0, -14, cu) + 3 * F(70, 3, 7) * ss(0, -60, cu), -58 + 10 * F(300, 3, 8)), 0); m = cu > 0; q = ss(-150, -420, cu); H = np.where(m, H if nom == 'mangrove' else np.maximum(H, .25 + .02 * np.minimum(cu, 40)), fo * (1 - q) + np.minimum(Ho, -1.) * q)
    if ch: H = np.where(dc < 0, np.minimum(H, ch['fond'] * ss(0, 1, np.clip(-dc / (70 if nom == 'petales' else 45), 0, 1)) - .6), H)
    H = sculpter(t, X, Z, H); zone = ~K & (c > -430); return s, X, Z, Ho, H, zone, cu, de, lib
# ---------- le relief propre à chaque terre
def r_cendre(X, Z, c, F, t, g, E, de, dc):
    r0 = np.hypot(X - 2980, Z + 2800); a0 = np.arctan2(Z + 2800, X - 2980) * 900 + 130 * F(420, 3, 14) # coulées figées : elles descendent du volcan, en langues épaisses au bord net
    cou = fbm(a0 / 260, r0 / 1500 + 3, 3, g + 11); lan = ss(-.02, .05, cou) * 7 + ss(.13, .18, cou) * 6 + ss(.26, .30, cou) * 5; ri = np.abs(fbm(a0 / 46 + r0 / 400, r0 / 210, 3, g + 12)); h = 20 + 26 * F(820, 3, 10) + lan * (.55 + F(300, 2, 15)) + 2.2 * ss(.12, 0, ri) * ss(-.02, .05, cou) + 1.6 * F(30, 3, 13); h = np.maximum(h, 5) + 40 * ss(620, 60, de)
    for i, (x, z, r, y, cr) in enumerate(t['cones']):
        e = np.hypot(X - x, (Z - z) * 1.05); an = np.arctan2(Z - z, X - x); e = e * (1 + .10 * bruit(np.cos(an) * 2 + i * 3, np.sin(an) * 2, g + 40)) + 9 * F(60, 3, 41); v = np.clip(1 - (e - cr) / (r - cr), 0, 1); q = y * v ** 1.45 - 7 * np.abs(bruit(an * 7 + .3 * e / 40, e * 0 + i, g + 42)) * ss(cr, cr + 40, e) * v; q = np.where(e < cr, y - (y * .42) * ss(cr, cr * .25, e), q); h = h + q * ss(0, 60, c)
    return h
def rive_lac(l, X, Z, F): # distance à la rive du lac (négatif : dans l'eau), îles comprises
    d = np.full(X.shape, 1e9); wx, wz = X + 70 * F(300, 3, 60) + 16 * F(70, 2, 61), Z + 70 * F(300, 3, 62) + 16 * F(70, 2, 63)
    for x, z, a, b, r in l['e']: c, s = np.cos(np.radians(r)), np.sin(np.radians(r)); u, v = ((wx - x) * c + (wz - z) * s) / a, ((wz - z) * c - (wx - x) * s) / b; e = np.hypot(u, v); d = smin(d, (e - 1) * min(a, b) * (.6 + .4 * np.clip(e, 0, 1)), 40)
    return d
def r_petales(X, Z, c, F, t, g, E, de, dc):
    a = crete(X + 120 * F(500, 2, 20), Z + 120 * F(500, 2, 21), 900, 5, g + 22); h = 92 + 190 * a + 50 * F(500, 4, 23)
    for x, z, r, y in t['pics']: e = np.hypot(X - x, Z - z) + 90 * F(300, 3, 24); h = h + (y - 100) * np.clip(1 - e / r, 0, 1) ** 1.25 * (.6 + .7 * a)
    h = np.where(dc < 420, h * (.16 + .84 * ss(20, 380, dc)) + 5 * ss(0, 30, dc), h) + 9 * F(90, 4, 25); l = t['lac']; d = rive_lac(l, X, Z, F) # le val : un fond doux autour du lac, puis des versants qui se redressent
    m = t['mont']; kx = ss(m['large'], m['large'] * .5, np.abs(X - m['c'][0]) + 40 * F(200, 2, 31)) * ss(-5050, -5135, Z); mo = 40 + (m['y'] - 40) * np.exp(-((X - m['c'][0]) / m['r'][0]) ** 2 - ((Z - m['c'][1]) / m['r'][1]) ** 2); h = h * (1 - kx) + np.minimum(h, np.maximum(mo, 112 + 34 * F(260, 3, 32))) * kx # le mont du palais se détache seul sur le ciel
    val = 27.3 + 5 * ss(0, 60, d) + 10 * ss(60, 260, d) + np.maximum(0, 9 * F(130, 3, 26)) * ss(20, 120, d); k = ss(150, 560, d + 90 * F(260, 3, 27)); h = val * (1 - k) + np.maximum(h, 60) * k
    x, z, r = l['gouffre']; e = np.hypot(X - x, Z - z) + 26 * F(90, 3, 28); fo = np.maximum(26 - 7.5 * ss(0, -70, d) - 2.5 * F(120, 3, 29) * ss(-20, -80, d), 17) ; fo = fo + (2.6 - fo) * ss(r, r * .55, e); h = np.where(d < 0, fo, h)
    for x, z, r, y in l['iles']: e = np.hypot(X - x, Z - z) + 13 * F(60, 3, 30); q = np.where(e < r, 26 + y * ss(0, r * .62, r - e) + .4, 26 - (e - r) * .34); h = np.where(d < 14, np.maximum(h, q), h)
    return h
def r_sel(X, Z, c, F, t, g, E, de, dc):
    f = F(480, 4, 30); mesa = ss(.10, .17, f) * (86 + 70 * ss(.22, .42, f)); mesa = terrasse(mesa + 10 * F(120, 3, 31), 27, .62) * ss(60, 260, c); u = (X * .9 + Z * .42) / 210 + 1.3 * F(430, 3, 32); w = u - np.floor(u); a = np.where(w < .78, (w / .78) ** 1.4, 1 - ss(0, 1, (w - .78) / .22)); du = (30 + 18 * F(400, 2, 33)) * a * ss(.05, -.12, f); h = 17 + 16 * F(700, 3, 34) + mesa + np.maximum(du, 0) * ss(120, 420, c) + 1.6 * F(24, 3, 35)
    p = t['plat']; e = np.hypot((X - p['c'][0]) / p['r'][0], (Z - p['c'][1]) / p['r'][1]) + .10 * F(260, 3, 36) + .03 * F(60, 2, 37); k = ss(1.42, 1.0, e); return h * (1 - k) + p['y'] * k
def r_rizieres(X, Z, c, F, t, g, E, de, dc):
    h = 11 + 9 * F(520, 3, 50) + 30 * ss(.02, .30, F(560, 3, 51)); h = terrasse(np.maximum(h, 3) + 1.2 * F(60, 2, 52), 2.6, .8); q = 0
    for i, (x, z, r, y) in enumerate(t['karsts']): e = np.hypot(X - x, (Z - z) * (1.1 - .3 * (i % 2))) + .22 * r * F(70, 3, 53) * 2; q = np.maximum(q, y * (1 - ss(.62, 1.05, e / r)) * (.86 + .5 * F(34, 3, 54)) + 9 * ss(2.2, 1., e / r))
    return h + q
def r_mangrove(X, Z, c, F, t, g, E, de, dc):
    v = np.abs(F(620, 3, 70)); w = np.abs(F(260, 3, 71)); b = ss(760, 120, c); h = 9 + 12 * F(420, 3, 72) + 40 * ss(600, 0, de) + 5 * F(60, 3, 73); ca = np.minimum(np.minimum(ss(.045, .095, v), ss(.03, .085, w) + (1 - b)), ss(.30, .20, F(560, 3, 77) + .25 * b)); e_ = ss(110, 230, de); h = h * (1 - e_) + e_ * (-3.2 + (np.maximum(h * (.35 + .65 * ss(.04, .2, np.minimum(v, w + .4 * (1 - b)))), 1.6) + 3.2) * ca)
    for i, (x, z, r, y) in enumerate(t['tepuis']): e = np.hypot(X - x, (Z - z) * (.86 + .3 * (i % 2))) + 60 * F(170, 3, 74) + 16 * F(40, 3, 75); h = smax(h, np.where(e < r, y + 14 * F(90, 4, 76) - 10 * ss(r * .5, 0, e), y * (1 - ss(0, 34, e - r)) * .8 + 46 * ss(190, 20, e - r) - 40 * ss(60, 260, e - r)), 6)
    return h
def r_landes(X, Z, c, F, t, g, E, de, dc):
    h = 74 + 40 * F(640, 4, 80) + 34 * crete(X, Z, 520, 4, g + 81) + 7 * F(70, 4, 82); l = t['loch']; e = ligne(l['p'], l['l'], X + 60 * F(240, 3, 83), Z + 60 * F(240, 3, 84)); k = ss(0, 240, e); h = np.where(e > 0, 27.4 + (h - 27.4) * k, np.maximum(l['fond'], 27.2 + e * .20)); return h
def sculpter(t, X, Z, H, n=1.): # chutes d'eau (paroi verticale, vasque au pied), puis plates-formes des grands lieux
    for x, z, a, l, y0, y1 in t.get('chutes', []):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a)); v = (X - x) * c + (Z - z) * s; u = np.abs(-(X - x) * s + (Z - z) * c); b = 3. * n * np.sin(u * .31) ; v = v + b * ss(l * .4, l, u); w = ss(l * 3.4, l * 1.1, u); dv = np.minimum(H, y0 + np.maximum(0, v - 26) * .05 + np.maximum(0, u - l * .8) * .5); H = np.where((v > 0) & (v < 90), H + (dv - H) * w * ss(90, 34, v), H); ha = y1 + np.maximum(0, u - l * .55) * .5 + np.maximum(0, -v - 30) * .35; H = np.where((v <= 0) & (v > -120), H + (ha - H) * w * ss(-120, -40, v), H)
    for x, z, a, b, y, r in t.get('plats', []): e = np.hypot(np.maximum(np.abs(X - x) - a, 0), np.maximum(np.abs(Z - z) - b, 0)); H = H + (y - H) * ss(r, 0, e)
    return H
def eroder(nom, H, w, dur, tours): # l'eau et les éboulis (eroder.mjs), au pas de 4 m
    f = D + 'ero_' + nom; np.concatenate([H.ravel(), dur.ravel(), w.ravel()]).astype(np.float32).tofile(f + '_e.f32'); subprocess.run(['node', 'tools/world/v3/eroder.mjs', f + '_e.f32', f + '_s.f32', str(H.shape[1]), str(H.shape[0]), '4', str(tours)], check=True); r = np.fromfile(f + '_s.f32', np.float32).reshape(H.shape); os.remove(f + '_e.f32'); os.remove(f + '_s.f32'); return r
TOURS = dict(cendre=26, petales=60, sel=20, rizieres=0, mangrove=8, landes=36)
def complet(nom):
    t = T[nom]; g = t['graine']; s, X, Z, Ho, H, zone, cu, de, lib = terre(nom, 4); w = ss(6, 60, cu) * ss(4, 90, de) * zone
    if t.get('lac'): w = w * ss(20, 170, rive_lac(t['lac'], X, Z, lambda e, o, k: fbm(X / e, Z / e, o, g + k)))
    if nom == 'sel': p = t['plat']; w = w * ss(1.0, 1.3, np.hypot((X - p['c'][0]) / p['r'][0], (Z - p['c'][1]) / p['r'][1]))
    if TOURS[nom]: q = eroder(nom, H, w, np.clip(.45 + .3 * np.sin(H / 17) + .4 * fbm(X / 130, Z / 130, 3, g + 90), 0, 1), TOURS[nom]); H = H + (q - H) * w
    s2 = np.s_[s[0].start * 2:s[0].stop * 2, s[1].start * 2:s[1].stop * 2]; A = np.fromfile(D + 'h_vieux.f32', np.float32).reshape(M, M)[s2]; i, j = np.arange(A.shape[0]) / 2, np.arange(A.shape[1]) / 2; i0, j0 = np.minimum(i.astype(int), H.shape[0] - 2), np.minimum(j.astype(int), H.shape[1] - 2); fi, fj = np.minimum(i - i0, 1)[:, None], np.minimum(j - j0, 1)[None]
    up = lambda q: (q[i0][:, j0] * (1 - fj) + q[i0][:, j0 + 1] * fj) * (1 - fi) + (q[i0 + 1][:, j0] * (1 - fj) + q[i0 + 1][:, j0 + 1] * fj) * fi
    h = up(H); k = up(ss(0, 26, edt(~zone, 4.))); c2 = up(cu); x, z = np.meshgrid(np.arange(A.shape[1]) * 2. + X[0, 0], np.arange(A.shape[0]) * 2. + Z[0, 0]); gz, gx = np.gradient(h, 2.); r = ss(.55, 1.2, np.hypot(gx, gz)); arr = lambda e, sd: 1 - np.minimum(1, 2.6 * np.abs(fbm(x / e, z / e, 2, g + sd)))
    pl = 1.
    if nom == 'sel': p = t['plat']; pl = ss(1.0, 1.25, np.hypot((x - p['c'][0]) / p['r'][0], (z - p['c'][1]) / p['r'][1]))
    h = h + ss(4, 40, c2) * pl * (r * (11 * (arr(74, 91) - .5) + 5 * (arr(31, 92) - .5) + 2 * (arr(13, 93) - .5)) + .5 * fbm(x / 9, z / 9, 3, g + 94) + .7 * fbm(x / 24, z / 24, 2, g + 95)); h = np.where(c2 > 0, np.maximum(h, np.where(up(H) > .3, .3, -99)), h); h = sculpter(t, x, z, h)
    return nom, [s2[0].start, s2[0].stop, s2[1].start, s2[1].stop], (A * (1 - k) + h * k).astype(np.float32), (c2 > -4) & (k > .5), k > .01, c2.astype(np.float32)
if __name__ == '__main__':
    noms = [a for a in sys.argv[1:] if a in T] or list(T)
    if os.environ.get('ONLY'):
        H = np.fromfile(D + 'h_vieux.f32', np.float32).reshape(M, M)[::4, ::4].copy()
        for nom in noms: s, X, Z, Ho, h, zone, cu, *_ = terre(nom, 8); H[s] = np.where(zone, h, H[s]); print(nom, '%.2f km² de terre gagnée, haut %.0f m' % (((h > 0) & zone & (Ho <= 0)).sum() * 64e-6, h[zone].max()))
        H.astype(np.float32).tofile(D + 'apercu.f32'); sys.exit()
    from concurrent.futures import ProcessPoolExecutor
    H = np.fromfile(D + 'h_vieux.f32', np.float32).reshape(M, M); V = np.fromfile(D + 'neuf_vieux.u8', np.uint8).reshape(M, M); B = np.load(D + 'bio_vieux.npy', allow_pickle=True).item(); C = {}
    with ProcessPoolExecutor(3) as ex:
        for nom, (j0, j1, i0, i1), h, bio, k, c in ex.map(complet, noms):
            s = np.s_[j0:j1, i0:i1]; av = (H[s] > .4).sum(); H[s] = np.where(k, h, H[s]); V[s] |= k.astype(np.uint8); B['t_' + nom] = (np.array([j0, j1, i0, i1]), bio); C[nom] = (np.array([j0, j1, i0, i1]), c[::2, ::2]); print('  %s : %.2f km² de terre gagnée' % (T[nom]['nom'], ((H[s] > .4).sum() - av) * 4e-6))
    L = np.zeros((768, 768), np.uint8); x = np.arange(768) * 16. - 6136; X, Z = np.meshgrid(x, x) # cases des lacs (eau à 26 m)
    for nom in noms:
        t = T[nom]; F = lambda e, o, k: fbm(X / e, Z / e, o, t['graine'] + k)
        if t.get('lac'): L[rive_lac(t['lac'], X, Z, F) < 34] = 1
        if t.get('loch'): l = t['loch']; L[ligne(l['p'], l['l'], X + 60 * F(240, 3, 83), Z + 60 * F(240, 3, 84)) < 34] = 1
    # l'ancien bord du monde (8 km) laissait une marche droite de 6 m au large des plages : la côte y descend maintenant en pente douce
    b0, b1 = 1024, 5120; i = np.arange(M); d = np.maximum(np.maximum(b0 - i, i - b1 + 1), 0); Q = np.clip(i, b0, b1 - 1)
    for j0 in range(0, M, 512):
        s = np.s_[j0:j0 + 512]; o = np.hypot(d[s][:, None], d[None]) * 2.; k = (o > 0) & (o < 160) & ((V[s] == 0) | (np.abs(H[s] + 6) < .7)); e = H[Q[s]][:, Q]; H[s] = np.where(k & (e > -6), np.maximum(H[s], np.minimum(e, 4.) - o * .055 * (1 + .5 * fbm(*np.meshgrid(np.arange(M) * 2. / 90, i[s] * 2. / 90), 3, 1301))), H[s])
    # falaises coupées trop droit : on les ondule en déplaçant le terrain de quelques mètres
    for x0, x1, z0, z1, g in ((3130, 3440, -1690, -1510, 7), (-2070, -1880, 3390, 3660, 8), (-3600, -3400, 5060, 5190, 9)):
        s = np.s_[(z0 + 6144) // 2:(z1 + 6144) // 2, (x0 + 6144) // 2:(x1 + 6144) // 2]; X, Z = np.meshgrid(np.arange(x0, x1, 2.), np.arange(z0, z1, 2.)); w = np.minimum(np.minimum(ss(0, 45, X - x0), ss(0, 45, x1 - X)), np.minimum(ss(0, 45, Z - z0), ss(0, 45, z1 - Z)))
        u, v = [w * (30 * fbm(X / 62, Z / 62, 3, 1310 + g + k) + 12 * fbm(X / 19, Z / 19, 2, 1330 + g + k)) for k in (0, 40)]; A = H[s].copy(); a, c = np.clip((X + u - x0) / 2, 0, A.shape[1] - 1.01), np.clip((Z + v - z0) / 2, 0, A.shape[0] - 1.01); p, q = a.astype(int), c.astype(int); a, c = a - p, c - q
        H[s] = (A[q, p] * (1 - a) + A[q, p + 1] * a) * (1 - c) + (A[q + 1, p] * (1 - a) + A[q + 1, p + 1] * a) * c
    L.tofile(D + "lacs.u8"); H.tofile(D + 'h4096_relief.f32'); V.tofile(D + 'neuf_relief.u8'); np.save(D + 'bio.npy', B, allow_pickle=True); np.save(D + "terres.npy", C, allow_pickle=True); print('terres : %.1f km² de terre au total' % ((H > .4).sum() * 4e-6))
