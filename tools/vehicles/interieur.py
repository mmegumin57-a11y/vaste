# Pièces de l'intérieur, posées dans chaque cabine : sièges avant (siege1 à 4) et arceaux (arceau1 à 3). Appelé par atelier.py.
# Les sièges gardent l'assise d'origine : Rato reste assis au même endroit. Les arceaux suivent la place libre mesurée sous le toit et les vitres.
# Repère de travail : x avant, y haut, z droite.
from vlib import *
import garage_cars as G
COUT, ALC = 27, 29
pas = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
def doux(v, k): k |= 1; w = np.hanning(k + 2)[1:-1]; p = np.pad(v, k // 2, 'edge'); return np.convolve(p, w / w.sum(), 'valid')
def normales(P, vers): # normales continues d'une grille, du même côté que vers
    N = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); return N * np.where((N * vers).sum(-1) < 0, -1., 1.)[..., None]
def cabine(vo): # mesures de la cabine, les mêmes que dans cars.py et cockpit.py
    p = G.R[vo.id]['p']; f = lambda k, x: float(curve(p[k], A([x - .02, x, x + .02]), .001)[1]) if not np.isscalar(p[k]) else float(p[k]); xs, ys = p.get('seat', (-.10, .42)); return p, f, xs, ys, p.get('sw', .36)
# ---------- 1. sièges
def ligne(haut): # profil de l'assise au dossier, vu de côté, autour de (xs, ys) ; haut : hauteur du dossier
    L = [(.262, -.045), (.255, .020), (.225, .043), (.12, .033), (0, .020), (-.085, .012), (-.140, .028), (-.172, .095), (-.203, .20), (-.240, .32), (-.280, .45), (-.320, .578), (-.352, .655), (-.375, .74)]; return A([q for q in L if q[1] <= haut or q[0] > -.15])
def coque(M, haut, hw, bh, ep, mats, creux=None, lim=.57, n=78, bord=.90, tour=None): # siège moulé d'une pièce ; hw, bh, ep : demi-largeur, bourrelets et épaisseur selon l'avancée t (0 avant, 1 en haut)
    C = resample(spline(ligne(haut), 200), n); T = unit(np.gradient(C, axis=0)); H = np.stack([T[:, 1], -T[:, 0]], 1); H = unit(np.stack([doux(H[:, i], 9) for i in (0, 1)], 1)); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); t = s / s[-1]; w, b, e = hw(t, C[:, 1]), bh(t, C[:, 1]), ep(t)
    def pose(u, h): return np.stack([C[:, None, 0] + H[:, None, 0] * h, C[:, None, 1] + H[:, None, 1] * h, u], -1)
    v = np.unique(np.r_[np.linspace(-1, 1, 25), -lim, lim, -lim - .035, lim + .035, -bord, bord]); a = np.abs(v); h = b[:, None] * (pas(a, lim - .02, .86) - .40 * pas(a, .90, 1.)); h = h - .007 * np.exp(-((a - lim) / .022) ** 2)
    if creux: h = h - creux(s[:, None], v[None], w[:, None]) * (a < lim)
    P = pose(w[:, None] * v, h); N = normales(P, np.stack([H[:, 0], H[:, 1], 0 * H[:, 0]], 1)[:, None]); ins, bol, dos = mats; ao = .92
    for m, k in ((ins, a <= lim + 1e-6), (bol, (v >= lim - 1e-6) & (v <= bord + 1e-6)), (bol, (v <= -lim + 1e-6) & (v >= -bord - 1e-6)), (dos if tour is None else tour, v >= bord - 1e-6), (dos if tour is None else tour, v <= -bord + 1e-6)): M.grid(P[:, k], m, N=N[:, k], uv=np.stack([P[:, k][..., 2], np.repeat(s[:, None], k.sum(), 1)], -1), ao=ao)
    hb = b * .60; Q = [] # flancs et dos
    for sg in (-1, 1):
        u = np.stack([w, w + .010, w + .010, w * .97, w * .80, w * .42, w * 0], 1) * sg; k = np.stack([hb, hb * .7 - .006, -e * .55, -e * .95, -e * 1.05, -e * 1.10, -e * 1.12], 1); q = pose(u, k); ve = np.stack([-H[:, 0], -H[:, 1], 0 * H[:, 0]], 1)[:, None] * np.linspace(0, 1, 7)[None, :, None] + A(0, 0, sg) * np.linspace(1, 0, 7)[None, :, None]; M.grid(q, dos, N=normales(q, ve), ao=.8)
        M.grid(np.stack([P[-1, v * sg >= 0][::sg], np.stack([np.interp(np.abs(P[-1, v * sg >= 0][::sg][:, 2]), np.abs(q[-1, ::-1, 2]), q[-1, ::-1, i]) for i in (0, 1)] + [P[-1, v * sg >= 0][::sg][:, 2]], 1)]), dos, N=np.broadcast_to(A(T[-1, 0], T[-1, 1], 0), (2, int((v * sg >= 0).sum()), 3)), ao=.8)
        M.grid(np.stack([P[0, v * sg >= 0][::sg], np.stack([np.interp(np.abs(P[0, v * sg >= 0][::sg][:, 2]), np.abs(q[0, ::-1, 2]), q[0, ::-1, i]) for i in (0, 1)] + [P[0, v * sg >= 0][::sg][:, 2]], 1)]), dos, N=np.broadcast_to(A(-T[0, 0], -T[0, 1], 0), (2, int((v * sg >= 0).sum()), 3)), ao=.6)
    return dict(P=P, N=N, v=v, t=t, C=C, H=H, w=w, b=b, e=e, s=s)
