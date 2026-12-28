# Bruit et distances en numpy pour le relief de la V3.
import numpy as np
def _h(ix, iz, s): v = (ix.astype(np.int64) * 374761393 ^ iz.astype(np.int64) * 668265263 ^ s * 1274126177) & 0xffffffff; v = ((v ^ (v >> 13)) * 1274126177) & 0xffffffff; return (v ^ (v >> 16)) & 255
_A = np.arange(256) / 256 * 2 * np.pi; _C, _S = np.cos(_A).astype(np.float32), np.sin(_A).astype(np.float32)
def bruit(x, z, s=0): # gradients lus dans une petite table : trois fois plus rapide que de les recalculer en chaque point
    x = np.asarray(x, np.float64); z = np.broadcast_to(np.asarray(z, np.float64), x.shape); ix, iz = np.floor(x).astype(np.int32), np.floor(z).astype(np.int32); fx, fz = (x - ix).astype(np.float32), (z - iz).astype(np.float32); x0, z0 = ix.min(), iz.min(); n = int(ix.max()) - int(x0) + 2; A, B_ = np.meshgrid(np.arange(x0, x0 + n), np.arange(z0, int(iz.max()) + 2)); T = _h(A, B_, s).ravel(); C, D = _C[T], _S[T]; o = (iz - z0) * n + (ix - x0); u, v = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fz * fz * fz * (fz * (fz * 6 - 15) + 10)
    a = C[o] * fx + D[o] * fz; b = C[o + 1] * (fx - 1) + D[o + 1] * fz; p = a + (b - a) * u; o = o + n; a = C[o] * fx + D[o] * (fz - 1); b = C[o + 1] * (fx - 1) + D[o + 1] * (fz - 1); return (p + (a + (b - a) * u - p) * v) * 1.5
def fbm(x, z, n=4, s=0):
    t = 0; a = .5; f = 1.
    for k in range(n): t = t + a * bruit(x * f, z * f, s + k * 7); a *= .5; f *= 2.03
    return t
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def dist(P, X, Z, R=1e9, y=False): # distance à une ligne brisée ; y : renvoie aussi l'altitude interpolée et l'abscisse
    D = np.full(X.shape, 1e9, np.float32); Y = np.zeros(X.shape, np.float32); S = np.zeros(X.shape, np.float32); s = 0.; x0, z0 = X[0, 0], Z[0, 0]; p = X[0, 1] - X[0, 0]; ni, nj = X.shape[1], X.shape[0]
    for a, b in zip(P[:-1], P[1:]):
        a = np.asarray(a, float); b = np.asarray(b, float); d = b - a; L2 = d[0] ** 2 + d[-1] ** 2 or 1e-9; i0, i1 = [int(np.clip((v - x0) / p, 0, ni)) for v in (min(a[0], b[0]) - R, max(a[0], b[0]) + R + p)]; j0, j1 = [int(np.clip((v - z0) / p, 0, nj)) for v in (min(a[-1], b[-1]) - R, max(a[-1], b[-1]) + R + p)]
        if i1 > i0 and j1 > j0:
            q = np.s_[j0:j1, i0:i1]; t = np.clip(((X[q] - a[0]) * d[0] + (Z[q] - a[-1]) * d[-1]) / L2, 0, 1); e = np.hypot(X[q] - a[0] - d[0] * t, Z[q] - a[-1] - d[-1] * t); m = e < D[q]; D[q] = np.where(m, e, D[q])
            if y: Y[q] = np.where(m, a[1] + d[1] * t, Y[q]) if len(a) > 2 else Y[q]; S[q] = np.where(m, s + t * np.sqrt(L2), S[q])
        s += np.sqrt(L2)
    return (D, Y, S) if y else D
def dedans(P, X, Z):
    o = np.zeros(X.shape, bool); j = len(P) - 1
    for i in range(len(P)):
        a, b = P[i], P[j]; j = i
        if a[-1] == b[-1]: continue
        o ^= ((a[-1] > Z) != (b[-1] > Z)) & (X < (b[0] - a[0]) * (Z - a[-1]) / (b[-1] - a[-1]) + a[0])
    return o
def edt(m, pas=4.): # distance (m) à la case vraie la plus proche, par propagation
    n, k = m.shape; J, I = np.mgrid[:n, :k].astype(np.int32); I = np.where(m, I, -9999); J = np.where(m, J, -9999); gi, gj = np.meshgrid(np.arange(k, dtype=np.int32), np.arange(n, dtype=np.int32)); D = np.where(m, 0., 1e9).astype(np.float32); s = 256
    while s >= 1:
        for dj in (-s, 0, s):
            for di in (-s, 0, s):
                if not (di or dj): continue
                a = np.s_[max(0, dj):n + min(0, dj), max(0, di):k + min(0, di)]; b = np.s_[max(0, -dj):n + min(0, -dj), max(0, -di):k + min(0, -di)]; i, j = I[b], J[b]; e = np.where(i > -9000, np.hypot(gi[a] - i, gj[a] - j), 1e9).astype(np.float32); g = e < D[a]; D[a] = np.where(g, e, D[a]); I[a] = np.where(g, i, I[a]); J[a] = np.where(g, j, J[a])
        s //= 2
    return D * pas
def spline(C, pas=4., boucle=False): # Catmull-Rom ; garde toutes les colonnes
    C = np.asarray(C, float); n = len(C); g = (lambda i: C[i % n]) if boucle else (lambda i: C[min(max(i, 0), n - 1)]); O = []
    for i in range(n if boucle else n - 1):
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); k = max(1, int(round(np.hypot(c[0] - b[0], c[-1] - b[-1]) / pas))); ta = max(np.hypot(b[0] - a[0], b[-1] - a[-1]), 1e-6) ** .5; tb = max(np.hypot(c[0] - b[0], c[-1] - b[-1]), 1e-6) ** .5; tc = max(np.hypot(d[0] - c[0], d[-1] - c[-1]), 1e-6) ** .5
        m1 = (c - b) + tb * ((b - a) / ta - (c - a) / (ta + tb)) if ta > .01 else c - b; m2 = (c - b) + tb * ((d - c) / tc - (d - b) / (tb + tc)) if tc > .01 else c - b
        for t in np.arange(k) / k: O.append((2 * t ** 3 - 3 * t * t + 1) * b + (t ** 3 - 2 * t * t + t) * m1 + (-2 * t ** 3 + 3 * t * t) * c + (t ** 3 - t * t) * m2)
    O.append(O[0] if boucle else C[-1]); return np.array(O)
