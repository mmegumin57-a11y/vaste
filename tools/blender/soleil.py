# L'Arbre-Soleil (960 m depuis la V3 : voir « grandir ») : tronc tressé, racines, charpente, couronne de nuées dorées. Sorties : soleil.vmsh + soleil_a.png. python soleil.py
import numpy as np, os, sys
from PIL import Image
from meshbin import write
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'textures'); rng = np.random.default_rng(77); unit = lambda v: v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))
def texture():
    A = Image.open(os.path.join(T, 'foliage_a.png')).convert('RGBA'); s = A.width // 4; cell = A.crop((2 * s, 0, 3 * s, s)); N = 1024; acc = np.zeros((N, N, 4), np.float32); base = [cell.resize((k, k), Image.LANCZOS) for k in (120, 145, 175)]
    lob = [(.50, .52, .20), (.29, .40, .15), (.70, .36, .16), (.33, .70, .15), (.69, .69, .15), (.50, .22, .13), (.16, .56, .09), (.85, .54, .09), (.50, .84, .09)]; n = 250; pts = []
    for q in range(n): x, y, r = lob[rng.integers(len(lob)) if q % 3 else 0]; a = rng.random() * 6.283; d = r * np.sqrt(rng.random()); pts.append((x + d * np.cos(a), y + d * np.sin(a)))
    pts = np.array(pts); o = np.argsort(rng.random(n) * .8 + (1 - pts[:, 1]) * .5)
    for q, k in enumerate(o):
        im = base[rng.integers(3)].rotate(float(rng.random() * 360), Image.BICUBIC, expand=True); L = np.asarray(im, np.float32) / 255; h, w = L.shape[:2]; x = int(pts[k, 0] * N - w / 2); y = int(pts[k, 1] * N - h / 2); x0, y0, x1, y1 = max(0, x), max(0, y), min(N, x + w), min(N, y + h)
        if x1 <= x0 or y1 <= y0: continue
        P = L[y0 - y:y1 - y, x0 - x:x1 - x]; al = np.clip((P[..., 3:] - .25) * 1.8, 0, 1); lum = P[..., :3].mean(-1, keepdims=True) / .42; d = q / n; col = (np.array([.56, .33, .075]) * (1 - d) + np.array([1.0, .81, .37]) * d) * (.42 + .62 * lum) * rng.uniform(.84, 1.12) * (.50 + .55 * d); R = acc[y0:y1, x0:x1]; R[..., :3] = R[..., :3] * (1 - al) + col * al; R[..., 3:] = R[..., 3:] * (1 - al) + al
    m = acc[..., 3:] > .5; mean = (acc[..., :3] * m).sum((0, 1)) / m.sum(); rgb = np.where(acc[..., 3:] > .04, acc[..., :3] / np.maximum(acc[..., 3:], .04), mean); print('couverture', round(float(m.mean()), 3)); im = Image.fromarray((np.clip(np.concatenate([rgb, acc[..., 3:]], -1), 0, 1) * 255).astype(np.uint8), 'RGBA'); im.save(os.path.join(T, 'soleil_a.png'))
V, N_, U, C, F = [], [], [], [], []; base = 0
def tube(P, R, k=12, vt=26., wob=.12, ph=0., up=None):
    global base; P = np.asarray(P, float); R = np.asarray(R, float); n = len(P); t = unit(np.gradient(P, axis=0)); a = np.linspace(0, 2 * np.pi, k + 1); x = unit(np.cross(t[0], [0.13, .1, 1.] if abs(t[0][2]) < .8 else [1., 0, 0])); L = 0
    for i in range(n):
        x = unit(x - t[i] * x.dot(t[i])); y = np.cross(t[i], x); L += np.linalg.norm(P[i] - P[i - 1]) if i else 0; rr = R[i] * (1 + wob * np.sin(a * 3 + L / vt * 1.3 + ph) + wob * .5 * np.sin(a * 7 - L / vt * 2.1 + ph * 2)); rr[-1] = rr[0]; d = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; V.append(P[i] + d * rr[:, None]); N_.append(d); U.append(np.stack([a / 6.2832 * max(1, round(2 * np.pi * R.max() / vt)), np.full(k + 1, L / vt + 100)], 1)); C.append(np.tile([1, 0, 0, 1.], (k + 1, 1)))
        if i: o = base + (i - 1) * (k + 1); F.extend([[o + j, o + j + 1, o + j + k + 1] for j in range(k)] + [[o + j + 1, o + j + k + 2, o + j + k + 1] for j in range(k)])
    base += n * (k + 1)
