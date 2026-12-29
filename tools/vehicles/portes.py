# Portières qui s'ouvrent : p_<véhicule>.vmsh (garniture et encadrement de chaque côté) et portes.json (contour, charnière, poignées).
# La carrosserie n'est pas modifiée : le jeu la dessine deux fois et cache la porte dans l'une, le reste dans l'autre (tole.gdshaderinc).
# Lancer : python portes.py [véhicules...]. Repère de travail : x avant, y haut, z droite.
import json, os, sys, time
from vlib import *
import vlib, atelier as at
JS = os.path.join(at.MOD, 'portes.json'); NP = 18 # points du contour, même nombre que dans le shader
# c : joint de la porte, du haut de l'avant au haut de l'arrière en passant par le bas ; m : montant arrière ; o : ouverture (b : battante, c : ciseaux, p : papillon)
F = {
    'mistral': dict(c=[(.74, .915), (.84, .62), (.78, .300), (-.44, .300), (-.60, .60), (-.55, .965)], m=-.36),
    'vesta': dict(c=[(.62, .815), (.70, .55), (.64, .245), (-.44, .250), (-.58, .52), (-.50, .845)], m=-.50),
    'kairos': dict(c=[(.54, .925), (.60, .62), (.56, .300), (-.46, .300), (-.60, .60), (-.56, .960)], m=-.36),
    'solane': dict(c=[(.80, .905), (.92, .60), (.86, .305), (-.05, .305), (-.07, .945)], m=-.06),
    'brutus': dict(c=[(.42, .885), (.52, .60), (.46, .315), (-.50, .315), (-.58, .56), (-.565, .925)], m=-.60),
    'celeste': dict(c=[(.44, .885), (.53, .60), (.46, .262), (-.84, .275), (-1.02, .56), (-.96, .915)], m=-.72),
    'ambre61': dict(c=[(.42, .815), (.48, .56), (.43, .315), (-.70, .315), (-.78, .56), (-.72, .845)], m=-.68),
    'atlas': dict(c=[(.82, 1.020), (.92, .74), (.86, .405), (-.10, .405), (-.12, 1.050)], m=-.11),
    'nomade': dict(c=[(.600, 1.125), (.610, .590), (-.360, .590), (-.365, 1.135)], m=-.365),
    'titan': dict(c=[(.625, 1.155), (.635, .625), (-.36, .625), (-.365, 1.155)], m=-.365),
    'bucheron': dict(c=[(1.10, 1.165), (1.20, .80), (1.14, .465), (.16, .465), (.155, 1.170)], m=.155),
    'livreur': dict(c=[(1.36, 1.150), (1.34, .390), (.085, .390), (.080, 1.200)], m=.08),
    'kryos': dict(c=[(.92, .81), (.99, .52), (.86, .265), (.70, .242), (-.38, .242), (-.45, .310), (-.60, .56), (-.55, .845)], m=-.50, o='p'),
    'chronos': dict(c=[(.62, .775), (.72, .55), (.66, .245), (-.50, .245), (-.62, .55), (-.56, .855)], m=-.52),
    'comete': dict(c=[(.27, .815), (.33, .52), (.27, .235), (-.42, .235), (-.50, .50), (-.46, .835)], m=-.46),
    'neon86': dict(c=[(.64, .815), (.70, .52), (.66, .215), (-.46, .215), (-.54, .52), (-.54, .845)], m=-.46),
    'aurion': dict(c=[(.700, .772), (.765, .600), (.700, .275), (-.250, .275), (-.300, .470), (-.470, .605), (-.545, .720), (-.560, .822)], m=-.55, o='c'),
    'selene': dict(c=[(.90, .785), (.97, .52), (.87, .232), (-.30, .250), (-.33, .365), (-.42, .585), (-.58, .70), (-.55, .785)], m=-.50, o='p'),
    'vulcan': dict(c=[(.90, .79), (.97, .53), (.82, .225), (-.16, .225), (-.22, .345), (-.505, .640), (-.555, .71), (-.54, .825)], m=-.50, o='c'),
    'tempest': dict(c=[(.70, .60), (.72, .40), (.66, .215), (-.10, .215), (-.14, .56)], m=-.14, o='p'),
    # cabines pleines : plein = bas de la vitre, zi = garniture, zx = limite extérieure (haubans), gond = charnière, cab = intérieur ajouté (x arrière, x avant en bas, x avant en haut, sol, plafond, demi-largeur) ; o='s' : coulissante
    'camion': dict(c=[(3.10, 2.36), (3.34, 1.62), (3.34, 1.12), (2.15, 1.12), (2.15, 2.36)], plein=1.52, zi=.98, cab=(1.90, 3.36, 3.36, 1.13, 2.44, 1.10)),
    'alize': dict(c=[(.50, 2.05), (.98, 1.68), (1.00, 1.50), (.92, .98), (.10, .98), (-.04, 1.30), (-.05, 2.05)], plein=1.53, zi=.40, zx=.625, cab=(-.60, 1.05, .50, .96, 2.09, .40), o='s'),
    'cormoran': dict(c=[(.58, 2.68), (.58, 1.56), (-.40, 1.56), (-.40, 2.68)], plein=2.05, zi=.42, zx=.66, cab=(-.90, .95, .62, 1.52, 2.72, .42), o='s'),
    'colibri': dict(c=[(.98, 1.70), (1.18, 1.18), (1.05, .90), (.44, .84), (.42, 1.30), (.42, 1.88)], plein=1.24, zi=.50, gond=1.14, cab=(-.10, 1.40, .95, .80, 1.92, .50)),
    'condor': dict(c=[(3.10, 2.52), (3.24, 2.00), (3.18, 1.36), (2.46, 1.36), (2.46, 2.60)], plein=1.98, zi=.82, gond=3.24, cab=(2.10, 3.50, 3.15, 1.30, 2.66, .82)),
    'aero': dict(c=[(.93, 1.38), (.96, .70), (.06, .70), (.06, 1.50)], plein=1.00, zi=.52, zx=.80, cab=(-.30, 1.15, .95, .64, 1.53, .52), o='s'),
    'bus': dict(c=[(5.24, 2.56), (5.24, .42), (4.12, .42), (4.12, 2.56)], plein=1.00, zi=1.10, cab=(3.60, 5.75, 5.70, .40, 2.62, 1.10), o='s'),
}
# verrières et trappes : contour vu de côté, charnière (x, y), angle ; cote : une par poste au lieu d'une seule sur toute la largeur ; tr : on entre par le dessus (x, y)
V = {
    'foudre': dict(c=[(5.35, 2.245), (4.2, 2.245), (2.74, 2.345), (1.9, 2.445), (1.12, 2.48), (1.3, 2.65), (2.2, 2.90), (3.3, 3.15), (4.3, 3.0), (5.0, 2.65)], ch=(1.2, 2.50), a=.72),
    'martinet': dict(c=[(1.15, 1.655), (.31, 1.625), (-.39, 1.635), (-1.09, 1.660), (-1.9, 1.675), (-1.5, 1.92), (-.4, 2.25), (.4, 2.18), (.95, 1.92)], ch=(-1.8, 1.70), a=.62),
    'blizzard': dict(c=[(1.18, .995), (.56, 1.025), (.04, 1.075), (-.47, 1.075), (-1.0, 1.035), (-1.0, 1.65), (-.5, 1.95), (.3, 1.90), (.9, 1.5)], ch=(-1.0, 1.40), a=.70),
    'salamandre': dict(c=[(1.16, 1.715), (.55, 1.72), (-.10, 1.72), (-.70, 1.72), (-.72, 2.10), (-.70, 2.60), (.40, 2.60), (.80, 2.20)], ch=(-.68, 1.92), a=.72),
    'orbe': dict(c=[(1.05, 1.738), (-1.05, 1.738), (-1.05, 2.7), (1.05, 2.7)], ch=(-.96, 1.74), a=.95),
    'echassier': dict(c=[(2.25, 5.345), (.26, 5.345), (.26, 6.5), (1.7, 6.5), (2.25, 5.9)], ch=(.30, 6.38), a=.85),
    'lame': dict(c=[(1.85, .98), (1.0, 1.045), (0., 1.085), (-1.10, 1.055), (-1.08, 1.80), (.4, 1.80), (1.4, 1.50)], ch=(-1.06, 1.30), a=.80, cote=1, cuve=(-1.0, 1.35, .68, 1.10, .20, .84)),
    'nautile': dict(c=[(-.12, 1.715), (-.72, 1.715), (-.72, 2.1), (-.12, 2.1)], ch=(-.70, 1.79), a=1.75, tr=(-.42, 1.80)),
}
MEME = {'taxi': 'solane', 'police': 'solane'}
def coupe_x(P, x): # ordonnées où la verticale x traverse le contour fermé
    Y = []
    for a, b in zip(P, np.roll(P, -1, 0)):
        if (a[0] - x) * (b[0] - x) < 0: Y.append(a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]))
    return sorted(Y)
