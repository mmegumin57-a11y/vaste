# Freins de l'atelier : freins.vmsh (disque, étrier et moyeu par niveau) et freins.json (place exacte dans chaque roue, liseré du pneu, chandelle).
# À relancer après un changement de roue, de jante ou de carrosserie : PYTHONUTF8=1 python freins.py
# Repère de travail : x avant, y haut, z droite. Cotes données pour une jante de rayon JR, mises à l'échelle dans modele.gd (_freins).
import json, os, glob
from vlib import *
from atelier import lire, matd, MOD
JR = .284; AX = (0, 0, 1.); O3 = (0, 0, 0)
NIV = [dict(R=.196, e=.010, arc=.62, p=1, h=1.02), dict(R=.224, e=.014, arc=.80, p=2, h=1.045), dict(R=.234, e=.016, arc=1.02, p=2, h=1.04), dict(R=.241, e=.018, arc=1.30, p=3, h=1.035)]
def disque_(lv): # couronne frottante (COLOR.g : niveau, lu par le shader), ailettes, chapeau et vis
    q = NIV[lv]; R, e = q['R'], q['e']; ri = R * (.58 if lv < 3 else .60); M = Mesh(); g = [0, .25, .5, .75][lv]
    for s in (1, -1): M.lathe([(s * e, ri), (s * e, R - .0025), (s * (e - .002), R)][::-s], O3, AX, 72, DISC, (1,), g=g)
    if lv == 0: M.lathe([(-e + .002, R), (e - .002, R)], O3, AX, 60, DISC, ao=.7)
    else: # disque ventilé : fente sombre et ailettes
        M.lathe([(-e + .002, R), (-e * .45, R)], O3, AX, 72, DISC, ao=.8); M.lathe([(e * .45, R), (e - .002, R)], O3, AX, 72, DISC, ao=.8); M.lathe([(-e * .45, R - .010), (e * .45, R - .010)], O3, AX, 48, RUBBER, ao=.2)
        for a in np.linspace(0, 2 * PI, 44, endpoint=False): M.box((np.cos(a) * (R - .006), np.sin(a) * (R - .006), 0), (.011, .0035, e * .92), DISC, rot(AX, a + .25), ao=.7)
    ch = [PLASTIC, METAL, METAL, GLOSS][lv]; M.lathe([(e * .4, ri * 1.015), (e + .003, ri * 1.01), (e + .005, ri * .955), (e + .018, ri * .90), (e + .022, ri * .84), (e + .022, .034), (e + .018, .030)], O3, AX, 48, ch, (1, 2, 3, 4, 5)); M.lathe([(-e - .004, .02), (-e - .004, ri * .9), (-e * .4, ri * 1.01)], O3, AX, 32, METAL, (1,), ao=.4)
    if lv: # chapeau vissé
        nb = [0, 8, 10, 12][lv]
        for a in np.arange(nb) * 2 * PI / nb: boulon(M, A(np.cos(a) * ri * .975, np.sin(a) * ri * .975, e + .004), AX, .0062, CHROME)
    M.lathe([(e + .018, .036), (e + .030, .034), (e + .036, .027), (e + .036, .0005)], O3, AX, 28, [RUBBER, METAL, METAL, METAL][lv], (1, 2))
    for i in range(5): a = i * 2 * PI / 5 + .3; M.lathe([(e + .021, .0068), (e + .046, .0066), (e + .048, .0050), (e + .048, .0004)], (np.cos(a) * .056, np.sin(a) * .056, 0), AX, 10, METAL, (1, 2)) # goujons
    return M
