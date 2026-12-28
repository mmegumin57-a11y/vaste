# Les grands véhicules de la circulation : bus et camion. Fabrication : forge2.py.
# "blender" -b --python tools/vehicles/trafic3.py -- bus v 1 r   (puis lointain.py et peaux.py pour les versions vues de loin)
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge2 import *
from avions3 import suit, mince, joint_, feu_, ruban as ruban_
vlib.ECO[0] = False
V = {} # nom : (réglages, roues)
def gauche(C, f): q = Mesh(); f(q); C.join(q, True) # pièce du seul côté gauche, dessinée à droite puis retournée
def carre(M, pr, x0, x1, y0, y1, mat, off=.006, m=4, n=None): # surface posée, bien rectangulaire
    pr.strip(M, [(x0, y0), (x1, y0)], [(x0, y1), (x1, y1)], mat, off, m, n=n or max(3, int(abs(x1 - x0) / .4) + 2))
def cadre_(M, pr, L, r, w, t, mat, off=.004, d0=True, plat=False): # encadrement arrondi posé sur la peau ; plat : simple trait
    if plat:
        if d0: q = coins(L, r); q = np.concatenate([q, q[:1]]); P, N = pr.at(q); ruban_(M, P + N * max(off, .010), N, w, mat)
        return
    q = coins(L, r) if d0 else A(L); q = np.concatenate([q, q[:1]]); P, N = pr.at(q); (mince(lambda: M.bar(P + N * off, w, t, mat, N, .3, False)) if d0 else ruban_(M, P + N * off, N, w, mat))
def coins(L, r, ferme=True, k=4): # coins arrondis, peu de points
    L = A(L); o = []; n = len(L)
    for i in range(n):
        if not ferme and i in (0, n - 1): o.append(L[i]); continue
        p, q, w = L[i - 1], L[i], L[(i + 1) % n]; u, v = p - q, w - q; a, b = np.linalg.norm(u), np.linalg.norm(v); e = min(r, a * .48, b * .48); t = np.linspace(0, 1, k)[:, None]; o += list((q + u / a * e) * (1 - t) ** 2 + 2 * q * t * (1 - t) + (q + v / b * e) * t * t)
    return A(o)
def tour_(M, pr, L, r, w, t, mat, off, d0, n=10): # baguette ouverte à coins arrondis (le reste est de l'autre côté du milieu)
    q = dense(coins(L, r, False), n) if d0 else A(L); P, N = pr.at(q); (mince(lambda: M.bar(P + N * off, w, t, mat, N, .35, False)) if d0 else ruban_(M, P + N * (off + t * .4), N, w, mat))
def masque_(M, pr, L, r, mat, off, d0): # surface à coins arrondis qui épouse la peau, exactement dans son contour
    q = coins(L, r) if d0 else A(L); q = np.concatenate([q, q[:1]]); m = q[:-1].mean(0); G, NN = [], []
    for k in ((1., .66, .33, .001) if d0 else (1., .001)): P, N = pr.at(m + (q - m) * k); G.append(P + N * off); NN.append(N)
    G, NN = np.stack(G), np.stack(NN); M.grid(G, mat, np.cross(G[1, 0] - G[0, 0], G[0, 1] - G[0, 0]) @ NN[0, 0] < 0, N=NN)
def nappe_(M, pr, a, b, m, mat, off): # surface réglée entre deux lignes de même découpage
    t = np.linspace(0, 1, m)[None, :, None]; P, N = pr.at(A(a)[:, None] * (1 - t) + A(b)[:, None] * t); G = P + N * off; i, j = len(G) // 2, 0; k = i + 1; M.grid(G, mat, np.cross(G[k, 0] - G[i, 0], G[i, 1] - G[i, 0]) @ N[i, 0] < 0, N=N)
def arche(x, r, z1, z0): a = np.linspace(0, 2 * PI, 41)[:-1]; f = lambda z: np.stack([x + r * np.cos(a), .50 + r * np.sin(a), np.full(40, z)], 1); return prisme(f(z1), f(z0), RUBBER, RUBBER) # passage de roue creusé dans la caisse
def tour_roue(H, pr, x, r, w, t, mat, y0, d0): # lèvre du passage de roue, coupée au bas de caisse
    a0 = float(np.arcsin((y0 - .50) / r)); a = np.linspace(a0, PI - a0, 18 if d0 else 9); P, N = pr.at(np.stack([x + r * np.cos(a), .50 + r * np.sin(a)], 1)); mince(lambda: H.bar(P * [1, 1, 0] + [0, 0, 1] * np.full((len(a), 1), np.median(P[:, 2])) + N * t * .3, w, t, mat, N, .4))
