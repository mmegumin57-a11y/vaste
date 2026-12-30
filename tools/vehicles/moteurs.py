# Un moteur par voiture : cache-culasses, admission, échappement et turbos choisis dans STYLE, du moteur d'origine (0) au stade 3.
# Ajouté au bloc commun par atelier.py. Les couleurs sont dans game/assets/models/moteurs.json, écrit ici : fonte du bloc et une teinte par stade.
# Refaire : python atelier.py moteurs [voitures...], puis python ../alleger.py geo
from vlib import *
F_ = 'fonte' # métal peint à la couleur du bloc
P_, A_, C_, K_, M_, W_ = PLASTIC, ACCENT, CHROME, CARBON, METAL, WHITE
# cache : forme des cache-culasses (lisse, cotes, rond, bosse) ; cm : leur matière par stade ; adm : admission par stade ; tb : {stade: place du turbo} ; coul : [fonte, teinte des stades 0 à 3]
STYLE = {
    'mistral': dict(cache='rond', cm=(P_, A_, F_, A_), adm=('x', 'tubes', 'tubes', 'haut'), tb={0: 'av', 1: 'av', 2: 'av', 3: 'haut'}, coul=['7d8288', '2a2b2e', '1d7a4c', 'd9dde0', 'e06a10']),
    'vesta': dict(cache='lisse', cm=(M_, A_, C_, A_), adm=('nu', 'tubes', 'cornets', 'cornets'), tb={}, coul=['55595e', '31343a', 'b5122a', '5a2d82', 'c9a24a']),
    'kairos': dict(cache='bosse', cm=(P_, A_, K_, A_), adm=('deux', 'haut', 'haut', 'tubes'), tb={0: 'ar', 1: 'ar', 2: 'av', 3: 'haut'}, coul=['3a3d42', '24262a', 'd9a905', '2b6fb5', '9fd41a']),
    'nomade': dict(cache='cotes', cm=(F_, F_, A_, F_), adm=('rond', 'rond', 'tubes', 'cornets'), tb={2: 'ar'}, coul=['4c6140', '3b3f3a', 'b9bfae', 'c26a1c', 'e8e2d0']),
    'livreur': dict(cache='lisse', cm=(P_, F_, A_, F_), adm=('boite', 'boite', 'tubes', 'haut'), tb={0: 'ar', 1: 'ar', 2: 'ar', 3: 'av'}, coul=['5f6b78', '2b2d31', '2f6fd0', '8a9096', 'e85a10']),
    'solane': dict(cache='rond', cm=(P_, A_, M_, K_), adm=('plaque', 'tubes', 'double', 'cornets'), tb={2: 'av'}, coul=['8a8f96', '1e2a44', '2f5fa8', '16407a', 'c7952f']),
    'atlas': dict(cache='cotes', cm=(P_, A_, F_, A_), adm=('boite', 'rond', 'tubes', 'comp'), tb={2: 'ar'}, coul=['4f5a45', '2c2f2a', '5f7a3a', 'b08a4a', 'd46a1a']),
    'chronos': dict(cache='bosse', cm=(M_, C_, K_, C_), adm=('pipes', 'cornets', 'comp', 'double'), tb={3: 'av'}, coul=['9aa0a6', '3a3f45', 'c9ced3', 'e8641a', '2aa5dd']),
    'tempest': dict(cache='lisse', cm=(K_, A_, K_, A_), adm=('deux', 'double', 'tubes', 'cornets'), tb={2: 'ar', 3: 'ar'}, coul=['85898e', '1c2b2b', '14877d', 'e4e7ea', '8fc71e']),
    'brutus': dict(cache='cotes', cm=(F_, C_, C_, A_), adm=('rond', 'rond', 'comp', 'cornets'), tb={}, coul=['c4470c', '9a9ea4', 'd9dce0', '17181b', '1a1b1e']),
    'celeste': dict(cache='rond', cm=(P_, A_, C_, K_), adm=('deux', 'double', 'tubes', 'cornets'), tb={2: 'av'}, coul=['1f3a68', 'b9bec4', '2a5fb0', 'cfd3d8', '8c1220']),
    'titan': dict(cache='lisse', cm=(P_, M_, F_, C_), adm=('boite', 'rond', 'comp', 'double'), tb={3: 'av'}, coul=['28598a', '1c1e22', 'c9ccd0', '2f6ea5', 'e0a010']),
    'bucheron': dict(cache='cotes', cm=(F_, F_, M_, F_), adm=('rond', 'boite', 'tubes', 'comp'), tb={2: 'ar'}, coul=['8c1f16', '26282c', 'd8d4c8', '55595f', 'e0a81c']),
    'comete': dict(cache='bosse', cm=(P_, A_, A_, K_), adm=('x', 'tubes', 'cornets', 'double'), tb={3: 'ar'}, coul=['34373c', '2a2b2e', 'dfe2e5', '6a1f92', 'c21f3c']),
    'neon86': dict(cache='rond', cm=(A_, A_, C_, A_), adm=('pipes', 'double', 'tubes', 'comp'), tb={2: 'av'}, coul=['1b1c20', '4a4d55', 'e0267a', '16a89c', '6a28d9']),
    'selene': dict(cache='bosse', cm=(P_, K_, A_, W_), adm=('plaque', 'cornets', 'double', 'tubes'), tb={2: 'ar', 3: 'ar'}, coul=['44484f', '22252b', '4f62d6', 'aeb6c8', '8a76f0']),
    'ambre61': dict(cache='cotes', cm=(A_, A_, C_, A_), adm=('double', 'cornets', 'double', 'cornets'), tb={}, coul=['9a9c9e', '24262a', '8e1b16', 'b98a3a', 'c9a55a']),
    'aurion': dict(cache='lisse', cm=(A_, A_, K_, W_), adm=('x', 'tubes', 'double', 'cornets'), tb={2: 'av'}, coul=['7b7f85', '9c121b', 'c9971f', '9c121b', '9c121b']),
    'vulcan': dict(cache='rond', cm=(P_, A_, F_, K_), adm=('boite', 'double', 'tubes', 'comp'), tb={2: 'ar'}, coul=['26272b', '1d1e21', 'e8520a', '8a8d92', 'f03a08']),
    'kryos': dict(coul=['5b6670', '1d2a33', '12a0b0', 'dfe8ec', '7a52e0']),
}
def dessus(s, q): # s : style ; q : mesures et outils du bloc (moteur_visible)
    P, S, L, dw, ys, yt, hc, wc, n, vee, tr, cote, tete, ax_a, ax_c, up, Q, bx, cyl, tb, cornets = (q[k] for k in 'P S L dw ys yt hc wc n vee tr cote tete ax_a ax_c up Q bx cyl tb cornets'.split())
    def peint(M, f): # la pièce prend la couleur de la fonte
        k = len(M.C); f()
        for c in M.C[k:]: c[:, 2] = .55
    def mat(M, m, f): return peint(M, lambda: f(METAL)) if m == F_ else f(m)
    pas = [-L * .36 + L * .72 * (i + .5) / max(n, 1) for i in range(n)]; hv = ys + hc + .02; ym = yt - .045; c0i = -(dw * .5 + .085); sans = set()
    peint(q['K'], lambda: bx(q['K'], (0, (q['yb'] + ys) / 2, 0), (L * .965, (ys - q['yb']) * .97, (dw * 1.10 if vee else dw) + .006), .02, METAL, ao=.7)) # bloc peint
    for lv, M in enumerate(Q):
        # ---- cache-culasses
        for s_ in cote:
            c0, RO = tete(M, s_, hc * .5 + .004, (L * .93, .012, wc * .95), .004, RUBBER); u = RO @ up; t = RO @ ax_c; b0 = c0 + u * .006; cm = s['cm'][lv]
            along = lambda a, h, w: b0 + ax_a * a + u * h + t * w
            box = lambda m, a, h, w, d, r: M.rbox(along(a, h, w), S(*d), r, m, RO)
            if s['cache'] == 'cotes': # caisson nervuré en long, vis au milieu
                mat(M, cm, lambda m: (box(m, 0, .022, 0, (L * .90, .044, wc * .84), .008), [box(m, 0, .047, k * wc * .155, (L * .84, .012, .008), .002) for k in (-2, -1, 0, 1, 2)]))
                [boulon(M, along(a, .054, 0), u, .009, CHROME) for a in (-L * .30, 0, L * .30)]
            elif s['cache'] == 'rond': # deux arbres à cames sous des tunnels ronds
                r = wc * .22
                for k in (-1, 1):
                    mat(M, cm, lambda m: M.lathe([(-L * .455, .001), (-L * .455, r * .85), (-L * .44, r), (L * .44, r), (L * .455, r * .85), (L * .455, .001)], along(0, .024, k * wc * .23), ax_a, 20, m, sharp=(1, 4)))
                box(METAL if cm != METAL else PLASTIC, 0, .014, 0, (L * .88, .028, wc * .88), .006)
                [M.lathe([(-.004, .015), (.014, .014), (.018, .009), (.018, .0005)], along(a, .034, 0), u, 10, CHROME if lv else RUBBER) for a in np.linspace(-L * .36, L * .36, n)]
            elif s['cache'] == 'bosse': # une bosse par cylindre
                mat(M, cm, lambda m: (box(m, 0, .012, 0, (L * .90, .024, wc * .86), .008), [box(m, a * 1.22, .034, 0, (L * .72 / n * .86, .036, wc * .70), .013) for a in pas]))
                [M.lathe([(-.004, .013), (.010, .012), (.012, .0005)], along(a * 1.22, .052, 0), u, 10, METAL if lv else GLOSS) for a in pas]
            else: # caisson lisse, bandeau et bobines
                mat(M, cm, lambda m: box(m, 0, .026, 0, (L * .91, .052, wc * .86), .020)); box([GLOSS, METAL, ACCENT, ACCENT][lv] if cm != [GLOSS, METAL, ACCENT, ACCENT][lv] else METAL, 0, .053, 0, (L * .80, .006, wc * .26), .002)
                [M.lathe([(-.004, .016), (.008, .014), (.012, .0005)], along(a * 1.2, .054, 0), u, 8, RUBBER) for a in pas]
        # ---- admission
        a = s['adm'][lv]; pm = [P_, M_, M_, K_][lv]; bout = lambda c, y, r, m: [cyl(M, [(-.012, r * .6), (-.012, r * 1.12), (.012, r * 1.12), (.012, .001)], (k * L * .40, y, c), ax_a, 22, m, (1, 2)) for k in (-1, 1)]
        if a in ('rond', 'comp', 'cornets', 'boite', 'nu'): sans.add(lv)
        cc = 0 if vee else c0i; base = hv if vee else ys + .02
        def pipes(y, m, r, c=0.):
            for s_ in (-1, 1):
                for x in pas: tb(M, [(x, y, c + s_ * .040), (x, y + .004, s_ * .095), (x, y - .035, s_ * .130), (x, hv - .012, s_ * .108)], r, m, 10)
        def rails(m):
            if vee: [tb(M, [(-L * .42, hv + .030, k * .112), (L * .42, hv + .030, k * .112)], .009, m, 8) for k in (-1, 1)]
            else: tb(M, [(-L * .38, ys + .115, -(dw * .5 + .02)), (L * .38, ys + .115, -(dw * .5 + .02))], .009, m, 8)
        def cotieres(m): [tb(M, [(x, ys + .07, -(dw * .5 + .06)), (x, ys + .090, -(dw * .5 + .005)), (x, ys + .045, -dw * .32)], .020, m, 10) for x in pas]
        if a == 'rond': # filtre rond sur carburateur, comme autrefois
            r = min(.150, dw * .42) if vee else .098; ts = (0,) if n < 6 else (-L * .22, L * .22); h = yt - .008
            for x in ts:
                bx(M, (x, (base + h) / 2 - .02, cc), (.12, max(h - base - .03, .02), .10), .010, METAL)
                M.lathe([(-.062, .001), (-.062, r * .96), (-.056, r), (-.050, r), (-.050, r * .93)], P(x, h, cc), up, 36, CHROME if lv else GLOSS, sharp=(1, 2, 3)); M.lathe([(-.050, r * .92), (-.016, r * .92)], P(x, h, cc), up, 40, WHITE if lv == 0 else ACCENT)
                mat(M, [F_, CHROME, CHROME, CHROME][lv], lambda m: M.lathe([(-.016, r * .93), (-.016, r), (-.010, r), (-.004, r * .80), (-.002, r * .25), (-.002, .001)], P(x, h, cc), up, 36, m, sharp=(1, 2))); M.lathe([(-.002, .013), (.006, .011), (.006, .0005)], P(x, h, cc), up, 10, METAL)
            if not vee: cotieres(METAL)
            else: bx(M, (0, base + .004, 0), (L * .74, .030, .20), .012, METAL)
        elif a == 'comp': # compresseur à lobes entre les culasses, entraîné par courroie
            h = yt - .010; b = hv - .004; mat(M, METAL if lv < 3 else ACCENT, lambda m: (bx(M, (0, (b + h) / 2 - .008, 0), (L * .66, h - b - .016, .175), .018, m), [bx(M, (x, h - .020, 0), (.010, .014, .168), .003, m) for x in np.linspace(-L * .29, L * .29, 9)]))
            bx(M, (0, h - .004, 0), (L * .36, .016, .110), .005, [P_, CHROME, ACCENT, CARBON][lv]); [boulon(M, P(k * L * .15, h + .004, j * .040), up, .006, CHROME) for k in (-1, 1) for j in (-1, 1)]
            cyl(M, [(-.05, .001), (-.05, .046), (.0, .052), (.012, .052), (.012, .040), (.030, .040), (.030, .001)], (L * .42, (b + h) / 2, 0), ax_a, 26, CHROME, (1, 2, 3, 4, 5)); [tb(M, [(L * .455, (b + h) / 2, k * .044), (L * .47, ys * .62, k * .058)], .007, RUBBER, 6) for k in (-1, 1)]
        elif a == 'cornets':
            if vee:
                bx(M, (0, hv + .004, 0), (L * .86, .034, .235), .012, [M_, M_, K_, K_][lv]); [cornets(M, P(x, hv + .018, k * .056), yt - .006, min(.047, L * .72 / n * .47)) for x in pas for k in (-1, 1)]
                [tb(M, [(x, hv + .030, k * .108), (x, hv - .012, k * .135)], .008, CHROME, 8) for x in pas for k in (-1, 1)]
            else: bx(M, (0, ys + .045, c0i + .010), (L * .88, .040, .095), .012, M_ if lv < 3 else K_); [cornets(M, P(x, ys + .062, c0i + .010), yt - .020, .046) for x in pas]
            rails(ACCENT)
        elif a == 'double': # deux collecteurs jumeaux et leurs conduits croisés
            for k in (-1, 1): mat(M, [P_, A_, A_, K_][lv], lambda m: cyl(M, [(-L * .40, .001), (-L * .40, .038), (-L * .38, .043), (L * .38, .043), (L * .40, .038), (L * .40, .001)], (0, ym, k * .062), ax_a, 22, m, (1, 4))); bout(k * .062, ym, .040, [METAL, CHROME, CHROME, ACCENT][lv])
            pipes(ym - .012, METAL if lv else GLOSS, .017 if n < 6 else .013)
            if lv > 1: rails(ACCENT)
        elif a == 'haut': # gros collecteur posé sur le moteur
            h = yt - .034; mat(M, [P_, F_, A_, K_][lv], lambda m: bx(M, (0, h, -.02), (L * .84, .060, .15), .026, m)); [bx(M, (x, h + .029, -.02), (.012, .007, .115), .003, CHROME if lv < 3 else ACCENT) for x in pas]
            [tb(M, [(x, h, -.085), (x, h - .02, -.150), (x, ys + .045, -(dw * .5 + .05)), (x, ys + .02, -dw * .40)], .019, METAL if lv < 3 else CHROME, 10) for x in pas]
        elif a == 'nu': bx(M, (0, ys + .06, c0i), (L * .84, .075, .085), .030, PLASTIC); cotieres(PLASTIC)
        elif a == 'boite': # boîte à air large, deux gros conduits
            h = yt - .040; w = .30 if vee else .20; bx(M, (L * .20, h, 0 if vee else -.05), (L * .42, .066, w), .020, [P_, F_, M_, K_][lv] if lv != 1 else ACCENT); [bx(M, (L * .20 + x, h + .034, 0 if vee else -.05), (.008, .006, w * .8), .002, GLOSS) for x in np.linspace(-L * .15, L * .15, 6)]
            [tb(M, [(0, h, k * .075 - (.05 if not vee else 0)), (-L * .16, h + .004, k * .070 - (.05 if not vee else 0)), (-L * .34, h - .010, k * .055 - (.05 if not vee else 0)), (-L * .40, h - .055, k * .05 - (.05 if not vee else 0))], .029, RUBBER, 14) for k in (-1, 1)]
            if not vee: cotieres(PLASTIC)
        elif a == 'pipes': bx(M, (0, ym + .004, 0), (L * .82, .062, .10), .028, PLASTIC); pipes(ym + .006, METAL, .020 if n < 6 else .015); bx(M, (0, ym + .036, 0), (L * .5, .005, .035), .002, ACCENT)
        elif a in ('plaque', 'x', 'deux'): # caches d'origine
            w = .24 if vee else wc * 1.05; h = ym if vee else yt - .022; e = .052 if vee else .026
            if a == 'plaque': bx(M, (0, h, 0), (L * .86, e, w), .022 if vee else .011, PLASTIC); [bx(M, (0, h + e / 2, k * w * .28), (L * .70, .008, .010), .003, GLOSS) for k in (-1, 0, 1)]; bx(M, (-L * .22, h + e / 2 + .003, 0), (.12, .006, w * .28), .002, CHROME)
            elif a == 'x': # croix par-dessus un cache mat
                bx(M, (0, h - .006, 0), (L * .84, e * .8, w * .96), .012, PLASTIC); y = h + e * .5 - .002
                for k in (-1, 1): M.bar(np.linspace(P(-L * .39, y, -k * w * .42), P(L * .39, y, k * w * .42), 4), .034, .012, GLOSS if s['coul'][1][0] in '12' else ACCENT, up, .3)
                M.lathe([(-.004, .040), (.010, .038), (.014, .020), (.014, .0005)], P(0, y, 0), up, 28, CHROME, sharp=(1, 2))
            else: # deux coques, métal nervuré au milieu
                [bx(M, (0, h, k * w * .33), (L * .84, e, w * .30), .012, PLASTIC) for k in (-1, 1)]; bx(M, (0, h - .008, 0), (L * .80, e * .7, w * .36), .008, METAL); [bx(M, (x, h + e * .35 - .006, 0), (.010, .012, w * .30), .003, METAL) for x in np.linspace(-L * .34, L * .34, 9)]
            if not vee: bx(M, (0, ys + .06, c0i), (L * .84, .075, .085), .030, PLASTIC); cotieres(PLASTIC)
        else: # tubes : collecteur central et un conduit par cylindre
            if vee: mat(M, [P_, M_, A_, K_][lv], lambda m: bx(M, (0, ym + .004, 0), (L * .80, .070, .12), .030, m)); pipes(ym + .010, METAL, .019 if n < 6 else .015); [bx(M, (x, ym + .040, 0), (.010, .006, .09), .002, CHROME if lv > 1 else GLOSS) for x in np.linspace(-L * .3, L * .3, 5)]
            else: mat(M, [P_, M_, F_, K_][lv], lambda m: bx(M, (0, ys + .06, c0i), (L * .84, .078, .088), .030, m)); cotieres(METAL)
            if lv > 1: rails(ACCENT)
        # ---- échappement et turbos
        ou = s['tb'].get(lv); sa = -1 if ou == 'ar' else 1; tx = L * .30 * sa; r = (.050, .054, .062, .068)[lv] if vee else (.056, .064, .072, .086)[lv]
        for s_ in (cote if vee else (1,)):
            c_ = s_ * (dw * .5 + .055 if not vee else dw * .55 + .055); he = [METAL, METAL, HOT, CHROME][lv]
            if lv == 0: bx(M, (0, ys - .03, c_ - s_ * .02), (L * .82, .07, .05), .015, METAL)
            else: [tb(M, [(x, ys + .005, c_ - s_ * .06), (x, ys - .02, c_ + s_ * .015), (x * .8 + tx * .15, ys - .10, c_ + s_ * .02), (tx * .5, ys - .16, c_)], .016, he, 9) for x in pas]
            if not ou: continue
            y = ys - .005 if ou != 'haut' else ys + hc * .6; ce = P(tx, y, c_ + s_ * (.055 if ou != 'haut' else .030)); e1 = ax_c * s_; al = np.linspace(0, 2 * PI * .94, 26)
            M.tube(np.array([ce + (e1 * np.cos(t) + up * np.sin(t)) * r * .78 for t in al]), np.linspace(.040, .018, 26) * r / .072, 12, [METAL, METAL, CHROME, ACCENT][lv]); M.lathe([(-.05, .001), (-.05, r * .5), (-.015, r * .72), (.02, r * .74), (.05, r * .52), (.075, r * .52), (.075, r * .42), (.03, r * .36), (.03, .0005)], ce, ax_a * sa, 26, CHROME if lv else METAL, sharp=(1, 4, 5, 6, 7))
            M.lathe([(-.055, .001), (-.055, r * .66), (-.03, r * .82), (.02, r * .82), (.03, r * .5)], ce - ax_a * sa * .095, ax_a, 26, HOT, sharp=(1,))
            y2 = ym - .01 if vee else ys + .10; tb(M, [(tx, ys + .07, c_ + s_ * .05), (tx * 1.4, ys + .10, c_ + s_ * .03), (sa * L * .45, y2, c_ * .4), (sa * L * .41, ym if vee else ys + .07, 0 if vee else c0i)], .024 + .003 * lv, CHROME if lv else RUBBER, 14)
    return sans
