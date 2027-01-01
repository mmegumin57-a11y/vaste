# Les cinq engins à mécanique propre : l'Échassier (marcheur), le Réacteur (sac à dos volant), Blizzard (aérotraîneau), Quadrige (char tiré par deux motos), Orbe (soucoupe).
# "blender" -b --python tools/vehicles/rato5.py -- echassier v 1   (v : modèle proche, 1 : modèle léger ; rien = tout)
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tolerie import *
E = {} # id -> (liste de pièces (nom, dessin, sol), fiche)
G_ = lambda x, y, z: [round(float(z), 4), round(float(y), 4), round(float(-x), 4)] # vers le repère Godot
rz = lambda a: rot((0, 0, 1), a)
# ---------- 1. L'Échassier : cabine rivetée, quatre pattes à deux segments, vérins, pieds larges
EY = 5.30; HX, HZ = .98, 1.02 # hanches
CUI, TIB, CHE = 2.60, 5.50, .42 # cuisse, tibia, hauteur de la cheville
ES = [(-2.02, 5.42, .10, .10, .10, 2, 2), (-1.97, 5.42, .30, .26, .34, 2.1, 2.1), (-1.80, 5.42, .55, .42, .60, 2.3, 2.4), (-1.45, 5.42, .78, .56, .82, 2.5, 2.6), (-.80, 5.42, .92, .62, .96, 2.6, 2.8), (0, 5.42, .97, .64, 1.0, 2.6, 2.8), (.80, 5.42, .95, .62, .98, 2.5, 2.8), (1.40, 5.41, .84, .57, .86, 2.35, 2.6), (1.78, 5.39, .64, .46, .67, 2.2, 2.3), (1.99, 5.37, .36, .30, .40, 2.1, 2.1), (2.06, 5.36, .10, .10, .11, 2, 2)]
def ech_corps(H, C, G, d0):
    p = fuselage(ES, .12); u = p.u; X = [-2.02, -1.55, -.95, -.35, .30, .62]; F = [.30, .92, 1.52, 1.93]; vb = .515 # vb : ceinture
    # peau intérieure sombre (arrière et ventre), vitrage à l'avant
    p.fond(H, PLASTIC, -.016, 30, 14, (0, u(.32), 0, 1)); p.fond(H, PLASTIC, -.016, 20, 8, (u(.32), 1, vb, 1)); p.fond(H, LEATHER, -.05, 14, 10, (u(-1.0), u(.32), .02, .98), True)
    p.fond(H, LEATHER, -.05, 14, 6, (u(.32), u(1.9), vb, .98), True)
    for i in range(5): # tôles : trois virures par tronçon
        for j, (a, b) in enumerate(((0, .16), (.16, .36), (.36, vb), (vb + .035, .74), (.74, 1.))):
            if i == 4 and j < 3: continue
            m = PAINT if j < 3 else PAINT2
            if j == 0: p.plaque(H, u(X[i]), u(X[i + 1]), a, b, m, bords=(1, 1, 0, 1), jeu=.006); p.rivets(H, (u(X[i] + .03), b - .012), (u(X[i + 1] - .03), b - .012), .085)
            elif j == 4: p.plaque(H, u(X[i]), u(X[i + 1]), a, b, m, bords=(1, 1, 1, 0), jeu=.006)
            else: p.plaque(H, u(X[i]), u(X[i + 1]), a, b, m, jeu=.006); p.rivets(H, (u(X[i] + .03), a + .012), (u(X[i + 1] - .03), a + .012), .085); p.rivets(H, (u(X[i] + .03), b - .012), (u(X[i + 1] - .03), b - .012), .085)
            for x in (X[i] + .035, X[i + 1] - .035): p.rivets(H, (u(x), a + .01), (u(x), b - .01), .085)
    for i, (x0, x1) in enumerate(((.62, 1.25), (1.25, 1.72), (1.72, 2.06))): # menton
        for a, b in ((vb + .035, .74), (.74, 1.)): p.plaque(H, u(x0), u(x1), a, b, PAINT2, bords=(1, i < 2, 1, b < 1), jeu=.006); p.rivets(H, (u(x0 + .03), a + .014), (u(x1 - .02), a + .014), .085); p.rivets(H, (u(x0 + .03), a + .01), (u(x0 + .03), b - .01), .085)
    with T(H, LAITON): # ceinture et arceaux
        p.baguette(H, (.004, vb + .018), (.996, vb + .018), .085, .030, METAL, n=60); p.rivets(H, (.01, vb + .018), (.99, vb + .018), .12, .011, .034)
        for x in (-.95, .30): p.baguette(H, (u(x), 0), (u(x), vb), .055, .022, METAL, n=26, cap=False)
    # verrière : montants laiton, panneaux de verre épais
    V = [.30, .80, 1.24, 1.62]; W = [0, .17, .34, vb]
    p._pose(G, *p.ev(*np.meshgrid(np.linspace(u(.32), .998, 26 if d0 else 9), np.linspace(0, vb, 14 if d0 else 6), indexing='ij'), .002), GLASS)
    with T(H, LAITON):
        for x in V[1:]: p.baguette(H, (u(x), 0), (u(x), vb), .034, .026, METAL, 0., 26, cap=False)
        for w in W[1:3]: p.baguette(H, (u(.32), w), (.985, w), .030, .026, METAL, 0., 34)
        for x in V[1:]: p.rivets(H, (u(x), .02), (u(x), vb - .02), .16, .007, .018)
        C.lathe([(-.05, .13), (.0, .125), (.022, .08), (.028, .0005)], (2.045, 5.36, 0), (1, 0, 0), 24, METAL)
    # hublot latéral
    c, n = p.ev(u(-.02), .27); 
    with T(H, LAITON): H.lathe([(-.01, .20), (.035, .20), (.045, .185), (.035, .145), (.012, .140)], c, n, 28, METAL, sharp=(1,)); [rivet(H, c + n * .038 + .172 * (np.cos(a) * _b(n)[0] + np.sin(a) * _b(n)[1]), n, .011) for a in np.arange(10) * PI / 5] if d0 else None
    H.lathe([(.014, .142), (.026, .08), (.030, .0005)], c, n, 24, GLASS)
    # porte arrière droite : contour, poignée, charnières
    c, n = p.ev(u(-1.22), .26); H.bar([c + n * .02 + [.12, 0, 0], c + n * .045 + [.10, 0, 0], c + n * .045 + [-.10, 0, 0], c + n * .02 + [-.12, 0, 0]], .022, .018, METAL, n)
    # volets moteur sur le flanc arrière
    for k in range(6 if d0 else 3): x = -1.50 + k * (.075 if d0 else .15); P, N = p.ligne((u(x), .62), (u(x), .70), 6, .016); H.bar(P, .050, .016, GLOSS, unit(N + A(.8, 0, 0)), .3)
    # tourelles de hanche : socle, tambour, couronne boulonnée
    for sx in (-1, 1):
        c = A(sx * HX, EY, .80); H.rbox(c + [0, 0, -.02], (.60, .46, .34), .05, PAINT2); H.lathe([(-.34, .27), (-.30, .30), (.22, .30), (.26, .27)], c + [0, 0, .22], (0, 1, 0), 30, PAINT, sharp=(1, 2))
        with T(H, LAITON): [H.lathe([(y - .025, .305), (y - .018, .325), (y + .018, .325), (y + .025, .305)], c + [0, 0, .22], (0, 1, 0), 30, METAL, sharp=(1, 2)) for y in (-.27, .19)]; H.lathe([(.26, .20), (.30, .19), (.33, .12), (.34, .0005)], c + [0, 0, .22], (0, 1, 0), 24, METAL)
        if d0: [rivet(H, c + [.285 * np.cos(a), .262, .22 + .285 * np.sin(a)], (0, 1, 0), .013) for a in np.arange(12) * PI / 6]
        H.bar([c + [-.22, -.16, -.12], c + [-.10, -.34, -.34]], .08, .05, METAL, (1, 0, 0)); H.bar([c + [.22, -.16, -.12], c + [.10, -.34, -.34]], .08, .05, METAL, (1, 0, 0))
    # toit : trappe, volant, périscope, évents, main courante, échappements
    y = 6.375; C.lathe([(-.03, .30), (.02, .30), (.04, .27), (.055, .12), (.058, .0005)], (-.62, y, 0), (0, 1, 0), 32, PAINT2, sharp=(1,))
    with T(C, LAITON): C.lathe([(-.02, .315), (.012, .335), (.022, .31)], (-.62, y, 0), (0, 1, 0), 32, METAL); volant5(C, (-.62, y + .12, 0), (0, 1, 0), .13); C.tube([(-.62, y + .04, 0), (-.62, y + .13, 0)], .018, 8, METAL)
    C.tube(spline([(-.08, 6.33, .30), (-.08, 6.95, .30), (-.065, 7.05, .30), (.02, 7.09, .30), (.12, 7.09, .30)], 18), .045, 14, PAINT2); C.lathe([(-.02, .062), (.06, .066), (.07, .055)], (.12, 7.09, .30), (1, 0, 0), 18, METAL); C.lathe([(.055, .055), (.062, .0005)], (.12, 7.09, .30), (1, 0, 0), 14, GLASS)
    with T(C, LAITON): [C.lathe([(-.03, .05), (-.025, .062), (.025, .062), (.03, .05)], (-.08, y_, .30), (0, 1, 0), 16, METAL, sharp=(1, 2)) for y_ in (6.42, 6.70)]
    H.tube(spline([(-1.70, 5.70, .38), (-1.98, 5.76, .42), (-2.13, 5.92, .42), (-2.15, 6.30, .42), (-2.20, 6.62, .43)], 20), .062, 14, HOT); H.tube([(-2.147, 6.05, .42), (-2.155, 6.40, .422)], .080, 14, METAL)
    with T(H, CUIVRE): [H.lathe([(-.02, .066), (-.015, .076), (.015, .076), (.02, .066)], c_, a_, 14, METAL, sharp=(1, 2)) for c_, a_ in (((-1.90, 5.745, .41), (1, -.2, 0)), ((-2.15, 6.0, .42), (0, 1, 0)))]
    H.tube(spline([(-1.30, 6.17, .52), (-1.30, 6.30, .55), (-1.20, 6.33, .56), (-.45, 6.37, .58), (-.35, 6.33, .57), (-.35, 6.22, .55)], 20), .014, 7, CHROME)
    # réservoirs arrière, durites, feux
    H.lathe([(-.42, .0005), (-.41, .06), (-.37, .115), (.37, .115), (.41, .06), (.42, .0005)], (-1.30, 4.83, .42), (1, 0, 0), 20, PAINT)
    with T(H, LAITON): [H.lathe([(x - .02, .118), (x - .015, .126), (x + .015, .126), (x + .02, .118)], (-1.30, 4.83, .42), (1, 0, 0), 20, METAL, sharp=(1, 2)) for x in (-.24, .24)]
    H.tube(spline([(-.88, 4.83, .42), (-.70, 4.80, .44), (-.60, 4.86, .50), (-.98, 5.0, .75)], 14), .016, 7, RUBBER); H.rbox((-1.995, 5.40, .24), (.06, .07, .13), .02, TAIL); H.rbox((-1.90, 5.40, .47), (.06, .06, .10), .018, TURN)
    # projecteurs sous le menton, corne
    projecteur5(H, (1.90, 5.02, .33), (1, -.12, .05), .105, d0); H.bar([(1.62, 5.02, .33), (1.80, 5.02, .33)], .05, .05, METAL, (0, 1, 0)); projecteur5(C, (.35, 4.70, 0), (.5, -1, 0), .12, d0)
    # plancher et poste de pilotage
    C.rbox((.32, 4.92, 0), (1.80, .04, .98), .01, GRILLE); C.rbox((.12, 5.10, 0), (.50, .16, .50), .05, LEATHER); C.rbox((.10, 5.00, 0), (.44, .10, .44), .02, METAL); C.rbox((-.17, 5.44, 0), (.13, .62, .48), .05, LEATHER, rz(.12)); C.rbox((-.23, 5.80, 0), (.10, .16, .28), .04, LEATHER, rz(.12))
    with T(C, LAITON): C.rbox((-.255, 5.44, 0), (.03, .58, .40), .01, METAL, rz(.12))
    C.bar([(1.18, 4.92, 0), (1.10, 5.28, 0)], .34, .10, PAINT2, (1, .2, 0)); C.rbox((1.06, 5.36, 0), (.20, .14, .92), .04, PAINT2, rz(.45)); n_ = rz(.45) @ A(-1, .55, 0)
    for z, r in ((-.33, .055), (-.19, .055), (0, .075), (.19, .055), (.33, .055)): cadran5(C, A(.985, 5.42, z), n_, r, d0)
    H.tube([(.70, 4.92, .32), (.62, 5.30, .30)], .014, 8, CHROME); H.ball((.62, 5.325, .30), .032, LEATHER, 12); H.rbox((.70, 4.93, .32), (.16, .04, .08), .01, METAL); H.rbox((.95, 4.965, .15), (.05, .11, .11), .01, METAL, rz(-.5))
    # échelle pliée sous le ventre
    H.bar([(-.55, 4.735, .16), (.75, 4.735, .16)], .035, .022, METAL, (0, 1, 0)); [C.bar([(x, 4.735, -.16), (x, 4.735, .16)], .020, .020, METAL, (0, 1, 0)) for x in np.linspace(-.45, .65, 6 if d0 else 3)]