def bez(a, b, c, d, n): t = np.linspace(0, 1, n)[:, None]; return a * (1 - t) ** 3 + 3 * b * t * (1 - t) ** 2 + 3 * c * t * t * (1 - t) + d * t ** 3
tips = []
def build():
    ns = 9
    for i in range(ns): # torons du tronc puis charpentières
        a0 = i / ns * 6.283 + rng.normal(0, .1); y = np.linspace(-6, 175, 26); tw = 1.75 * (y / 175); q = np.clip(y / 175, 0, 1); rad = 13.5 + 24 * np.exp(-np.clip(y, 0, None) / 15.) + 3.5 * q ** 2 + 1.6 * np.sin(y / 22 + i); P = np.stack([rad * np.cos(a0 + tw), y, rad * np.sin(a0 + tw)], 1); R = 9.6 - 3.0 * q + 3.2 * np.exp(-np.clip(y, 0, None) / 12.) + rng.normal(0, .3)
        ae = a0 + 1.75 + rng.normal(0, .25); L = rng.uniform(112, 158); h = rng.uniform(262, 345) if i % 3 else rng.uniform(345, 385); L = L if i % 3 else L * .45; e = np.array([L * np.cos(ae), h, L * np.sin(ae)]); p0 = P[-1]; t0 = unit(P[-1] - P[-2]); B = bez(p0, p0 + t0 * 58, e - np.array([np.cos(ae) * 62, 26 if i % 3 else 60, np.sin(ae) * 62]), e, 15); PP = np.concatenate([P, B[1:]]); RR = np.concatenate([R, np.linspace(R[-1], 2.4, 15)[1:]]); tube(PP, RR, 13, 26., .13, i); limb(B, np.linspace(R[-1], 2.4, 15), 0)
    for i in range(11): # racines
        a = i / 11 * 6.283 + rng.normal(0, .10); dz = (a - np.pi / 2 + np.pi) % (2 * np.pi) - np.pi
        if abs(dz) < .30: a += .42 * (1 if dz >= 0 else -1)
        L = rng.uniform(74, 104); s = np.linspace(0, 1, 15); r = 20 + (L - 20) * s; yy = 11 * np.exp(-s * 4.2) + 5.5 * np.exp(-((s - .52) / .16) ** 2) * rng.uniform(.2, 1.) - 4.5 * s ** 3 - .5; b = a + .30 * np.sin(s * 4.2 + i) * s; tube(np.stack([r * np.cos(b), yy, r * np.sin(b)], 1), 7.6 * (1 - s) ** .8 + 1.0, 10, 22., .16, i * 2.)
    tube(np.stack([np.zeros(8), np.linspace(-4, 180, 8), np.zeros(8)], 1), np.linspace(20, 14, 8), 12, 30., .05)
def limb(B, R, lv):
    n = len(B); k = 6 if lv == 0 else 4; out = unit(B[-1] - B[0])
    for j in range(k):
        i = int(n * (.30 + .66 * j / k)); p = B[i]; d = unit(out * .55 + rng.normal(0, .62, 3) + np.array([p[0], 0, p[2]]) / 260. + [0, .22, 0]); L = (rng.uniform(52, 84) if lv == 0 else rng.uniform(26, 44)); e = p + d * L; q = bez(p, p + unit(B[min(n - 1, i + 1)] - B[i - 1]) * L * .35, e - d * L * .3 + rng.normal(0, 5, 3), e + [0, L * .12, 0], 8); r0 = min(R[i] * .62, 4.2 if lv == 0 else 1.7); tube(q, np.linspace(r0, .55 if lv else 1.0, 8), 7 if lv == 0 else 5, 16., .08, j); tips.extend([q[-1], q[5]])
        if lv == 0: limb(q, np.linspace(r0, 1.0, 8), 1)
    tips.append(B[-1])