def etrier_(lv): # à cheval sur le disque, centré sur l'avant (+x)
    q = NIV[lv]; R, e, arc = q['R'], q['e'], q['arc']; M = Mesh(); a = np.linspace(-arc / 2, arc / 2, 25 if lv else 15); w = e + .006; T = .024 if lv else .019; r1 = R * q['h'] + .004; r0 = R * (.70 if lv else .74)
    bo = np.clip((1 - np.abs(a) / (arc / 2)) / .22, 0, 1) ** .5; S = []
    for i, t in enumerate(a): # section en U fermé ; les bouts s'amincissent
        k = bo[i]; ro = r1 - .010 * (1 - k); ri = r0 + (.030 if lv else .020) * (1 - k); zo = w + T * (.55 + .45 * k); pr = [(-zo, ri + .008), (-zo, ro - .008), (-zo + .008, ro), (zo - .008, ro), (zo, ro - .008), (zo, ri + .008), (zo - .008, ri), (w, ri), (w, R + .002), (-w, R + .002), (-w, ri), (-zo + .008, ri)]; S.append([(r * np.cos(t), r * np.sin(t), z) for z, r in pr])
    S = np.array(S); n = S.shape[1]; cen = S.mean(1)
    for j in range(n):
        P = np.stack([S[:, j], S[:, (j + 1) % n]], 1); d = P.mean(1) ; nr = np.cross(P[len(a) // 2 + 1, 0] - P[len(a) // 2, 0], P[len(a) // 2, 1] - P[len(a) // 2, 0]); c = P[len(a) // 2].mean(0); z_, r_ = c[2], np.hypot(c[0], c[1]); dehors = A(np.cos(0) * 0 + (r_ - (R + .002 + r1) / 2 if j not in (7, 8, 9) else (R - r_ if j == 8 else 0)), 0, 0)
        out = {0: (0, 0, -1), 1: (1, 0, -1), 2: (1, 0, 0), 3: (1, 0, 1), 4: (0, 0, 1), 5: (-1, 0, 1), 6: (-1, 0, 0), 7: (0, 0, -1), 8: (-1, 0, 0), 9: (0, 0, 1), 10: (-1, 0, 0), 11: (-1, 0, -1)}[j]; M.grid(P, CALIPER, bool(np.dot(nr, out) < 0), ao=.45 if j in (7, 8, 9) else 1.)
    for i, sg in ((0, -1), (-1, 1)): # bouts
        for I in ([0, 1, 2, 9, 10, 11], [3, 4, 5, 6, 7, 8], [2, 3, 8, 9]):
            P = S[i][I]; c = P.mean(0); V = np.concatenate([[c], P]); nr = A(-np.sin(a[i]), np.cos(a[i]), 0) * sg; f = []
            for k in range(len(P)): t = [0, k + 1, (k + 1) % len(P) + 1]; f.append(t if np.cross(V[t[1]] - V[0], V[t[2]] - V[0]).dot(nr) > 0 else t[::-1])
            M.add(V, np.tile(nr, (len(V), 1)), f, CALIPER)
    zf = w + T; rm = (r0 + R) / 2 + .004; ap = np.linspace(-1, 1, q['p']) * arc * (.0 if q['p'] == 1 else (.20 if q['p'] == 2 else .27))
    for t in ap: c = A(np.cos(t) * rm, np.sin(t) * rm, 0); k = .019 if lv else .021; M.lathe([(zf - .004, k + .003), (zf + .0015, k + .001), (zf + .0055, k - .003), (zf + .0055, k * .55), (zf + .003, k * .45), (zf + .003, .0005)], c, AX, 24, CALIPER, (1, 2, 3, 4)) # logements des pistons
    if lv:
        for t in (ap[:-1] + ap[1:]) / 2: d = A(np.cos(t), np.sin(t), 0); M.bar([d * (r0 + .012) + [0, 0, zf + .001], d * (r1 - .012) + [0, 0, zf + .001]], .009, .005, CALIPER, AX, .4)
        t = arc * .40
        for s in (-1, 1): d = A(np.cos(t * s), np.sin(t * s), 0); boulon(M, d * (r1 - .017) + [0, 0, zf * .985], AX, .0075, CHROME); boulon(M, d * (r1 + .001), d, .0065, CHROME)
        M.rbox((r1 + .0008, 0, 0), (.0022, .075 + .02 * lv, .026), .0008, [0, METAL, WHITE, CARBON][lv]) # plaquette au dos, sans marque
        if lv >= 2: # renforts du pont, plaquettes visibles
            for t in (-arc * .22, arc * .22): d = A(np.cos(t), np.sin(t), 0); M.bar([d * (r1 + .003) + [0, 0, -w], d * (r1 + .003) + [0, 0, w]], .014, .008, CALIPER, d, .5)
    else: boulon(M, (r1 - .012, -.045, w + .010), AX, .008, METAL); boulon(M, (r1 - .012, .045, w + .010), AX, .008, METAL)
    t = arc / 2 - .10; d = A(np.cos(t), np.sin(t), 0); M.lathe([(0, .0045), (.012, .0040), (.013, .0026), (.020, .0026), (.020, .0004)], d * (r1 - .012) + [0, 0, -zf], (0, 0, -1), 8, METAL, (1, 2)) # purgeur
    M.tube(spline([d * (r1 - .020) + [0, 0, -zf + .004], d * (r1 + .010) + [0, 0, -zf - .035], (r1 * .55, .20, -.13), (r1 * .20, .27, -.17)], 22), .0052, 7, METAL if lv > 1 else RUBBER) # durite, tressée aux niveaux 2 et 3
    return M
def moyeu(): # derrière le disque, vu roue démontée : porte-fusée, triangles, combiné ressort-amortisseur, biellette
    M = Mesh(); M.lathe([(-.115, .030), (-.110, .044), (-.040, .050), (-.024, .058), (-.016, .058)], O3, AX, 28, METAL, (1, 2, 3), ao=.6); M.bar([(0, .175, -.085), (0, .06, -.070), (0, -.06, -.070), (0, -.150, -.085)], .060, .040, METAL, AX, .5); M.ball((0, -.160, -.090), .024, METAL); M.ball((0, .185, -.090), .021, METAL)
    for s in (-1, 1): M.tube([(0, -.165, -.095), (s * .16, -.135, -.42)], .017, 10, PLASTIC, ao=.7); M.tube([(0, .190, -.095), (s * .12, .205, -.34)], .013, 10, PLASTIC, ao=.7)
    h = spline([(np.cos(t) * .041 + .0, y, np.sin(t) * .041) for t, y in zip(np.linspace(0, 2 * PI * 6, 97), np.linspace(.05, .30, 97))], 150); R_ = rot((1, 0, 0), -.22); o = A(.02, -.05, -.190); M.tube(h @ R_.T + o, .0085, 7, ACCENT); q = lambda y: A(0, y, 0) @ R_.T + o
    M.tube([q(-.08), q(.10)], .023, 12, METAL); M.tube([q(.08), q(.36)], .011, 10, CHROME); [M.lathe([(-.005, .001), (-.005, .054), (.005, .054), (.005, .001)], q(y), q(1.) - q(0.), 24, METAL, (1, 2)) for y in (.040, .310)]; M.tube([(-.10, -.02, -.080), (-.13, -.015, -.40)], .009, 8, METAL); M.lathe([(-.42, .014), (-.115, .014)], O3, AX, 12, METAL, ao=.6); M.lathe([(-.17, .020), (-.165, .040), (-.115, .046)], O3, AX, 20, RUBBER, ao=.6)
    return M
def chandelle(): # haute de 1, mise à l'échelle sous le bas de caisse
    M = Mesh(); s = .22
    for x in (-1, 1):
        for z in (-1, 1): M.bar([(x * .13, .012, z * .13), (x * .035, .62, z * .035)], .030, .012, ACCENT, unit(A(x, 0, z)), .3)
    for x in (-1, 1): M.box((x * .13, .010, 0), (.030, .018, .29), ACCENT); M.box((0, .010, x * .13), (.29, .018, .030), ACCENT); M.box((x * .092, .24, 0), (.012, .024, .19), ACCENT); M.box((0, .24, x * .092), (.19, .024, .012), ACCENT)
    M.lathe([(.55, .046), (.66, .046), (.66, .001)], O3, (0, 1, 0), 16, ACCENT, (1,)); M.lathe([(.60, .024), (.95, .024)], O3, (0, 1, 0), 12, METAL); M.box((0, .97, 0), (.13, .060, .060), METAL); M.box((0, 1.0, 0), (.05, .012, .066), RUBBER)
    return M
def roue(n): # mesures d'une roue : jante, plan du disque, place libre derrière les rayons, profil du flanc du pneu
    v, _, _, c, f = lire(n)['car']; m = matd(c); r = np.hypot(v[:, 0], v[:, 1]); T = v[f]; mt = m[f[:, 0]]; di = f[mt == DISC].ravel(); assert len(di), n
    R = r[di].max(); z1 = v[di, 2].max(); rim = R / .80; z0 = z1 - .014
    P = T[np.isin(mt, [DISC, RUBBER, PLASTIC, TYRE], invert=True)]; b = np.random.default_rng(1).dirichlet((1, 1, 1), 40); X = np.einsum('kj,njl->nkl', b, P).reshape(-1, 3); X = np.concatenate([X, P.reshape(-1, 3)]); x = np.hypot(X[:, 0], X[:, 1]); s = (x > rim * .56) & (x < rim * .875) & (X[:, 2] > z1); libre = float(X[s, 2].min()) - z0 if s.any() else .2
    G = T[mt == TYRE].reshape(-1, 3); g = np.hypot(G[:, 0], G[:, 1]); Rp = g.max(); L = []
    tt = n in ('j_acier', 'j_cercle') or 'crampon' in n; X = np.einsum('kj,njl->nkl', b, T[mt == TYRE]).reshape(-1, 3); X = np.concatenate([X, G]); x = np.hypot(X[:, 0], X[:, 1])
    for t in (-.0075, -.0025, .0025, .0075): q = rim + (Rp - rim) * (.40 if Rp - rim < .13 else .28) + t; s = np.abs(x - q) < .005; L.append([round(float(X[s, 2].max()) + .0012, 4), round(q, 4)])
    return dict(r=round(rim, 4), z=round(z0, 4), l=round(libre, 4), g=L)
if __name__ == '__main__':
    D = {}
    for i in range(4): D['disque%d' % i] = disque_(i); D['etrier%d' % i] = etrier_(i)
    D['moyeu'] = moyeu(); D['chandelle'] = chandelle(); save('freins', D); print(' '.join('%s %d' % (k, sum(len(f) for f in M.F)) for k, M in D.items()))
    V = json.load(open(os.path.join(MOD, 'vehicules.json'), encoding='utf8')); At = json.load(open(os.path.join(MOD, 'atelier.json'), encoding='utf8')); N = sorted({w['m'] for i in At for w in V[i]['roues']} | {os.path.basename(p)[:-5] for p in glob.glob(MOD + '/j_*.vmsh') if not p.endswith('_1.vmsh')}); J = {n: roue(n) for n in N}
    for n, q in J.items(): print('%-22s jante %.3f  place %.3f%s' % (n, q['r'], q['l'], '   ETROIT' if q['l'] < .052 * q['r'] / JR else ''))
    bas = {}
    for i in At: # dessous de caisse derrière la roue avant gauche : hauteur de la chandelle
        v = lire('v_' + i)['car'][0]; w = [w for w in V[i]['roues'] if w['p'][0] < 0 and w['p'][2] < 0][0]; xw = -w['p'][2] - w['r'] - .30; h = V[i]['la'] / 2; s = (np.abs(v[:, 0] - xw) < .22) & (np.abs(np.abs(v[:, 2]) - h * .70) < .16); bas[i] = [round(float(v[s, 1].min()), 3), round(xw, 3), round(h * .70, 3)]
    J['bas'] = bas; print(bas); open(os.path.join(MOD, 'freins.json'), 'w', encoding='utf8', newline='\n').write(json.dumps(J, separators=(',', ':')).replace('},"', '},\n"') + '\n')