from tolerie import _b
def fut(M, P, w, t, mat, rang=True): # poutre en caisson rivetée, le long de x
    M.bar(P, w, t, mat, (0, 1, 0), .22); P = A(P)
    if DET[0] > .5 and rang:
        for a, b, wa, wb, ta, tb in zip(P[:-1], P[1:], w[:-1], w[1:], t[:-1], t[1:]):
            m = max(1, int(np.linalg.norm(b - a) / .13)); q = (np.arange(m) + .5) / m
            for k in q:
                c = mix(a, b, k); dz, dy = mix(wa, wb, k) / 2, mix(ta, tb, k) / 2; [rivet(M, c + [0, sy * (dy - .035), s * (dz)], (0, 0, s), .010) for s in (-1, 1) for sy in (-1, 1)]
def tambour(M, c, r, l, d0, mat=METAL, t=LAITON): # articulation : axe suivant z
    with T(M, t): M.lathe([(-l / 2 - .03, .0005), (-l / 2 - .028, r * .42), (-l / 2, r * .5), (-l / 2, r * .92), (-l / 2 + .02, r), (l / 2 - .02, r), (l / 2, r * .92), (l / 2, r * .5), (l / 2 + .028, r * .42), (l / 2 + .03, .0005)], c, (0, 0, 1), 30, mat, sharp=(2, 3, 6, 7)); [rivet(M, A(c) + [r * .72 * np.cos(a), r * .72 * np.sin(a), s * l / 2], (0, 0, s), .013) for a in np.arange(8) * PI / 4 for s in (-1, 1)] if d0 else None
def ech_hanche(H, C, G, d0): # chape qui tourne sur la tourelle ; -y : console du vérin ; x : vers la patte
    C.lathe([(-.33, .24), (-.27, .27), (-.06, .27), (0, .23)], (0, .02, 0), (0, 1, 0), 28, METAL); H.bar([(-.05, 0, .19), (.18, 0, .19), (.30, 0, .19)], [.30, .28, .22], .055, PAINT2, (0, 0, 1), .4); H.bar([(.02, -.10, .10), (.10, -.52, .10), (.16, -.62, .10)], [.22, .13, .10], .035, METAL, (0, 0, 1), .4); C.lathe([(-.15, .03), (.15, .03)], (.13, -.58, 0), (0, 0, 1), 12, CHROME); C.lathe([(-.24, .055), (.24, .055)], (.22, 0, 0), (0, 0, 1), 16, CHROME)
def ech_cuisse(H, C, G, d0): # axe de hanche en (0,0,0), genou en (CUI,0,0)
    fut(C, [(.16, 0, 0), (.55, .03, 0), (1.40, .04, 0), (2.20, .02, 0), (CUI - .12, 0, 0)], [.24, .26, .22, .18, .16], [.26, .40, .34, .26, .20], PAINT); tambour(C, (0, 0, 0), .19, .28, d0); H.bar([(CUI - .45, 0, .105), (CUI - .20, 0, .125), (CUI + .06, 0, .125)], [.20, .24, .22], .035, PAINT2, (0, 0, 1), .4); tambour(H, (CUI, 0, .165), .15, .06, d0)
    C.bar([(.78, .225, 0), (1.95, .195, 0)], .10, .03, PAINT2, (0, 1, 0), .4)
    H.bar([(.40, -.13, .07), (.45, -.31, .07)], [.16, .09], .03, METAL, (0, 0, 1), .4); C.lathe([(-.10, .026), (.10, .026)], (.45, -.29, 0), (0, 0, 1), 12, CHROME) # attache du vérin de hanche
    H.bar([(.90, -.14, .08), (.95, -.31, .08)], [.18, .10], .03, METAL, (0, 0, 1), .4); C.lathe([(-.11, .026), (.11, .026)], (.95, -.29, 0), (0, 0, 1), 12, CHROME) # attache du vérin de genou
    if d0:
        for z in (.055, -.02): C.tube(spline([(.18, .10, .13 + z * .2), (.42, .24 + z, .14), (1.0, .245 + z * .3, .11), (1.9, .19 + z * .3, .10), (2.35, .17 + z, .12), (2.62, .10 + z, .10)], 26), .014, 6, RUBBER, False)
        with T(C, LAITON): [C.rbox((x, y_, .118), (.05, .10, .02), .006, METAL) for x, y_ in ((.95, .22), (1.85, .185))]
def ech_tibia(H, C, G, d0): # genou en (0,0,0), cheville en (TIB,0,0) ; +y : devant du tibia, côté vérin
    fut(C, [(-.10, 0, 0), (.30, .02, 0), (1.2, .03, 0), (2.5, .01, 0), (3.1, 0, 0)], [.15, .17, .16, .14, .13], [.22, .34, .30, .22, .17], PAINT); tambour(C, (0, 0, 0), .165, .20, d0)
    H.bar([(.40, .12, .06), (.60, .30, .06)], [.24, .09], .028, METAL, (0, 0, 1), .4); C.lathe([(-.09, .026), (.09, .026)], (.60, .28, 0), (0, 0, 1), 12, CHROME)
    C.tube([(3.0, 0, 0), (4.72, 0, 0)], .062, 16, CHROME); C.tube([(4.66, 0, 0), (TIB - .16, 0, 0)], [.085, .070], 16, PAINT2)
    with T(C, LAITON): [C.lathe([(-.05, .075), (-.045, .098), (.045, .098), (.05, .075)], (x, 0, 0), (1, 0, 0), 20, METAL, sharp=(1, 2)) for x in (3.12, 4.68)]
    C.bar([(1.0, -.135, 0), (2.9, -.098, 0)], .07, .02, PAINT2, (0, 1, 0), .4); C.tube(spline([(.05, .05, .10), (.35, .0, .115), (1.6, 0, .098), (3.0, .01, .085), (3.3, .05, .085), (4.6, .05, .092), (5.2, .02, .09)], 30), .012, 6, RUBBER, False) if d0 else None
    with T(C, CUIVRE): C.ball((TIB, 0, 0), .115, METAL, 18)
def ech_pied(H, C, G, d0): # semelle en y=0, cheville en (0,CHE,0)
    C.lathe([(.0, .40), (.02, .46), (.075, .47), (.10, .44), (.16, .30), (.26, .17), (.33, .15)], (0, 0, 0), (0, 1, 0), 40, PAINT2, sharp=(1, 2)); C.lathe([(0, .40), (.0, .0005)], (0, 0, 0), (0, 1, 0), 24, RUBBER); C.lathe([(.32, .15), (.36, .165), (.42, .16), (.46, .13)], (0, 0, 0), (0, 1, 0), 26, METAL)
    with T(C, LAITON): C.lathe([(.085, .455), (.092, .475), (.118, .455), (.118, .42)], (0, 0, 0), (0, 1, 0), 40, METAL)
    for a in np.arange(5) * 2 * PI / 5: d = A(np.cos(a), 0, np.sin(a)); C.bar([d * .20 + [0, .24, 0], d * .38 + [0, .115, 0], d * .54 + [0, .055, 0], d * .62 + [0, .02, 0]], [.09, .11, .12, .08], [.10, .08, .07, .03], METAL, (0, 1, 0), .4); rivet(C, d * .30 + [0, .215, 0], d + [0, 1.4, 0], .018) if d0 else None
def fut_verin(L, r): # corps de vérin : attache en (0,0,0), sort en x
    def f(H, C, G, d0):
        C.lathe([(-.045, .024), (-.04, .045), (.04, .045), (.045, .024)], (0, 0, 0), (0, 0, 1), 16, METAL, sharp=(1, 2)); C.tube([(.02, 0, 0), (.12, 0, 0)], r * .6, 10, METAL); C.lathe([(.09, r * .55), (.11, r), (L - .03, r), (L, r * .8), (L + .005, r * .4)], (0, 0, 0), (1, 0, 0), 18, PAINT2, sharp=(1, 2))
        with T(C, LAITON): C.lathe([(L - .10, r * 1.02), (L - .095, r * 1.16), (L - .03, r * 1.16), (L - .02, r * .9)], (0, 0, 0), (1, 0, 0), 18, METAL, sharp=(1, 2))
        C.tube(spline([(.16, r, 0), (.18, r * 1.7, 0), (.30, r * 1.8, 0), (L - .3, r * 1.8, 0), (L - .18, r * 1.6, 0), (L - .16, r, 0)], 16), .010, 6, METAL, False) if d0 else None
    return f
def tige_verin(L, r):
    def f(H, C, G, d0): C.lathe([(-.045, .024), (-.04, .042), (.04, .042), (.045, .024)], (0, 0, 0), (0, 0, 1), 16, METAL, sharp=(1, 2)); C.tube([(.03, 0, 0), (L, 0, 0)], r, 12, CHROME)
    return f
P_ = 'v_echassier_'
E['echassier'] = ([('v_echassier', ech_corps, 0), (P_ + 'hanche', ech_hanche, 0), (P_ + 'cuisse', ech_cuisse, 0), (P_ + 'tibia', ech_tibia, 0), (P_ + 'pied', ech_pied, 0), (P_ + 'vg', fut_verin(1.02, .060), 0), (P_ + 'tg', tige_verin(1.02, .036), 0), (P_ + 'vh', fut_verin(.46, .055), 0), (P_ + 'th', tige_verin(.48, .034), 0)],
    dict(genre='marcheur', l=4.2, la=2.9, h=7.0, siege=G_(.13, 5.20, 0), main=G_(.62, 5.33, .30), pied=G_(.92, 4.99, .15), oeil=G_(.42, 5.98, 0), hanche=[HX, EY, HZ], cotes=[CUI, TIB, CHE], pieces=[dict(n='%s%d' % (n, k), m=P_ + n, p=[(-1, 1, -1, 1)[k] * HZ, EY, (-1, -1, 1, 1)[k] * HX]) for k in range(4) for n in ('hanche', 'cuisse', 'tibia', 'pied', 'vg', 'tg', 'vh', 'th')]))
