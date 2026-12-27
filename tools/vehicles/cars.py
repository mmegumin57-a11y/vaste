# Voitures paramétriques : carrosserie lissée, serre vitrée, détails projetés. x avant, y haut, z droite.
from vlib import *
import json
def body(p, q):
    xf, xr = p['xf'], p['xr']; Rf, ef = p.get('rf', (.55, 2.7)); Rr, er = p.get('rr', (.42, 3.0)); a = np.linspace(0, PI / 2, int(17 * q)); X = np.unique(np.round(np.concatenate([xr + Rr - Rr * np.sin(a) ** (2 / er), np.linspace(xr + Rr, xf - Rf, int(120 * q)), xf - Rf + Rf * np.sin(a) ** (2 / ef)]), 5))
    pl = np.where(X > xf - Rf, np.clip(1 - np.clip((X - xf + Rf) / Rf, 0, 1) ** ef, 0, 1) ** (1 / ef), np.where(X < xr + Rr, np.clip(1 - np.clip((xr + Rr - X) / Rr, 0, 1) ** er, 0, 1) ** (1 / er), 1.)); vf, vr = p.get('vf', .16), p.get('vr', .14); g = np.where(X > xf - vf, np.clip(1 - np.clip((X - xf + vf) / vf, 0, 1) ** 2.4, 0, 1) ** (1 / 2.4), np.where(X < xr + vr, np.clip(1 - np.clip((xr + vr - X) / vr, 0, 1) ** 2.4, 0, 1) ** (1 / 2.4), 1.)); g = .30 + .70 * g
    c = {k: curve(p[k], X) for k in ('fl', 'ys', 'ws', 'ym', 'wm', 'yb', 'wb', 'yd', 'wd', 'yt')}; yn = curve(p.get('yn', .46), X); Y = lambda k: yn + (c[k] - yn) * g; W = lambda k: c[k] * np.maximum(pl, .002); z0 = np.zeros_like(X)
    K = np.stack([np.stack(t, 1) for t in ((Y('fl'), z0), (Y('fl'), W('ws') - .06 * pl), (Y('ys'), W('ws')), (Y('ym'), W('wm')), (Y('yb'), W('wb')), (Y('yd'), W('wd')), (Y('yt'), z0))], 1); S, mk = rsec(K, np.array(p.get('rc', (.05, .05, .30, .035, .10))), 5, (3, 3, 5, 7, 4, 9), p.get('crown', (0, 0, -.03, .012, 0, 'auto'))); P = np.stack([np.repeat(X[:, None], S.shape[1], 1), S[..., 0], S[..., 1]], -1); keep = np.ones((P.shape[0] - 1, P.shape[1] - 1), bool)
    for xw, Ra, fl in zip(p['ax'], p['ra'], p.get('flare', (.02, .03, .03))):
        yw = p['yw']; d = np.hypot(P[..., 0] - xw, P[..., 1] - yw); side = np.clip((P[..., 2] / np.maximum(c['wm'][:, None], .1) - .55) / .3, 0, 1); P[..., 2] += fl * np.exp(-np.clip(d - Ra, 0, None) ** 2 / (2 * p.get('fs', .11) ** 2)) * side * (P[..., 1] > yw - .25); zin = p['tr'] - p['tw'] * .62; m = (d < Ra) & (P[..., 2] > zin); f = m[:-1, :-1].astype(int) + m[1:, :-1] + m[1:, 1:] + m[:-1, 1:]; keep &= f < 4; k = np.where(m, Ra / np.maximum(d, 1e-3), 1.); edge = np.zeros_like(m); q4 = (f > 0) & (f < 4)
        for i, j in ((0, 0), (1, 0), (1, 1), (0, 1)): edge[i:i + q4.shape[0], j:j + q4.shape[1]] |= q4
        s = m & edge & (P[..., 1] > -.5); P[..., 0] = np.where(s, xw + (P[..., 0] - xw) * k, P[..., 0]); P[..., 1] = np.where(s, yw + (P[..., 1] - yw) * k, P[..., 1])
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); bad = ~np.isfinite(N).all(-1) | (np.linalg.norm(N, axis=-1) < .5); N[bad] = [0, 1, 0]; return X, P, N, keep, mk, c
def car(name, p, q=1., wheels=None):
    H, C, GL = Mesh(), Mesh(), Mesh(); X, P, N, keep, mk, c = body(p, q); sgn = np.sign((N[len(X) // 2, mk[3][0] + 1] * [0, 0, 1]).sum()) or 1; N = N * sgn; N[:, 0, 2] = N[:, -1, 2] = 0; N = unit(N); fl = sgn < 0
    lo, cl = mk[2][0], mk[p.get('clad', 2)][0]; ao = np.clip(.55 + .45 * (P[..., 1] - .18) / .4, .45, 1); sl = lambda a, b, mat: H.grid(P[:, a:b + 1], mat, fl, N=N[:, a:b + 1], keep=keep[:, a:b], ao=ao[:, a:b + 1]); sl(0, max(lo - 2, 1), RUBBER)
    if cl > lo: sl(max(lo - 2, 1), cl, PLASTIC)
    sl(max(lo - 2, 1) if cl <= lo else cl, P.shape[1] - 1, PAINT); FULL = Mesh().join(H).join(H, True); sd, ft, bk, tp = Proj(H, 2, 1), Proj(FULL, 0, 1), Proj(FULL, 0, -1), Proj(FULL, 1, 1)
    # passages de roue
    for i, (xw, Ra) in enumerate(zip(p['ax'], p['ra'])):
        th = np.linspace(-.42, PI + .42, 40); cs = np.stack([xw + Ra * np.cos(th), p['yw'] + Ra * np.sin(th)], 1); E = sd.at(xw + 0 * cs + (cs - [xw, p['yw']]) * 1.012 - [xw, 0] + [xw, 0] if False else np.stack([xw + Ra * 1.012 * np.cos(th), p['yw'] + Ra * 1.012 * np.sin(th)], 1))[0]; zi = p['tr'] - p['tw'] * .85; low = cs[:, 1] < p['fl'][0][1] + .02 if not np.isscalar(p['fl']) else cs[:, 1] < p['fl'] + .02; g = np.stack([np.stack([cs[:, 0], cs[:, 1], mix(E[:, 2] - .002, zi, t)], 1) for t in np.linspace(0, 1, 4)], 1); H.grid(g, RUBBER, False, ao=.35); H.grid(g, RUBBER, True, ao=.35); r = np.linspace(.02, Ra, 3); H.grid(np.stack([np.stack([xw + k * np.cos(th), p['yw'] + k * np.sin(th), np.full_like(th, zi)], 1) for k in r], 1), RUBBER, True, N=np.broadcast_to([0, 0, 1.], (40, 3, 3)), ao=.3); H.grid(np.stack([np.stack([xw + k * np.cos(th), p['yw'] + k * np.sin(th), np.full_like(th, zi)], 1) for k in r], 1), RUBBER, False, N=np.broadcast_to([0, 0, 1.], (40, 3, 3)), ao=.3)
        if p.get('arch'): w = p['arch']; t2 = np.linspace(-.30, PI + .30, 34); sd.strip(H, np.stack([xw + (Ra - .004) * np.cos(t2), p['yw'] + (Ra - .004) * np.sin(t2)], 1), np.stack([xw + (Ra + w) * np.cos(t2), p['yw'] + (Ra + w) * np.sin(t2)], 1), PLASTIC, .016, 5, 40); H.tube(sd.at(np.stack([xw + (Ra + w) * np.cos(t2), p['yw'] + (Ra + w) * np.sin(t2)], 1))[0] + [0, 0, .008], .010, 6, PLASTIC)
        else: H.tube((E + [0, 0, .002])[4:-4], .008, 6, PAINT)
    # serre : vitres et toit
    gx = p['gx']; u = np.linspace(0, 1, int(64 * q)); GX = gx[0] + (gx[1] - gx[0]) * u; yr, wr, wg = curve(p['yr'], GX, .05), curve(p['wr'], GX, .08), curve(p['wg'], GX, .08); yb = np.interp(GX, X, c['yd']) - p.get('sink', .035); ye = np.maximum(yr - curve(p.get('dr', .055), GX, .08), yb + .002); yr = np.maximum(yr, ye + .001); S, gm = rsec(np.stack([np.stack([yb, wg], 1), np.stack([ye, wr], 1), np.stack([yr, 0 * yr], 1)], 1), p.get('rg', .09), 7, (9, 12), (.018, 'auto')); Z = S[..., 1] / np.maximum(wr[:, None], .1); fr = np.clip((GX - p['wt']) / (gx[1] - p['wt']), 0, 1) * p.get('cf', .20) + np.clip((GX - p['wt'] + .3) / .3, 0, 1) * .05; ba = np.clip((p['rt'] - GX) / (p['rt'] - gx[0]), 0, 1) * p.get('cb', .10); k = 1 - np.clip(Z, 0, 1) ** 2; GP = np.stack([GX[:, None] + fr[:, None] * k - ba[:, None] * k, S[..., 0], S[..., 1]], -1); GN = unit(np.cross(np.gradient(GP, axis=0), np.gradient(GP, axis=1))); s2 = np.sign(GN[len(u) // 2, 3, 2]) or 1; GN = GN * s2; GN[:, -1, 2] = 0; GN = unit(GN); G = Surf(GP, GN); nv = GP.shape[1]; a0, a1 = gm[0][1], gm[1][0]; ui = lambda x: np.interp(x, GX, np.arange(len(GX))); roof = p.get('roofmat', PAINT)
    (GL if p.get('clear', 1) else H).grid(GP, GLASS, s2 < 0, N=GN)
    if not p.get('open'):
        G.sub(H, ui(p['rt']), ui(p['wt']), a0 + 1.5, nv - 1, roof, .007, int(26 * q), int(14 * q)); G.sub(H, ui(p['wt']) - .5, ui(gx[1]), a0 + p.get('pa', 1.6), a1 + .5, p.get('apil', PAINT), .009, int(16 * q), 6); G.sub(H, ui(p['wt']) - .5, ui(gx[1]), a0 + p.get('pa', 1.6) - .8, a0 + p.get('pa', 1.6), GLOSS, .007, int(16 * q), 3); cb, ct = p['cp']; G.sub(H, ui(gx[0]), ui(np.linspace(cb, ct, 9)), 0, a0 - .2, p.get('cpil', PAINT), .009, int(16 * q), 9); G.sub(H, ui(gx[0]), ui(p['rt']) + 1.2, a0 - .3, a1 + p.get('pc', 1.4), p.get('cpil', PAINT), .009, int(18 * q), 7); G.sub(H, ui(np.linspace(cb, ct, 9)) - .1, ui(np.linspace(cb, ct, 9)) + .5, 0, a0 - 1.0, GLOSS, .010, 3, 9); G.sub(H, ui(ct) - .5, ui(p['wt']) + .6, a0 - .5, a0 + 2.2, roof, .010, int(26 * q), 6); G.sub(H, ui(ct) - .2, ui(p['wt']) + .4, a0 - .95, a0 - .4, p.get('trim', GLOSS), .010, int(26 * q), 3)
        for b in p.get('bp', ()): G.sub(H, ui(b - .035), ui(b + .035), 0, a0 - .8, GLOSS, .006, 3, 10)
        G.sub(H, ui(cb) - .2, ui(gx[1]) - 2, 0, .55, p.get('trim', GLOSS), .010, int(26 * q), 3); G.sub(H, ui(p['wt']) - .6, ui(p['wt']) + .8, a1, nv - 1, GLOSS, .006, 3, 12); G.sub(H, ui(p['rt']) - .8, ui(p['rt']) + .5, a1, nv - 1, GLOSS, .006, 3, 12)
    env = dict(H=H, C=C, GL=GL, sd=sd, ft=ft, bk=bk, tp=tp, G=G, ui=ui, p=p, X=X, c=c, a0=a0, a1=a1, nv=nv, q=q, FULL=FULL); dk = PLASTIC
    # portes, poignées, rétroviseurs
    for L in p.get('doors', ()): sd.line(H, L, .008, RUBBER, .0012, ao=.4)
    for hx, hy in p.get('handles', ()): e, n = sd.at(A(hx, hy)); H.rbox(e + n * .012, (.17, .028, .022), .010, p.get('hmat', PAINT), rot((1, 0, 0), -.12)); H.rbox(e + n * .003, (.13, .040, .008), .004, RUBBER, ao=.4)
    if 'mir' in p: m = A(p['mir']); H.bar([m + [.02, -.035, -.15], m + [.01, -.02, -.05]], .055, .022, dk, (0, 1, 0)); H.rbox(m, (.135, .125, .205), .052, p.get('mmat', PAINT), rot((0, 1, 0), .10), True, tp=(.82, .90)); H.rbox(m + [-.052, 0, .004], (.050, .104, .182), .024, GLOSS, rot((0, 1, 0), .10)); H.rbox(m + [-.074, 0, .006], (.012, .090, .166), .006, CHROME, rot((0, 1, 0), .10)); [c_.__setitem__((slice(None), 2), 1.) for c_ in H.C[-12 if DET[0] >= .5 else -12:]]
    for L in p.get('hood', ()): tp.line(H, L, .007, RUBBER, .0012, ao=.4)
    for f in p.get('extra', ()): f(env)
    if not p.get('open') and p.get('clear', 1):
        interior(env); i0, i1 = np.searchsorted(X, [gx[0] + .10, gx[1] - .10]); a, b = mk[3][0], mk[4][1]; Pi = P[i0:i1:2, a:b + 1:2] - N[i0:i1:2, a:b + 1:2] * .035; Pi[..., 2] = np.maximum(Pi[..., 2], .3); H.grid(Pi, PLASTIC, not fl, N=-N[i0:i1:2, a:b + 1:2], ao=.7); n0 = len(H.C); U = Mesh(); uu = lambda A0, B0, v0, v1, n1=14, n2=6, T=None, mt=CLOTH: (lambda r: (T or H).grid(r[0] - r[1] * .012, mt, (np.cross(r[0][n1 // 2 + 1, n2 // 2] - r[0][n1 // 2, n2 // 2], r[0][n1 // 2, n2 // 2 + 1] - r[0][n1 // 2, n2 // 2]) @ r[1][n1 // 2, n2 // 2]) > 0, N=-r[1], ao=.55 if T is None else .9))(G.ev(np.interp(np.linspace(0, 1, n2), np.linspace(0, 1, np.size(A0)), np.ravel(A0))[None] * (1 - np.linspace(0, 1, n1))[:, None] + np.interp(np.linspace(0, 1, n2), np.linspace(0, 1, np.size(B0)), np.ravel(B0))[None] * np.linspace(0, 1, n1)[:, None], np.linspace(v0, v1, n2)[None])); one = np.ones(6)
        uu(ui(p['rt']) * one, ui(p['wt']) * one, a0 + 1.5, nv - 1); uu(ui(p['wt']) * one - .5, ui(gx[1]) * one, a0 + p.get('pa', 1.6), a1 + .5); uu(ui(gx[0]) * one, ui(np.linspace(p['cp'][0], p['cp'][1], 6)), 0, a0); uu(ui(gx[0]) * one, ui(p['rt']) * one + 1.2, a0 - .3, a1 + 1.4)
        for bb in p.get('bp', ()): uu(ui(bb - .045) * one, ui(bb + .045) * one, 0, a0 - .8, 3)
        for c_ in H.C[n0:]: c_[:, 2] = 1.
        if q >= .99: # garnitures vues du conducteur : pavillon, montants fins, custodes
            uu(ui(p['rt']) * one, ui(p['wt']) * one, a0 + 1.0, nv - 1, 30, 16, U); uu(ui(gx[0]) * one, ui(np.linspace(p['cp'][0], p['cp'][1], 6)), 0, a0, 14, 8, U); uu(ui(gx[0]) * one, ui(p['rt']) * one + 1.2, a0 - .3, a1 + 1.4, 14, 8, U); vm = (a0 + p.get('pa', 1.6) + a1 + .5) / 2; uw = ui(p['wt']); t_ = np.concatenate([np.linspace(uw - 7, uw, 12)[:-1], np.linspace(uw, ui(gx[1]) + .3, 22)]); Q_, N_ = G.ev(t_, np.interp(t_, [uw - 7, uw + .5, uw + 5, ui(gx[1])], [a0 + .7, a0 + 1.0, vm, vm])); U.bar(Q_ - N_ * .018, np.interp(t_, [uw - 7, uw, ui(gx[1])], [.050, .056, .044]), .026, CLOTH, N_, .8)
            for bb in p.get('bp', ()): Q_, N_ = G.ev(np.full(10, ui(bb)), np.linspace(0, a0 - .6, 10)); U.bar(Q_ - N_ * .025, .075, .035, CLOTH, N_, .6)
            Q_, N_ = G.ev(np.linspace(ui(p['cp'][1]), ui(p['wt']), 26), np.full(26, a0 + .6)); U.bar(Q_ - N_ * .016, .050, .028, CLOTH, N_, .8); Q_, N_ = G.ev(np.full(24, ui(p['wt']) - .4), np.linspace(a0 + 1.2, nv - 1.001, 24)); U.bar(Q_ - N_ * .014, .060, .024, CLOTH, N_, .8); save('u_' + name[2:], Mesh().join(U).join(U, True))
    O = Mesh().join(H).join(H, True).join(C); g2 = Mesh().join(GL).join(GL, True); D = {'car': O}
    if g2.V: D['verre'] = g2
    return save(name, D)
def interior(e):
    C0, H, p = e['C'], e['H'], e['p']; C = Mesh(); C0.box((p.get('seat', (-.10, .42))[0] - .1, .24, 0), (2.3, .03, 1.45), RUBBER, ao=.4) # C : planche simple, masquée quand l'habitacle détaillé est affiché
    xs, ys = p.get('seat', (-.10, .42)); w = p.get('sw', .36); fy = p['ys'] if np.isscalar(p['ys']) else .25; xd = p['gx'][1] - .32; yd = np.interp(p['gx'][1] - .1, e['X'], e['c']['yd']) - .02; C.rbox((xd - .05, yd - .13, 0), (.42, .24, 1.36), .07, LEATHER, ao=.6); C.rbox((xd - .20, yd - .02, w), (.16, .10, .34), .04, LEATHER); C.rbox((xd - .262, yd + .0, w * 0 - .02), (.02, .13, .26), .008, GLOSS)
    for r in range(p.get('rows', 1)):
        x = xs - r * .82; H.rbox((x, ys - .06, w), (.50, .16, .46), .06, LEATHER, rot((0, 0, 1), .10)); H.rbox((x - .30, ys + .26, w), (.15, .62, .45), .065, LEATHER, rot((0, 0, 1), .30)); H.rbox((x - .42, ys + .63, w), (.09, .17, .26), .04, LEATHER, rot((0, 0, 1), .25)); H.rbox((x - .285, ys + .30, w), (.13, .40, .22), .05, ACCENT, rot((0, 0, 1), .30))
    volant(C, (xd - .30, yd - .06, -w), .175, .42); C.rbox((xd - .215, yd + .055, -w), (.10, .13, .30), .03, PLASTIC); C.add([(xd - .268, yd + .105, -w - .125), (xd - .268, yd + .105, -w + .125), (xd - .268, yd + .01, -w + .125), (xd - .268, yd + .01, -w - .125)], [(-1, 0, 0)] * 4, [[0, 1, 2], [0, 2, 3]] , ECRAN, [(0, 0), (1, 0), (1, 1), (0, 1)]); C.add([(xd - .274, yd + .062, -.13), (xd - .274, yd + .062, .11), (xd - .274, yd - .06, .11), (xd - .274, yd - .06, -.13)], [(-1, 0, 0)] * 4, [[0, 1, 2], [0, 2, 3]], ECRAN, [(2, 0), (3, 0), (3, 1), (2, 1)]); C0.rbox((xs - .52, yd - .10, 0), (.10, .42, 1.30), .04, CLOTH, ao=.5) if p.get('rows', 1) == 1 else None
    for c in C.C: c[:, 2] = 1.
    C0.join(C)
def volant(C, c, r, tilt): R = rot((0, 0, 1), tilt); a = np.linspace(0, 2 * PI, 25); C.tube(np.stack([0 * a, r * np.cos(a), r * np.sin(a)], 1) @ R.T + A(c), .015, 8, LEATHER, False); C.rbox(c, (.035, .11, .15), .015, LEATHER, R); [C.bar([A(c), A(c) + R @ A(0, r * np.cos(b), r * np.sin(b))], .030, .014, METAL, R @ A(1, 0, 0)) for b in (PI / 2, -PI / 2, PI)]
# ---------- habillages réutilisables (e : environnement)
def S(a): return [(y, -z) for y, z in a]
def lampe(a, b, inner=.018, drl=None, mat=LAMP, side='ft', off=.004, housing=GLOSS): # bloc optique : boîtier, lentille, signature lumineuse ; a, b lignes (y, z) de l'intérieur vers l'extérieur
    def f(e): pr = e[side]; pr.strip(e['H'], a, b, housing, off, 8, 22, smooth=True); aa, bb = spline(a, 22), spline(b, 22); k = np.clip(inner / np.maximum(np.linalg.norm(bb - aa, axis=1), 1e-3), 0, .45)[:, None]; i0, i1 = mix(aa, bb, k), mix(aa, bb, 1 - k); pr.strip(e['H'], i0[1:-1], i1[1:-1], mat, off + .003, 6, 20, luv=True); pr.loop(e['H'], a, b, .007, RUBBER, off + .001, True); (pr.line(e['H'], mix(aa, bb, drl)[1:-1], .014, NEON if mat == LAMP else mat, off + .006) if drl is not None else None)
    return f
def sw(side, L): return [(b, a) for a, b in L] if side == 'sd' else L # sur le flanc on écrit aussi (hauteur, position)
def pose(side, a, b, mat, off=.003, rim=None, rw=.012, full=False, m=6, smooth=False, sym=True): # panneau projeté ; sym=False : pièce centrale
    a, b = sw(side, a), sw(side, b)
    def f(e): M = e['H'] if sym else e['C']; pr = e[side]; pr.strip(M, a, b, mat, off, m, smooth=smooth); (pr.loop(M, a, b, rw, rim, off + .002, smooth) if rim is not None else None)
    return f
def trait(side, pts, w, mat, off=.004, sym=True, smooth=True): return lambda e: e[side].line(e['H'] if sym else e['C'], sw(side, pts), w, mat, off, smooth=smooth)
def plaque(yf=None, yr=None):
    def f(e):
        for y, pr, s in ((yf, 'ft', 1), (yr, 'bk', -1)):
            if y is not None: c, n = e[pr].at(A(y, 0.)); e['C'].rbox(c + A(s * .012, 0, 0), (.016, .115, .46), .006, PLATE); e['C'].rbox(c + A(s * .006, 0, 0), (.016, .135, .48), .006, RUBBER)
    return f
def echap(y, z, r=.042, n=1, d=.10, el=1., inn=.03): # sorties encastrées dans le bouclier
    def f(e):
        for k in range(n):
            zz = z + k * d; x = e['bk'].at(A(y, zz))[0][0]; H = e['H']; m = Mesh(); m.lathe([(0, r * .94), (.012, r), (.13, r), (.13, r * .90), (0, r * .86)], (0, 0, 0), (1, 0, 0), 22, CHROME, sharp=(2, 3)); m.lathe([(.05, r * .87), (.05, .0005)], (0, 0, 0), (1, 0, 0), 16, HOT, ao=.25); m.V = [v * [1, 1, el] + A(x - .035 + 0, y, zz) for v in m.V]; H.join(m)
    return f
def bord(e, side, y, w, n=17, off=.0): # ligne du bouclier à la hauteur y, de -w à w
    z = np.linspace(-w, w, n); P, N = e[side].at(np.stack([np.full(n, y), z], 1)); return P + N * off
def lame(y, w, out=.045, mat=CARBON, t=.022, side='ft', yy=None): # lame aérodynamique épousant le bouclier
    def f(e): P = bord(e, side, y, w, 21); s = 1 if side == 'ft' else -1; g = np.stack([P + A(-.10 * s, 0, 0), P + A(out * s, 0, 0)], 0).mean(0); g[:, 1] = yy if yy is not None else y; e['C'].bar(g, out + .10, t, mat, (0, 1, 0), .35)
    return f
def becquet(x, w, h=.05, ch=.13, mat=PAINT, k=.10, tip=.02): # lèvre relevée en bout de coffre
    def f(e):
        z = np.linspace(-w, w, 25); X = x + k * (z / w) ** 2; q = [(ch, .0), (ch * .55, h * .28), (ch * .18, h * .80), (0, h), (-tip, h * .96), (-tip * .6, h * .4), (0, -.03)]; P = []
        for a, b in q: y = e['tp'].at(np.stack([X + a, z], 1))[0][:, 1]; y0 = e['tp'].at(np.stack([X + ch * .3, z], 1))[0][:, 1]; fd = np.clip((1 - np.abs(z / w) ** 6), 0, 1); P.append(np.stack([X + a, (y if a > ch * .9 else np.minimum(y, y0)) + b * fd + .003, z], 1))
        P = np.array(P); N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); s = N[2, 12, 1] < 0; e['C'].grid(P, mat, s, N=N * (-1 if s else 1))
    return f
def aileron(x, y, w, ch=.26, h=.20, mat=CARBON, tilt=-.10, feet=.55, plates=True):
    def f(e): H = e['H']; z = np.linspace(0, w, 9); H.bar(np.stack([0 * z + x, 0 * z + y + h, z], 1), ch * (1 - .10 * (z / w) ** 2), .026, mat, A(tilt, 1, 0), .5); yy = e['tp'].at(A(x + .05, w * feet))[0][1]; H.bar([(x + .06, yy - .02, w * feet), (x + .01, y + h - .01, w * feet)], .14, .018, mat, (0, 0, 1)); (H.rbox((x, y + h - .015, w + .004), (ch * 1.08, .13, .014), .006, mat) if plates else None)
    return f
def jupe(x0, x1, y, z, mat=CARBON, h=.055): return lambda e: e['H'].bar(np.stack([np.linspace(x0, x1, 9), np.full(9, y), np.full(9, z)], 1), .06, h, mat, (0, 1, 0))
def diffuseur(y0, y1, w, n=5, l=.34, mat=CARBON): # ailettes sous le bouclier arrière
    def f(e): x = e['bk'].at(A(y1, 0.))[0][0]; [e['C'].bar([(x + l, y0 + (y1 - y0) * .42, z), (x + .015, y0 + (y1 - y0) * .60, z)], (y1 - y0) * .30, .014, mat, (0, 0, 1)) for z in np.linspace(-w, w, n)]
    return f
def ouie(side, a, b, n=4, mat=GLOSS, off=.004): # lamelles entre deux lignes
    a, b = sw(side, a), sw(side, b)
    def f(e):
        a_, b_ = resample(a, 12), resample(b, 12); e[side].strip(e['H'], a, b, GRILLE, off)
        for k in np.linspace(.12, .88, n): e[side].line(e['H'], mix(a_, b_, k), .016, mat, off + .006)
    return f
def embleme(y=None, yr=None, r=.036): # pastille ronde sur le nez et le coffre
    def f(e):
        for yy, sd in ((y, 'ft'), (yr, 'bk')):
            if yy is not None: c, n = e[sd].at(A(yy, 0.)); e['C'].lathe([(-.004, r), (.004, r), (.006, r * .86), (.004, r * .80), (.004, .0005)], c, n, 22, CHROME); e['C'].lathe([(.0045, r * .78), (.0050, .0005)], c, n, 18, PAINT2)
    return f
def essuie(e): # balais couchés au bas du pare-brise, le long de sa courbe
    p = e['p']; G, ui = e['G'], e['ui']; U = ui(p['gx'][1]) - np.linspace(0., 8., 161)
    def pt(v, d, sg):
        Q = np.array([G.ev(A(u), A(v))[0].reshape(3) for u in U]); L = np.concatenate([[0.], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]); return A(*[np.interp(d, L, Q[:, k]) for k in range(3)]) * [1, 1, sg] + [.0, .011, 0]
    a, c = e['a1'] + 5, e['nv'] - 1.5
    for V in ([(v, 1) for v in np.linspace(a, c - .5, 7)], [(c, 1)] + [(v, -1) for v in np.linspace(c, a - 1, 7)]):
        P = [pt(v, d, sg) for (v, sg), d in zip(V, np.linspace(.035, .085, len(V)))]; e['C'].tube(P, .0055, 5, RUBBER); e['C'].tube([q + [.004, .010, 0] for q in P[:len(P) // 2 + 1]], .0065, 5, PLASTIC); e['C'].ball(P[0] + [.004, .004, 0], .013, PLASTIC, 8)