def poste(C, x, y, l, w, v, t, d0): # planche de bord et volant, derrière les vitres sombres : seule la vue conducteur les montre
    if not d0: return
    C.rbox((x, y - .15, 0), (l, .30, w), .04, PLASTIC); C.rbox((x - l * .5 - .02, y - .05, v[2]), (.10, .13, .46), .03, GLOSS); c = A(v); p, q = A(np.sin(t), np.cos(t), 0), A(0, 0, 1.); a = np.linspace(0, 2 * PI, 17); C.tube([c + (p * np.cos(k) + q * np.sin(k)) * .225 for k in a], .014, 4, LEATHER, False); C.bar([c - q * .21, c + q * .21], .05, .014, LEATHER, unit(np.cross(q, p)), .3); C.tube([c, c + unit(np.cross(p, q)) * np.sign(np.cross(p, q)[0]) * .30], .022, 5, PLASTIC)
# ---------- Bus : nez arrondi à grand pare-brise, bandeau de vitres continu, toit porteur blanc, deux portes doubles à droite, moteur à persiennes
def section_bus(x, k, yt, yb): w = 1.262 * k; return [(x, yt, 0.), (x, yt - .012, w * .60), (x, yt - .085, w * .875), (x, yt - .27, w * .965), (x, 1.36, w), (x, .80, w * 1.0), (x, yb + .06, w * .985), (x, yb, w * .90), (x, yb, 0.)]
def bus_coques():
    S = [section_bus(*q) for q in ((5.900, .74, 2.93, .42), (5.835, .905, 2.99, .37), (5.62, .975, 3.045, .34), (5.10, 1., 3.06, .33), (0., 1., 3.06, .33), (-5.35, 1., 3.06, .33), (-5.74, .985, 3.03, .36), (-5.87, .945, 2.98, .42), (-5.90, .86, 2.93, .48))]
    ca = [anneau(*q, n=6) for q in ((4.55, 3.04, .015, .1, .55, 3), (4.05, 3.05, .13, .1, .82, 4), (.7, 3.05, .195, .1, .86, 4.4), (-4.6, 3.05, .195, .1, .86, 4.4), (-5.15, 3.04, .10, .1, .80, 4), (-5.42, 3.03, .015, .1, .62, 3))]
    return dict(co=(coque(S, PAINT, plis={6: .6}, plisx={8: .7}, matiere=lambda i, j: PLASTIC if j >= 6 and 1 <= i <= 6 else PAINT2 if j < 3 and 2 <= i <= 5 else None), 2, 1), ca=(coque(ca, PAINT2, plisx={1: .4, 4: .4}), 2, 0))