# ---------- outils communs aux engins suivants
_lathe = Mesh.lathe; SENS = [False]
def _lathe5(s, prof, c, ax, k, mat, sharp=(), brut=False, **q): # remet le profil dans le bon sens (faces vers l'extérieur) ; brut : paroi vue de l'intérieur
    if SENS[0] and not brut:
        x, r_ = A(prof).T; X, Y = np.r_[x[0], x, x[-1]], np.r_[0, r_, 0]
        if (X * np.roll(Y, -1) - np.roll(X, -1) * Y).sum() > 1e-9: prof, sharp = list(prof)[::-1], tuple(sorted(len(prof) - 1 - i for i in sharp))
    return _lathe(s, prof, c, ax, k, mat, sharp=sharp, **q)
Mesh.lathe = _lathe5
def tourne(f): # pièce dont les profils sont orientés automatiquement
    def g(*a):
        SENS[0] = True
        try: f(*a)
        finally: SENS[0] = False
    return g
from forge2 import yx, xz
pan = lambda M, L, f, nr, ep, mat, r=.02, **k: tole_plate(M, L, f, nr, ep, mat, r, **k)
def bague(M, x, r, l, c, ax, mat=METAL, k=20, e=1.12): M.lathe([(x - l / 2, r * .98), (x - l / 2 * .8, r * e), (x + l / 2 * .8, r * e), (x + l / 2, r * .98)], c, ax, k, mat, sharp=(1, 2)) # collier
def cylindre(M, c, ax, r, h, d0, n=6, mat=METAL): # cylindre à ailettes et culasse
    p = [(0, r * .62)]
    for i in range(n if d0 else 2): y = h * (.10 + .66 * i / (n if d0 else 2)); e = h * .66 / (n if d0 else 2); p += [(y, r * .64), (y + e * .10, r), (y + e * .42, r), (y + e * .52, r * .64)]
    M.lathe(p + [(h * .80, r * .66), (h * .81, r * .92), (h * .94, r * .88), (h, r * .5), (h * 1.01, .0005)], c, ax, 14, mat, sharp=(1,))
def fauteuil(C, x, y, w=.46, mat=LEATHER, inc=.14): # assise en (x, y), dossier derrière
    C.rbox((x + .02, y - .07, 0), (.48, .13, w), .05, mat, rz(.08)); C.rbox((x - .27, y + .26, 0), (.12, .62, w), .05, mat, rz(inc)); C.rbox((x - .35, y + .62, 0), (.09, .15, w * .58), .04, mat, rz(inc)); C.rbox((x + .02, y - .17, 0), (.40, .09, w * .8), .02, METAL)
    with T(C, LAITON): C.rbox((x - .345, y + .25, 0), (.022, .58, w * .84), .008, METAL, rz(inc))
# ---------- 2. Blizzard : coque rivetée, cabine vitrée, trois skis, moteur d'avion et hélice en cage
BH = [(-2.05, .82, .07, .07, .10, 2, 2), (-1.98, .81, .19, .20, .40, 2.4, 2.4), (-1.2, .78, .30, .32, .66, 2.6, 2.6), (0, .78, .32, .34, .74, 2.6, 2.6), (1.1, .78, .29, .32, .65, 2.5, 2.4), (1.85, .79, .20, .24, .42, 2.3, 2.2), (2.30, .81, .10, .12, .19, 2.1, 2.1), (2.42, .82, .03, .03, .04, 2, 2)]
BC = [(-1.38, 1.0, .10, .2, .34, 2.6, 2.4), (-1.0, 1.0, .46, .2, .47, 2.9, 2.4), (-.40, 1.0, .82, .2, .53, 3.1, 2.4), (.15, 1.0, .80, .2, .53, 3.1, 2.4), (.62, 1.0, .46, .2, .49, 2.8, 2.4), (1.08, 1.0, .06, .2, .38, 2.4, 2.4)]
HY, HXB = 2.0, -2.42; SK = [(1.72, 0.), (-.95, 1.15)] # axe de l'hélice ; skis (x, z)
def bli_corps(H, C, G, d0):
    p = fuselage(BH, .10); u = p.u; X = [-2.05, -1.45, -.80, -.15, .50, 1.05, 1.62, 2.42]; vb = .475; vo = .205
    p.fond(H, PLASTIC, -.014, 34, 16, (0, 1, vb, 1)); p.fond(H, PLASTIC, -.014, 12, 8, (0, u(-1.15), 0, vb)); p.fond(H, PLASTIC, -.014, 14, 8, (u(.95), 1, 0, vb)); p.fond(H, PLASTIC, -.014, 16, 6, (u(-1.15), u(.95), vo, vb)); p.fond(H, LEATHER, -.05, 14, 10, (u(-1.1), u(1.0), vo, .98), True)
    for i in range(7):
        a_, b_ = u(X[i]), u(X[i + 1]); bo = (i > 0, i < 6)
        for v0, v1, m in ((0, vo, PAINT), (vo, .34, PAINT), (.34, vb - .014, PAINT), (vb + .014, .74, PAINT2), (.74, 1, PAINT2)):
            if v0 == 0 and 1 <= i <= 4:
                if i == 1: b_c = u(-1.20); p.plaque(H, a_, b_c, 0, vo, m, bords=(1, 1, 0, 1), jeu=.006)
                continue
            p.plaque(H, a_, b_, v0, v1, m, bords=bo + (v0 > 0, v1 < 1), jeu=.006)
            if v0 > 0: p.rivets(H, (a_ + .008, v0 + .012), (b_ - .008, v0 + .012), .08)
            [p.rivets(H, (q, v0 + .014), (q, v1 - .014), .08) for q in ((a_ + .008,) if i else ()) + ((b_ - .008,) if i < 6 else ())]
    p.baguette(H, (.004, vb), (.965, vb), .045, .020, CHROME, n=60)
    # cabine : pavillon et arrière en tôle, vitrage épais, montants peints
    c = fuselage(BC, .06); w = c.u; vs = .455
    c.fond(H, LEATHER, -.022, 20, 10, (0, w(.12), 0, vs), True); c._pose(G, *c.ev(*np.meshgrid(np.linspace(w(-.98), .995, 34 if d0 else 12), np.linspace(0, .49, 16 if d0 else 7), indexing='ij'), .001), GLASS)
    c.fond(H, PLASTIC, -.006, 8, 10, (0, w(-.98), 0, .5)); c.plaque(H, 0, w(-.95), 0, .5, PAINT, bords=(0, 1, 0, 0), h=.002); c.plaque(H, w(-.98), w(.13), 0, .165, PAINT, bords=(1, 1, 0, 1), h=.004); c.tour(H, w(-.98), w(.13), .004, .165, .09, h=.016)
    for x in (-.96, -.36, .16): c.baguette(H, (w(x), .15 if x < 0 else 0), (w(x), .49), .050 if x != -.36 else .034, .022, PAINT, 0., 20, cap=False); c.rivets(H, (w(x), .19), (w(x), .45), .09, .006, .020)
    c.baguette(H, (w(-.98), vs + .015), (.995, vs + .015), .060, .024, PAINT, 0., 44); c.baguette(H, (w(-.96), .165), (w(.17), .165), .026, .022, PAINT, 0., 20); c.baguette(H, (w(.16), .235), (.985, .235), .030, .022, PAINT, 0., 20)
    with T(H, LAITON): c.rivets(H, (w(-.94), vs + .015), (.98, vs + .015), .10, .008, .022)
    q, n = c.ev(w(-.42), .40); H.bar([q + n * .012 + [.05, -.0, 0], q + n * .04 + [.04, 0, 0], q + n * .04 + [-.05, 0, 0]], .016, .012, CHROME, n) # poignée
    q, n = c.ev(w(.30), .06); C.bar([A(.98, 1.085, .02), A(.66, 1.42, .02)], .014, .010, GLOSS, (1, .8, 0)); H.lathe([(-.01, .018), (.02, .014), (.022, .0005)], (.99, 1.08, .02), (1, .6, 0), 10, METAL) if 0 else None # essuie-glace
    # prise d'air du chauffage, bouchon, feux, phares
    q, n = p.ev(u(1.36), .10); [H.rbox(q + n * .012 + [k * .05 - .1, 0, 0], (.018, .020, .13), .006, GLOSS, rz(-.35)) for k in range(5 if d0 else 2)]
    with T(H, LAITON): q, n = p.ev(u(-1.36), .30); H.lathe([(0, .055), (.018, .055), (.026, .045), (.030, .0005)], q, n, 18, METAL, sharp=(1,))
    projecteur5(H, (1.98, 1.075, .20), (1, -.05, .03), .092, d0); H.bar([(1.92, .92, .19), (1.94, 1.00, .20)], .05, .04, METAL, (1, 0, 0)); H.rbox((-1.995, .84, .22), (.05, .055, .12), .018, TAIL); H.rbox((-1.93, .84, .345), (.05, .05, .06), .016, TURN)
    # fourreau du ski avant et bras des skis arrière
    x, z = SK[0]; C.lathe([(.40, .058), (.42, .072), (1.02, .072), (1.06, .060), (1.07, .0005)], (x, 0, 0), (0, 1, 0), 22, METAL, sharp=(1, 2)); C.lathe([(.445, .072), (.455, .125), (.50, .135), (.56, .072)], (x, 0, 0), (0, 1, 0), 22, PAINT2)
    with T(C, LAITON): bague(C, 1.02, .072, .035, (x, 0, 0), (0, 1, 0)); bague(C, .43, .070, .035, (x, 0, 0), (0, 1, 0))
    x, z = SK[1]; H.lathe([(.38, .054), (.40, .066), (.96, .066), (1.0, .055), (1.01, .0005)], (x, 0, z), (0, 1, 0), 20, PAINT, sharp=(1, 2))
    for dx in (-.24, .24): H.tube([(x + dx, .74, .66), (x + dx * .16, .84, z - .05)], [.034, .028], 12, METAL); H.tube([(x + dx, .56, .58), (x + dx * .16, .48, z - .05)], [.028, .024], 12, METAL)
    H.tube([(x, .92, .60), (x, .60, z - .04)], .016, 8, CHROME)
    with T(H, LAITON): [bague(H, y, .066, .035, (x, 0, z), (0, 1, 0)) for y in (.41, .50, .84, .95)]
    for dx, y, zz in ((-.24, .74, .68), (.24, .74, .68), (-.24, .56, .60), (.24, .56, .60)): H.rbox((x + dx, y, zz), (.11, .11, .05), .015, METAL)
    # moteur : carter, quatre rangs de cylindres cuivrés, pots, magnétos, pylône
    C.lathe([(-.62, .07), (-.58, .16), (-.50, .19), (.36, .19), (.46, .16), (.56, .09), (.58, .0005)], (-1.55, HY, 0), (-1, 0, 0), 28, PLASTIC, sharp=(2, 3)); [C.rbox((-1.55, HY + s * .185, 0), (.80, .05, .16), .015, METAL) for s in (1, -1)]
    for k in range(4):
        x = -1.23 - k * .205
        for s in (1, -1):
            d = A(0, s * .82, .57); d = unit(d)
            with T(H, CUIVRE): cylindre(H, A(x, HY, 0) + d * .15, d, .078, .34, d0)
            e = A(x, HY, 0) + d * .42; H.tube(spline([e + [0, 0, .04], e + [-.03, -.01 * s, .11], e + [-.10, -.06 * s, .15], (x - .16, HY + s * .20, .47)], 9 if d0 else 4), .021, 8, HOT)
            if d0: H.tube(spline([A(x, HY, 0) + d * .50, A(x + .03, HY, 0) + d * .54 + [0, 0, -.05], (x + .05, HY + s * .30, .02)], 7), .006, 5, RUBBER, False)
    for s in (1, -1): H.tube([(-1.32, HY + s * .20, .47), (-1.60, HY + s * .20, .475), (-2.10, HY + s * .20, .48)], .042, 14, HOT); H.lathe([(0, .043), (.03, .052), (.05, .050), (.05, .040), (.0, .036)], (-2.09, HY + s * .20, .48), (-1, 0, 0), 14, METAL, sharp=(2, 3))
    H.lathe([(-.09, .0005), (-.085, .05), (.07, .055), (.10, .03)], (-1.02, HY, .10), (1, 0, .2), 14, METAL); C.lathe([(0, .10), (.05, .115), (.13, .115), (.16, .09), (.165, .0005)], (-.985, HY, 0), (1, 0, 0), 22, PAINT, sharp=(1, 2))
    with T(C, LAITON): bague(C, .09, .115, .03, (-.985, HY, 0), (1, 0, 0), k=22)
    for a, b in (((-1.22, HY - .14, .12), (-1.05, 1.10, .34)), ((-1.88, HY - .14, .12), (-1.82, .98, .38)), ((-1.88, HY - .14, .12), (-1.22, 1.06, .36)), ((-1.22, HY - .14, .12), (-1.75, .99, .36))): H.tube([a, b], .026, 12, METAL); H.lathe([(-.01, .055), (.012, .055), (.02, .028)], b, (0, 1, 0), 12, METAL, sharp=(1,))
    # réservoir d'huile et durites
    C.lathe([(-.17, .0005), (-.165, .05), (-.13, .085), (.13, .085), (.165, .05), (.17, .0005)], (-1.55, 1.40, 0), (1, 0, 0), 18, PAINT2)
    with T(C, CUIVRE): [bague(C, y, .085, .025, (-1.55, 1.40, 0), (1, 0, 0), k=18) for y in (-.09, .09)]; [C.tube(spline([(-1.55 + s * .12, 1.48, .0), (-1.55 + s * .16, 1.62, .03), (-1.55 + s * .10, 1.82, .03)], 8), .011, 6, METAL, False) for s in (-1, 1)]
    # cage : deux cercles, barreaux, grille avant, montants des gouvernes
    R = 1.24; k = 56 if d0 else 24
    for x, r in ((-2.18, .026), (-2.66, .026)): anneau_t(C, (x, HY, 0), (1, 0, 0), R, r, k, CHROME, 8)
    for a in np.arange(12) * PI / 6: d = A(0, np.sin(a), np.cos(a)); C.tube([(-2.18, *(d * R)[1:] + [HY, 0]), (-2.66, *(d * R)[1:] + [HY, 0])], .013, 7, CHROME)
    [anneau_t(C, (-2.165 + .02 * j, HY, 0), (1, 0, 0), q, .0065, k, CHROME, 5) for j, q in enumerate((1.0, .76, .52, .30))]
    for a in np.arange(8) * PI / 4 + PI / 8: d = A(0, np.sin(a), np.cos(a)); C.tube([A(-2.10, HY, 0) + d * .22, A(-2.17, HY, 0) + d * .76, A(-2.18, HY, 0) + d * R], .009, 6, CHROME)
    for a in (PI * .5, -PI * .5): pass
    H.tube([(-1.30, HY + .19, .06), (-2.18, HY + R * .97, .30)], .015, 8, METAL); H.tube([(-1.72, .84, .56), (-2.18, HY - R * .86, R * .51)], .026, 10, METAL); H.tube([(-1.60, .74, .62), (-2.66, HY - R * .86, R * .51)], .018, 8, METAL); H.tube([(-1.78, HY, .20), (-2.18, HY + .10, R)], .013, 7, METAL)
    y = np.sqrt(R * R - .42 ** 2); H.tube([(-2.66, HY + y, .42), (-2.76, HY + y - .06, .42), (-2.76, HY - y + .06, .42), (-2.66, HY - y, .42)], .014, 8, METAL)
    # poste de pilotage
    C.rbox((-.02, .56, 0), (1.9, .03, .86), .01, GRILLE); fauteuil(C, -.15, .76); C.rbox((.76, .98, 0), (.22, .16, .82), .05, PAINT2, rz(.5)); n_ = rz(.5) @ A(-1, .55, 0)
    for z, r in ((-.26, .05), (-.13, .05), (0, .07), (.13, .05), (.26, .05)): cadran5(C, A(.675, 1.045, z), n_, r, d0)
    C.tube([(.46, .58, 0), (.44, .90, 0), (.41, 1.0, 0)], .020, 10, METAL); C.tube(spline([(.40, 1.07, -.165), (.41, 1.02, -.155), (.42, .985, -.09), (.42, .985, .09), (.41, 1.02, .155), (.40, 1.07, .165)], 18), .015, 8, LEATHER); H.tube([(.10, .62, .32), (.17, .92, .33)], .012, 8, CHROME); H.ball((.17, .94, .33), .026, GLOSS, 10); H.rbox((.66, .64, .13), (.04, .12, .10), .01, METAL, rz(-.5))
