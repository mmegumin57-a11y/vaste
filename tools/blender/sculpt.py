# Sculptures par champs de distance et « surface nets » : gardien, tête géante, crâne, dauphin, coraux. Sortie build/models/*.sm (nv, ni, pos, nrm, ao, idx). python sculpt.py
import numpy as np, os, struct, sys
from concurrent.futures import ProcessPoolExecutor
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'build', 'models'); L = np.linalg.norm
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def ell(p, c, r): q = (p - c) / r; k = L(q, axis=-1); return (k - 1) * min(r)
def cap(p, a, b, ra, rb=None): rb = ra if rb is None else rb; a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return L(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
def box(p, c, h, r=.1): q = np.abs(p - np.array(c, float)) - (np.array(h, float) - r); return L(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def tor(p, c, R, r, ax=1): q = p - np.array(c, float); o = [i for i in range(3) if i != ax]; return np.hypot(np.hypot(q[..., o[0]], q[..., o[1]]) - R, q[..., ax]) - r
def nets(fn, lo, hi, step, name):
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / step).astype(int) + 1; ax = [lo[i] + np.arange(n[i]) * step for i in range(3)]; P = np.stack(np.meshgrid(*ax, indexing='ij'), -1).astype(np.float32); f = np.concatenate([fn(q) for q in np.array_split(P, max(1, n[0] // 12))]).astype(np.float32); s = f < 0
    cs = [f[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]; off = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]; sg = sum((c < 0).astype(int) for c in cs); act = (sg > 0) & (sg < 8); idx = np.full(act.shape, -1); I = np.argwhere(act); idx[act] = np.arange(len(I)); acc = np.zeros((len(I), 3)); cnt = np.zeros(len(I)); v = np.stack([c[act] for c in cs], 1)
    for a in range(8):
        for b in range(a + 1, 8):
            d = [abs(off[a][i] - off[b][i]) for i in range(3)]
            if sum(d) != 1: continue
            m = (v[:, a] < 0) != (v[:, b] < 0); t = v[m, a] / (v[m, a] - v[m, b]); acc[m] += np.array(off[a]) + t[:, None] * (np.array(off[b]) - np.array(off[a])); cnt[m] += 1
    pos = lo + (I + acc / cnt[:, None]) * step; F = []
    for d in range(3):
        u, w = (d + 1) % 3, (d + 2) % 3; sl0 = [slice(None)] * 3; sl1 = [slice(None)] * 3; sl0[d] = slice(0, -1); sl1[d] = slice(1, None); ch = s[tuple(sl0)] != s[tuple(sl1)]; E = np.argwhere(ch); E = E[(E[:, u] > 0) & (E[:, w] > 0) & (E[:, u] < n[u] - 1) & (E[:, w] < n[w] - 1)]; eu, ew = np.zeros(3, int), np.zeros(3, int); eu[u] = 1; ew[w] = 1; g = lambda e: idx[e[:, 0], e[:, 1], e[:, 2]]; q = np.stack([g(E - eu - ew), g(E - ew), g(E), g(E - eu)], 1); inn = s[E[:, 0], E[:, 1], E[:, 2]]; q = np.where(inn[:, None], q, q[:, ::-1]); F += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    F = np.concatenate(F); e = step * .6; nr = np.stack([fn(pos + e * np.eye(3)[i]) - fn(pos - e * np.eye(3)[i]) for i in range(3)], 1); nr /= np.maximum(1e-9, L(nr, axis=1, keepdims=True)); ao = np.ones(len(pos))
    for d, w in ((1.5, .5), (4, .35), (9, .22)): dd = d * step; ao -= w * np.clip((dd - fn(pos + nr * dd)) / dd, 0, 1)
    os.makedirs(O, exist_ok=True); open(os.path.join(O, name + '.sm'), 'wb').write(struct.pack('<II', len(pos), F.size) + pos.astype('<f4').tobytes() + nr.astype('<f4').tobytes() + (np.clip(ao, .15, 1) * 255).astype(np.uint8).tobytes().ljust((len(pos) + 3) // 4 * 4, b'\0') + F.astype('<u4').tobytes()); return f'{name}: {len(F)} triangles'
def gardien(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; a = np.arctan2(z, x); r = np.hypot(x, z * 1.18); h = np.clip(y / 18, 0, 1); robe = r - (6.0 - 3.3 * h ** .75 + .34 * (1 - h * .8) * np.sin(a * 13 + y * .10) + .16 * np.sin(a * 29)); robe = smax(robe, y - 19.5, 1.); robe = smax(robe, -y, .2) * .8; d = smin(robe, ell(p, [0, 19.6, -.1], [3.7, 4.0, 2.5]), 1.2)
    for s in (-1, 1): d = smin(d, ell(p, [s * 3.9, 22.4, 0], [1.9, 1.5, 1.8]), .5); d = smin(d, cap(p, [s * 4.0, 21.6, .1], [s * 4.5, 17.0, 1.9], 1.35, 1.15), .4); d = smin(d, cap(p, [s * 4.5, 17.0, 1.9], [s * .55, 15.1, 4.6], 1.3, .85), .35); d = smin(d, ell(p, [s * .5, 15.0 - s * .5, 4.7], [.8, .62, .8]), .2); d = smin(d, box(p, [s * 4.1, 23.2, 0], [1.5, .22, 1.6], .2), .1)
    d = smin(d, cap(p, [0, 22.5, 0], [0, 25, .2], 1.15), .5); hood = smax(ell(p, [0, 26.6, -.15], [2.05, 2.75, 2.2]), -ell(p, [0, 26.1, 1.9], [1.25, 1.95, 1.7]), .2); d = smin(d, hood, .35); face = ell(p, [0, 26.2, .25], [1.12, 1.7, 1.25]); face = smin(face, cap(p, [0, 26.7, 1.35], [0, 25.9, 1.62], .16, .26), .16); face = np.maximum(face, -box(p, [-.5, 26.62, 1.6], [.36, .10, .5], .05)); face = np.maximum(face, -box(p, [.5, 26.62, 1.6], [.36, .10, .5], .05)); d = np.minimum(d, face); d = smin(d, cap(p, [0, 29.1, -.2], [0, 31.4, -.9], .8, .08), .5)
    cape = smax(smax(np.hypot(x / 1.25, z + .4) - (6.4 - 2.2 * h + .45 * np.sin(a * 9 + 1)), z + 1.0, .5), smax(y - 23, -y, .3), .4) * .75; d = smin(d, cape, .5); ep = box(p, [0, 7.4, 5.0], [.95 - .0, 7.2, .26], .12); ep = np.minimum(ep, box(p, [0, 7.4, 5.0], [.22, 7.0, .40], .1)); ep = np.minimum(ep, box(p, [0, 14.2, 5.0], [2.9, .42, .46], .2)); ep = np.minimum(ep, cap(p, [0, 14.4, 5.0], [0, 17.2, 5.0], .36)); ep = np.minimum(ep, ell(p, [0, 17.7, 5.0], [.72, .72, .72])); d = np.minimum(d, ep); return np.minimum(d, box(p, [0, -1.2, .6], [8, 1.4, 7.4], .15))
def tete(p):
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]; q = np.stack([x, y, z], -1); d = ell(q, [0, 7, -.4], [5.0, 6.9, 5.0]); d = smin(d, box(q, [0, 3.2, .6], [3.5, 3.0, 3.7], 1.6), 1.6); d = smin(d, ell(q, [2.35, 5.0, 3.0], [1.7, 1.9, 1.5]), 1.); d = smin(d, box(q, [1.9, 8.5, 4.0], [1.75, .36, .7], .3), .5); d = smax(d, -ell(q, [1.95, 7.5, 4.9], [1.55, .72, 1.1]), .35); d = smin(d, ell(q, [1.95, 7.35, 3.75], [1.18, .62, .78]), .12); d = np.maximum(d, -box(q, [1.95, 7.28, 4.7], [1.0, .035, .6], .02)); d = smin(d, cap(q, [0, 8.6, 4.2], [0, 5.9, 5.55], .55, .82), .5); d = smin(d, ell(q, [.72, 5.65, 4.85], [.55, .45, .62]), .25)
    d = smin(d, ell(q, [0, 4.35, 4.3], [2.05, .40, .75]), .18); d = smin(d, ell(q, [0, 3.62, 4.25], [1.75, .46, .74]), .18); d = np.maximum(d, -box(q, [0, 3.98, 4.9], [2.0, .05, .7], .03)); d = smin(d, ell(q, [0, 2.0, 3.8], [1.4, .85, 1.0]), .6); d = smin(d, box(q, [4.9, 6.2, -.2], [.42, 2.3, .95], .35), .3); d = np.maximum(d, -ell(q, [5.5, 4.7, -.2], [.4, .55, .4])); a = np.arctan2(z, x)
    for i, (h, r) in enumerate([(10.3, 5.05), (11.7, 4.5), (13.0, 3.7), (14.2, 2.6)]): d = smin(d, smax(np.hypot(q[..., 0], q[..., 2] + .4) - r * (1 + .02 * np.sin(a * 18)), np.abs(y - h) - .62, .22), .15)
    d = smin(d, ell(q, [0, 15.3, -.4], [1.4, 1.5, 1.4]), .3); return d + .12 * np.sin(p[..., 0] * 1.7 + 1) * np.sin(p[..., 1] * 2.1) * np.sin(p[..., 2] * 1.9)
def crane(p):
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]; q = np.stack([x, y, z], -1); d = ell(q, [0, 5.2, -3.2], [4.7, 3.7, 5.4]); d = smin(d, cap(q, [0, 5.0, 0], [0, 3.4, 14.5], 3.1, 1.7), 1.6); d = smin(d, cap(q, [2.9, 4.4, -1.5], [1.3, 3.1, 13.5], 1.5, .8), .8); d = smin(d, cap(q, [2.2, 7.3, -1.5], [1.1, 5.2, 9.5], .9, .45), .8); d = smax(d, -ell(q, [3.7, 5.5, 1.6], [1.9, 1.45, 2.0]), .3); d = smax(d, -ell(q, [1.05, 4.9, 13.4], [.55, .7, 1.4]), .2); d = smax(d, -ell(q, [3.9, 4.6, -4.4], [1.5, 1.6, 1.9]), .4); d = smax(d, -box(q, [0, 1.35, 5.0], [2.2, 1.35, 11], .7), .4)
    for i in range(11): zz = 1.6 + i * 1.22; xx = 2.75 - .125 * i; l = 2.6 if i in (8, 9) else 1.35 + .35 * np.sin(i * 1.9); d = smin(d, cap(q, [xx, 2.6 - .04 * i, zz], [xx * .96, 2.6 - l, zz + .3], .42, .06), .1)
    pt = [[2.6, 7.6, -5.0], [4.6, 9.6, -8.5], [6.2, 10.4, -13], [6.6, 9.4, -17.5], [5.8, 7.6, -20.5]]; rr = [1.25, 1.0, .72, .42, .1]
    for i in range(4): d = smin(d, cap(q, pt[i], pt[i + 1], rr[i], rr[i + 1]), .25)
    jaw = cap(q, [3.0, .6, -3.0], [1.1, -1.7, 13.8], .95, .8); jaw = smin(jaw, cap(q, [0, -1.8, 14.0], [1.2, -1.75, 13.6], .85), .4)
    for i in range(10): t = i / 10; jaw = smin(jaw, cap(q, [2.4 - 1.25 * t, -.6 - .9 * t, 2 + i * 1.18], [2.3 - 1.2 * t, .8 - .8 * t, 2.2 + i * 1.18], .34, .05), .1)
    d = np.minimum(d, jaw); return d + .10 * np.sin(p[..., 0] * 2.3) * np.sin(p[..., 1] * 2.7 + 1) * np.sin(p[..., 2] * 1.6)
def corail(kind, seed):
    r = np.random.default_rng(seed); seg = []
    if kind == 0:
        def br(a, d, l, w, k):
            b = a + d * l; seg.append((a, b, w, w * .8))
            if k: [br(b, (lambda v: v / L(v))(d + r.normal(0, .55, 3) + [0, .12, 0]), l * .8, w * .78, k - 1) for _ in range(3 if k > 2 else 2)]
        for _ in range(4): v = r.normal(0, .5, 3) + [0, 1, 0]; br(np.array([0, 0, 0.]), v / L(v), .52, .13, 4)
        def f(p):
            d = np.full(p.shape[:-1], 9.)
            for a, b, w0, w1 in seg: d = smin(d, cap(p, a, b, w0, w1), .04)
            return d
        return f
    if kind == 1:
        def f(p): d = ell(p, [0, .35, 0], [1.05, .8, .95]); u = p * 7; return d * .8 + .045 * np.abs(np.sin(u[..., 0] + 1.7 * np.sin(u[..., 2] * .8 + u[..., 1])) + np.sin(u[..., 2] + 1.6 * np.sin(u[..., 0] * .7))) - .03
        return f
    def f(p): # éventail
        x, y, z = p[..., 0], p[..., 1], p[..., 2] + .16 * np.sin(p[..., 0] * 2); a = np.arctan2(x, y); q = np.hypot(x, y); g = np.minimum(np.abs(np.sin(a * 13 + .8 * np.sin(q * 5))), np.abs(np.sin(q * 11 + a * 2))); return np.maximum(np.maximum(np.abs(z) - .05 + .06 * g, q - 1.55 - .12 * np.sin(a * 5)), np.abs(a) - 1.15)
    return f
JOB = {'gardienb': (gardien, [-8.6, -.6, -8.4], [8.6, 32, 8.4], .66), 'teteb': (tete, [-6.4, -.4, -6.6], [6.4, 17.4, 7.4], .50), 'corail0b': (corail(0, 5), [-1.9, -.1, -1.9], [1.9, 2.6, 1.9], .15), 'corail1b': (corail(1, 1), [-1.3, -.2, -1.3], [1.3, 1.4, 1.3], .15), 'corail2b': (corail(2, 1), [-1.8, 0, -.5], [1.8, 1.8, .5], .11), 'gardien': (gardien, [-8.6, -.6, -8.4], [8.6, 32, 8.4], .30), 'tete': (tete, [-6.4, -.4, -6.6], [6.4, 17.4, 7.4], .22), 'crane': (crane, [-8.4, -3.4, -21.5], [8.4, 11.8, 17], .32), 'corail0': (corail(0, 5), [-1.9, -.1, -1.9], [1.9, 2.6, 1.9], .075), 'corail1': (corail(1, 1), [-1.3, -.2, -1.3], [1.3, 1.4, 1.3], .07), 'corail2': (corail(2, 1), [-1.8, 0, -.5], [1.8, 1.8, .5], .06)}
if __name__ == '__main__':
    for n, (f, lo, hi, st) in JOB.items():
        if len(sys.argv) < 2 or n in sys.argv[1:]: print(nets(f, lo, hi, st, n), flush=True)