def bus_details(e):
    H, C, d0 = e['H'], e['C'], e['d0']; co, ca = e['c']['co'], e['c']['ca']; sd, ft, bk = co.sd, co.ft, co.bk; vlib.ECO[0] = True; ax = (1, 0, 0)
    # bandeau vitré continu, montants noirs, vitres coulissantes hautes
    carre(H, sd, 5.50, -5.40, 1.40, 2.62, GLASS, .010, 5, 14 if d0 else 6); X = [3.62, 2.32, 1.02, -.32, -1.62, -2.92, -4.22]; cadre_(H, sd, [(5.52, 1.39), (-5.42, 1.39), (-5.42, 2.63), (5.52, 2.63)], .12, .050, .022, GLOSS, .008, d0)
    for x in X if d0 else X[::2]: suit(H, sd, [(x, 1.40), (x, 2.61)], .060, .018, GLOSS, .010, 3, .3, False)
    if d0:
        for a, b in zip(X[:-1], X[1:]): suit(H, sd, [(a - .05, 2.24), (b + .05, 2.24)], .022, .014, GLOSS, .011, 2, .3, False); mince(lambda: H.bar([sd.at([[(a + b) / 2, y]])[0][0] + [0, 0, .013] for y in (2.25, 2.59)], .016, .010, GLOSS, (0, 0, 1), .3, False))
    # livrée : vague claire qui monte vers l'arrière, filet
    X = np.unique(np.round(np.r_[np.linspace(5.45, -5.40, 34 if d0 else 12), [c + .66 * np.cos(q) for c in (3.35, -2.95) for q in np.linspace(0, PI, 13 if d0 else 7)]], 3))[::-1]; ar = np.max([.50 + np.sqrt(np.clip(.645 ** 2 - (X - c) ** 2, 0, None)) for c in (3.35, -2.95)], 0) # la livrée contourne les passages de roue
    y0 = np.interp(X, *A(spline([(-5.40, 1.33), (-3.0, 1.10), (0, .95), (3.2, .90), (5.45, .92)], 40)).T); y1 = y0 + np.interp(X, [-5.4, 5.45], [.02, .10]); L_ = lambda y: np.stack([X, y], 1); nappe_(H, sd, L_(np.maximum(y0, ar)), L_(np.maximum(y1, ar)), 2, ACCENT, .008); nappe_(H, sd, L_(np.maximum(y1 + .025, ar)), L_(np.full(len(X), 1.385)), 2, PAINT2, .008)
    [suit(H, sd, [(a_, .66), (b_, .66)], .050, .016, PLASTIC, .004, n_ if d0 else 3, .4) for a_, b_, n_ in ((5.45, 3.96, 4), (2.74, -2.34, 6), (-3.56, -5.45, 4))]
    # portes doubles à droite, trappes à gauche
    def porte(M, x0, x1):
        carre(M, sd, x0, x1, .44, 2.60, GLOSS, .014, 5, 5); m = (x0 + x1) / 2; s = np.sign(x1 - x0)
        for a, b in ((x0 + s * .055, m - s * .030), (m + s * .030, x1 - s * .055)): carre(M, sd, a, b, .60, 2.50, GLASS, .022, 5, 4); cadre_(M, sd, [(a, .60), (b, .60), (b, 2.50), (a, 2.50)], .06, .034, .018, METAL, .022, d0)
        suit(M, sd, [(m, .46), (m, 2.58)], .024, .020, RUBBER, .022, 5, .3, False)
        if d0: [M.tube([sd.at([[m + k * .10, y]])[0][0] + [0, 0, z] for y, z in ((1.02, .02), (1.05, .062), (1.75, .062), (1.78, .02))], .013, 7, ACCENT) for k in (-1, 1)]; carre(M, sd, x0 + s * .1, x1 - s * .1, 2.53, 2.58, LAMP, .017, 3, 3)
    porte(C, 5.30, 4.06); porte(C, 1.02, -.30)
    if d0:
        def trappes(q):
            for a, b, c, d, m in ((5.32, 4.62, .74, 1.30, PAINT), (1.9, .9, .72, .90, PAINT), (-3.85, -5.10, .72, 1.10, GRILLE)): cadre_(q, sd, [(a, c), (b, c), (b, d), (a, d)], .04, .012, .006, RUBBER, .009, d0, True); (masque_(q, sd, [(a, c), (b, c), (b, d), (a, d)], .04, m, .008, d0) if m == GRILLE else None)
            suit(q, sd, [(4.95, 1.42), (4.95, 2.60)], .05, .018, GLOSS, .010, 4, .3, False)
        gauche(C, trappes); masque_(C, sd, [(-3.85, .72), (-5.10, .72), (-5.10, 1.10), (-3.85, 1.10)], .04, GRILLE, .008, d0); cadre_(C, sd, [(-3.85, .72), (-5.10, .72), (-5.10, 1.10), (-3.85, 1.10)], .04, .012, .006, RUBBER, .009, d0, True); [joint_(H, sd, [(x, .42), (x, .63)], .010, pas=.1) for x in (4.0, 1.9, .2, -1.4, -2.2, -3.7)]
    for x in (3.35, -2.95): tour_roue(H, sd, x, .615, .050, .024, PLASTIC, .40, d0)
    [H.rbox(sd.at([[x, 1.02]])[0][0] + [0, 0, .008], (.10, .045, .022), .008, TURN) for x in ((4.72, 2.4, -.9, -3.75) if d0 else ())]
    # face avant : pare-brise panoramique, girouette lumineuse, masque, phares doubles, bouclier
    y = lambda a, b, n=9: np.linspace(a, b, n); n = 13 if d0 else 5; K_ = lambda *q: resample(A(q), n); b0, b1, b2 = K_((1.12, -.005), (1.12, .74), (1.17, 1.12)), K_((2.60, -.005), (2.60, .72), (2.55, 1.10)), K_((2.90, -.005), (2.895, .66), (2.86, 1.04)); nappe_(H, ft, b0, b1, 6 if d0 else 4, GLASS, .010); nappe_(H, ft, b1, b2, 3 if d0 else 2, GLOSS, .010); tour_(H, ft, [(1.11, 0), (1.11, .74), (1.16, 1.125), (2.55, 1.105), (2.865, 1.045), (2.905, .66), (2.905, 0)], .09, .050, .020, GLOSS, .008, d0, 20)
    P = lambda y_, z_, o=.016: ft.at([[y_, abs(z_)]])[0][0] * [1, 1, np.sign(z_) or 1] + ft.at([[y_, abs(z_)]])[1][0] * [1, 1, np.sign(z_) or 1] * o
    if d0: # « 12 » et trois traits : la ligne et sa destination
        S7 = {'1': [(.1, .5), (.1, -.5)], '2': [(-.3, .5), (.3, .5), (.3, 0), (-.3, 0), (-.3, -.5), (.3, -.5)]}
        for t, z0 in (('1', -.50), ('2', -.36)): q = A(S7[t]); mince(lambda: C.bar([P(2.745 + b * .145, -z0 - a * .13, .020) for a, b in q], .020, .006, NEON, ax, .3))
        for a, b, y_ in ((-.16, .22, 2.79), (.28, .52, 2.79), (-.16, .44, 2.715)): mince(lambda: C.bar([P(y_, -z, .020) for z in np.linspace(a, b, 4)], .026, .006, NEON, ax, .3))
        for z0, z1, y1 in ((-.10, -.78, 1.62), (.92, .22, 1.66)): C.tube([P(1.10, (z0 + z1) / 2, .03), P(1.24, (z0 + z1) / 2 + .02, .045)], .012, 6, PLASTIC); C.bar([P(1.20, z, .036) for z in np.linspace(z0, z1, 7)], .022, .014, RUBBER, ax, .3)
    Q = spline([(.72, .60), (.705, .85), (.74, 1.09)], 6); Q = np.concatenate([Q, spline([(1.05, 1.10), (.985, .85), (.94, .60)], 6)]); masque_(H, ft, Q, .03, GLOSS, .010, d0); cadre_(H, ft, Q, .03, .020, .014, PLASTIC, .010, d0); [feu_(H, P(yy, z, .026), (1, 0, .10 + (z - .7) * .5), r, d0) for yy, z, r in ((.825, .725, .062), (.855, .895, .062))]; suit(H, ft, [(.985, .66), (1.02, .88), (1.075, 1.06)], .016, .014, NEON, .016, 7, .4)
    suit(H, ft, [(.52, 0), (.52, .72), (.55, 1.10)], .24, .060, PLASTIC, .004, n, .35); [suit(H, ft, [(y_, 0), (y_, .46)], .020, .012, GLOSS, .006, 4, .4) for y_ in ((.90,) if d0 else ())]; x0 = float(P(.52, 0)[0]); C.rbox((x0 + .034, .53, 0), (.014, .125, .50), .006, GLOSS); C.rbox((x0 + .040, .53, 0), (.012, .110, .475), .006, PLATE); feu_(H, P(.55, .92, .055), (1, 0, .3), .045, d0) if d0 else None
    C.lathe([(-.004, .075), (.012, .072), (.016, .060)], P(1.00, 0, .006), ax, 22 if d0 else 9, CHROME); C.lathe([(.013, .062), (.015, .0005)], P(1.00, 0, .006), ax, 18 if d0 else 8, GLOSS)
    poste(C, 5.50, 1.66, .50, 2.0, (5.30, 1.74, -.70), 1.05, d0)
    # rétroviseurs en oreilles de lapin
    H.tube(spline([(5.56, 2.86, 1.10), (5.92, 2.88, 1.22), (6.12, 2.70, 1.33), (6.14, 2.52, 1.36)], 10 if d0 else 4), .022, 8 if d0 else 4, PLASTIC); H.rbox((6.13, 2.27, 1.36), (.085, .46, .22), .035, PLASTIC, rot((0, 1, 0), .18)); H.rbox((6.088, 2.32, 1.352), (.012, .30, .17), .006, CHROME, rot((0, 1, 0), .18)); H.rbox((6.088, 2.115, 1.352), (.012, .075, .17), .006, CHROME, rot((0, 1, 0), .18)) if d0 else None
    # arrière : lunette, persiennes du moteur, feux ronds empilés, marche, troisième feu
    bk.strip(H, [(1.72, -.005), (1.72, .82)], [(2.56, -.005), (2.56, .82)], GLASS, .010, 6, n=6); tour_(H, bk, [(1.705, 0), (1.705, .825), (2.575, .825), (2.575, 0)], .09, .050, .020, GLOSS, .008, d0)
    bk.strip(H, [(.86, -.005), (.86, .70)], [(1.44, -.005), (1.44, .70)], GRILLE, .008, 5, n=5); [suit(H, bk, [(y_, 0), (y_, .72)], .040, .024, PLASTIC, .010, 4, .4) for y_ in (np.linspace(.92, 1.38, 5) if d0 else (.95, 1.15, 1.35))]
    [(feu_(H, bk.at([[y_, .93]])[0][0] + [-.012, 0, 0], (-1, 0, .10), .070, d0, m)) for y_, m in ((1.36, TAIL), (1.18, TAIL), (1.00, TURN), (.82, WHITE))]; C.rbox((float(bk.at([[2.72, 0.]])[0][0][0]) - .006, 2.72, 0), (.028, .05, .62), .010, TAIL); suit(H, bk, [(.56, 0), (.56, .70), (.58, 1.02)], .20, .070, PLASTIC, .004, 9 if d0 else 4, .35); x1 = float(bk.at([[.74, 0.]])[0][0][0]); C.rbox((x1 - .010, .745, 0), (.014, .125, .50), .006, GLOSS); C.rbox((x1 - .016, .745, 0), (.012, .110, .475), .006, PLATE); [H.rbox(bk.at([[2.78, .86]])[0][0] + [-.006, 0, 0], (.030, .05, .12), .010, TAIL)]
    # toit : climatiseur, ouïes, trappes ; dessous
    for x in ((3.0, -.6, -3.6) if d0 else ()): P_, N = ca.tp.at([[x, 0.]]); C.rbox(P_[0] + [0, .012, 0], (.72, .045, .70), .018, PLASTIC); [C.box(P_[0] + [k * .13, .038, 0], (.05, .014, .58), GRILLE) for k in (-1.5, -.5, .5, 1.5)]
    C.box((0, .345, 0), (10.8, .06, 2.0), RUBBER); [C.tube([(x, .50, -1.0), (x, .50, 1.0)], .07, 8 if d0 else 5, METAL) for x in (3.35, -2.95)]; vlib.ECO[0] = False