@tourne
def bli_helice(H, C, G, d0): # trois pales en bois, bout en laiton ; tourne autour de x
    C.lathe([(.24, .07), (.20, .10), (-.04, .115), (-.10, .11), (-.20, .06), (-.24, .0005)], (0, 0, 0), (1, 0, 0), 26, METAL, sharp=(1,))
    for b in np.arange(3) * 2 * PI / 3:
        R_ = rot((1, 0, 0), b)
        for r0, r1, mat, e in ((.07, .98, WOOD, 0), (.98, 1.15, METAL, .0015)):
            s = np.linspace(r0, r1, (16 if d0 else 6) if mat == WOOD else 5); c = np.interp(s, [.07, .22, .55, .85, 1.05, 1.13, 1.15], [.09, .15, .21, .19, .15, .09, .03]); th = np.interp(s, [.07, .3, 1.15], [.085, .045, .012]); tw = np.interp(s, [.07, .3, .7, 1.15], [1.15, .95, .52, .30]); a = np.linspace(0, 2 * PI, (16 if d0 else 8) + 1); P = np.stack([np.stack([c_ / 2 * np.cos(a) * np.sin(-t_) + (h_ / 2 + e) * np.sin(a) * np.cos(t_), 0 * a + s_, c_ / 2 * np.cos(a) * np.cos(t_) + (h_ / 2 + e) * np.sin(a) * np.sin(t_)], 1) for s_, c_, h_, t_ in zip(s, c, th, tw)]) @ R_.T
            n0 = len(C.C); auto(C, P, mat, P.mean(1), cv=True); teinte(C, n0, LAITON) if mat == METAL else None
def bli_gouverne(H, C, G, d0): # charnière en x=0, bord de fuite en -x
    L = [(.05, .66), (-.10, .80), (-.42, .74), (-.52, .55), (-.52, -.55), (-.42, -.74), (-.10, -.80), (.05, -.66)]; pan(C, L, yx(0), (0, 0, 1), .034, PAINT2, .05); C.tube([(0, -.84, 0), (0, .84, 0)], .022, 10, METAL)
    for y in (-.48, 0, .48): C.bar([(.05, y, 0), (-.50, y, 0)], .030, .046, PAINT2, (0, 0, 1), .3); [rivet(C, (x, y, s * .023), (0, 0, s), .007) for x in np.linspace(-.44, 0, 6) for s in (-1, 1)] if d0 else None
def bli_jambe(av):
    def f(H, C, G, d0):
        C.tube([(0, .02, 0), (0, .62 if av else .60, 0)], .046 if av else .042, 16, CHROME); H.bar([(0, .10, .062), (0, -.03, .062)], .10, .022, METAL, (0, 0, 1), .4); C.rbox((0, .11, 0), (.12, .07, .15), .02, METAL); C.lathe([(-.10, .0005), (-.10, .028), (.10, .028), (.10, .0005)], (0, 0, 0), (0, 0, 1), 14, CHROME, sharp=(1, 2))
    return f
def bli_ski(L, w):
    def f(H, C, G, d0): # articulation en (0,0,0), semelle à y = -.16
        P = spline([(-L * .52, -.138, 0), (-L * .30, -.150, 0), (0, -.150, 0), (L * .34, -.150, 0), (L * .46, -.115, 0), (L * .545, .0, 0), (L * .575, .15, 0)], 34 if d0 else 12); C.bar(P, np.interp(np.linspace(0, 1, len(P)), [0, .06, .7, .9, 1], [w * .7, w, w, w * .8, w * .42]), .022, PAINT2, (0, 1, 0), .4)
        for z in (-w * .3, w * .3): C.bar(P[1:-4] - [0, .013, 0] + [0, 0, z], .014, .014, CHROME, (0, 1, 0), .3)
        H.bar([(-.34, -.13, w * .36), (0, -.112, w * .36), (.40, -.13, w * .36)], .030, .030, METAL, (0, 1, 0), .4); C.bar(spline([(-.40, -.125, 0), (-.18, -.085, 0), (0, -.070, 0), (.18, -.085, 0), (.46, -.125, 0)], 14), .075, .022, METAL, (0, 1, 0), .3); C.bar(spline([(-.24, -.088, 0), (0, -.048, 0), (.26, -.088, 0)], 9), .070, .016, METAL, (0, 1, 0), .3)
        H.bar([(0, -.06, .030), (0, .02, .030)], .085, .018, METAL, (0, 0, 1), .4); H.ball((0, 0, .040), .030, METAL, 10)
        with T(C, LAITON): [C.rbox((x, -.122, 0), (.05, .022, w * .8), .006, METAL) for x in (-.42, .48)]
        C.tube(spline([(L * .555, .06, -w * .20), (L * .50, .13, -w * .16), (L * .50, .13, w * .16), (L * .555, .06, w * .20)], 12), .010, 6, METAL); C.tube([(.05, -.03, 0), (L * .50, .128, 0)], .005, 5, METAL, False)
        [rivet(C, (x, -.139, s * w * .42), (0, 1, 0), .008) for x in np.linspace(-L * .45, L * .30, 12) for s in (-1, 1)] if d0 else None
    return f
B_ = 'v_blizzard_'; sk = [G_(SK[0][0], .16, 0), G_(SK[1][0], .16, -SK[1][1]), G_(SK[1][0], .16, SK[1][1])]
E['blizzard'] = ([('v_blizzard', bli_corps, 1), (B_ + 'jambeav', bli_jambe(1), 0), (B_ + 'jambear', bli_jambe(0), 0), (B_ + 'skiav', bli_ski(1.75, .22), 0), (B_ + 'skiar', bli_ski(1.95, .25), 0), (B_ + 'helice', bli_helice, 0), (B_ + 'gouverne', bli_gouverne, 0)],
    dict(genre='traineau', l=5.9, la=2.6, h=3.25, siege=G_(-.15, .76, 0), main=G_(.40, 1.04, .16), pied=G_(.60, .66, .13), oeil=G_(-.02, 1.44, 0), appuis=[s + [.16] for s in sk],
    pieces=[dict(n='jambe%d' % i, m=B_ + ('jambear' if i else 'jambeav'), p=sk[i]) for i in range(3)] + [dict(n='ski%d' % i, m=B_ + ('skiar' if i else 'skiav'), p=sk[i]) for i in range(3)] + [dict(n='helice', m=B_ + 'helice', p=G_(HXB, HY, 0), r=1.15)] + [dict(n='gouverne%d' % i, m=B_ + 'gouverne', p=G_(-2.76, HY, (-.42, .42)[i])) for i in (0, 1)]))
# ---------- 3. Quadrige : char de course en bronze, timon en bois, deux motos sans pilote
QY, QR, QZ = .42, .52, .86; TIM, JOU, ECA = 2.9, .60, .60 # plancher, rayon et voie des roues ; timon, hauteur du joug, demi-écart
def bouclier(): # paroi du char : u de l'avant vers l'arrière (côté droit), v du haut vers le bas
    def f(u, v):
        t = u * 2.35; e = 2.5; pw = lambda q: np.sign(q) * np.abs(q) ** (2 / e); ha = np.interp(u, [0, .12, .30, .50, .70, .86, 1.], [1.36, 1.34, 1.20, 1.02, .98, .90, .66]); y = ha + (QY - .02 - ha) * v; ev_ = .10 * (1 - v) ** 2.2 * np.clip(1 - u * 1.8, 0, 1); x = -.10 + (.60 + ev_ + .06 * np.sin(v * PI) * np.clip(1 - u * 1.6, 0, 1)) * pw(np.cos(t)); z = (.60 + .03 * np.sin(v * PI)) * pw(np.sin(t)); return np.stack([x, y, z], -1)
    return Peau(f, lambda P: np.stack([0 * P[..., 0] - .10, P[..., 1], 0 * P[..., 0]], -1))
