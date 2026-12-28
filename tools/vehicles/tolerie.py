# Tôlerie rivetée : une peau définie par une formule (fuselage ou disque), habillée de plaques à bords arrondis, de rivets et de baguettes posés dessus.
# Sert aux engins de rato5.py. Repère de travail : x avant, y haut, z droite.
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vlib import *
import vlib
LAITON, CUIVRE = .22, .40 # teinte des métaux (COLOR.b, lue par vehicule.gdshader)
def teinte(M, n0, t): # donne une teinte à tout ce qui a été ajouté depuis n0
    for c in M.C[n0:]: c[:, 2] = t
class T: # with T(M, LAITON): ... : tout ce qui est dessiné dedans est en laiton
    def __init__(s, *Ms): s.t = [m for m in Ms if isinstance(m, float)][0]; s.Ms = [m for m in Ms if isinstance(m, Mesh)]
    def __enter__(s): s.n = [len(m.C) for m in s.Ms]
    def __exit__(s, *a): [teinte(m, n, s.t) for m, n in zip(s.Ms, s.n)]
class Peau: # f(u, v) -> points ; u, v de 0 à 1 ; dehors : points intérieurs servant à orienter les normales
    def __init__(s, f, dehors, nu=241, nv=121, joint=None):
        u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing='ij'); s.P = f(u, v); du, dv = np.gradient(s.P, axis=0), np.gradient(s.P, axis=1)
        if joint: dv[:, 0] = dv[:, -1] = (s.P[:, 1] - s.P[:, -2]) / 2
        n = np.cross(du, dv); L = np.linalg.norm(n, axis=2); bad = L < 1e-9
        for _ in range(4):
            if not bad.any(): break
            m = sum(np.roll(n, k, 0) for k in (1, -1)); n = np.where(bad[..., None], m, n); bad = np.linalg.norm(n, axis=2) < 1e-12
        n = unit(n); c = dehors(s.P) if callable(dehors) else A(dehors); n = np.where((n * (s.P - c)).sum(2, keepdims=True) < 0, -n, n); s.N, s.nu, s.nv = n, nu, nv
    def ev(s, u, v, h=0.):
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); x, y = np.clip(u, 0, 1) * (s.nu - 1), np.clip(v, 0, 1) * (s.nv - 1); i, j = np.minimum(x.astype(int), s.nu - 2), np.minimum(y.astype(int), s.nv - 2); a, b = (x - i)[..., None], (y - j)[..., None]
        g = lambda X: (X[i, j] * (1 - a) + X[i + 1, j] * a) * (1 - b) + (X[i, j + 1] * (1 - a) + X[i + 1, j + 1] * a) * b; P, N = g(s.P), unit(g(s.N)); return P + N * (h[..., None] if np.ndim(h) else h), N
    def met(s, u0, u1, v0, v1): # dimensions réelles d'une zone
        a = s.ev(np.linspace(u0, u1, 9), (v0 + v1) / 2)[0]; b = s.ev((u0 + u1) / 2, np.linspace(v0, v1, 9))[0]; L = lambda q: max(1e-6, np.linalg.norm(np.diff(q, axis=0), axis=1).sum()); return L(a), L(b)
    def fond(s, M, mat, h=-.012, nu=40, nv=18, zone=None, dos=False): # peau de dessous, d'un seul tenant
        k = .35 + .65 * DET[0]; u0, u1, v0, v1 = zone or (0, 1, 0, 1); u, v = np.meshgrid(np.linspace(u0, u1, max(5, int(nu * k))), np.linspace(v0, v1, max(5, int(nv * k))), indexing='ij'); P, N = s.ev(u, v, h); s._pose(M, P, -N if dos else N, mat)
    def _pose(s, M, P, N, mat, **k):
        i, j = P.shape[0] // 2, P.shape[1] // 2; i, j = max(1, i), max(1, j); c = np.cross(P[i, j] - P[i - 1, j], P[i, j] - P[i, j - 1]); M.grid(P, mat, c.dot(N[i, j]) < 0, N=N, **k)
    def plaque(s, M, u0, u1, v0, v1, mat, ep=.010, jeu=.007, n=None, pas=.10, b=None, bords=(1, 1, 1, 1), h=0.): # tôle rapportée ; bords : (u0, u1, v0, v1) arrondis ou non
        if DET[0] < .5: b = 0; k = .45
        else: k = 1.
        Lu, Lv = s.met(u0, u1, v0, v1); n = n or (max(2, int(Lu / pas * k) + 1), max(2, int(Lv / pas * k) + 1)); r = min(ep * .9, .02) if b is None else b
        def lig(a, c, L, nb, g0, g1):
            a, c = a + (jeu / 2 / L * (c - a) if g0 else 0), c - (jeu / 2 / L * (c - a) if g1 else 0); e = r / L * (c - a); q = np.linspace(a + (e if g0 and r else 0), c - (e if g1 and r else 0), nb + 1); o = np.zeros(nb + 1); w = np.zeros(nb + 1)
            if g0: q, o, w = (np.r_[a, a + .3 * e, q], np.r_[2, 1, o], np.r_[-1, -.7, w]) if r else (np.r_[a, q], np.r_[2, o], np.r_[-.8, w])
            if g1: q, o, w = (np.r_[q, c - .3 * e, c], np.r_[o, 1, 2], np.r_[w, .7, 1]) if r else (np.r_[q, c], np.r_[o, 2], np.r_[w, .8])
            return q, o, w
        qu, ou, wu = lig(u0, u1, Lu, n[0], bords[0], bords[1]); qv, ov, wv = lig(v0, v1, Lv, n[1], bords[2], bords[3]); U, V = np.meshgrid(qu, qv, indexing='ij'); O = np.maximum(ou[:, None], ov[None]); H = np.choose(O.astype(int), [ep, ep * .72, -ep * .4]); P, N = s.ev(U, V, H + h); d = 1e-3
        Tu = unit(s.ev(np.minimum(U + d, 1), V)[0] - s.ev(np.maximum(U - d, 0), V)[0]); Tv = unit(s.ev(U, np.minimum(V + d, 1))[0] - s.ev(U, np.maximum(V - d, 0))[0]); N = unit(N + Tu * (wu[:, None, None] * 1.5) + Tv * (wv[None, :, None] * 1.5)); s._pose(M, P, N, mat); return P
    def ligne(s, a, b, n=24, h=0.): # points entre deux couples (u, v)
        t = np.linspace(0, 1, n); return s.ev(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, h)
    def rivets(s, M, a, b, pas=.075, r=.0085, h=.010, mat=METAL): # rangée de rivets
        if DET[0] < .5: return
        P, N = s.ligne(a, b, 60, h); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; m = max(1, int(round(L[-1] / pas))); q = (np.arange(m) + .5) * L[-1] / m; f = lambda X: np.stack([np.interp(q, L, X[:, k]) for k in range(3)], 1); [rivet(M, p, n, r, mat) for p, n in zip(f(P), unit(f(N)))]
    def tour(s, M, u0, u1, v0, v1, pas=.075, m=.022, **k): # rivets tout autour d'une plaque, à m du bord
        Lu, Lv = s.met(u0, u1, v0, v1); a, b = m / Lu * (u1 - u0), m / Lv * (v1 - v0); u0, u1, v0, v1 = u0 + a, u1 - a, v0 + b, v1 - b; [s.rivets(M, p, q, pas, **k) for p, q in (((u0, v0), (u1, v0)), ((u0, v1), (u1, v1)), ((u0, v0), (u0, v1)), ((u1, v0), (u1, v1)))]
    def baguette(s, M, a, b, w, t, mat, h=.010, n=24, rr=.45, cap=True): # profilé qui suit la peau
        P, N = s.ligne(a, b, n if DET[0] > .5 else max(4, n // 3), h + t * .3); M.bar(P, w, t, mat, N, rr, cap)
def rivet(M, p, n, r, mat=METAL): # tête bombée à six pans : 18 triangles
    n = unit(A(n)); x = unit(np.cross(n, [0, 1, 0] if abs(n[1]) < .9 else [1, 0, 0])); y = np.cross(n, x); a = np.arange(6) * PI / 3; d = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; V = np.concatenate([p + d * r - n * r * .1, p + d * r * .66 + n * r * .5, [p + n * r * .62]]); N = np.concatenate([unit(d + n * .25), unit(d * .5 + n), [n]]); F = []
    for i in range(6): j = (i + 1) % 6; F += [[i, j, 6 + j], [i, 6 + j, 6 + i], [6 + i, 6 + j, 12]]
    M.add(V, N, F, mat)
def fuselage(S, s=.08, e2=None): # S : (x, y du milieu, haut, bas, demi-largeur, exposant haut, exposant bas) d'arrière en avant ; u le long, v de 0 (dessus) à 1 (dessous) sur le côté droit
    S = np.array(sorted([list(q) + [2.4] * (7 - len(q)) for q in S]), float); X = np.linspace(S[0, 0], S[-1, 0], 700); C = [curve(S[:, [0, k]], X, s) for k in range(1, 7)]; L = np.r_[0, np.cumsum(np.hypot(np.diff(X), np.diff(C[1]) * .5 + np.diff(C[3]) * .5))]; L /= L[-1]
    def f(u, v):
        x = np.interp(u, L, X); y, hu, hd, w, eh, eb = (np.interp(x, X, c) for c in C); a = PI / 2 - v * PI; sa, ca = np.sin(a), np.maximum(np.cos(a), 0); e = np.where(sa > 0, eh, eb); p = lambda q: np.sign(q) * np.abs(q) ** (2 / e); return np.stack([x, y + np.where(sa > 0, hu, hd) * p(sa), w * p(ca)], -1)
    pe = Peau(f, lambda P: np.stack([P[..., 0], np.interp(P[..., 0], X, C[0]), 0 * P[..., 0]], -1)); pe.u = lambda x: float(np.interp(x, X, L)); return pe
def disque_(R, s=.05): # profil (rayon, hauteur) du centre vers l'extérieur ; u le long du profil, v l'angle sur un demi-tour (0 : devant, 1 : derrière), côté droit
    R = A(R); q = spline(R, 400) if s else resample(R, 400); L = np.linspace(0, 1, 400); c = A(0, R[:, 1].mean(), 0)
    def f(u, v): r, y = np.interp(u, L, q[:, 0]), np.interp(u, L, q[:, 1]); a = v * PI; return np.stack([r * np.cos(a), y, r * np.sin(a)], -1)
    pe = Peau(f, None, nv=181) if 0 else None; return f, c, q
def tole_plate(M, L, f, nr, ep, mat, r=.02, **k): # plaque découpée de contour quelconque (voir panneau de forge2)
    from forge2 import panneau; panneau(M, L, f, nr, ep, mat, r, **k)
def ombre(Ms, n=30, sol=False): # occlusion ; sol=False : la pièce est loin du sol
    from aurion import ombrer; dy = 0. if sol else 40.
    for M in {id(m): m for m, _ in Ms}.values(): M.V = [v + [0, dy, 0] for v in M.V]
    ombrer([(M, a) for M, a in Ms if M.V], n)
    for M in {id(m): m for m, _ in Ms}.values(): M.V = [v - [0, dy, 0] for v in M.V]
def piece(nom, dessin, niv=0, sol=False, rayons=30): # dessin(H, C, G, d0) : H recopié à gauche, C au milieu, G vitres (recopiées)
    t0 = time.time(); DET[0] = [1., .22][niv]; vlib.COINS[0] = (0, 45, 90) if not niv else (45,); H, C, G = Mesh(), Mesh(), Mesh()
    try: dessin(H, C, G, not niv)
    finally: DET[0] = 1.; vlib.COINS[0] = (0, 45, 90)
    ombre([(H, False), (H, True), (C, False)], rayons if not niv else 14, sol); O = Mesh().join(H).join(H, True).join(C); D = {'car': O}; g = Mesh().join(G).join(G, True)
    if g.V: D['verre'] = g
    n = save(nom + ('_1' if niv else ''), D); v = O.arr()[0]; print('%-26s %6d triangles  %s %s  %.0f s' % (nom + ('_1' if niv else ''), n, v.min(0).round(2), v.max(0).round(2), time.time() - t0), flush=True); return n
def volant5(M, c, ax, r, k=20, mat=METAL): # volant de vanne
    M.tube([A(c) + r * (np.cos(a) * _b(ax)[0] + np.sin(a) * _b(ax)[1]) for a in np.linspace(0, 2 * PI, k + 1)], r * .13, 7, mat, False); [M.bar([A(c), A(c) + r * (np.cos(a) * _b(ax)[0] + np.sin(a) * _b(ax)[1])], r * .16, r * .10, mat, ax) for a in np.arange(4) * PI / 2]
def _b(ax): ax = unit(A(ax)); x = unit(np.cross(ax, [0, 1, 0] if abs(ax[1]) < .9 else [1, 0, 0])); return x, np.cross(ax, x)
def anneau_t(M, c, ax, R, r, k, mat, m=8): x, y = _b(ax); M.tube([A(c) + R * (np.cos(a) * x + np.sin(a) * y) for a in np.linspace(0, 2 * PI, k + 1)], r, m, mat, False) # tore
def projecteur5(M, c, ax, r, d0, corps=METAL): # phare rond : bol, cercle, lentille
    k = 24 if d0 else 10; M.lathe([(-r * 1.15, .0005), (-r * 1.1, r * .35), (-r * .6, r * .82), (0, r * 1.02), (r * .06, r * 1.02)], c, ax, k, corps)
    with T(M, LAITON): M.lathe([(r * .02, r * 1.10), (r * .16, r * 1.10), (r * .20, r * 1.02), (r * .16, r * .93)], c, ax, k, CHROME, sharp=(1,))
    M.lathe([(r * .12, r * .95), (r * .24, r * .6), (r * .28, .0005)], c, ax, k, LAMP, g=r * 2)
def cadran5(M, c, ax, r, d0): # manomètre
    k = 18 if d0 else 8
    with T(M, LAITON): M.lathe([(-r * .5, r * .9), (0, r * 1.08), (r * .18, r * 1.05), (r * .2, r * .88)], c, ax, k, CHROME)
    M.lathe([(r * .10, r * .9), (r * .10, .0005)], c, ax, k, WHITE); x, y = _b(ax); M.bar([A(c) + unit(A(ax)) * r * .13 - x * r * .2, A(c) + unit(A(ax)) * r * .13 + x * r * .45 + y * r * .5], r * .10, r * .03, GLOSS, ax) if d0 else None