def r_bus(M, f, rim): # roue de bus : voile bombé, huit ouvertures, couronne d'écrous, moyeu peint
    d0 = M.fin; M.lathe([(f * .90, rim - .010), (f * .66, rim - .030), (f * .60, .195), (f * .74, .165), (f * .78, .120), (f * .96, .112), (f * 1.02, .098), (f * 1.03, .055), (f * .98, .040), (f * .98, .0005)], (0, 0, 0), (0, 0, 1), 32 if d0 else 14, METAL, sharp=(6,))
    [M.lathe([(-.004, .024), (.002, .022), (.0021, .0005)], (np.cos(a) * .222, np.sin(a) * .222, f * .640), (0, 0, 1), 10, RUBBER, ao=.3) for a in (np.arange(10) * PI / 5 if d0 else ())]; [M.lathe([(0, .0125), (.020, .0115), (.024, .0004)], (np.cos(a) * .142, np.sin(a) * .142, f * .76), (0, 0, 1), 6, CHROME, sharp=(1,)) for a in (np.arange(10) * PI / 5 + .3 if d0 else ())]
PNEU = [0, 1, 3, 4, 5, 7, 8, 12]
V['bus'] = (dict(coques=bus_coques(), outils=lambda e: dict(co=[arche(x, .60, 1.5, .70) for x in (3.35, -2.95)]), details=bus_details, cache=dict(ca=lambda g, n: g[:, 1] < 3.03), ancrer=0, coins=(12, 78)), [('r_bus', r_bus, dict(r=.50, w=.30, rim=.295, k=36, bord=METAL, filet=None, moyeu=None, flanc=PNEU))])
# ---------- Camion : porteur trapu ; cabine avancée au front droit, large calandre à lames, visière, déflecteur galbé, caisse nervurée, rideau et hayon
def camion_coques():
    def s(x, k, yt, yb): w = 1.185 * k; return [(x, yt, 0.), (x, yt - .02, w * .62), (x, yt - .10, w * .86), (x, 1.72, w * .985), (x, 1.40, w), (x, .95, w), (x, yb, w * .97), (x, yb, 0.)]
    ca = [s(*q) for q in ((3.545, .82, 2.36, .60), (3.50, .945, 2.44, .56), (3.36, .985, 2.53, .55), (3.02, 1., 2.60, .55), (2.05, 1., 2.62, .55), (1.76, .985, 2.60, .56), (1.70, .94, 2.54, .60))]
    de = [anneau(*q, n=6) for q in ((3.10, 2.56, .03, .10, .62, 3), (2.80, 2.58, .20, .22, .88, 3.6), (2.25, 2.60, .52, .26, 1.00, 4), (1.80, 2.62, .73, .2, 1.05, 4.4), (1.68, 2.62, .75, .2, 1.05, 4.4))]
    return dict(ca=(coque(ca, PAINT, plis={6: .7}, plisx={6: .6}, matiere=lambda i, j: PLASTIC if j >= 6 and 1 <= i <= 4 else None), 2, 1), de=(coque(de, PAINT, plisx={4: .9}), 2, 0))