def rebord(M, P, zi, N2, mat, sens, e=0.): # bande entre la peau et l'intérieur ; sens 1 : tranche de la porte, -1 : encadrement
    Q = P.copy(); Q[:, 2] = zi; k = np.linspace(0, 1, 4)[None, :, None]; G = P[:, None] * (1 - k) + Q[:, None] * k; n = np.repeat((N2 * sens)[:, None], 4, 1); G = G + N2[:, None] * e
    c = np.cross(G[len(G) // 2, 0] - G[len(G) // 2 - 1, 0], G[len(G) // 2, 1] - G[len(G) // 2, 0]); M.grid(G, mat, c.dot(N2[len(G) // 2] * sens) < 0, N=n, ao=.75)
def faire(id):
    t0 = time.time(); src = MEME.get(id, id); o = F[src]; S = at.lire('v_' + id); Vt, N, _, C, T = S['car']; m = at.matd(C)[T[:, 0]]; g = Vt[T].mean(1); nf = unit(N[T].sum(1))
    dr = (Vt[T].mean(1)[:, 2] > .05) & (Vt[T][..., 2].max(1) < o.get('zx', 99)); # sans les haubans
    peau = Proj((Vt, N, None, C, T[dr]), 2, 1, .008, only=[PAINT, PAINT2, GLOSS, PLASTIC, CARBON, WHITE, CHROME, GLASS]); c = A(o['c']); av, ar = c[0], c[-1]
    if 'plein' in o: ceint = o['plein']; L = c; zi = o['zi']; zh = zi; yh = ceint + 1
    else:
        v, n, _, _, f = S['verre']; q = v[f[n[f].mean(1)[:, 2] > .5]]; cote = Proj((v, n, None, np.tile([0, 0, 0, (GLASS * 8 + 4) / 255.], (len(v), 1)), f[n[f].mean(1)[:, 2] > .5]), 2, 1, .008); q = q.reshape(-1, 3)
        X = np.arange(-2.2, 2.0, .05); H = A([[x, (k := q[np.abs(q[:, 0] - x) < .05])[:, 1].max(), k[:, 1].min(), k[:, 2].min()] for x in X if (np.abs(q[:, 0] - x) < .05).sum() > 3]); hy = lambda x: np.interp(x, H[:, 0], H[:, 1]); by = lambda x: np.interp(x, H[:, 0], H[:, 2])
        xm = max(o['m'], H[0, 0]); xa = av[0]; hx = np.linspace(xm, xa, 6); top = np.stack([hx, hy(hx) + .022], 1); ceint = (by(xa) + by(xm)) / 2 # le haut de la porte suit le bord du toit
        L = np.concatenate([c, [[xm, ar[1] + .004]] if abs(xm - ar[0]) > .03 else np.zeros((0, 2)), top]) ; L = np.concatenate([L[:-1], [[xa - .004, max(top[-1, 1], av[1] + .03)]]])
        k = (g[:, 0] < av[0] - .1) & (g[:, 0] > ar[0] + .1) & (g[:, 1] > c[:, 1].min() + .08) & (g[:, 1] < ceint - .06) & (g[:, 2] > .50) & (nf[:, 2] < -.4) & np.isin(m, [PLASTIC, CLOTH, RUBBER, LEATHER]); zi = float(np.clip(np.percentile(Vt[T[k]][..., 2], 3) - .012, .50, .74)) if k.sum() > 6 else .60 # la garniture existante part avec la porte
        yh = float(hy(np.linspace(xm, xa, 9)).max()) + .02; zh = float(cote.at(A([[xm * .6 + xa * .4, hy(xm * .6 + xa * .4) - .01]]))[0][0, 2]) - .055; zh = min(zh, zi)
    assert len(L) <= NP, (id, len(L)); D = {}; bas = c[:, 1].min(); lim = lambda y: np.where(y <= ceint, zi, zi + (zh - zi) * np.clip((y - ceint) / max(yh - ceint, .05), 0, 1))
    # contour dense posé sur la peau
    R = resample(np.concatenate([L, L[:1]]), 150)[:-1]; ctr = L.mean(0); P, _ = peau.at(R); vit = (R[:, 1] > ceint + .02) if 'plein' not in o else np.zeros(len(R), bool)
    if vit.any():
        z2 = cote.at(np.stack([R[:, 0], np.minimum(R[:, 1], hy(R[:, 0]) - .012)], 1))[0][:, 2]; P[vit, 2] = z2[vit]
    P[:, 2] = np.maximum(P[:, 2], lim(R[:, 1]) + .03); z_ = P[:, 2]; P[:, 2] = np.median(np.stack([np.roll(z_, k) for k in range(-3, 4)]), 0)
    tg = np.roll(R, -1, 0) - np.roll(R, 1, 0); n2 = unit(np.stack([tg[:, 1], -tg[:, 0]], 1)); aire = (R[:, 0] * np.roll(R[:, 1], -1) - np.roll(R[:, 0], -1) * R[:, 1]).sum(); n2 = n2 * (1 if aire > 0 else -1); n2 = np.stack([n2[:, 0], n2[:, 1], 0 * n2[:, 0]], 1); f3 = lambda a: np.concatenate([a, a[:1]])
    prof = np.where(vit, P[:, 2] - .040, zi + .014)
    # porte : tranche, contre-panneau garni, cadre de vitre
    J = Mesh(); PP, NN2, pr = f3(P), f3(n2), f3(prof); rebord(J, PP - [0, 0, .003], pr, NN2, PAINT, 1, -.005)
    ye = ceint if 'plein' in o else ceint - .012; xs = np.linspace(L[:, 0].min() + .012, L[:, 0].max() - .012, 34); hh = o.get('plein') and L[:, 1].max()
    def nappe(y0, y1, z, mat, bomb=0., nv=9): # panneau intérieur entre deux hauteurs, coupé au contour
        G = np.zeros((len(xs), nv, 3)); ok = np.ones(len(xs), bool)
        for i, x in enumerate(xs):
            Y = coupe_x(L, x); a, b = (max(Y[0] + .006, y0), min(Y[-1] - .006, y1)) if len(Y) > 1 else (0, 0); ok[i] = b > a + .002; a, b = (a, b) if ok[i] else (y0, y0); t = np.linspace(0, 1, nv); G[i] = np.stack([np.full(nv, x), a + (b - a) * t, z - bomb * np.sin(PI * t)], 1)
        if ok.sum() < 3: return
        J.grid(G[ok], mat, np.cross(G[17, 0] - G[16, 0], G[17, 1] - G[17, 0])[2] > 0, ao=.8)
    dy = ye - bas; nappe(bas, bas + dy * .34, zi + .014, PLASTIC); nappe(bas + dy * .34, bas + dy * .72, zi + .010, CLOTH, .006); nappe(bas + dy * .72, ye, zi + .012, LEATHER, .010)
    if hh: nappe(ye, hh, zi + .012, GLASS); J.bar([(L[:, 0].min() + .03, ye, zi), (L[:, 0].max() - .05, ye, zi)], .05, .02, PLASTIC, (0, 0, 1), .4)
    x0, x1 = L[:, 0].min() + .16, L[:, 0].max() - .22; ya = bas + dy * .66; xc = (x0 + x1) / 2
    J.rbox((xc - .06, ya, zi - .018), (min(.52, (x1 - x0) * .8), .050, .062), .018, LEATHER, rot((0, 0, 1), .06), True); J.rbox((xc + .12, ya + dy * .16, zi - .008), (.13, .030, .018), .008, CHROME); J.lathe([(.0, .075), (.012, .072), (.014, .060), (.006, .056), (.006, .0005)], (x1 + .02, bas + dy * .22, zi + .012), (0, 0, -1), 22, PLASTIC, sharp=(2, 3)); J.rbox((xc - .10, bas + dy * .16, zi - .006), (min(.44, (x1 - x0) * .7), .075, .040), .016, PLASTIC)
    if vit.any(): # cadre fin autour de la vitre, joint
        W = P[vit] - n2[vit] * .014 - [0, 0, .018]; i0 = int(np.argmax(np.linalg.norm(np.diff(W, axis=0), axis=1))) if np.linalg.norm(np.diff(W, axis=0), axis=1).max() > .1 else -1; W = np.concatenate([W[i0 + 1:], W[:i0 + 1]]); J.tube(W, .013, 7, GLOSS)
    # encadrement : tranche de la caisse, joint de porte, seuil
    E = Mesh(); cr = np.where(vit, P[:, 2] - .060, zi - .004); rebord(E, PP - [0, 0, .002], f3(cr), NN2, PAINT, -1, .004); E.tube(f3(np.stack([P[:, 0], P[:, 1], np.where(vit, P[:, 2] - .050, zi + .016)], 1) + n2 * .002), .011, 6, RUBBER)
    b_ = R[:, 1] < bas + .03; sx = R[b_, 0]; E.rbox(((sx.min() + sx.max()) / 2, bas - .004, (zi + P[b_, 2].mean()) / 2), (max(sx.max() - sx.min() - .10, .2), .012, P[b_, 2].mean() - zi - .03), .004, METAL)
    if 'cab' in o: # la cabine est pleine : on lui donne un intérieur
        B = lambda a, b, c_, d, m_: E.add([a, b, c_, d], [unit(np.cross(A(b) - A(a), A(c_) - A(a)))] * 4, [[0, 1, 2], [0, 2, 3]], m_, ao=.5); x0, x1, xh, y0, y1, w = o['cab']; yb = o['plein'] + .10; xb = x1 + (xh - x1) * (yb - y0) / (y1 - y0)
        B((x0, y0, -w), (x0, y0, w), (x1, y0, w), (x1, y0, -w), RUBBER); B((x0, y0, -w), (x0, y1, -w), (x0, y1, w), (x0, y0, w), CLOTH); B((x1, y0, -w), (x1, y0, w), (xh, y1, w), (xh, y1, -w), PLASTIC); B((x0, y1, -w), (xh, y1, -w), (xh, y1, w), (x0, y1, w), CLOTH)
        B((x0, y0, -w), (x1, y0, -w), (xh, y1, -w), (x0, y1, -w), PLASTIC); B((x0 + .1, yb, -w + .01), (xb - .10, yb, -w + .01), (xh - .10, y1 - .08, -w + .01), (x0 + .1, y1 - .08, -w + .01), GLASS); B((x1 - .01, yb, -w + .05), (x1 - .01, yb, w - .05), (xh - .01, y1 - .08, w - .05), (xh - .01, y1 - .08, -w + .05), GLASS) if xb > x1 - .02 else None # le flanc d'en face et le pare-brise, vus de l'intérieur
        q = json.load(open(os.path.join(at.MOD, 'vehicules.json'), encoding='utf8'))[id]['siege']; xs, ys, zs = -q[2], q[1], abs(q[0]); e = min(.48, 2 * (w - zs) - .02, 2 * zs - .02)
        for c_ in (-1, 1): E.rbox((xs + .04, ys - .16, c_ * zs), (.48, .16, e), .05, LEATHER); E.rbox((xs - .24, ys + .22, c_ * zs), (.13, .66, e), .05, LEATHER, rot((0, 0, 1), .16))
        E.rbox((xb - .16, yb - .16, 0), (.26, .24, 2 * w - .06), .05, PLASTIC)
    for k, sg in (('D', 0), ('G', 1)):
        for nom, M in (('porte', J), ('cadre', E)): D[nom + k] = Mesh().join(M, bool(sg))
    at.souder(D); nt = save('p_' + id, D); r = lambda q: round(float(q), 4); zc = float(P[~vit, 2].max()); Lz = np.concatenate([L, np.repeat(L[-1:], NP - len(L), 0)])
    hp = peau.at(A([[ar[0] + .16, ceint - .115]]))[0][0]
    J_ = dict(c=[[r(-x), r(y)] for x, y in Lz], n=len(L), zi=[r(zi), r(ceint), r((zh - zi) / max(yh - ceint, .05)), o.get('zx', 99)], ch=[r(-o.get('gond', av[0]) - .01), r(zc - .035), r(c[:, 1].min() if o.get('o') != 'c' else .62)], poi=[r(hp[2] + .03), r(hp[1]), r(-hp[0])], poc=[r(zi - .03), r(ya + .02), r(-(xc - .1))], bas=r(bas), haut=r(L[:, 1].max()), o=o.get('o', 'b'))
    print('%-9s %5d triangles, garniture à %.2f, ceinture %.2f, %.0f s' % (id, nt if isinstance(nt, int) else 0, zi, ceint, time.time() - t0), flush=True); return id, J_
def verriere(id):
    o = V[id]; n = len(o['c']); L = [*o['c'], *[o['c'][-1]] * (NP - n)]
    if 'cuve' in o: # coque pleine : un vrai poste dessous, visible quand la verrière est levée
        x0, x1, y0, y1, z0, z1 = o['cuve']
        for k, sg in (('D', 1), ('G', -1)):
            E = Mesh(); B = lambda a, b, c_, d, m_: E.add([a, b, c_, d], [unit(np.cross(A(b) - A(a), A(c_) - A(a)))] * 4, [[0, 1, 2], [0, 2, 3]], m_, ao=.55); B((x0, y0, z0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0), RUBBER); B((x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1), CLOTH); B((x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0), PLASTIC); B((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), CLOTH); B((x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1), CLOTH)
            zm = (z0 + z1) / 2; E.rbox((.14, y0 + .10, zm), (.50, .18, .46), .05, LEATHER); E.rbox((-.18, y0 + .46, zm), (.13, .66, .46), .05, LEATHER, rot((0, 0, 1), .16)); E.rbox((x1 - .22, y1 - .12, zm), (.36, .20, .60), .06, PLASTIC); D_ = globals().setdefault('_D' + id, {}); D_['cadre' + k] = Mesh().join(E, sg < 0)
        at.souder(D_); save('p_' + id, D_)
    if 'tr' in o: # le trou sous le couvercle
        D_ = {}
        for k in 'GD': E = Mesh(); E.lathe([(.0, .27), (.006, .25), (.004, .0005)], (o['tr'][0], o['c'][0][1] + .004, 0), (0, 1, 0), 28, GRILLE); D_['cadre' + k] = E
        at.souder(D_); save('p_' + id, D_)
    print('%-9s verrière' % id); J_ = dict(c=[[-x, y] for x, y in L], n=n, zi=[-1, 99, 0 if o.get('cote') else 1, 99], ch=[-o['ch'][0], 0, o['ch'][1]], a=o['a'], haut=max(y for _, y in o['c']), bas=min(y for _, y in o['c']), o='v')
    if 'tr' in o: J_['tr'] = [-o['tr'][0], o['tr'][1]]
    return id, J_
def un(id): return verriere(id) if id in V else faire(id)
if __name__ == '__main__':
    from multiprocessing import Pool
    T = [*F, *MEME, *V]; ids = [a for a in sys.argv[1:] if a in T] or T
    with Pool(min(6, len(ids))) as P: R = P.map(un, ids, 1)
    J = json.load(open(JS, encoding='utf8')) if os.path.exists(JS) else {}; J.update(dict(R)); open(JS, 'w', encoding='utf8', newline='\n').write(json.dumps(J, separators=(',', ':')).replace('},"', '},\n"') + '\n')