def lisere(M, S, u, r, mat, i0=2, i1=-1): # jonc cousu le long des bourrelets
    for sg in (-1, 1): j = int(np.argmin(np.abs(S['v'] - sg * u))); M.tube(S['P'][i0:i1, j] + S['N'][i0:i1, j] * r * .35, r, 6, mat)
def pied(M, ys, w): # glissières posées sur le plancher ; ys : hauteur de l'assise
    y0, y1 = .256 - ys, -.055
    if y1 - y0 > .05: M.rbox((.03, (y0 + y1) / 2 + .01, 0), (.34, y1 - y0 - .02, w * 1.45), .02, PLASTIC, ao=.45)
    [M.rbox((.0, y0 + .008, s * w * .78), (.46, .018, .035), .005, METAL, ao=.5) for s in (-1, 1)]
def siege(n, L): # L : demi-largeur permise
    M = Mesh(); epaule = lambda y: pas(y, .52, .66)
    if n == 1: # baquet sport : cuir, empiècement à boudins, appuie-tête intégré
        hw = lambda t, y: np.where(y > .1, L * (1 - .05 * pas(y, .1, .25) + .03 * pas(y, .28, .45)), L) - (L - .125) * epaule(y); bh = lambda t, y: .046 * pas(t, .02, .14) + .042 * pas(y, .10, .26) - .062 * epaule(y)
        S = coque(M, .74, hw, bh, lambda t: .045 + .05 * pas(t, .3, .5) - .045 * pas(t, .8, 1.), (ACCENT, LEATHER, PLASTIC), lambda s, v, w: .0065 * np.abs(np.cos(s * PI / .052)) ** 7 * pas(s, .05, .09) * (s < .98)); lisere(M, S, .575, .0022, COUT)
    elif n == 2: # baquet de course : coque carbone, garniture suédée, passages de harnais
        hw = lambda t, y: L - (L - .150) * epaule(y); bh = lambda t, y: .058 * pas(t, .02, .14) + .055 * pas(y, .06, .20) - .035 * pas(y, .30, .40) + .030 * pas(y, .42, .50) - .060 * epaule(y)
        S = coque(M, .74, hw, bh, lambda t: .030 + 0 * t, (ALC, ALC, CARBON), lambda s, v, w: .0060 * np.abs(np.cos(s * PI / .085)) ** 9 * pas(s, .06, .10) * (s < .74), .50, bord=.80, tour=GLOSS); lisere(M, S, .92, .0032, ACCENT)
        for sg in (-1, 1):
            i = int(np.argmin(np.abs(S['C'][:, 1] - .50))); c = A(*S['C'][i], sg * .078); h = A(*S['H'][i], 0); R = np.stack([h, np.cross(A(0, 0, 1.), h), A(0, 0, 1.)], 1); M.rbox(c + h * .002, (.012, .040, .074), .006, PLASTIC, R); M.rbox(c + h * .0045, (.010, .024, .058), .004, RUBBER, R, ao=.3)
            M.bar(spline([c - h * .034, c - h * .075 - A(0, .05, 0), c - h * .10 - A(0, .22, 0), A(-.40, -.12, sg * .10)], 14), .050, .004, ACCENT, (1, .2, 0))
    elif n == 3: # grand confort : large, moelleux, matelassé en losanges, appuie-tête sur tiges
        hw = lambda t, y: L * (1 - .04 * pas(y, .30, .56)); bh = lambda t, y: .030 * pas(t, .02, .12) + .022 * pas(y, .10, .28) - .018 * pas(y, .44, .58)
        q = lambda s, v, w: .0070 * (np.abs(np.cos((s + v * w) * PI / .066)) ** 9 + np.abs(np.cos((s - v * w) * PI / .066)) ** 9) * pas(s, .05, .10)
        S = coque(M, .58, hw, bh, lambda t: .10 + .03 * pas(t, .3, .5) - .055 * pas(t, .84, 1.), (LEATHER, LEATHER, LEATHER), q, .70, n=96); lisere(M, S, .705, .0034, ACCENT); c = A(-.405, .672, 0); R = rot((0, 0, 1), .25); M.rbox(c, (.095, .165, .285), .042, LEATHER, R, True); M.rbox(c + R @ A(.040, 0, 0), (.022, .105, .20), .010, ACCENT, R); [M.tube([A(-.355, .52, sg * .060), A(-.392, .62, sg * .060)], .0065, 8, CHROME) for sg in (-1, 1)]
    else: # rétro : dossier bas, côtes verticales, passepoil clair
        hw = lambda t, y: L * .95 * (1 - .10 * pas(y, .28, .50)); bh = lambda t, y: .012 + .012 * pas(y, .08, .25)
        S = coque(M, .48, hw, bh, lambda t: .085 - .020 * pas(t, .7, 1.), (LEATHER, LEATHER, LEATHER), lambda s, v, w: .0075 * np.abs(np.cos(v * w * PI / .046)) ** 7 * pas(s, .05, .09) * (1 - pas(s, .80, .84)), .82); lisere(M, S, .985, .0050, WHITE, 1, None)
        P = S['P'][-1]; M.tube(P + A(-.012, .004, 0), np.full(len(P), .024), 10, LEATHER)
    return M
