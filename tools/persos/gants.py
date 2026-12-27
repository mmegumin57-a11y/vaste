# Main gantée refermée sur un boudin (main droite, axe du boudin = Y, poignet vers +Z, dos de la main vers +X) et manches de blouson. Repère Godot, mètres.
import numpy as np, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender'))
from perso import *
from meshbin import write
GANT, TISSU, COUT, CHROME = 30, 31, 27, 4
c = [k for k in globals() if k == 'A']; pol = lambda D, a, y: A(D * np.cos(np.radians(a)), y, -D * np.sin(np.radians(a)))
def chaine(P, r, k=.006): return U(k, *[cone(P[i], P[i + 1], r[i], r[i + 1]) for i in range(len(P) - 1)])
Y = [.034, .0125, -.0095, -.0305]; W = A(.047, -.030, .083); av = A(.22, -.40, .89); av = av / np.linalg.norm(av)
doigts = []; dos = []
for i, y in enumerate(Y):
    l = [1., 1.05, 1.02, .90][i]; K = pol(.0415 * (1 + .02 * l), 28, y + .001); P = [K, pol(.0375 * l, 92, y - .001), pol(.0310, 158, y - .002), pol(.0290, 214, y - .003)]; r = np.array([.0128, .0112, .0104, .0096]) * [1, 1.03, 1, .90][i]; doigts.append(chaine(P, r, .004)); dos.append((P, r))
S_ = [W + A(-.004, .020, 0), W + A(.003, .008, 0), W + A(.003, -.006, 0), W + A(-.004, -.019, 0)]
paume = U(.022, *[cone(S_[i], dos[i][0][0] + A(-.004, 0, .003), .0165, .0150) for i in range(4)], ell((.030, .000, .030), (.017, .040, .036)))
pouce = chaine([A(.040, .008, .060), A(.0215, .030, .0385), A(-.0035, .0465, .0325), A(-.0110, .0720, .0275)], [.0170, .0142, .0118, .0102], .010)
main = U(.0085, paume, pouce); corps = U(.0045, main, *doigts)
def cyl(P): return np.hypot(P[..., 0], P[..., 2]) - .0168
f = M(corps, lambda d, P: ss(d, cyl(P), .003)); f = M(f, lambda d, P: d + .00045 * bruit(P, 210.) * np.clip(1.4 - np.abs(d) * 200, 0, 1)); f.bb = corps.bb
class X_(Corps): # récupère la surface brute, sans os
    def __init__(s): s.o = []
    def push(s, V, N, F, mat, bones, ao=1., W=None): s.o.append((V, N, F, mat, ao))
def couture(C, P, r=.00085, w=.0): # fil piqué : petits points espacés
    P = np.asarray(P, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); n = max(2, int(d[-1] / .0042)); t = np.linspace(0, d[-1], n * 2 + 1); Q = np.stack([np.interp(t, d, P[:, k]) for k in range(3)], 1); V, N, F = [], [], []; k = 0; a = np.linspace(0, 2 * np.pi, 6, endpoint=False)
    for i in range(n):
        p, q = Q[2 * i], Q[2 * i + 1]; T = (q - p) / max(np.linalg.norm(q - p), 1e-9); x = np.cross(T, A(.31, .87, .37)); x /= np.linalg.norm(x); y = np.cross(T, x)
        for u, rr in ((-.10, .1), (.15, 1.), (.85, 1.), (1.10, .1)): c = p + (q - p) * u; o = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; V.append(c + o * r * rr); N.append(o)
        for j in range(3): b = k + j * 6; m = np.arange(6); m2 = (m + 1) % 6; F += [np.stack([b + m, b + m2, b + 6 + m], 1), np.stack([b + m2, b + 6 + m2, b + 6 + m], 1)]
        k += 24
    C.o.append((np.concatenate(V), np.concatenate(N), np.concatenate(F), COUT, 1.))
def surf(f, P, n): # projette des points sur la surface puis les écarte
    P = np.asarray(P, float); e = 4e-4
    for _ in range(4): g = np.stack([f(P + d) - f(P - d) for d in np.eye(3) * e], -1); g /= np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9); P = P - g * f(P)[..., None]
    return P + g * n
