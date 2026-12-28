# Les bateaux, un par un : carènes, creux et détails. Fabrication : forge2.py.
# "blender" -b --python tools/vehicles/bateaux3.py -- riviera v 1
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge2 import *
from motos3 import poignee, miroir, tole
from cockpit import ecran
vlib.ECO[0] = False
V = {} # nom : (réglages, roues)
# ---------- pièces communes des bateaux
def carene(T, pont=.07, mats=(PAINT, PAINT, PAINT2), plis={}, plisx={}, vire=.72): # demi-carène : T = (x, y du livet, z du livet, z à mi-hauteur, y du bouchain, z du bouchain, y de quille, x de quille) de l'arrière vers l'avant
    S = []
    for x, ys, zs, zm, yc, zc, yk, xk in T: f = lambda k: x + (xk - x) * k; h = pont if np.isscalar(pont) else float(np.interp(x, *np.array(pont).T)); S.append([(x, ys + h, 0.), (x, ys + h * vire, zs * .55), (x, ys, zs), (f(.4), mix(ys, yc, .5), zm), (f(.75), yc, zc), (f(.78), yc - .014, zc * .93), (f(.9), mix(yc, yk, .5) - .01, zc * .5), (f(1.), yk, 0.)])
    return coque(S, mats[1], plis={2: .85, 4: .9, 5: .9, 7: .55, **plis}, plisx={0: 1., **plisx}, matiere=lambda i, j: mats[0] if j < 2 else mats[1] if j < 4 else mats[2])
def mince(f): # très petites baguettes : section à quatre coins
    c = vlib.COINS[0]; vlib.COINS[0] = (45,); f(); vlib.COINS[0] = c
