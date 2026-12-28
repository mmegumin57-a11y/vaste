# Boîte à outils de modélisation des véhicules (numpy pur). Repère de travail : x avant, y haut, z droite. Écriture au repère Godot (avant = -Z).
import itertools, numpy as np, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender'))
from meshbin import write
PI = np.pi
PAINT, PAINT2, GLOSS, RUBBER, CHROME, METAL, GLASS, LAMP, TAIL, TURN, LEATHER, ACCENT, DISC, CALIPER, TYRE, PLATE, GRILLE, WOOD, CLOTH, NEON, CARBON, HOT, JET, WHITE, PLASTIC, CLEAR, ECRAN = range(27)
DET = [1.] # finesse des détails (niveau de détail 1 : 0,3)
A = lambda *a: np.asarray(a if len(a) > 1 else a[0], float)
unit = lambda v: v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))
mix = lambda a, b, t: a + (b - a) * t
def pch(pts, x): # interpolation cubique monotone
    P = np.array(sorted(map(tuple, pts)), float); X, Y = P[:, 0], P[:, 1]
    if len(X) == 1: return np.full_like(np.asarray(x, float), Y[0])
    h = np.diff(X); d = np.diff(Y) / h; m = np.zeros(len(X)); m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(X) - 1):
        if d[i - 1] * d[i] > 0: w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]; m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    x = np.clip(np.asarray(x, float), X[0], X[-1]); i = np.clip(np.searchsorted(X, x) - 1, 0, len(h) - 1); t = (x - X[i]) / h[i]
    return Y[i] * (1 + 2 * t) * (1 - t) ** 2 + m[i] * h[i] * t * (1 - t) ** 2 + Y[i + 1] * t * t * (3 - 2 * t) + m[i + 1] * h[i] * t * t * (t - 1)
def curve(pts, x, s=.07): # lissée (sigma en mètres) pour des reflets continus
    if np.isscalar(pts): return np.full(len(x), float(pts))
    X = np.linspace(x.min(), x.max(), 400); y = pch(pts, X); k = max(1, int(3 * s / (X[1] - X[0]))); w = np.exp(-.5 * (np.arange(-k, k + 1) * (X[1] - X[0]) / max(s, 1e-6)) ** 2); w /= w.sum(); q = np.concatenate([2 * y[0] - y[k:0:-1], y, 2 * y[-1] - y[-2:-k - 2:-1]]); return np.interp(x, X, np.convolve(q, w, 'valid'))
def resample(P, n): P = np.asarray(P, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); t = np.linspace(0, d[-1], n); return np.stack([np.interp(t, d, P[:, k]) for k in range(P.shape[1])], 1)
def spline(P, n): # Catmull-Rom passant par les points
    P = np.asarray(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); o = []
    for i in range(1, len(Q) - 2): t = np.linspace(0, 1, 12, endpoint=False)[:, None]; a, b, c, d = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return resample(np.concatenate(o + [P[-1:]]), n)
