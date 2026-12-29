# La Salamandre : engin à vis. Deux grandes vis à la place des roues, coque de ferraille rivetée, chaudière en cuivre, deux leviers.
# "blender" -b --python tools/vehicles/salamandre.py -- salamandre v 1   (v : modèle proche, 1 : modèle léger, +vis : une seule pièce)
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rato5 import *
from tolerie import _b
VX, VY, VZ = 0., .50, .88 # axe des vis
RF, HF, PAS = .335, .165, 1.0 # fût, hauteur du filet, pas
SQ = (0., 1.36) # assise de Rato
FUT = [(-2.36, .060), (-2.24, .070), (-2.12, .110), (-1.72, .285), (-1.58, .325), (-1.45, RF), (1.35, RF), (1.52, .322), (1.70, .270), (2.18, .100), (2.28, .070), (2.36, .060)]
SC = [(-2.13, 1.42, .08, .08, .30, 3, 3), (-2.09, 1.42, .23, .28, .80, 4, 4), (-1.95, 1.42, .275, .345, .93, 4.4, 4), (-1.2, 1.42, .29, .36, .98, 4.6, 4), (.9, 1.42, .29, .36, .98, 4.6, 4), (1.6, 1.41, .23, .31, .88, 4.2, 3.6), (2.12, 1.38, .13, .20, .66, 3.2, 3), (2.40, 1.35, .05, .07, .40, 2.6, 2.6), (2.45, 1.35, .015, .02, .20, 2, 2)]
SK_ = [(-.80, 1.60, .08, .2, .50, 4, 3), (-.66, 1.60, .70, .2, .585, 4.4, 3), (-.30, 1.60, .82, .2, .61, 4.6, 3), (.22, 1.60, .81, .2, .61, 4.6, 3), (.62, 1.60, .52, .2, .595, 4.2, 3), (1.08, 1.60, .10, .2, .54, 3.4, 3), (1.12, 1.60, .05, .2, .50, 3, 3)]
@tourne
def sal_corps(H, C, G, d0):
    p = fuselage(SC, .06); u = p.u; X = [-2.13, -1.62, -1.02, -.40, .30, .95, 1.55, 2.45]; vb = .56; vo = .118; a0, a1 = u(-.78), u(1.10)
    p.fond(H, PLASTIC, -.014, 40, 16, (0, 1, vb, 1)); p.fond(H, PLASTIC, -.014, 14, 12, (0, a0, 0, vb)); p.fond(H, PLASTIC, -.014, 14, 12, (a1, 1, 0, vb)); p.fond(H, PLASTIC, -.014, 20, 10, (a0, a1, vo, vb)); p.fond(H, LEATHER, -.05, 16, 14, (a0, a1, vo, .98), True)
    for i in range(7): # tôles récupérées : quelques-unes viennent d'une autre machine
        for j, (v0, v1) in enumerate(((0, vo), (vo, .33), (.33, vb - .012), (vb + .012, 1))):
            a_, b_ = u(X[i]), u(X[i + 1]); m = PAINT2 if (i, j) in ((1, 1), (4, 2), (6, 0), (6, 1), (6, 2)) else PAINT
            if j == 0:
                if 3 <= i <= 4: continue
                if i == 2: b_ = a0
                if i == 5: a_ = a1
            if b_ - a_ < .005: continue
            p.plaque(H, a_, b_, v0, v1, m, bords=(i > 0, i < 6, v0 > 0, v1 < 1), jeu=.007, n=(max(2, int((X[i + 1] - X[i]) / .10)), 12 if j == 1 else 6))
            if j: [p.rivets(H, (a_ + .006, q), (b_ - .006, q), .085, .011) for q in ((v0 + .016, v1 - .016) if j < 3 else (v0 + .02,))]; [p.rivets(H, (q, v0 + .016), (q, v1 - .016), .085, .011) for q in ((a_ + .006,) if i else ()) + ((b_ - .006,) if i < 6 else ())]
    with T(H, CUIVRE): p.baguette(H, (.012, vb), (.985, vb), .075, .024, METAL, n=60); p.rivets(H, (.02, vb), (.975, vb), .12, .012, .030)
    # rustines soudées
    for x, v, w, h in ((-.62, .42, .16, .055), (1.22, .24, .13, .05)): p.plaque(H, u(x), u(x + w * 1.6), v - h, v + h, PAINT2 if v > .3 else PAINT, ep=.010, h=.011); p.tour(H, u(x), u(x + w * 1.6), v - h, v + h, .07, .020, h=.022, r=.008)
    # fenêtre du foyer : lueur orange derrière cinq barreaux
    if 1:
        a_, b_ = u(-1.52), u(-1.10); q = np.linspace(a_, b_, 10); P, N = p.ev(*np.meshgrid(q, np.linspace(.40, .485, 5), indexing='ij'), .014); n0 = len(H.C); p._pose(H, P, N, NEON); teinte(H, n0, .25)
        with T(H, CUIVRE): [p.baguette(H, (a_ if j < 2 else (a_, b_)[j - 2], (.395, .49)[j] if j < 2 else .395), (b_ if j < 2 else (a_, b_)[j - 2], (.395, .49)[j] if j < 2 else .49), .042, .036, METAL, .012, 14) for j in range(4)]
        for t in np.linspace(.10, .90, 8 if d0 else 4): p.baguette(H, (a_ + (b_ - a_) * t, .40), (a_ + (b_ - a_) * t, .485), .018, .022, PLASTIC, .016, 6, cap=False)
    # cabine blindée : toit et montants épais, vitrage tout autour
    c = fuselage(SK_, .04); w = c.u; vs = .46; vt = .20; x0, x1 = -.70, .30
    c.fond(H, LEATHER, -.024, 18, 12, (w(x0), w(x1 - .04), 0, vt), True); c._pose(G, *c.ev(*np.meshgrid(np.linspace(w(x0 + .02), .992, 36 if d0 else 12), np.linspace(0, .49, 22 if d0 else 8), indexing='ij'), .001), GLASS)
    c.plaque(H, 0, w(x0 + .03), 0, .5, PAINT, bords=(0, 1, 0, 0), h=.002); c.fond(H, PLASTIC, -.006, 8, 12, (0, w(x0 + .02), 0, .5)); c.plaque(H, w(x0), w(x1), 0, vt, PAINT, bords=(1, 1, 0, 1), h=.006, n=(10, 14)); c.tour(H, w(x0), w(x1), .004, vt, .10, h=.018, r=.010)
    for x, t in ((x0 + .02, .060), (-.20, .050), (x1, .065)): c.baguette(H, (w(x), vt - .01 if x < x1 else 0), (w(x), .49), t, .030, PAINT, 0., 28, cap=False); c.rivets(H, (w(x), vt + .03), (w(x), .45), .11, .008, .030)
    c.baguette(H, (w(x0), vt), (w(x1), vt), .040, .030, PAINT, 0., 20); c.baguette(H, (w(x1), .245), (.985, .275), .050, .030, PAINT, 0., 24); c.baguette(H, (w(x1 + .02), 0), (.99, 0), .046, .030, PAINT, 0., 16) # montant du milieu et arêtiers
    c.baguette(H, (w(x0), vs + .012), (.995, vs + .012), .075, .034, PAINT2, 0., 50); c.rivets(H, (w(x0 + .04), vs + .012), (.985, vs + .012), .11, .010, .034)
    with T(H, LAITON): q, n = c.ev(w(-.42), .435); H.tube([q + n * .01 + [.10, 0, 0], q + n * .06 + [.09, 0, 0], q + n * .06 + [-.09, 0, 0], q + n * .01 + [-.10, 0, 0]], .011, 8, METAL) # poignée
    # visière de tôle au-dessus du pare-brise, trappe et main courante du toit
    y = 2.425; H.bar([(x1 + .02, y - .010, .0), (x1 + .02, y - .012, .30), (x1 + .0, y - .035, .50)], .20, .016, PAINT2, (.25, 1, 0), .3); C.lathe([(-.02, .19), (.015, .19), (.028, .17), (.036, .06), (.038, .0005)], (-.22, y, 0), (0, 1, 0), 28, PAINT2, sharp=(1,))
    with T(C, LAITON): C.lathe([(-.015, .20), (.010, .212), (.018, .195)], (-.22, y, 0), (0, 1, 0), 28, METAL); C.tube(spline([(-.30, y + .025, 0), (-.29, y + .065, 0), (-.15, y + .065, 0), (-.14, y + .025, 0)], 10), .010, 7, METAL)
    H.tube(spline([(-.55, y - .02, .36), (-.54, y + .07, .37), (.10, y + .07, .37), (.12, y - .02, .36)], 20), .013, 8, CHROME)
    # chaudière en cuivre couchée derrière la cabine, manomètre, soupape
    bx, by = -1.34, 1.93
    with T(C, CUIVRE): C.lathe([(-.40, .0005), (-.395, .10), (-.35, .185), (-.28, .225), (.28, .225), (.35, .185), (.395, .10), (.40, .0005)], (bx, by, 0), (0, 0, 1), 36, METAL)
    with T(C, LAITON): [C.lathe([(q - .022, .224), (q - .018, .238), (q + .018, .238), (q + .022, .224)], (bx, by, 0), (0, 0, 1), 36, METAL, sharp=(1, 2)) for q in (-.24, 0, .24)]; [rivet(C, (bx + .238 * np.cos(a), by + .238 * np.sin(a), q), (np.cos(a), np.sin(a), 0), .009) for q in (-.24, 0, .24) for a in np.arange(-1, 9) * PI / 8] if d0 else None; C.lathe([(0, .05), (.05, .05), (.07, .065), (.09, .05), (.13, .02), (.135, .0005)], (bx, by + .22, 0), (0, 1, 0), 16, METAL, sharp=(1,))
    H.rbox((bx, by - .24, .24), (.40, .13, .07), .02, PLASTIC); cadran5(C, (bx - .20, by + .12, .12), (-.75, .6, 0), .055, d0); H.tube(spline([(bx + .10, by + .20, .12), (bx + .20, by + .27, .16), (bx + .33, by + .20, .24), (bx + .36, 1.72, .28)], 14), .016, 8, CHROME)
    # cheminées
    cx, cz = -1.72, .44
    with T(H, CUIVRE): H.tube(spline([(cx + .16, 1.84, cz - .10), (cx + .03, 1.86, cz - .03), (cx, 1.98, cz), (cx, 2.35, cz), (cx - .02, 2.62, cz), (cx - .10, 2.76, cz)], 22), .060, 16, METAL)
    H.lathe([(-.06, .095), (.0, .095), (.05, .075)], (cx, 1.74, cz), (0, 1, 0), 18, METAL); H.tube([(cx, 1.70, cz), (cx, 1.90, cz)], .062, 14, METAL)
    H.lathe([(0, .061), (.03, .074), (.055, .072), (.055, .052), (-.10, .050)], (cx - .085, 2.735, cz), (-.55, .83, 0), 18, HOT, sharp=(2, 3)); H.lathe([(-.09, .049), (-.09, .0005)], (cx - .085, 2.735, cz), (-.55, .83, 0), 12, GLOSS)
    with T(H, LAITON): [bague(H, y_, .060, .035, (cx, 0, cz), (0, 1, 0), k=18, e=1.18) for y_ in (2.02, 2.42)]
    for a in np.arange(5) * PI / 5 - .2: H.bar([(cx - .092 * np.cos(a), 2.07, cz + .092 * np.sin(a)), (cx - .092 * np.cos(a), 2.37, cz + .092 * np.sin(a))], .034, .008, PLASTIC, (np.cos(a), 0, -np.sin(a)), .3) # pare-chaleur
    H.tube([(cx + .02, 2.20, cz - .06), (bx - .10, by + .21, .24)], .012, 7, METAL)
    # ouïes du moteur sur le pont arrière
    for k in range(6 if d0 else 3): H.rbox((-1.98 + k * (.040 if d0 else .08), 1.708, 0), (.012, .030, .46), .005, GLOSS, rz(-.5))
    # marchepied au-dessus des vis
    pan(H, [(-1.95, .93), (-1.95, 1.36), (-1.80, 1.44), (1.62, 1.44), (1.82, 1.34), (1.82, .80), (1.5, .92)], xz(1.105), (0, 1, 0), .022, PAINT, .03); pan(H, [(-1.70, 1.04), (-1.70, 1.38), (1.52, 1.38), (1.52, 1.04)], xz(1.119), (0, 1, 0), .008, GRILLE, .02)
    H.bar([(-1.94, 1.095, 1.36), (-1.80, 1.095, 1.437), (1.62, 1.095, 1.437), (1.82, 1.095, 1.34)], .016, .060, PAINT2, (0, 1, 0), .3)
    for x in (-1.65, -.85, -.05, .75, 1.50): H.bar([(x, 1.085, 1.38), (x, 1.075, 1.00), (x, 1.16, .955)], .05, .022, METAL, (0, 1, .2), .3)
    # paliers des vis : bras avant forgé, carter de chaîne à l'arrière
    H.bar(spline([(1.66, 1.30, .60), (2.10, 1.17, .80), (2.40, .84, VZ), (2.44, .50, VZ)], 14), np.linspace(.20, .13, 14), np.linspace(.12, .09, 14), PAINT, (.8, .6, 0), .35); H.lathe([(-.07, .085), (-.06, .115), (.05, .115), (.075, .09), (.095, .04), (.10, .0005)], (2.42, VY, VZ), (1, 0, 0), 24, METAL, sharp=(1, 2)); H.bar([(1.98, 1.13, .56), (2.36, .74, VZ - .06)], .045, .045, METAL, (0, 0, 1), .4)
    L = [(-.13, 1.40), (.13, 1.40), (.15, .54), (.11, .40), (0, .345), (-.11, .40), (-.15, .54)]; f = lambda q: np.stack([-2.44 + (np.clip(q[:, 1], .5, 1.4) - .5) * .30, q[:, 1], VZ + q[:, 0] - (np.clip(q[:, 1], .5, 1.4) - .5) * .14], 1); pan(H, L, f, (-.96, -.28, 0), .12, PAINT, .05)
    if d0: [rivet(H, f(A([(z_ * .86, y_)]))[0] + A(-.96, -.28, 0) * .060, (-.96, -.28, 0), .010) for z_, y_ in [(s * .135, y_) for s in (-1, 1) for y_ in np.linspace(.56, 1.30, 7)] + [(.06, .40), (-.06, .40)]]
    with T(H, LAITON): H.lathe([(0, .10), (.03, .10), (.045, .085), (.06, .04), (.062, .0005)], (-2.50, VY, VZ), (-1, 0, 0), 24, METAL, sharp=(1,)); H.lathe([(0, .07), (.02, .07), (.03, .05), (.034, .0005)], (-2.29, 1.22, VZ - .10), (-.96, -.28, 0), 20, METAL, sharp=(1,))
    # quille blindée entre les vis, bouclier thermique en cuivre
    C.rbox((-.05, .93, 0), (3.5, .28, .56), .06, PAINT)
    with T(C, CUIVRE): C.rbox((-.05, .785, 0), (3.3, .016, .52), .006, METAL)
    for x in np.linspace(-1.5, 1.4, 6): C.rbox((x, .90, 0), (.05, .24, .585), .012, METAL)
    # proue : treuil, crochet, phares, dents
    C.tube([(2.02, 1.60, -.24), (2.02, 1.60, .24)], .045, 14, METAL); [C.tube([(2.02, 1.60, z - .012), (2.02, 1.60, z + .012)], .066 + .004 * (i % 2), 14, METAL) for i, z in enumerate(np.linspace(-.16, .16, 13 if d0 else 4))]; H.lathe([(0, .10), (.02, .10), (.025, .03)], (2.02, 1.60, .19), (0, 0, 1), 20, PAINT2, sharp=(1,)); H.rbox((2.02, 1.555, .245), (.14, .16, .03), .012, METAL)
    C.tube(spline([(2.06, 1.55, .02), (2.30, 1.44, .0), (2.50, 1.38, 0)], 8), .010, 6, CHROME); C.tube(spline([(2.49, 1.39, 0), (2.55, 1.36, 0), (2.57, 1.29, 0), (2.53, 1.24, 0), (2.48, 1.26, 0)], 14), .017, 9, CHROME); C.rbox((2.44, 1.375, 0), (.08, .05, .14), .015, METAL)
    projecteur5(H, (1.62, 1.86, .62), (1, -.05, .02), .115, d0); H.bar([(1.54, 1.62, .62), (1.53, 1.76, .62)], .07, .045, METAL, (1, 0, 0)); projecteur5(H, (2.30, 1.505, .30), (1, -.04, .03), .062, d0); H.rbox((2.26, 1.44, .30), (.05, .07, .05), .012, METAL)
    H.rbox((-2.135, 1.52, .62), (.04, .07, .15), .016, TAIL); H.rbox((-2.128, 1.52, .75), (.04, .07, .07), .016, TURN); H.rbox((1.76, 1.50, .845), (.09, .05, .03), .012, TURN); plaque_(C)
    # matériel de bord : pelle, bidon, caisse
    C.tube([(1.62, 1.71, -.30), (.98 + .20, 1.735, .10)], .016, 9, WOOD); C.bar([(1.60, 1.712, -.315), (1.72, 1.700, -.39), (1.80, 1.680, -.44)], [.05, .19, .13], .010, METAL, (0, 1, 0), .3)
    # poste de pilotage
    for x in (-.77, 1.06): C.rbox((x, 1.375, 0), (.022, .60, 1.72), .008, PLASTIC) # cloisons : on ne voit pas le jour par les pieds
    C.rbox((.15, 1.092, 0), (1.82, .014, 1.70), .005, PLASTIC)
    x, y = SQ; C.rbox((.15, 1.105, 0), (1.75, .03, 1.02), .01, GRILLE); C.rbox((.84, 1.585, 0), (.20, .20, 1.02), .05, PAINT2, rz(.45)); n_ = rz(-.629) @ A(-1, 0, 0); C.rbox(A(.84, 1.585, 0) + n_ * .128, (.032, .190, .94), .010, METAL, rz(-.629)) # platine des cadrans, tournée vers les yeux de Rato
    for z, r in ((-.32, .055), (-.17, .055), (0, .080), (.17, .055), (.32, .055)): cadran5(C, A(.84, 1.585, z) + n_ * .146, n_, r, d0)
    H.rbox((.46, 1.13, .22), (.16, .05, .07), .015, METAL); H.rbox((.66, 1.20, .13), (.04, .12, .10), .01, METAL, rz(-.5))
