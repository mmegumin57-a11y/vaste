# Atelier des engins sans cabine de voiture (monoplace, motos, bateaux, avions...) : plusieurs coques lissées, découpées une par une, puis habillées. Outils de base : forge.py.
# Repère de travail : x avant, y haut, z droite ; tout est dessiné à droite (z > 0) puis recopié à gauche, sauf les pièces du milieu (C).
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
from mathutils.geometry import tessellate_polygon
import vlib
# ---------- 1. coques
def anneau(x, yc, hu, hd, w, e=2.4, n=7, zc=None): # section superelliptique ; zc=None : demi-section du milieu (haut -> bas), sinon section fermée décalée ; e : un exposant, ou (haut, bas)
    a = np.linspace(PI / 2, -PI / 2, n) if zc is None else np.linspace(PI / 2, -1.5 * PI, n + 1)[:-1]; e = np.where(np.sin(a) > 0, *(e if np.ndim(e) else (e, e))); p = lambda v: np.sign(v) * np.abs(v) ** (2 / e); s, c = np.sin(a), np.where(np.abs(np.cos(a)) < 1e-9, 0, np.cos(a)); return [(x, float(yc + (hu if q > 0 else hd) * np.sign(q) * abs(q) ** (2 / e[i])), float((zc or 0.) + w * np.sign(r) * abs(r) ** (2 / e[i]))) for i, (q, r) in enumerate(zip(s, c))]
def coque(S, mat=PAINT, plis={}, ferme=False, bouts=(1, 1), plisx={}, matiere=None): # S : liste de sections de même taille ; plis {numéro de point : force ou [(x, force)...]} ; plisx {numéro de section : force}
    fa, cr = [], []; n = len(S[0]); m = n if ferme else n - 1; g = matiere or (lambda i, j: mat)
    for i in range(len(S) - 1):
        for j in range(m): q = (S[i][j], S[i + 1][j], S[i + 1][(j + 1) % n], S[i][(j + 1) % n]); fa.append((q, g(i, j) if g(i, j) is not None else mat))
        for j, v in plis.items(): a, b = S[i][j], S[i + 1][j]; cr.append((a, b, float(v if np.isscalar(v) else np.interp((a[0] + b[0]) / 2, *np.array(sorted(v)).T))))
    for i, b in ((0, bouts[0]), (len(S) - 1, bouts[1])):
        if b: fa.append((tuple(S[i]), g(min(i, len(S) - 2), 0) if False else mat))
    for i, v in plisx.items(): [cr.append((S[i][j], S[i][(j + 1) % n], float(v))) for j in range(m)]
    return lambda: (fa, cr)
class Coque: # une coque lissée et ses projections, en entier ou limitées à une zone
    def __init__(s, nom, fn, niv, fin=2, leger=1, tours=1):
        cg = monter(fn, tours); s.nom = nom; s.fine = Fine(lisse(cg, fin + 2 if fin < 3 else 4)); me = lisse(cg, leger if niv else fin); s.ob = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(s.ob); v = coords(me); f, _ = tris(me); s.X = (v, s.fine.nor(v), None, np.zeros((len(v), 4)), f); s._p = {}; demi(s.ob)
        s.gros = Fine.__new__(Fine); s.gros.V, s.gros.F, s.gros.N, s.gros.b = v, f, s.X[1], BVHTree.FromPolygons(v.tolist(), f.tolist())
    def p(s, ax, sg, zone=None, cle=None): # ax 0 : face (y, z), 1 : dessus (x, z), 2 : flanc (x, y)
        k = (ax, sg, cle or id(zone))
        if k not in s._p: v, n, _, c, f = s.X; g = v[f].mean(1); m = np.ones(len(f), bool) if ax != 2 else g[:, 2] > -.02; m &= zone(g) if zone else True; s._p[k] = Proj((v, n, None, c, f[m]), ax, sg)
        return s._p[k]
    ft = property(lambda s: s.p(0, 1)); bk = property(lambda s: s.p(0, -1)); tp = property(lambda s: s.p(1, 1)); dessous = property(lambda s: s.p(1, -1)); sd = property(lambda s: s.p(2, 1)); dd = property(lambda s: s.p(2, -1, lambda g: g[:, 2] > 0, 'dd'))