def camion_details(e):
    H, C, d0 = e['H'], e['C'], e['d0']; ca, de = e['c']['ca'], e['c']['de']; sd, ft = ca.sd, ca.ft; vlib.ECO[0] = True; ax = (1, 0, 0); n = 11 if d0 else 4
    P = lambda y_, z_, o=.016: ft.at([[y_, abs(z_)]])[0][0] * [1, 1, np.sign(z_) or 1] + ft.at([[y_, abs(z_)]])[1][0] * [1, 1, np.sign(z_) or 1] * o
    # pare-brise, visière à feux de gabarit, essuie-glaces
    K_ = lambda *q: resample(A(q), n); nappe_(H, ft, K_((1.615, -.005), (1.615, .70), (1.67, 1.045)), K_((2.30, -.005), (2.30, .66), (2.235, .98)), 6 if d0 else 3, GLASS, .010); tour_(H, ft, [(1.61, 0), (1.61, .70), (1.67, 1.055), (2.23, .985), (2.30, .66), (2.30, 0)], .07, .044, .020, GLOSS, .008, d0, 16)
    z = np.linspace(-1.02, 1.02, 13 if d0 else 5); C.bar(np.stack([3.62 - .10 * np.abs(z) ** 2.4, 2.40 - .03 * z ** 2, z], 1), .17, .024, PLASTIC, (-.25, 1, 0), .5); [C.rbox((3.60 - .10 * abs(q) ** 2.4, 2.435 - .03 * q * q, q), (.055, .034, .085), .010, TURN) for q in ((-.80, -.27, 0, .27, .80) if d0 else ())]
    if d0: [(C.tube([P(1.58, a, .02), P(1.67, a + .03, .040)], .010, 6, PLASTIC), C.bar([P(1.66 + .02 * i, a + .03 - i * .13, .034) for i in range(5)], .020, .012, RUBBER, ax, .3)) for a in (.62, -.02)]
    # calandre à lames dans un cadre, phares carrés, pare-chocs à marche
    ft.strip(H, [(.90, -.005), (.90, .66)], [(1.46, -.005), (1.46, .72)], GRILLE, .008, 5, n=5); tour_(H, ft, [(.885, 0), (.885, .68), (1.475, .745), (1.475, 0)], .07, .055, .034, PLASTIC, .008, d0, 10); [suit(H, ft, [(y_, 0), (y_, .69)], .050, .030, METAL, .012, 5, .4) for y_ in ((1.00, 1.12, 1.24, 1.36) if d0 else (1.06, 1.28))]; C.rbox(P(1.18, 0, .034), (.030, .17, .30), .012, PLASTIC); [C.bar([P(1.125, z_, .050), P(1.125 + h_, z_, .050)], .036, .012, CHROME, ax, .4) for z_, h_ in ((.075, .055), (0, .085), (-.075, .115))]
    x0 = 3.60; q = np.linspace(0, 1.18, 11 if d0 else 4); xb = x0 - .16 * (q / 1.18) ** 4; H.bar(np.stack([xb, np.full(len(q), .60), q], 1), .30, .11, PLASTIC, ax, .3); H.bar(np.stack([xb - .015, np.full(len(q), .425), q], 1), .10, .09, PAINT2, ax, .35); H.bar([(x0 + .035, .758, .30), (x0 + .025, .758, .80)], .10, .012, METAL, (0, 1, 0), .3) if d0 else None
    H.rbox((x0 - .010, .625, .848), (.10, .195, .37), .030, GLOSS); [feu_(H, (x0 + .046, .625, z_), (1, 0, .06), .066, d0) for z_ in (.770, .925)]; H.bar([(x0 + .044, .738, .70), (x0 + .040, .738, .99)], .016, .012, NEON, ax, .4); H.rbox((x0 - .075, .64, 1.105), (.09, .13, .10), .022, TURN); C.rbox((x0 + .058, .60, 0), (.014, .125, .50), .006, GLOSS); C.rbox((x0 + .064, .60, 0), (.012, .110, .475), .006, PLATE)
    poste(C, 3.18, 1.78, .44, 1.9, (3.02, 1.86, -.60), .95, d0)
    # portières : vitre, poignée, joint, marchepieds, ailes noires, rétroviseurs à deux glaces
    masque_(H, sd, [(3.30, 1.61), (2.20, 1.61), (2.20, 2.33), (3.07, 2.33)], .06, GLASS, .010, d0); cadre_(H, sd, [(3.30, 1.61), (2.20, 1.61), (2.20, 2.33), (3.07, 2.33)], .06, .048, .018, GLOSS, .012, d0); [joint_(H, sd, L, .010, pas=.12) for L in ([(3.36, 1.10), (3.36, 1.62), (3.10, 2.38), (2.13, 2.38), (2.13, 1.10)], [(3.36, 1.52), (2.13, 1.52)])]; H.rbox(sd.at([[2.34, 1.40]])[0][0] + [0, 0, .014], (.17, .040, .034), .012, PLASTIC); suit(H, sd, [(3.42, 1.24), (1.76, 1.24)], .055, .008, PAINT2, .004, 9, .3)
    a = np.linspace(.12, PI - .10, 22 if d0 else 7); H.bar(np.stack([2.45 + .615 * np.cos(a), .50 + .615 * np.sin(a), np.full(len(a), 1.150)], 1), .13, .045, PLASTIC, np.stack([np.cos(a), np.sin(a), 0 * a], 1), .4); H.rbox((3.20, .47, 1.08), (.40, .06, .20), .015, PLASTIC) if d0 else None; H.rbox((3.20, .80, 1.165), (.34, .10, .05), .015, RUBBER) if d0 else None
    H.tube(spline([(3.28, 2.32, 1.14), (3.42, 2.34, 1.30), (3.46, 2.26, 1.36)], 7 if d0 else 3), .016, 7 if d0 else 4, PLASTIC); H.tube(spline([(3.28, 1.70, 1.17), (3.42, 1.68, 1.30), (3.46, 1.76, 1.36)], 7 if d0 else 3), .016, 7 if d0 else 4, PLASTIC); H.rbox((3.46, 2.06, 1.37), (.085, .44, .22), .032, PLASTIC, rot((0, 1, 0), .14)); H.rbox((3.418, 2.10, 1.365), (.012, .29, .175), .006, CHROME, rot((0, 1, 0), .14)); (H.rbox((3.46, 1.74, 1.37), (.085, .15, .20), .030, PLASTIC, rot((0, 1, 0), .14)), H.rbox((3.418, 1.74, 1.365), (.012, .105, .155), .006, CHROME, rot((0, 1, 0), .14))) if d0 else None
    # châssis, réservoir sanglé, coffre, échappement vertical, soufflets
    H.bar([(3.3, .66, .42), (-3.55, .66, .42)], .20, .07, METAL, (0, 0, 1), .2); C.box((-.9, .60, 0), (5.0, .10, .75), RUBBER); H.box((-1.02, .805, .45), (5.2, .10, .10), METAL); [C.tube([(x, .50, -.92), (x, .50, .92)], .075, 9 if d0 else 5, METAL) for x in (2.45, -2.25)]; C.ball((-2.25, .50, 0), .17, METAL, 12 if d0 else 6)
    C.lathe([(-.50, .0005), (-.50, .19), (-.47, .215), (.47, .215), (.50, .19), (.50, .0005)], (.62, .60, .93), ax, 22 if d0 else 9, METAL, sharp=(1, 4)); [C.lathe([(-.022, .220), (.022, .220)], (x, .60, .93), ax, 22, RUBBER) for x in ((.30, .94) if d0 else ())]; C.lathe([(0, .042), (.035, .040), (.036, .0005)], (.62, .80, 1.00), (0, 1, .35), 12, PLASTIC) if d0 else None
    gauche(C, lambda q: (q.rbox((.55, .60, .95), (1.05, .40, .36), .025, PLASTIC), q.bar([(1.05, .70, 1.135), (.05, .70, 1.135)], .012, .008, METAL, (0, 0, 1), .3), q.rbox((.55, .62, 1.138), (.12, .06, .02), .008, CHROME)))
    [mince(lambda: H.bar([(-.05, y_, 1.13), (-1.50, y_, 1.13)], .10, .035, METAL, (0, 0, 1), .35)) for y_ in ((.52, .74) if d0 else (.62,))]; [H.bar([(x, .80, 1.10), (x, .46, 1.10)], .05, .03, METAL, ax, .3) for x in ((-.20, -1.35) if d0 else ())]; a = np.linspace(.18, PI - .18, 18 if d0 else 6); H.bar(np.stack([-2.25 + .60 * np.cos(a), .47 + .60 * np.sin(a) * .55, np.full(len(a), 1.02)], 1), .34, .025, PLASTIC, np.stack([np.cos(a), np.sin(a), 0 * a], 1), .3); H.rbox((-2.93, .50, 1.02), (.018, .44, .34), .006, RUBBER)
    C.tube([(1.62, .72, -.86), (1.62, 2.70, -.86)], .058, 12 if d0 else 6, METAL); C.lathe([(-.45, .088), (.45, .088)], (1.62, 1.55, -.86), (0, 1, 0), 14 if d0 else 7, CHROME); C.tube(spline([(1.62, 2.68, -.86), (1.62, 2.84, -.86), (1.56, 2.96, -.86)], 5 if d0 else 3), .060, 12 if d0 else 6, CHROME); C.box((1.66, 1.45, 0), (.05, 1.5, 1.4), RUBBER) if d0 else None
    # caisse : tôle claire, cornières, nervures, bande et losange, protections réfléchissantes
    C.rbox((-1.07, 2.12, 0), (5.24, 2.52, 2.44), .035, WHITE); [H.bar([(1.56, y_, 1.215), (-3.70, y_, 1.215)], .085, .050, METAL, (0, 0, 1), .35) for y_ in (3.345, .905)]; [H.bar([(x, .90, 1.222), (x, 3.36, 1.222)], .075, .040, METAL, (0, 0, 1), .35) for x in (1.545, -3.685)]; H.bar([(1.555, 3.365, 0), (1.555, 3.365, 1.20)], .06, .05, METAL, (0, 1, 0), .35)
    BD = [(-2.95, .55, 1.42, 1.98, PAINT2), (-1.90, .20, 2.06, 2.26, PAINT)] + ([(.66, .78, 1.42, 2.26, ACCENT)] if d0 else []); k = .35 # bandes inclinées : bas (x0, x1), hauteurs, couleur ; les nervures les traversent dans la même couleur
    for x0_, x1_, y0, y1, mt in BD: q = A([(x1_, y0), (x0_, y0), (x0_ + k * (y1 - y0), y1), (x1_ + k * (y1 - y0), y1)]); G = np.stack([np.c_[q[[0, 1]], [1.232] * 2], np.c_[q[[3, 2]], [1.232] * 2]]); H.grid(G, mt, np.cross(G[1, 0] - G[0, 0], G[0, 1] - G[0, 0])[2] < 0, N=np.broadcast_to(A(0, 0, 1.), (2, 2, 3)))
    for x in (np.linspace(1.30, -3.44, 13) if d0 else np.linspace(1.0, -3.2, 5)):
        c = [.96, 3.29]; dd = []
        for x0_, x1_, y0, y1, mt in BD:
            a_, b_ = max(y0, y0 + (x - x1_) / k), min(y1, y0 + (x - x0_) / k)
            if b_ > a_: dd.append((a_, b_, mt)); c += [a_, b_]
        c = sorted(set(c)); [mince(lambda: H.bar([(x, u, 1.230), (x, v, 1.230)], .034, .020, next((m for p_, q_, m in dd if p_ - 1e-6 <= u and v <= q_ + 1e-6), WHITE), (0, 0, 1), .45, False)) for u, v in zip(c[:-1], c[1:])]
    for x in ((1.2, .4, -.4, -1.2, -2.0, -2.8, -3.45) if d0 else ()): H.box((x, .905, 1.243), (.20, .045, .008), WHITE if int(x * 10) % 8 else ACCENT)
    [H.rbox((x, 3.345, 1.243), (.07, .035, .02), .006, TURN) for x in ((1.35, -1.05, -3.45) if d0 else ())]
    # arrière : rideau à lames, montants, hayon replié, feux, chevrons
    x1 = -3.69; C.rbox((x1 - .010, 2.18, 0), (.03, 2.16, 2.10), .008, METAL); [C.bar([(x1 - .030, y_, -1.03), (x1 - .030, y_, 1.03)], .085, .014, METAL, ax, .45, False) for y_ in (np.linspace(1.36, 3.18, 17) if d0 else np.linspace(1.5, 3.1, 5))]; H.bar([(x1 - .012, .92, 1.125), (x1 - .012, 3.36, 1.125)], .17, .050, PAINT2, ax, .3); C.bar([(x1 - .012, 3.315, -1.05), (x1 - .012, 3.315, 1.05)], .10, .050, PAINT2, ax, .3)
    C.rbox((x1 - .050, 1.12, 0), (.055, .40, 2.06), .015, METAL); [C.bar([(x1 - .080, 1.00 + k * .06, -.98), (x1 - .080, 1.00 + k * .06, .98)], .022, .008, METAL, ax, .4) for k in (range(5) if d0 else ())]; C.rbox((x1 - .085, 1.33, 0), (.03, .035, .34), .010, PLASTIC); H.bar([(x1 + .05, .62, .62), (x1 - .02, .86, .62)], .07, .05, METAL, (0, 0, 1), .35)
    C.bar([(x1 + .02, .60, -1.14), (x1 + .02, .60, 1.14)], .16, .10, PLASTIC, ax, .3); [H.bar([(x1 - .034, .60, z_), (x1 - .034, .60, z_ + .13)], .10, .006, ACCENT, ax, .2) for z_ in ((.32, .54) if d0 else ())]; H.rbox((x1 - .035, .615, .93), (.045, .125, .36), .015, PLASTIC); [H.rbox((x1 - .062, .615, z_), (.022, .090, w), .008, m) for z_, w, m in ((1.045, .10, TURN), (.93, .11, TAIL), (.815, .10, WHITE))]; [H.rbox((x1 - .040, 3.315, z_), (.022, .035, .09), .008, TAIL) for z_ in ((.95, .25) if d0 else (.9,))]
    C.rbox((x1 - .036, .60, 0), (.014, .125, .50), .006, GLOSS); C.rbox((x1 - .042, .60, 0), (.012, .110, .475), .006, PLATE); [C.bar([(x, 3.385, -1.12), (x, 3.385, 1.12)], .06, .02, WHITE, (0, 1, 0), .4) for x in (np.linspace(1.0, -3.1, 6) if d0 else ())]; vlib.ECO[0] = False