@tourne
def sal_siege(H, C, G, d0): fauteuil(C, 0, 0, .50) # à part : la verrière s'ouvre sans l'emporter
def plaque_(C): C.rbox((-2.142, 1.36, 0), (.012, .13, .50), .006, PLATE); C.rbox((-2.128, 1.36, 0), (.016, .15, .52), .006, PLASTIC)
@tourne
def sal_levier(H, C, G, d0): # pivot en (0,0,0), penché vers Rato
    C.tube([(0, 0, 0), (-.01, .22, 0), (-.045, .50, 0)], .012, 10, CHROME); C.tube([(-.030, .40, 0), (-.046, .525, 0)], .0185, 14, RUBBER); C.ball((-.050, .550, 0), .026, GLOSS, 14); C.lathe([(-.03, .025), (.03, .025)], (0, 0, 0), (0, 0, 1), 14, METAL)
    with T(C, LAITON): C.lathe([(0, .020), (.012, .022), (.02, .016)], (-.028, .385, 0), (-.13, 1, 0), 14, METAL)
def sal_vis(h): # vis droite (h=1) ou gauche (-1), axe x, centrée ; deux filets de cuivre, crête d'acier qui rougit
    @tourne
    def f(H, C, G, d0):
        C.lathe(FUT, (0, 0, 0), (1, 0, 0), 40, PLASTIC, sharp=(3, 8)); fx, fr = A(FUT).T
        for x in (-1.45, 1.35): C.lathe([(x - .035, RF * .99), (x - .028, RF + .014), (x + .028, RF + .014), (x + .035, RF * .99)], (0, 0, 0), (1, 0, 0), 40, METAL, sharp=(1, 2)); [rivet(C, (x, (RF + .014) * np.cos(a), (RF + .014) * np.sin(a)), (0, np.cos(a), np.sin(a)), .013) for a in np.arange(20) * PI / 10] if d0 else None
        x = np.linspace(-2.02, 2.06, int(4.08 / PAS * (34 if d0 else 12))); r = np.interp(x, fx, fr); ht = np.interp(x, [-2.02, -1.92, -1.55, -1.3, 1.2, 1.5, 1.95, 2.06], [.0, .035, .115, HF, HF, .12, .035, .0])
        for d in (0, PI):
            a = h * x / PAS * 2 * PI + d; e = np.stack([0 * a, np.cos(a), np.sin(a)], 1); X_ = lambda dx, q: np.stack([x + dx, 0 * x, 0 * x], 1) + e * q[:, None]
            ba, hb = np.interp(ht, [0, HF], [.022, .062]), np.interp(ht, [0, HF], [.008, .017]); B0, C0, C1, B1 = X_(-ba, r - .012), X_(-hb, r + ht - .016), X_(hb, r + ht - .016), X_(ba, r - .012); T0, T1 = X_(-hb * .7, r + ht), X_(hb * .7, r + ht)
            for P0, P1, mat, sx in ((B0, C0, METAL, -1), (C1, B1, METAL, 1), (C0, T0, HOT, -.6), (T0, T1, HOT, 0), (T1, C1, HOT, .6)):
                P = np.stack([P0, (P0 + P1) / 2 + (0 if mat == HOT else 1) * A(-sx * .008, 0, 0), P1], 1) if mat == METAL and d0 else np.stack([P0, P1], 1); n0 = len(C.C)
                t = unit(np.gradient(P[:, 0], axis=0)); q = unit(P[:, -1] - P[:, 0]); N = np.cross(t, q); g = e * (.3 if sx else 1) + A(sx, 0, 0); N = N * np.sign((N * g).sum(1))[:, None]; N = np.repeat(N[:, None], P.shape[1], 1)
                i = len(P) // 2; fl = np.cross(P[i, 0] - P[i - 1, 0], P[i, 1] - P[i, 0]) @ N[i, 0] < 0; C.grid(P, mat, fl, N=N)
                if mat == METAL: teinte(C, n0, CUIVRE)
            for i, s in ((0, -1), (-1, 1)): o = np.stack([B0[i], C0[i], T0[i], T1[i], C1[i], B1[i]]); t = np.cross(e[i], (1, 0, 0)) * h * -s; fc = [[0, k, k + 1] for k in range(1, 5)]; c_ = np.cross(o[1] - o[0], o[2] - o[0]); t = unit(c_); C.add(o, np.repeat(t[None], 6, 0), fc, METAL); C.add(o, np.repeat(-t[None], 6, 0), [q[::-1] for q in fc], METAL)
    return f
S_ = 'v_salamandre_'
E.clear(); E['salamandre'] = ([('v_salamandre', sal_corps, 1), (S_ + 'visd', sal_vis(1), 0), (S_ + 'visg', sal_vis(-1), 0), (S_ + 'levier', sal_levier, 0), (S_ + 'siege', sal_siege, 0)],
    dict(genre='vis', l=5.10, la=2.88, h=2.80, siege=G_(*SQ, 0), main=G_(.425, 1.585, .22), pied=G_(.62, 1.16, .13), oeil=G_(.12, 2.05, 0), appuis=[G_(x, VY, s * VZ) + [.50] for x in (1.45, 0., -1.5) for s in (-1, 1)],
    pieces=[dict(n='vis0', m=S_ + 'visg', p=G_(0, VY, -VZ)), dict(n='vis1', m=S_ + 'visd', p=G_(0, VY, VZ)), dict(n='levier0', m=S_ + 'levier', p=G_(.46, 1.135, -.22)), dict(n='levier1', m=S_ + 'levier', p=G_(.46, 1.135, .22)), dict(n='siege', m=S_ + 'siege', p=G_(*SQ, 0))]))
if __name__ == '__main__': construire()