def sieges(vo, D):
    p, f, xs, ys, w = cabine(vo); L = min(.250, w - .10, max(.215, f('wg', xs - .25) - .085 - w))
    for n in (1, 2, 3, 4):
        S = siege(n, L); pied(S, ys, L); M = Mesh(); [M.join(S, t=(xs, ys, s * w)) for s in (-1, 1)]; D['siege%d' % n] = M
# ---------- 2. arceaux
def libre(vo, lire): # coupe intérieure de la cabine : distance libre depuis le milieu, à l'avancée x
    if not hasattr(vo, 'tin'):
        ok = ~np.isin(vo.m, [LEATHER, ACCENT, RUBBER, ECRAN]) & (vo.C[vo.F[:, 0], 2] < .5); L = [vo.V[vo.F[ok]]]; g = vo.g
        if g is not None: L.append(g[0][g[4]])
        try: U = lire('u_' + vo.id); L += [q[0][q[4]] for q in U.values()]
        except FileNotFoundError: pass
        vo.tin = np.concatenate(L)
    T0 = vo.tin
    def coupe(x, yc, an):
        T = T0[(T0[..., 0].min(1) < x) & (T0[..., 0].max(1) > x) & (T0[..., 1].max(1) > yc - .05)]; S = []
        for i, k in ((0, 1), (1, 2), (2, 0)): a, b = T[:, i], T[:, k]; m = (a[:, 0] - x) * (b[:, 0] - x) < 0; t = np.where(m, (x - a[:, 0]) / np.where(m, b[:, 0] - a[:, 0], 1.), np.nan)[:, None]; S.append((a + (b - a) * t)[:, [2, 1]])
        S = np.stack(S, 1); o = np.argsort(np.isnan(S[..., 0]), 1)[:, :2]; q = np.take_along_axis(S, o[..., None], 1); q = q[np.isfinite(q).all((1, 2))].reshape(-1, 4) - A(0, yc, 0, yc); R = np.full(len(an), np.nan)
        for i, a in enumerate(an):
            u = A(np.cos(a), np.sin(a)); ca, cb = q[:, 0] * u[1] - q[:, 1] * u[0], q[:, 2] * u[1] - q[:, 3] * u[0]; m = ca * cb <= 0; w = np.where(np.abs(ca - cb) > 1e-9, ca / np.where(np.abs(ca - cb) > 1e-9, ca - cb, 1), 0)[:, None]; r = ((q[:, :2] + (q[:, 2:] - q[:, :2]) * w) @ u)[m]; r = r[r > .12]
            if len(r): R[i] = r.min()
        return R
    return coupe
