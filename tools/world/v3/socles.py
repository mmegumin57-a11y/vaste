# Modèle le terrain autour des grands monuments (grands.json) : butte ou esplanade fondue dans le relief, douves, cratère, allée d'arrivée en pente douce. python tools/world/v3/socles.py ; après l'étape « sol », avant « neufs »
# Repart toujours du relief d'avant (build/v4/avant_socles), gardé la première fois ou avec « garder » : on peut le relancer autant qu'on veut.
import json, os, shutil, sys
import numpy as np
sys.stdout.reconfigure(encoding='utf8')
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')); sys.path.insert(0, 'tools/world/v3')
from bruit import fbm, ss
M = 6144; W = 'game/assets/world/'; E = 'build/v4/w/'; A = 'build/v4/avant_socles/'
F = [(E + 'hfinal.f32', 'hfinal.f32'), (W + 'height_hi.bin', 'height_hi.bin'), (W + 'height_lo.bin', 'height_lo.bin'), (W + 'normal.png', 'normal.png')]
if 'garder' in sys.argv or not os.path.exists(A + 'normal.png'):
    os.makedirs(A, exist_ok=True)
    for s, d in F: shutil.copy(s, A + d)
H0 = np.fromfile(A + 'hfinal.f32', np.float32).reshape(M, M); G = H0.astype(np.float64).copy(); RD = np.memmap(E + 'rdistf.f32', np.float32, 'r', shape=(M // 2, M // 2)); Z_ = []
for n in ['v3', *('t_' + k for k in 'val cendre sel celadon delta landes cite stade haltes neige cimes hanami attraits'.split())]:
    p = 'build/v4/%s.json' % n
    if os.path.exists(p): Z_ += [z[:3] for z in json.load(open(p, encoding='utf8')).get('zones', [])]
def segment(X, Z, P): # distance à une ligne et avancée (0 à 1)
    L = [np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(P, P[1:])]; T = sum(L); d = np.full(X.shape, 1e9); t = np.zeros(X.shape); s = 0
    for a, b, l in zip(P, P[1:], L):
        u = np.clip(((X - a[0]) * (b[0] - a[0]) + (Z - a[1]) * (b[1] - a[1])) / l ** 2, 0, 1); e = np.hypot(X - a[0] - u * (b[0] - a[0]), Z - a[1] - u * (b[1] - a[1])); m = e < d; d[m] = e[m]; t[m] = (s + u[m] * l) / T; s += l
    return d, t
def lire(x, z): i = (np.array([x, z]) + 6144) / 2; return float(H0[int(i[1]), int(i[0])])
PISTES = [(k, p[0], p[2], v['l'] / 2) for k, v in json.load(open('build/v4/pistes.json')).items() for p in v['p']]
for nom, q in json.load(open('tools/world/v3/grands.json', encoding='utf8')).items():
    x, z = q['c']; gene = {k for k, a, b, l in PISTES if np.hypot(a - x, b - z) < q['r'] + q['e'] + l}; assert not gene, '%s est posé sur la piste de ski %s' % (nom, gene); n = 200; i, j = int((x + 6144) / 2), int((z + 6144) / 2); s = np.s_[max(0, j - n):min(M, j + n), max(0, i - n):min(M, i + n)]; X, Z = np.meshgrid(np.arange(s[1].start, s[1].stop) * 2. - 6144, np.arange(s[0].start, s[0].stop) * 2. - 6144)
    h = G[s]; d = np.hypot(X - x, Z - z); b1 = fbm(X / 55, Z / 55, 3, 41); b2 = fbm(X / 17, Z / 17, 3, 43); R, e, y = q['r'], q['e'], q['y']; hors = ss(R + 1, R + 14, d); dd = d + b1 * e * .45 * hors
    w = ss(R + e, R, dd); g = h * (1 - w) + (y + (b1 * 1.4 + b2 * .5) * q['bruit'] * hors) * w
    if 'cratere' in q: r, l, k = q['cratere']; g += k * np.exp(-((d + b1 * 26 - r) / l) ** 2) * (.72 + .8 * b1 + .35 * b2)
    for f in q.get('fosses', []): # pièce d'eau : anneau autour du monument, ou lac (centre donné, r = rayon)
        if len(f) > 3: r = np.hypot(X - f[3][0], Z - f[3][1]) + b1 * 9; k = ss(f[1] + 9, f[1] - 3, r) * ss(q['r'] - 4, q['r'] + 6, d)
        else: k = ss(f[0] - 2.5, f[0] + 2.5, d) * ss(f[1] + 5 + (4 if nom == 'lotus' else 0), f[1] - 4, d + b1 * (16 if nom == 'lotus' else 0))
        g = g * (1 - k) + np.minimum(g, f[2]) * k
    P = [q['c'], *q['allee']]; da, t = segment(X, Z, q['allee']); y1 = q.get('y1', lire(*q['allee'][-1])); L = q['l'] / 2; pente = y + (y1 - y) * (t if abs(y1 - y) > 8 else ss(0, 1, t)); eau = nom == 'lotus'
    if not eau: k = ss(L + 26, L + 1.5, da + b1 * 6 * ss(L, L + 10, da)) * ss(R - 14, R - 2, d); k *= (1 - ss(82, 84, d) * ss(98, 96, d)) if nom == 'chateau' else 1; g = g * (1 - k) + pente * k
    rd = np.kron(np.array(RD[s[0].start // 2:s[0].stop // 2 + 1, s[1].start // 2:s[1].stop // 2 + 1]), np.ones((2, 2)))[:h.shape[0], :h.shape[1]]; p = ss(8, 30, rd) # les routes et leurs talus ne bougent pas
    for a, b, r in Z_:
        if abs(a - x) < 420 and abs(b - z) < 420: p = np.minimum(p, ss(r + 2, r + 18, np.hypot(X - a, Z - b)))
    p *= ss(n * 2 - 2, n * 2 - 30, np.maximum(abs(X - x), abs(Z - z))); g = h + (g - h) * p
    if nom not in ('phare', 'epaves'): g = np.where(h < .3, h, g)
    else: g = np.where((h < -1) & (g < 1), h, g)
    gx, gz = np.gradient(g, 2.); print('%-13s sol %6.1f → %6.1f, déplacé de %5.1f à %5.1f m, pente max de l’allée %2.0f %%, arrivée %5.1f, route protégée dans l’emprise : %d cases' % (nom, h[d < R].mean(), g[d < R - 4].mean(), (g - h).min(), (g - h).max(), 100 * np.hypot(gx, gz)[(da < L * .6) & (d > R + 8)].max(), y1, ((p < .98) & (d < R)).sum())); G[s] = g
MO = json.load(open('tools/world/v3/modele.json', encoding='utf8')) # quartiers à plat, lacs et canaux de lave
def fenetre(x, z, R): i, j, n = int((x + M) / 2), int((z + M) / 2), int(R / 2) + 2; t = np.s_[max(0, j - n):min(M, j + n), max(0, i - n):min(M, i + n)]; X, Z = np.meshgrid(np.arange(t[1].start, t[1].stop) * 2. - 6144, np.arange(t[0].start, t[0].stop) * 2. - 6144); rd = np.kron(np.array(RD[t[0].start // 2:t[0].stop // 2 + 1, t[1].start // 2:t[1].stop // 2 + 1]), np.ones((2, 2))); return t, X, Z, rd[t[0].start % 2:, t[1].start % 2:][:X.shape[0], :X.shape[1]]
for q in MO['plats']:
    x, z = q['c']; s, X, Z, rd = fenetre(x, z, q['r'] + q['e'] + 6); d = np.hypot(X - x, Z - z); h = G[s]; w = ss(q['r'] + q['e'], q['r'], d) * ss(4, 16, rd); g = h * (1 - w) + q['y'] * w; print('%-20s déplacé de %5.1f à %5.1f m' % (q['n'], (g - h).min(), (g - h).max())); G[s] = g
for q in MO['lacs']: # cuvette creusée sous le niveau de la lave, bord rehaussé là où le sol est trop bas ; du côté du volcan, la falaise reste
    x, z = q['c']; r, y = q['r'], q['y']; s, X, Z, rd = fenetre(x, z, r + 70); h = G[s]; b = fbm(X / 38, Z / 38, 3, 57); b2 = fbm(X / 11, Z / 11, 3, 59); d = np.hypot(X - x, Z - z) + b * r * .34; p = ss(6, 22, rd)
    digue = np.maximum(h, y + 2.2 + 1.6 * np.abs(b2)); g = h * (1 - ss(r + 46, r + 22, d) * p) + digue * ss(r + 46, r + 22, d) * p; k = ss(r + 7, r - 3, d); g = g * (1 - k) + np.minimum(g, y - 4) * k
    if 'ile' in q: a, c, ri, yi = q['ile']; di = np.hypot(X - a, Z - c) + b2 * 9 * ss(ri - 4, ri + 6, np.hypot(X - a, Z - c)); k = ss(ri + 9, ri, di); g = g * (1 - k) + yi * k
    print('%-20s lave à %5.1f m, sol déplacé de %5.1f à %5.1f m, routes à moins de 6 m du bord : %d cases' % (q['n'], y, (g - h).min(), (g - h).max(), ((rd < 6) & (d < r + 4)).sum())); G[s] = g
for q in MO['canaux']:
    P = np.array(q['p'], float); x, z = P.mean(0); s, X, Z, rd = fenetre(x, z, np.hypot(*(P - P.mean(0)).T).max() + 60); h = G[s]; b = fbm(X / 23, Z / 23, 3, 61); d, _ = segment(X, Z, q['p']); d = d + b * 6; k = ss(q['l'] + 11, q['l'], d); G[s] = h * (1 - k) + np.minimum(h, q['y'] - 3.5) * k; print('canal : creusé de %.1f m au plus' % (h - G[s]).max())
D = np.abs(G - H0) > .012; G[~D] = H0[~D]; G.astype(np.float32).tofile(E + 'hfinal.f32'); G.astype(np.float32).tofile(E + 'hfinal1.f32'); cod = lambda a: np.clip(np.round((a + 310) / 1600 * 65535), 0, 65535).astype(np.uint16)
V = np.fromfile(A + 'height_hi.bin', np.uint16).reshape(M, M); V[D] = cod(G[D]); V.tofile(W + 'height_hi.bin'); v = np.fromfile(A + 'height_lo.bin', np.uint16).reshape(M // 2, M // 2); v[D[::2, ::2]] = V[::2, ::2][D[::2, ::2]]; v.tofile(W + 'height_lo.bin')
G = V / 65535. * 1600 - 310; g = D | np.roll(D, 1, 0) | np.roll(D, -1, 0) | np.roll(D, 1, 1) | np.roll(D, -1, 1); dz, dx = np.gradient(G, 2.); l = 1 / np.sqrt(dx * dx + dz * dz + 1); N = np.array(Image.open(A + 'normal.png').convert('RGB')); N[g, 0] = np.round(127.5 - 127.5 * (dx * l)[g]); N[g, 1] = np.round(127.5 - 127.5 * (dz * l)[g]); Image.fromarray(N).save(W + 'normal.png')
P = np.pad(G, ((0, 1), (0, 1)), 'edge'); q = 192; lo = np.full((q, q), 1e9); hi = -lo # bornes de hauteur des tuiles, comme dans assembler.py
for u in range(33): c = P[np.arange(q) * 32 + u]; c2 = np.stack([c[:, np.arange(q) * 32 + k] for k in range(33)]); lo = np.minimum(lo, c2.min(0)); hi = np.maximum(hi, c2.max(0))
A_ = np.stack([lo, hi], -1); L = []
while True:
    L.append(A_.astype(np.float32).ravel()); q //= 2
    if q < 3: break
    Y = A_.reshape(q, 2, q, 2, 2); A_ = np.stack([Y[..., 0].min((1, 3)), Y[..., 1].max((1, 3))], -1)
np.concatenate(L).tofile(W + 'minmax.bin'); print('cases modifiées', int(D.sum()))
