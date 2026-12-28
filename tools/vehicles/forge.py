# Atelier commun des voitures modélisées dans Blender. Chaque voiture (voitures3.py) décrit ses lignes, ses creux et ses détails ; dimensions, roues et vitres viennent de sa fiche de garage_cars.py.
# Repère de travail : x avant, y haut, z droite. Outils de base (cage lissée, découpes, ombrage, joints) : aurion.py.
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aurion import *
from mathutils import Vector
MOD = os.path.dirname(J)
lin = lambda L, x: np.interp(x, *np.array(sorted(L)).T)
def pc(L, x): return pch(sorted(L), np.atleast_1d(np.asarray(x, float)))
# ---------- 1. cage : sept lignes de flanc tirées de la fiche, retouchées par la voiture (o['d'][ligne] = [(x, dy, dz)...])
def lignes(P, o):
    xf, xr = P['xf'], P['xr']; Rf, ef = P.get('rf', (.55, 2.7)); Rr, er = P.get('rr', (.42, 3.)); xa, xb = xf - o.get('nez', .34), xr + o.get('poupe', .20); f = o.get('interp', pc)
    pl = lambda x: np.where(x > xf - Rf, np.clip(1 - np.clip((x - xf + Rf) / Rf, 0, 1) ** ef, 0, 1) ** (1 / ef), np.where(x < xr + Rr, np.clip(1 - np.clip((xr + Rr - x) / Rr, 0, 1) ** er, 0, 1) ** (1 / er), 1.))
    fl = lambda x: sum(v * np.exp(-(x - a) ** 2 / (2 * o.get('aile', .27) ** 2)) for a, v in zip(P['ax'], o.get('flare', P.get('flare', (.02, .03)))))
    c = lambda k, x: f(P[k], x); milieu = lambda x: np.clip((P['ax'][0] - .30 - x) / .30, 0, 1) * np.clip((x - P['ax'][1] - .30) / .40, 0, 1); cr = o.get('creux', .05)
    B = [lambda x: (c('fl', x), c('ws', x) - .12), lambda x: (c('fl', x) + .008, c('ws', x) - .03), lambda x: (c('ys', x), c('ws', x) + fl(x) * .6), lambda x: (mix(c('ys', x), c('ym', x), .55), c('wm', x) + fl(x) * .9 - cr * milieu(x)),
         lambda x: (c('ym', x) + .06, c('wm', x) + fl(x)), lambda x: (mix(c('ym', x), c('yb', x), .62), mix(c('wm', x), c('wb', x), .55) + fl(x) * .8), lambda x: (mix(c('yb', x), c('yd', x), .75), mix(c('wb', x), c('wd', x), .32) + fl(x) * .35)]
    def lig(k, x): # hauteur et demi-largeur de la ligne k
        x = np.atleast_1d(np.asarray(x, float)); y, z = B[k](x); D = o.get('d', {}).get(k)
        if D: y = y + f([(a, b) for a, b, _ in D], x); z = z + f([(a, b) for a, _, b in D], x)
        if k in o.get('yabs', {}): y = f(o['yabs'][k], x)
        return y, z * pl(x)
    S = sorted({round(a + d, 3) for a in P['ax'] for d in (-.44, -.30, -.15, 0, .15, .30, .44)} | {round(v, 3) for v in np.arange(P['ax'][1] + .66, P['ax'][0] - .56, .27)} | {round(xa - .10, 3), round(xb + .10, 3)}, reverse=True); X = []
    for x in S:
        if xb + .06 < x < xa - .06 and (not X or X[-1] - x > .075): X.append(x)
    return lig, X, xa, xb
def cage3(P, o):
    lig, X, xa, xb = lignes(P, o); FC = o.get('col', [0, .30, .58, .80, 1.]); AV, AR = o['avc'], o['arc']; f = o.get('interp', pc); bas = o.get('bas', 2); mb = o.get('matbas', CARBON)
    def bout(C, x0, ex, ey, dx):
        o_ = []
        for k in range(7): y, z = lig(k, x0); x = x0 + (dx[k] if dx else 0); o_.append([(C[k][0] + (x - C[k][0]) * u ** ex, C[k][1] + (float(y[0]) - C[k][1]) * u ** ey, float(z[0]) * u) for u in FC])
        return o_
    F, Q = bout(AV, xa, o.get('ea', 2.5), 1.9, o.get('dxa')), bout(AR, xb, o.get('eb', 2.2), 2.0, o.get('dxb')); n = len(X) + 2; Sd = []
    for k in range(7): y, z = lig(k, X); Sd.append([F[k][4]] + [(a, float(b), float(c)) for a, b, c in zip(X, y, z)] + [Q[k][4]])
    dt = o.get('dt', {}); yt, yd = lambda x: float(f(P['yt'], x)[0] if f is pc else lin(P['yt'], x)), None
    def nappe(k, haut):
        T = [F[k][:]]
        for i, x in enumerate(X):
            _, y, z = Sd[k][i + 1]; r = []
            for j, u in enumerate(FC[:-1]):
                Xx = x + (F[k][j][0] - F[k][4][0]) * np.exp(-(F[k][4][0] - x) / .30) + (Q[k][j][0] - Q[k][4][0]) * np.exp(-(x - Q[k][4][0]) / .22)
                if haut: e = o.get('bombe', 2.2); h = y + (yt(Xx) - y) * (1 - u ** e); D = dt.get(j); h = h + (float(pc(D, Xx)[0]) if D else 0.)
                else: h = y
                r.append((Xx, h, z * u))
            T.append(r + [(x, y, z)])
        return T + [Q[k][:]]
    T, Bq = nappe(6, 1), nappe(0, 0); fa, cr = [], []; q = lambda a, b, c, d, m: fa.append(((a, b, c, d), m)); mt = o.get('matiere')
    def ligne(L, v): [cr.append((a, b, float(v if np.isscalar(v) else np.interp((a[0] + b[0]) / 2, *np.array(sorted(v)).T)))) for a, b in zip(L[:-1], L[1:])]
    def m_(zone, k, j, x=0.): v = mt(zone, k, j, x) if mt else None; return v if v is not None else (mb if k < bas else PAINT)
    for k in range(6):
        for i in range(n - 1): q(Sd[k][i], Sd[k][i + 1], Sd[k + 1][i + 1], Sd[k + 1][i], m_('f', k, i, (Sd[k][i][0] + Sd[k][i + 1][0]) / 2))
        for j in range(4): q(F[k][j], F[k][j + 1], F[k + 1][j + 1], F[k + 1][j], m_('av', k, j)); q(Q[k][j], Q[k][j + 1], Q[k + 1][j + 1], Q[k + 1][j], m_('ar', k, j))
    for i in range(n - 1):
        for j in range(4): q(T[i][j], T[i][j + 1], T[i + 1][j + 1], T[i + 1][j], m_('d', 9, j, T[i][j][0])); q(Bq[i][j], Bq[i][j + 1], Bq[i + 1][j + 1], Bq[i + 1][j], RUBBER)
    for zone, G_ in (('f', Sd), ('av', F), ('ar', Q)):
        for k, v in o['aretes'].get(zone, {}).items(): ligne(G_[k], v)
    for j, v in o['aretes'].get('d', {}).items(): ligne([T[i][j] for i in range(n)], v)
    return fa, cr
# ---------- 2. petites pièces communes
def rond(cx, cy, r, t0, t1, n, pans=0): # passage de roue, rond ou à pans coupés
    t = np.linspace(t0, t1, n); k = 1.
    if pans: s = 2 * PI / pans; u = (t + PI / 2 + s / 2) % s - s / 2; k = 1 / np.cos(u); k = 1 + (np.minimum(k, 1.10) - 1) * .6
    return np.stack([cx + r * k * np.cos(t), cy + r * k * np.sin(t)], 1)