def rot(ax, a): c, s = np.cos(a), np.sin(a); x, y, z = unit(A(ax)); return A([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s], [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s], [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])
ECO = [False] # vrai : les petites boîtes arrondies passent à 44 triangles au lieu de 108, bords lissés par les normales (motos)
class Mesh:
    def __init__(s): s.V, s.N, s.U, s.C, s.F, s.k = [], [], [], [], [], 0
    def add(s, v, n, f, mat, uv=None, ao=1., g=0.):
        v = np.asarray(v, float).reshape(-1, 3); m = len(v); f = np.asarray(f, int).reshape(-1, 3); s.V.append(v); s.N.append(np.asarray(n, float).reshape(-1, 3)); s.U.append(np.zeros((m, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 2)); c = np.zeros((m, 4)); c[:, 0] = np.broadcast_to(np.reshape(ao, -1) if np.ndim(ao) else ao, m); c[:, 1] = np.broadcast_to(np.reshape(g, -1) if np.ndim(g) else g, m); c[:, 3] = (mat * 8 + 4) / 255.; s.C.append(c); s.F.append(f + s.k); s.k += m
    def grid(s, P, mat, flip=False, N=None, uv=None, ao=1., g=0., keep=None, cu=False, cv=False):
        P = np.asarray(P, float); nu, nv = P.shape[:2]
        if N is None:
            du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1)
            if cu: du[0] = du[-1] = (P[1] - P[-2]) / 2
            if cv: dv[:, 0] = dv[:, -1] = (P[:, 1] - P[:, -2]) / 2
            N = np.cross(du, dv); L = np.linalg.norm(N, axis=2); bad = L < 1e-10
            if bad.any():
                for _ in range(3): Nb = sum(np.roll(N, k, a) for k in (1, -1) for a in (0, 1)); N = np.where(bad[..., None], Nb, N)
            N = unit(N) * (-1 if flip else 1)
        if uv is None: a = np.concatenate([np.zeros((1, nv)), np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2), 0)]); b = np.concatenate([np.zeros((nu, 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2), 1)], 1); uv = np.stack([a, b], -1)
        i, j = np.meshgrid(np.arange(nu - 1), np.arange(nv - 1), indexing='ij'); q = i * nv + j; Q = np.stack([q, q + nv, q + nv + 1, q + 1], -1)
        if keep is not None: Q = Q[keep]
        Q = Q.reshape(-1, 4); Q = Q[:, ::-1] if flip else Q; F = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); p = P.reshape(-1, 3); ar = np.linalg.norm(np.cross(p[F[:, 1]] - p[F[:, 0]], p[F[:, 2]] - p[F[:, 0]]), axis=1); s.add(P, N, F[ar > 1e-9], mat, uv, ao, g); return N
    def rbox(s, c, size, r, mat, R=None, fine=False, ao=1., tp=(1, 1)): # boîte à arêtes arrondies ; tp = rétrécissement en haut (x, z)
        if mat == PLATE: return s.plaque(c, size, R)
        if DET[0] < .5 and tp == (1, 1): return s.box(c, size, mat, R, ao)
        if ECO[0] and tp == (1, 1) and not fine: return s.biseau(c, size, min(r, min(size) * .49) * .8, mat, R, ao)
        fine = fine and DET[0] > .5
        h = A(size) / 2; r = min(r, h.min() * .98); t = [np.array([-1, -1 + r / k * .3, -1 + r / k, 1 - r / k, 1 - r / k * .3, 1]) * k if fine else np.array([-1, -1 + r / k, 1 - r / k, 1]) * k for k in h]; R = np.eye(3) if R is None else R
        for ax in range(3):
            for sg in (-1, 1):
                a, b = (ax + 1) % 3, (ax + 2) % 3; X, Y = np.meshgrid(t[a], t[b], indexing='ij'); P = np.zeros(X.shape + (3,)); P[..., a], P[..., b], P[..., ax] = X, Y, sg * h[ax]; core = np.clip(P, -(h - r), h - r); n = unit(P - core); Q = core + n * r; k = (Q[..., 1] / h[1] + 1) / 2; Q[..., 0] *= mix(1, tp[0], k); Q[..., 2] *= mix(1, tp[1], k); s.grid(Q @ R.T + A(c), mat, sg < 0, N=n @ R.T, ao=ao)
    def biseau(s, c, size, r, mat, R=None, ao=1.): # boîte à bords biseautés : normales de face, donc arrondi à l'œil
        h = A(size) / 2; R = np.eye(3) if R is None else R; V, N, F, ix = [], [], [], {}
        for ax in range(3):
            for sg in (-1, 1):
                for q in itertools.product((-1, 1), repeat=3):
                    if q[ax] == sg: ix[ax, q] = len(V); v = A(q) * (h - r); v[ax] = sg * h[ax]; n = np.zeros(3); n[ax] = sg; V.append(v); N.append(n)
        T = lambda *k: F.append(k if np.dot(np.cross(V[k[1]] - V[k[0]], V[k[2]] - V[k[0]]), V[k[0]] + V[k[1]] + V[k[2]]) > 0 else k[::-1])
        def sq(a, b, c_, d): T(a, b, c_); T(a, c_, d)
        for ax in range(3):
            a, b = (ax + 1) % 3, (ax + 2) % 3; Q = lambda sa, sb, sx: tuple(sa if i == a else sb if i == b else sx for i in range(3))
            for sg in (-1, 1): sq(*[ix[ax, Q(i, j, sg)] for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)): sq(ix[a, Q(i, j, -1)], ix[a, Q(i, j, 1)], ix[b, Q(i, j, 1)], ix[b, Q(i, j, -1)])
        for q in itertools.product((-1, 1), repeat=3): T(ix[0, q], ix[1, q], ix[2, q])
        V, N = A(V) if 0 else np.array(V), np.array(N); k = np.argmax(np.abs(N), 1); uv = np.array([[v[(i + 1) % 3], v[(i + 2) % 3]] for v, i in zip(V, k)]); s.add(V @ R.T + A(c), N @ R.T, F, mat, uv, ao)
    def plaque(s, c, size, R=None): # plaque d'immatriculation : UV de 0 à 1 lues depuis l'extérieur, COLOR.g = 1 pour le format carré
        h = A(size) / 2; R = np.eye(3) if R is None else R; g = 1. if size[2] < .3 else 0.
        for sg in (-1, 1):
            z = np.array([-h[2], h[2]]); y = np.array([-h[1], h[1]]); Y, Z = np.meshgrid(y, z, indexing='ij'); P = np.stack([np.full(Y.shape, sg * h[0]), Y, Z], -1); u = (Z / h[2] + 1) / 2; uv = np.stack([u if sg < 0 else 1 - u, 1 - (Y / h[1] + 1) / 2], -1)
            s.grid(P @ R.T + A(c), PLATE, sg < 0, N=np.broadcast_to(R @ A(sg, 0, 0), (2, 2, 3)), uv=uv, g=g)
    def tube(s, P, r, k, mat, cap=True, el=(1, 1), up=None, ao=1.):
        P = np.asarray(P, float); k = max(4, int(k * (.45 + .55 * DET[0]))); cap = cap and DET[0] > .5; n = len(P); r = np.broadcast_to(np.asarray(r, float), n); T = unit(np.gradient(P, axis=0)); x = unit(np.cross(T[0], A(up) if up is not None else ([0, 1, 0] if abs(T[0][1]) < .9 else [1, 0, 0]))); a = np.linspace(0, 2 * PI, k + 1); O = []; NN = []
        for i in range(n): x = unit(x - T[i] * x.dot(T[i])); y = np.cross(T[i], x); O.append(P[i] + r[i] * (np.cos(a)[:, None] * x * el[0] + np.sin(a)[:, None] * y * el[1])); NN.append(unit(np.cos(a)[:, None] * x / el[0] + np.sin(a)[:, None] * y / el[1]))
        O, NN = np.array(O), np.array(NN); s.grid(O, mat, False, N=NN, ao=ao); F0 = s.F[-1]; v = O.reshape(-1, 3); c = np.cross(v[F0[:1, 1] - F0.min()] - v[F0[:1, 0] - F0.min()], v[F0[:1, 2] - F0.min()] - v[F0[:1, 0] - F0.min()]); 
        if (c * NN.reshape(-1, 3)[F0[0, 0] - F0.min()]).sum() < 0: s.F[-1] = F0[:, ::-1]
        if cap:
            for i, sg in ((0, -1), (n - 1, 1)):
                if r[i] < 1e-4: continue
                m = np.concatenate([[P[i]], O[i, :-1]]); f = [[0, j + 1, (j + 1) % k + 1] for j in range(k)]; nr = np.cross(m[f[0][1]] - m[0], m[f[0][2]] - m[0]); f = f if nr.dot(T[i] * sg) > 0 else [q[::-1] for q in f]; s.add(m, np.repeat((T[i] * sg)[None], k + 1, 0), f, mat, ao=ao)
    def lathe(s, prof, c, ax, k, mat, sharp=(), ao=1., g=0., a0=0., a1=2 * PI): # profil (le long de l'axe, rayon)
        k = max(8, int(k * (.3 + .7 * DET[0]))); ax = unit(A(ax)); x = unit(np.cross(ax, [0, 1, 0] if abs(ax[1]) < .9 else [1, 0, 0])); y = np.cross(ax, x); prof = np.asarray(prof, float); a = np.linspace(a0, a1, k + 1); cuts = [0, *sharp, len(prof) - 1]
        for u, w in zip(cuts[:-1], cuts[1:]):
            q = prof[u:w + 1]; t = np.gradient(q, axis=0) if len(q) > 1 else None; nr = np.stack([-t[:, 1], t[:, 0]], 1); nr = unit(nr); P = A(c) + q[:, None, :1] * ax + q[:, None, 1:] * (np.cos(a)[None, :, None] * x + np.sin(a)[None, :, None] * y); N = nr[:, None, :1] * ax + nr[:, None, 1:] * (np.cos(a)[None, :, None] * x + np.sin(a)[None, :, None] * y); uv = np.stack(np.broadcast_arrays(a[None, :] * q[:, 1:2].max(), q[:, 1:2]), -1); s.grid(P, mat, True, N=N, uv=uv, ao=ao, g=g); F0 = s.F[-1] - (s.k - P.shape[0] * P.shape[1]); v = P.reshape(-1, 3)
            if len(F0):
                j = len(F0) // 2; c0 = np.cross(v[F0[j, 1]] - v[F0[j, 0]], v[F0[j, 2]] - v[F0[j, 0]])
                if c0.dot(N.reshape(-1, 3)[F0[j]].sum(0)) < 0: s.F[-1] = s.F[-1][:, ::-1]
    def ball(s, c, e, mat, k=14, R=None, ao=1.): t, a = np.linspace(0, PI, k // 2 + 2), np.linspace(0, 2 * PI, k + 1); e = np.broadcast_to(np.asarray(e, float), 3); d = np.stack([np.sin(t)[:, None] * np.cos(a), np.broadcast_to(np.cos(t)[:, None], (len(t), len(a))), np.sin(t)[:, None] * np.sin(a)], -1); R = np.eye(3) if R is None else R; s.grid((d * e) @ R.T + A(c), mat, True, N=unit(d / e) @ R.T, ao=ao)
    def join(s, o, mirror=False, R=None, t=(0, 0, 0)):
        for v, n, u, c, f in zip(o.V, o.N, o.U, o.C, o.F):
            f = f - 0; v, n = v.copy(), n.copy()
            if mirror: v[:, 2] *= -1; n[:, 2] *= -1
            if R is not None: v, n = v @ R.T, n @ R.T
            s.V.append(v + A(t)); s.N.append(n); s.U.append(u); s.C.append(c); s.F.append((f[:, ::-1] if mirror else f) + s.k)
        s.k += o.k; return s
    def arr(s): return np.concatenate(s.V), np.concatenate(s.N), np.concatenate(s.U), np.concatenate(s.C), np.concatenate(s.F)
def save(name, M, dz=0.): # M : Mesh opaque, ou dict {matière: Mesh}
    D = M if isinstance(M, dict) else {'car': M}; S = []
    for k, m in D.items():
        if not m.V: continue
        v, n, u, c, f = m.arr(); cv = lambda a: np.stack([a[:, 2], a[:, 1], -a[:, 0]], 1); S.append(dict(mat=k, v=cv(v) + [0, dz, 0], n=cv(unit(n)), uv=u, c=c, f=f[:, ::-1]))
    return write(name, S)
class Proj: # carte de profondeur orthographique d'un maillage, pour poser les détails sur la carrosserie
    def __init__(s, M, ax, sg, res=.005, pad=.03, only=None):
        V, N, _, C, F = M.arr() if isinstance(M, Mesh) else M; s.ax, s.sg, s.res = ax, sg, res; s.ab = [i for i in range(3) if i != ax]; a, b = s.ab
        if only is not None: m = np.isin(np.round((C[F[:, 0], 3] * 255 - 4) / 8).astype(int), only); F = F[m]
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F[fn[:, ax] * sg > 1e-12]; U = np.unique(F); s.o = V[U][:, [a, b]].min(0) - pad; W, H = (((V[U][:, [a, b]].max(0) + pad - s.o) / res).astype(int) + 2); Z = np.full((W, H), -1e9); NN = np.zeros((W, H, 3)); T = (V[F][:, :, [a, b]] - s.o) / res; D = V[F][:, :, ax] * sg; Nt = N[F]; lo = np.maximum(np.floor(T.min(1)).astype(int), 0); hi = np.ceil(T.max(1)).astype(int) + 1
        for q in range(len(F)):
            (x0, y0), (x1, y1) = lo[q], hi[q]; p0, p1, p2 = T[q]; X, Y = np.meshgrid(np.arange(x0, min(x1, W)), np.arange(y0, min(y1, H)), indexing='ij'); d = (p1[0] - p0[0]) * (p2[1] - p0[1]) - (p2[0] - p0[0]) * (p1[1] - p0[1])
            if abs(d) < 1e-9: continue
            w1 = ((X - p0[0]) * (p2[1] - p0[1]) - (p2[0] - p0[0]) * (Y - p0[1])) / d; w2 = ((p1[0] - p0[0]) * (Y - p0[1]) - (X - p0[0]) * (p1[1] - p0[1])) / d; w0 = 1 - w1 - w2; m = (w0 > -.03) & (w1 > -.03) & (w2 > -.03)
            if not m.any(): continue
            z = w0 * D[q, 0] + w1 * D[q, 1] + w2 * D[q, 2]; sz = Z[x0:x1, y0:y1]; m &= z > sz; sz[m] = z[m]; NN[x0:x1, y0:y1][m] = (w0[..., None] * Nt[q, 0] + w1[..., None] * Nt[q, 1] + w2[..., None] * Nt[q, 2])[m]
        for _ in range(14): # débordement de quelques pixels
            e = Z < -1e8
            if not e.any(): break
            for k, ax2 in ((1, 0), (-1, 0), (1, 1), (-1, 1)): r = np.roll(Z, k, ax2); m = e & (r > -1e8) & (Z < -1e8); Z[m] = r[m]; NN[m] = np.roll(NN, k, ax2)[m]
        s.Z, s.N = Z, NN
    def at(s, p):
        p = np.asarray(p, float); q = (p - s.o) / s.res; i = np.clip(q.astype(int), 0, A(s.Z.shape).astype(int) - 2); f = np.clip(q - i, 0, 1); x, y = i[..., 0], i[..., 1]; fx, fy = f[..., 0], f[..., 1]; W = np.stack([(1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy], -1); I = [(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)]; zz = np.stack([s.Z[k] for k in I], -1); ok = zz > -1e8; W = W * ok; W = W / np.maximum(W.sum(-1, keepdims=True), 1e-9); z = (np.where(ok, zz, 0) * W).sum(-1); n = unit(sum(s.N[k] * W[..., j:j + 1] for j, k in enumerate(I))); P = np.zeros(p.shape[:-1] + (3,)); P[..., s.ab[0]], P[..., s.ab[1]], P[..., s.ax] = p[..., 0], p[..., 1], z * s.sg; return P, n
    def strip(s, M, a, b, mat, off=.003, m=6, n=None, step=.03, ao=1., g=0., smooth=False, luv=False): # surface réglée entre deux lignes 2D, posée sur la forme
        f = spline if smooth else resample; a, b = np.asarray(a, float), np.asarray(b, float); n = n or max(3, int(max(np.linalg.norm(np.diff(a, axis=0), axis=1).sum(), np.linalg.norm(np.diff(b, axis=0), axis=1).sum()) / step * DET[0]) + 2); n, m = max(4, int(n * min(1, DET[0] + .15))), max(2, int(m * min(1, DET[0] + .15))); a, b = f(a, n), f(b, n); t = np.linspace(0, 1, m); p = a[:, None] * (1 - t)[None, :, None] + b[:, None] * t[None, :, None]; P, N = s.at(p); P = P + N * off; c = np.cross(P[n // 2, m // 2] - P[n // 2 - 1, m // 2], P[n // 2, m // 2] - P[n // 2, m // 2 - 1]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, m // 2], axis=0), axis=1))]); wd = np.linalg.norm(P[:, 0] - P[:, -1], axis=1); uv = p if not luv else np.stack(np.broadcast_arrays(L[:, None], t[None]), -1); M.grid(P, mat, c.dot(N[n // 2, m // 2]) < 0, N=N, uv=uv, ao=ao, g=np.broadcast_to(wd[:, None], (n, m)) if luv else g); return P, N
    def line(s, M, p, w, mat, off=.0015, step=.03, closed=False, smooth=False, ao=1., g=0.):
        p = np.asarray(p, float); p = np.concatenate([p, p[:1]]) if closed else p; n = max(4, int(np.linalg.norm(np.diff(p, axis=0), axis=1).sum() / step * DET[0]) + 2); p = (spline if smooth else resample)(p, n); t = np.gradient(p, axis=0)
        if closed: t[0] = t[-1] = (p[1] - p[-2]) / 2
        t = unit(t); q = np.stack([-t[:, 1], t[:, 0]], 1) * w / 2; return s.strip(M, p - q, p + q, mat, off, 2, n, ao=ao, g=g)
    def loop(s, M, a, b, w, mat, off=.004, smooth=False): f = spline if smooth else resample; a, b = f(np.asarray(a, float), 24), f(np.asarray(b, float), 24); s.line(M, np.concatenate([a, b[::-1]]), w, mat, off, .02, True)
def rsec(K, r, nc=6, ns=5, crown=None): # section à coins arrondis ; K : (stations, points, 2), r par coin intérieur
    S, k = K.shape[:2]; r = np.broadcast_to(np.asarray(r, float), (S, k - 2)) if np.ndim(r) < 2 else r; d = np.diff(K, axis=1); L = np.maximum(np.linalg.norm(d, axis=2), 1e-6); d = d / L[..., None]; e = np.minimum(np.minimum(r, L[:, :-1] * .47), L[:, 1:] * .47); a = np.concatenate([K[:, :1], K[:, 1:-1] + d[:, 1:] * e[..., None]], 1); b = np.concatenate([K[:, 1:-1] - d[:, :-1] * e[..., None], K[:, -1:]], 1); out, mk = [], []; ns = [ns] * (k - 1) if np.isscalar(ns) else ns; tot = 0
    for i in range(k - 1):
        t = np.linspace(0, 1, ns[i], endpoint=i == k - 2)[None, :, None]; seg = a[:, i:i + 1] * (1 - t) + b[:, i:i + 1] * t
        cw = None if crown is None else crown[i]
        if cw is not None and (isinstance(cw, str) or cw): cw = ((K[:, i + 1, 0] - K[:, i, 0]) / np.maximum(4 * L[:, i], 1e-3))[:, None, None] if isinstance(cw, str) else cw; nn = np.stack([-d[:, i, 1], d[:, i, 0]], 1)[:, None]; seg = seg + nn * cw * 4 * t * (1 - t) * np.linalg.norm(b[:, i] - a[:, i], axis=1)[:, None, None]
        out.append(seg); mk.append((tot, tot + ns[i])); tot += ns[i]
        if i < k - 2: t = np.linspace(0, 1, nc, endpoint=False)[None, :, None]; c = K[:, i + 1:i + 2]; out.append(b[:, i:i + 1] * (1 - t) ** 2 + 2 * c * t * (1 - t) + a[:, i + 1:i + 2] * t * t); tot += nc
    return np.concatenate(out, 1), mk
class Surf: # surface paramétrée par une grille, évaluée en indices réels
    def __init__(s, P, N): s.P, s.N = P, N
    def ev(s, u, v): u, v = np.broadcast_arrays(np.clip(u, 0, s.P.shape[0] - 1.0001), np.clip(v, 0, s.P.shape[1] - 1.0001)); i, j = u.astype(int), v.astype(int); a, b = (u - i)[..., None], (v - j)[..., None]; f = lambda X: (X[i, j] * (1 - a) + X[i + 1, j] * a) * (1 - b) + (X[i, j + 1] * (1 - a) + X[i + 1, j + 1] * a) * b; return f(s.P), unit(f(s.N))
    def sub(s, M, u0, u1, v0, v1, mat, off=.005, nu=18, nv=8, ao=1., g=0., edge=0.): # sous-surface décalée ; u0/u1 peuvent dépendre de v (tableau nv)
        t, w = np.linspace(0, 1, nu)[:, None], np.linspace(v0, v1, nv)[None]; u = np.asarray(u0) * (1 - t) + np.asarray(u1) * t; P, N = s.ev(np.broadcast_to(u, (nu, nv)), np.broadcast_to(w, (nu, nv))); Q = P + N * off; c = np.cross(Q[nu // 2, nv // 2] - Q[nu // 2 - 1, nv // 2], Q[nu // 2, nv // 2] - Q[nu // 2, nv // 2 - 1]); fl = c.dot(N[nu // 2, nv // 2]) < 0; M.grid(Q, mat, fl, N=N, uv=np.stack([Q[..., 0], Q[..., 2] + Q[..., 1]], -1), ao=ao, g=g); return Q, N
COINS = [(0, 45, 90)] # arrondi des arêtes d'une barre ; (12, 78) : barres plus légères
def bar(s, P, w, t, mat, up=(0, 0, 1), rr=.45, cap=True, ao=1.): # barre à section rectangulaire arrondie ; w largeur, t épaisseur (le long de up), variables
    P = np.asarray(P, float); n = len(P); w, t = np.broadcast_to(np.asarray(w, float), n) / 2, np.broadcast_to(np.asarray(t, float), n) / 2; T = unit(np.gradient(P, axis=0)); U = np.broadcast_to(np.asarray(up, float), (n, 3)); X = unit(np.cross(T, U)); Y = np.cross(X, T); c = []
    for a0, (sx, sy) in zip((0, 90, 180, 270), ((1, 1), (-1, 1), (-1, -1), (1, -1))): c += [(sx, sy, np.cos(np.radians(a0 + d)), np.sin(np.radians(a0 + d))) for d in COINS[0]]
    c = np.array(c + c[:1]); r = rr * np.minimum(w, t)[:, None]; a = c[None, :, 0] * (w[:, None] - r) + c[None, :, 2] * r; b = c[None, :, 1] * (t[:, None] - r) + c[None, :, 3] * r; O = P[:, None] + a[..., None] * X[:, None] + b[..., None] * Y[:, None]; N = c[None, :, 2:3] * X[:, None] + c[None, :, 3:4] * Y[:, None]; s.grid(O, mat, False, N=N, ao=ao); F = s.F[-1] - (s.k - O.shape[0] * O.shape[1]); v = O.reshape(-1, 3); nn = N.reshape(-1, 3); d = (np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]]) * nn[F].sum(1)).sum()
    if d < 0: s.F[-1] = s.F[-1][:, ::-1]
    if cap:
        for i, sg in ((0, -1), (n - 1, 1)): m = np.concatenate([[P[i]], O[i, :-1]]); k = len(m) - 1; f = [[0, j + 1, (j + 1) % k + 1] for j in range(k)]; nr = np.cross(m[f[0][1]] - m[0], m[f[0][2]] - m[0]); s.add(m, np.repeat((T[i] * sg)[None], k + 1, 0), f if nr.dot(T[i] * sg) > 0 else [q[::-1] for q in f], mat, ao=ao)
Mesh.bar = bar
def box(s, c, size, mat, R=None, ao=1.): # boîte simple à arêtes vives
    h = A(size) / 2; R = np.eye(3) if R is None else R
    for ax in range(3):
        for sg in (-1, 1): a, b = (ax + 1) % 3, (ax + 2) % 3; P = np.zeros((2, 2, 3)); P[..., a] = [[-h[a]] * 2, [h[a]] * 2]; P[..., b] = [[-h[b], h[b]]] * 2; P[..., ax] = sg * h[ax]; n = np.zeros(3); n[ax] = sg; s.grid(P @ R.T + A(c), mat, sg < 0, N=np.broadcast_to(R @ n, (2, 2, 3)), ao=ao)
Mesh.box = box

# ---------- formes libres pour motos, bateaux, avions, hélicoptères
def auto(M, P, mat, cen, **k): # grille orientée vers l'extérieur par rapport à cen (points ou ligne)
    i, j = P.shape[0] // 2, P.shape[1] // 3; tot = 0
    for di, dj in ((0, 0), (P.shape[0] // 5, 0), (0, P.shape[1] // 3), (-(P.shape[0] // 5), P.shape[1] // 4)):
        a, b = min(max(i + di, 0), P.shape[0] - 2), min(max(j + dj, 0), P.shape[1] - 2); n = np.cross(P[a + 1, b] - P[a, b], P[a, b + 1] - P[a, b]); c = np.asarray(cen, float); c = c[a] if c.ndim == 2 else c; tot += np.sign(n.dot(P[a, b] - c))
    M.grid(P, mat, tot < 0, **k)
def loft(M, S, mat, m=40, k=28, cap=True, ao=1., t=(0, 0, 0), R=None, sm=0., half=None): # corps à sections superelliptiques : (x, yc, haut, bas, demi-largeur, exposant)
    m, k = max(6, int(m * (.25 + .75 * DET[0]))), max(8, int(k * (.35 + .65 * DET[0]))); S = np.array([list(s) + [2.4] * (6 - len(s)) for s in S], float); S = S[np.argsort(S[:, 0])]; u = np.linspace(0, 1, m); u = .5 * u + .5 * (1 - np.cos(u * PI)) / 2; X = S[0, 0] + (S[-1, 0] - S[0, 0]) * u; f = [curve(S[:, [0, i]], X, sm) if sm else pch(S[:, [0, i]], X) for i in range(1, 6)]; a = np.linspace(-PI / 2, 1.5 * PI, k + 1) if half is None else np.linspace(half[0], half[1], k + 1); ca, sa = np.cos(a), np.sin(a); e = f[4][:, None]; pw = lambda v: np.sign(v)[None] * np.abs(v)[None] ** (2 / e); P = np.stack([np.repeat(X[:, None], k + 1, 1), f[0][:, None] + np.where(sa[None] > 0, f[1][:, None], f[2][:, None]) * pw(sa), f[3][:, None] * pw(ca)], -1); cen = np.stack([X, f[0], 0 * X], 1)
    if R is not None: P, cen = P @ R.T, cen @ R.T
    P, cen = P + A(t), cen + A(t); auto(M, P, mat, cen, cv=half is None, ao=ao)
    if cap and half is None:
        for i, s in ((0, -1), (m - 1, 1)):
            if f[3][i] > .004: n = unit(cen[i] - cen[i - s]); o = np.concatenate([cen[i][None], P[i, :-1]]); F = [[0, j + 1, (j + 1) % k + 1] for j in range(k)]; nr = np.cross(o[1] - o[0], o[2] - o[0]); M.add(o, np.repeat(n[None], k + 1, 0), F if nr.dot(n) > 0 else [q[::-1] for q in F], mat, ao=ao)
    return P
def aile(M, r, t, mat, th=.12, k=9, n=7, up=(0, 1, 0), tip=True, bend=0., ao=1.): # voilure : (x bord d'attaque, y, z, corde) à l'emplanture et au saumon
    k, n = max(4, int(k * (.4 + .6 * DET[0]))), max(2, int(n * (.3 + .7 * DET[0]))); x = (1 - np.cos(np.linspace(0, PI, k))) / 2; yt = 5 * th * (.2969 * np.sqrt(x) - .126 * x - .3516 * x ** 2 + .2843 * x ** 3 - .1036 * x ** 4); px, py = np.concatenate([x[::-1], x[1:]]), np.concatenate([yt[::-1] * 1.15, -yt[1:] * .85]); r, t = A(r), A(t); S = [(s, 1., 1.) for s in np.linspace(0, 1, n)] + ([(1.012, .93, .75), (1.022, .80, .40), (1.026, .62, .05)] if tip else []); U = unit(A(up)); P = []
    for s, c, h in S: q = r + (t - r) * s; ch = q[3]; o = q[:3] + U * bend * min(s, 1) ** 2; o[0] -= ch * (1 - c) * .45; P.append(o + np.outer(-px * ch * c, [1, 0, 0]) + np.outer(py * ch * h, U))
    P = np.array(P); auto(M, P, mat, P.mean(1), ao=ao)
    if not tip: pass
def disque(M, c, ax, r0, r1, k, mat, e=.012, **kw): M.lathe([(-e, r0), (-e, r1), (e, r1), (e, r0)], c, ax, k, mat, sharp=(1, 2), **kw)
def sym(M, f): h = Mesh(); f(h); M.join(h).join(h, True)
def boulon(M, c, ax, r=.008, mat=METAL): M.lathe([(-r * .4, r), (r * .4, r), (r * .5, r * .7), (r * .5, .0004)], c, ax, 8, mat)
def moteur(M, c, size, n=2, fin=8, mat=METAL, tilt=0.): # bloc, cylindres à ailettes, carters
    x, y, z = c; L, H, W = size; M.rbox((x, y - H * .16, z), (L, H * .52, W * .80), .05, mat); disque(M, (x - L * .16, y - H * .16, z), (0, 0, 1), .001, H * .22, 22, mat, W * .47); disque(M, (x + L * .24, y - H * .18, z), (0, 0, 1), .001, H * .15, 18, mat, W * .45); R = rot((0, 0, 1), tilt)
    for i in range(fin): M.rbox(A(x + L * .14, y + H * .16, z) + R @ A(0, i * H * .040, 0), (L * .44, H * .016, W * .66), .004, mat, R)
    M.rbox(A(x + L * .14, y + H * .16, z) + R @ A(0, fin * H * .040 + H * .04, 0), (L * .42, H * .13, W * .62), .025, PLASTIC, R)