# ---------- 2. pièces
def profil(M, St, mat, k=13, n=9, creux=1., bouts=True, vert=False, ao=1.): # voilure : lignes (x du bord d'attaque, y, z, corde, angle en degrés, épaisseur relative), cambrure vers le bas (creux=1) ou le haut (-1) ; vert : empennage dressé
    St = np.asarray(St, float); k, n = max(5, int(k * (.4 + .6 * DET[0]))), max(len(St) if len(St) < 4 else 3, int(n * (.35 + .65 * DET[0]))); s = np.linspace(0, 1, len(St)); u = np.linspace(0, 1, n); S = np.stack([pch(np.stack([s, St[:, i]], 1), u) if len(St) > 2 else np.interp(u, s, St[:, i]) for i in range(6)], 1); x = (1 - np.cos(np.linspace(0, PI, k))) / 2; e = 5 * (.2969 * np.sqrt(x) - .126 * x - .3516 * x ** 2 + .2843 * x ** 3 - .1015 * x ** 4) + .006 * x; c = -creux * .06 * 4 * x * (1 - x); P = []
    for q in S: h = np.r_[(c + e * q[5])[::-1], (c - e * q[5])[1:]]; X = np.r_[x[::-1], x[1:]]; a = np.radians(q[4]); dx, dh = -X * np.cos(a) + h * np.sin(a), X * np.sin(a) + h * np.cos(a); P.append(np.stack(np.broadcast_arrays(q[0] + dx * q[3], q[1] + dh * q[3] * (not vert), q[2] + dh * q[3] * vert), 1))
    P = np.array(P); cen = P.mean(1); auto(M, P, mat, cen, ao=ao)
    if bouts:
        for i, sg in ((0, -1), (len(P) - 1, 1)): o = P[i]; m = len(o); d = unit(P[-1].mean(0) - P[0].mean(0)) * sg; F = [[j, j + 1, m - 2 - j] for j in range(m // 2)] + [[j + 1, m - 3 - j, m - 2 - j] for j in range(m // 2 - 1)]; F = [f for f in F if len(set(f)) == 3]; a = sum(np.cross(o[f[1]] - o[f[0]], o[f[2]] - o[f[0]]) @ d for f in F); M.add(o, np.repeat(d[None], m, 0), F if a > 0 else [f[::-1] for f in F], mat, ao=ao)
    return P
def panneau(M, L, f, nr, ep, mat, r=.03, bord=None, ao=1., fin=False): # fin : coins en cinq points au lieu de trois ; plaque de contour quelconque, tranche arrondie : L contour 2D, f(points) -> 3D, nr : direction de l'épaisseur
    dt = DET[0]; DET[0] = dt if fin else .4; q = arrondi(L, r, True) if r else np.asarray(L, float); DET[0] = dt; P = np.asarray(f(q), float); nr = unit(A(nr)); T = [list(t) for t in tessellate_polygon([[Vector((*p, 0)) for p in q]])]; n = len(P); a = sum(np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]) @ nr for t in T); T = T if a > 0 else [t[::-1] for t in T]; c = unit(np.roll(P, -1, 0) - np.roll(P, 1, 0)); e = np.cross(c, nr); e = e * np.sign(sum((P - P.mean(0))[i] @ e[i] for i in range(n))); b = min(ep * .5, .006)
    for s in (1, -1): M.add(P - e * b + nr * s * ep / 2, np.repeat(nr[None] * s, n, 0), T if s > 0 else [t[::-1] for t in T], mat, ao=ao)
    R = [(-b, .5, 0.), (0, .5 - b / ep, .85), (0, -.5 + b / ep, .85), (-b, -.5, 0.)] if DET[0] > .5 else [(-b, .5, .5), (-b, -.5, .5)]; G_ = np.stack([P + e * u + nr * w * ep for u, w, _ in R], 1); N_ = np.stack([unit(e * k + nr * np.sign(w) * (1 - k)) for _, w, k in R], 1); G_, N_ = np.concatenate([G_, G_[:1]]), np.concatenate([N_, N_[:1]]); M.grid(G_, bord if bord is not None else mat, np.cross(G_[1, 0] - G_[0, 0], G_[0, 1] - G_[0, 0]) @ e[0] < 0, N=N_, ao=ao)