def optique(H, F_, t, k, mat=LAMP, fuite=.22, bout=.12): # lentille réglée au fond d'un creux : F_(t, w, profondeur)
    u_ = np.linspace(0, 1, len(t)); o_ = .28 * np.interp(np.minimum(u_, 1 - u_), [0, fuite], [bout, 1]); P = np.stack([F_(t, .5 + w * o_, k) for w in (-1, 0, 1)], 1); # bouts effilés
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 1], axis=0), axis=1))]; nr = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); d = F_(t[:1], .5, 0.)[0] - F_(t[:1], .5, .1)[0]; s = nr[len(t) // 2, 1] @ d < 0; H.grid(P, mat, s, N=-nr if s else nr, uv=np.stack(np.broadcast_arrays(L[:, None], np.array([[0, .5, 1.]])), -1), g=np.linalg.norm(P[:, 0] - P[:, 2], axis=1)[:, None] * np.ones((1, 3)))
def fourche(M, A_, J, B_, C_, dehors, w0, w1, ep, mat): # Y d'une seule pièce : tige A_-J, branches J-B_ et J-C_, bouts coupés droit
    A_, J, B_, C_ = (np.asarray(q, float).reshape(3) for q in (A_, J, B_, C_)); n = unit(np.cross(B_ - A_, C_ - A_)); n = n if n @ np.asarray(dehors, float) > 0 else -n; J = J - n * ((J - A_) @ n); a = unit(A_ - J); b = np.cross(n, a); D_ = sorted([(np.arctan2(v @ b, v @ a) % (2 * PI), np.linalg.norm(v), h / 2) for v, h in ((A_ - J, w0), (B_ - J, w1), (C_ - J, w1))]); L = []
    for i, (t, l, h) in enumerate(D_): u = np.array([np.cos(t), np.sin(t)]); g = np.array([-u[1], u[0]]); t2, _, h2 = D_[(i + 1) % 3]; v = np.array([np.cos(t2), np.sin(t2)]); L += [u * l - g * h, u * l + g * h, (u * h2 + v * h) / (u[0] * v[1] - u[1] * v[0])]
    L = np.array(L); P = J + L[:, :1] * a + L[:, 1:] * b; T = [[2, 5, 8], [0, 1, 2], [0, 2, 8], [3, 4, 5], [3, 5, 2], [6, 7, 8], [6, 8, 5]]; k = min(ep * .35, .003); c = unit(np.roll(P, -1, 0) - P); e = np.cross(c, n); m = unit(e + np.roll(e, 1, 0)); m = m / np.maximum((m * e).sum(1), .35)[:, None]
    M.add(P - m * k + n * ep / 2, np.repeat(n[None], 9, 0), T, mat)
    for i in range(9): j = (i + 1) % 9; q = [P[i] - m[i] * k + n * ep / 2, P[j] - m[j] * k + n * ep / 2, P[j] + n * (ep / 2 - k), P[i] + n * (ep / 2 - k), P[j] - n * ep / 2, P[i] - n * ep / 2]; M.add(q, [n, n, e[i], e[i], e[i], e[i]], [[0, 3, 2], [0, 2, 1], [3, 5, 4], [3, 4, 2]], mat)
def projecteur(H, c, ax, r, d0=True): # optique ronde : fût chromé, lentille bombée
    H.lathe([(-.030, r), (.008, r * 1.02), (.013, r * .98), (.012, r * .90), (-.004, r * .84)], c, ax, 26 if d0 else 10, CHROME, sharp=(2,)); H.lathe([(-.004, r * .85), (.006, r * .62), (.012, r * .34), (.014, .0005)], c, ax, 24 if d0 else 8, LAMP, g=r * 1.7); H.U[-1][:, 1] = .5 + .40 * H.U[-1][:, 1] / (r * .85); H.U[-1][:, 0] = r * 1.7 * .61
def tube_ech(H, c, r=.041, pans=0, mat=CHROME, d0=True): # sortie d'échappement creuse
    k = pans or (26 if d0 else 12); H.lathe([(.05, r * .82), (-.024, r * .86), (-.026, r * .96), (-.018, r), (.055, r * .90)], c, (1, 0, 0), k, mat, sharp=(1, 3)); H.lathe([(.045, .0005), (.045, r * .84)], c, (1, 0, 0), pans or 14, RUBBER, ao=.2); H.lathe([(-.022, r * .88), (.044, r * .84)], c, (1, 0, 0), k, HOT, ao=.4); H.F[-1] = np.concatenate([H.F[-1], H.F[-1][:, ::-1]])
def ailettes(e, y0, y1, zs, mat=PLASTIC, long=.28): # dérives du diffuseur, logées dans leur creux
    for z in zs: x = e['bk'].at(A((y0 + y1) / 2, z))[0][0]; e['H'].bar([(x + long, mix(y0, y1, .62), z * .95), (x + .10, (y0 + y1) / 2, z), (x + .006, (y0 + y1) / 2, z * 1.01)], [(y1 - y0) * .5, (y1 - y0) * 1.04, (y1 - y0) * .96], .009, mat, (0, 0, 1), .3)
def plaque3(e, y, out=.030): c = e['bk'].at(A(y, 0.))[0]; e['C'].rbox(c + A(.0165 - out, 0, 0), (.012, .115, .46), .006, PLATE); e['C'].rbox(c + A(.020 - out, 0, 0), (.014, .135, .485), .006, GLOSS)
def retro(H, m, mat=PAINT, pied=CARBON, k=1., haut=1.): # rétroviseur fuselé, à la place attendue par la vue conducteur ; pied=None : la voiture dessine le sien
    m = A(m); (H.bar([m + [.055, -.105, -.265], m + [.045, -.060, -.13], m + [.02, -.030, -.03]], [.050, .040, .055], .012, pied, (0, 1, 0), .45) if pied is not None else None); h = Mesh(); q = [(-.062, 0, .050, .046, .094), (-.050, 0, .053, .048, .098), (.0, .001, .052, .045, .096), (.045 * k, .002, .040, .034, .080), (.075 * k, .002, .018, .016, .045), (.082 * k, .002, .002, .002, .006)]; loft(h, [(a, b, c * haut, d * haut, f_, 3.) for a, b, c, d, f_ in q], mat, 14, 20); loft(h, [(-.066, 0, .046 * haut, .042 * haut, .088, 3.), (-.050, 0, .046 * haut, .042 * haut, .088, 3.)], GLOSS, 6, 20); h.box((-.0665, .001, 0), (.003, .074 * haut, .156), CHROME); H.join(h, False, rot((0, 1, 0), .10), m)
def feux_lisses(D): # filets rouges : marqués (largeur = 1) pour que le shader ne dessine pas les petits carrés des gros blocs de feux
    for m in (D.values() if isinstance(D, dict) else [D]):
        for i, c in enumerate(m.C):
            k = (c[:, 3] * 255 / 8).astype(int) == TAIL
            if k.any(): c = c.copy(); c[k, 1] = 1.; m.C[i] = c
    return D
def lire3(n): # modèle du jeu, au repère de travail
    import struct
    b = open(os.path.join(MOD, n + '.vmsh'), 'rb').read(); ns = struct.unpack_from('<I', b, 4)[0]; o = 8; V = []; nt = 0
    for _ in range(ns): nv, ni, fl = struct.unpack_from('<III', b, o + 32); o += 44; v = np.frombuffer(b, np.float32, nv * 3, o).reshape(-1, 3); o += nv * 12 + nv * 12 + nv * 8 + (nv * 8 if fl & 1 else 0) + nv * 4 + ni * 4; V.append(np.stack([-v[:, 2], v[:, 1], v[:, 0]], 1)); nt += ni // 3
    return np.concatenate(V), nt
# ---------- 3. assemblage
def serre3(P, tp): # pare-brise, vitres et toit de la fiche ; le bas des vitres suit la nouvelle caisse
    gx = P['gx']; GX = np.linspace(*gx, 72); li = P.get('lis', .05)
    if P.get('arc'): x_ = np.linspace(gx[0], GX[56], 900); y_ = curve(P['yr'], x_, li); l_ = np.r_[0, np.cumsum(np.hypot(np.diff(x_), np.diff(y_)))]; GX = np.r_[np.interp(np.linspace(0, l_[-1], 57), l_, x_), GX[57:]] # hayon ou cabine à dos droit : points serrés là où la paroi monte
    yr, wr, wg = curve(P['yr'], GX, li), curve(P['wr'], GX, li * 1.6), curve(P['wg'], GX, li * 1.6); yb = tp.at(np.stack([GX, wg], 1))[0][:, 1] - .018; ye = np.maximum(yr - curve(P.get('dr', .055), GX, .08), yb + .002); yr = np.maximum(yr, ye + .001); S_, gm = rsec(np.stack([np.stack([yb, wg], 1), np.stack([ye, wr], 1), np.stack([yr, 0 * yr], 1)], 1), P.get('rg', .09), 7, (9, 12), (.018, 'auto'))
    fr = np.clip((GX - P['wt']) / (gx[1] - P['wt']), 0, 1) * P.get('cf', .20) + np.clip((GX - P['wt'] + .3) / .3, 0, 1) * .05; ba = np.clip((P['rt'] - GX) / (P['rt'] - gx[0]), 0, 1) * P.get('cb', .10); k = 1 - np.clip(S_[..., 1] / np.maximum(wr[:, None], .1), 0, 1) ** 2
    GP = np.stack([GX[:, None] + (fr - ba)[:, None] * k, S_[..., 0], S_[..., 1]], -1); t = np.clip((np.arange(72) - 56) / 15, 0, 1)[:, None] * np.clip((np.arange(GP.shape[1]) - gm[0][1]) / 6, 0, 1); GP[..., 1] += (tp.at(GP[-1][:, [0, 2]])[0][:, 1] - .008 - GP[-1, :, 1])[None] * t * t * (3 - 2 * t); t = (np.clip((6 - np.arange(72)) / 6, 0, 1)[:, None] ** 2) * (1 if P.get('arc') else 0); GP[..., 1] += np.minimum(tp.at(GP[0][:, [0, 2]])[0][:, 1] - .010 - GP[0, :, 1], 0)[None] * t; GN = unit(np.cross(np.gradient(GP, axis=0), np.gradient(GP, axis=1))); GN = GN * (np.sign(GN[36, 3, 2]) or 1); GN[:, -1, 2] = 0; return Surf(GP, unit(GN)), (lambda x: np.interp(x, GX, np.arange(len(GX)))), gm[0][1], gm[1][0], GP.shape[1], GX
def longueurs(e): # longueur réelle le long du toit et de la lunette, pour chaque station
    G, GX = e['G'], e['GX']; k = min(int(e['a1']) + 1, e['nv'] - 1); lx = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G.P[:, k], axis=0), axis=1))]; return e['p']['gx'][0] + lx + np.arange(len(lx)) * 1e-7, GX