def degage(vo, L, f): # montants avant : ils s'arrêtent avant de passer devant le volant ou le tableau de bord ; None : pas la place pour une cage
    w = G.R[vo.id]['p'].get('sw', .36); m = np.median(L[:, 2])
    if vo.id == 'tempest': return None
    if m < w + .10: print('   CONTROLE cage impossible', vo.id, np.round(m, 2), np.round(L[::3, 2], 2)); return None
    ok = (L[:, 2] > m - .06) | (L[:, 0] < L[0, 0] + .60); n = len(L) if ok.all() else int(np.argmin(ok)); return L[:n] if n > 8 else None
def arceaux(vo, D, lire):
    if vo.id == 'livreur': return
    p, f, xs, ys, w = cabine(vo); r = .019; mg = r + .016; cp = libre(vo, lire); an = np.radians(np.arange(0, 91, 3.)); haut_s = ys + .72
    def bord(x, yc): # contour libre, marge comprise, sans à-coup
        R = cp(x, yc, an); ok = np.isfinite(R)
        if ok.sum() < 6: return None
        R = np.interp(an, an[ok], R[ok]); q = np.pad(R, 2, 'reflect'); R = A([q[i:i + 5].min() for i in range(len(R))]); return doux(np.r_[R, R[-2:-8:-1]], 7)[:len(R)] - mg
    court = bool(vo.o.get('ar')) or vo.id == 'kryos' # moteur ou cloison juste derrière les sièges : arceau devant, sans croix ni jambes arrière
    xh = max(xs - .575, p['gx'][0] + .16) if not court else max(xs - .485, p['rt'] - .03); yc = f('yd', xh) - .03
    # un panneau juste contre l'arceau : il se décale de 5 cm au plus, à condition de rester aussi large
    if not court:
        me = lambda x: [np.nan_to_num(cp(x + e, f('yd', x) - .03, an[2:-2]), nan=.9) for e in (0, -.024, .024)]; q0 = me(xh); m0 = np.median(q0[0])
        for e in sorted(np.arange(-.048, .049, .012), key=abs):
            q = me(xh + e)
            if np.median(q[0]) > m0 * .96 and min(k.min() for k in q) > m0 * .75: xh += e; yc = f('yd', xh) - .03; break
    R = bord(xh, yc)
    if R is None: print('   CONTROLE arceau impossible', vo.id, round(xh, 2), round(yc, 2), cp(xh, yc, an)[::4]); return
    zl = min(R[0], f('wg', xh) - .075); H = [A(xh + .02, .27, zl), A(xh + .01, yc - .18, zl)] + [A(xh, yc + R[i] * np.sin(an[i]), min(R[i] * np.cos(an[i]), zl)) for i in range(3, len(an), 3)]; H[-1][2] = 0; H = A(H); P = spline(np.concatenate([H, H[-2::-1] * [1, 1, -1]]), 96); yt = P[:, 1].max(); vo.arc = (xh, yt)
    def sur(z): j = np.where(P[:, 1] > yc)[0]; j = j[np.argsort(P[j, 2])]; return A(xh, np.interp(z, P[j, 2], P[j, 1]), z)
    def noeud(M, q, ax): M.lathe([(-.020, r * .9), (-.020, r * 1.35), (.020, r * 1.35), (.020, r * .9)], q, ax, 14, METAL)
    def socle(M, q, mat): M.rbox(q - A(0, .004, 0), (.10, .010, .08), .004, mat, ao=.6); [boulon(M, q + A(a, .003, b), (0, 1, 0), .007) for a in (-.034, .034) for b in (-.026, .026)]
    def base_(M, mat, croix): # arceau principal, barre d'épaules, jambes arrière
        M.tube(P, r, 14, mat); [socle(M, A(xh + .02, .27, s * zl), mat) for s in (-1, 1)]; ye = min(ys + .44, yc + .10); M.tube([A(xh, ye, -zl + .004), A(xh, ye, zl - .004)], r * .9, 12, mat)
        if court: return
        a, b = sur(-min(zl * .62, .42)), A(xh, yc - .30, zl - .01); M.tube([a, b], r * .85, 12, mat)
        if croix: M.tube([a * [1, 1, -1], b * [1, 1, -1]], r * .85, 12, mat); noeud(M, (a + a * [1, 1, -1]) / 2 * [1, 0, 1] + A(0, a[1] + (b[1] - a[1]) * (abs(a[2]) / (abs(a[2]) + b[2])), 0), (1, 0, 0))
        for s in (-1, 1): # jambes arrière : droites, abaissées tant qu'elles touchent le toit ou la lunette
            z = min(zl * .72, .46); a = sur(s * z); xe = max(xh - .80, p['gx'][0] - .05)
            for ye2 in np.arange(yc - .06, .30, -.04):
                b = A(xe, ye2, s * z); bon = True
                for k in np.linspace(.12, .92, 9):
                    q = a + (b - a) * k; o = q[1] - (yc - .10); rr = cp(q[0], yc - .10, [np.arctan2(o, z)])[0]
                    if o > .02 and np.isfinite(rr) and np.hypot(o, z) > rr - r - .008: bon = False; break
                if bon: break
            M.tube([a, b], r * .92, 12, mat); socle(M, b, mat)
    M = Mesh(); base_(M, GLOSS, False); D['arceau1'] = M
    # cage : montants avant le long du pare-brise, traverse, barres basses de portière
    xg = p['gx'][1]; X = np.linspace(xh, xg - .16, 26); aa = np.radians(47.); L = []
    for x in X:
        yb = f('yd', x) - .03; R = bord(x, yb)
        if R is None: continue
        k = A([min(R[i], (zl) / max(np.cos(an[i]), 1e-3)) for i in range(len(an))]); y = yb + k * np.sin(an); z = k * np.cos(an); c = (z >= .60) & (y > yb + .33) & (vo.id in ('nomade', 'titan')); c = c if c.any() else (z >= min(w + .165, zl - .01)) & (vo.id not in ('atlas', 'bucheron')); i = int(np.argmax(np.where(c, y, -9))) if c.any() else int(np.argmax(y * .75 + z)); L.append([x, y[i], z[i]])
    L = A(L); L = degage(vo, L, f)
    if L is None: return
    L = np.stack([L[:, 0], doux(L[:, 1], 5), doux(L[:, 2], 9)], 1); c0 = sur(L[0, 2]); L[0] = c0; xf = min(L[-1, 0], xg - .16); bas_ = [A(xf + .06, f('yd', xf) - .20, L[-1, 2] - .01), A(xf + .10, .30, L[-1, 2] - .02)]; F = spline(np.concatenate([L[::3], L[-1:], bas_]), 60); xt = min(p['wt'] - .13, L[-1, 0] - .06); tr = A([np.interp(xt, L[:, 0], L[:, i]) for i in range(3)])
    for nom, mat in (('arceau2', METAL), ('arceau3', PAINT)):
        M = Mesh(); base_(M, mat, True)
        for s in (-1, 1): S = A(1, 1, s); M.tube(F * S, r * .95, 12, mat); socle(M, bas_[-1] * S - A(0, .02, 0), mat); M.tube([A(xh + .015, ys - .09, s * zl), A(xf + .075, ys - .09, s * (L[-1, 2] - .015))], r * .9, 12, mat); noeud(M, c0 * S - A(.004, .012, 0), (1, 0, 0))
        Rt = bord(xt, f('yd', xt) - .03); q = an > np.radians(20.); ytt = f('yd', xt) - .03 + (Rt * np.sin(an))[-1] - .004; M.tube(spline([tr * [1, 1, -1], A(xt, mix(tr[1], ytt, .85), -tr[2] * .55), A(xt, ytt, 0), A(xt, mix(tr[1], ytt, .85), tr[2] * .55), tr], 30), r * .9, 12, mat)
        if nom == 'arceau3': [M.tube(P[(P[:, 2] * s > .16) & (P[:, 1] > yc + .12)], r + .012, 12, RUBBER) for s in (-1, 1)] # mousse près des têtes
        D[nom] = M
