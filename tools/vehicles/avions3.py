# Les avions et les hélicoptères, un par un : fuselages, voilures, pièces tournantes et détails. Fabrication : forge2.py.
# "blender" -b --python tools/vehicles/avions3.py -- foudre v 1
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge2 import *
from bateaux3 import suit as suit_b, colle, mince, cuve
from vlib import save
vlib.ECO[0] = False
V = {} # nom : (réglages, roues)
# ---------- pièces communes des appareils volants
def cabine(x, yr, yw, yb, w, wr, h=.05): # demi-section de fuselage : toit, bord de toit, ceinture, flanc, bouchain, ventre
    return [(x, yr, 0.), (x, yr - h * .2, wr * .62), (x, yr - h, wr), (x, yw, w), (x, mix(yw, yb, .5), w * .985), (x, mix(yw, yb, .86), w * .80), (x, yb, w * .42), (x, yb, 0.)]
def ruban(M, P, N, w, mat): # bande plate à deux points de large : montants et filets de la version légère
    t = unit(np.gradient(P, axis=0)); q = np.cross(N, t); q = unit(q) * (np.full(len(P), w) if np.isscalar(w) else np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(w)), w))[:, None] / 2; auto(M, np.stack([P - q, P + q], 1), mat, P - N)
def suit(M, pr, L, w, t, mat, off=.0, n=None, rr=.45, lisse_=True, cap=True): # filet peint qui épouse la peau (t <= .010), ou baguette en relief
    if t > .010 and DET[0] > .5: return suit_b(M, pr, L, w, t, mat, off, n, rr, lisse_, cap)
    n = n or max(3, len(L) * 3); f = spline if lisse_ and len(L) > 2 else resample
    if DET[0] <= .5: Q = f(A(L), max(3, n // 4)); P, N = pr.at(Q); return ruban(M, P + N * .008, N, w, mat)
    n = max(n, int(np.linalg.norm(np.diff(f(A(L), 40), axis=0), axis=1).sum() / .16) + 2); Q = f(A(L), n); g = unit(np.gradient(Q, axis=0)); q = np.stack([-g[:, 1], g[:, 0]], 1) * (np.full(n, w) if np.isscalar(w) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(w)), w))[:, None] / 2; pr.strip(M, Q - q, Q + q, mat, max(off, .009), 5 if np.max(w) > .08 else 3, n)