def r_camion(M, f, rim): # roue de camion : jante à deux rangs de trous, moyeu saillant
    d0 = M.fin; M.lathe([(f * .90, rim - .012), (f * .40, rim - .034), (f * .30, .215), (f * .42, .175), (f * .44, .110), (f * .98, .098), (f * 1.10, .086), (f * 1.12, .0005)], (0, 0, 0), (0, 0, 1), 32 if d0 else 14, METAL, sharp=(5,))
    [M.lathe([(-.004, .030), (.002, .028), (.0021, .0005)], (np.cos(a) * .198, np.sin(a) * .198, f * .372), (0, 0, 1), 12, RUBBER, ao=.3) for a in (np.arange(8) * PI / 4 if d0 else ())]; [M.lathe([(0, .0135), (.028, .0125), (.032, .0004)], (np.cos(a) * .138, np.sin(a) * .138, f * .425), (0, 0, 1), 6, CHROME, sharp=(1,)) for a in (np.arange(10) * PI / 5 if d0 else ())]; [M.lathe([(0, .0075), (.006, .0070), (.0065, .0004)], (np.cos(a) * .066, np.sin(a) * .066, f * 1.115), (0, 0, 1), 6, PLASTIC) for a in (np.arange(6) * PI / 3 if d0 else ())]
V['camion'] = (dict(coques=camion_coques(), outils=lambda e: dict(ca=[arche(2.45, .595, 1.5, .66)]), details=camion_details, ancrer=0, coins=(12, 78)), [('r_camion', r_camion, dict(r=.50, w=.30, rim=.290, k=36, bord=METAL, filet=None, moyeu=None, flanc=PNEU))])
if __name__ == '__main__': lancer(V)