lin = lambda P, n=24: np.stack([np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(P)), np.asarray(P)[:, k]) for k in range(3)], 1)
def droite():
    C = X_(); C.add(f, GANT, .0018, [])
    for P, r in dos: # nervures sur le dos des doigts
        q = [np.array(p) * A(1.32, 1, 1.32) for p in P]; [couture(C, surf(f, lin([a + A(0, dy, 0) for a in q], 40), .0004)) for dy in (-.0050, .0050)]
    for i in range(3): a = dos[i + 1][0][0] * A(1.25, 1, 1.1); couture(C, surf(f, lin([a, a * .55 + (W + A(.026, -.004 * i + .004, -.012)) * .45], 26), .0004))
    pc = [A(.050, .012, .064), A(.028, .040, .050), A(.000, .058, .046), A(-.010, .076, .036)]; couture(C, surf(f, lin(pc, 34), .0004))
    man = cone(W + av * -.004, W + av * .044, .0335, .0375); mi = cone(W + av * -.02, W + av * .07, .0305, .0345); fm = M(man, lambda d, P: ss(d, mi(P), .002), lambda d, P: np.maximum(d, (P - W) @ av - .046), lambda d, P: np.maximum(d, -.004 - (P - W) @ av), lambda d, P: d + .0009 * np.exp(-(((P - W) @ av - .006) / .003) ** 2)); C.add(fm, GANT, .0016, [])
    x = np.cross(av, A(0, 1, 0)); x /= np.linalg.norm(x); y = np.cross(av, x); a = np.linspace(0, 2 * np.pi, 80); [couture(C, W + av * t + (np.cos(a)[:, None] * x + np.sin(a)[:, None] * y) * (.0335 + .004 * (t + .004) / .048 + .0006), .0009) for t in (.036, .040)]
    st = U(.002, box(W + av * .020 + x * .034, (.0035, .011, .017), .002, np.stack([x, av, y], 1))); C.add(st, GANT, .0014, []); C.add(ell(W + av * .020 + x * .0405 + y * .008, (.0018, .0048, .0048), np.stack([x, av, y], 1)), CHROME, .0008, [])
    V, N, U_, K, F = [], [], [], [], []; k = 0
    for v, n, fc, m, ao in C.o: nn = np.abs(n); uv = np.where(nn[:, :1] > .6, v[:, [2, 1]], np.where(nn[:, 1:2] > .6, v[:, [0, 2]], v[:, [0, 1]])); c = np.zeros((len(v), 4)); c[:, 0] = np.clip(.45 + 60 * np.minimum(np.abs(f(v + n * .008)), .012), 0, 1) if m == GANT else 1; c[:, 3] = (m * 8 + 4) / 255; V.append(v); N.append(n); U_.append(uv); K.append(c); F.append(fc + k); k += len(v)
    return write('gant', [dict(mat='car', v=np.concatenate(V), n=np.concatenate(N), uv=np.concatenate(U_), c=np.concatenate(K), f=np.concatenate(F))])
def manche(nom, L, r0, r1, cote): # tube plissé le long de +Z ; cote : bord côtelé au départ
    n, k = 90, 56; t = np.linspace(0, 1, n); a = np.linspace(0, 2 * np.pi, k + 1); T, B = np.meshgrid(t, a, indexing='ij'); R_ = r0 + (r1 - r0) * T ** .8; z = T * L; pl = .0030 * np.sin(T * 34 + 1.5 * np.sin(B * 1 + 1) + .8 * np.sin(B * 2)) * np.clip((T - .18) * 6, 0, 1) + .0022 * np.sin(T * 61 + 2.2 * np.sin(B + 2.4)) * np.clip((T - .2) * 5, 0, 1); R_ = R_ + pl * (1.2 - .5 * T)
    if cote: q = np.clip((.17 - T) / .02, 0, 1); R_ = R_ * (1 - q) + (r0 * .94 + .0012 * np.sin(B * 44)) * q + .004 * np.exp(-((T - .19) / .02) ** 2)
    R_ = R_ * np.sqrt(np.clip(1 - np.clip((T - .97) / .03, 0, 1) ** 2, .02, 1)); P = np.stack([R_ * np.cos(B), R_ * np.sin(B), z], -1); du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1); dv[:, 0] = dv[:, -1] = (P[:, 1] - P[:, -2]) / 2; N = np.cross(dv, du); N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9); s = np.sign((N[n // 2, 3] * A(np.cos(a[3]), np.sin(a[3]), 0)).sum()); N = N * s
    i, j = np.meshgrid(np.arange(n - 1), np.arange(k), indexing='ij'); q = i * (k + 1) + j; F = np.concatenate([np.stack([q, q + 1, q + k + 1], -1).reshape(-1, 3), np.stack([q + 1, q + k + 2, q + k + 1], -1).reshape(-1, 3)]); v = P.reshape(-1, 3); nr = np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]]); F = F if (nr * N.reshape(-1, 3)[F[:, 0]]).sum() < 0 else F[:, [0, 2, 1]]; c = np.zeros((len(v), 4)); c[:, 0] = np.clip(.75 + pl.reshape(-1) * 70, .3, 1); c[:, 1] = (T.reshape(-1) < .17) * float(cote); c[:, 3] = (TISSU * 8 + 4) / 255
    return write(nom, [dict(mat='car', v=v, n=N.reshape(-1, 3), uv=np.stack([B * r1, z], -1).reshape(-1, 2), c=c, f=F)])
if __name__ == '__main__': import time; t = time.time(); print('gant', droite(), 'manches', manche('manche_a', .275, .0375, .056, True), manche('manche_b', .30, .057, .074, False), '%.1f s' % (time.time() - t))
