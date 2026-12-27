# Atlas de feuillage 4x4 : rameaux, frondes, fleurs et touffes modélisés feuille par feuille puis scannés par Cycles.
# blender --background --factory-startup --python foliage.py -- [px]
import bpy, sys, os, math, numpy as np
import OpenImageIO as oiio
argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; PX = int(argv[0]) if argv else 2048
R = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(R, '..', '..', 'game', 'assets', 'textures')
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; rng = np.random.default_rng(7)
srgb = lambda c: (lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4))(np.asarray(c, float) / 255)
unit = lambda v: v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True)); mix = lambda a, b, t: a + (b - a) * t
VS, FS, CS, TS, base = [], [], [], [], [0]
def put(V, F, C, trans): V = np.asarray(V, float); VS.append(V); FS.append(np.asarray(F) + base[0]); CS.append(np.asarray(C, float)); TS.append(np.full(len(V), float(trans))); base[0] += len(V)
def outline(kind, n=40):
    t = np.linspace(0, 1, n // 2)
    if kind == 'maple':
        a = np.linspace(-np.pi, np.pi, n + 1)[:-1]; r = np.zeros(n)
        for c, w, L in ((0, .30, .62), (.95, .30, .56), (-.95, .30, .56), (1.95, .34, .36), (-1.95, .34, .36)): d = np.abs(np.angle(np.exp(1j * (a - c)))); r = np.maximum(r, L * np.clip(1 - (d / (w * 1.55)) ** 1.25, 0, 1) + .19 * (d < 1.2))
        r *= 1 + .07 * np.cos(a * 21); return np.stack([.34 + r * np.cos(a), r * np.sin(a)], 1)
    w = dict(ovate=.27 * np.sin(np.pi * t ** .78) ** .9, oak=.25 * np.sin(np.pi * t ** 1.15) ** .7 * (1 + .34 * np.cos(2 * np.pi * (t * 4.3 + .45))), birch=.36 * np.sin(np.pi * t ** .62) * (1 + .06 * np.cos(t * 70)), lance=.13 * np.sin(np.pi * t ** .7), round=.40 * np.sin(np.pi * t ** .9) ** .8, strap=.050 * np.sin(np.pi * np.clip(t * .93 + .05, 0, 1)) ** .8, needle=.035 * np.sin(np.pi * np.clip(t * .9 + .06, 0, 1)), blade=.045 * (1 - t ** 2.2), big=.30 * np.sin(np.pi * t ** .66) ** .8)[kind]
    return np.concatenate([np.stack([t, w], 1), np.stack([t[::-1], -w[::-1]], 1)])
def leaves(B, D, L, kind, col, curl=.25, fold=.35, up=None, var=.20, trans=1., rib=.22):
    B, D = np.atleast_2d(B).astype(float), unit(np.atleast_2d(D).astype(float)); n = len(B); L = np.broadcast_to(L, n)[:, None, None]; O = outline(kind); m = len(O); U = np.array([[0, 0, 1.]]) + rng.normal(0, .38, (n, 3)) if up is None else np.broadcast_to(up, (n, 3)); S = unit(np.cross(U, D)); N = np.cross(D, S)
    c = np.array([[.45, 0]]); mid = np.stack([O[:, 0], O[:, 1] * .12], 1); P = np.concatenate([np.stack([np.linspace(0, 1, m), np.zeros(m)], 1)[:0], mid, mix(mid, O, .55), O]); h = fold * np.abs(P[:, 1]) - curl * P[:, 0] ** 2 * .5
    V = B[:, None] + L * (P[None, :, 0:1] * D[:, None] + P[None, :, 1:2] * S[:, None] + h[None, :, None] * N[:, None]); f = [[a * m + i, a * m + (i + 1) % m, (a + 1) * m + (i + 1) % m, (a + 1) * m + i] for a in range(2) for i in range(m)]; h2 = m // 2; f += [[i, i + 1, m - 2 - i, m - 1 - i] for i in range(h2 - 1)]
    if kind == 'maple': f = [q for q in f if max(q) >= m] + [[i, (i + 1) % m, (i + 2) % m, (i + 2) % m] for i in range(0)]
    F = (np.array(f)[None] + np.arange(n)[:, None, None] * len(P)).reshape(-1, 4); C = np.broadcast_to(srgb(col) if np.ndim(col) == 1 else col, (n, 3))[:, None] * (1 + rng.normal(0, var, (n, 1, 1))) * (1 + rng.normal(0, var * .35, (n, 1, 3))); g = np.concatenate([np.full(m, 1 + rib), np.full(m, .96), 1.06 - .10 * np.abs(np.sin(np.arange(m) * 1.3))]); g = g * (.86 + .2 * P[:, 0]); put(V.reshape(-1, 3), F, np.clip((C * g[None, :, None]).reshape(-1, 3), 0, 1), trans)
def stem(P, w0, w1, col=(92, 74, 52)):
    P = np.asarray(P, float); n = len(P); T = unit(np.gradient(P, axis=0)); S = unit(np.cross(np.array([0, 0, 1.]), T)); w = np.linspace(w0, w1, n)[:, None]; V = np.concatenate([P - S * w, P + np.array([0, 0, 1.]) * w, P + S * w]); f = [[a * n + i, a * n + i + 1, (a + 1) * n + i + 1, (a + 1) * n + i] for a in range(2) for i in range(n - 1)]; put(V, np.array(f), np.repeat(srgb(col)[None], len(V), 0) * (1 + .15 * rng.normal(0, 1, (len(V), 1))), 0)
def curve(a, b, bend, n=14, z=0.): t = np.linspace(0, 1, n)[:, None]; a, b = np.array([*a, z], float), np.array([*b, z], float); d = b - a; s = np.array([-d[1], d[0], 0]); return a + d * t + s * bend * np.sin(np.pi * t)
def at(P, t): i = np.clip(np.atleast_1d(t) * (len(P) - 1), 0, len(P) - 1.001); k = i.astype(int); f = (i - k)[:, None]; return P[k] * (1 - f) + P[k + 1] * f, unit(P[k + 1] - P[k])
def cell(k): VS.clear(); FS.clear(); CS.clear(); TS.clear(); base[0] = 0
MESH = []
def flush(k): # range la case k (0 en haut à gauche)
    V = np.concatenate(VS); V[:, 0] += k % 4 + .5; V[:, 1] += 3 - k // 4; MESH.append((V, np.concatenate(FS), np.concatenate(CS), np.concatenate(TS))); cell(k)
def twig(kind, col, n1, n2, L, spread=1., droop=0., z=.05, palette=None, stemc=(92, 74, 52), curl=.3):
    main = curve((0, 0), (rng.normal(0, .04), .80), rng.normal(0, .06)); stem(main, .010, .004, stemc)
    for i in range(n1):
        t = .10 + .86 * i / (n1 - 1); p, d = at(main, t); s = 1 if i % 2 else -1; a = (.95 - .45 * t) * s * spread + rng.normal(0, .12); ln = (.46 - .24 * abs(t - .38)) * (1 if t < .9 else .7); q = np.array([math.sin(a) * d[0][1] + math.cos(a) * d[0][0], math.cos(a) * d[0][1] - math.sin(a) * d[0][0]]); e = p[0][:2] + q * ln - np.array([0, droop * ln]); e = np.clip(e, [-.47, .03], [.47, .97]); b = curve(p[0][:2], e, rng.normal(0, .10), z=rng.uniform(-z, z)); stem(b, .005, .002, stemc); u = np.sort(rng.random(n2)) * .92 + .08; B, D = at(b, u); sd = np.where(np.arange(n2) % 2, 1, -1); an = sd * rng.uniform(.5, 1.15, n2); D2 = np.stack([D[:, 0] * np.cos(an) - D[:, 1] * np.sin(an), D[:, 0] * np.sin(an) + D[:, 1] * np.cos(an) - droop * .5, rng.normal(.1, .35, n2)], 1); C = srgb(col) if palette is None else srgb(np.array(palette)[rng.integers(0, len(palette), n2)]); B = B + rng.normal(0, .012, B.shape) * [1, 1, 3]; K = np.clip(1 - np.maximum(0, np.abs(B[:, 0] + unit(D2)[:, 0] * L) - .47) / L, .35, 1) * np.clip(1 - np.maximum(0, B[:, 1] + unit(D2)[:, 1] * L - .97) / L, .35, 1); leaves(B, D2, L * rng.uniform(.75, 1.2, n2) * K, kind, C, curl)
cell(0); twig('oak', None, 26, 24, .064, palette=[(78, 98, 44), (92, 110, 52), (70, 88, 40), (104, 116, 58)]); flush(0)
twig('birch', None, 24, 28, .047, droop=.25, palette=[(96, 118, 56), (112, 130, 64), (84, 106, 50), (128, 138, 70)], stemc=(110, 88, 70)); flush(1)
twig('maple', None, 27, 24, .060, palette=[(188, 142, 66), (196, 156, 80), (172, 118, 54), (204, 172, 100), (152, 98, 48), (146, 130, 68), (178, 132, 60)], curl=.4); flush(2)
# rameau d'épicéa : axe, rameaux irréguliers et ramilles couvertes d'aiguilles
NC = np.array([(56, 74, 48), (66, 84, 54), (46, 62, 44), (80, 96, 62)])
def needles(b, ln, k=300): n = int(k * ln) + 10; B, D = at(b, rng.random(n)); a = np.where(rng.random(n) < .5, 1, -1) * rng.uniform(.40, 1.0, n); leaves(B, np.stack([D[:, 0] * np.cos(a) - D[:, 1] * np.sin(a), D[:, 0] * np.sin(a) + D[:, 1] * np.cos(a), rng.normal(.25, .4, n)], 1), rng.uniform(.030, .044, n), 'needle', srgb(NC[rng.integers(0, 4, n)]), .1, 0, var=.16, rib=.1)
m = curve((0, 0), (.01, .96), .025, 24); stem(m, .010, .003, (98, 74, 54)); needles(m, .96)
for i in range(30):
    t = min(.97, .05 + .92 * i / 30 + rng.normal(0, .012)); p, d = at(m, t); sd = 1 if i % 2 else -1; ln = (.45 * (1 - t) ** .80 + .05) * rng.uniform(.58, 1.06); a = rng.uniform(.80, 1.10); b = curve(p[0][:2], np.clip(p[0][:2] + [sd * ln * math.sin(a), ln * math.cos(a)], [-.485, 0], [.485, .985]), sd * -.05, 12, rng.uniform(-.04, .04)); stem(b, .0042, .002, (104, 82, 58)); needles(b, ln)
    for j in range(int(ln * 17)): u = .16 + .78 * j / max(1, int(ln * 17)); q, e = at(b, u); w = (1 if j % 2 else -1) * rng.uniform(.6, .95); l2 = ln * .42 * (1 - u * .55) * rng.uniform(.6, 1.1); r = e[0][:2] * math.cos(w) + np.array([-e[0][1], e[0][0]]) * math.sin(w); c = curve(q[0][:2], np.clip(q[0][:2] + r * l2, [-.485, .0], [.485, .985]), 0, 6, rng.uniform(-.05, .05)); stem(c, .0025, .0015, (110, 88, 62)); needles(c, l2)
flush(3)
# palme de cocotier
m = curve((0, 0), (0, .985), .0, 24); stem(m, .013, .003, (150, 140, 84)); n = 92; t = np.repeat(np.linspace(.05, .985, n // 2), 2) + rng.normal(0, .003, n); s = np.tile([1, -1], n // 2); B, D = at(m, t); ln = .50 * np.sin(np.pi * np.clip(t * .74 + .22, 0, 1)) ** .75 * rng.uniform(.86, 1.02, n); ang = (1.22 - .66 * t) + rng.normal(0, .05, n); leaves(B, np.stack([s * np.sin(ang), np.cos(ang), np.full(n, -.12)], 1), np.minimum(ln, .475 / np.maximum(.2, np.sin(ang))), 'strap', srgb(np.array([(92, 112, 50), (104, 122, 58), (82, 102, 46), (124, 130, 66)])[rng.integers(0, 4, n)]), .3, .5, up=np.array([0, 0, 1.]) + rng.normal(0, .15, (n, 3)), var=.1, rib=.3); flush(4)
def pinnate(p0, p1, bend, L, kind, col, k=16, droop=0.): b = curve(p0, p1, bend, 16, rng.uniform(-.04, .04)); stem(b, .004, .002, (96, 98, 52)); t = np.repeat(np.linspace(.14, .97, k), 2); s = np.tile([1, -1], k); B, D = at(b, t); a = s * 1.05; leaves(B, np.stack([D[:, 0] * np.cos(a) - D[:, 1] * np.sin(a), D[:, 0] * np.sin(a) + D[:, 1] * np.cos(a) - droop, np.full(2 * k, .05)], 1), L * np.sin(np.pi * np.clip(t * .7 + .22, 0, 1)), kind, col, .3, .3)
for i in range(26): a = -1.35 + 2.7 * i / 25 + rng.normal(0, .08); r = (.84 - .30 * abs(a)) * rng.uniform(.62, 1.); pinnate((0, .04 + .12 * rng.random()), np.clip((math.sin(a) * r * .72, .06 + math.cos(a) * r * 1.05), -.44, .92), rng.normal(0, .12), .068, 'ovate', [(58, 84, 40), (68, 94, 46), (50, 74, 36), (82, 104, 50)][i % 4], 16)
flush(5)
# grande feuille de bananier déchirée
m = curve((0, 0), (0, .97), .03, 30); stem(m, .016, .005, (142, 152, 84)); n = 92; t = np.repeat(np.linspace(.15, .985, n // 2), 2); s = np.tile([1, -1], n // 2); B, D = at(m, t); ln = .30 * np.sin(np.pi * np.clip((t - .10) / .90, .02, 1) ** .72) ** .6 + .02; a = 1.12 - .35 * t + rng.normal(0, .045, n); leaves(B, np.stack([s * np.sin(a), np.cos(a), np.full(n, .1)], 1), ln * rng.uniform(.93, 1.03, n), 'lance', srgb(np.array([(76, 108, 44), (84, 116, 50), (70, 100, 42)])[rng.integers(0, 3, n)]), .35, .1, up=np.array([0, 0, 1.]) + rng.normal(0, .08, (n, 3)), var=.05, rib=.12); flush(6)
# fougère
m = curve((0, 0), (0, .985), .02, 24); stem(m, .008, .002, (96, 84, 48))
for i in range(52): t = .07 + .91 * (i // 2) / 26; p, _ = at(m, t); sd = 1 if i % 2 else -1; ln = (.45 * (1 - t) ** .78 * min(1, .55 + t * 3.) + .012) * rng.uniform(.9, 1.04); pinnate(p[0][:2], (p[0][0] + sd * ln, min(.985, p[0][1] + ln * .30)), sd * .05, .030 * (.55 + ln * 1.3), 'ovate', [(74, 104, 44), (86, 116, 50), (66, 94, 40)][i % 3], max(4, int(ln * 46)))
flush(7)
for i in range(19): a = -1.35 + 2.7 * i / 18 + rng.normal(0, .08); r = (.86 - .30 * abs(a)) * rng.uniform(.7, 1.); pinnate((rng.normal(0, .05), .02 + .2 * rng.random()), np.clip((math.sin(a) * r * .66, .04 + math.cos(a) * r), -.45, .95), rng.normal(0, .15), .058, 'ovate', [(98, 112, 56), (110, 122, 64), (88, 100, 50)][i % 3], 17)
flush(8)
n = 1500; a = rng.uniform(-1.5, 1.5, n); r = np.sqrt(rng.random(n)); B = np.stack([np.sin(a) * r * .43, .03 + np.cos(a) * r * .86 * rng.uniform(.6, 1, n), rng.uniform(-.06, .06, n)], 1)
for i in range(16): a2 = -1.2 + 2.4 * i / 15; stem(curve((0, 0), (math.sin(a2) * .38, .1 + math.cos(a2) * .70), rng.normal(0, .1)), .006, .002)
leaves(B, np.stack([np.sin(a) + rng.normal(0, .6, n), np.cos(a) + rng.normal(0, .5, n), rng.normal(.1, .4, n)], 1), rng.uniform(.026, .044, n), 'round', srgb(np.array([(84, 100, 50), (96, 112, 58), (74, 90, 44), (110, 122, 68)])[rng.integers(0, 4, n)]), .3); flush(9)
for i in range(64): # broussaille sèche
    a = rng.uniform(-1.3, 1.3); r = rng.uniform(.4, .88); e = np.clip((math.sin(a) * r * .62, math.cos(a) * r), [-.46, .02], [.46, .96]); b = curve((rng.normal(0, .03), 0), e, rng.normal(0, .12)); c = [(150, 128, 98), (128, 106, 80), (168, 150, 118)][i % 3]; stem(b, .0045, .0014, c)
    for _ in range(4): p, d = at(b, rng.uniform(.3, .95)); an = rng.choice([-1, 1]) * rng.uniform(.4, .9); q = p[0][:2] + .16 * np.array([d[0][0] * math.cos(an) - d[0][1] * math.sin(an), d[0][0] * math.sin(an) + d[0][1] * math.cos(an)]); stem(curve(p[0][:2], np.clip(q, [-.48, .02], [.48, .98]), rng.normal(0, .1), 8), .0025, .001, c)
flush(10)
def flowers(n, kind):
    for i in range(n):
        x = rng.uniform(-.42, .42); h = rng.uniform(.45, .90); b = curve((x * .7, 0), (x, h), rng.normal(0, .05), 12, rng.uniform(-.05, .05)); stem(b, .0045, .003, (96, 116, 58)); T = b[-1]
        if kind == 'daisy': k = 13; a = np.arange(k) * 2 * np.pi / k; sq = rng.uniform(.45, .9); c = [(236, 234, 224), (232, 200, 72), (240, 238, 230)][i % 3]; leaves(np.repeat(T[None], k, 0), np.stack([np.cos(a), np.sin(a) * sq, np.full(k, .1)], 1), .056, 'lance', c, .1, 0, var=.04); leaves(np.repeat(T[None] + [0, 0, .01], 8, 0), np.stack([np.cos(a[:8] * 1.6), np.sin(a[:8] * 1.6) * sq, np.zeros(8)], 1), .02, 'round', (206, 150, 40), .1, 0)
        elif kind == 'poppy': k = 6; a = np.arange(k) * 2 * np.pi / k + .3; leaves(np.repeat(T[None], k, 0), np.stack([np.cos(a), np.sin(a) * .7 + .25, np.full(k, .2)], 1), .062, 'round', (196, 62, 40), -.3, 0, var=.08)
        else: k = 46; u = rng.random(k) ** .8; B, D = at(b, 1 - u * .45); a = rng.uniform(0, 6.28, k); leaves(B, np.stack([np.cos(a), .7 + np.sin(a) * .3, np.sin(a)], 1), .030 * (.5 + u * .6), 'round', [(120, 96, 168), (104, 84, 156), (142, 116, 184)][i % 3], .2)
        p, d = at(b, rng.uniform(.15, .5, 3)); leaves(p, np.stack([rng.choice([-1, 1], 3) * .8, np.full(3, .7), np.zeros(3)], 1), .10, 'lance', (92, 112, 52))
    k = 46; x = rng.uniform(-.45, .45, k); leaves(np.stack([x * .8, np.zeros(k), rng.uniform(-.05, .05, k)], 1), np.stack([rng.normal(0, .22, k), np.ones(k), rng.normal(0, .1, k)], 1), rng.uniform(.25, .52, k), 'blade', srgb(np.array([(92, 112, 48), (108, 124, 58), (80, 98, 42)])[rng.integers(0, 3, k)]), .3, .2)
flowers(15, 'daisy'); flush(11); flowers(15, 'lav'); flush(12)
k = 130; x = rng.normal(0, .17, k); leaves(np.stack([np.clip(x, -.3, .3), np.zeros(k), rng.uniform(-.06, .06, k)], 1), np.stack([x * 1.5 + rng.normal(0, .18, k), np.ones(k), rng.normal(0, .1, k)], 1), rng.uniform(.40, .93, k) * (1 - .9 * np.abs(np.clip(x, -.3, .3))) * np.clip(1.15 - .9 * np.abs(x * 1.5), .3, 1), 'blade', srgb(np.array([(102, 116, 58), (118, 128, 68), (88, 102, 48), (138, 140, 84)])[rng.integers(0, 4, k)]), .45, .2, var=.1); flush(13)
for i in range(21): a = -1.45 + 2.9 * i / 20 + rng.normal(0, .06); r = rng.uniform(.45, .88) * (1 - .22 * abs(a)); e = np.array([math.sin(a) * r * .55, .06 + math.cos(a) * r]); stem(curve((0, 0), e, rng.normal(0, .1)), .006, .003, (106, 82, 60)); n = 74; an = rng.uniform(-np.pi, np.pi, n); leaves(np.repeat(np.array([[*e, rng.uniform(-.05, .05)]]), n, 0), np.stack([np.sin(an) + math.sin(a) * .6, np.cos(an) * .8 + math.cos(a) * .7, rng.normal(.3, .4, n)], 1), np.minimum(rng.uniform(.10, .135, n), .16), 'needle', srgb(np.array([(76, 94, 50), (90, 108, 58), (64, 80, 44)])[rng.integers(0, 3, n)]), .1, 0, var=.12)
flush(14)
for i in range(11): x = -.42 + .84 * i / 10; h = rng.uniform(.45, .95); b = curve((x, .99), (x + rng.normal(0, .04), .99 - h), rng.normal(0, .04), 18, rng.uniform(-.04, .04)); stem(b, .004, .002, (84, 74, 48)); n = int(h * 40); B, D = at(b, rng.random(n)); leaves(B, np.stack([rng.choice([-1, 1], n) * rng.uniform(.4, 1, n), -rng.uniform(.3, 1, n), rng.normal(.1, .3, n)], 1), rng.uniform(.05, .085, n), 'birch', srgb(np.array([(70, 94, 44), (84, 108, 52), (60, 82, 38)])[rng.integers(0, 3, n)]))
flush(15)
# ---------- scène et rendu
def material(): m = bpy.data.materials.new('m'); m.use_nodes = True; nt = m.node_tree; bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); a = nt.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'Col'; nt.links.new(a.outputs['Color'], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = 1; return m
MAT = material()
for k, (V, F, C, T) in enumerate(MESH):
    me = bpy.data.meshes.new('c%d' % k); me.vertices.add(len(V)); me.vertices.foreach_set('co', V.astype(np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index', F.astype(np.int32).ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start', np.arange(len(F)) * 4); me.polygons.foreach_set('use_smooth', np.ones(len(F), bool)); me.update(); me.validate(); ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    if len(ca.data) == len(V): ca.data.foreach_set('color', np.concatenate([C, np.ones((len(V), 1))], 1).astype(np.float32).ravel())
    me.materials.append(MAT); o = bpy.data.objects.new('c%d' % k, me); sc.collection.objects.link(o)
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = 4; co = bpy.data.objects.new('c', cam); co.location = (2, 2, 3); sc.collection.objects.link(co); sc.camera = co; w = bpy.data.worlds.new('w'); sc.world = w
sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 1; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = PX; sc.render.resolution_percentage = 100
pr = bpy.context.preferences.addons['cycles'].preferences
for t in ('OPTIX', 'CUDA'):
    try: pr.compute_device_type = t; pr.get_devices(); [setattr(d, 'use', d.type == t) for d in pr.devices]; sc.cycles.device = 'GPU'; break
    except Exception: pass
vl = sc.view_layers[0]; vl.use_pass_normal = vl.use_pass_diffuse_color = vl.use_pass_ambient_occlusion = True; w.light_settings.distance = .12; f = os.path.join(R, '..', '..', 'build', 'textures', 'foliage_raw.exr'); ims = sc.render.image_settings
try: ims.media_type = 'MULTI_LAYER_IMAGE'
except Exception: pass
ims.file_format = 'OPEN_EXR_MULTILAYER'; ims.color_depth = '32'; sc.render.filepath = f; bpy.ops.render.render(write_still=True)
i = oiio.ImageInput.open(f); ch, parts, k = [], [], 0
while i.seek_subimage(k, 0): sp = i.spec(); nm = sp.getattribute('name') or ''; parts.append(np.asarray(i.read_image(k, 0, 0, sp.nchannels, oiio.FLOAT)).reshape(sp.height, sp.width, -1)); ch += [c if '.' in c and len(c) > 2 else nm + '.' + c for c in sp.channelnames]; k += 1
i.close(); px = np.concatenate(parts, -1); os.remove(f)
def P(*names): return np.stack([px[..., next(k for k, c in enumerate(ch) if c.lower().endswith(n))] for n in names], -1)
al = np.clip(P('combined.a'), 0, 1); col = P('diffuse color.r', 'diffuse color.g', 'diffuse color.b') if any('diffuse color' in c.lower() for c in ch) else P('diffcol.r', 'diffcol.g', 'diffcol.b'); nr = P('normal.x', 'normal.y', 'normal.z'); ao = P('ambient occlusion.r') if any('ambient occ' in c.lower() for c in ch) else P('ao.r')
def blur(A, r):
    for ax in (0, 1): B = np.cumsum(np.pad(A, [(r + 1, r) if a == ax else (0, 0) for a in range(3)], mode='edge'), ax); A = (np.take(B, range(2 * r + 1, B.shape[ax]), ax) - np.take(B, range(0, B.shape[ax] - 2 * r - 1), ax)) / (2 * r + 1)
    return A
a1 = np.maximum(al, 1e-4); col, nr, ao = np.where(al > .02, col / a1, 0), np.where(al > .02, nr / a1, 0), np.where(al > .02, ao / a1, 0); D = np.concatenate([col, nr, ao], -1); fill, W = D * al, al.copy(); res = fill.copy(); wt = al.copy()
for r in (1, 3, 9, 27): b, bw = blur(fill, r), blur(W, r); g = np.clip(1 - wt, 0, 1) * (bw > 1e-3); res += g * b / np.maximum(bw, 1e-3); wt += g
D = res / np.maximum(wt, 1e-3); col, nr, ao = D[..., :3], D[..., 3:6], np.clip(D[..., 6:], 0, 1); nr /= np.maximum(1e-4, np.linalg.norm(nr, axis=-1, keepdims=True)); col = np.clip(col * (.55 + .45 * ao), 0, 1); s8 = np.where(col <= .0031308, col * 12.92, 1.055 * np.power(np.maximum(col, 1e-6), 1 / 2.4) - .055); green = np.clip((D[..., 1:2] - D[..., 2:3]) * 6 + .25, 0, 1)
def save(n, a): a = (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8); o = oiio.ImageOutput.create(n); q = oiio.ImageSpec(a.shape[1], a.shape[0], a.shape[2], oiio.UINT8); q.attribute('oiio:UnassociatedAlpha', 1); o.open(n, q); o.write_image(np.ascontiguousarray(a)); o.close()
save(os.path.join(OUT, 'foliage_a.png'), np.concatenate([s8, al], -1)); save(os.path.join(OUT, 'foliage_n.png'), np.concatenate([nr[..., :2] * .5 + .5, green, ao], -1)); print('OK feuillage', PX, 'faces', sum(len(m[1]) for m in MESH))