def lignes_vitres(e): # contours (x de la fiche, abscisse le long de la section) de la vitre latérale, du pare-brise et de la lunette
    G, a0, a1, nv, P, o = (e[k] for k in ('G', 'a0', 'a1', 'nv', 'p', 'o')); gx, wt, rt = P['gx'], P['wt'], P['rt']; cb, ct = P['cp']; pa = P.get('pa', 1.6); S_ = G.P[int(e['ui']((wt + rt) / 2))]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(S_, axis=0), axis=1))]; sv = lambda v: np.interp(v, np.arange(nv), L); vs = lambda q: np.interp(q, L, np.arange(nv)); fin = L[-1]
    h0, h1 = sv(a0 - .7), sv(a0 + pa - 1.1); x = np.linspace(ct, gx[1] - .05, 15); t = np.clip((x - wt + .30) / .55, 0, 1); haut = np.stack([x, h0 + (h1 - h0) * t * t * (3 - 2 * t)], 1); r = o.get('rvitre', .05); bp = o.get('bord_bas', .012)
    haut = haut[:-1] if haut[-1, 1] - bp < .07 else haut # pointe avant fine : pas de petit bout carré qui accroche
    lat = arrondi(np.concatenate([[[cb, bp]], haut, [[gx[1] - .05, bp]]]), r, True); m = sv(a1 + o.get('largpb', 1.0)); pb = arrondi([(wt + .02, fin + .2), (wt + .02, m), (gx[1] - .008, m), (gx[1] - .008, fin + .2)], r * 1.6, True); a = sv(a1 + P.get('pc', 1.4)); lu = [(rt - .02, fin + .2), (rt - .02, a), (gx[0] + .02, a * .45 + sv(a1) * .55 if o.get('lunette_ouverte') else a), (gx[0] + .02, fin + .2)]
    if P.get('arc'): lx, GX = longueurs(e); q = np.array(lu); q[:, 0] = np.interp(q[:, 0], GX, lx); q[2:, 0] = lx[0] + o.get('seuil', .035); lu = arrondi(q, r * 1.6, True); lu[:, 0] = np.interp(lu[:, 0], lx, GX) # coins ronds mesurés sur la paroi
    else: lu = arrondi(lu, r * 1.6, True)
    return dict(lat=lat, pb=pb, lu=lu), sv, vs, fin, dict(h0=h0, m=m, a=a, h1=h1)
def dedans(Q, L): # points dans un contour fermé
    x, y = Q[:, 0], Q[:, 1]; c = np.zeros(len(Q), bool)
    for (x0, y0), (x1, y1) in zip(L, np.roll(L, -1, 0)): k = (y0 > y) != (y1 > y); c ^= k & (x < (x1 - x0) * (y - y0) / (y1 - y0 if y1 != y0 else 1e-9) + x0)
    return c
def arrondi(L, r=.05, ferme=False, pas=.03): # ligne brisée à coins adoucis : grand rayon si l'angle est faible
    L = np.asarray(L, float); n = len(L); o = [] if ferme else [L[0]]
    for i in range(n) if ferme else range(1, n - 1):
        p, q, w = L[i - 1], L[i], L[(i + 1) % n]; u, v = q - p, w - q; lu, lv = np.linalg.norm(u), np.linalg.norm(v); u, v = u / max(lu, 1e-9), v / max(lv, 1e-9); e = min(.5 * lu, .5 * lv) if u @ v > .80 else min(r, .48 * lu, .48 * lv); k = (9 if e > .02 and u @ v < .80 else 5) if DET[0] > .5 else 3; t = np.linspace(0, 1, k)[:, None]; o += list((q - u * e) * (1 - t) ** 2 + 2 * q * t * (1 - t) + (q + v * e) * t * t)
    if not ferme: o.append(L[-1])
    o = np.array(o); k = np.r_[True, np.linalg.norm(np.diff(o, axis=0), axis=1) > 1e-5]; o = o[k]; return o[:-1] if ferme and np.linalg.norm(o[0] - o[-1]) < 1e-5 else o