def cards():
    global base; T_ = np.array(tips); T_ = T_[T_[:, 1] > 205]; ctr = np.array([0, 300., 0]); L = []
    for t in T_: L.append(t + rng.normal(0, 1, (30, 3)) * [15, 9, 15] + [0, 5, 0])
    P = np.concatenate(L); m = 10500; d = unit(rng.normal(size=(m, 3)) * [1, .8, 1]); d[:, 1] = np.abs(d[:, 1]) * 1.05 - .22; an = np.arctan2(d[:, 2], d[:, 0]); lump = 1 + .15 * np.sin(an * 6 + 1) + .11 * np.sin(an * 11 + d[:, 1] * 9) + .06 * np.sin(an * 23 + d[:, 1] * 21); P = np.concatenate([P, ctr + d * np.array([186, 142, 186]) * lump[:, None] * rng.uniform(.82, 1.02, (m, 1))]); dp = np.linalg.norm((P - ctr) / [190, 142, 190], axis=1); P = P[dp > .34]; n = len(P); print(len(T_), 'extrémités', n, 'nuées')
    o = unit((P - ctr + [0, 30, 0]) / [190, 140, 190]); nm = unit(o * .75 + rng.normal(0, .62, (n, 3))); x = unit(np.cross(nm, rng.normal(size=(n, 3)))); y = np.cross(nm, x); S = rng.uniform(9, 17, n); g = np.array([[-.5, -.5], [.5, -.5], [.5, .5], [-.5, .5]]); W = P[:, None] + S[:, None, None] * (g[None, :, :1] * x[:, None] + g[None, :, 1:] * y[:, None]); w = W.reshape(-1, 3); V.append(w); s = unit((w - ctr + [0, 40, 0]) / [190, 140, 190]); N_.append(unit(s * .70 + np.repeat(nm, 4, 0) * .30)); U.append(np.tile(np.stack([g[:, 0] + .5, .5 - g[:, 1]], 1) * .992 + .004, (n, 1)))
    dep = np.linalg.norm((w - ctr) / [190, 142, 190], axis=1); bos = .5 + .5 * np.sin(np.arctan2(w[:, 2], w[:, 0]) * 6 + 1) * np.sin(w[:, 1] / 26.); ao = np.clip(.20 + .80 * np.clip((dep - .42) / .55, 0, 1), 0, 1) * np.clip(.58 + .46 * (w[:, 1] - 190) / 220, .45, 1) * (.80 + .20 * bos); C.append(np.stack([ao, np.repeat(rng.random(n), 4), np.clip((w[:, 1] - 200) / 250, 0, 1), np.ones(len(w))], 1)); q = base + np.arange(n)[:, None] * 4; F.extend(np.concatenate([q + [[0, 1, 2]], q + [[0, 2, 3]]]).tolist()); base += n * 4
def grandir(P): h = np.clip(P[:, 1] / 115, 0, 1); k = 1 + 1.05 * h * h * (3 - 2 * h); return np.stack([P[:, 0] * k, np.where(P[:, 1] > 0, P[:, 1] * 2.15, P[:, 1]), P[:, 2] * k], 1) # le pied garde sa place sur la terrasse, le reste double
texture() if 'texture' in sys.argv else None; build(); nb = len(F); cards(); print('triangles', nb, len(F) - nb, write('soleil', [dict(mat='soleil', v=grandir(np.concatenate(V)), n=np.concatenate(N_), uv=np.concatenate(U), c=np.concatenate(C), f=np.array(F))]))