def verifier(vo, D): # rien ne sort de la cabine
    e = []; T = getattr(vo, 'tin', None)
    if T is None: return e
    cp = libre(vo, None); p, f, xs, ys, w = cabine(vo)
    for k in ('arceau1', 'arceau2', 'arceau3'):
        if k not in D: continue
        v = np.concatenate(D[k].V); v = v[np.random.default_rng(1).permutation(len(v))[:150]]; n = 0; X = []
        for q in v:
            yc = f('yd', float(np.clip(q[0], p['gx'][0], p['gx'][1]))) - .06; o = q[1] - yc
            if o > .05 and p['gx'][0] < q[0] < p['gx'][1]: rr = cp(q[0], yc, [np.arctan2(o, abs(q[2]))])[0]; rr = max([rr] + [cp(q[0] + e, yc, [np.arctan2(o, abs(q[2]))])[0] for e in (-.04, .04)] if np.isfinite(rr) and np.hypot(o, q[2]) > rr else [rr]); de = np.hypot(o, q[2]) - rr; n += np.isfinite(rr) and de > .002; X += [(round(float(de), 3), *np.round(q, 2).tolist())] if np.isfinite(rr) and de > .002 else []
        if n: e.append('%s %s sort de la cabine (%d/150) %s' % (vo.id, k, n, sorted(X)[-3:]))
    return e