yx = lambda z: (lambda q: np.stack([q[:, 0], q[:, 1], np.full(len(q), z) if np.isscalar(z) else z(q)], 1)) # panneau dressé : contour (x, y) à la profondeur z
xz = lambda y: (lambda q: np.stack([q[:, 0], np.full(len(q), y) if np.isscalar(y) else y(q), q[:, 1]], 1)) # panneau couché : contour (x, z) à la hauteur y
def durite(M, P, r, mat=RUBBER, n=14, k=8, **q): M.tube(spline(P, n if DET[0] > .5 else max(4, n // 3)), r, k, mat, **q)
def vis(M, c, ax, r=.006, mat=METAL): M.lathe([(0, r), (r * .7, r * .95), (r * .9, r * .5), (r * .9, .0003)], c, ax, 6, mat, sharp=(1,)) if DET[0] > .5 else None
def dedans_(M): M.F[-1] = M.F[-1][:, ::-1]; M.N[-1] = -np.asarray(M.N[-1]) # retourne la dernière pièce : on la voit de l'intérieur
def masquer(M, n0): # pièces remplacées par l'habitacle détaillé en vue conducteur
    for c_ in M.C[n0:]: c_[:, 2] = 1.
# ---------- 3. assemblage
def engin(id, o, niv=0):
    t0 = time.time(); d0 = niv == 0; DET[0] = [o.get('fin', 1.), o.get('det', .25)][niv]; vlib.COINS[0] = o.get('coins', (0, 45, 90)) if d0 else (12, 78); bpy.ops.wm.read_factory_settings(use_empty=True); H, C, GL = Mesh(), Mesh(), Mesh(); e = dict(id=id, H=H, C=C, GL=GL, F=Mesh(), FH=Mesh(), d0=d0, niv=niv, o=o, po={}, c={}, fiche=json.load(open(J, encoding='utf8')).get(id, {})); e['c'] = K = {k: Coque(k, v[0] if isinstance(v, tuple) else v, niv, *(v[1:] if isinstance(v, tuple) else ())) for k, v in o['coques'].items()}; PP = o.get('poches', lambda e: {})(e); OO = o.get('outils', lambda e: {})(e); JJ = o.get('joints', lambda e: {})(e) if d0 else {}; lv = o.get('levres', {}); nb = []; L = []
    for k, c in K.items():
        po = PP.get(k, {}); h0 = len(H.V); outils = [p.outil for p in po.values()] + list(OO.get(k, ())) + [rainure(pr, L_, *a) for pr, L_, *a in JJ.get(k, ())]
        if outils: coupe(c.ob, outils); lambeaux(id + ' ' + k, c.ob.data) if d0 else None; creux_ok(id + ' ' + k, c.ob, po, c.fine)
        if k in o.get('cache', {}): bm = bmesh.new(); bm.from_mesh(c.ob.data); L_ = list(bm.faces); g = np.array([f.calc_center_median() for f in L_]); n_ = np.array([f.normal for f in L_]); bmesh.ops.delete(bm, geom=[f for f, z in zip(L_, o['cache'][k](g, n_)) if z], context='FACES'); bm.to_mesh(c.ob.data); bm.free() # faces enfermées dans une autre coque
        verser(c.ob, H, c.gros); nb.append((k, 2 * sum(len(q) for q in H.F[h0:]))); e['po'].update(po)
        for q, p in po.items(): r, mt = lv.get(q, (.005, PAINT)); (p.bord(H, r, mt, p.s0) if r else None)
        L.append((c, po, h0))
    n0, c0 = len(H.V), len(C.V); o['details'](e); (ancrer(e, n0, c0) if e['po'] and o.get('ancrer', 1) else None)
    if d0: [controle(dict(e, po=po), c.fine, n0) for c, po, _ in L if po and o.get('controle', 1)]
    if d0 and e['po']: trous(id, e['po'], H, C)
    F, FH = e['F'], e['FH']; ombrer([(H, False), (H, True), (C, False)] + ([(F, False)] if F.V else []) + ([(FH, False), (FH, True)] if FH.V else []), o.get('rayons', 36) if d0 else 20); [c_.__setitem__((slice(None), 0), c_[:, 0] * .6) for c_ in H.C if int(c_[0, 3] * 255 / 8) == RUBBER]; O = Mesh().join(H).join(H, True).join(C); D = {'car': O}; g2 = Mesh().join(GL).join(GL, True)
    if o.get('bilan'): print('BILAN', sorted(((sum(len(f) for f, c_ in zip(O.F, O.C) if int(c_[0, 3] * 255 / 8) == m), m) for m in range(32)), reverse=True)[:8])
    if e.get('CG'): g2.join(e['CG'])
    if g2.V: D['verre'] = g2
    if F.V or FH.V: Q = feux_lisses(Mesh().join(F).join(FH).join(FH, True)); Q.V = [v_ - A(o['pivot']) for v_ in Q.V]; nf = save('v_' + id + '_fourche' + ('_1' if niv else ''), Q); nb.append(('fourche', nf)) # pièce qui tourne avec le guidon, dessinée autour du pivot
    nom = 'v_' + id + ('_1' if niv else ''); n = save(nom, feux_lisses(D)); v = O.arr()[0]; print('%s %d triangles (%s) boîte %s %s %.0f s' % (nom, n, ' '.join('%s %d' % q for q in nb), v.min(0).round(3), v.max(0).round(3), time.time() - t0)); DET[0] = 1.; vlib.COINS[0] = (0, 45, 90); return n
def lancer(V): # "blender" -b --python fichier.py -- id v 1 r   (v : modèle proche, 1 : modèle léger, r : roues ; rien = tout)
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; q = [x for x in a if x in ('v', '1', 'r')] or ['v', '1', 'r']
    for id in [x for x in a if x in V] or V:
        o, J_ = V[id]
        if 'v' in q: engin(id, o)
        if '1' in q: engin(id, o, 1)
        if 'r' in q: [(g(n, f, **k) if callable(g) else jante(n, f, **k)) for n, f, k, *r_ in J_ for g in [r_[0] if r_ else None]]; poser(id, [n for n, *_ in J_]) if J_ else None