def cadre(M, c, L, w, t, mat=PLASTIC, n=None, cache=True, rr=.4): # montant posé sur la coque ; caché en vue pilote, où la cabine détaillée a les siens
    n0 = len(M.C); n = n or max(3, len(L) * 3); n = n if DET[0] > .5 else max(3, n // 2); P, N = colle(c, spline(A(L), n) if len(L) > 2 else resample(A(L), n)); ruban(M, P + N * .012, N, w * 1.1, mat) if DET[0] <= .5 else mince(lambda: M.bar(P + N * .003, w, t, mat, N, rr, False)) if w < .02 else M.bar(P + N * .003, w, t, mat, N, rr, False); masquer(M, n0) if cache else None
def vitre_(M, pr, L, r, d0, mat=GLASS, bord=PLASTIC, w=.030, off=.012): # hublot arrondi posé sur le flanc, avec son cadre
    n0 = len(M.C); q = arrondi(A(L), r, True) if d0 else A(L); q = np.concatenate([q, q[:1]]); m = q[:-1].mean(0); G = []; NN = []
    for k in ((1., .66, .33, .0) if d0 else (1., .0)): P, N = pr.at(m + (q - m) * k); G.append(P + N * off); NN.append(N)
    auto(M, np.stack(G), mat, np.mean(G[0], 0) - np.mean(NN[0], 0)); (mince(lambda: M.bar(G[0], w, .014, bord, NN[0], .3, False)) if d0 else None); masquer(M, n0)
def joint_(M, pr, L, w=.012, mat=RUBBER, off=.004, n=None, pas=.06): # ligne de panneau ou de gouverne
    pr.line(M, L, w, mat, off, step=pas) if DET[0] > .5 else None
def roue_(M, x, z, r, w, d0, jante=METAL, y=None): # pneu et jante creuse des deux côtés
    k = 24 if d0 else 9; y = r if y is None else y; M.lathe([(-w * .42, r * .56), (-w * .52, r * .78), (-w * .34, r * .97), (0, r), (w * .34, r * .97), (w * .52, r * .78), (w * .42, r * .56)] if d0 else [(-w * .45, r * .56), (-w * .45, r * .95), (w * .45, r * .95), (w * .45, r * .56)], (x, y, z), (0, 0, 1), k, TYRE)
    for s in (-1, 1): M.lathe([(w * .42, r * .58), (w * .30, r * .50), (w * .22, r * .30), (w * .46, r * .20), (w * .50, .0005)] if d0 else [(w * .40, r * .58), (w * .40, .0005)], (x, y, z), (0, 0, s), 14 if d0 else 7, jante)
def pale(E, c, u, ax, S, mat, bout=None, k=8): # pale vrillée : S = (rayon, corde, calage en degrés, épaisseur, flèche, tombée)
    c, u, ax = A(c), unit(A(u)), unit(A(ax)); t = unit(np.cross(ax, u)); a = np.linspace(0, 2 * PI, k + 1); G = []
    for r, ch, p, e, fl, dy in S: d, n = t * np.cos(np.radians(p)) + ax * np.sin(np.radians(p)), ax * np.cos(np.radians(p)) - t * np.sin(np.radians(p)); G.append(c + u * r + t * fl + ax * dy + np.outer(np.cos(a) * .5 * ch, d) + np.outer(np.sin(a) * e * (.7 + .3 * np.cos(a)), n))
    G = np.array(G); i = len(G) - 2 if bout is not None else len(G) - 1; auto(E, G[:i + 1], mat, G[:i + 1].mean(1)); (auto(E, G[i:], bout, G[i:].mean(1)) if bout is not None else None); E.bar([G[-1].mean(0) - u * .004, G[-1].mean(0) + u * .004], S[-1][1] * .9, S[-1][3] * 1.4, bout if bout is not None else mat, ax, .3)
def helice3(e, r, n, c, cone, mat=PLASTIC, cm=CHROME, bout=WHITE, long=.25): # hélice à pas vrillé, casserole, pieds de pale
    d0 = e['d0']; E = Mesh(); E.lathe([(-.10, cone * .98), (-.07, cone), (0, cone), (long * .35, cone * .90), (long * .70, cone * .58), (long * .92, cone * .26), (long, .0005)], (0, 0, 0), (1, 0, 0), 22 if d0 else 9, cm, sharp=(1,))
    for b in np.arange(n) * 2 * PI / n:
        u = A(0, np.cos(b), np.sin(b)); E.tube([A(.02, 0, 0) + u * cone * .8, A(.02, 0, 0) + u * cone * 1.35], [.045, .034], 8 if d0 else 5, METAL)
        pale(E, (.02, 0, 0), u, (1, 0, 0), [(cone * 1.15, c * .42, 58, .030, 0, 0), (r * .30, c * .92, 44, .022, 0, 0), (r * .55, c * 1.05, 30, .015, 0, 0), (r * .80, c * .92, 21, .010, 0, 0), (r * .90, c * .78, 19, .008, 0, 0), (r * .985, c * .46, 17, .005, 0, 0)] if d0 else [(cone * 1.15, c * .5, 55, .028, 0, 0), (r * .55, c * 1.05, 30, .014, 0, 0), (r * .985, c * .6, 18, .006, 0, 0)], mat, bout if d0 else None, 8 if d0 else 4)
    save('v_' + e['id'] + '_helice' + ('_1' if e['niv'] else ''), E)
def rotor3(e, r, n, c, h, bout=ACCENT, chapeau=METAL): # rotor principal : mât, plateau, moyeu, biellettes, pales qui tombent un peu
    d0 = e['d0']; E = Mesh(); E.tube([(0, -h, 0), (0, .03, 0)], .062, 12 if d0 else 6, METAL, False); E.lathe([(-.06, .06), (-.05, .20), (.03, .21), (.06, .15), (.12, .10), (.135, .0005)], (0, 0, 0), (0, 1, 0), 20 if d0 else 9, chapeau, sharp=(2,)); (E.lathe([(-.025, .07), (-.025, .19), (.0, .20), (.025, .19), (.025, .07)], (0, -h * .55, 0), (0, 1, 0), 18, METAL, sharp=(1, 3)) if d0 else None)
    for b in np.arange(n) * 2 * PI / n:
        u, t = A(np.cos(b), 0, np.sin(b)), A(-np.sin(b), 0, np.cos(b)); q = r / 5.
        E.bar([u * .14, u * .34 * q, u * .60 * q, u * .80 * q], [.10, .085, .10, c * .55], .050, METAL, (0, 1, 0), .4); (E.tube([u * .17 + t * .06 + A(0, -h * .55, 0), u * .30 * q + t * .075 + A(0, .0, 0)], .010, 6, METAL), E.rbox(u * .52 * q + A(0, .03, 0), (.05, .025, .05), .008, METAL)) if d0 else None
        pale(E, (0, 0, 0), u, (0, 1, 0), [(.72 * q, c * .42, 8, .020, 0, 0), (1.05 * q, c * .98, 8, .024, 0, -.002 * r), (r * .60, c, 5, .020, 0, -.014 * r), (r * .93, c, 2, .016, 0, -.030 * r), (r * .965, c * .92, 2, .014, -c * .06, -.032 * r), (r * .998, c * .50, 2, .008, -c * .28, -.034 * r)] if d0 else [(.72 * q, c * .5, 8, .02, 0, 0), (1.1 * q, c, 7, .02, 0, -.002 * r), (r * .998, c * .85, 2, .012, 0, -.032 * r)], PLASTIC, bout if d0 else None, 8 if d0 else 4)
    save('v_' + e['id'] + '_rotor' + ('_1' if e['niv'] else ''), E)
def rotorq3(e, r, n, c, bout=ACCENT): # rotor de queue
    d0 = e['d0']; E = Mesh(); E.lathe([(-.10, .035), (-.03, .05), (-.03, .09), (.03, .09), (.05, .05), (.085, .0005)], (0, 0, 0), (0, 0, 1), 14 if d0 else 7, METAL)
    for b in np.arange(n) * 2 * PI / n: u = A(np.cos(b), np.sin(b), 0); E.bar([u * .05, u * .20], .05, .030, METAL, (0, 0, 1), .4); pale(E, (0, 0, 0), u, (0, 0, 1), [(.17, c * .55, 10, .014, 0, 0), (.30, c, 10, .014, 0, 0), (r * .86, c, 7, .010, 0, 0), (r * .995, c * .86, 7, .007, 0, 0)] if d0 else [(.17, c * .7, 10, .014, 0, 0), (r * .995, c, 7, .008, 0, 0)], PLASTIC, bout if d0 else None, 8 if d0 else 4)
    save('v_' + e['id'] + '_rotorq' + ('_1' if e['niv'] else ''), E)
def etoile(C, x, y, n, r0, r1, d0, carter=METAL): # moteur en étoile : carter, cylindres à ailettes, culasses, tiges
    C.lathe([(-.20, r0 * 1.1), (.02, r0 * 1.1), (.06, r0 * .92), (.13, r0 * .62), (.17, r0 * .40), (.18, .05)], (x, y, 0), (1, 0, 0), 20 if d0 else 8, carter, sharp=(1,))
    if not d0: [C.bar([A(x - .05, y, 0) + A(0, np.sin(b), np.cos(b)) * q for q in (r0, r1)], .12, .10, METAL, (1, 0, 0), .4, False) for b in np.arange(n) * 2 * PI / n + PI / 2]; return
    for b in np.arange(n) * 2 * PI / n + PI / 2:
        u, t = A(0, np.sin(b), np.cos(b)), A(0, np.cos(b), -np.sin(b)); d = r1 - r0; K = [(0, .050)] + [q for i in range(4) for q in ((d * (.12 + .17 * i), .054), (d * (.16 + .17 * i), .074), (d * (.22 + .17 * i), .074), (d * (.26 + .17 * i), .054))] + [(d * .84, .066), (d, .062), (d, .0005)] if d0 else [(0, .066), (d, .066), (d, .0005)]; C.lathe(K, A(x - .05, y, 0) + u * r0, u, 9 if d0 else 5, METAL)
        (C.rbox(A(x - .01, y, 0) + u * (r1 - .015), (.12, .045, .070), .014, GLOSS, np.stack([A(1., 0, 0), u, t], 1)), [C.tube([A(x + .045, y, 0) + u * r0 * .9 + t * .03 * s, A(x + .035, y, 0) + u * (r1 - .04) + t * .030 * s], .0075, 5, CHROME, False) for s in (-1, 1)]) if d0 else None
def immat(C, pr, x0, y0, h, txt, mat, w=.05, off=.004, pente=.12): # inscription lisible des deux côtés
    S = {'9': [(.40, .02), (0, -.05), (-.30, .02), (-.42, .2), (-.36, .42), (-.1, .5), (.2, .48), (.4, .3), (.42, 0), (.3, -.35), (.0, -.5), (-.35, -.42)], '3': [(-.4, .4), (-.1, .5), (.25, .45), (.38, .25), (.25, .05), (-.05, .02), (.3, -.05), (.42, -.25), (.3, -.45), (-.1, -.5), (-.42, -.38)], '0': [(0, .5), (.3, .45), (.42, .25), (.42, -.25), (.3, -.45), (0, -.5), (-.3, -.45), (-.42, -.25), (-.42, .25), (-.3, .45), (0, .5)], '-': [(-.28, 0), (.28, 0)], 'F': [(-.35, -.5), (-.35, .46), (.40, .46)], 'f': [(-.35, .02), (.22, .02)]}
    for g in (1, -1):
        for i, c in enumerate(txt):
            for k in ((c, 'f') if c == 'F' else (c,)): L = A(S[k]); q = resample(L, max(4, len(L) + 1)) if DET[0] > .5 else L[::max(1, len(L) // 6)]; P, N = pr.at(np.c_[x0 + g * ((i - (len(txt) - 1) / 2) * h * .78 + q[:, 0] * h * .60 + q[:, 1] * h * pente), y0 + q[:, 1] * h]); mince(lambda: C.bar((P + N * off) * [1, 1, g], w, .004, mat, N * [1, 1, g], .3))
def bulle(e, S, ex=2.2, arcs=(), cd=PAINT, w=.030): # verrière transparente : S = (x, y du bas, hauteur, demi-largeur) ; ceinture et arceaux
    d0, C = e['d0'], e['C']; S = A(sorted(S, key=lambda q: -q[0])); n = 20 if d0 else 9; x = S[0, 0] + (S[-1, 0] - S[0, 0]) * (1 - np.cos(np.linspace(0, PI, n))) / 2; I = lambda x_: np.stack([pch(np.stack([-S[:, 0], S[:, i]], 1), -np.atleast_1d(x_)) for i in (1, 2, 3)], 1); a = np.linspace(-.12, PI + .12, 17 if d0 else 9); sg = lambda v: np.sign(v) * np.abs(v) ** (2 / ex); arc = lambda x_, a, k=0.: (lambda q: np.stack([0 * a + x_, q[0] + (q[1] + k) * sg(np.sin(a)), (q[2] + k) * sg(np.cos(a))], 1))(I(x_)[0])
    g = e['CG'] = Mesh(); W = np.stack([arc(v, a) for v in x]); auto(g, W, GLASS, W.mean(1) - A(0, .05, 0)); n0 = len(C.C); b = np.linspace(0, PI, 17 if d0 else 6)
    q = I(x); [C.bar(np.stack([x, q[:, 0], s * (q[:, 2] + .002)], 1), w, .022, cd, (0, .5, s), .4) for s in (-1, 1)]; C.bar(np.stack([A(x[0], q[0, 0], s * q[0, 2]) for s in (-1, 1)]), w, .022, cd, (1, .5, 0), .4); [C.bar(arc(v, b, .003), w * .9, .020, cd, unit(np.stack([0 * b, np.sin(b), np.cos(b)], 1)), .4, False) for v in (arcs if d0 else arcs[:1])]; masquer(C, n0); return arc
def fauteuil(C, x, y, z=0., k=1., mat=LEATHER, sangle=ACCENT): # siège baquet, caché en vue pilote
    n0 = len(C.C); R = rot((0, 0, 1), .22); C.rbox((x, y, z), (.46 * k, .10, .42 * k), .04, mat, rot((0, 0, 1), .10)); C.rbox((x - .24 * k, y + .34 * k, z), (.10, .66 * k, .42 * k), .045, mat, R); C.rbox((x - .325 * k, y + .72 * k, z), (.09, .16 * k, .24 * k), .035, mat, R); [C.bar([A(x - .17 * k, y + .06, z + s * .09) + [-.02, 0, 0], A(x - .245 * k, y + .34 * k, z + s * .10) + [.055, 0, 0], A(x - .30 * k, y + .62 * k, z + s * .08) + [.048, 0, 0]], .045, .010, sangle, (1, .2, 0), .3) for s in ((-1, 1) if DET[0] > .5 else ())]; masquer(C, n0)
def feu_(M, c, ax, r, d0, mat=LAMP, bague=CHROME, prof=1.):
    if not d0: M.lathe([(-r * 1.1 * prof, r * .5), (.004, r * 1.12)], c, ax, 7, bague); M.lathe([(.004, r * 1.1), (.004 + r * .15, .0005)], c, ax, 7, mat); return
    M.lathe([(-r * 1.3 * prof, .0005), (-r * 1.1 * prof, r * .62), (-r * .3, r * 1.05), (.004, r * 1.12), (.010, r * 1.05), (.004, r * .95)], c, ax, 16 if d0 else 7, bague, sharp=(3,)); M.lathe([(.004, r * .96), (.004 + r * .16, r * .5), (.004 + r * .20, .0005)], c, ax, 14 if d0 else 7, mat)
# ---------- Foudre F-9 : chasseur ; nez à arête vive, double delta sans plan fixe, dérives inclinées, entrées d'air en biseau, tuyères en dents de scie
FFU = [(7.18, 1.865, 1.835, 1.805, .025, .012), (6.70, 1.975, 1.845, 1.72, .17, .09), (5.90, 2.13, 1.875, 1.58, .37, .20), (4.90, 2.30, 1.91, 1.48, .55, .31), (3.60, 2.42, 1.95, 1.43, .72, .40), (2.20, 2.50, 1.98, 1.42, .96, .48), (.60, 2.50, 1.985, 1.44, 1.12, .58), (-1.60, 2.47, 1.975, 1.48, 1.16, .66), (-3.80, 2.44, 1.965, 1.54, 1.10, .70), (-5.42, 2.40, 1.955, 1.58, .98, .66)]
def foudre_coques():
    en = [[(x + (y - 1.95) * .62 * k, y, z) for y, z in ((t, a), (t, mix(a, b, .5)), (t, b), (mix(t, d, .5), b + .02), (d, b - .06), (d, mix(a, b, .5)), (d, a), (mix(t, d, .5), a))] for x, t, d, a, b, k in ((3.30, 2.02, 1.27, .60, 1.24, 1.), (2.75, 2.03, 1.25, .58, 1.28, .8), (1.50, 2.03, 1.27, .54, 1.30, 0), (-.40, 2.02, 1.36, .48, 1.22, 0), (-2.30, 1.98, 1.52, .44, 1.0, 0))]
    return dict(co=(coque([cabine(*q, h=.07) for q in FFU], PAINT, plis={3: [(-5.4, .5), (1., .7), (7., .9)]}, plisx={0: 1., 9: 1.}, matiere=lambda i, j: PLASTIC if 1 <= i <= 3 and j < 2 else None), 2, 1), en=(coque(en, PAINT, ferme=True, plis={0: .5, 2: .8, 4: .8, 6: .5}, plisx={0: .9}), 2, 0))
def foudre_outils(e):
    f = lambda x, k, i: A([(x + (y - 1.95) * i, y, z) for y, z in ((1.985 - k, .635 + k), (1.985 - k, 1.215 - k), (1.60, 1.235 - k), (1.305 + k, 1.155 - k), (1.305 + k, .635 + k))]); return dict(co=[cuve(2.74, 4.74, .30, 2.9, 1.80, .12, PLASTIC, PLASTIC, .98, [(4.74, .20), (4.10, .285), (2.74, .31)])[0]], en=[prisme(f(3.45, 0, .62), f(1.95, .05, .2), PLASTIC, RUBBER)])
def tuyere(H, c, d0): # tuyère à volets, bord en dents de scie
    n = 37 if d0 else 13; a = np.linspace(0, 2 * PI, n); z = np.where(np.arange(n) % 2, .055, -.02) if d0 else np.zeros(n); c = A(c); ring = lambda x, r, k: np.stack([c[0] - x - z * k, c[1] + r * np.cos(a), c[2] + r * np.sin(a)], 1)
    G = np.stack([ring(*q) for q in ((-.05, .500, 0), (.18, .505, 0), (.20, .485, 0), (.55, .465, 0), (.96, .372, 1), (.963, .356, 1))]); auto(H, G, HOT, G.mean(1)); G = np.stack([ring(*q) for q in ((.10, .40, 0), (.35, .425, 0), (.55, .425, 0), (.963, .356, 1))]); H.lathe([(.12, .41), (.12, .0005)], c, (-1, 0, 0), 24 if d0 else 9, JET); auto(H, G, HOT, G.mean(1)); dedans_(H); [H.bar([A(c[0] - .22, c[1] + .487 * np.cos(b), c[2] + .487 * np.sin(b)), A(c[0] - .56, c[1] + .468 * np.cos(b), c[2] + .468 * np.sin(b))], .030, .010, METAL, (0, np.cos(b), np.sin(b)), .3) for b in (np.arange(18) * PI / 9 if d0 else ())]
def foudre_details(e):
    H, C, d0, K = e['H'], e['C'], e['d0'], e['c']; co, en = K['co'], K['en']; vlib.ECO[0] = True
    # voilure double delta, saumons à fuseau
    profil(H, [(3.55, 1.985, .62, 7.10, 0, .026), (2.05, 1.98, 1.22, 5.55, 0, .034), (.10, 1.965, 2.10, 3.60, 0, .046), (-1.25, 1.94, 3.50, 2.30, 0, .046), (-2.55, 1.915, 4.82, 1.22, 0, .042)], PAINT, 13, 13, 0.); pw = Proj(H, 1, 1, .02, only=[PAINT]); le = lambda z: pch(A([(.62, 3.55), (1.22, 2.05), (2.10, .10), (3.50, -1.25), (4.82, -2.55)]), z)
    H.lathe([(-1.45, .0005), (-1.38, .030), (-1.0, .055), (.6, .055), (1.05, .035), (1.25, .0005)], (-3.05, 1.915, 4.86), (1, 0, 0), 12 if d0 else 6, PAINT2); H.rbox((-2.45, 1.930, 4.915), (.16, .045, .035), .012, TURN); H.rbox((-4.46, 1.915, 4.86), (.06, .05, .05), .015, TAIL)
    for L in ([(-2.92, 1.35), (-2.86, 2.15), (-3.02, 3.4), (-3.30, 4.70)], [(-2.92, 1.35), (-3.45, 1.36)], [(-2.93, 2.92), (-3.55, 2.92)], list(zip(le(np.linspace(1.95, 4.7, 8)) - .22, np.linspace(1.95, 4.7, 8))), [(1.2, 1.35), (-2.8, 1.35)]): joint_(H, pw, L, .018, off=.007, pas=.25)
    q = np.linspace(1.75, 3.55, 7 if d0 else 4); [pw.strip(H, np.c_[le(q) - a, q], np.c_[le(q) - b, q], m_, .014, 3, n=12) for a, b, m_ in ((.50, .98, PAINT2), (1.04, 1.12, ACCENT))]
    # dérives inclinées, gouvernes, bouts foncés, quilles ventrales
    profil(H, [(-1.75, 2.36, .82, 3.15, 0, .050), (-2.70, 3.05, 1.02, 2.28, 0, .050), (-3.75, 3.80, 1.24, 1.42, 0, .048), (-4.42, 4.28, 1.38, .88, 0, .042)], PAINT, 11, 6, 0., vert=True); pf = Proj(H, 2, 1, .02, only=[PAINT]); pf.strip(H, [(-3.90, 3.86), (-5.10, 3.86)], [(-4.40, 4.245), (-5.24, 4.245)], PAINT2, .008, 3, n=5); pf.strip(H, [(-3.80, 3.78), (-5.10, 3.78)], [(-3.87, 3.835), (-5.10, 3.835)], ACCENT, .008, 2, n=5); [joint_(H, pf, L, .014, off=.007, pas=.25) for L in ([(-4.20, 2.62), (-4.86, 3.74)], [(-4.18, 2.62), (-4.85, 2.62)])]
    panneau(H, [(-2.6, 1.62), (-4.5, 1.62), (-4.7, 1.28), (-3.5, 1.24)], yx(lambda q: .86 + (1.62 - q[:, 1]) * .42), (0, .35, 1), .028, PAINT, .08); immat(C, pf, -3.45, 2.92, .36, '9', WHITE, .055, .006) if d0 else None
    # tuyères, carénage arrière, feux de formation
    tuyere(H, (-5.40, 1.97, .52), d0); C.bar([(-4.9, 2.26, 0), (-5.6, 2.10, 0), (-5.95, 1.98, 0)], [.36, .24, .08], .16, PAINT, (0, 1, 0), .5); C.rbox((-5.965, 1.98, 0), (.05, .06, .05), .015, TAIL)
    for L in ([(5.22, 2.04), (4.76, 2.06)], [(-2.3, 2.16), (-3.1, 2.15)]): suit(H, co.sd, L, .045, .010, NEON, .002, 3, .4)
    # dos : arête, aérofreins, antennes, grilles
    C.bar(spline([(2.95, 2.44, 0), (1.6, 2.545, 0), (-1.5, 2.56, 0), (-4.4, 2.47, 0), (-5.0, 2.41, 0)], 14 if d0 else 6), np.interp(np.linspace(0, 1, 14 if d0 else 6), [0, .3, 1], [.10, .26, .16]), .12, PAINT, (0, 1, 0), .6)
    if d0:
        tp = co.tp; [suit(H, tp, [(x, .30), (x - .05, .56)], .055, .012, PLASTIC, .002, 3, .4, False) for x in (-.2, -.34, -.48, -.62, -3.4, -3.52, -3.64)]; [panneau(C, [(x, y), (x - .30, y), (x - .36, y + h), (x - .22, y + h)], yx(0.), (0, 0, 1), .018, PLASTIC, .02) for x, y, h in ((1.1, 2.58, .20), (-1.9, 2.58, .16))]; panneau(C, [(4.0, 1.46), (3.7, 1.45), (3.62, 1.28), (3.76, 1.28)], yx(0.), (0, 0, 1), .018, PLASTIC, .02)
        [en.sd.line(H, L, .012, RUBBER, .003) for L in ([(1.9, 2.0), (1.75, 1.32)], [(.2, 1.98), (.1, 1.42)])]; [suit(H, en.sd, [(x, 1.80), (x - .10, 1.62)], .035, .010, PLASTIC, .002, 3, .4, False) for x in (1.45, 1.33, 1.21, 1.09)]
    # nez : perche, sondes, bande antireflet
    C.tube([(7.10, 1.835, 0), (7.36, 1.835, 0), (7.37, 1.835, 0), (7.60, 1.835, 0)], [.022, .018, .010, .004], 8 if d0 else 5, METAL); [H.tube([co.sd.at([[6.15, 1.80]])[0][0], co.sd.at([[6.15, 1.80]])[0][0] + [.10, -.02, .06]], .010, 5, METAL)] if d0 else None
    [joint_(H, co.sd, L, .012) for L in ([(6.42, 1.80), (6.42, 1.99)], [(5.38, 1.56), (5.38, 2.17)], [(3.35, 1.50), (3.35, 2.36)], [(-4.55, 1.62), (-4.55, 2.34)])]
    immat(C, co.sd, 4.45, 1.76, .22, 'F-9', WHITE, .032, .009) if d0 else None
    # poste de pilotage et verrière
    bulle(e, [(5.22, 2.245, .02, .10), (4.75, 2.285, .30, .29), (4.05, 2.33, .56, .375), (3.35, 2.365, .60, .385), (2.55, 2.43, .40, .32), (1.75, 2.485, .16, .18), (1.25, 2.50, .03, .06)], 2.15, (4.28, 2.72), PAINT, .036); fauteuil(C, 3.60, 1.98, 0, 1.05, LEATHER, ACCENT); n0 = len(C.C); C.rbox((4.52, 2.26, 0), (.34, .20, .50), .05, PLASTIC); C.rbox((4.34, 2.20, 0), (.03, .20, .42), .01, GLOSS); C.rbox((4.44, 2.45, 0), (.10, .14, .12), .02, METAL); masquer(C, n0)
    # train d'atterrissage : jambes, contrefiches, compas, trappes
    C.tube([(4.44, 1.60, 0), (4.38, .78, 0)], .062, 12 if d0 else 6, METAL); C.tube([(4.385, .84, 0), (4.35, .30, 0)], .038, 10 if d0 else 5, CHROME); C.tube([(4.95, 1.52, 0), (4.41, .95, 0)], .026, 7 if d0 else 4, METAL); [C.bar([(4.355, .60, s * .02), (4.352, .50, s * .125), (4.35, .28, s * .125)], .05, .024, METAL, (0, .1, s), .4) for s in (-1, 1)]; roue_(C, 4.35, 0, .28, .17, d0); C.tube([(4.35, .28, -.13), (4.35, .28, .13)], .025, 8 if d0 else 5, METAL); feu_(H, (4.46, 1.08, .10), (1, -.05, 0), .075, d0); H.tube([(4.40, 1.08, 0), (4.40, 1.08, .10)], .018, 6, METAL)
    panneau(H, [(4.95, 1.52), (4.05, 1.50), (4.10, 1.12), (4.85, 1.16)], yx(lambda q: .25 + (1.5 - q[:, 1]) * .25), (0, .2, 1), .022, PAINT, .05)
    H.tube([(-.52, 1.50, 1.02), (-.62, .92, 1.27)], .085, 12 if d0 else 6, METAL); H.tube([(-.60, 1.0, 1.24), (-.70, .40, 1.40)], .050, 10 if d0 else 5, CHROME); H.tube([(.25, 1.45, .95), (-.60, .98, 1.24)], .030, 7 if d0 else 4, METAL); H.tube([(-.70, .38, 1.36), (-.70, .38, 1.50)], .045, 8 if d0 else 5, METAL); roue_(H, -.70, 1.55, .38, .22, d0)
    panneau(H, [(.30, 1.42), (-1.15, 1.42), (-1.10, .98), (.12, 1.02)], yx(lambda q: 1.24 + (1.42 - q[:, 1]) * .42), (0, .4, 1), .024, PAINT, .06)
    if d0: H.bar([(-.60, .84, 1.275), (-.47, .67, 1.31), (-.645, .50, 1.365)], .045, .018, METAL, (0, 0, 1), .4); C.bar([(4.36, .80, 0), (4.22, .66, 0), (4.345, .52, 0)], .040, .016, METAL, (0, 0, 1), .4); durite(H, [(-.58, 1.1, 1.17), (-.76, .85, 1.26), (-.76, .55, 1.36), (-.70, .42, 1.40)], .012, RUBBER, 9, 5)
    vlib.ECO[0] = False
V['foudre'] = (dict(coques=foudre_coques(), outils=foudre_outils, details=foudre_details, coins=(12, 78)), [])
def double(C, f): q = Mesh(); f(q); C.join(q).join(q, True) # décor posé sur les deux faces d'une pièce du milieu
# ---------- pièces communes des deux avions à aile haute
def empennage(e, y, dv, st, c0=PAINT2): # dérive et stabilisateur, gouvernes contrastées
    H, C, d0 = e['H'], e['C'], e['d0']; profil(C, dv, PAINT, 15 if d0 else 11, 13 if d0 else 5, 0., vert=True); pf = Proj(C, 2, 1, .02, only=[PAINT]); a, b = dv[1], dv[-1]; te = lambda q: q[0] - q[3]; h0, h1 = a[1] - .10, b[1] - .10; f = lambda k: (mix(te(a), te(b), (k - a[1]) / (b[1] - a[1]))); double(C, lambda q: (pf.strip(q, [(f(h0) + .42, h0), (f(h1) + .36, h1)], [(f(h0) + .05, h0), (f(h1) + .03, h1)], c0, .008, 4, n=8), pf.line(q, [(f(h0) + .45, h0 - .08), (f(h1) + .385, h1 + .06)], .012, RUBBER, .009, step=.25))); C.rbox((te(b) - .01, b[1] - .06, 0), (.05, .06, .04), .013, TAIL)
    profil(H, st, PAINT, 11, 3 if len(st) < 3 else 5, 0.); ps = Proj(H, 1, 1, .02, only=[PAINT]); a, b = st[0], st[-1]; joint_(H, ps, [(te(a) + .36, .15), (te(b) + .26, b[2] - .02)], .014, off=.007, pas=.25)
def voile_haute(e, st, zf): # aile haute : volet, aileron, bouchons, feux, phare
    H, d0 = e['H'], e['d0']; profil(H, st, PAINT, 13, 9, -.5); pw = Proj(H, 1, 1, .02, only=[PAINT]); S = A(st); te = lambda z: np.interp(z, S[:, 2], S[:, 0] - S[:, 3]); zb = S[-1, 2] - .35; [joint_(H, pw, L, .016, off=.008, pas=.3) for L in ([(te(.7) + .40, .7), (te(zf) + .40, zf)], [(te(zf) + .40, zf), (te(zb) + .34, zb)], [(te(zf) + .42, zf), (te(zf) + .03, zf)], [(te(zb) + .34, zb), (te(zb) + .03, zb)])]; return pw, te
if __name__ == '__main__': lancer(V)