def dense(L, n): # points ajoutés le long des segments, coins conservés
    L = np.asarray(L, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; u = np.unique(np.round(np.r_[s, np.linspace(0, s[-1], n)], 6)); k = np.array([x in np.round(s, 6) or np.abs(s - x).min() > .6 * s[-1] / n for x in u]); u = u[k]; return np.stack([np.interp(u, s, L[:, i]) for i in range(L.shape[1])], 1)
def ruban(M, f, L, d0, d1, h0, h1, mat, ferme=True, ao=1.): # bande de largeur régulière le long d'une ligne du plan des vitres ; f(points) -> position, normale ; h : décollement de chaque bord
    n = max(8, int(np.linalg.norm(np.diff(L, axis=0), axis=1).sum() / (.045 if DET[0] > .5 else .14))); q = np.concatenate([L, L[:1]]) if ferme else L; q = dense(q, n); n = len(q); g_ = unit(np.diff(q, axis=0)); t = np.concatenate([g_[:1], g_[1:] + g_[:-1], g_[-1:]]) # coins gardés : le joint suit exactement la découpe de la vitre
    if ferme: t[0] = t[-1] = g_[0] + g_[-1]
    t = unit(t); s = np.stack([t[:, 1], -t[:, 0]], 1); D_ = resample(np.concatenate([L, L[:1]]) if ferme else L, 400)
    def cote(d): # décalage sans pli : dans un angle serré, les points repliés se rangent sur le voisin valable
        z = q + s * d; ok = np.linalg.norm(z[:, None] - D_[None], axis=2).min(1) > abs(d) * .93 - .0005; i = np.arange(n); return z if ok.all() or not ok.any() else z[i[ok][np.abs(i[:, None] - i[ok][None]).argmin(1)]]
    P0, N0 = f(cote(d0)); P1, N1 = f(cote(d1)); A0, A1 = P0 + N0 * h0, P1 + N1 * h1; nr = unit(np.cross(unit(np.gradient(A0, axis=0)), A1 - A0)); nr = nr * np.sign((nr * N0).sum(1).mean() or 1) if abs((nr * N0).sum(1).mean()) > .3 else nr * np.sign(((A1 - A0) * 0 + nr) @ np.ones(3)).mean(); g = np.stack([A0, A1], 1); m = n // 2; c = np.cross(g[m + 1, 0] - g[m, 0], g[m, 1] - g[m, 0]); M.grid(g, mat, c @ nr[m] < 0, N=np.stack([nr, nr], 1), ao=ao)
def vitrage(e): # vitres, toit et montants d'un seul tenant : une surface unique, découpée par les contours des vitres
    from mathutils.geometry import delaunay_2d_cdt as cdt
    H, GL, G, ui, a0, a1, nv, P, d0, o = (e[k] for k in ('H', 'GL', 'G', 'ui', 'a0', 'a1', 'nv', 'p', 'd0', 'o')); gx, wt, rt = P['gx'], P['wt'], P['rt']; ct = P['cp'][1]; LV, sv, vs, fin, w = lignes_vitres(e); toit, cpil, ap = o.get('toit', PAINT), o.get('cpil', PAINT), P.get('apil', PAINT); trim = o.get('trim', P.get('trim', GLOSS)); f = lambda q: G.ev(ui(np.clip(q[:, 0], gx[0], gx[1])), vs(np.clip(q[:, 1], 0, fin - 1e-6)))
    V, E = [], []; lx, GX = longueurs(e); arc = P.get('arc'); lv = np.where(GX < rt + .10, lx, np.interp(rt + .10, GX, lx) + GX - rt - .10); W = (lambda q: np.stack([np.interp(np.asarray(q, float)[:, 0], GX, lv), np.asarray(q, float)[:, 1]], 1)) if arc else (lambda q: np.asarray(q, float)) # dos droit : découpe faite à la vraie longueur, sinon les triangles s'étirent et les reflets ondulent
    def ligne(q, ferme): q = W(q); q = np.concatenate([q, q[:1]]) if ferme else q; q = dense(q, int(np.linalg.norm(np.diff(q, axis=0), axis=1).sum() / (.05 if d0 else .16)) + 2); q = q[:-1] if ferme else q; k = len(V); V.extend(map(tuple, q)); E.extend((k + i, k + i + 1) for i in range(len(q) - 1)); E.append((k + len(q) - 1, k)) if ferme else None
    ligne([(gx[0], 0), (gx[1], 0), (gx[1], fin), (gx[0], fin)], True); ligne(LV['lat'], True)
    for k in ('pb', 'lu'): # contours ouverts au milieu de la voiture
        q = LV[k]; q = np.roll(q, -int(np.argmax(q[:, 1])), 0); s_ = q[:, 1] < fin - 1e-4; i = np.nonzero(s_)[0]; q = q[i[0]:i[-1] + 1]; ligne(np.concatenate([[[q[0, 0], fin]], q, [[q[-1, 0], fin]]]), False)
    L1, L2 = [(ct, w['h0']), (rt + .03, w['a']), (rt + .03, fin)], [(wt + .01, w['h0']), (wt + .02, w['m'])]
    if cpil != toit: ligne(L1, False)
    if ap != toit: ligne(L2, False)
    X = np.arange(gx[0], gx[1], .085 if d0 else .24)[1:]; X = np.unique(np.r_[X[X > rt + .10], e['GX'][(e['GX'] < rt + .10) & (e['GX'] > gx[0])][::2 if d0 else 6]]) if P.get('arc') else X; r = np.arange(0, nv, 1.6 if d0 else 4.)[1:]; B = np.concatenate([np.stack([X, np.full(len(X), sv(v))], 1) for v in r] + [np.stack([X, np.full(len(X), b)], 1) for b in (0, fin)]); LW = {k: W(v) for k, v in LV.items()}; c_ = np.concatenate([q for q in LW.values()]); B = W(B); B = B[(np.linalg.norm(B[:, None] - c_[None], axis=2).min(1) > (.022 if d0 else .06))]; V.extend(map(tuple, B)); from mathutils import Vector
    for tour in range(4 if d0 else 1): # là où le toit tourne vite, un triangle trop grand couperait la courbe et percerait les joints : on y ajoute un point
        R_ = cdt([Vector(v) for v in V], E, [], 0, 1e-5); q = np.array([tuple(v) for v in R_[0]]); F = np.array([t for t in R_[2] if len(t) == 3])
        if tour == 3 or not d0: break
        p_ = f(np.stack([np.interp(q[:, 0], lv, GX), q[:, 1]], 1) if arc else q)[0]; g = q[F].mean(1); d = np.linalg.norm(f(np.stack([np.interp(g[:, 0], lv, GX), g[:, 1]], 1) if arc else g)[0] - p_[F].mean(1), axis=1); g = g[(d > .0025) & (np.linalg.norm(g[:, None] - c_[None], axis=2).min(1) > .004)]
        if not len(g): break
        V.extend(map(tuple, g))
    g = q[F].mean(1); ar = np.abs((q[F[:, 1]] - q[F[:, 0]])[:, 0] * (q[F[:, 2]] - q[F[:, 0]])[:, 1] - (q[F[:, 1]] - q[F[:, 0]])[:, 1] * (q[F[:, 2]] - q[F[:, 0]])[:, 0]); k = ar > 1e-7; F, g = F[k], g[k]
    ver = dedans(g, LW['lat']) | dedans(g, LW['pb']) | dedans(g, LW['lu']); q = np.stack([np.interp(q[:, 0], lv, GX), q[:, 1]], 1) if arc else q; g = np.stack([np.interp(g[:, 0], lv, GX), g[:, 1]], 1) if arc else g; Ps, Ns = f(q); m = np.full(len(F), toit)
    if cpil != toit: m[g[:, 0] < np.interp(g[:, 1], [q_[1] for q_ in L1], [q_[0] for q_ in L1])] = cpil
    if ap != toit: m[g[:, 0] > np.interp(g[:, 1], [w['h0'], w['m']], [wt + .01, wt + .02])] = ap
    def pose_(M, F_, mat, dz, env=False, **kw):
        if not len(F_): return
        u, i = np.unique(F_, return_inverse=True); i = i.reshape(-1, 3); p, n = Ps[u] + Ns[u] * dz, Ns[u]; s_ = np.einsum('ij,ij->i', np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]), n[i].sum(1)) < 0; i[s_] = i[s_][:, ::-1]; M.add(p, -n if env else n, i[:, ::-1] if env else i, mat, p[:, [0, 2]], **kw)
    clair = d0 and P.get('clear', 1); pose_(GL if clair else H, F[ver], GLASS, .0)
    for mt in np.unique(m[~ver]): pose_(H, F[~ver & (m == mt)], int(mt), .007)
    if d0: pose_(H, F[~ver], CLOTH, -.012, True, ao=.5); H.C[-1][:, 2] = 1.
    lat, pb, lu = LV['lat'], LV['pb'], LV['lu']; sens = lambda L: 1 if (L[:, 0] * np.roll(L[:, 1], -1) - np.roll(L[:, 0], -1) * L[:, 1]).sum() > 0 else -1; coupe_ = lambda L: (lambda q: q[(q[:, 1] < fin - 1e-4)])(np.roll(L, -int(np.argmax(L[:, 1])), 0))
    f0 = f # lunette et pare-brise : largeurs mesurées sur la pente, sinon le cadre s'élargit et se plie là où la vitre est raide
    for L, ferme, mt in ((lat, True, trim), (pb, False, GLOSS), (lu, False, GLOSS)):
        f = f0 if ferme else (lambda q: f0(np.stack([np.interp(q[:, 0], lx, GX), q[:, 1]], 1))); L = L if ferme else np.stack([np.interp(L[:, 0], GX, lx), L[:, 1]], 1)
        s_ = sens(L); q = L if ferme else coupe_(L); q = q if ferme else np.concatenate([[[q[0, 0], fin - 1e-5]], q, [[q[-1, 0], fin - 1e-5]]]); lg = o.get('largtrim', .013)
        ruban(H, f, q, s_ * lg, 0, .0100, .0104, mt, ferme); (ruban(H, f, q, 0, -s_ * .003, .0104, -.001, RUBBER, ferme, .6), ruban(H, f, q, -s_ * .001, -s_ * (.020 if ferme else .034), .0034, .0030, GLOSS, ferme)) if d0 else None
    for b in P.get('bp', ()): y = np.array([[b, .02], [b - .01, w['h0'] - .004]]); ruban(H, f, y, -.032, .032, .0016, .0016, GLOSS, False)
    Q = pied_vitres(e, .012 if d0 else .05); Q = resample(Q, 260 if d0 else 60) # joint continu au pied des vitres
    for k in (.5, -.53) * (4 if d0 else 1): Q[1:-1] += k * (.5 * (Q[2:] + Q[:-2]) - Q[1:-1]) # adouci sans rétrécir les angles
    Q[[0, -1], 2] = 0; T_ = unit(np.gradient(Q[:, [0, 2]], axis=0)); Q[:, [0, 2]] += np.stack([T_[:, 1], -T_[:, 0]], 1) * .0035; y = e['tp'].at(Q[:, [0, 2]])[0][:, 1]; Q[:, 1] = np.clip(Q[:, 1] - .002, y, y + np.interp(Q[:, 0], [gx[1] - .60, gx[1] - .45], [.014 if P.get('arc') else 0., .03])); Q[1:-1, 1] = (Q[1:-1, 1] + Q[2:, 1] + Q[:-2, 1]) / 3; Q = Q[utiles(Q, .0012 if d0 else .006)]; H.tube(Q, .0065, 6, RUBBER, False, ao=.5)
def utiles(Q, tol): # points à garder pour ne pas s'écarter de plus de tol de la ligne : serrés dans les courbes, rares dans les droites
    g = np.zeros(len(Q), bool); g[[0, -1]] = True; p = [(0, len(Q) - 1)]
    while p:
        a, b = p.pop()
        if b - a < 2: continue
        u = unit(Q[b] - Q[a]); w = Q[a + 1:b] - Q[a]; d = np.linalg.norm(w - (w @ u)[:, None] * u, axis=1); i = int(np.argmax(d))
        if d[i] > tol: i += a + 1; g[i] = True; p += [(a, i), (i, b)]
    return g
def pied_vitres(e, pas): # bord visible du pavillon, du milieu avant au milieu arrière : là où il sort de la peau, ou bien le bord de l'ouverture découpée dans la caisse
    G, nv = e['G'], e['nv']; nu = len(e['GX']); U = np.linspace(0, nu - 1.001, 260 if pas < .03 else 90); W = np.linspace(0, nv - 1.001, 110 if pas < .03 else 45); a, b = np.meshgrid(U, W, indexing='ij'); P, N_ = G.ev(a.ravel(), b.ravel()); P = P + N_ * .007; h = P[:, 1] - e['tp'].at(P[:, [0, 2]])[0][:, 1]; q = P[:, [0, 2]]; b_ = e['trou']; c_ = np.roll(b_, -1, 0) - b_; t = np.clip(((q[:, None] - b_) * c_).sum(2) / np.maximum((c_ ** 2).sum(1), 1e-9), 0, 1); d = np.linalg.norm(q[:, None] - b_ - t[..., None] * c_, axis=2).min(1); h = np.maximum(h, np.where(dedans(q, b_), d, -d)).reshape(a.shape); h[0] = np.minimum(h[0], -1e-4); h[-1] = np.minimum(h[-1], -1e-4); h[:, 0] = np.minimum(h[:, 0], -1e-4); h = np.where(h == 0, 1e-9, h); lien = {}
    def pt(i, j, k): # point sur l'arête (i, j) -> i + 1 si k = 0, j + 1 si k = 1
        i2, j2 = (i + 1, j) if k == 0 else (i, j + 1); t = h[i, j] / (h[i, j] - h[i2, j2]); return U[i] + (U[i2] - U[i]) * t, W[j] + (W[j2] - W[j]) * t
    s = h > 0
    for i, j in zip(*np.nonzero((s[:-1, :-1] != s[1:, :-1]) | (s[:-1, :-1] != s[:-1, 1:]) | (s[1:, 1:] != s[1:, :-1]) | (s[1:, 1:] != s[:-1, 1:]))):
        A_ = [q for q, x, y in (((i, j, 0), s[i, j], s[i + 1, j]), ((i + 1, j, 1), s[i + 1, j], s[i + 1, j + 1]), ((i, j + 1, 0), s[i, j + 1], s[i + 1, j + 1]), ((i, j, 1), s[i, j], s[i, j + 1])) if x != y]
        for q, r in zip(A_[::2], A_[1::2]): lien.setdefault(q, []).append(r); lien.setdefault(r, []).append(q)
    best = []
    for d in [q for q, r in lien.items() if len(r) == 1]: # une chaîne part et arrive au milieu de la voiture
        c, vu = [d], {d}
        while True:
            r = [q for q in lien[c[-1]] if q not in vu]
            if not r: break
            c.append(r[0]); vu.add(r[0])
        best = c if len(c) > len(best) else best
    q = np.array([pt(*k) for k in best]); Q, N_ = G.ev(q[:, 0], q[:, 1]); Q = Q + N_ * .007; return Q if Q[0, 0] > Q[-1, 0] else Q[::-1]