def qua_corps(H, C, G, d0):
    p = bouclier()
    p.fond(H, METAL, 0., 44, 14); teinte(H, len(H.C) - 1, LAITON); p.fond(H, LEATHER, -.022, 40, 12, None, True)
    q0, N0 = p.ev(np.linspace(0, 1, 60 if d0 else 18), 0.); q1, N1 = p.ev(np.linspace(0, 1, 60 if d0 else 18), 1.)
    with T(H, LAITON): # lisse roulée, plinthe, bandeaux en relief
        H.tube(np.concatenate([q0 - N0 * .011, [q0[-1] - N0[-1] * .011 + [0, -.05, 0], q1[-1] - N1[-1] * .011]]), .023, 10, METAL); H.bar(q1 - N1 * .004, .060, .030, METAL, N1, .4); p.baguette(H, (0, .20), (.985, .20), .030, .014, METAL, .0, 50, cap=False); p.baguette(H, (0, .80), (.985, .80), .030, .014, METAL, .0, 50, cap=False)
    for a, b in ((.255, .485), (.515, .735), (.765, .965)): p.plaque(H, a, b, .26, .74, PAINT, ep=.012, h=.002); p.tour(H, a, b, .26, .74, .075, .024, h=.013, r=.007)
    p.rivets(H, (.0, .10), (.96, .10), .085, .008, .001); p.rivets(H, (.0, .90), (.97, .90), .085, .008, .001)
    # soleil repoussé sur l'avant
    c, n = p.ev(0., .50); n = unit(A(n[0], n[1], 0)); y_ = unit(np.cross((0, 0, 1), n))
    p.plaque(H, 0, .225, .26, .74, PAINT, ep=.012, bords=(0, 1, 1, 1), h=.002)
    with T(C, LAITON):
        C.lathe([(.0, .118), (.030, .112), (.036, .090), (.030, .082), (.040, .060), (.060, .030), (.066, .0005)], c + n * .006, n, 34, METAL, sharp=(1,))
        for a in np.arange(16) * PI / 8:
            d = np.cos(a) * A(0, 0, 1) + np.sin(a) * y_; L = .205 if round(a / (PI / 8)) % 2 == 0 else .165; o = []
            for s in np.linspace(.105, L, 5 if d0 else 3): q = c + d * s; k = np.argmin(np.abs(0)); zz = abs(q[2]); uu = np.interp(zz, p.ev(np.linspace(0, .3, 40), .5)[0][:, 2], np.linspace(0, .3, 40)); vv = np.clip(.5 - (q[1] - c[1]) / .94, 0, 1); w, m = p.ev(uu, vv, .017); w[2] *= np.sign(q[2]) or 1; o.append(w)
            C.bar(o, np.linspace(.034, .006, len(o)), .012, METAL, n, .3)
    # plancher, essieu, ressorts, marche, main courante
    a = np.linspace(-2.2, 2.2, 40); e = 2 / 2.5; C_ = [(-.10 + .57 * np.sign(np.cos(t)) * abs(np.cos(t)) ** e, .57 * np.sign(np.sin(t)) * abs(np.sin(t)) ** e) for t in a]; pan(C, C_, xz(QY - .012), (0, 1, 0), .036, WOOD, .02)
    for z in np.linspace(-.42, .42, 5): C.bar([(-.42, QY + .010, z), (.40 - abs(z) * .2, QY + .010, z)], .13, .012, RUBBER if 0 else WOOD, (0, 1, 0), .3)
    C.bar([(-.445, QY - .012, -.54), (-.445, QY - .012, .54)], .05, .055, METAL, (0, 1, 0), .4); teinte(C, len(C.C) - 1, LAITON)
    C.bar([(0, .505, -QZ + .10), (0, .505, -.55)], .07, .07, METAL, (0, 1, 0), .4) if 0 else None
    C.bar([(0, .345, -.52), (0, .345, .52)], .075, .075, METAL, (0, 1, 0), .4); H.bar([(0, .345, .50), (0, .40, .62), (0, QR, .70), (0, QR, .78)], .070, .070, METAL, (1, 0, 0), .4); H.tube([(0, QR, .74), (0, QR, QZ + .10)], .030, 14, CHROME)
    for z in (.36,): # ressorts à lames
        for k in range(3): H.bar(spline([(-.34 + k * .08, .385 - k * .013, z), (0, .335 - k * .016 + .03, z), (.34 - k * .08, .385 - k * .013, z)], 11), .055, .011, METAL, (0, 1, 0), .3)
        H.rbox((0, .345, z), (.09, .11, .075), .01, METAL)
    # attache du timon
    C.bar([(-.30, .372, 0), (.30, .372, 0), (.52, .44, 0), (.60, .50, 0)], [.08, .08, .075, .06], .05, METAL, (0, 1, 0), .4); H.bar([(.50, .47, .045), (.65, .50, .045)], .07, .016, METAL, (0, 0, 1), .4); C.tube([(.62, .50, -.07), (.62, .50, .07)], .018, 12, CHROME)
    with T(H, LAITON): H.tube(spline([(-.29, .93, .592), (-.29, 1.06, .600), (-.22, 1.10, .602), (.04, 1.13, .595), (.12, 1.11, .585), (.135, .99, .575)], 18), .013, 8, METAL)
    # coffre à outils et feux à l'arrière
    H.rbox((-.475, .36, .38), (.04, .06, .12), .015, TAIL); H.rbox((-.475, .36, .50), (.04, .05, .07), .015, TURN); C.tube(spline([(.36, .50, -.50), (.44, .62, -.40), (.44, .62, .40), (.36, .50, .50)], 16), .010, 6, LEATHER, False) if 0 else None