def suit(M, pr, L, w, t, mat, off=.0, n=None, rr=.45, lisse_=True, cap=True): # baguette posée sur la peau
    if np.max(w) < .013 and len(vlib.COINS[0]) > 1: return mince(lambda: suit(M, pr, L, w, t, mat, off, n, rr, lisse_, cap))
    n = n or max(3, int(len(L) * 3)); n = n if DET[0] > .5 else max(3, n // 3); Q = spline(L, n) if lisse_ and len(L) > 2 else resample(A(L), n); P, N = pr.at(Q); s = lambda v: v if np.isscalar(v) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v); M.bar(P + N * off, s(w), t, mat, N, rr, cap); return P, N
def colle(c, P): # points ramenés sur la coque la plus proche
    R = [c.fine.b.find_nearest(Vector(p)) for p in A(P).tolist()]; return A([r[0] for r in R]), A([r[1] for r in R])
def tableau(C, T0, mat, e=.010, k=.985, r=.035): # tableau arrière plat, à tranche arrondie, posé sur la poupe
    x, ys, zs, zm, yc, zc, yk, xk = T0; L = A([(ys + .045, 0), (ys + .03, zs * .55), (ys, zs), (mix(ys, yc, .5), zm), (yc, zc), (yk, 0)]); m = A([mix(ys, yk, .45), 0]); L = m + (L - m) * k; L = np.concatenate([L[1:-1], L[-1:], (L[1:-1] * [1, -1])[::-1], L[:1]]); g = (x - xk) / (ys - yk); panneau(C, L, lambda q: np.stack([xk + g * (q[:, 0] - yk) - e * .3, q[:, 0], q[:, 1]], 1), (-1, g, 0), e, mat, r)
def numero(C, pr, x0, y0, h, txt, mat, w=.05, off=.003): # numéro de course, lisible des deux côtés
    S = {'4': [[(.18, -.5), (.18, .5), (-.5, -.18), (.5, -.18)]], '0': [[(0, .5), (.3, .45), (.42, .25), (.42, -.25), (.3, -.45), (0, -.5), (-.3, -.45), (-.42, -.25), (-.42, .25), (-.3, .45), (0, .5)]], '2': [[(-.42, .25), (-.3, .45), (0, .5), (.3, .45), (.42, .22), (.3, -.02), (-.45, -.46), (.45, -.46)]], '6': [[(.35, .42), (0, .5), (-.3, .4), (-.42, .1), (-.42, -.25), (-.25, -.47), (.2, -.47), (.42, -.25), (.38, .0), (.15, .1), (-.4, -.02)]]}
    for g in (1, -1):
        for i, c in enumerate(txt):
            for L in S[c]: q = resample(A(L), 14 if DET[0] > .5 else 6) if len(L) > 5 else resample(A(L), 5 if DET[0] > .5 else 2); P, N = pr.at(np.c_[x0 + g * ((i - (len(txt) - 1) / 2) * h * .78 + q[:, 0] * h * .60), y0 + q[:, 1] * h]); mince(lambda: C.bar((P + N * off) * [1, 1, g], w, .004, mat, N * [1, 1, g], .3))
def cuve(x0, x1, w, y0, y1, r=.10, mur=LEATHER, fond=RUBBER, k=.96, xs=None): # cockpit creusé : contour (x, z) arrondi, y0 en haut et y1 au fond
    L = A([(x1, -.6), *(xs or [(x1, w), (x0, w)]), (x0, -.6)]); q = arrondi(L, r, True, .07); q = q[q[:, 1] > .001]; k0 = int(np.argmax(np.linalg.norm(q - np.roll(q, 1, 0), axis=1))); q = np.roll(q, -k0, 0); q = np.concatenate([[[q[0, 0], -.05]], q, [[q[-1, 0], -.05]]]); m = (x0 + x1) / 2; f = lambda y, e: np.c_[m + (q[:, 0] - m) * e, np.full(len(q), y), np.where(q[:, 1] > 0, q[:, 1] * e, q[:, 1])]; return prisme(f(y0, 1.), f(y1, k), mur, fond), np.maximum(q, [-99, 0])
def volant_(C, c, r, tilt, mat=LEATHER, branches=3, moyeu=CHROME, d0=True): # volant : jante, branches, moyeu
    Q = rot((0, 0, 1), tilt); a = np.linspace(0, 2 * PI, 25 if d0 else 13); C.tube(np.stack([0 * a, r * np.cos(a), r * np.sin(a)], 1) @ Q.T + A(c), .013, 8 if d0 else 5, mat, False); C.lathe([(-.10, .018), (-.02, .022), (.0, .034), (.012, .030), (.016, .0005)], c, Q @ A(-1, 0, 0), 14 if d0 else 7, moyeu); [C.bar([A(c) + Q @ A(0, .02 * np.cos(b), .02 * np.sin(b)), A(c) + Q @ A(0, r * np.cos(b), r * np.sin(b))], [.030, .016], .007, moyeu, Q @ A(1, 0, 0)) for b in np.arange(branches) * 2 * PI / branches + PI]
def cadran_(C, c, r, nr, d0, cercle=CHROME): C.lathe([(-.01, r * 1.12), (.006, r * 1.12), (.009, r * 1.02), (.004, r * .96)], c, nr, 18 if d0 else 9, cercle); C.lathe([(.0045, r * .97), (.0045, .0005)], c, nr, 16 if d0 else 8, RUBBER); C.bar([A(c) + unit(A(nr)) * .006, A(c) + unit(A(nr)) * .006 + A(0, r * .7, r * .25)], .004, .002, WHITE, nr) if d0 else None
def taquet(H, c, ax=(1, 0, 0), L=.16, mat=CHROME): # taquet d'amarrage
    c, ax = A(c), unit(A(ax)); H.tube([c - ax * L / 2 + [0, .040, 0], c - ax * L * .25 + [0, .046, 0], c + ax * L * .25 + [0, .046, 0], c + ax * L / 2 + [0, .040, 0]], [.006, .010, .010, .006], 7, mat); [H.tube([c + ax * s * L * .18 + [0, -.01, 0], c + ax * s * L * .18 + [0, .045, 0]], .010, 7, mat, False) for s in (-1, 1)]
def horsbord_(M, c, d0, capot=PAINT2, filet=ACCENT, k=1.): # moteur hors-bord : capot sculpté, embase, plaque, torpille, hélice, chaise et vérin
    h = Mesh(); R = rot((0, 0, 1), PI / 2); K = 20 if d0 else 9
    loft(h, [(.135, .0, .215, .175, .150, 3.2), (.160, .0, .245, .200, .176, 3.4), (.260, .01, .270, .205, .186, 3.6), (.400, .025, .270, .180, .178, 3.3), (.500, .045, .230, .120, .148, 3.), (.545, .055, .160, .060, .100, 2.6), (.556, .06, .08, .03, .05, 2.2)], capot, 13, K, R=R); loft(h, [(.02, .0, .150, .130, .095, 3.), (.09, .0, .205, .165, .140, 3.2), (.138, .0, .222, .182, .157, 3.2)], METAL, 5, K, R=R, cap=False)
    if d0:
        for s in (-1, 1): h.bar([(.150, .300, s * .1885), (.02, .320, s * .193), (-.13, .345, s * .180), (-.21, .365, s * .145)], [.034, .030, .022, .010], .008, filet, (0, 0, s), .3); [h.bar([(-.165 - .018 * i, .250 + .028 * i, s * (.158 - .006 * i)), (-.215 - .012 * i, .262 + .028 * i, s * (.118 - .006 * i))], .012, .008, RUBBER, (-.5, 0, s), .3) for i in range(4)]
        h.lathe([(-.02, .0005), (-.02, .030), (.010, .030), (.014, .022), (.014, .0005)], (-.12, .555, 0), (-.25, 1, 0), 10, GLOSS)
    loft(h, [(-.62, .015, .115, .085, .022, 2.), (-.45, .010, .130, .095, .034, 2.2), (-.10, .0, .150, .115, .058, 2.6), (.04, .0, .150, .125, .085, 3.)], METAL, 6, K, R=R, cap=False); panneau(h, [(.10, -.12), (-.10, -.125), (-.34, -.11), (-.36, 0), (-.34, .11), (-.10, .125), (.10, .12), (.15, 0)], xz(-.395), (0, 1, 0), .014, METAL, .04)
    h.lathe([(-.24, .036), (-.20, .052), (-.02, .060), (.10, .056), (.19, .036), (.235, .012), (.24, .0005)], (0, -.60, 0), (1, 0, 0), 14 if d0 else 7, METAL); panneau(h, [(.09, -.63), (-.17, -.63), (-.20, -.80), (-.13, -.825), (.02, -.74)], yx(0.), (0, 0, 1), .014, METAL, .04); h.lathe([(0, .050), (.07, .042), (.095, .018), (.10, .0005)], (-.24, -.60, 0), (-1, 0, 0), 12 if d0 else 6, CHROME)
    for a in np.arange(4 if d0 else 3) * 2 * PI / (4 if d0 else 3): u = A(0, np.cos(a), np.sin(a)); t = A(0, -np.sin(a), np.cos(a)); h.bar(np.stack([A(-.275, -.60, 0) + u * q + A(-.02, 0, 0) * (q / .17) ** 2 for q in ((.035, .08, .125, .165) if d0 else (.035, .165))]), [.055, .090, .105, .060] if d0 else [.06, .09], .007, CHROME, unit(A(1, 0, 0) + t * .75), .4)
    [h.bar([(.19, .06, s * .095), (.17, -.06, s * .10), (.215, -.22, s * .10)], [.10, .14, .09], .018, METAL, (0, 0, 1), .4) for s in (-1, 1)]; h.rbox((.235, -.05, 0), (.035, .36, .25), .012, PLASTIC); (h.tube([(.20, -.20, 0), (.09, -.02, 0)], .022, 8, CHROME), h.tube(spline([(.10, .10, .05), (.26, .16, .10), (.42, .06, .08), (.52, .02, .05)], 7), .020, 7, RUBBER)) if d0 else None
    M.join(h, t=A(c)) if k == 1. else M.join(h, R=np.eye(3) * k, t=A(c))
def nav(H, c, ax, mat, d0): H.lathe([(-.02, .030), (.004, .030), (.010, .024)], c, ax, 12 if d0 else 7, CHROME); H.lathe([(.004, .024), (.022, .020), (.032, .010), (.034, .0005)], c, ax, 12 if d0 else 7, mat)
# ---------- Riviera : canot en acajou verni ; étrave élancée, poupe rentrée en tonneau, pont latté, deux cockpits crème, pare-brise en V, chromes
RIVI = [(-3.92, .60, .86, .97, .03, .94, -.28, -3.99), (-3.40, .61, .91, 1.02, .03, .98, -.33, -3.42), (-2.40, .635, 1.00, 1.09, .04, 1.03, -.39, -2.4), (-1.20, .675, 1.09, 1.145, .055, 1.055, -.43, -1.2), (.0, .725, 1.13, 1.15, .085, 1.03, -.44, 0.), (1.20, .795, 1.08, 1.04, .15, .90, -.41, 1.18), (2.20, .875, .93, .84, .27, .67, -.29, 2.12), (3.00, .955, .69, .56, .44, .41, -.06, 2.86), (3.58, 1.025, .41, .29, .63, .19, .25, 3.36), (3.90, 1.070, .19, .115, .79, .070, .52, 3.62), (4.01, 1.085, .045, .030, .87, .020, .66, 3.73)]
def rivi_coques(): return dict(co=(carene(RIVI, .075, (WOOD, PAINT, WHITE), plisx={10: .5}), 2, 1))
def rivi_outils(e): return dict(co=[cuve(.40, 1.58, .80, 1.4, .47, .16, ACCENT, RUBBER)[0], cuve(-1.30, .10, .82, 1.4, .47, .16, ACCENT, RUBBER)[0]])
def rivi_details(e):
    H, C, GL, d0, co = e['H'], e['C'], e['GL'], e['d0'], e['c']['co']; tp, sd, ft, bk = co.tp, co.sd, co.ft, co.bk
    tableau(C, RIVI[0], PAINT); # hiloires chromées et bourrelet autour des deux cockpits
    for x0, x1, w in ((.40, 1.58, .80), (-1.30, .10, .82)): q = cuve(x0, x1, w, 1, 0, .16)[1]; P, N = tp.at(q); H.bar(P + N * .005, .026, .022, CHROME, N, .5, False)
    # banquettes surpiquées
    for x, dos in ((.80, .56), (-.84, -1.10)):
        C.rbox((x + .03, .635, 0), (.56, .30, 1.44), .05, LEATHER); C.rbox((x + .05, .800, 0), (.54, .120, 1.46), .050, ACCENT); C.rbox((dos - .015, .960, 0), (.125, .40, 1.46), .055, ACCENT, rot((0, 0, 1), .22)); R = rot((0, 0, 1), .22)
        for z in (np.linspace(-.60, .60, 9) if d0 else ()): mince(lambda: C.bar([A(dos - .015, .96, z) + R @ A(.0635, -.15, 0), A(dos - .015, .96, z) + R @ A(.0635, .15, 0)], .009, .004, LEATHER, R @ A(1, 0, 0))); mince(lambda: C.bar([(x + .20, .8605, z), (x - .10, .8605, z)], .009, .004, LEATHER, (0, 1, 0)))
        C.tube([A(dos - .015, .96, z) + R @ A(-.02, .195, 0) for z in (-.70, .70)], .011, 8, CHROME)
    # planche de bord en bois, cadrans chromés, volant blanc
    C.rbox((1.555, .925, 0), (.115, .20, 1.46), .045, WOOD); C.bar([(1.505, 1.022, -.70), (1.505, 1.022, .70)], .010, .008, CHROME, (0, 1, 0)); C.rbox((1.492, .950, -.38), (.018, .150, .400), .008, CHROME); C.add([(1.4825, 1.01, -.56), (1.4825, 1.01, -.20), (1.4825, .89, -.20), (1.4825, .89, -.56)], [(-1, 0, 0)] * 4, [[0, 1, 2], [0, 2, 3]], ECRAN, [(0, 0), (1, 0), (1, 1), (0, 1)])
    [cadran_(C, (1.497, .945, z), .040, (-1, 0, 0), d0) for z in (-.02, .10, .22)]; C.rbox((1.496, .935, .50), (.012, .105, .30), .006, WOOD); C.rbox((1.488, .965, .50), (.010, .012, .06), .004, CHROME); [C.lathe([(0, .011), (.014, .010), (.018, .0005)], (1.497, .875, -.08 + .05 * i), (-1, 0, 0), 9, CHROME) for i in (range(5) if d0 else ())]
    volant_(C, (1.22, 1.0, -.38), .19, .45, WHITE, 3, CHROME, d0); C.tube([(1.26, .982, -.38), (1.50, .875, -.38)], .017, 9, CHROME); C.rbox((1.30, .800, -.02), (.10, .10, .09), .02, CHROME); [C.tube([(1.30, .84, -.04 + .04 * i), (1.27, .965, -.04 + .04 * i)], .006, 7, CHROME) for i in (0, 1)]; [C.ball((1.268, .975, -.04 + .04 * i), .015, (WHITE, PAINT)[i], 8) for i in (0, 1)]
    # pare-brise en V : deux glaces, cadre et montants chromés
    n = 7 if d0 else 4; t = np.linspace(0, 1, n); B = np.stack([mix(1.98, 1.50, t ** 1.5), 0 * t, t * .85], 1); B[:, 1] = tp.at(B[:, [0, 2]])[0][:, 1] + .012; T_ = B + np.stack([-.30 + .04 * t, .345 - .05 * t, -.03 * t], 1); auto(GL, np.stack([B, mix(B, T_, .5) + [.012, .006, 0], T_], 0), GLASS, (.8, 1., 0)); H.tube(T_, .011, 8 if d0 else 5, CHROME); H.bar(B, .030, .022, CHROME, (0, 1, 0), .5); H.tube([B[-1], T_[-1] + (T_[-1] - B[-1]) * .02], .012, 8, CHROME); C.tube([B[0], T_[0] + (T_[0] - B[0]) * .02], .012, 8, CHROME); H.tube([T_[-1], T_[-1] + A(-.10, -.12, .015), tp.at([[T_[-1][0] - .16, .865]])[0][0]], .009, 7, CHROME) if d0 else None
    # lattes claires du pont, coutures de panneaux
    for z in (((.09, .19, .29, .39, .49, .59, .69) if d0 else (.12, .36, .60))):
        xf = float(np.interp(z, [.045, .19, .41, .69, .93], [3.98, 3.80, 3.40, 2.70, 1.95])); [suit(H, tp, [(a, z), (b, z)], .0075, .003, WHITE, .0004, max(2, int(abs(a - b) / .28)), .3, False) for a, b in ((1.66, xf), (-3.84, -1.38), (.17, .33))]
    for z in ((.90, 1.0) if d0 else ()): suit(H, tp, [(-1.9 - 6.5 * (z - .9), z), (1.35 - 4 * (z - .9), z)], .0075, .003, WHITE, .0004, 12, .3, False)
    # capot moteur : trappe à charnières, ouïes chromées
    for x in ((-1.78, -2.02) if d0 else (-1.9,)): [suit(H, tp, [(x - .05 * i, .28), (x - .05 * i - .0, .50)], .030, .012, CHROME, .004, 3, .5, False) for i in ((0, 1, 2) if d0 else (0,))]
    [(H.rbox(tp.at([[x, .575]])[0][0] + [0, .006, 0], (.10, .010, .05), .004, CHROME)) for x in ((-1.80, -2.70) if d0 else ())]; C.rbox(tp.at([[-2.98, 0]])[0][0] + [0, .012, 0], (.05, .018, .14), .007, CHROME)
    # liston, moustache d'étrave, étrave chromée
    x = np.linspace(-3.90, 3.985, 34 if d0 else 12); ys = np.interp(x, [-3.92, -2.4, -1.2, 0, 1.2, 2.2, 3., 3.58, 3.9], [.60, .635, .675, .725, .795, .875, .955, 1.025, 1.07]); P, N = colle(co, np.stack([x, ys - .035, np.interp(x, [-3.92, -2.4, 0, 1.2, 2.2, 3., 3.58, 3.9, 4.], [.87, 1.01, 1.13, 1.08, .92, .68, .4, .18, .04]) + .02], 1)); H.bar(P + N * .006, .034, .020, CHROME, N, .5)
    suit(H, sd, [(-3.90, .085), (-1.2, .112), (.6, .165), (2.0, .315), (2.95, .52), (3.52, .74)], [.040, .040, .038, .032, .024, .008], .008, WHITE, .001, 30, .3); yk = np.linspace(1.10, .02, 15 if d0 else 6); xk = np.interp(yk, [.02, .22, .45, .66, .86, 1., 1.1], [3.02, 3.32, 3.55, 3.735, 3.90, 4.0, 4.012]); ek = np.interp(yk, [.02, .3, 1.1], [.016, .038, .052]); P, N = colle(co, np.stack([xk + .05, yk, 0 * yk], 1)); C.bar(P * [1, 1, 0] + A(.004, -.002, 0), ek, .024, CHROME, (1, -.75, 0), .6)
    # avant : projecteur, feu de proue, corne, taquets, anneau
    C.lathe([(-.03, .022), (0, .040), (.035, .034), (.05, .016)], tp.at([[2.72, 0]])[0][0] + [0, .0, 0], (0, 1, 0), 14 if d0 else 8, CHROME); q = tp.at([[2.72, 0]])[0][0] + [0, .095, 0]; C.lathe([(-.10, .0005), (-.085, .030), (-.03, .064), (.028, .070), (.034, .064), (.026, .058)], q, (1, .03, 0), 18 if d0 else 9, CHROME, sharp=(4,)); C.lathe([(.024, .059), (.030, .035), (.032, .0005)], q, (1, .03, 0), 16 if d0 else 8, LAMP)
    b = tp.at([[3.70, 0]])[0][0]; loft(C, [(-.10, .0, .012, .02, .020, 2.2), (-.02, .012, .034, .03, .034, 2.4), (.06, .010, .030, .03, .028, 2.4), (.11, .002, .010, .02, .010, 2.2)], CHROME, 7, 12, t=b); [H.rbox(b + [.03, .022, .030], (.045, .022, .010), .004, TURN)] if d0 else None
    [H.lathe([(-.06, .0005), (-.05, .035), (0, .052), (.006, .046), (.002, .040)], tp.at([[2.35, .30]])[0][0] + [0, .050, 0], (1, 0, .1), 14 if d0 else 8, CHROME), H.lathe([(.001, .042), (.004, .0005)], tp.at([[2.35, .30]])[0][0] + [0, .050, 0], (1, 0, .1), 12, LAMP), H.tube([tp.at([[2.34, .30]])[0][0] + [0, -.02, 0], tp.at([[2.34, .30]])[0][0] + [0, .03, 0]], .012, 7, CHROME)]
    for x_, z_ in ((3.22, .42), (.25, .985), (-3.45, .74)): p, nn = tp.at([[x_, z_]]); taquet(H, p[0], (1, 0, -.35 if x_ > 3 else 0))
    # poupe : feux, échappements, mains courantes, mât et pavillon, gouvernail
    p, nn = bk.at([[.47, .74]]); H.rbox(p[0], (.030, .050, .13), .012, CHROME); H.rbox(p[0] - [.012, 0, 0], (.018, .034, .11), .008, TAIL); [(H.lathe([(-.06, .040), (.050, .044), (.056, .050), (.050, .056), (-.06, .056)], (-3.985, .02, .42), (-1, -.05, 0), 18 if d0 else 9, CHROME), H.lathe([(.0, .043), (.0, .0005)], (-3.985, .02, .42), (-1, -.05, 0), 12, RUBBER))]
    a = [tp.at([[x_, .62]])[0][0] for x_ in (-3.15, -3.62)]; H.tube(spline([a[0] - [0, .01, 0], a[0] + [-.03, .055, 0], a[1] + [.03, .055, 0], a[1] - [0, .01, 0]], 9 if d0 else 5), .010, 7, CHROME); b = tp.at([[-3.80, 0]])[0][0]; C.lathe([(-.01, .030), (.02, .026), (.05, .016)], b, (-.18, 1, 0), 12, CHROME); m = b + A(-.155, .86, 0); C.tube([b, m], [.012, .008], 8, WOOD); C.ball(m, .017, CHROME, 8)
    u = np.linspace(0, 1, 7 if d0 else 3); F_ = np.stack([np.stack([m[0] + .012 + .02 * v - .40 * u, m[1] - .05 - .25 * v - .045 * u, .030 * np.sin(u * 7 + v) * u], 1) for v in (0, .5, 1)], 0); C.grid(F_, ACCENT, False); C.grid(F_, ACCENT, True); C.bar(spline([(-3.70, -.36, 0), (-3.86, -.50, 0), (-3.92, -.66, 0)], 5), [.10, .22, .24, .22, .14], .022, METAL, (0, 0, 1), .5); C.tube([(-2.9, -.36, 0), (-3.62, -.52, 0)], .018, 8, METAL); C.lathe([(-.03, .03), (.03, .035), (.06, .012), (.065, .0005)], (-3.64, -.525, 0), (-1, -.2, 0), 10, CHROME); [C.bar([A(-3.655, -.527, 0) + A(0, np.cos(a_), np.sin(a_)) * .03, A(-3.675, -.53, 0) + A(0, np.cos(a_), np.sin(a_)) * .14], [.05, .075], .008, CHROME, (1, .6 * np.sin(a_), -.6 * np.cos(a_)), .4) for a_ in np.arange(3) * 2.094]
V['riviera'] = (dict(coques=rivi_coques(), outils=rivi_outils, details=rivi_details, joints=lambda e: dict(co=[(e['c']['co'].tp, [(-1.55, -.05), (-1.55, .60), (-2.92, .57), (-2.92, -.05)])])), [])
# ---------- Lame 40 : catamaran de course ; deux coques en lame de couteau à redans, aile portante au milieu, deux verrières d'avion de chasse, quatre moteurs
LX = [-5.20, -4.40, -2.66, -2.60, -1.02, -.96, .50, 2.00, 3.30, 4.40, 5.15, 5.60]
def lame_sp():
    F = lambda *v: np.array(v); yt = F(.62, .65, .74, .742, .80, .802, .86, .92, .965, .99, 1.0, .985); w = F(.41, .44, .46, .46, .465, .465, .455, .405, .31, .19, .09, .018); yc = F(.02, .01, .02, .075, .04, .095, .13, .25, .43, .63, .79, .90); yk = F(-.40, -.41, -.42, -.32, -.40, -.31, -.29, -.15, .10, .42, .69, .865); z = 1.05
    return [[(x, a + .015, z - b * .45), (x, a + .005, z + b * .50), (x, a - .05, z + b * .93), (x, mix(a, c, .5), z + b), (x, c, z + b * .80), (x, k, z - .02), (x, c - .02, z - b * .80), (x, mix(a, c, .5), z - b * .92), (x, a - .05, z - b * .90)] for x, a, b, c, k in zip(LX, yt, w, yc, yk)]
LCA = [anneau(*q, n=8, zc=.52) for q in ((2.10, .985, .03, .05, .10, 2.4), (1.62, 1.00, .17, .10, .25, 2.4), (1.02, 1.035, .43, .15, .345, 2.5), (.35, 1.05, .62, .16, .385, 2.5), (-.35, 1.05, .665, .16, .385, 2.5), (-1.02, 1.035, .575, .16, .355, 2.4), (-1.90, .99, .37, .16, .27, 2.3), (-2.80, .92, .17, .14, .17, 2.3), (-3.45, .86, .05, .08, .08, 2.2))]
def lame_coques():
    po = [[(x - d, y + .10, 0.), (x - d * .75, y + .09, .45), (x - d * .1, y + .03, .88), (x - d * .1, y - t, .88), (x - d * .75, y - t + .02, .45), (x - d, y - t + .03, 0.)] for x, y, t, d in ((-5.20, .60, .22, 0), (-4.3, .645, .30, 0), (-2.0, .755, .35, 0), (0., .845, .37, 0), (1.9, .915, .35, .15), (3.0, .955, .24, .50), (3.65, .965, .10, .80), (3.82, .955, .03, .86))]
    return dict(sp=(coque(lame_sp(), PAINT, ferme=True, plis={2: .7, 4: .95, 5: .95, 6: .8}, plisx={0: 1., 2: .9, 3: .9, 4: .9, 5: .9}, matiere=lambda i, j: PAINT2 if j in (3, 4, 5) else None), 2, 1), po=(coque(po, PAINT, plis={2: .5, 3: .5}, plisx={0: 1.}, matiere=lambda i, j: PLASTIC if j >= 3 else None), 2, 1), ca=(coque(LCA, PAINT, ferme=True, matiere=lambda i, j: GLASS if 1 <= i <= 4 and j in (0, 1, 6, 7) else None), 2, 1))
def lame_details(e):
    H, C, d0, K = e['H'], e['C'], e['d0'], e['c']; sp, po, ca = K['sp'], K['po'], K['ca']; n = 26 if d0 else 9
    # cadre des verrières : ceinture, arceau du milieu, nervure de fuite
    a = A([LCA[i][2] for i in range(1, 6)]); b = A([LCA[i][6] for i in range(1, 6)]); B = np.concatenate([spline(a, n), spline(A([LCA[5][j] for j in (2, 1, 0, 7, 6)]), n // 2)[1:], spline(b[::-1], n)[1:], spline(A([LCA[1][j] for j in (6, 7, 0, 1, 2)]), n // 3)[1:]]); P, N = colle(ca, B); H.bar(P + N * .003, .036, .014, CARBON, N, .5, False)
    for i in ((2, 3) if d0 else (3,)): P, N = colle(ca, spline(A([LCA[i][j] for j in (2, 1, 0, 7, 6)]), n // 2)); H.bar(P + N * .002, .026, .012, CARBON, N, .5, False)
    P, N = colle(ca, A([(-1.05, 1.62, .52), (-1.9, 1.38, .52), (-2.8, 1.10, .52), (-3.4, .93, .52)])); H.bar(spline(P + N * .012, 9 if d0 else 4), .020, .040, PAINT2, (0, 1, 0), .5)
    for s in ((-1, 1) if d0 else ()): P, N = colle(ca, A([(-1.30, 1.22, .52 + s * .33), (-1.62, 1.18, .52 + s * .30)])); [H.bar(P + N * .004 + [-.07 * i, -.012 * i, -.012 * i * s], .020, .012, RUBBER, N, .4) for i in range(3)]
    # bande centrale, trappe avant, numéros
    tp = po.tp; q = np.linspace(2.75, -5.10, 14 if d0 else 6); tp.strip(C, np.c_[q, 0 * q - .17], np.c_[q, 0 * q + .17], PAINT2, .007, 4); [tp.strip(H, np.c_[q, 0 * q + .205], np.c_[q, 0 * q + .230], ACCENT, .007, 1)]
    numero(C, sp.sd, 1.75, .725, .21, '40', PAINT2, .040, .007); plat = type('Plat', (), dict(at=lambda _, q: (np.c_[q[:, 0], q[:, 1], np.full(len(q), 1.068)], np.tile([0., 0, 1], (len(q), 1)))))(); numero(C, plat, -4.80, 1.22, .34, '40', WHITE, .055, 0.) if d0 else None
    suit(H, sp.sd, [(4.15, .815), (3.8, .775), (3.3, .725), (2.0, .612), (.5, .522), (-1.0, .475), (-2.6, .437), (-5.1, .345)], [.012, .030, .034, .034, .034, .034], .012, ACCENT, .003, 44, .3)
    # quille d'éperon, tôles d'usure, œils de remorquage
    P, N = colle(sp, A([(5.62, .95, 1.05), (5.45, .80, 1.03), (5.2, .70, 1.03), (4.7, .53, 1.03)])); H.bar(P, [.030, .040, .036, .012], .018, METAL, (1, -.8, 0), .5)
    [H.lathe([(-.02, .012), (.006, .036), (.012, .036), (.014, .020)], sp.sd.at([[x_, y_]])[0][0], (0, 0, 1), 12, METAL, sharp=(2,)) for x_, y_ in (((4.75, .82), (-4.9, .40)) if d0 else ())]
    for x_ in ((3.6, .9, -4.6) if d0 else (.9,)): taquet(H, sp.tp.at([[x_, 1.06]])[0][0], mat=METAL)
    # prises d'air derrière les pilotes et ouïes de pont
    for x_ in (-3.05, -3.25, -3.45, -3.65) if d0 else (-3.3,): suit(H, tp, [(x_, .56), (x_ - .06, .84)], .050, .016, PLASTIC, .004, 3, .5, False)
    C.rbox(tp.at([[-.2, 0]])[0][0] + [0, .010, 0], (.70, .018, .26), .008, CARBON); [C.lathe([(0, .020), (.006, .019), (.008, .0005)], tp.at([[x_, 0]])[0][0] + [0, .018, 0], (0, 1, 0), 10, METAL) for x_ in (-.48, .08)]; C.tube([(-1.75, .86, 0), (-1.85, 1.55, 0)], [.010, .004], 6, PLASTIC); C.lathe([(-.01, .05), (.02, .046), (.045, .03), (.055, .0005)], tp.at([[-1.35, 0]])[0][0], (0, 1, 0), 14 if d0 else 7, WHITE)
    # aileron : dérives, plan principal, volet
    panneau(H, [(-4.05, .63), (-5.02, .55), (-5.22, 1.10), (-5.24, 1.66), (-4.62, 1.71), (-4.48, 1.40), (-4.32, 1.00)], yx(lambda q: 1.02 + .03 * np.clip((q[:, 1] - .7), 0, 1)), (0, 0, 1), .034, PAINT2, .09); [profil(H, [(x_, y_, .0, c_, a_, .13), (x_, y_, .5, c_, a_, .13), (x_, y_, 1.03, c_, a_, .13)], m_, 13, 4, 1., False) for x_, y_, c_, a_, m_ in ((-4.62, 1.58, .42, 5, PAINT), (-5.02, 1.625, .17, 24, PAINT2))]
    H.rbox((-5.205, .47, 1.05), (.020, .050, .40), .008, TAIL); H.rbox((-5.205, .565, 1.36), (.022, .034, .07), .008, TURN) if d0 else None
    [horsbord_(C, (-5.45, .72, z), d0, PAINT2, WHITE) for z in (-1.05, -.35, .35, 1.05)]; C.tube([(-5.36, .90, -1.05), (-5.36, .90, 1.05)], .016, 8, CHROME)
    # deux feux étroits au bout de chaque lame
    P, N = sp.sd.at([(4.30, .845), (4.62, .875), (4.92, .905)]); H.bar(P + N * .003, [.034, .040, .012], .010, LAMP, N, .4)
V['lame'] = (dict(coques=lame_coques(), details=lame_details, coins=(12, 78), joints=lambda e: dict(po=[(e['c']['po'].tp, [(2.60, .30), (2.55, .66), (1.98, .74), (1.95, .30), (2.60, .30)])])), [])
if __name__ == '__main__': lancer(V)
