# Pièces de carrosserie de l'atelier (appelé par atelier.py). Chaque pièce est balayée sur la peau MESURÉE de la voiture : elle suit le pare-chocs ou le bas de caisse
# point par point, jusqu'au passage de roue. Repère : x avant, y haut, z droite. Les numéros déjà vendus gardent leur sens (sauvegardes).
import numpy as np
from vlib import *
STYLE = {'ambre61': 'classique', 'celeste': 'luxe', 'solane': 'luxe', 'atlas': 'luxe', 'livreur': 'van', 'brutus': 'muscle', 'neon86': 'muscle', 'chronos': 'muscle', 'mistral': 'sport', 'vesta': 'sport', 'kairos': 'sport',
         'comete': 'sport', 'kryos': 'super', 'aurion': 'super', 'selene': 'super', 'vulcan': 'super', 'tempest': 'super', 'nomade': 'tt', 'titan': 'tt', 'bucheron': 'tt'}
SOL = .085 # rien ne descend plus bas que cela
def doux(v, k=7):
    h = np.hanning(k + 2)[1:-1]; h /= h.sum(); return np.convolve(np.pad(v, k // 2, 'edge'), h, 'valid')
def pas(t, a, b): u = np.clip((t - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)
# ---------- 1. mesure
def segments(vo, y, mats): # coupe de la carrosserie à la hauteur y
    T = vo.V[vo.F[np.isin(vo.m, mats)]]; T = T[(T[..., 1].min(1) < y) & (T[..., 1].max(1) > y)]
    if not len(T): return np.zeros((0, 4))
    P = []
    for i, k in ((0, 1), (1, 2), (2, 0)): a, b = T[:, i], T[:, k]; m = (a[:, 1] - y) * (b[:, 1] - y) < 0; t = np.where(m, (y - a[:, 1]) / np.where(m, b[:, 1] - a[:, 1], 1.), np.nan)[:, None]; P.append((a + (b - a) * t)[:, [0, 2]])
    P = np.stack(P, 1); o = np.argsort(np.isnan(P[..., 0]), 1)[:, :2]; q = np.take_along_axis(P, o[..., None], 1); return q[np.isfinite(q).all((1, 2))].reshape(-1, 4)
def tir(S, O, d): # distance de la tôle la plus éloignée depuis O dans la direction d (rayons k)
    R = np.full(len(O), np.nan)
    if not len(S): return R
    for i, (o, u) in enumerate(zip(O, d)):
        a, b = S[:, :2] - o, S[:, 2:] - o; ca, cb = a[:, 0] * u[1] - a[:, 1] * u[0], b[:, 0] * u[1] - b[:, 1] * u[0]; m = ca * cb <= 0; w = np.where(np.abs(ca - cb) > 1e-9, ca / np.where(np.abs(ca - cb) > 1e-9, ca - cb, 1), 0)[:, None]; r = ((a + (b - a) * w) @ u)[m]
        if len(r) and r.max() > .05: R[i] = r.max()
    return R
def ouvre(v, k): p = np.pad(v, k, 'edge'); m = A([p[j:j + 2 * k + 1].min() for j in range(len(v))]); p = np.pad(m, k, 'edge'); return A([p[j:j + 2 * k + 1].max() for j in range(len(v))]) # efface les bosses étroites
x2 = lambda a, b: a[0] * b[1] - a[1] * b[0]
def tendue(c, O, d): # ligne de tôle vue de dessus ; un creux de plus de 15 mm sous l'enveloppe tendue est comblé
    g = np.where(np.isfinite(c))[0]
    if len(g) < 9: return np.full(len(c), np.nan)
    if np.nanmax(c) < .1: return np.full(len(c), np.nan)
    P = O[g] + d[g] * c[g][:, None]; o = O[0]; H = []
    for q in P: # enveloppe convexe, les rayons sont déjà rangés par angle
        while len(H) > 1 and x2(H[-1] - H[-2], q - H[-2]) * np.sign(x2(d[0], d[len(d) // 2])) <= 0: H.pop()
        H.append(q)
    H = A(H); e = np.full(len(c), np.nan)
    for i, u in enumerate(d):
        a, b = H[:-1] - o, H[1:] - o; ca, cb = a[:, 0] * u[1] - a[:, 1] * u[0], b[:, 0] * u[1] - b[:, 1] * u[0]; m = (ca * cb <= 0) & (np.abs(ca - cb) > 1e-9)
        if m.any(): w = (ca / np.where(np.abs(ca - cb) > 1e-9, ca - cb, 1))[:, None]; e[i] = ((a + (b - a) * w) @ u)[m].max()
    e = np.interp(np.arange(len(c)), np.where(np.isfinite(e))[0], e[np.isfinite(e)]); return np.where(np.isfinite(c) & (c > e - .015), c, e)
class Nappe: # peau dépliée ; bout : pare-chocs avant (sens 1) ou arrière (-1) ; flanc : bas de caisse entre les roues
    def __init__(s, vo, sens=0, tout=False, haut=.50, n=97):
        mats = list(vo.peau) + ([CHROME, METAL, GRILLE, ACCENT, RUBBER] if tout else [GRILLE] if sens < 0 else [])
        if sens:
            w, ra = (vo.R[0], vo.ra[0]) if sens > 0 else (vo.R[-1], vo.ra[-1]); bout = vo.xf if sens > 0 else vo.xr; q = vo.fp[(vo.fp[:, 0] - (bout - sens * .16)) * sens > 0]; y0 = q[:, 1].min(); dy = y0 + .05 - w[1]
            xc = w[0] + sens * (max(np.sqrt(max(ra * ra - dy * dy, 0)), w[3] + .03) + .012); a = np.linspace(-PI / 2, PI / 2, 181); O = np.tile([xc, 0.], (181, 1)); d = np.stack([sens * np.cos(a), np.sin(a)], 1)
        else:
            f, r = vo.R[0], vo.R[1]; e = lambda w, ra: np.sqrt(max(ra * ra - (.24 - w[1]) ** 2, w[3] ** 2 * .8)) + .032; x = np.linspace(r[0] + e(r, vo.ra[1]), f[0] - e(f, vo.ra[0]), 121); O = np.stack([x, 0 * x], 1); d = np.tile([0., 1.], (121, 1)); m = (vo.fp[:, 0] > x[0] + .2) & (vo.fp[:, 0] < x[-1] - .2) & (vo.fp[:, 2] > .5 * vo.la); y0 = np.percentile(vo.fp[m][:, 1], .5)
        Y = np.arange(y0 - .02, y0 + haut, .008); R = A([tir(segments(vo, y, mats), O, d) for y in Y])
        if sens: R = np.fmax(R, R[:, ::-1])
        ok = np.isfinite(R); M = np.nanmax(np.where(ok, R, np.nan)[:, :], 0) if ok.any(0).all() else np.interp(np.arange(R.shape[1]), np.where(ok.any(0))[0], np.nanmax(R[:, ok.any(0)], 0))
        # bas de la tôle : première hauteur où elle est presque aussi loin que juste au-dessus
        yb = np.full(R.shape[1], np.nan)
        for j in range(R.shape[1]):
            c = np.where(ok[:, j], R[:, j], 0)
            for i in range(len(Y) - 16):
                if c[i] > 0 and c[i] > c[i:i + 16].max() - .030: yb[j] = Y[i]; break
        g = np.isfinite(yb); yb = np.interp(np.arange(len(yb)), np.where(g)[0], yb[g]); med = np.median(yb); yb = np.clip(yb, med - (.11 if sens else .03), med + (.12 if sens else .03)); yb = ouvre(yb, 16) if sens else yb; yb = np.minimum(yb, max(yb[35], yb[-36]) + .015) if sens < 0 else yb; # une bouche arrière ne remonte pas le bas du pare-chocs
        if sens > 0 and vo.id == 'atlas': yb = np.full(len(yb), float(np.percentile(yb, 12))) # sabot de protection au milieu : le bas du pare-chocs est droit
        if sens < 0 and vo.id == 'ambre61': yb = np.minimum(yb, .286) # poupe ronde qui rentre sous la voiture
        yb = doux(A([np.median(yb[max(0, i - 4):i + 5]) for i in range(len(yb))]), 13)
        for i in range(len(Y)): # trous (calandre, ouïes) comblés par la ligne tendue entre leurs bords, puis lissés
            c = R[i]
            if sens: c = tendue(c, O, d)
            else: c = np.interp(np.arange(len(c)), np.where(ok[i])[0], c[ok[i]]) if ok[i].sum() > 8 else M.copy(); c = np.where(c < M - .20, M - .06, c)
            R[i] = c if c is None else doux(c, 9)
        for i in range(len(Y) - 1, -1, -1): R[i] = np.where(np.isfinite(R[i]), R[i], R[min(i + 1, len(Y) - 1)]) # hauteur vide : celle du dessus
        for i in range(1, len(Y)): R[i] = np.where(np.isfinite(R[i]), R[i], R[i - 1])
        s.Y, s.R, s.O, s.d, s.sens = Y, R, O, d, sens; s.yb0 = yb; s.i = np.arange(len(O)).astype(float)
        P = s._p(yb + .03, s.i); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; s.i = np.interp(np.linspace(0, L[-1], n), L, s.i); s.n = n; s.yb = np.interp(s.i, np.arange(len(O)), yb); s.lon = L[-1]
        s.t = np.abs(np.linspace(-1, 1, n)) if sens else np.linspace(0, 1, n); P = s._p(s.yb + .03, s.i); T = unit(np.gradient(P, axis=0)); N = np.stack([T[:, 2], 0 * T[:, 0], -T[:, 0]], 1); c = P - np.stack([s.O[0, 0] + 0 * P[:, 0], P[:, 1], 0 * P[:, 0]], 1) if sens else np.tile([0, 0, 1.], (n, 1)); N *= np.sign((N * c).sum(1))[:, None]; N = np.stack([doux(N[:, q], 5) for q in range(3)], 1); s.N = unit(N)
    def _p(s, y, i):
        k = np.clip((np.broadcast_to(y, i.shape) - s.Y[0]) / .008, 0, len(s.Y) - 1.001); a, b = k.astype(int), np.clip(i, 0, s.R.shape[1] - 1.001).astype(int); f, g = k - a, np.clip(i, 0, s.R.shape[1] - 1.001) - b; R = s.R
        r = (R[a, b] * (1 - g) + R[a, b + 1] * g) * (1 - f) + (R[a + 1, b] * (1 - g) + R[a + 1, b + 1] * g) * f; O = s.O[b] * (1 - g)[:, None] + s.O[b + 1] * g[:, None]; d = s.d[b] * (1 - g)[:, None] + s.d[b + 1] * g[:, None]; q = O + d * r[:, None]; return np.stack([q[:, 0], np.broadcast_to(y, i.shape), q[:, 1]], 1)
    def p(s, dy, off, k=slice(None), sous=None): # point à dy au-dessus du bas de tôle, décalé de off vers l'extérieur ; sous la tôle, la ligne du bas sert d'appui
        dy, off = np.broadcast_to(dy, (s.n,)), np.broadcast_to(off, (s.n,)); P = s._p(s.yb + np.maximum(dy, .012), s.i) + s.N * off[:, None]; P[:, 1] = s.yb + dy; return P[k]
    def a(s, z): return int(np.argmin(np.abs(s.p(.03, 0)[:, 2] - z) + (0 if s.sens else 9))) # station à la largeur z
def balaye(M, runs, mats, bouts=True, ao=1.): # runs : morceaux lisses du profil, chacun une liste de lignes (n, 3) ; arêtes franches entre morceaux
    tous = np.concatenate([np.stack(r, 1) for r in runs], 1); c = tous.mean(1); n = len(c)
    for r, m in zip(runs, mats if isinstance(mats, (list, tuple)) else [mats] * len(runs)):
        G = np.stack(r, 1); j = n // 2; q = 0
        for i in (n // 5, j, 4 * n // 5): k = G.shape[1] // 2; k = max(k, 1); nr = np.cross(G[i + 1, k] - G[i - 1, k], G[i, k] - G[i, k - 1]); q += np.sign(nr.dot((G[i, k] + G[i, k - 1]) / 2 - c[i]))
        M.grid(G, m, q < 0, ao=ao)
    m = mats[0] if isinstance(mats, (list, tuple)) else mats
    if bouts:
        for i, o in ((0, 1), (n - 1, n - 2)):
            d = unit(c[i] - c[o]); V = np.concatenate([[c[i]], tous[i]]); k = len(V) - 1; f = [[0, q + 1, (q + 1) % k + 1] for q in range(k)]; w = sum(np.cross(V[b] - V[a], V[e] - V[a]) for a, b, e in f); M.add(V, np.repeat(d[None], k + 1, 0), f if w.dot(d) > 0 else [q[::-1] for q in f], m, ao=ao)
def levre(M, N, k, out, haut, ep, mats, monte=0., rentre=.07): # lèvre moulée : naît sur la tôle, s'évase, tranche franche, dessous
    p = lambda dy, off: N.p(np.asarray(dy) + monte, off, k); balaye(M, [[p(haut, .0015), p(haut * .62, .004 + out * .10), p(haut * .30, .006 + out * .36), p(haut * .10, .004 + out * .74), p(0, out)], [p(0, out), p(-ep, out - .003)], [p(-ep, out - .003), p(-ep, -rentre)], [p(-ep, -rentre), p(.004, -rentre)]], mats)
def lame_plate(M, N, k, out, ep, mat, dy=0., rentre=.10): p = lambda y, o: N.p(np.asarray(y) + dy, o, k); balaye(M, [[p(0, -rentre), p(0, np.asarray(out) - .006)], [p(0, np.asarray(out) - .006), p(-ep * .5, out), p(-ep, np.asarray(out) - .006)], [p(-ep, np.asarray(out) - .006), p(-ep, -rentre)]], mat)
def plaquette(M, P, ep, mat): # plaque mince de contour P (points coplanaires ou presque)
    P = A(P); c = P.mean(0); n = unit(sum(np.cross(P[i] - c, P[(i + 1) % len(P)] - c) for i in range(len(P)))); k = len(P)
    for g in (1, -1): V = np.concatenate([[c], P]) + n * g * ep / 2; f = [[0, i + 1, (i + 1) % k + 1] for i in range(k)]; M.add(V, np.repeat((n * g)[None], k + 1, 0), f if g > 0 else [q[::-1] for q in f], mat)
    for i in range(k): a, b = P[i], P[(i + 1) % k]; e = unit(np.cross(b - a, n)); e = e if e.dot((a + b) / 2 - c) > 0 else -e; G = np.array([[a - n * ep / 2, a + n * ep / 2], [b - n * ep / 2, b + n * ep / 2]]); q = np.cross(G[1, 0] - G[0, 0], G[0, 1] - G[0, 0]); M.grid(G, mat, q.dot(e) < 0, N=np.broadcast_to(e, (2, 2, 3)))
def tirant(M, a, b, r=.0045): a, b = A(a), A(b); u = unit(b - a); M.tube([a, b], r, 8, METAL); [M.tube([q, q + u * s * .022], r * 1.7, 8, PLASTIC) for q, s in ((a, 1), (b, -1))]
# ---------- 2. avant
def avant(vo, D):
    st = STYLE[vo.id]
    if vo.id == 'tempest': avant_(vo, D, st); [D.pop(k, None) for k in ('lame1', 'lame3', 'lame4', 'lame5')]; return # sa grande lame d'origine cache les petites
    avant_(vo, D, st)
    if vo.id == 'atlas': D.pop('lame4', None) # sous son bouclier plat, la bavette ne se voit pas
def avant_(vo, D, st):
    if st == 'tt': avant_tt(vo, D); return pare_chocs_acier(vo.nue('lame2'), D)
    N = vo.nav = Nappe(vo, 1); t = N.t; tout = slice(None); ybm = N.yb[N.n // 2]; g = {'classique': .72, 'luxe': .82, 'van': 1., 'muscle': 1.05, 'sport': 1., 'super': 1.12}[st]; bout = lambda a=.90, m=.30: m + (1 - m) * (1 - pas(t, a, 1.)) ** .8
    M = Mesh(); levre(M, N, tout, .040 * g * bout(), .050, .011, CARBON, .012 * pas(t, .55, .95)); L = N.p(-.004 + .012 * pas(t, .55, .95), .040 * g * bout() + .0005); st in ('sport', 'super') and M.tube(L[6:-6], .0028, 6, ACCENT); D['lame1'] = M
    # course : lame plate, joues, tirants, et moustaches sur les sportives
    M = Mesh(); o = .078 * g * bout(.93, .55); lame_plate(M, N, tout, o, .013, CARBON, .002); levre(M, N, tout, .016 * bout(), .045, .004, CARBON, .004)
    for s in (-1, 1):
        j = np.where(t > .80)[0]; j = j[j > N.n // 2] if s > 0 else j[j < N.n // 2][::-1]; O = N.p(.002, o); I = N.p(.002, .0); q = O[j]; h = np.linspace(.03, .078, len(j)); plaquette(M, [q[0], q[-1], q[-1] + A(0, h[-1], 0), q[len(q) // 2] + A(0, h[-1] * .92, 0), q[0] + A(0, .012, 0)], .006, CARBON)
        i = N.a(s * .30 * min(1., vo.la)); hh = .150; b = N.p(hh, -.004)[i]; a = N.p(.002, o - .022)[i]; tirant(M, a, b)
        if st in ('sport', 'super', 'muscle'):
            for q, (dy, e) in enumerate(((.105, 1.), (.185, .78))):
                k = np.where((t > .60) & (t < .92))[0]; k = k[k > N.n // 2] if s > 0 else k[k < N.n // 2]; u = (t[k] - .60) / .32; l = .056 * e * np.sin(np.clip(u * .80 + .16, 0, 1) * PI) ** .8; y = dy + .050 * u; f = np.zeros(N.n); Y = np.zeros(N.n); f[k], Y[k] = l, y; a, b = N.p(Y, -.010, k), N.p(Y + .012 * (f > 0), f, k); d = A(0, .0032, 0); balaye(M, [[a + d, b + d], [b + d, b - d], [b - d, a - d]], CARBON)
    D['lame2'] = M
    M = Mesh(); levre(M, N, tout, .022 * bout(.86, .25), .036, .012, [PAINT, PLASTIC, PLASTIC, PLASTIC]); st in ('classique', 'luxe') and M.tube(N.p(-.004, .022 * bout(.86, .25) + .001)[4:-4], .0035, 8, CHROME); D['lame3'] = M
    # bavette : pan vertical qui descend vers la route
    M = Mesh(); d = max(.018, min(.055, ybm - SOL - .012)); f = 1 - .55 * pas(t, .72, 1.); p = N.p; m = PAINT if st in ('classique', 'luxe', 'super') else PLASTIC; balaye(M, [[p(.040, .0015), p(.018, .010), p(-d * .35 * f, .013), p(-d * f, .004)], [p(-d * f, .004), p(-d * f - .004, .010 * f)], [p(-d * f - .004, .010 * f), p(-d * f - .008, .004), p(-d * f - .004, -.010)], [p(-d * f - .004, -.010), p(.0, -.022)]], [m, RUBBER, RUBBER, PLASTIC])
    if ybm - d > .10: [M.lathe([(-.002, .006), (.002, .006), (.004, .004), (.004, .0004)], p(.004, .013)[i], N.N[i], 8, METAL) for i in range(6, N.n - 6, 9)]
    if ybm - d > .070: D['lame4'] = M
    M = Mesh() # ailerons d'angle : deux pièces séparées, le milieu reste d'origine
    for s in (-1, 1):
        k = np.where(t > .40)[0]; k = k[k > N.n // 2] if s > 0 else k[k < N.n // 2]; r = pas(t, .40, .66); levre(M, N, k, .004 + .056 * g * r * bout(.94, .6), .014 + .062 * r, .010, CARBON, .010 * r); O = N.p(.010 * r, .004 + .056 * g * r * bout(.94, .6)); j = np.where((t > .72) & (t < .97))[0]; j = j[j > N.n // 2] if s > 0 else j[j < N.n // 2][::-1]
        q = O[j]; plaquette(M, [q[0], q[len(q) // 2], q[-1], q[-1] + A(0, .055, 0), q[len(q) // 2] + A(0, .045, 0)], .005, CARBON)
    D['lame5'] = M
def avant_tt(vo, D):
    N = vo.nav = Nappe(vo, 1, True, .75); n = N.n; X = N.R[(N.Y > N.yb[n // 2]) & (N.Y < N.yb[n // 2] + .50)]; av = float(N.O[0, 0] + X[:, 90 - 14:90 + 15].max()); yb = float(N.yb[n // 2]); zt = vo.la * .86
    face = lambda z, off: np.stack([av + off - .10 * np.abs(z / zt) ** 3 - .10 * pas(np.abs(z / zt), .80, 1.), 0 * z, z], 1)
    def ligne(y, off, l=1., m=41): z = np.linspace(-zt * l, zt * l, m); P = face(z, off); P[:, 1] = y; return P
    if 1:
        M = Mesh(); y1, y2, y3 = yb + .10, yb + .30, min(yb + .52, vo.y(av - .25, 0.) - .06); B = ligne(y1, .055, .94); B[[0, -1], 0] -= .10; M.tube(B, .030, 16, GLOSS); L = spline([ligne(y1, .058, .52)[0], ligne(y2, .068, .50)[0], ligne(y3 - .05, .062, .46)[0], ligne(y3, .058, .38)[0], (av + .064, y3 + .012, 0), ligne(y3, .058, .38)[-1], ligne(y3 - .05, .062, .46)[-1], ligne(y2, .068, .50)[-1], ligne(y1, .058, .52)[-1]], 60); M.tube(L, .026, 16, GLOSS)
        M.tube(ligne(y2, .066, .50)[2:-2], .019, 14, GLOSS)
        for s in (-1, 1):
            M.tube([(av + .066, y1, s * .20), (av + .070, y2, s * .20), (av + .062, y3 + .004, s * .17)], .016, 12, GLOSS); M.bar([(av - .13, y1 - .02, s * .36), (av + .055, y1 - .01, s * .36)], .085, .012, METAL, (0, 0, 1), .3); c = A(av + .115, y1 + .085, s * .44); M.lathe([(-.05, .001), (-.05, .045), (.0, .072), (.018, .074), (.020, .064)], c, (1, 0, 0), 26, PLASTIC, sharp=(1, 3)); M.lathe([(.012, .066), (.020, .040), (.022, .0005)], c, (1, 0, 0), 26, LAMP, g=.12); M.bar([c - A(.02, .035, 0), A(av + .058, y1 + .02, s * .44)], .035, .010, METAL, (0, 0, 1), .3)
        D['lame1'] = M
    M = Mesh(); w = .40; P = [(av - .005, yb + .13), (av - .03, yb + .02), (av - .16, yb - .045), (av - .42, yb - .06)]; z = np.linspace(-w, w, 9); rows = [np.stack([x + 0 * z - .03 * (z / w) ** 2, y + .02 * (np.abs(z / w) ** 4), z * (1 - .10 * i / 3)], 1) for i, (x, y) in enumerate(P)]
    for i in range(3): a, b = rows[i], rows[i + 1]; nr = unit(np.cross(b[4] - a[4], a[5] - a[4])); nr = nr if nr[0] - nr[1] > 0 else -nr; balaye(M, [[a, b], [b, b - nr * .006], [b - nr * .006, a - nr * .006], [a - nr * .006, a]], METAL)
    a, b = rows[1], rows[2]; nr = unit(np.cross(b[4] - a[4], a[5] - a[4])); nr = nr if nr[0] - nr[1] > 0 else -nr
    for q in np.linspace(-.27, .27, 6): f = lambda u: A(np.interp(q, z, a[:, 0]) * (1 - u) + np.interp(q, z, b[:, 0]) * u, np.interp(q, z, a[:, 1]) * (1 - u) + np.interp(q, z, b[:, 1]) * u, q) + nr * .002; M.bar([f(.2), f(.5), f(.8)], .035, .004, GRILLE, nr, .5)
    [M.lathe([(-.002, .012), (.003, .012), (.006, .007), (.006, .0004)], A(P[0][0] - .02 - .03 * (q / w) ** 2, yb + .075, q) + A(.012, 0, 0), (1, -.25, 0), 8, METAL) for q in (-.34, -.12, .12, .34)]; D['lame3'] = M
def pare_chocs_acier(vo, D): # pare-chocs d'expédition en acier, avec treuil : il prend la place de celui d'origine, d'une aile à l'autre
    T = vo.V[vo.F[np.isin(vo.m, vo.peau + [CHROME, METAL, GRILLE, RUBBER])]].reshape(-1, 3); r = vo.R[0]; ya = {'nomade': .47, 'titan': .52, 'bucheron': .47}[vo.id]; h = .25; yb = ya + h; q = T[(T[:, 1] > ya + .02) & (T[:, 1] < yb + .06) & (T[:, 0] > r[0] + r[3])]; av = float(np.percentile(q[np.abs(q[:, 2]) < .5][:, 0], 99.5)) + .035
    zt = max(vo.la, r[2] + r[4] / 2) - .01; xa = r[0] + r[3] + .075 if vo.id != 'bucheron' else av - .16; M = Mesh(); n = 61; z = np.linspace(-1, 1, n); a = np.abs(z); zz = z * zt; milieu = pas(a, .62, .50); x = av + .085 * milieu - (av - xa) * pas(a, .72, 1.) ** 1.5; y0 = ya + .075 * pas(a, .55, .95); y1 = yb - .03 * (1 - milieu)
    N = np.stack([1 + 0 * z, 0 * z, .9 * np.sign(z) * pas(a, .70, .95)], 1); N /= np.linalg.norm(N, axis=1)[:, None]; L = lambda y, d: np.stack([x, y, zz], 1) + N * np.asarray(d)[..., None] * A(1., 0, 1.)
    p0, p1, p2, p3, p4, p5 = L(y1, -.20 * np.ones(n)), L(y1, -.004 + 0 * z), L(y1 - .035, .030 + 0 * z), L(y0 + .070, .030 + 0 * z), L(y0, -.030 + 0 * z), L(y0 + .010, -.20 * np.ones(n)); lim = lambda p: np.stack([np.maximum(p[:, 0], max(xa - .055, av - .34)), p[:, 1], p[:, 2]], 1); p0, p5 = lim(p0), lim(p5)
    balaye(M, [[p0, p1], [p1, p2], [p2, p3], [p3, p4], [p4, p5]], PLASTIC); xq = av + .115; yc = (ya + yb) / 2 + .02
    M.rbox((xq + .004, yc, 0), (.02, .098, .50), .008, METAL); M.lathe([(-.18, .032), (-.18, .050), (-.163, .050), (-.158, .034), (.158, .034), (.163, .050), (.18, .050), (.18, .032)], (xq + .034, yc, 0), (0, 0, 1), 22, METAL, sharp=(1, 2, 3, 4, 5, 6)); [M.tube([(xq + .034 + .040 * np.cos(b), yc + .040 * np.sin(b), k + d) for b, d in zip(np.linspace(0, 2 * PI, 13), np.linspace(0, .011, 13))], .0055, 5, ACCENT, False) for k in np.linspace(-.150, .135, 27)]
    e = av + .085 * 0 + .030
    for s in (-1, 1):
        M.tube([(xq + .002, ya + .075, s * .35), (xq + .062, ya + .080, s * .35), (xq + .068, ya + .040, s * .35), (xq + .020, ya + .035, s * .35)], .0125, 8, ACCENT); i = int(np.argmin(np.abs(zz - s * zt * .70))); c = (p2[i] + p3[i]) / 2; R = rot((0, 1, 0), float(np.arctan2(-N[i, 2], N[i, 0]))); M.rbox(c + N[i] * .002, (.020, .088, .17), .008, GLOSS, R); M.rbox(c + N[i] * .013, (.008, .066, .148), .003, LAMP, R); [M.rbox(c + N[i] * .015 + A(0, 0, k), (.010, .070, .006), .002, GLOSS, R) for k in (-.037, 0, .037)]
        M.bar([(av - .22, ya + .11, s * .34), (av + .05, ya + .11, s * .34)], .10, .016, METAL, (0, 0, 1), .3)
    M.tube(spline([(av + .050, yb - .01, -.40), (av + .055, yb + .15, -.36), (av + .057, yb + .17, -.29), (av + .060, yb + .17, .29), (av + .055, yb + .15, .36), (av + .050, yb - .01, .40)], 40), .024, 14, GLOSS); [M.tube([(av + .055, yb - .01, k), (av + .060, yb + .17, k)], .014, 10, GLOSS) for k in (-.14, .14)]
    D['lame2'] = M
# ---------- 3. bas de caisse
def bas(vo, D):
    if vo.id in ('nomade', 'titan', 'bucheron'): return marchepieds(vo.nue('jupe'), D)
    N = Nappe(vo, 0); st = STYLE[vo.id]; t = N.t; b = np.clip(np.minimum(t, 1 - t) / .06, 0, 1); b = .25 + .75 * b ** .7; g = {'classique': .75, 'luxe': .85, 'van': 1.}.get(st, 1.05); tout = slice(None); yb = N.yb; lib = float(np.median(yb)) - SOL; H = Mesh(); levre(H, N, tout, .030 * g * b, .048, .010, CARBON); st in ('sport', 'super') and H.tube(N.p(-.004, .0305 * g * b)[4:-4], .0028, 6, ACCENT); K = {'jupe1': H}
    H = Mesh(); o = .062 * g * b * mix(.82, 1.08, 1 - t); lame_plate(H, N, tout, o, .012, CARBON, 0.); levre(H, N, tout, .012 * b, .040, .004, CARBON, .002); O = N.p(0, o); q = np.where(t < .15)[0][::-1]; plaquette(H, [O[q[0]], O[q[-1]], O[q[-1]] + A(0, .105, 0), O[q[-1]] + A(.05, .110, 0)], .006, CARBON); [tirant(H, N.p(0, o - .014)[i], N.p(.085, -.003)[i], .0038) for i in (N.n * 3 // 10, N.n * 6 // 10)]; K['jupe2'] = H
    H = Mesh(); d = max(.004, min(.030, lib - .01)); p = N.p; h = .105; balaye(H, [[p(h, .0012), p(h * .86, .010 * b), p(h * .55, .026 * g * b), p(h * .15, .032 * g * b), p(-d * .6, .026 * g * b)], [p(-d * .6, .026 * g * b), p(-d, .018 * b)], [p(-d, .018 * b), p(-d, -.06)]], [PAINT, PLASTIC, PLASTIC]); k = np.where((t > .07) & (t < .27))[0]; u = np.linspace(0, 1, len(k)); e = np.sin(np.clip(u, 0, 1) * PI) ** .45; f = np.zeros(N.n); f[k] = e; m = h * .40
    surf = lambda y: np.interp(y / h, [-.1, .15, .55, .86, 1.], [.027 * g, .032 * g, .026 * g, .010, .0012]); a_, b_ = m - .024 * f, m + .024 * f; ac = [N.p(q, surf(q) + .0022, k) for q in (a_, a_ * .5 + b_ * .5, b_)]; H.grid(np.stack(ac, 1), GRILLE); H.grid(np.stack(ac, 1), GRILLE, True); ferme = np.concatenate([ac[0], ac[2][::-1], ac[0][:1]]); H.tube(ferme, .0035, 6, CARBON, False); K['jupe3'] = H
    for q, H in K.items(): M = Mesh(); M.join(H).join(H, True); D[q] = M
def marchepieds(vo, D): # tout-terrain : ils remplacent celui d'origine
    f, r = vo.R[0], vo.R[1]; x1, x0 = f[0] - vo.ra[0] - .05, r[0] + vo.ra[1] + .05; q = vo.fp[(vo.fp[:, 0] > x0 + .1) & (vo.fp[:, 0] < x1 - .1) & (vo.fp[:, 2] > .4)]; yb = float(np.percentile(q[:, 1], 1)); zs = float(np.percentile(q[(q[:, 1] < yb + .16)][:, 2], 97)); y = yb - .035; K = {}; xm = (x0 + x1) / 2; ap = np.linspace(x0 + .16, x1 - .16, 4)
    H = Mesh(); [H.tube(spline([(x0 + .02, y + .05, z - .10), (x0 + .05, y, z), (xm, y, z), (x1 - .05, y, z), (x1 - .02, y + .05, z - .10)], 30), .025, 14, CHROME) for z in (zs + .085,)]; H.tube([(x0 + .06, y, zs - .01), (x1 - .06, y, zs - .01)], .020, 12, CHROME); [H.bar([(k, y - .002, zs - .16), (k, y - .002, zs + .08)], .045, .014, GLOSS, (0, 1, 0), .4) for k in ap]
    for k in (x1 - .42, x0 + .42): H.rbox((k, y + .018, zs + .040), (.34, .016, .115), .007, PLASTIC); [H.bar([(k - .15, y + .028, zs + .040 + d), (k + .15, y + .028, zs + .040 + d)], .010, .005, RUBBER, (0, 1, 0), .3) for d in (-.036, -.012, .012, .036)]
    K['jupe1'] = H
    H = Mesh(); H.rbox((xm, y + .002, zs + .030), (x1 - x0 - .06, .046, .175), .020, PLASTIC); H.rbox((xm, y + .027, zs + .032), (x1 - x0 - .16, .006, .130), .003, METAL); [H.bar([(k, y + .032, zs - .022), (k, y + .032, zs + .086)], .013, .005, RUBBER, (0, 1, 0), .3) for k in np.arange(x0 + .13, x1 - .12, .042)]; H.bar([(x0 + .05, y + .004, zs + .1185), (x1 - .05, y + .004, zs + .1185)], .012, .004, CHROME, (0, 0, 1), .3); [H.bar([(k, y - .012, zs - .17), (k, y - .012, zs + .02)], .06, .018, METAL, (0, 1, 0), .4) for k in ap]; K['jupe2'] = H
    H = Mesh(); H.bar([(x0 + .02, y + .005, zs - .005), (x1 - .02, y + .005, zs - .005)], .072, .062, GLOSS, (0, 1, 0), .25); H.tube(spline([(x0 + .02, y + .005, zs + .01), (x0 + .16, y + .012, zs + .105), (xm, y + .012, zs + .100), (x1 - .16, y + .012, zs + .080), (x1 - .02, y + .005, zs + .01)], 34), .023, 14, GLOSS); [H.tube([(k, y + .008, zs + .01), (k, y + .012, zs + .095)], .015, 10, GLOSS) for k in np.linspace(x0 + .24, x1 - .24, 5)]; [H.bar([(k, y - .002, zs - .17), (k, y - .002, zs + .02)], .06, .040, METAL, (0, 1, 0), .4) for k in ap]; a, b = np.linspace(x0 + .26, x1 - .26, 5)[[0, 4]]; H.bar([(a, y + .020, zs + .055), (b, y + .020, zs + .050)], .050, .005, METAL, (0, 1, 0), .3); K['jupe3'] = H
    for q, H in K.items(): M = Mesh(); M.join(H).join(H, True); D[q] = M
def galerie(vo, D): # galerie de toit chargée, à la place de la rampe de phares seule
    if vo.id not in ('titan', 'bucheron'): return
    if vo.id == 'titan': D.pop('toit1', None) # il a déjà sa rampe d'origine
    h = vo.j['h']; x = np.arange(-1.6, 1.4, .02); y = vo.y(x, np.full(len(x), .30)); top = float(np.nanpercentile(y[(y > .8 * h)], 60)); ok = np.abs(y - top) < .035; ok &= x < float(x[ok].max()) - (.20 if vo.id == 'titan' else .10); xa, xb = float(x[ok].min()) + .02, float(x[ok].max()); zt = vo.la * .66; Y = max(float(np.max(vo.y(np.linspace(xa, xb, 12), np.full(12, k)))) for k in (0., .3, zt)) + .085; M = Mesh(); xm = (xa + xb) / 2
    for dy, r in ((0., .017), (.085, .014)): M.tube(spline([(xm, Y + dy, zt), (xb - .08, Y + dy, zt), (xb, Y + dy, zt - .08), (xb, Y + dy, 0), (xb, Y + dy, -zt + .08), (xb - .08, Y + dy, -zt), (xm, Y + dy, -zt), (xa + .08, Y + dy, -zt), (xa, Y + dy, -zt + .08), (xa, Y + dy, 0), (xa, Y + dy, zt - .08), (xa + .08, Y + dy, zt), (xm, Y + dy, zt)], 72), r, 10, GLOSS)
    [M.bar([(k, Y, -zt), (k, Y, zt)], .040, .012, GLOSS, (0, 1, 0), .4) for k in np.linspace(xa + .06, xb - .06, 7)]; [M.tube([(k, Y, s * zt), (k, Y + .085, s * zt)], .009, 8, GLOSS) for k in np.linspace(xa + .10, xb - .10, 5) for s in (-1, 1)]
    for k in (xa + .10, xb - .10):
        for s in (-1, 1): g = float(vo.y(k, s * (zt - .03))); M.bar([(k, g - .004, s * (zt - .03)), (k, Y, s * zt)], .055, .016, METAL, (0, 0, 1), .4); M.rbox((k, g + .004, s * (zt - .03)), (.09, .014, .07), .005, RUBBER)
    l = xb - xa; M.rbox((xm - l * .10, Y + .100, .20), (l * .56, .175, .40), .028, PLASTIC); [M.bar([(xm - l * .10 + d, Y + .012, .20 + s * .204), (xm - l * .10 + d, Y + .185, .20 + s * .204)], .028, .006, METAL, (0, 0, 1), .3) for d in (-l * .17, l * .17) for s in (-1, 1)]; M.rbox((xm - l * .10, Y + .125, .20), (l * .565, .010, .408), .004, RUBBER)
    for i in range(2): c = A(xm - l * .22 + i * .25, Y + .105, -.24); M.rbox(c, (.20, .185, .33), .026, ACCENT); M.bar([c + A(-.06, .098, -.05), c + A(.06, .098, -.05)], .018, .016, ACCENT, (0, 1, 0), .5); M.rbox(c + A(0, .0, 0), (.206, .020, .336), .004, RUBBER)
    D['toit5'] = M
# ---------- 4. arrière
def arriere(vo, D):
    st = STYLE[vo.id]
    if st in ('tt', 'van') or vo.id == 'atlas': return
    N = vo.nar = Nappe(vo, -1); t = N.t; n = N.n; ym = float(N.yb[n // 2]); ech = [(z, y - r) for x, y, z, r in vo.ech]; libre = lambda z: all(abs(abs(z) - abs(q)) > .055 or y > ym + .012 for q, y in ech); P0 = N.p(.0, 0.); zmax = np.abs(P0[:, 2]).max(); xz = lambda z: P0[N.a(z), 0]; g = {'classique': .75, 'luxe': .85}.get(st, 1.)
    k = np.where(np.abs(P0[:, 2]) < zmax * .80)[0]; e = np.clip(np.minimum(np.arange(len(k)), np.arange(len(k))[::-1]) / 5., .15, 1); f = np.zeros(n); f[k] = e; H = {}
    for nom, out, ch, nb, lz in (('diff1', .042 * g, .075, 5, .40), ('diff2', .085 * g, .110, 7, .54)):
        M = Mesh(); ch = min(ch, ym - SOL); a, b, c = N.p(.006, out * f, k), N.p(-.006, out * f - .002, k), N.p(-ch * .55, -.26, k); c[:, 0] = c[:, 0].mean(); hb = N.p(.034, .0015, k); balaye(M, [[hb, N.p(.018, out * f * .30 + .003, k), a], [a, b], [b, c], [c, c + A(0, .02, 0)]], CARBON)
        for z in np.linspace(-lz, lz, nb):
            if not libre(z): continue
            x = xz(z); o = out * 1.15; plaquette(M, [(x + .25, ym - ch * .60, z), (x + .20, ym - ch, z), (x - o * .4, ym - ch * .86, z), (x - o, ym - ch * .30, z), (x - o, ym - .002, z)], .007 if nom == 'diff1' else .009, CARBON)
        if nom == 'diff2' and libre(0): M.rbox((xz(0) - out * .92, ym - .020, 0), (.02, .026, .10), .006, PLASTIC); M.rbox((xz(0) - out * .92 - .011, ym - .020, 0), (.006, .018, .088), .002, TAIL)
        D[nom] = M
    M = Mesh()
    for s in (-1, 1):
        j = np.where(t > .46)[0]; j = j[j > n // 2] if s > 0 else j[j < n // 2]; r = pas(t, .46, .68); o = .004 + .040 * g * r * (1 - .55 * pas(t, .90, 1.)); levre(M, N, j, o, .014 + .060 * r, .010, PAINT if st in ('classique', 'luxe') else CARBON, .004 * r)
    D['diff3'] = M
def bord_ar(vo, toit): # arête arrière du coffre ou du toit : point d'appui d'une règle penchée ; s'arrête là où la tôle plonge sur le côté
    zs = np.linspace(0, vo.la * (.80 if not toit else .62), 21); xm = vo.xr; h = vo.j['h']; P = []
    for z in zs: x = np.arange(xm + .005, xm + (.75 if not toit else 1.2), .006); y = vo.y(x, np.full(len(x), z)); ok = (y > (.80 if toit else .35) * h); k = np.argmax(np.where(ok, -x * .55 + y * (1. if not toit else 1.6), -9)); P.append((x[k], y[k], z))
    P = A(P); d = np.abs(np.diff(P[:, 1])) / np.diff(zs); f = np.where((d > .42) & (zs[1:] > vo.la * .45))[0]; m = (np.abs(P[:, 0] - P[0, 0]) > .20) & (zs > vo.la * .4); j = min(f[0] + 1 if len(f) else 21, np.argmax(m) if m.any() else 21); z1 = zs[max(j - 1, 8)]; Z = np.linspace(0, z1, 17); P = np.stack([np.interp(Z, zs, P[:, 0]), np.interp(Z, zs, P[:, 1]), Z], 1)
    for i in (0, 1): q = np.r_[P[:0:-1, i], P[:, i]]; P[:, i] = doux(q, 9)[16:]
    for _ in range(3): # les pointes restent sur le dessus
        P[:, 1] = vo.y(P[:, 0], P[:, 2]); d = np.diff(P[:, 1]) / np.diff(P[:, 2]); b = np.where((np.abs(d) > .38) & (P[1:, 2] > vo.la * .40))[0]
        if not len(b): break
        Z = np.linspace(0, P[max(b[0] - 1, 6), 2], 17); P = np.stack([np.interp(Z, P[:, 2], P[:, 0]), np.interp(Z, P[:, 2], P[:, 1]), Z], 1)
    q = np.r_[P[:0:-1, 1], P[:, 1]]; P[:, 1] = np.maximum(doux(q, 5)[16:], P[:, 1]); return np.concatenate([P[:0:-1] * [1, 1, -1], P])
def becquet(vo, E, toit, haut, rec, av, mats): # lèvre fondue dans la tôle
    n = len(E); s = np.abs(E[:, 2]) / E[-1, 2]; t = np.clip((1.03 - s) / .30, 0, 1) ** .7; M = Mesh(); xa = E[:, 0] + av * mix(.45, 1, t); G = []
    for u in np.linspace(0, 1, 9): x = xa + (E[:, 0] - rec * t - xa) * u; base = np.where(x > E[:, 0], np.maximum(vo.y(np.maximum(x, E[:, 0]), E[:, 2]), E[:, 1] - .015), E[:, 1]); G.append(np.stack([x, base + .0015 + .004 * min(u * 5, 1) + haut * t * u ** 1.9, E[:, 2]], 1))
    e = .010; tr = G[-1] - A(.004, e, 0) * np.maximum(t, .3)[:, None]; bas_ = E + A(.035, -.020 if not toit else -.012, 0); balaye(M, [G, [G[-1], tr], [tr, tr * .5 + bas_ * .5 - A(.010, 0, 0) * t[:, None], bas_]], mats); return M
def ailerons(vo, D, plaque_v):
    ty = vo.o.get('aile')
    if not ty: return
    vo = vo.nue('ail')
    toit = ty == 'toit'; st = STYLE[vo.id]; E = bord_ar(vo, toit); n = len(E); m = n // 2
    if st != 'van': D['ail1'] = becquet(vo, E, toit, .042 if not toit else .034 if st == 'van' else .004, .026 if not toit else .12, .12, [PAINT, CARBON, CARBON]); D['ail4'] = becquet(vo, E, toit, .088 if not toit else .080 if st == 'van' else .050, .050 if not toit else .25, .26 if not toit else .16, [PAINT if st != 'super' else CARBON, PLASTIC, PLASTIC])
    if not toit: # arche des années 1990 : l'aile naît des angles du coffre
        z = E[-1, 2] - .05; h = .155; zz = np.r_[np.full(4, -1.), np.linspace(-1, 1, 25), np.full(4, 1.)]; P = []
        u = np.linspace(-1, 1, 45); s = np.sign(u) * np.minimum(np.abs(u) * 1.22, 1.); k = np.clip((np.abs(u) - .72) / .28, 0, 1); yy = h * (1 - k ** 2.2); zz = s * z * (1 + .012 * np.sin(k * PI)); xe = np.interp(zz, E[:, 2], E[:, 0]); ye = np.interp(zz, E[:, 2], E[:, 1]); y0 = E[m, 1]; x = xe + .115 - .055 * (yy / h); y = np.where(k > 0, ye + yy - .010 * k, y0 + yy + .012 * (1 - (zz / z) ** 2)); y = mix(y, ye + yy, k); P = np.stack([x, y, zz], 1)
        T = unit(np.gradient(P, axis=0)); U = unit(np.cross(T, [1., 0, 0])); U = U * np.sign(U[len(U) // 2, 1]); c = .170 + .02 * k; a = np.linspace(0, 1, 9); pr = [(.5 * (1 - np.cos(a * PI)))]; q = pr[0]; e = .020 * np.sqrt(np.clip(q, 0, 1)) * (1.25 - q) + .0025; hau = [P + np.stack([c * (.42 - i), 0 * c, 0 * c], 1) + U * f for i, f in zip(q, e)]; ba = [P + np.stack([c * (.42 - i), 0 * c, 0 * c], 1) - U * f * .75 for i, f in zip(q, e)][::-1]; M = Mesh(); balaye(M, [hau, [hau[-1], ba[0]], ba, [ba[-1], hau[0]]], PAINT)
        [M.rbox((float(np.mean([hau[4][i][0]])), float(vo.y(hau[4][i][0], s_ * z)) + .004, s_ * z), (.20, .012, .055), .005, PLASTIC, rot((0, 0, 1), float(np.arctan2(vo.y(hau[4][i][0] + .08, s_ * z) - vo.y(hau[4][i][0] - .08, s_ * z), .16)))) for i, s_ in ((0, -1), (-1, 1))]; M.rbox((float(hau[-1][22][0]) + .004, float(P[22][1]) - .012, 0), (.012, .012, .16), .004, TAIL); D['ail5'] = M
    xe, ye = E[m, 0], E[m, 1]; zp0 = .36 if not toit else .30; hb = vo.la
    for k, (env, corde, h, el) in enumerate(((min(.70, hb - .16), .215, .175 if not toit else .085, 1), (hb - .10, .27, .27 if not toit else .14, 2))):
        M = Mesh(); xc = xe + (corde * .80 if not toit else corde * .72); y_ = ye + h; H = Mesh(); aile(H, (xc, y_, 0., corde), (xc - .01, y_ - .012, env, corde * .92), CARBON, .11, 13, 12, (0, 1, 0), True, 0.); M.join(H).join(H, True)
        if el == 2: H = Mesh(); aile(H, (xc - corde * .84, y_ + .052, 0., corde * .42), (xc - corde * .84, y_ + .042, env, corde * .40), CARBON, .12, 9, 8, (0, 1, 0), True, 0.); [H.V.__setitem__(i, (v - A(xc - corde * .84, y_ + .05, 0)) @ rot((0, 0, 1), -.30).T.T + A(xc - corde * .84, y_ + .05, 0)) for i, v in enumerate(H.V)]; M.join(H).join(H, True)
        for s in (-1, 1): # dérives arrondies et pieds
            q = corde * (1.10 if el == 1 else 1.27); hd = .030 * el; dv = spline([(xc + .018, y_ + .004), (xc - corde * .10, y_ + .030), (xc - corde * .60, y_ + hd + .012), (xc - q + .02, y_ + hd + .020), (xc - q, y_ + hd), (xc - q, y_ - .02 * el), (xc - q + .03, y_ - .045 * el), (xc - corde * .35, y_ - .050 * el), (xc - .01, y_ - .030)], 26); plaque_v(M, (dv, s * (env + .004)), .008, CARBON)
            zp = s * min(zp0 + .06 * k, E[-1, 2] - .06); xb = [xe + .17, xe + .035]; yb = vo.y(xb, [zp, zp]) - .004
            if el == 1: L = np.concatenate([spline([(xb[0], yb[0]), (xb[0] - .035, yb[0] + (y_ - yb[0]) * .5), (xc - corde * .20, y_ - .006)], 8), spline([(xc - corde * .66, y_ - .004), (xb[1] - .004, yb[1] + (y_ - yb[1]) * .5), (xb[1], yb[1])], 8)]); plaque_v(M, (L, zp), .012, PAINT if st in ('sport', 'luxe', 'classique') else CARBON)
            else:
                a = spline([(xb[0], yb[0]), (xb[0] + .015, yb[0] + (y_ - yb[0]) * .45), (xc + .045, y_ + .010), (xc + .010, y_ + .052), (xc - corde * .30, y_ + .056), (xc - corde * .55, y_ + .040)], 22); b = spline([(xb[1], yb[1]), (xb[1] + .050, yb[1] + (y_ - yb[1]) * .50), (xc + .005, y_ + .000), (xc - corde * .10, y_ + .026), (xc - corde * .30, y_ + .030), (xc - corde * .54, y_ + .020)], 22); G = np.array([[(*p, zp) for p in a], [(*p, zp) for p in b]]).transpose(1, 0, 2); [M.grid(G + A(0, 0, g * .005), CARBON, N=np.broadcast_to(A(0, 0, float(g)), G.shape)) for g in (-1, 1)]; [M.grid(np.stack([G[:, i] - A(0, 0, .005), G[:, i] + A(0, 0, .005)], 1), CARBON) for i in (0, 1)]
            M.rbox((np.mean(xb), float(np.mean(yb)) + .006, zp), (.17, .014, .045), .005, PLASTIC, rot((0, 0, 1), float(np.arctan2(yb[0] - yb[1], xb[0] - xb[1]))))
        D['ail%d' % (k + 2)] = M
# ---------- 5. échappement
ORIGINE = {'vulcan': [(-2.12, .42, .068, .055, 1.)], 'solane': [(-2.277, .335, .560, .031, 2.75)], 'atlas': [(-2.26, .445, .445, .037, 2.35)]} # sorties d'origine que la recherche ne sait pas lire
def embout(X, c, r, lg, forme, mat, large=1.): # canule : ronde, ovale ou carrée, avec un intérieur sombre
    x, y, z = c; a = np.linspace(0, 2 * PI, 33); e, kz = {'rond': (2., 1.), 'ovale': (2.3, 1.38), 'carre': (6., 1.10)}[forme]; kz = large if large > 1 else kz; co, si = np.cos(a), np.sin(a); S = np.stack([np.sign(si) * np.abs(si) ** (2 / e), np.sign(co) * np.abs(co) ** (2 / e) * kz], 1)
    prof = [(-.09, .97), (.0, 1.), (lg - .010, 1.03), (lg - .002, 1.045), (lg, 1.02), (lg - .003, .95), (lg - .03, .90), (-.02, .86)]; G = np.array([[(x - q - (.014 * s[0] if forme != 'rond' and q > 0 else 0), y + s[0] * r * m - .03 * q, z + s[1] * r * m) for s in S] for q, m in prof])
    for i0, i1, dehors, mt in ((0, 5, 1, mat), (4, 8, -1, mat if mat != CARBON else METAL)): g = G[i0:i1]; q = np.cross(g[1, 5] - g[0, 5], g[0, 6] - g[0, 5]); v = g[0, 5] - g[0, :-1].mean(0); X.grid(g, mt, (q.dot(v) * dehors) < 0, cv=True)
    b = G[-1, :-1]; V = np.concatenate([[b.mean(0)], b]) + A(.004, 0, 0); k = len(b); f = [[0, i + 1, (i + 1) % k + 1] for i in range(k)]; q = np.cross(V[1] - V[0], V[2] - V[0]); X.add(V, np.tile([-1., 0, 0], (k + 1, 1)), f if q[0] < 0 else [i[::-1] for i in f], RUBBER, ao=.15)
def echappements(vo, D, sorties, fond_pc):
    vo.ech = []
    if vo.o['m'] == 'elec' or vo.id in ('comete', 'chronos', 'titan', 'nomade'): return # réacteurs, cheminées : rien à changer
    yb = fond_pc(vo, -1); L = [(*q, 1.) for q in sorties(vo) if q[2] > -.01 and (vo.o.get('ar') or q[1] < yb + (.30 if q[2] > .05 else .16))]; L = ORIGINE.get(vo.id, L); vo.ech = [q[:4] for q in L]
    if not L: N = Nappe(vo, -1); z = .46; P = N.p(.02, 0.)[N.a(z)]; L = [(float(P[0]) + .02, yb - .014, z, .036, 1.)]
    ec = min([np.hypot(a[1] - b[1], a[2] - b[2]) for i, a in enumerate(L) for b in L[:i]] + [2 * q[2] for q in L if q[2] > .012] + [9.])
    for k, mat, gr, lg, forme in ((1, CHROME, 1.14, .055, 'rond'), (2, HOT, 1.24, .085, 'rond'), (3, CARBON, 1.18, .075, 'ovale'), (4, METAL, 1.20, .050, 'carre')):
        M = Mesh()
        for x, y, z, r, large in L:
            r = max(r, .034) * gr + .003; r = min(r, ec / {'rond': 2.12, 'ovale': 2.92, 'carre': 2.36}[forme]); X = Mesh()
            if large > 1: r = L[0][3] * gr * .98; embout(X, (x, y, z), r, lg, 'carre', mat, large) # canule rectangulaire d'origine : la nouvelle la recouvre
            else: embout(X, (x, y, z), r, lg, forme, mat)
            if k == 2 and large == 1: [X.lathe([(q, r * 1.012 + .001), (q + .004, r * 1.012 + .0025), (q + .008, r * 1.012 + .001)], (x, y, z), (-1, -.03, 0), 28, METAL) for q in (.004, .034)]
            M.join(X); abs(z) < .012 or M.join(X, True)
        D['echap%d' % k] = M
# ---------- 6. capot
def capots(vo, D):
    c = vo.cap; G = c['G'].copy(); nu, nv = G.shape[:2]; x, z, Y = G[..., 0], G[..., 2], G[..., 1]; X_ = lambda x, z: np.stack([x ** i * z ** j for i in range(5) for j in (0, 2, 4)], -1); xm, xs = x.mean(), np.ptp(x) / 2; w = np.ones(x.size, bool); f = lambda x, z: X_((A(x) - xm) / xs, A(z) / .7)
    for _ in range(5): k = np.linalg.lstsq(f(x, z).reshape(-1, 15)[w], Y.ravel()[w], rcond=None)[0]; e = Y.ravel() - f(x, z).reshape(-1, 15) @ k; w = np.abs(e) < max(.006, 1.6 * np.median(np.abs(e)))
    lis = lambda x, z: f(x, z) @ k; e = np.abs(Y - lis(x, z)); ar = vo.o.get('ar', 0)
    D['prise4'] = None # capot carbone : peint par le shader, au joint près
    if ar: return
    b0, xe = c['b0'], vo.o['c'][0][0]; lo = xe - b0; lib = lambda x, z: float(np.abs(vo.y(x, z) - lis(x, z)).max()) < .014 # la place est libre : ni ouïe ni compresseur d'origine
    def bosse(M, xm, zc, l, w, h, ouv, bouche=True, mat=PAINT):
        n = 19; u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(-1, 1, n), indexing='ij'); X = xm - l / 2 + l * u; Z = zc + v * w * mix(.78, 1., u); H = h * (np.sin(np.clip(u * ouv, 0, 1) * PI / 2) if bouche else np.sin(np.clip(u, 0, 1) * PI) ** .7) * np.clip(1 - np.abs(v) ** 3., 0, 1) ** .6; g = np.stack([X + (.030 * (1 - v * v) * (u > .99) if bouche else 0), vo.y(X, Z) - .003 + H, Z], -1); q = np.cross(g[1, 9] - g[0, 9], g[0, 10] - g[0, 9]); M.grid(g, mat, q[1] < 0)
        if bouche: f_ = g[-1]; b = f_.copy(); b[:, 1] = vo.y(b[:, 0], b[:, 2]) - .004; e = np.stack([f_ - A(.014, .008, 0), b - A(.014, 0, 0)]); M.grid(e, GRILLE); M.grid(e, GRILLE, True); M.tube(f_ - A(.004, .002, 0), .0055, 8, mat)
    zz = np.linspace(-.2, .2, 5)[:, None]; l = min(.52, lo * .62); xm = b0 + lo * .44; xx = np.linspace(xm - l / 2, xm + l / 2, 9)[None]
    elec = vo.o['m'] == 'elec'
    if not elec and lib(*np.broadcast_arrays(xx, zz)): M = Mesh(); bosse(M, xm, 0., l, .20, .062, 1.25); D['prise1'] = M
    if not elec and lib(*np.broadcast_arrays(xx, zz)): M = Mesh(); bosse(M, b0 + lo * .47, 0., lo * .80, .30, .060, 1., False); [M.bar(np.array([(q, float(vo.y(q, s * .255)) + .0025, s * .255) for q in np.linspace(b0 + lo * .16, b0 + lo * .80, 9)]), .010, .006, GLOSS, (0, 1, 0), .4) for s in (-1, 1)]; D['prise5'] = M
    zn = min(.26, G[13][-1, 2] * .48); ln = min(.30, lo * .40); xn = b0 + lo * .52; xa = np.linspace(xn - ln / 2, xn + ln / 2, 7)[None]
    if not elec and vo.id != 'livreur' and lib(*np.broadcast_arrays(xa, zn + np.linspace(-.08, .08, 5)[:, None])): M = Mesh(); [bosse(M, xn, s * zn, ln, .085, .038, 1.3) for s in (-1, 1)]; D['prise3'] = M
    M = Mesh(); l, w = min(.40, lo * .46), .115; zq = min(.30, G[13][-1, 2] * .52); x0 = xm - l * .45; a = np.linspace(x0, x0 + l, 9)
    if vo.id == 'brutus' or not lib(*np.broadcast_arrays(a[None], zq + np.linspace(-w / 2, w / 2, 5)[:, None])): return
    for s in (-1, 1): # capot aéré : deux panneaux carbone à persiennes
        zc = s * zq; Z = lambda x_: zc - (x_ - x0 - l / 2) * .10 * s; P = np.array([[(x_, float(vo.y(x_, Z(x_) + q)) + .0035, Z(x_) + q) for q in np.linspace(-w / 2, w / 2, 5)] for x_ in a]); q = np.cross(P[1, 2] - P[0, 2], P[0, 3] - P[0, 2]); M.grid(P, CARBON, q[1] < 0); [M.bar(np.array([(x_, float(vo.y(x_, Z(x_) + q)) + .003, Z(x_) + q) for x_ in a]), .008, .008, PAINT, (0, 1, 0), .4) for q in (-w / 2, w / 2)]
        for x_ in np.linspace(x0 + .04, x0 + l - .04, 6): p = [A(x_, float(vo.y(x_, Z(x_) + q)) + .011, Z(x_) + q) for q in np.linspace(-w * .44, w * .44, 3)]; M.bar(p, .042, .005, CARBON, unit(A(.42, 1, 0)), .3); r = [q_ - A(.022, .006, 0) for q_ in p]; M.bar(r, .014, .003, GRILLE, (0, 1, 0), .3)
    D['prise2'] = M
# ---------- 7. toit
def toits(vo, D, rampe):
    rampe(vo, D)
    if vo.id == 'nomade': return # galerie chargée d'origine
    h = vo.j['h']; g = vo.g[0]; T = vo.V[vo.F[np.isin(vo.m, vo.peau)]]; n = unit(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])); c = T.mean(1); m = (c[:, 1] > .86 * h) & (n[:, 1] > .80) & (np.abs(c[:, 2]) < .30)
    if not m.any(): return
    X = c[m][:, 0]; x0, x1 = float(np.percentile(X, 1)), float(np.percentile(X, 99)); vide = lambda x, z: float(np.ptp(vo.y(x, z) - np.polyval(np.polyfit(np.ravel(x), np.ravel(vo.y(x, z)), 3), x)))
    zl = .10
    for z in np.arange(.10, vo.la, .02): # largeur du pavillon : jusqu'où la tôle reste presque plate
        if float(vo.y((x0 + x1) / 2, 0.) - vo.y((x0 + x1) / 2, z)) > .075: break
        zl = z
    vo.pav = (x0, x1, zl); xa, xb = x0 + .04, x1 - .03; u, v = np.linspace(0, 1, 22), np.linspace(-1, 1, 23); P = np.array([[(xa + (xb - xa) * i + .05 * (1 - j * j) * (i - .5), 0, j * zl * .95) for j in v] for i in u]); y = vo.y(P[..., 0], P[..., 2]); med = y.copy()
    for _ in range(12): med[1:-1, 1:-1] = np.minimum(med[1:-1, 1:-1], (med[:-2, 1:-1] + med[2:, 1:-1] + med[1:-1, :-2] + med[1:-1, 2:]) / 4 + .002)
    if xb - xa > .45 and vo.id not in ('kryos', 'tempest') and np.percentile(y - med, 97) < .02: P[..., 1] = np.maximum(y, med) + .0035; M = Mesh(); q = np.cross(P[11, 11] - P[10, 11], P[10, 12] - P[10, 11]); M.grid(P, CARBON, q[1] < 0); R = np.concatenate([P[0], P[1:, -1], P[-1, ::-1][1:], P[::-1, 0][1:]]); B = R - A(0, .006, 0); M.grid(np.stack([R, B], 1), CARBON); M.grid(np.stack([R, B], 1), CARBON, True); D['toit3'] = M
    if STYLE[vo.id] in ('sport', 'muscle') or vo.id in ('aurion', 'selene', 'vulcan'): # prise d'air de rallye, bouche vers l'avant
        M = Mesh(); xm = xb - .26; w = .15; n = 17; u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(-1, 1, n), indexing='ij'); X = xm - .20 + .40 * u; Z = v * w * mix(.7, 1., u); H = .058 * np.sin(np.clip(u * 1.2, 0, 1) * PI / 2) * np.clip(1 - np.abs(v) ** 3.4, 0, 1) ** .55; g = np.stack([X, vo.y(X, Z) - .003 + H, Z], -1); q = np.cross(g[1, 8] - g[0, 8], g[0, 9] - g[0, 8]); M.grid(g, PAINT if vo.id != 'kairos' else CARBON, q[1] < 0); f = g[-1]; b = f.copy(); b[:, 1] = vo.y(b[:, 0], b[:, 2]) - .004; e = np.stack([f - A(.014, .008, 0), b - A(.014, 0, 0)]); M.grid(e, GRILLE); M.grid(e, GRILLE, True); M.tube(f - A(.004, .002, 0), .005, 8, PLASTIC); D['toit4'] = M
    if STYLE[vo.id] in ('luxe', 'van', 'sport') and vo.id not in ('comete', 'kairos') or vo.id == 'bucheron': # coffre de toit sur deux barres
        M = Mesh(); xm = (xa + xb) / 2 - .02; l = min(1.55, max(.9, (xb - xa) * .95)); zb = zl * .64; x2 = [xm - l * .27, xm + l * .27]; yt = max(float(vo.y(q, z)) for q in np.linspace(xm - l / 2, xm + l / 2, 9) for z in (0., .2)) + .055
        for q in x2: M.bar(np.array([(q, yt + .012, z) for z in np.linspace(-zb, zb, 7)]), .050, .020, METAL, (0, 1, 0), .5); [M.bar([(q, float(vo.y(q, s * zb)) - .002, s * zb), (q, yt + .012, s * zb * .985)], .065, .022, PLASTIC, (0, 0, 1), .4) for s in (-1, 1)]
        zc = .10 if zb > .45 else 0.; S = [(xm - l / 2, yt + .066, .030, .030, .22, 3.), (xm - l * .46, yt + .090, .075, .070, .30, 3.4), (xm - l * .2, yt + .11, .115, .082, .34, 3.6), (xm + l * .15, yt + .105, .112, .078, .34, 3.6), (xm + l * .38, yt + .075, .078, .048, .30, 3.2), (xm + l / 2, yt + .048, .018, .018, .20, 2.6)]; loft(M, S, GLOSS, 34, 32); [M.bar(np.array([(xm - l * .45, yt + .100, s * .306), (xm - l * .2, yt + .108, s * .345), (xm + l * .15, yt + .103, s * .345), (xm + l * .36, yt + .078, s * .312)]), .010, .006, PLASTIC, (0, 1, 0), .4) for s in (-1, 1)]; D['toit2'] = M
# ---------- 8. ailes larges
def ailes(vo, D):
    if vo.id in ('nomade', 'titan', 'kairos', 'neon86', 'livreur'): return # déjà élargies
    for nom, Rk0, ou0, lisse in (('ailes', [.078, .060, .040, .018, .002, -.006, -.004], [-.003, .010, .026, .036, .034, .024, -.030], 0), ('ailes2', [.150, .118, .080, .040, .006, -.006, -.004], [-.0015, .009, .024, .040, .041, .032, -.030], 1)):
        M = Mesh()
        for w, ra in zip(vo.R, vo.ra):
            a = np.radians(np.linspace(-20, 200, 48)); Rk = np.maximum(ra + A(Rk0), w[3] + .020); ou = A(ou0); base = np.stack([w[0] + (ra + .050) * np.cos(a), w[1] + (ra + .050) * np.sin(a)], 1); ymin = float(np.percentile(vo.fp[(np.abs(vo.fp[:, 0] - w[0]) < ra + .15) & (vo.fp[:, 2] > .5)][:, 1], 1)); ok = base[:, 1] > ymin + .035; a = a[ok]; n = len(a); t = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 8., 0, 1) ** .7; G = np.zeros((n, 7, 3))
            for j in range(7):
                r = np.maximum(Rk[j], ra + .010) if j < 4 else ra + .012; r = np.full(n, r); 
                if lisse and j < 4: r = ra + (r - ra) * mix(.45, 1., t) # fondue : large au-dessus de la roue, étroite aux pointes
                rr = np.full(n, Rk[j]) if not (lisse and j < 4) else r; p = np.stack([w[0] + r * np.cos(a), w[1] + r * np.sin(a)], 1); z = doux(vo.sd.at(p)[0][:, 2], 7); G[:, j] = np.stack([w[0] + rr * np.cos(a), w[1] + rr * np.sin(a), z + ou[j] * (t if ou[j] > 0 else 1)], 1)
            ref = G[:, :4, 2].max(1); G[:, 4:6, 2] = np.maximum(G[:, 4:6, 2], ref[:, None] - A([.002, .012])); G[:, 6, 2] = ref - .055; H = Mesh(); q = np.cross(G[n // 2 + 1, 1] - G[n // 2, 1], G[n // 2, 2] - G[n // 2, 1]); H.grid(G, PAINT, q[2] < 0)
            if not lisse:
                for i in range(3, n - 2, max(1, n // 7)): p = (G[i, 1] + G[i, 2]) / 2; nr = unit(np.cross(G[i + 1, 1] - G[i, 1], G[i, 2] - G[i, 1])); nr = nr * np.sign(nr[2]); H.lathe([(-.003, .0085), (.002, .0080), (.0045, .0055), (.0045, .0004)], p, nr, 6, METAL)
            M.join(H).join(H, True)
        D[nom] = M