def roue_fil(R, w, rim, n, laiton, disq=None, z0=.05, moy=.045, rb=.0030): # roue à rayons : axe suivant z
    def f(H, C, G, d0):
        L = lambda p, m, sh=(), k=44: C.lathe(p, (0, 0, 0), (0, 0, 1), k, m, sharp=sh); h = w / 2; t = R - rim; b = h * .72
        L([(-b, rim), (-h * .92, rim + t * .25), (-h, rim + t * .5), (-h * .88, rim + t * .76), (-h * .5, R - t * .05), (0, R), (h * .5, R - t * .05), (h * .88, rim + t * .76), (h, rim + t * .5), (h * .92, rim + t * .25), (b, rim)] if d0 else [(-b, rim), (-h, rim + t * .5), (-h * .5, R - t * .05), (h * .5, R - t * .05), (h, rim + t * .5), (b, rim)], TYRE)
        with T(C, LAITON if laiton else 0.):
            L([(b, rim + .003), (b + .005, rim - .001), (b + .003, rim - .008), (b * .75, rim - .016), (0, rim - .024), (-b * .75, rim - .016), (-b - .003, rim - .008), (-b - .005, rim - .001), (-b, rim + .003)], METAL if laiton else CHROME, (2, 6)); L([(-z0 * 1.35, .0005), (-z0 * 1.32, moy * .55), (-z0 * 1.12, moy * .7), (-z0 * 1.1, moy * 1.25), (-z0 * .85, moy * 1.25), (-z0 * .8, moy * .8), (z0 * .8, moy * .8), (z0 * .85, moy * 1.25), (z0 * 1.1, moy * 1.25), (z0 * 1.12, moy * .7), (z0 * 1.32, moy * .55), (z0 * 1.35, .0005)], METAL, (2, 3, 4, 5, 6, 7, 8, 9), 22)
        m = n if d0 else n // 2
        for i in range(m): a = i * 2 * PI / m; s = 1 if i % 2 else -1; q = a + (.42 if (i // 2) % 2 else -.42) * min(1, .12 / R * 3); C.tube([(moy * 1.1 * np.cos(q), moy * 1.1 * np.sin(q), s * z0), ((rim - .018) * np.cos(a), (rim - .018) * np.sin(a), s * .008)], rb if d0 else rb * 1.5, 5, CHROME, False)
        if disq: z, r = disq; L([(z - .003, r * .62), (z - .003, r), (z + .003, r), (z + .003, r * .62)], DISC, (1, 2), 36); [C.bar([(moy * np.cos(a), moy * np.sin(a), z0 * .9), (r * .7 * np.cos(a), r * .7 * np.sin(a), z)], .020, .005, METAL, (0, 0, 1), .3) for a in np.arange(5) * 2 * PI / 5]
    return f
def roue_char(H, C, G, d0): # grande roue : bandage, jante en bronze, dix rayons galbés en acier, moyeu à chapeau
    L = lambda p, m, sh=(), k=56: C.lathe(p, (0, 0, 0), (0, 0, 1), k, m, sharp=sh); R = QR
    L([(-.036, R - .058), (-.046, R - .036), (-.040, R - .012), (-.022, R - .001), (.022, R - .001), (.040, R - .012), (.046, R - .036), (.036, R - .058)], TYRE)
    with T(C, LAITON): L([(.036, R - .054), (.042, R - .060), (.040, R - .082), (.024, R - .094), (-.024, R - .094), (-.040, R - .082), (-.042, R - .060), (-.036, R - .054)], METAL, (1, 2, 3, 4, 5, 6)); L([(-.075, .05), (-.070, .085), (-.045, .092), (.045, .092), (.070, .085), (.085, .060), (.125, .045), (.150, .030), (.158, .0005)], METAL, (1, 2, 3, 4), 30); [rivet(C, ((R - .073) * np.cos(a), (R - .073) * np.sin(a), s * .041), (0, 0, s), .007) for a in (np.arange(20) + .5) * PI / 10 for s in (-1, 1)] if d0 else None
    for a in np.arange(10) * PI / 5: d = A(np.cos(a), np.sin(a), 0); s = np.linspace(.08, R - .088, 9 if d0 else 4); C.tube(np.outer(s, d), np.interp(s, [.08, .11, .16, .30, .38, R - .088], [.021, .024, .014, .012, .015, .021]), 10, CHROME, False)
QA = (.40, .86) # colonne de direction des motos
def qua_moto(H, C, G, d0): # sans la fourche ni les roues ; sol en y=0
    # cadre
    C.tube([(.42, .93, 0), (.36, .79, 0)], .036, 14, METAL); C.tube(spline([(.38, .84, 0), (.10, .80, 0), (-.20, .73, 0), (-.38, .60, 0)], 12), .024, 10, PLASTIC); H.tube(spline([(.37, .79, .02), (.30, .56, .075), (.22, .30, .095), (.10, .245, .10), (-.25, .245, .11), (-.36, .36, .115), (-.38, .60, .07)], 24), .017, 9, PLASTIC); H.tube([(-.10, .77, .03), (-.62, .80, .085)], .014, 8, PLASTIC); H.tube([(-.36, .42, .11), (-.58, .79, .085)], .012, 8, PLASTIC)
    # moteur bicylindre en V, carters, admission, pots
    C.rbox((-.05, .375, 0), (.42, .20, .20), .05, METAL); H.lathe([(.0, .110), (.035, .108), (.055, .085), (.060, .0005)], (.03, .375, .10), (0, 0, 1), 26, METAL, sharp=(1,)); H.lathe([(.0, .080), (.035, .078), (.048, .060), (.052, .0005)], (-.17, .385, .10), (0, 0, 1), 22, METAL, sharp=(1,))
    with T(H, LAITON): H.lathe([(.055, .050), (.066, .046), (.070, .0005)], (.03, .375, .10), (0, 0, 1), 20, METAL, sharp=(1,))
    for a in (.46, -.40):
        d = A(np.sin(a), np.cos(a), 0); cylindre(C, A(-.03, .43, 0) + d * .02, d, .088, .29, d0, 7, METAL)
        with T(H, CUIVRE): H.tube(spline([A(-.03, .43, 0) + d * .22 + [0, 0, .06], A(-.03, .43, 0) + d * .22 + [.03, -.01, .13], (.06 if a > 0 else -.14, .44, .155), (-.02 if a > 0 else -.22, .285, .150), (-.36, .270, .150)], 20 if d0 else 7), .019, 9, METAL)
    H.tube([(-.34, .272, .150), (-.42, .278, .152), (-.98, .345, .165)], [.020, .036, .038], 14, METAL); H.lathe([(0, .038), (.02, .043), (.035, .041), (.035, .030), (-.02, .026)], (-.97, .3438, .1648), (-1, .12, .02), 14, METAL, sharp=(2, 3)); H.lathe([(-.03, .026), (.03, .034), (.06, .040)], (-.03, .60, .06), (0, .1, 1), 14, METAL)
    # carénage rouge d'un seul élan : réservoir, creux, dosseret pointu
    S = [(-1.04, .985, .008, .008, .008, 2), (-.90, .955, .045, .040, .055, 2.1), (-.62, .895, .085, .065, .115, 2.3), (-.34, .845, .085, .075, .135, 2.4), (-.16, .850, .095, .085, .130, 2.4), (.05, .890, .125, .10, .150, 2.4), (.24, .915, .110, .10, .135, 2.3), (.36, .920, .060, .07, .075, 2.1), (.40, .920, .012, .012, .012, 2)]
    loft(C, S, PAINT, 48, 32, sm=.05); pf = fuselage([s[:5] + (s[5], s[5]) for s in S], .05)
    with T(H, LAITON): pf.baguette(H, (.05, .50), (.95, .50), .012, .008, METAL, .0, 40)
    with T(C, LAITON): C.lathe([(-.005, .034), (.012, .034), (.020, .026), (.022, .0005)], (.06, 1.013, 0), (0, 1, 0), 20, METAL, sharp=(1,))
    # selle retirée : tapis de cuir sanglé, comme un harnais
    q = pf.ev(*np.meshgrid(np.linspace(pf.u(-.40), pf.u(-.10), 12), np.linspace(0, .62, 12), indexing='ij'), .008); pf._pose(H, q[0], q[1], LEATHER); [pf.baguette(H, (pf.u(x), 0), (pf.u(x), .62), .022, .010, LEATHER, .008, 14, cap=False) for x in (-.385, -.115)]; pf.baguette(H, (pf.u(-.40), .62), (pf.u(-.10), .62), .020, .010, LEATHER, .006, 12)
    with T(H, LAITON): [pf.rivets(H, (pf.u(x), .06), (pf.u(x), .58), .055, .006, .014) for x in (-.385, -.115)]
    # collier d'attelage : bourrelet de cuir, attelles en laiton, anneau des rênes
    a = np.linspace(-PI / 2, PI / 2, 24 if d0 else 10); P = np.stack([.235 + .05 * np.sin(a), .80 + .235 * np.sin(a), .190 * np.cos(a) ** .8], 1); P[[0, -1], 2] = 0; H.tube(P, .034, 12, LEATHER)
    with T(H, LAITON): H.tube(P + np.stack([0 * a + .030, .020 * np.sin(a), .016 * np.cos(a)], 1), .010, 8, METAL)
    with T(C, LAITON): C.tube([(.285, 1.04, 0), (.275, 1.085, 0)], .012, 8, METAL); anneau_t(C, (.268, 1.115, 0), (1, .2, 0), .032, .008, 18, METAL)
    # rotule du joug des deux côtés
    H.bar([(.0, .60, .10), (.0, JOU, .145)], .075, .05, METAL, (1, 0, 0), .4); H.tube([(0.07, .72, .09), (.0, JOU, .14)], .014, 8, METAL)
    with T(H, LAITON): H.ball((0, JOU, .160), .040, METAL, 14)
    # bras oscillant, amortisseurs, chaîne, garde-boue, feu
    H.bar([(-.30, .335, .095), (-.52, .335, .100), (-.74, .33, .100)], [.075, .055, .060], .026, METAL, (0, 0, 1), .4); H.tube([(-.64, .36, .118), (-.56, .76, .110)], .012, 8, CHROME)
    if d0: H.tube([A(-.632, .40, .1175) + A(.0015 * k, .0072 * k, 0) + [.028 * np.cos(k * .9), 0, .028 * np.sin(k * .9)] for k in range(42)], .0055, 5, PLASTIC, False)
    H.lathe([(-.012, .030), (.012, .030), (.02, .018), (.022, .0005)], (-.72, .33, .115), (0, 0, 1), 12, METAL, sharp=(1,)); C.bar([(-.17, .44, -.125), (-.72, .395, -.105)], .012, .010, METAL, (0, 0, 1)); C.bar([(-.17, .33, -.125), (-.72, .265, -.105)], .012, .010, METAL, (0, 0, 1))
    a = np.radians(np.linspace(62, 172, 18 if d0 else 7)); P = np.stack([np.stack([-.72 + (.365 - .02 * abs(z / .07) ** 2) * np.cos(a), .33 + (.365 - .02 * abs(z / .07) ** 2) * np.sin(a), 0 * a + z], 1) for z in np.linspace(-.07, .07, 7)], 1); auto(C, P, PAINT, (-.72, .33, 0)); auto(C, (P - A(-.72, .33, 0)) * [.985, .985, .97] + A(-.72, .33, 0), PLASTIC, (-.72, .33, 0)); s_ = C.F[-1]; C.F[-1] = s_[:, ::-1]; C.N[-1] = -np.asarray(C.N[-1])
    H.tube([(-.72 + .355 * np.cos(2.0), .33 + .355 * np.sin(2.0), .065), (-.62, .80, .088)], .008, 6, METAL)
    C.lathe([(0, .030), (.02, .032), (.03, .024), (.034, .0005)], (-1.005, .93, 0), (-1, .1, 0), 16, TAIL); C.bar([(-.92, .925, 0), (-1.0, .93, 0)], .03, .02, METAL, (0, 1, 0)); H.tube(spline([(.12, .245, .11), (.10, .235, .17), (.10, .235, .22)], 6), .010, 7, METAL)
def qua_fourche(H, C, G, d0): # origine : colonne de direction ; roue en (.32, -.53)
    o = A(*QA, 0); ax = unit(A(-.43, .90, 0)); pe = unit(A(.90, .43, 0)); T_ = lambda k, e, z: ax * k + pe * e + A(0, 0, z); b = A(.32, -.53, 0); k0 = b.dot(ax); e0 = b.dot(pe)
    H.tube([T_(.12, .055, .088), T_(-.24, .055, .088)], .021, 14, CHROME); H.tube([T_(-.20, .055, .088), T_(k0 + .03, .055, .088)], [.029, .026], 14, METAL); H.bar([T_(k0 + .06, .055, .088), T_(k0, e0, .080)], .050, .024, METAL, (0, 0, 1), .4); H.lathe([(-.014, .022), (.012, .022), (.018, .0005)], b + [0, 0, .092], (0, 0, 1), 12, METAL, sharp=(1,))
    for k in (.105, -.055): C.bar([T_(k, .012, 0), T_(k, .060, 0)], .22, .030, METAL, ax, .3); C.lathe([(-.018, .030), (.018, .030)], T_(k, 0, 0), ax, 16, METAL) if 0 else None
    C.lathe([(.10, .022), (.128, .022), (.134, .0005)], (0, 0, 0), ax, 14, CHROME, sharp=(1,)); C.tube([T_(k0, e0, -.09), T_(k0, e0, .09)], .010, 8, CHROME)
    with T(H, LAITON): bague(H, -.225, .029, .03, T_(0, .055, .088), ax, k=16)
    # guidon court, poignées, levier ; phare rond
    H.tube(spline([T_(.135, .03, .0), T_(.150, .03, .06), T_(.20, .0, .14), T_(.205, -.06, .30)], 14), .011, 9, CHROME, False); H.tube([T_(.205, -.030, .215), T_(.205, -.062, .305)], .017, 10, LEATHER)
    with T(H, LAITON): H.lathe([(-.008, .017), (0, .021), (.012, .019), (.018, .0005)], T_(.205, -.062, .305), T_(0, -.36, .93), 12, METAL)
    projecteur5(C, T_(.03, .175, 0), (1, -.04, 0), .098, d0); H.bar([T_(.03, .06, .085), T_(.03, .16, .094)], .035, .008, METAL, (0, 0, 1), .3)
    with T(C, LAITON): C.lathe([(-.118, .0005), (-.112, .035), (-.055, .083), (-.05, .088)], T_(.03, .175, 0), (1, -.04, 0), 24, METAL)
    a = np.radians(np.linspace(20, 158, 20 if d0 else 7)); P = np.stack([np.stack([b[0] + (.362 - .018 * abs(z / .062) ** 2) * np.cos(a), b[1] + (.362 - .018 * abs(z / .062) ** 2) * np.sin(a), 0 * a + z], 1) for z in np.linspace(-.062, .062, 7)], 1); auto(C, P, PAINT, b); auto(C, (P - b) * [.985, .985, .97] + b, PLASTIC, b); C.F[-1] = C.F[-1][:, ::-1]; C.N[-1] = -np.asarray(C.N[-1])
    H.tube([b + [.362 * np.cos(1.35), .355 * np.sin(1.35), .058], T_(k0 + .20, .055, .080)], .007, 6, METAL)
def qua_timon(H, C, G, d0): # attache en (0,0,0), joug en (TIM,0,0)
    P = spline([(.07, 0, 0), (.5, -.035, 0), (1.4, -.05, 0), (2.3, -.03, 0), (TIM - .02, 0, 0)], 30 if d0 else 10); C.tube(P, np.interp(np.linspace(0, 1, len(P)), [0, .1, .6, 1], [.036, .046, .042, .032]), 14, WOOD); H.bar([(-.02, 0, .022), (.09, 0, .030), (.20, -.01, .036)], [.06, .06, .035], .012, METAL, (0, 0, 1), .4)
    with T(C, LAITON): [C.tube([P[i] - (P[i] - P[i - 1]) * .8, P[i] + (P[i] - P[i - 1]) * .8], np.interp(i / len(P), [0, .1, .6, 1], [.040, .051, .047, .038]), 16, METAL) for i in ([3, 10, 18, 26] if d0 else [2, 7])]
def qua_joug(H, C, G, d0): # entre les deux rotules
    P = spline([(0, .035, 0), (0, .030, .12), (0, .0, .30), (0, 0, ECA - .20)], 14); H.tube(P, np.linspace(.040, .028, 14), 12, WOOD); H.bar([(0, 0, ECA - .24), (0, 0, ECA - .165)], .05, .022, METAL, (1, 0, 0), .4)
    with T(C, LAITON): C.lathe([(-.055, .042), (-.05, .052), (.05, .052), (.055, .042)], (0, .033, 0), (0, 0, 1), 20, METAL, sharp=(1, 2)); C.lathe([(-.05, .030), (-.045, .046), (.055, .046), (.075, .030), (.08, .0005)], (0, 0, 0), (1, 0, 0), 18, METAL, sharp=(1, 2))
    with T(H, LAITON): H.lathe([(-.03, .032), (-.025, .040), (.025, .036), (.03, .030)], (0, 0, ECA - .26), (0, 0, 1), 16, METAL, sharp=(1, 2)); H.ball((0, 0, ECA - .165), .030, METAL, 12)
def qua_rene(H, C, G, d0): s = np.linspace(0, 1, 13 if d0 else 5); C.bar(np.stack([s, -.055 * np.sin(s * PI), 0 * s], 1), .020, .006, LEATHER, (0, 1, 0), .3)
Q_ = 'v_quadrige_'
E['quadrige'] = ([('v_quadrige', qua_corps, 1), (Q_ + 'moto', qua_moto, 1), (Q_ + 'fourche', qua_fourche, 0), (Q_ + 'rav', roue_fil(.33, .10, .245, 32, 1, (.058, .125), .040), 0), (Q_ + 'rar', roue_fil(.33, .13, .240, 32, 1, (.066, .115), .046), 0), (Q_ + 'timon', qua_timon, 0), (Q_ + 'joug', qua_joug, 0), (Q_ + 'rene', qua_rene, 0), ('r_quadrige', roue_char, 0)],
    dict(genre='attelage', l=5.4, la=1.9, h=1.4, siege=G_(-.06, QY + .02, 0), main=G_(.40, 1.42, .20), oeil=G_(.06, QY + 1.55, 0), attache=G_(.62, .50, 0), timon=TIM, joug=JOU, anneau=G_(.268, 1.115, 0), roues=[dict(p=[s * QZ, QR, 0.], m='r_quadrige', r=QR, w=.09, dir=0) for s in (-1, 1)],
    pieces=[dict(n='timon', m=Q_ + 'timon', p=G_(.62, .50, 0)), dict(n='joug', m=Q_ + 'joug', p=G_(.62 + TIM, JOU, 0))] + [q for i in (0, 1) for q in (dict(n='moto%d' % i, m=Q_ + 'moto', p=G_(.62 + TIM, 0, (-ECA, ECA)[i])), dict(n='fourche%d' % i, m=Q_ + 'fourche', p=G_(*QA, 0), de='moto%d' % i), dict(n='rav%d' % i, m=Q_ + 'rav', p=G_(.32, -.53, 0), de='fourche%d' % i), dict(n='rar%d' % i, m=Q_ + 'rar', p=G_(-.72, .33, 0), de='moto%d' % i), dict(n='rene%d' % i, m=Q_ + 'rene', p=G_(.4, 1.42, 0)))]))
# ---------- 4. Réacteur : deux petits réacteurs sur un bâti dorsal ; x = 0 : plan du dos ; pieds au sol quand on le pose
RZ, RX = .165, -.155
@tourne
def rea_corps(H, C, G, d0):
    c = (RX, 0, RZ); k = 34; y = (0, 1, 0)
    H.lathe([(.93, .070), (.965, .078), (.985, .090), (.978, .104), (.950, .111), (.930, .112)], c, y, k, CHROME); H.lathe([(.965, .076), (.95, .072), (.90, .076)], c, y, k, PLASTIC, brut=True); H.lathe([(.905, .078), (.906, .0005)], c, y, 20, PLASTIC); H.lathe([(.905, .024), (.935, .020), (.955, .0005)], c, y, 16, METAL)
    for a in np.arange(16 if d0 else 6) * 2 * PI / (16 if d0 else 6): d = A(np.cos(a), 0, np.sin(a)); t = A(-np.sin(a), 0, np.cos(a)); H.bar([A(c) + d * .020 + [0, .922, 0], A(c) + d * .076 + [0, .918, 0]], [.014, .026], .004, METAL, unit(t * .7 + A(0, .7, 0)), .3, False)
    H.lathe([(.926, .112), (.72, .116), (.716, .113)], c, y, k, PAINT, sharp=(1,)); H.lathe([(.712, .113), (.708, .117), (.655, .117), (.651, .113)], c, y, k, PAINT2, sharp=(1, 2)); H.lathe([(.647, .113), (.643, .116), (.48, .112), (.42, .104), (.416, .100)], c, y, k, PAINT, sharp=(1, 3)); H.lathe([(.412, .099), (.36, .092), (.355, .096), (.335, .096), (.33, .088), (.26, .078), (.235, .070)], c, y, k, METAL, sharp=(1, 2, 3, 4))
    with T(H, LAITON): bague(H, .935, .112, .018, c, y, k=k, e=1.03); bague(H, .435, .104, .020, c, y, k=k, e=1.06)
    if d0:
        for h, r in ((.90, .1125), (.735, .1155), (.63, .1155), (.50, .1125)): [rivet(H, A(c) + [r * np.cos(a), h, r * np.sin(a)], (np.cos(a), 0, np.sin(a)), .0045) for a in (np.arange(22) + .5) * 2 * PI / 22]
        for a in np.arange(9) * 2 * PI / 9: d = A(np.cos(a), 0, np.sin(a)); H.tube([A(c) + d * .094 + [0, .355, 0], A(c) + d * .106 + [0, .38, 0], A(c) + d * .103 + [0, .43, 0]], .0045, 5, METAL, False)
    with T(H, CUIVRE): H.tube(spline([(RX - .02, .40, RZ + .10), (RX - .09, .43, RZ + .085), (RX - .118, .56, RZ + .03), (RX - .118, .70, RZ), (RX - .10, .76, RZ - .05)], 16), .009, 7, METAL, False)
    # trappe de visite et prises
    H.rbox((RX - .02, .56, RZ + .113), (.10, .11, .012), .005, PAINT); [rivet(H, (RX - .02 + sx * .040, .56 + sy * .045, RZ + .120), (0, 0, 1), .004) for sx in (-1, 1) for sy in (-1, 1)] if d0 else None
    # réservoir central, bâti, coussin dorsal
    C.lathe([(.36, .0005), (.365, .035), (.40, .066), (.82, .066), (.86, .035), (.865, .0005)], (RX + .01, 0, 0), y, 24, PAINT2); C.lathe([(.86, .018), (.885, .018), (.89, .026), (.91, .026), (.915, .0005)], (RX + .01, 0, 0), y, 16, METAL, sharp=(1, 2, 3))
    with T(C, LAITON): [bague(C, h, .066, .024, (RX + .01, 0, 0), y, k=24, e=1.08) for h in (.46, .61, .76)]
    for h in (.76, .46): C.bar([(-.055, h, -.21), (-.055, h, .21)], .045, .024, METAL, (1, 0, 0), .4); H.bar([(-.055, h, .15), (RX + .10, h, RZ), (RX + .02, h, RZ)], .04, .03, METAL, (0, 1, 0), .4)
    H.tube([(-.052, .34, .10), (-.052, .86, .10)], .013, 9, METAL); C.rbox((-.028, .615, 0), (.040, .42, .25), .018, LEATHER); [C.rbox((-.006, h, 0), (.018, .095, .22), .009, LEATHER) for h in (.48, .615, .75)]; C.rbox((-.012, .39, 0), (.045, .075, .29), .018, LEATHER)
    # bras de commande : passent à l'extérieur des coudes, poignées avec gâchette
    H.tube(spline([(-.055, .47, .20), (-.02, .47, .275), (.06, .465, .315), (.20, .455, .315), (.32, .445, .285), (.365, .44, .25)], 22), .0125, 9, CHROME); H.tube([(.355, .42, .252), (.402, .505, .248)], .0175, 12, RUBBER); H.lathe([(0, .0175), (.004, .022), (.012, .022), (.018, .012), (.020, .0005)], (.402, .505, .248), (.047, .085, 0), 14, METAL, sharp=(1, 2)); H.bar([(.385, .435, .25), (.418, .455, .25), (.425, .49, .25)], .014, .007, GLOSS, (1, 0, 0), .4)
    with T(H, LAITON): bague(H, 0, .0125, .03, (-.02, .47, .275), (.6, 0, .6), k=12, e=1.5); bague(H, 0, .0125, .03, (.20, .455, .315), (1, 0, 0), k=12, e=1.5)
    H.tube([(.362, .441, .252), (.41, .405, .252), (.462, .395, .252)], .006, 7, METAL); cadran5(H, (.468, .405, .252), (-.8, .6, 0), .024, d0); # devant la poignée, loin de la main
    H.tube(spline([(-.06, .50, .19), (.0, .43, .28), (.10, .43, .318), (.24, .43, .300), (.35, .415, .255)], 16), .005, 5, RUBBER, False)
    # pieds de pose
    for x, z in ((RX - .10, RZ + .09), (.02, RZ + .02)): H.tube([(RX + (.0 if x < -.2 else .09), .40, RZ + (.095 if x < -.2 else 0)), (x, .02, z)], [.013, .010], 9, METAL); H.lathe([(0, .030), (.008, .032), (.018, .026), (.026, .010)], (x, 0, z), y, 14, RUBBER, sharp=(1,))
    C.rbox((RX - .06, .66, 0), (.07, .16, .10), .02, PLASTIC); C.lathe([(0, .012), (.012, .012), (.016, .0005)], (RX - .096, .69, 0), (-1, 0, 0), 10, TAIL)
@tourne
def rea_tuyere(H, C, G, d0): # cardan en y=0, sortie en y=-.13
    y = (0, 1, 0); C.lathe([(.04, .060), (.035, .074), (.01, .080), (-.01, .078)], (0, 0, 0), y, 28, METAL, sharp=(1,)); C.lathe([(-.018, .0005), (-.02, .058), (-.05, .060), (-.131, .053), (-.13, .058), (-.05, .069), (-.005, .077)], (0, 0, 0), y, 28, HOT, sharp=(1, 3, 4), brut=True); [C.bar([A(0, -.02, 0) + A(np.cos(a), 0, np.sin(a)) * .0765, A(0, -.125, 0) + A(np.cos(a), 0, np.sin(a)) * .0605], .018, .006, METAL, (np.cos(a), 0, np.sin(a)), .3) for a in np.arange(12) * PI / 6] if d0 else None
    with T(C, CUIVRE): bague(C, -.012, .078, .014, (0, 0, 0), y, k=28, e=1.05)
def rea_harnais(H, C, G, d0): # sangles : visible seulement quand Rato porte le sac
    P = spline([(-.012, .70, .095), (-.004, .80, .095), (.05, .855, .095), (.125, .872, .098), (.205, .845, .100), (.262, .77, .098), (.285, .66, .090), (.285, .54, .085), (.272, .44, .080)], 26 if d0 else 10); c = A(.13, .68, .095); N = unit(P - c); N[:, 2] = 0; H.bar(P, .042, .009, LEATHER, unit(N), .3)
    a = np.linspace(-2.75, 2.75, 40 if d0 else 16); P = np.stack([.135 + .152 * np.cos(a), .42 + 0 * a, .195 * np.sin(a)], 1); C.bar(P, .050, .009, LEATHER, unit((P - [.135, .42, 0]) / [.0231, 1, .038]), .3); C.bar([(.288, .62, -.09), (.297, .62, 0), (.288, .62, .09)], .030, .008, LEATHER, (1, 0, 0), .3)
    with T(C, LAITON): C.rbox((.293, .42, 0), (.016, .062, .075), .006, METAL); C.rbox((.300, .62, 0), (.012, .042, .050), .005, METAL)
    with T(H, LAITON): H.rbox((.292, .56, .086), (.010, .034, .050), .004, METAL)
R_ = 'v_reacteur_'
E['reacteur'] = ([('v_reacteur', rea_corps, 0), (R_ + 'tuyere', rea_tuyere, 0), (R_ + 'harnais', rea_harnais, 0)],
    dict(genre='jetpack', l=1.1, la=.75, h=1.0, siege=[0, 0, 0], dos=G_(0, .62, 0), main=G_(.380, .465, .25), oeil=[0, 1.52, -.12], roues=[], pieces=[dict(n='tuyere%d' % i, m=R_ + 'tuyere', p=G_(RX, .235, (-RZ, RZ)[i])) for i in (0, 1)] + [dict(n='harnais', m=R_ + 'harnais', p=[0, 0, 0])]))
# ---------- 5. Orbe : disque chromé, dôme de verre, bague de laiton, couronne de lumières, plaque de cuivre rivetée, lentille du rayon
OR = 2.60; OH = [(.95, 1.70), (1.25, 1.655), (1.70, 1.56), (2.15, 1.435), (2.48, 1.305), (2.585, 1.245), (OR, 1.215)]; OB = [(.66, .86), (1.05, .875), (1.45, .925), (1.9, 1.015), (2.3, 1.115), (2.54, 1.180), (OR, 1.205)]
def orb_peau(R): f, c, q = disque_(R, .05); p = Peau(f, lambda P: np.stack([P[..., 0] * .9, 0 * P[..., 0] + 1.2, P[..., 2] * .9], -1)); L = np.r_[0, np.cumsum(np.hypot(np.diff(q[:, 0]), np.diff(q[:, 1])))]; p.u = lambda r: float(np.interp(r, q[:, 0], L / L[-1])); return p
@tourne
def orb_corps(H, C, G, d0):
    h, b = orb_peau(OH), orb_peau(OB); u, w = h.u, b.u; h.fond(H, PLASTIC, -.010, 14, 40); b.fond(H, PLASTIC, -.010, 14, 40)
    for r0, r1, n, dec in ((1.02, 1.62, 6, 0), (1.62, 2.20, 9, 0), (2.20, 2.56, 9, 0)): # dessus : trois couronnes de tôles polies
        for i in range(n): v0, v1 = i / n, (i + 1) / n; h.plaque(H, u(r0), u(r1), v0, v1, PAINT, ep=.008, jeu=.006, bords=(1, 1, i > 0, i < n - 1), pas=.09)
        if d0:
            for r in (r0 + .035, r1 - .035): h.rivets(H, (u(r), .004), (u(r), .996), .11, .007, .008)
    for r0, r1, n in ((.70, 1.30, 6), (1.96, 2.56, 9)): # dessous ; la couronne tournante occupe l'intervalle
        for i in range(n): v0, v1 = i / n, (i + 1) / n; b.plaque(H, w(r0), w(r1), v0, v1, PAINT2 if r0 < 1 else PAINT, ep=.008, jeu=.006, bords=(1, 1, i > 0, i < n - 1), pas=.09)
        if d0: [b.rivets(H, (w(r), .004), (w(r), .996), .11, .007, .008) for r in (r0 + .035, r1 - .035)]
    with T(C, LAITON): # jonc du bord et bague du dôme
        C.lathe([(1.165, 2.555), (1.175, 2.610), (1.210, 2.632), (1.245, 2.610), (1.258, 2.555)], (0, 0, 0), (0, 1, 0), 120 if d0 else 48, METAL); C.lathe([(1.665, 1.045), (1.700, 1.060), (1.745, 1.045), (1.765, .995), (1.755, .955), (1.70, .945)], (0, 0, 0), (0, 1, 0), 80 if d0 else 32, METAL, sharp=(3, 4)); [rivet(C, (1.030 * np.cos(a), 1.752, 1.030 * np.sin(a)), (np.cos(a), 1.2, np.sin(a)), .013) for a in np.arange(24) * PI / 12] if d0 else None
    a = np.linspace(0, PI / 2, 14 if d0 else 7); t = np.linspace(0, PI, 28 if d0 else 12); f = np.stack([np.stack([.965 * np.cos(q) ** .92 * np.cos(t), 1.735 + .80 * np.sin(q) + 0 * t, .965 * np.cos(q) ** .92 * np.sin(t)], 1) for q in a]); auto(G, f, GLASS, (0, 1.7, 0)) # dôme
    with T(C, LAITON): C.lathe([(2.525, .070), (2.545, .066), (2.560, .035), (2.565, .0005)], (0, 0, 0), (0, 1, 0), 24, METAL)
    # plaque de cuivre et rustines : réparée avec les moyens du bord
    q = h.ev(*np.meshgrid(np.linspace(u(1.74), u(2.14), 8), np.linspace(.300, .395, 9), indexing='ij'), .022)
    n0 = len(H.C)
    M_ = Mesh(); h.plaque(M_, u(1.72), u(2.13), .290, .400, METAL, ep=.012, h=.010, n=(5, 7)); h.tour(M_, u(1.72), u(2.13), .290, .400, .065, .030, h=.023, r=.009); h.plaque(M_, u(1.18), u(1.44), .620, .760, METAL, ep=.010, h=.010, n=(4, 7)); h.tour(M_, u(1.18), u(1.44), .620, .760, .060, .026, h=.021, r=.008); teinte(M_, 0, CUIVRE); C.join(M_)
    M_ = Mesh(); h.plaque(M_, u(1.80), u(2.10), .560, .640, PAINT2, ep=.010, h=.010, n=(4, 5)); h.tour(M_, u(1.80), u(2.10), .560, .640, .06, .026, h=.021, r=.008); C.join(M_, True); C.tube(h.ev(np.linspace(u(1.30), u(1.70), 10), np.linspace(.34, .345, 10), .016)[0], .011, 6, RUBBER)
    # écoutilles, évents, antenne tordue
    for v in (.20, .80):
        for k in range(5 if d0 else 2): P, _ = h.ligne((u(1.86 + k * .055), v - .022), (u(1.86 + k * .055), v + .022), 7, .012); H.bar(P, .030, .012, GLOSS, _, .3)
    C.tube(spline([(-1.28, 1.64, -.42), (-1.30, 1.90, -.43), (-1.36, 2.08, -.42), (-1.34, 2.30, -.44)], 14), [.013] * 7 + [.009] * 7, 7, CHROME); C.lathe([(-.02, .05), (.01, .05), (.03, .022)], (-1.28, 1.655, -.42), (-.2, 1, 0), 16, METAL, sharp=(1,))
    with T(C, LAITON): C.ball((-1.34, 2.31, -.44), .026, METAL, 12)
    # lentille du rayon
    C.lathe([(.83, .49), (.79, .52), (.775, .60), (.80, .66), (.86, .70)], (0, 0, 0), (0, 1, 0), 60 if d0 else 24, METAL, sharp=(1, 2, 3), brut=True); C.lathe([(.80, .52), (.775, .34), (.765, .0005)], (0, 0, 0), (0, 1, 0), 48 if d0 else 20, NEON)
    with T(C, LAITON): C.lathe([(.835, .70), (.815, .725), (.845, .735), (.87, .715)], (0, 0, 0), (0, 1, 0), 60 if d0 else 24, METAL); anneau_t(C, (0, .768, 0), (0, 1, 0), .30, .008, 40, METAL, 6); [C.bar([(.05 * np.cos(q), .763, .05 * np.sin(q)), (.52 * np.cos(q), .782, .52 * np.sin(q))], .016, .012, METAL, (0, 1, 0)) for q in np.arange(6) * PI / 3]
    # logements des trois pieds
    for q in (0., 2 * PI / 3, 4 * PI / 3): C.lathe([(.905, .115), (.885, .125), (.875, .105), (.92, .095)], (1.14 * np.cos(q), 0, 1.14 * np.sin(q)), (0, 1, 0), 22, METAL, sharp=(1, 2))
    # poste : plancher, siège, console, manche
    C.lathe([(1.16, .92), (1.16, .0005)], (0, 0, 0), (0, 1, 0), 40, GRILLE); C.F[-1] = C.F[-1] if 1 else 0; C.lathe([(1.14, .95), (1.45, .93), (1.70, .94)], (0, 0, 0), (0, 1, 0), 48 if d0 else 20, LEATHER); C.F[-1] = C.F[-1][:, ::-1]; C.N[-1] = -np.asarray(C.N[-1]); fauteuil(C, -.22, 1.42, .48)
    C.lathe([(1.16, .16), (1.19, .09), (1.26, .07)], (-.22, 0, 0), (0, 1, 0), 18, METAL); a = np.linspace(-.95, .95, 15); P = np.stack([.70 * np.cos(a) - .02, 1.60 + 0 * a, .70 * np.sin(a)], 1); C.bar(P, .30, .05, PAINT2, unit(np.stack([-.6 * np.cos(a), 1 + 0 * a, -.6 * np.sin(a)], 1)), .3); C.bar([(.55, 1.16, 0), (.62, 1.56, 0)], .30, .12, PAINT2, (1, 0, 0), .3)
    for q, r in ((-.62, .055), (-.34, .055), (0, .085), (.34, .055), (.62, .055)): cadran5(C, (.66 * np.cos(q) - .02, 1.645, .66 * np.sin(q)), (-.55 * np.cos(q), 1, -.55 * np.sin(q)), r, d0)
    H.tube([(.24, 1.16, .24), (.25, 1.55, .24), (.24, 1.62, .24)], .014, 9, CHROME); H.tube([(.243, 1.58, .24), (.232, 1.69, .24)], .021, 12, RUBBER); H.rbox((.24, 1.19, .24), (.12, .06, .12), .02, METAL); H.rbox((.42, 1.22, .13), (.04, .12, .10), .01, METAL, rz(-.5))
@tourne
def orb_anneau(H, C, G, d0): # couronne tournante sous le disque : seize feux cyan et ambre
    b = orb_peau(OB); w = b.u; o = [(1.33, .010), (1.36, .035), (1.90, .035), (1.93, .010)]; k = 96 if d0 else 40; P = [b.ev(w(r), 0., e)[0] for r, e in o]; C.lathe([(p[1], p[0]) for p in P], (0, 0, 0), (0, 1, 0), k, METAL, sharp=(1, 2))
    with T(C, LAITON): [C.lathe([(p[1] - .012, r - .02), (p[1] - .022, r), (p[1] - .008, r + .02)], (0, 0, 0), (0, 1, 0), k, METAL) for r, p in ((1.42, b.ev(w(1.42), 0., .035)[0]), (1.84, b.ev(w(1.84), 0., .035)[0]))]
    p, n = b.ev(w(1.63), 0., .034)
    for i in range(16):
        R_ = rot((0, 1, 0), i * PI / 8); c, m = R_ @ p, R_ @ n; C.lathe([(0, .098), (.020, .096), (.026, .080), (.014, .074)], c, m, 20, CHROME, sharp=(1, 2)); n0 = len(C.C); C.lathe([(.010, .076), (.030, .055), (.040, .0005)], c, m, 16, NEON); teinte(C, n0, CUIVRE if i % 2 else 0.)
@tourne
def orb_patte(H, C, G, d0): # attache en haut (y=0), patin en bas (y=-.92)
    C.tube([(0, .05, 0), (0, -.45, 0)], .062, 16, METAL); C.tube([(0, -.42, 0), (0, -.86, 0)], .038, 14, CHROME); C.lathe([(-.92, .0005), (-.92, .17), (-.895, .185), (-.87, .16), (-.83, .06)], (0, 0, 0), (0, 1, 0), 28, PAINT2, sharp=(1,))
    with T(C, LAITON): bague(C, -.44, .062, .04, (0, 0, 0), (0, 1, 0), k=16)
O_ = 'v_orbe_'
E['orbe'] = ([('v_orbe', orb_corps, 0), (O_ + 'anneau', orb_anneau, 0), (O_ + 'patte', orb_patte, 0)],
    dict(genre='soucoupe', l=5.26, la=5.26, h=2.57, siege=G_(-.22, 1.42, 0), main=G_(.236, 1.64, .24), pied=G_(.40, 1.24, .13), oeil=G_(-.06, 2.10, 0), roues=[], pieces=[dict(n='anneau', m=O_ + 'anneau', p=[0, 0, 0])] + [dict(n='patte%d' % i, m=O_ + 'patte', p=G_(1.14 * np.cos(q), .92, 1.14 * np.sin(q))) for i, q in enumerate((0., 2 * PI / 3, 4 * PI / 3))]))
#SUITE
def construire(): # lit la ligne de commande et dessine les engins de E
    from engins import R as _r; from garage_cars import fiche; a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; q = [x for x in a if x in ('v', '1')] or ['v', '1']; f = [x for x in a if x.startswith('+')]
    for id in [x for x in a if x in E] or E:
        L, F = E[id]
        for nom, d, sol in L:
            if f and not any(nom.endswith(x[1:]) for x in f): continue
            [piece(nom, d, {'v': 0, '1': 1}[k], sol) for k in q]
        fiche(id, dict(F, roues=F.get('roues', [])))
if __name__ == '__main__': construire()