def balais(e): # deux essuie-glaces couchés, posés sur la vitre
    G, nv, C = e['G'], e['nv'], e['C']; a = e['a1'] + 3.; c = nv - 1.001; U = len(e['GX']) - 1.001 - np.linspace(0., 12., 121); v, _, _, _, f = Mesh().join(e['H']).join(e['GL']).arr(); sol = BVHTree.FromPolygons(np.asarray(v, float).tolist(), np.asarray(f).tolist())
    def pt(v, d, h): d += .014; Q, N = G.ev(U, abs(v)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; i = np.searchsorted(L, d); r = sol.ray_cast(Q[i] + N[i] * .08, -N[i], .12)[0]; return ((Q[i] if r is None else np.array(r)) + N[i] * h) * [1, 1, -1 if v < 0 else 1]
    k = c - a; ligne = lambda t: (lambda q: c - q if q >= 0 else -(c + q))(t) # t : de +k (bord droit) à -k (bord gauche)
    for t0, t1 in ((-.10 * k, .86 * k), (-.92 * k, -.02 * k)):
        T = np.linspace(t0, t1, 11); D = np.linspace(.048, .095, 11); B = np.array([pt(ligne(t), d, .012) for t, d in zip(T, D)]); N = np.array([pt(ligne(t), d, .020) for t, d in zip(T, D)]) - B; C.bar(B, .009, .014, RUBBER, unit(N), .3); C.bar(B + N * 1.0, np.interp(np.linspace(0, 1, 11), [0, .5, 1], [.008, .016, .008]), .006, PLASTIC, unit(N), .45); i = 5; p = pt(ligne(t0 - .02 * k), .020, .010); C.bar(spline([p, mix(p, B[i], .5) + N[i] * 1.6, B[i] + N[i] * 1.4], 7), np.linspace(.020, .011, 7), .009, PLASTIC, unit(N[i]), .45); C.lathe([(-.004, .015), (.010, .014), (.013, .009), (.013, .0004)], p, unit(N[i]), 12, PLASTIC)
def rainure(pr, L, w=.0055, p=.009, r=.05): # joint de panneau vraiment creusé : outil de découpe qui suit la peau
    q = arrondi(L, r) if r else np.asarray(L, float); n = max(4, int(np.linalg.norm(np.diff(q, axis=0), axis=1).sum() / .045) + 2); k = np.linalg.norm(np.diff(q, axis=0), axis=1); s = np.r_[0, np.cumsum(k)]; u = np.unique(np.round(np.r_[np.linspace(0, s[-1], n), s], 4)); u = u[np.r_[True, np.diff(u) > .006]]; q = np.stack([np.interp(u, s, q[:, i]) for i in (0, 1)], 1); P, N = pr.at(q)
    for _ in range(3): # l'outil épouse la peau : sans cela il disparaît sous une arête
        a = (q[1:] + q[:-1]) / 2; pm, nm = pr.at(a); k = np.nonzero((np.linalg.norm(pm - (P[1:] + P[:-1]) / 2, axis=1) > .0025) & (np.linalg.norm(np.diff(P, axis=0), axis=1) > .010))[0]
        if not len(k): break
        P, N, q = np.insert(P, k + 1, pm[k], 0), np.insert(N, k + 1, nm[k], 0), np.insert(q, k + 1, a[k], 0)
    T = unit(np.gradient(P, axis=0)); S_ = unit(np.cross(T, N)); m = len(P); V = np.concatenate([P + S_ * w * .5 + N * .010, P - S_ * w * .5 + N * .010, P - S_ * w * .36 - N * p, P + S_ * w * .36 - N * p]); F = [[a * m + i, a * m + i + 1, (a + 1) % 4 * m + i + 1, (a + 1) % 4 * m + i] for a in range(4) for i in range(m - 1)] + [[0, m, 2 * m, 3 * m], [m - 1, 2 * m - 1, 3 * m - 1, 4 * m - 1]]; return objet(V, F, [RUBBER] * len(F), 'joint')
def bas(H, e, x0, x1, y, out=.05, t=.014, mat=CARBON, yb=.035, fuite=.18): # lame de bas de caisse : naît dans la caisse, bouts effilés
    n = 17 if e['d0'] else 6; x = np.linspace(x0, x1, n); z = e['sd'].at(np.stack([x, np.full(n, y + yb)], 1))[0][:, 2]; k = np.clip(np.minimum(np.abs(x - x0), np.abs(x1 - x)) / fuite, 0, 1); k = np.sin(k * PI / 2); o_ = z + out * k; i_ = z - .05; H.bar(np.stack([x, np.full(n, y), (o_ + i_) / 2], 1), o_ - i_, t * (.45 + .55 * k), mat, (0, 1, 0), .5)
def levre(e, y, w, out=.04, t=.013, mat=CARBON, yb=.03, side='ft', fuite=.22, yc=0.): # lame de bouclier, même principe ; yc : relevé aux extrémités
    n = 25 if e['d0'] else 9; z = np.linspace(-w, w, n); x = e[side].at(np.stack([np.full(n, y + yb), np.abs(z)], 1))[0][:, 0]; s = 1 if side == 'ft' else -1; k = np.sin(np.clip((w - np.abs(z)) / fuite, 0, 1) * PI / 2); a, b = x + s * out * k, x - s * .06; e['C'].bar(np.stack([(a + b) / 2, y + yc * (z / w) ** 4, z], 1), np.abs(a - b), t * (.45 + .55 * k), mat, (0, 1, 0), .5)
def appui(e): # ferme le jour entre le bas des vitres et la portière de la vue conducteur
    try: V, _ = lire3('k_' + e['id'])
    except OSError: return
    P, G, ui = e['p'], e['G'], e['ui']; w = e['fiche'].get('cab', [0, .72])[1]; x = np.linspace(max(P['cp'][0] + .02, P['gx'][0]), P['gx'][1] - .03, 18 if e['d0'] else 6); b = G.ev(ui(x), 0.)[0]; yi, zi = [], []
    for i, xx in enumerate(x):
        k = (abs(V[:, 0] - xx) < .07) & (V[:, 2] > w - .10) & (V[:, 2] < w + .03) & (V[:, 1] < b[i, 1] + .02) & (V[:, 1] > b[i, 1] - .22); yi.append(V[k, 1].max() - .004 if k.any() else np.nan); zi.append(w - .008 if k.any() else np.nan)
    yi, zi = np.array(yi), np.array(zi); ok = np.isfinite(yi)
    if not ok.any(): return
    yi, zi = np.interp(x, x[ok], yi[ok]), np.minimum(np.interp(x, x[ok], zi[ok]), b[:, 2] - .012); g = np.stack([b + [0, .006, .004], np.stack([x, np.minimum(yi, b[:, 1]), zi], 1), np.stack([x, np.minimum(yi, b[:, 1]) - .07, zi + .004], 1)], 0); H = e['H']; H.grid(g, RUBBER, np.cross(g[1, 3] - g[0, 3], g[0, 4] - g[0, 3])[1] < 0)
def ancrer(e, n0, c0=0): # rien ne flotte : une barre détachée s'épaissit jusqu'au fond de son logement, une autre pièce reçoit un support
    H, C = e['H'], e['C']; P0 = [p for p in e['po'].values()]; B = np.concatenate([p.P for p in P0]); K = np.concatenate([[i] * len(p.P) for i, p in enumerate(P0)]); corps = Mesh(); [corps.add(v, n, f - f.min(), 0) for v, n, f in ((np.asarray(H.V[i]), np.asarray(H.N[i]), np.asarray(H.F[i])) for i in range(n0)) if len(f)]; v, _, _, _, f = corps.arr(); v = np.asarray(v, float); f = np.asarray(f); m_ = v * [1, 1, -1]; sol = BVHTree.FromPolygons(np.concatenate([v, m_]).tolist(), np.concatenate([f, f + len(v)]).tolist()); L = []
    for M, k0 in ((H, n0), (C, c0)):
        cle = {}
        for i in range(k0, len(M.V)): # morceaux d'une même pièce : ils partagent des points
            if not len(M.F[i]): continue
            q = {tuple(x) for x in np.round(np.asarray(M.V[i]) / 2e-4).astype(int).tolist()}; g = [k for k in cle if cle[k][0] & q]; n = (q.union(*[cle[k][0] for k in g]), sum([cle[k][1] for k in g], []) + [i]); [cle.pop(k) for k in g]; cle[i] = n
        for _, I in cle.values():
            V_ = [np.asarray(M.V[i], float) for i in I]; o = np.cumsum([0] + [len(x) for x in V_]); F_ = np.concatenate([np.asarray(M.F[i]) - np.asarray(M.F[i]).min() + a for i, a in zip(I, o)]); L.append([M, I, np.concatenate(V_), BVHTree.FromPolygons(np.concatenate(V_).tolist(), F_.tolist()), False])
    for g in L: g[4] = bool(g[3].overlap(sol)) or any(sol.find_nearest(Vector(q))[3] < .004 for q in g[2][::max(1, len(g[2]) // 40)])
    for _ in range(4): # tenue par une pièce déjà tenue
        for g in L: g[4] = g[4] or any(h[4] and h is not g and g[3].overlap(h[3]) for h in L)
    for M, I, V_, _, ok in L:
        if ok: continue
        c = V_.mean(0); j = int(np.argmin(np.linalg.norm(B * [1, 1, 1] - np.abs(c * [0, 0, 1]) - c * [1, 1, 0], axis=1))); d = unit(P0[K[j]].d) * [1, 1, np.sign(c[2]) or 1]; mat = int(M.C[I[0]][0, 3] * 255 / 8); barre = all(len(M.V[i]) % 13 == 0 for i in I)
        if barre:
            R = [np.asarray(M.V[i], float).reshape(-1, 13, 3) for i in I]; T = np.concatenate([r.mean(1) for r in R]); r_ = [sol.ray_cast(Vector(t), Vector(d), .16) for t in T]; D_ = np.array([np.nan if h[0] is None else h[3] for h in r_])
            if np.isfinite(D_).any():
                D_ = np.where(np.isfinite(D_), np.maximum(D_, np.nanmedian(D_)), np.nanmedian(D_)); a = 0
                for i, r in zip(I, R): p = (r - r.mean(1, keepdims=True)) @ d; s_ = np.maximum(D_[a:a + len(r)] - p.max(1), 0) + .003; a += len(r); M.V[i] = (r + np.where(p > 1e-4, s_[:, None], 0)[..., None] * d).reshape(-1, 3)
                if all(len(M.V[i]) > 13 for i in I): # bouts laissés ouverts : refermés, la barre épaissie les montre
                    for i in I:
                        O = M.V[i].reshape(-1, 13, 3); ao = float(np.asarray(M.C[i])[0, 0])
                        for a_, b_ in ((0, 1), (-1, -2)): m = np.concatenate([[O[a_].mean(0)], O[a_, :-1]]); T_ = unit(O[a_].mean(0) - O[b_].mean(0)); f = [[0, j + 1, (j + 1) % 12 + 1] for j in range(12)]; M.add(m, np.repeat(T_[None], 13, 0), f if sum(np.cross(m[q[1]] - m[0], m[q[2]] - m[0]) @ T_ for q in f) > 0 else [q[::-1] for q in f], mat, ao=ao)
                continue
        if mat == PLATE: continue # posée sur son cadre
        if mat == GLOSS and all(len(M.V[i]) for i in I): # cadre de plaque, bloc : son dos descend jusqu'à la carrosserie
            r_ = [sol.ray_cast(Vector(q), Vector(d), .08) for q in V_]
            if any(h[0] is not None for h in r_):
                D_ = np.array([h[3] if h[0] is not None else 0. for h in r_]); p = (V_ - c) @ d; D_ = np.where((p > 1e-4) & (D_ > 0), D_ + .004, 0.); D_ = np.where((p > 1e-4) & (D_ == 0), D_.max(), D_); a = 0
                for i in I: k = len(M.V[i]); M.V[i] = np.asarray(M.V[i], float) + D_[a:a + k, None] * d; a += k
                continue
        c = c + d * (((V_ - c) @ d).max() + .001); h = sol.ray_cast(Vector(c), Vector(d), .30)
        if h[0] is not None: q = np.array(h[0]) + d * .004; t = np.ptp(V_, 0); up = A(0, 1, 0) if abs(d[1]) < .7 else A(1, 0, 0); M.bar([c, mix(c, q, .5), q], min(.5 * t[2], .30) if t[2] > .02 else .02, max(.3 * t[1], .008), GLOSS, up, .2) # patte de fixation
def lambeaux(id, me): # morceaux de peau oubliés par une découpe
    n = len(me.vertices); a = np.empty(len(me.edges) * 2, np.int32); me.edges.foreach_get('vertices', a); a = a.reshape(-1, 2); p = np.arange(n)
    while True:
        q = p.copy(); m = p[a].min(1); np.minimum.at(q, a[:, 0], m); np.minimum.at(q, a[:, 1], m); q = q[q]
        if (q == p).all(): break
        p = q
    u, c = np.unique(p, return_counts=True); v = coords(me)
    for k, z in zip(u, c):
        if z < n * .2 and z > 2: print('CONTROLE %s lambeau de peau détaché : %d points vers %s' % (id, z, v[p == k].mean(0).round(2)))
def sous_vitre(G, M, k): # rien de l'habitacle ne traverse le pare-brise ni le toit
    P = G.P; a, b = P.shape[:2]; i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing='ij'); q = (i * b + j).ravel(); T = BVHTree.FromPolygons(P.reshape(-1, 3).tolist(), np.concatenate([np.stack([q, q + b, q + b + 1], 1), np.stack([q, q + b + 1, q + 1], 1)]).tolist()); c = A(P[a // 2, 0, 0], P[:, 0, 1].mean(), 0); pire = 0.
    for n in range(k, len(M.V)):
        V = np.array(M.V[n], float)
        for v in V:
            w = Vector((v[0], v[1], abs(v[2]))); r = T.find_nearest(w, .30)
            if r[0] is None: continue
            u = np.array(r[1]); p = np.array(r[0]); u = u if u @ (p - c) > 0 else -u; h = (np.array(w) - p) @ u; x = (np.clip(p[0], P[:, 0, 0].min(), P[:, 0, 0].max())); base = np.interp(x, P[:, 0, 0], P[:, 0, 1])
            if h > -.014 and p[1] > base + .004: pire = max(pire, h + .014); z = p - u * .014; v[:] = z[0], z[1], z[2] * (np.sign(v[2]) or 1)
        M.V[n] = V
    return pire
def dans_caisse(e, L): # rien de l'habitacle ne traverse le flanc ni les passages de roues
    P, sd, o = e['p'], e['sd'], e['o']; zr = o.get('zroue', P['tr'] - P['tw'] * .70) - .012; pire = 0.; lieu = None; gx = P['gx']
    for M, k in L:
        for i in range(k, len(M.V)):
            q = np.array(M.V[i], float)
            if not len(q): continue
            x, y, z = q.T; f = lin(P['fl'], x); b = y < e['tp'].at(np.stack([x, np.minimum(np.abs(z), .5)], 1))[0][:, 1] - .03; m = np.where(b, sd.at(np.stack([x, np.maximum(y, f + .06)], 1))[0][:, 2] - .012, 9.); r = sum(((x - a) ** 2 + (y - P['yw']) ** 2 < (R_ + .015) ** 2) for a, R_ in zip(P['ax'], P['ra'])) > 0; dehors = np.where(b, np.abs(z) - m, 0.); r = r | ((y < P['yw'] + P['ra'][0]) & ((x < P['ax'][1] + P['ra'][1] + .28) | (x > P['ax'][0] - P['ra'][0]))); m = np.where(r, np.minimum(m, zr), m); j = int(np.argmax(dehors))
            if dehors[j] > pire: pire, lieu = dehors[j], q[j].round(2)
            q[:, 2] = np.sign(z) * np.minimum(np.abs(z), np.maximum(m, .05)); M.V[i] = q
    if pire > .020: print('CONTROLE %s habitacle : une pièce sortait du flanc de %.0f mm vers %s, rentrée' % (e['id'], pire * 1000, lieu))
def controle(e, fine, n0): # défauts invisibles de loin : contour de creux posé là où la peau fuit (zigzag), pièces logées qui ressortent à travers la carrosserie
    H, C = e['H'], e['C']; noms = {v: k for k, v in globals().items() if k in ('PAINT', 'GLOSS', 'CHROME', 'METAL', 'LAMP', 'TAIL', 'TURN', 'NEON', 'CARBON', 'PLASTIC', 'RUBBER')}
    for k, p in e['po'].items():
        c = np.abs(p.N[:, p.pr.ax]); P = p.P; u = unit(np.roll(P, -1, 0) - P); q = np.roll(p.o, -1, 0) - p.o; w = unit(q); t3, t2 = np.degrees(np.arccos(np.clip((u * np.roll(u, 1, 0)).sum(1), -1, 1))), np.degrees(np.arccos(np.clip((w * np.roll(w, 1, 0)).sum(1), -1, 1))); L = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1); z = (t3 - t2 > 35) & (np.minimum(L, np.roll(L, 1)) > .004)
        if c.min() < .22 or z.any(): i = int(np.argmin(c)) if c.min() < .22 else int(np.argmax(z)); print('CONTROLE %s creux %s : peau trop fuyante (%.2f), %d angle(s) en trop, vers %s' % (e['id'], k, c.min(), z.sum(), P[i].round(2)))
    if e['GL'].V: # un creux ne doit pas passer sous une vitre
        o_, v_, f_ = 0, [], []
        for a, b in zip(e['GL'].V, e['GL'].F): v_.append(np.asarray(a, float).reshape(-1, 3)); f_.append(np.asarray(b, int).reshape(-1, 3) + o_); o_ += len(v_[-1])
        T_ = BVHTree.FromPolygons(np.concatenate(v_).tolist(), np.concatenate(f_).tolist())
        for k, p in e['po'].items():
            n = sum(T_.ray_cast(Vector(q) - Vector(p.d) * .002, -Vector(p.d), .5)[0] is not None for q in p.P) if p.pr.ax == 1 else 0
            if n: print('CONTROLE %s creux %s : %d points sur %d sous une vitre' % (e['id'], k, n, len(p.P)))
    B = np.concatenate([p.P for p in e['po'].values()]); K = np.concatenate([[k] * len(p.P) for k, p in e['po'].items()])
    for V_, C_ in zip(H.V[n0:], H.C[n0:]):
        V_ = np.asarray(V_, float); m = int(C_[0, 3] * 255 / 8)
        if not len(V_) or m not in noms: continue # plus bas : échappements et dérives de diffuseur dépassent un peu, c'est voulu
        h = np.array([(lambda r: (Vector(v) - r[0]).dot(r[1]) if r[0] is not None else 0.)(fine.b.find_nearest(Vector(v))) for v in V_]); i = int(np.argmax(h)); d = np.linalg.norm(B - V_[i], axis=1); j = int(np.argmin(d))
        if (.030 if K[j] == 'dif' or m in (METAL, HOT) else .004) < h[i] and d[j] < .05 and h.min() < -.008 and (V_[i] - B[j]) @ e['po'][K[j]].d < -.002: print('CONTROLE %s creux %s : %s dépasse de %.0f mm vers %s' % (e['id'], K[j], noms[m], h[i] * 1000, V_[i].round(2)))
def voiture(id, o, niv=0):
    t0 = time.time(); d0 = niv == 0; DET[0] = [1., .25][niv]; P = dict(R[id]['p'], **o.get('p', {})); bpy.ops.wm.read_factory_settings(use_empty=True); cg = monter(lambda: cage3(P, o), o.get('tours', 1)); fine = Fine(lisse(cg, 4)); me = lisse(cg, [2, 1][niv]); ob = bpy.data.objects.new('peau', me); bpy.context.scene.collection.objects.link(ob); H, C, GL = Mesh(), Mesh(), Mesh()
    v = coords(me); f, m = tris(me); nn = fine.nor(v); col = np.zeros((len(v), 4)); X4 = (v, nn, None, col, f); g = v[f].mean(1)[:, 2] > -.05; e = dict(id=id, H=H, C=C, GL=GL, p=P, o=o, d0=d0, niv=niv, fiche=json.load(open(J, encoding='utf8'))[id], sd=Proj((v, nn, None, col, f[g]), 2, 1), ft=Proj(X4, 0, 1), bk=Proj(X4, 0, -1), tp=Proj(X4, 1, 1)); sd, tp = e['sd'], e['tp']; demi(ob)
    po = o['poches'](e); e['po'] = po; outils = [p.outil for p in po.values()]; pans = o.get('pans', 0); yw = P['yw']; gx = P['gx']
    for xw, Ra in zip(P['ax'], P['ra']): c = rond(xw, yw, Ra, 0, 2 * PI, 53 if d0 else 29, pans)[:-1]; outils.append(prisme(np.c_[c, np.full(len(c), 1.4)], np.c_[c, np.full(len(c), o.get('zroue', P['tr'] - P['tw'] * .70))], RUBBER, RUBBER))
    G, ui, a0, a1, nv, GX = serre3(P, tp); e.update(G=G, ui=ui, a0=a0, a1=a1, nv=nv, GX=GX); x0, x1 = o.get('cab', (max(gx[0] + .25, P['cp'][0] - .12), gx[1] - .07)); wx = lambda x: np.interp(x, GX, G.P[:, 0, 2]); s = [x0, x0 + .15, *np.linspace(x0 + .35, x1 - .28, 3), x1 - .12, x1]; la, lb = P['ax'][0] - P['ra'][0] - .04, P['ax'][1] + P['ra'][1] + .04; s = sorted({*s, *[q for q in (la - .01, la, lb, lb + .01) if x0 < q < x1]}); z = [min(wx(x) - .085, o.get('zroue', P['tr'] - P['tw'] * .70) - .06 if x >= la or x <= lb else 9) for x in s]; cab = A([(x0, -.1), *zip(s, z), (x1, -.1)]); n = len(cab); outils.append(prisme(np.c_[cab[:, 0], np.full(n, 1.6), cab[:, 1]], np.c_[cab[:, 0], np.full(n, o.get('sol', .20)), cab[:, 1]], CLOTH, CLOTH))
    i1 = len(GX) - 1.001; b = np.concatenate([G.ev(ui(np.linspace(x0, gx[1] - .05, 12)), 0.)[0], G.ev(i1, np.linspace(1, nv - 1.001, 12))[0]])[:, [0, 2]]; b = b - np.stack([np.interp(b[:, 0], [gx[1] - .16, gx[1] - .03], [0, .016]), np.full(len(b), .014)], 1); b = arrondi(b, .05); b = np.concatenate([[[x0, -.1]], b, [[b[-1, 0], -.1]]]); e['trou'] = b; y = tp.at(b)[0][:, 1]; outils.insert(-1, prisme(np.c_[b[:, 0], np.full(len(b), 1.6), b[:, 1]], np.c_[b[:, 0], y - .040, b[:, 1]], CLOTH, CLOTH)); outils += [rainure(e[k], L) for k in ('sd', 'tp', 'ft', 'bk') for L in o.get('joints', {}).get(k, ())] if d0 else []; coupe(ob, outils); lambeaux(id, ob.data) if d0 else None; creux_ok(id, ob, po, fine); gros = Fine.__new__(Fine); gros.V, gros.F, gros.N, gros.b = v, f, nn, BVHTree.FromPolygons(v.tolist(), f.tolist()); verser(ob, H, gros); np_ = sum(len(q) for q in H.F)
    for k, p in po.items(): r, mt = o.get('levres', {}).get(k, (.0060, PAINT)); (p.bord(H, r, mt, p.s0) if r else None)
    for xw, Ra in zip(P['ax'], P['ra']):
        ar_ = rond(xw, yw, Ra + .001, -.75, PI + .75, 44 if d0 else 20, pans); ar_ = ar_[ar_[:, 1] > lin(P['fl'], ar_[:, 0]) + .030]; Q, N = sd.at(ar_); H.tube(Q - [0, 0, .002] - N * .006 * (1 - bouts(Q)[:, None]), o.get('rarche', .009) * bouts(Q), 8 if d0 else 5, o.get('march', PAINT)); ar_ = rond(xw, yw, Ra - .010, -.35, PI + .35, 26 if d0 else 12, pans); ar_ = ar_[ar_[:, 1] > lin(P['fl'], ar_[:, 0]) + .035]; Q, _ = sd.at(ar_); H.tube(Q - [0, 0, .012], .010, 5, RUBBER, ao=.3)
    vitrage(e); appui(e); n0 = len(H.V); c0 = len(C.V); o['details'](e); ancrer(e, n0, c0); controle(e, fine, n0) if d0 else None
    if 'mir' in P: retro(H, P['mir'], *o.get('mir', (PAINT, CARBON)))
    for hx, hy in P.get('handles', ()) if d0 else (): q, n_ = sd.at(A(hx, hy)); H.rbox(q + n_ * .001, (.150, .018, .006), .003, RUBBER, ao=.3); H.rbox(q + n_ * .004 + [0, .010, 0], (.150, .006, .008), .003, P.get('hmat', PAINT))
    for i, (xw, a_) in enumerate(zip(P['ax'], (PI - .55, -.30, -.30))): b_ = Mesh(); rd = o.get('disque', .222); b_.lathe([(-.035, rd * .68), (-.035, rd * 1.045), (.040, rd * 1.045), (.048, rd * .97), (.048, rd * .72), (.040, rd * .68)], (0, 0, 0), (0, 0, 1), 60 if d0 else 24, CALIPER, sharp=(1, 2, 3, 4), a0=a_, a1=a_ + .85); H.join(b_, False, None, (xw, yw, P['tr']))
    X, _, _, _, _, c = body(P, .5); c['yd'] = c['yd'] - o.get('planche', 0.); n1 = len(H.V), len(C.V); interior(dict(H=H, C=C, p=P, X=X, c=c)); [M.V.__setitem__(i, np.c_[q[:, 0], np.maximum(q[:, 1], lin(P['fl'], q[:, 0]) + .025), q[:, 2]]) for M, k in ((H, n1[0]), (C, n1[1])) for i in range(k, len(M.V)) for q in [np.asarray(M.V[i], float)] if len(q)]; dans_caisse(e, ((H, n1[0]), (C, n1[1]))); pire = max(sous_vitre(G, H, n1[0]), sous_vitre(G, C, n1[1])) # rien de l'habitacle ne ressort sous le plancher
    if pire > .06: print('CONTROLE %s habitacle : une pièce traversait la vitre de %.0f mm, ramenée dessous' % (id, pire * 1000))
    if d0 and o.get('balais', 1): balais(e)
    trous(id, po, H, C) if d0 else None
    xc = P['gx'][1] + .15
    for V_, C_ in zip(H.V, H.C): # fond des phares : caché en vue conducteur, où le capot est ouvert
        if len(V_) and np.asarray(V_)[:, 0].min() > xc and int(C_[0, 3] * 255 / 8) in (LAMP, NEON, CHROME): C_[:, 2] = 1.
    ombrer([(H, False), (H, True), (C, False)], 36 if d0 else 20); [c_.__setitem__((slice(None), 0), c_[:, 0] * .55) for c_ in H.C if int(c_[0, 3] * 255 / 8) == RUBBER]; O = Mesh().join(H).join(H, True).join(C); D = {'car': O}; g2 = Mesh().join(GL).join(GL, True)
    if g2.V: D['verre'] = g2
    nom = 'v_' + id + ('_1' if niv else ''); n = save(nom, feux_lisses(D)); v, _, _, c, f = O.arr(); print('%s %d triangles (peau %d) boîte %s %s %.0f s' % (nom, n, 2 * np_, v.min(0).round(3), v.max(0).round(3), time.time() - t0)); DET[0] = 1.; return n
def poche(pr, a, b, prof, d=None, mur=RUBBER, fond=GRILLE, serre=.08, n=12, rond=.16, doux=False): # doux : contours en courbe continue ; si le creux est à cheval sur le milieu, sa lèvre ne se pose que du côté droit
    a, b = (spline(a, 40), spline(b, 40)) if doux else (a, b); p = Poche(pr, a, b, prof, d, mur, fond, serre, n, rond); p.s0 = min(q[1] for q in [*a, *b]) < 0 and pr.ax != 2; return p
def boitier(M, p, prof=None, mat=PLASTIC): # coque mince : boîte rapportée derrière un creux qui traverse les deux parois
    P = p.P[::2]; m = P.mean(0); q = np.max(p.prof) + .003 if prof is None else prof; E = P + unit(P - m) * .004; T = E + p.d * q; G = np.stack([np.concatenate([L, L[:1]]) for L in (E + p.d * .004, T, np.repeat(T.mean(0)[None], len(T), 0))]); M.grid(G, mat, False); M.grid(G, mat, True)
def trous(id, po, *Ms): # par un creux, on ne doit jamais voir le jour : un rayon par case doit toucher un fond tourné vers nous
    V, F, o = [], [], 0
    for M in Ms:
        v, f = np.concatenate([np.asarray(x, float).reshape(-1, 3) for x in M.V]), np.concatenate([np.asarray(x, int).reshape(-1, 3) for x in M.F])
        for g in ((1, 1, 1), (1, 1, -1)): V.append(v * g); F.append(f + o if g[2] > 0 else f[:, ::-1] + o); o += len(v)
    V, F = np.concatenate(V), np.concatenate(F); T = BVHTree.FromPolygons(V.tolist(), F.tolist())
    for k, p in po.items():
        u, w = np.meshgrid(np.linspace(.08, .92, 9), np.linspace(.12, .88, 6)); X = p.pt(u.ravel(), w.ravel(), -.004); q = np.max(p.prof) + .03; n = 0
        for x in X:
            c, r = Vector(x), q
            for _ in range(6): # traverse les faces vues de dos, invisibles dans le jeu
                h = T.ray_cast(c, Vector(p.d), r)
                if h[0] is None: n += 1; break
                a, b, d = V[F[h[2]]]
                if np.cross(b - a, d - a) @ p.d < 0: break
                r -= h[3] + 1e-4; c = h[0] + Vector(p.d) * 1e-4
        if n: print('CONTROLE %s creux %s : %d cases sur %d sans fond' % (id, k, n, len(X)))
# ---------- 4. jantes
def jante(nom, rayons, r=.355, w=.32, rim=.284, k=64, bord=GLOSS, filet=CHROME, moyeu=GLOSS, ecrou=6, face=.93, voile=.62, flanc=None, relief=0.): # pneu, rebord, tonneau et disque communs ; rayons(M, f, rim) dessine le reste. Écrit aussi la version légère _1
    for nv_ in (1, 0):
        DET[0] = 1.; M = Mesh(); h = w / 2; r_, r = r, r - relief; t = r - rim; d0 = not nv_; K = k if d0 else 26; L0 = M.lathe
        def tour(p, mat, sharp=(), kk=None, **q): L0(p, (0, 0, 0), (0, 0, 1), kk or K, mat, sharp=[i for i in sharp if i < len(p) - 1], **q)
        pn = [(-h * .80, rim + .004), (-h * .97, rim + t * .45), (-h * .93, r - .018), (-h * .78, r - .003), (0, r), (h * .74, r - .002), (h * .86, r - .007), (h * .945, r - .020), (h * .985, rim + t * .52), (h * .975, rim + .026), (h * .985, rim + .019), (h * .965, rim + .011), (h * .90, rim + .003)]; tour([pn[i] for i in flanc] if flanc and d0 else pn if d0 else [pn[i] for i in (0, 1, 3, 5, 7, 8, 12)], TYRE) # flanc bombé, épaule ronde, bourrelet
        lv = [(h * .90, rim + .006), (h * .972, rim + .002), (h * .985, rim - .003), (h * .975, rim - .010), (h * .90, rim - .015)]; tour(lv if d0 else lv[::2], bord); tour([(h * .90, rim - .015), (h * .55, rim - .021), (-h * .15, rim - .030), (-h * .80, rim - .024)] if d0 else [(h * .90, rim - .015), (-h * .7, rim - .028)], METAL, ao=.5)
        if filet is not None and d0: tour([(h * .986, rim - .0015), (h * .9875, rim - .0045), (h * .981, rim - .0085)], filet)
        if relief: crampons(M, r, r_, h, d0)
        M.fin = 1 if d0 else 0; f = h * face; rayons(M, f, rim); z0 = f * .40
        if moyeu is not None:
            tour([(z0 - .04, .062), (z0 + .006, .060), (z0 + .016, .053), (z0 + .018, .034)] if d0 else [(z0 - .02, .060), (z0 + .016, .050), (z0 + .018, .0005)], moyeu, kk=30 if d0 else 10)
            if ecrou == 6 and d0: L0([(z0 + .016, .0325), (z0 + .036, .0315), (z0 + .041, .027), (z0 + .041, .018), (z0 + .030, .016), (z0 + .030, .0005)], (0, 0, 0), (0, 0, 1), 6, ACCENT, sharp=(1, 2, 3, 4))
            elif d0:
                tour([(z0 + .016, .030), (z0 + .030, .028), (z0 + .034, .022), (z0 + .035, .0005)], CHROME, kk=24)
                for i in range(5): a = i * 2 * PI / 5 + .3; L0([(z0 + .012, .0065), (z0 + .024, .0060), (z0 + .026, .0040), (z0 + .026, .0004)], (np.cos(a) * .046, np.sin(a) * .046, 0), (0, 0, 1), 6, CHROME, sharp=(1,))
        r = r_; d = rim * .80; zd = -h * .05; tour([(zd - .014, d), (zd + .014, d), (zd + .014, d * .56)], DISC, (1,), ao=.8); tour([(zd + .014, d * .565), (zd + .034, d * .53), (zd + .036, d * .24), (zd + .036, .001)] if d0 else [(zd + .014, d * .56), (zd + .03, .001)], PLASTIC, (1,), kk=36 if d0 else 12, ao=.6); tour([(-h * .45, rim - .026), (-h * .45, .001)], RUBBER, kk=28 if d0 else 12, ao=.2); tour([(-h * .72, .001), (-h * .72, rim - .02)], RUBBER, kk=20 if d0 else 10, ao=.2); n = save(nom + ('' if d0 else '_1'), M); print(nom + ('' if d0 else '_1'), n, 'triangles')
    return n
def crampons(M, r, R, h, fin): # pneu tout-terrain : pavés décalés au centre, gros crampons d'épaule qui descendent sur le flanc
    n = 24 if fin else 12; e = R - r + .012
    for i in range(n):
        a = i * 2 * PI / n; p = 2 * PI * R / n
        for k, (z, w, l, da, inc) in enumerate(((-h * .70, h * .46, p * .60, 0., .10), (h * .70, h * .46, p * .60, .5, -.10), (-h * .20, h * .34, p * .66, .5, .35), (h * .20, h * .34, p * .66, 0., -.35)) if fin else ((-h * .62, h * .60, p * .55, 0., 0.), (h * .62, h * .60, p * .55, .5, 0.))):
            b = a + da * 2 * PI / n; Q = rot((0, 0, 1), b) @ rot((1, 0, 0), inc); M.box(((R - e / 2) * np.cos(b), (R - e / 2) * np.sin(b), z), (e, l, w), TYRE, Q)
def branche(M, f, rim, a0, w, t, mat=GLOSS, creux=.36, tw=0., n=8, e=1.9, filet=None, bow=0., r0=.040, bout=.010): # un rayon galbé, soudé au moyeu et au rebord ; tw : torsion
    n = n if M.fin else 3; s = np.linspace(0, 1, n); rr = r0 + (rim - bout - r0) * s; z = f * (creux + (1. - creux) * s ** e) + bow * np.sin(PI * s); a = a0 + tw * s ** 1.4; P = np.stack([rr * np.cos(a), rr * np.sin(a), z], 1); w = np.interp(s, np.linspace(0, 1, np.size(w)), np.ravel(w)); t = np.interp(s, np.linspace(0, 1, np.size(t)), np.ravel(t)); P[:, 2] -= t * .5; T = unit(np.gradient(P, axis=0)); up = unit(np.cross(np.cross(T, [0, 0, 1.]), T)); M.bar(P, w, t, mat, up, .55, False)
    if filet is not None and M.fin: Q = P + up * (t[:, None] * .5 + .0006); M.bar(Q[1:-1], w[1:-1] * .34, .0022, filet, up[1:-1], .3, False)
def poser(id, noms): # la fiche ne change que le nom du modèle de roue (avant, arrière) ; verrou : plusieurs voitures peuvent être construites en même temps
    v = J + '.verrou'
    for _ in range(600):
        try: os.close(os.open(v, os.O_CREAT | os.O_EXCL)); break
        except OSError: time.sleep(.05)
    else: raise SystemExit('fiche verrouillée : ' + v)
    try:
        D_ = json.load(open(J, encoding='utf8'))
        for w in D_[id]['roues']: w['m'] = noms[0] if w.get('dir', 1) else noms[-1]
        json.dump(D_, open(J + '.tmp', 'w', encoding='utf8'), ensure_ascii=False, indent=0); os.replace(J + '.tmp', J)
    finally: os.remove(v)
