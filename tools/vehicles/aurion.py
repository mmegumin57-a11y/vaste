# Aurion V12 : carrosserie modélisée à part, dans Blender et sans fenêtre (les autres voitures viennent de garage_cars.py).
# "blender" -b --python tools/vehicles/aurion.py  ->  v_aurion, v_aurion_1, r_aurion (puis lointain.py et peaux.py pour les versions de loin)
# Méthode : une cage de lignes lissée avec des arêtes vives, de vraies découpes (roues, phares, prises d'air, cabine), puis les détails posés dessus.
# Repère de travail : x avant, y haut, z droite. Dimensions, roues, vue conducteur et collisions : celles de R['aurion'], inchangées.
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from garage_cars import *
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P0 = R['aurion']['p']; COUPE = 32 # les faces découpées portent la matière + 32, pour les distinguer de la peau

# ---------- 1. la cage : sept lignes de flanc, du dessous de caisse à l'épaule (x, y, z)
LIG = [
    [(1.95, .130, .76), (1.36, .125, .78), (0, .125, .78), (-1.3, .135, .78), (-2.02, .22, .76)],
    [(1.96, .135, .840), (1.36, .135, .90), (.6, .135, .905), (-.6, .135, .925), (-1.3, .15, .95), (-2.04, .28, .865)],
    [(1.965, .200, .875), (1.66, .225, .945), (1.36, .24, .960), (.7, .245, .950), (-.3, .245, .950), (-.9, .26, .980), (-1.3, .28, .995), (-2.02, .36, .895)],
    [(1.960, .30, .875), (1.66, .37, .945), (1.36, .42, .985), (.85, .37, .905), (.2, .36, .862), (-.4, .38, .872), (-.9, .42, .965), (-1.3, .46, 1.012), (-2.045, .535, .915)],
    [(1.960, .410, .870), (1.66, .505, .948), (1.36, .585, .992), (1.0, .545, .968), (.6, .515, .935), (0, .560, .917), (-.5, .635, .932), (-.9, .685, .987), (-1.3, .705, 1.018), (-1.75, .695, .990), (-2.045, .660, .918)],
    [(1.945, .470, .842), (1.66, .605, .922), (1.36, .715, .962), (1.0, .680, .915), (.6, .645, .872), (0, .670, .862), (-.5, .735, .880), (-.9, .800, .940), (-1.3, .840, .980), (-1.75, .825, .955), (-2.065, .795, .895)],
    [(1.915, .530, .775), (1.80, .612, .815), (1.66, .702, .850), (1.36, .820, .880), (1.1, .815, .868), (.6, .782, .840), (0, .787, .832), (-.6, .845, .850), (-1.0, .915, .880), (-1.3, .945, .892), (-1.6, .940, .885), (-1.9, .922, .875), (-2.12, .922, .855)]]
AVC = [(2.06, .130), (2.20, .135), (2.268, .185), (2.232, .270), (2.262, .362), (2.268, .402), (2.205, .436)] # milieu de la proue (x, y)
ARC = [(-1.98, .220), (-2.09, .300), (-2.150, .370), (-2.236, .572), (-2.168, .640), (-2.186, .800), (-2.262, .922)] # milieu de la poupe
FC = [0, .30, .58, .80, 1.] # colonnes : du milieu à l'épaule
STX = [1.80, 1.66, 1.50, 1.36, 1.22, 1.06, .90, .70, .45, .18, -.10, -.38, -.62, -.84, -1.02, -1.16, -1.30, -1.44, -1.60, -1.78, -1.93]
DES = [ # dessus, par colonne : (x, y)
    [(2.215, .428), (1.95, .512), (1.66, .634), (1.43, .748), (1.2, .782), (.6, .780), (0, .780), (-.7, .830), (-1.2, .885), (-1.5, .890), (-1.9, .885), (-2.26, .922)],
    [(2.19, .430), (1.95, .515), (1.66, .638), (1.43, .751), (1.2, .784), (.6, .780), (0, .780), (-.7, .830), (-1.2, .885), (-1.5, .890), (-1.9, .885), (-2.26, .922)],
    [(2.12, .445), (1.95, .532), (1.66, .660), (1.43, .764), (1.2, .790), (.6, .780), (0, .780), (-.7, .832), (-1.2, .888), (-1.5, .894), (-1.9, .888), (-2.23, .922)],
    [(2.05, .470), (1.95, .508), (1.80, .580), (1.66, .668), (1.50, .742), (1.36, .778), (1.1, .790), (.6, .776), (0, .786), (-.7, .846), (-1.2, .908), (-1.5, .916), (-1.9, .902), (-2.18, .921)]]
def cage():
    lig = lambda k, x: (float(pch([(a, b) for a, b, _ in LIG[k]], x)), float(pch([(a, c) for a, _, c in LIG[k]], x)))
    def bout(C, i, ex, ey):
        o = []
        for k in range(7): x, y, z = LIG[k][i]; o.append([(C[k][0] + (x - C[k][0]) * f ** ex, C[k][1] + (y - C[k][1]) * f ** ey, z * f) for f in FC])
        return o
    F, Q = bout(AVC, 0, 2.6, 1.8), bout(ARC, -1, 2.1, 2.0); n = len(STX) + 2; Sd = [[F[k][4]] + [(x, *lig(k, x)) for x in STX] + [Q[k][4]] for k in range(7)]
    def nappe(k, hy): # dessus ou dessous : suit l'arrondi de la proue et de la poupe
        T = [F[k][:]]
        for i, x in enumerate(STX):
            y, z = lig(k, x); r = []
            for j, f in enumerate(FC[:-1]): X = x + (F[k][j][0] - F[k][4][0]) * np.exp(-(F[k][4][0] - x) / .30) + (Q[k][j][0] - Q[k][4][0]) * np.exp(-(x - Q[k][4][0]) / .22); r.append((X, hy(j, X, y), z * f))
            T.append(r + [(x, y, z)])
        return T + [Q[k][:]]
    T = nappe(6, lambda j, X, y: float(pch(DES[j], X))); B = nappe(0, lambda j, X, y: y); fa, cr = [], []
    q = lambda a, b, c, d, m: fa.append(((a, b, c, d), m)); ligne = lambda L, v: [cr.append((a, b, v if np.isscalar(v) else v(a, b))) for a, b in zip(L[:-1], L[1:])]
    for k in range(6):
        for i in range(n - 1): q(Sd[k][i], Sd[k][i + 1], Sd[k + 1][i + 1], Sd[k + 1][i], CARBON if k < 2 else PAINT)
        for j in range(4): q(F[k][j], F[k][j + 1], F[k + 1][j + 1], F[k + 1][j], CARBON if k < 2 else PAINT); q(Q[k][j], Q[k][j + 1], Q[k + 1][j + 1], Q[k + 1][j], CARBON if k < 2 or (k == 2 and j < 3) else PAINT)
    for i in range(n - 1):
        for j in range(4): q(T[i][j], T[i][j + 1], T[i + 1][j + 1], T[i + 1][j], PAINT); q(B[i][j], B[i][j + 1], B[i + 1][j + 1], B[i + 1][j], RUBBER)
    for k, v in ((0, 1.), (1, 1.), (2, .85)): ligne(Sd[k], v); ligne(F[k], v); ligne(Q[k], v)
    ligne(Sd[4], lambda a, b: float(np.interp((a[0] + b[0]) / 2, [-2.1, -1.7, 1.2, 1.7, 1.9], [.9, .92, .92, .8, .6]))); ligne(F[4], .85); ligne(Q[4], .5); ligne(Q[3], .85); ligne(F[3], .2)
    ligne(Sd[6], lambda a, b: float(np.interp((a[0] + b[0]) / 2, [-2.1, -1.8, -1.3, -.3, 1.1, 1.5, 1.9], [1., .9, .78, .70, .72, .78, .70]))); ligne(F[6], .80); ligne(Q[6], 1.)
    ligne([T[i][2] for i in range(n)], lambda a, b: .82 if a[0] > 1.0 else 0.); ligne([T[i][3] for i in range(n)], lambda a, b: .35 if a[0] > 1.0 else 0.)
    return fa, cr
def orienter(bm): # faces vers l'extérieur ; sur une pièce fermée et mince, Blender peut se tromper : le volume signé tranche
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); vus = set()
    for f0 in bm.faces:
        if f0 in vus: continue
        ile, pile = {f0}, [f0]
        while pile: [(ile.add(g), pile.append(g)) for a in pile.pop().edges for g in a.link_faces if g not in ile]
        vus |= ile
        if all(len(a.link_faces) == 2 for f in ile for a in f.edges) and sum(f.normal.dot(f.calc_center_median()) * f.calc_area() for f in ile) < 0: bmesh.ops.reverse_faces(bm, faces=list(ile))
def monter(cg=None, tours=5): # cage soudée et symétrique ; les points sont ajustés pour que la surface lissée passe par les lignes voulues
    fa, cr = (cg or cage)(); idx, V = {}, []
    def v(p, s): p = (round(p[0], 5), round(p[1], 5), round(p[2] * s, 5) + 0.); return idx.setdefault(p, len(idx)) if p in idx else (V.append(p), idx.setdefault(p, len(idx)))[1]
    Fc, M, E = [], [], {}
    for s in (1, -1):
        for f, m in fa: Fc.append([v(p, s) for p in f]); M.append(m)
        for a, b, c in cr: E[tuple(sorted((v(a, s), v(b, s))))] = c
    me = bpy.data.meshes.new('cage'); me.from_pydata(V, [], Fc); me.polygons.foreach_set('material_index', M); [me.materials.append(bpy.data.materials.new('s%d' % k)) for k in range(64)]; bm = bmesh.new(); bm.from_mesh(me); la = bm.edges.layers.float.get('crease_edge') or bm.edges.layers.float.new('crease_edge')
    for e in bm.edges: e[la] = E.get(tuple(sorted((e.verts[0].index, e.verts[1].index))), 0.)
    orienter(bm)
    bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('cage', me); bpy.context.scene.collection.objects.link(ob); but = np.array(V)
    for _ in range(tours): e = lisse(ob, 2); p = coords(e)[:len(V)]; c = coords(me); c += .75 * (but - p); me.vertices.foreach_set('co', c.ravel().astype(np.float32)); me.update()
    print('cage : %d faces, écart aux lignes %.1f mm' % (len(Fc), 1000 * np.abs(but - coords(lisse(ob, 2))[:len(V)]).max())); return ob
def coords(me): a = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', a); return a.reshape(-1, 3).astype(float)
def evalue(ob): dg = bpy.context.evaluated_depsgraph_get(); dg.update(); return bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
def lisse(ob, n): ob.modifiers.clear(); m = ob.modifiers.new('l', 'SUBSURF'); m.levels = m.render_levels = n; m.subdivision_type = 'CATMULL_CLARK'; me = evalue(ob); ob.modifiers.clear(); return me
def tris(me): me.calc_loop_triangles(); n = len(me.loop_triangles); f = np.empty(n * 3, np.int32); me.loop_triangles.foreach_get('vertices', f); i = np.empty(n, np.int32); me.loop_triangles.foreach_get('polygon_index', i); m = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', m); return f.reshape(-1, 3), m[i]
class Fine: # surface très lissée : donne la normale exacte en tout point de la peau
    def __init__(s, me): s.V = coords(me); s.F, _ = tris(me); n = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('normal', n); s.N = n.reshape(-1, 3).astype(float); s.b = BVHTree.FromPolygons(s.V.tolist(), s.F.tolist())
    def nor(s, P):
        o = np.empty((len(P), 3))
        for i, p in enumerate(P):
            q, _, k, _ = s.b.find_nearest(p); a, b, c = s.V[s.F[k]]; q = np.array(q); u, v, w = b - a, c - a, q - a; d0, d1, d2, d3, d4 = u @ u, u @ v, v @ v, w @ u, w @ v; D = max(d0 * d2 - d1 * d1, 1e-18); y, z = (d2 * d3 - d1 * d4) / D, (d0 * d4 - d1 * d3) / D; y, z = min(max(y, 0), 1), min(max(z, 0), 1); o[i] = (1 - y - z) * s.N[s.F[k][0]] + y * s.N[s.F[k][1]] + z * s.N[s.F[k][2]]
        return unit(o)

# ---------- 2. découpes
def objet(V, F, M, nom='outil'):
    me = bpy.data.meshes.new(nom); me.from_pydata([tuple(map(float, p)) for p in V], [], F); [me.materials.append(bpy.data.materials.get('s%d' % k)) for k in range(64)]; me.polygons.foreach_set('material_index', [m + COUPE for m in M]); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o); return o
def prisme(A_, B_, mur, fond): # deux contours fermés de même taille, bouts en éventail
    n = len(A_); V = [*A_, *B_, A_.mean(0), B_.mean(0)]; F = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [[i, (i + 1) % n, 2 * n] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n + 1] for i in range(n)]; return objet(V, F, [mur] * (2 * n) + [fond] * n)
class Poche: # creux découpé dans la peau, entre deux lignes a et b ; prof peut varier le long des lignes
    def __init__(s, pr, a, b, prof, d=None, mur=GLOSS, fond=GRILLE, serre=.10, n=12, rond=.16):
        s.pr, s.a, s.b = pr, resample(a, 40), resample(b, 40); k = max(4, int(n * (.45 + .55 * DET[0]))); a, b = resample(a, k), resample(b, k); o = np.concatenate([a, b[::-1]]); t = np.concatenate([np.linspace(0, 1, k), np.linspace(1, 0, k)]); w = np.linspace(0, 1, k);
        # coins arrondis
        c, tc, cote = [], [], []
        for i in range(len(o)):
            p, q, r = o[i - 1], o[i], o[(i + 1) % len(o)]; u, v = unit(q - p), unit(r - q)
            if u @ v < .80: e = min(rond * .2, .3 * np.linalg.norm(q - p), .3 * np.linalg.norm(r - q)); c += [q - u * e, q + (v - u) * e * .22, q + v * e]; tc += [t[i]] * 3; cote += [i >= k] * 3
            else: c.append(q); tc.append(t[i]); cote.append(i >= k)
        q, tc, cote = np.array(c), np.array(tc, float), np.array(cote); P, N = pr.at(q)
        for _ in range(4): # la découpe et sa lèvre suivent la peau même entre deux points du contour
            m, nm = pr.at((q + np.roll(q, -1, 0)) / 2); i = np.nonzero((np.linalg.norm(m - (P + np.roll(P, -1, 0)) / 2, axis=1) > (.0012 if DET[0] > .5 else .004)) & (np.linalg.norm(np.roll(P, -1, 0) - P, axis=1) > .012))[0]
            if not len(i): break
            P, N, q, tc, cote = (np.insert(a, i + 1, b[i], 0) for a, b in ((P, m), (N, nm), (q, (q + np.roll(q, -1, 0)) / 2), (tc, (tc + np.roll(tc, -1)) / 2), (cote, cote)))
        s.o = q; s.d = unit(A(d)) if d is not None else -unit(N.mean(0)); s.P, s.N = P, N; pf = np.interp(tc, np.linspace(0, 1, np.size(prof)), np.ravel(prof)); s.prof = np.ravel(prof); B = P + s.d * pf[:, None]; m = B.mean(0)
        n = len(P); na = n - sum(cote); i, j = 0, n - 1; R = [] # fond et bouchon : bandes d'une ligne à l'autre, qui suivent la courbe de la peau (un éventail les ferait bomber ou creuser)
        while i < na - 1 or j > na:
            if j == na or (i < na - 1 and tc[i + 1] <= tc[j - 1]): R.append((i, i + 1, j)); i += 1
            else: R.append((i, j - 1, j)); j -= 1
        g = np.linspace(0, 1, 24); u = np.linspace(0, 39, 24).astype(int); h = [pr.at(s.a[u] * (1 - w_) + s.b[u] * w_)[0] @ -s.d for w_ in np.linspace(0, 1, 7)]; bombe = max((h[q] - h[0] * (1 - q / 6) - h[6] * q / 6).max() for q in range(7)) # peau bombée entre les deux lignes : l'outil doit la dépasser, sinon il en reste un lambeau
        V = [*(P - s.d * max(.05, bombe + .025)), *(P + s.d * np.minimum(.0015, .4 * pf)[:, None]), *(B + (m - B) * serre)]; F = [[a * n + q, a * n + (q + 1) % n, (a + 1) * n + (q + 1) % n, (a + 1) * n + q] for a in (0, 1) for q in range(n)] + [list(r) for r in R] + [[2 * n + q for q in r] for r in R]; s.outil = objet(V, F, [mur] * (2 * n + len(R)) + [fond] * len(R)) # droit au-dessus de la peau, resserré seulement dessous : le bord coupé passe exactement sous la lèvre
    def pt(s, t, w, pf=0.): t, w = np.broadcast_arrays(np.asarray(t, float), np.asarray(w, float)); i = t * 39; j = np.clip(i.astype(int), 0, 38); f = (i - j)[..., None]; a = s.a[j] * (1 - f) + s.a[j + 1] * f; b = s.b[j] * (1 - f) + s.b[j + 1] * f; P, N = s.pr.at(a * (1 - w[..., None]) + b * w[..., None]); return P + s.d * np.reshape(pf, (-1, 1) if np.ndim(pf) else ())
    def bord(s, M, r=.0045, mat=PAINT, demi=False): # lèvre arrondie : accroche la lumière et cache la couture
        P = s.P + s.N * r * .15
        if demi: # poche à cheval sur le milieu : seulement la moitié droite
            k = P[:, 2] >= -.001; i = np.nonzero(k & ~np.roll(k, 1))[0]; P = np.roll(P, -int(i[0]) if len(i) else 0, 0)[:k.sum()]; P[[0, -1], 2] = 0
        else: # la couture se place au milieu du plus long côté, dans l'alignement : pas d'encoche dans un angle
            i = int(np.argmax(np.linalg.norm(np.roll(P, -1, 0) - P, axis=1))); Q = np.roll(P, -i - 1, 0); m = (P[i] + P[(i + 1) % len(P)]) / 2; P = np.concatenate([[m, mix(m, Q[0], .02)], Q, [mix(m, Q[-1], .02), m]])
        M.tube(P, r, 6, mat, False)
def coupe(ob, outils):
    for o in outils:
        ok = False
        for sv in ('EXACT', 'MANIFOLD'):
            ob.modifiers.clear(); m = ob.modifiers.new('c', 'BOOLEAN'); m.object = o; m.operation = 'DIFFERENCE'; m.solver = sv
            if hasattr(m, 'material_mode'): m.material_mode = 'INDEX'
            me = evalue(ob); n0 = len(ob.data.polygons)
            a, b = coords(ob.data), coords(me); sain = len(b) and (b.max(0) < a.max(0) + .003).all() and (b.min(0) > a.min(0) - .003).all() # une découpe ne peut pas agrandir la pièce
            if len(me.polygons) > n0 * .5 and len(me.polygons) != n0 and (sain or sv == 'MANIFOLD'): ok = True; break
        if not ok: v = coords(o.data); print('CONTROLE découpe manquée : %s vers %s, taille %s' % (o.name, v.mean(0).round(2), np.ptp(v, 0).round(2)))
        ob.modifiers.clear()
        if not ok: continue
        ob.data = me
def creux_ok(id, ob, po, fine): # chaque creux est vraiment ouvert, et aucun bout d'outil ne reste au-dessus de la peau
    me = ob.data; v = coords(me); f, _ = tris(me); T = BVHTree.FromPolygons(v.tolist(), f.tolist()); h = np.array([(Vector(q) - r[0]).dot(r[1]) if (r := fine.b.find_nearest(Vector(q)))[0] is not None else 0. for q in v.tolist()])
    if h.max() > .010: print('CONTROLE %s découpe : un bord dépasse de la peau de %.0f mm vers %s' % (id, h.max() * 1000, v[h.argmax()].round(2)))
    for k, p in po.items():
        for t in (.3, .5, .7):
            q = p.pt(t, .5); r = T.ray_cast(Vector(q - p.d * .02), Vector(p.d), .8); z = float(np.interp(t, np.linspace(0, 1, len(p.prof)), p.prof))
            if q[2] > 0 and (r[0] is None or r[3] - .02 < .35 * z): print('CONTROLE %s creux %s : pas découpé vers %s' % (id, k, q.round(2))); break
def demi(ob): # garde la moitié droite, fermée
    bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -1), clear_outer=True, dist=1e-5); bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0); orienter(bm); bm.to_mesh(ob.data); bm.free()
def verser(ob, H, fine): # peau découpée -> maillage du jeu, normales exactes sur la peau, arêtes franches dans les creux
    bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.z) < 2e-4 for v in f.verts)], context='FACES_ONLY')
    f_ = [f for f in bm.faces if f.material_index == RUBBER]; bmesh.ops.dissolve_limit(bm, angle_limit=.12, use_dissolve_boundaries=False, verts=list({v for f in f_ for v in f.verts if all(g.material_index == RUBBER for g in v.link_faces)}), edges=[e for e in bm.edges if len(e.link_faces) == 2 and all(g.material_index == RUBBER for g in e.link_faces)])
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY'); bm.verts.ensure_lookup_table(); bm.normal_update(); co = np.array([v.co for v in bm.verts], float); peau = sorted({v.index for f in bm.faces if f.material_index < COUPE for v in f.verts}); nn = np.zeros_like(co); nn[peau] = fine.nor(co[peau]); D = {}
    for f in bm.faces:
        if f.calc_area() < 1e-9: continue
        m = f.material_index
        for l in f.loops:
            i = l.vert.index
            if m < COUPE: n = nn[i]; n = n if n @ np.array(f.normal) > .2 else np.array(f.normal)
            else: n = np.zeros(3); [n.__iadd__(np.array(g.normal) * g.calc_area()) for g in l.vert.link_faces if g.material_index >= COUPE and g.normal.dot(f.normal) > .80]; n = n / max(np.linalg.norm(n), 1e-9)
            D.setdefault(m, []).append((i, *np.round(n, 3)))
    for m, L in D.items():
        U, inv = np.unique(np.array(L), axis=0, return_inverse=True); p = co[U[:, 0].astype(int)]; H.add(p, unit(U[:, 1:]), inv.reshape(-1, 3), PLASTIC if m == CLOTH + COUPE else m % COUPE, p[:, :2])
        if m == CLOTH + COUPE: H.C[-1][:, 2] = 1. # habillage de cabine : caché en vue conducteur
    bm.free()
def ombrer(Ms, n=36, r=.55): # occlusion lancée de rayons : creux, dessous et passages de roues vraiment sombres
    V, F, k = [], [], 0
    for M, mir in Ms: v, _, _, c, f = M.arr(); V.append(v * [1, 1, -1] if mir else v); F.append((f[:, ::-1] if mir else f) + k); k += len(v)
    V = np.concatenate(V + [A([-6, 0, -6], [6, 0, -6], [6, 0, 6], [-6, 0, 6])]); F = np.concatenate(F + [np.array([[0, 2, 1], [0, 3, 2]]) + k]); b = BVHTree.FromPolygons(V.tolist(), F.tolist()); i = np.arange(n) + .5; ph = i * 2.399963; ct = np.sqrt(1 - i / n); st = np.sqrt(i / n); L = np.stack([st * np.cos(ph), st * np.sin(ph), ct], 1); vus = set()
    for M, _ in Ms:
        if id(M) in vus: continue
        vus.add(id(M))
        for v, nr, c in zip(M.V, M.N, M.C):
            if int(c[0, 3] * 255 / 8) in (LAMP, TAIL, NEON, PLATE): continue
            t = unit(np.cross(nr, np.where(np.abs(nr[:, 1:2]) < .9, [[0, 1, 0]], [[1, 0, 0]]))); s = np.cross(nr, t); u, inv = np.unique(np.round(np.concatenate([v, nr], 1), 3), axis=0, return_inverse=True, return_index=True)[1:]; a = np.empty(len(u))
            for q, j in enumerate(u):
                o = v[j] + nr[j] * .004; D = L @ np.stack([t[j], s[j], nr[j]]); h = 0.
                for d in D: x = b.ray_cast(o, d, r)[3]; h += 0. if x is None else (1 - x / r) ** .7
                a[q] = 1 - h / n
            c[:, 0] = np.clip(np.minimum(1., a[inv.reshape(-1)] * 1.12), .12, 1)

# ---------- 3. habillage
def joint(pr, M, p, w=.0045, smooth=True, pas=.05): # joint de panneau : fente sombre entre deux chanfreins qui accrochent la lumière
    p = np.asarray(p, float); n = max(3, int(np.linalg.norm(np.diff(p, axis=0), axis=1).sum() / pas * DET[0]) + 2); p = (spline if smooth and len(p) > 2 else resample)(p, n); t = unit(np.gradient(p, axis=0)); s = np.stack([-t[:, 1], t[:, 0]], 1); q = lambda k: pr.at(p + s * k); T = unit(q(.004)[0] - q(-.004)[0]); e = .0013
    if DET[0] < .5: return
    P, N = zip(q(-w * .5), q(w * .5)); G_ = np.stack([P[0] + N[0] * e, P[1] + N[1] * e], 1); c = np.cross(G_[1, 0] - G_[0, 0], G_[0, 1] - G_[0, 0]) @ N[0][0] < 0; M.grid(G_, RUBBER, c, N=np.stack(N, 1), ao=.25)
    for sg in (-1, 1): (P0_, N0), (P1_, N1) = q(sg * w * 1.7), q(sg * w * .5); G_ = np.stack([P0_ + N0 * .0004, P1_ + N1 * e], 1); M.grid(G_, PAINT, c if sg < 0 else not c, N=np.stack([N0, unit(N1 - T * sg * .75)], 1))
def panneau(M, G, ui, a, b, mat, off=.007, nu=14, nv=8, jupe=(1, 1, 1, 1), envers=True, x=None): # panneau galbé entre deux lignes (x, indice) de la serre, à bords retournés ; jupe : début, fin, a, b
    nu, nv = max(4, int(nu * (.4 + .6 * DET[0]))), max(3, int(nv * (.4 + .6 * DET[0]))); a, b = np.asarray(a, float), np.asarray(b, float); f = lambda L, t: np.stack([np.interp(t, np.linspace(0, 1, len(L)), L[:, k]) for k in (0, 1)], 1); d = .035
    s = np.unique(np.concatenate([np.linspace(0, 1, nu), [d * .5, 1 - d * .5]])); w = np.unique(np.concatenate([np.linspace(0, 1, nv), [d, 1 - d]])); q = f(a, s)[:, None] * (1 - w)[None, :, None] + f(b, s)[:, None] * w[None, :, None]; P, N = G.ev(ui(q[..., 0]), q[..., 1]); Q = P + N * off; c = np.cross(Q[len(s) // 2 + 1, len(w) // 2] - Q[len(s) // 2, len(w) // 2], Q[len(s) // 2, len(w) // 2 + 1] - Q[len(s) // 2, len(w) // 2]) @ N[len(s) // 2, len(w) // 2] < 0
    if envers: k = (slice(None, None, max(1, len(s) // 7)), slice(None, None, max(1, len(w) // 4))); I = np.unique(np.r_[np.arange(len(s))[k[0]], len(s) - 1]), np.unique(np.r_[np.arange(len(w))[k[1]], len(w) - 1]); M.grid((P - N * .010)[np.ix_(*I)], CLOTH, not c, N=-N[np.ix_(*I)], ao=.5); M.C[-1][:, 2] = 1.
    e = [unit(P[0] - P[1]), unit(P[-1] - P[-2]), unit(P[:, 0] - P[:, 1]), unit(P[:, -1] - P[:, -2])]; Nb = N.copy()
    for j, sl in enumerate(((0, slice(None)), (-1, slice(None)), (slice(None), 0), (slice(None), -1))):
        if jupe[j]: Nb[sl] = unit(Nb[sl] + e[j] * .8)
    M.grid(Q, mat, c, N=Nb)
    if DET[0] > .5:
        for j, sl in enumerate(((0, slice(None)), (-1, slice(None)), (slice(None), 0), (slice(None), -1))):
            if jupe[j]: L = np.stack([Q[sl], P[sl] - N[sl] * .003], 1); n_ = np.stack([Nb[sl], e[j]], 1); m = len(L) // 2; k = np.cross(L[m, 0] - L[m - 1, 0], L[m, 1] - L[m, 0]) @ e[j][m] < 0; M.grid(L, mat, k, N=n_, ao=.6)
def serre(tp): # même pare-brise et mêmes vitres qu'avant à l'avant ; l'arrière devient deux arcs-boutants
    gx = (-1.95, 1.16); GX = np.linspace(*gx, 72); yr = curve([(-1.95, .912), (-1.2, 1.030), (-.6, 1.108), (-.15, 1.145), (.12, 1.135), (.45, 1.025), (.80, .905), (1.16, .768)], GX, .05); wr = curve([(-1.95, .575), (-1.2, .515), (-.8, .500), (0, .530), (.4, .550), (1.16, .590)], GX, .08); wg = curve([(-1.95, .660), (-1.0, .705), (-.5, .735), (-.1, .745), (1.16, .700)], GX, .08)
    yb = tp.at(np.stack([GX, wg], 1))[0][:, 1] - .018; ye = np.maximum(yr - .050, yb + .002); yr = np.maximum(yr, ye + .001); S_, gm = rsec(np.stack([np.stack([yb, wg], 1), np.stack([ye, wr], 1), np.stack([yr, 0 * yr], 1)], 1), .10, 7, (9, 12), (.018, 'auto')); fr = np.clip((GX - .20) / .96, 0, 1) * .22 + np.clip((GX + .10) / .3, 0, 1) * .05; k = 1 - np.clip(S_[..., 1] / wr[:, None], 0, 1) ** 2
    GP = np.stack([GX[:, None] + fr[:, None] * k, S_[..., 0], S_[..., 1]], -1); GN = unit(np.cross(np.gradient(GP, axis=0), np.gradient(GP, axis=1))); GN = GN * (np.sign(GN[36, 3, 2]) or 1); GN[:, -1, 2] = 0; GN = unit(GN); return Surf(GP, GN), (lambda x: np.interp(x, GX, np.arange(len(GX)))), gm[0][1], gm[1][0], GP.shape[1], GX
def bouts(P, l=.055): d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return np.clip(np.minimum(d, d[-1] - d) / l, .12, 1) ** .6 # épaisseur qui s'efface aux deux bouts d'une lèvre
def cercle(cx, r, t0, t1, n): t = np.linspace(t0, t1, n); return np.stack([cx + r * np.cos(t), .345 + r * np.sin(t)], 1)

# ---------- 4. assemblage
def aurion(nom, niv=0):
    t0 = time.time(); DET[0] = [1., .25][niv]; bpy.ops.wm.read_factory_settings(use_empty=True); cg = monter(); fine = Fine(lisse(cg, 4)); me = lisse(cg, [2, 1][niv]); ob = bpy.data.objects.new('peau', me); bpy.context.scene.collection.objects.link(ob); H, C, GL = Mesh(), Mesh(), Mesh(); d0 = niv == 0
    v = coords(me); f, m = tris(me); nn = fine.nor(v); col = np.zeros((len(v), 4)); X4 = (v, nn, None, col, f); g = v[f].mean(1)[:, 2] > -.05; sd = Proj((v, nn, None, col, f[g]), 2, 1); ft, bk, tp = Proj(X4, 0, 1), Proj(X4, 0, -1), Proj(X4, 1, 1); demi(ob)
    # découpes
    ph = Poche(tp, [(1.945, .470), (1.870, .625), (1.740, .752), (1.560, .832)], [(2.045, .505), (1.985, .672), (1.865, .796), (1.590, .862)], [.075, .070, .045, .012], (-.55, -.83, -.05), GLOSS, GLOSS, .05)
    ga = Poche(ft, [(.200, .545), (.290, .585), (.392, .560)], [(.225, .815), (.330, .815), (.432, .725)], .13, (-1, 0, .02), RUBBER, GRILLE, .10)
    go = Poche(ft, [(.195, -.08), (.195, .24), (.200, .480)], [(.338, -.08), (.338, .24), (.322, .440)], .15, (-1, 0, 0), RUBBER, GRILLE, .06)
    fl = Poche(sd, [(-.290, .480), (-.52, .375), (-.815, .315)], [(-.275, .520), (-.56, .605), (-.885, .655)], [.0, .075, .15, .19], (.10, 0, -1), RUBBER, GRILLE, .06, 14)
    ou = Poche(sd, [(.905, .635), (.932, .470), (.905, .305)], [(.775, .600), (.835, .455), (.815, .325)], .055, (.25, 0, -1), RUBBER, RUBBER, .05)
    ar = Poche(bk, [(.615, -.08), (.615, .640), (.645, .862)], [(.838, -.08), (.838, .690), (.822, .880)], .070, (1, 0, 0), RUBBER, GRILLE, .03)
    dif = Poche(bk, [(.310, -.08), (.310, .560)], [(.425, -.08), (.425, .640)], .28, (1, .10, 0), PLASTIC, RUBBER, .08)
    oa = Poche(bk, [(.375, .765), (.545, .785)], [(.375, .845), (.545, .868)], .075, (1, 0, -.15), RUBBER, RUBBER, .05)
    ec = Poche(bk, [(.448, -.08), (.448, .200)], [(.540, -.08), (.540, .225)], .05, (1, 0, 0), RUBBER, PLASTIC, .05)
    ca = Poche(tp, [(1.395, .090), (1.375, .250), (1.330, .420)], [(1.640, .130), (1.605, .260), (1.500, .425)], .060, (-.35, -1, 0), RUBBER, GRILLE, .10)
    poches = [ph, ga, go, fl, ou, ar, dif, ec, ca, oa]; outils = [p.outil for p in poches]
    for xw, Ra in zip(P0['ax'], P0['ra']): c = cercle(xw, Ra, 0, 2 * PI, 53 if d0 else 29)[:-1]; outils.append(prisme(np.c_[c, np.full(len(c), 1.3)], np.c_[c, np.full(len(c), .60)], RUBBER, RUBBER))
    cab = A([(-.70, -.1), (-.70, .56), (-.52, .665), (.30, .670), (.78, .635), (.93, .600), (1.00, .445), (1.20, .30), (1.27, -.1)]); outils.append(prisme(np.c_[cab[:, 0], np.full(9, 1.2), cab[:, 1]], np.c_[cab[:, 0], np.full(9, .19), cab[:, 1]], CLOTH, CLOTH))
    G, ui, a0, a1, nv, GX = serre(tp); b = np.concatenate([G.ev(ui(np.linspace(-.60, 1.10, 12)), 0.)[0], G.ev(len(GX) - 1.001, np.linspace(1, nv - 1.001, 12))[0]])[:, [0, 2]]; b = b - np.stack([np.where(b[:, 0] > 1.08, .016, 0), np.full(len(b), .014)], 1); b = np.concatenate([[[-.60, -.1]], b, [[b[-1, 0], -.1]]]); y = tp.at(b)[0][:, 1]; outils.insert(-1, prisme(np.c_[b[:, 0], np.full(len(b), 1.2), b[:, 1]], np.c_[b[:, 0], y - .012, b[:, 1]], CLOTH, CLOTH))
    if d0: # joints vraiment creusés
        from forge import rainure; a_ = np.linspace(0, 1.985 * PI, 25)
        for L in ([(.700, .772), (.765, .600), (.700, .275), (-.250, .275), (-.262, .380), (-.300, .470)], [(-.470, .605), (-.545, .720), (-.560, .822)], [(-1.700, .490), (-1.90, .492), (-2.045, .498)], [(1.735, .470), (1.85, .455), (1.955, .452)]): outils.append(rainure(sd, L))
        for L in ([(2.075, -.05), (2.050, .200), (1.970, .395), (1.915, .455)], [(1.560, .815), (1.38, .745), (1.17, .725)], [(-1.955, -.05), (-1.955, .45), (-1.93, .660)]): outils.append(rainure(tp, L))
        outils.append(rainure(sd, np.stack([-.700 + .062 * np.cos(a_), .765 + .040 * np.sin(a_)], 1), .004, .006, 0))
    coupe(ob, outils); creux_ok('aurion', ob, dict(ph=ph, ga=ga, go=go, fl=fl, ou=ou, ar=ar, dif=dif, oa=oa, ec=ec, ca=ca), fine); gros = Fine.__new__(Fine); gros.V, gros.F, gros.N, gros.b = v, f, nn, BVHTree.FromPolygons(v.tolist(), f.tolist()); verser(ob, H, gros); n0 = len(H.V); print('peau découpée : %d triangles la moitié, %.0f s' % (sum(len(f) for f in H.F), time.time() - t0))
    # lèvres des découpes et passages de roues
    for p in (ph, ga, fl, ou, ca, oa): p.bord(H, .0042)
    for p in (go, ar): p.bord(H, .0045, PAINT, True)
    for p in (dif, ec): p.bord(H, .004, CARBON, True)
    for xw, Ra in zip(P0['ax'], P0['ra']): q_ = cercle(xw, Ra + .001, -.42, PI + .42, 34 if d0 else 18); P, N = sd.at(q_[q_[:, 1] > .225]); H.tube(P - N * .004 * (1 - bouts(P)[:, None]) + N * .001, .0065 * bouts(P), 6, PAINT); q_ = cercle(xw, Ra - .010, -.35, PI + .35, 26 if d0 else 12); P, _ = sd.at(q_[q_[:, 1] > .245]); H.tube(P - [0, 0, .012], .010, 5, RUBBER, ao=.3)
    # phares : trois lentilles au fond, lame de jour en bordure
    t = np.linspace(.07, .74, 22 if d0 else 6); k = np.linspace(.055, .022, len(t)); P = np.stack([ph.pt(t, .22, k + .004), ph.pt(t, .50, k), ph.pt(t, .78, k - .004)], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, 1], axis=0), axis=1))]; nr = unit(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); s = nr[len(t) // 2, 1, 1] < 0; nr = -nr if s else nr; H.grid(P, LAMP, s, N=nr, uv=np.stack(np.broadcast_arrays(L[:, None], np.array([[0, .5, 1.]])), -1), g=np.linalg.norm(P[:, 0] - P[:, 2], axis=1)[:, None] * np.ones((1, 3)))
    t = np.linspace(.03, .97, 22 if d0 else 7); H.bar(ph.pt(t, .105, np.interp(t, [0, 1], [.020, .003])), .013, .013, NEON, (0, 1, 0), .4, False); t = np.linspace(.03, .60, 12 if d0 else 4); H.bar(ph.pt(t, .93, .030), .008, .020, CHROME, (0, 1, 0), .4, False)
    # calandres : lames horizontales, crocs peints entre les bouches
    for w in ((.36, .68) if d0 else (.5,)): H.bar(go.pt(np.linspace(.17, .97, 9 if d0 else 3), w, .035), .040, .008, PLASTIC, (0, 1, 0), .4, False, .35);
    for u in ((.30, .56, .80) if d0 else (.5,)): H.bar(ga.pt(u, np.linspace(.02, .90, 7 if d0 else 3), .034), .046, .008, PLASTIC, (0, 1, .15), .4, False, .35)
    lame(.148, .790, .030, PLASTIC, .013, 'ft', .124)(dict(ft=ft, C=C))
    # flanc : déflecteur dans la prise d'air, ouïes derrière la roue avant, lame de bas de caisse
    H.bar(fl.pt(np.linspace(.42, .99, 9 if d0 else 4), .52, np.linspace(.010, .050, 9 if d0 else 4)), .012, .030, PLASTIC, (0, 0, 1), .4);
    for u in ((.22, .44, .66, .86) if d0 else (.4, .7)): H.bar(ou.pt(u, np.linspace(.03, .97, 4), np.linspace(.022, .010, 4)), .014, .012, GLOSS, (0, 0, 1), .4, False)
    from forge import bas, ailettes; e_ = dict(H=H, C=C, sd=sd, bk=bk, d0=d0); bas(H, e_, .93, -.86, .145, .050, .013, PLASTIC)
    # poupe : feux en lame dans le creux, plaque, échappements, diffuseur
    t = np.linspace(.06, .955, 26 if d0 else 9); H.bar(ar.pt(t, .885, .020), .016, .012, TAIL, (1, 0, 0), .4, False); t = np.linspace(.58, .955, 14 if d0 else 5); H.bar(ar.pt(t, .60, .026), .013, .012, TAIL, (1, 0, 0), .4, False); w = np.linspace(.60, .885, 5); H.bar(ar.pt(.955, w, .022), .016, .012, TAIL, (1, 0, 0), .4, False);
    for w in (.34, .47) if d0 else (): H.bar(ar.pt(np.linspace(.42, .96, 12), w, .034), .010, .010, GLOSS, (1, 0, 0), .4, False)
    c = bk.at(A(.712, 0.))[0]; C.rbox(c + A(.0385, 0, 0), (.012, .115, .46), .006, PLATE); C.rbox(c + A(.042, 0, 0), (.014, .135, .485), .006, GLOSS)
    for z in (.068, .168): c = bk.at(A(.494, z))[0]; rr = .041; H.lathe([(.05, rr * .82), (-.024, rr * .86), (-.026, rr * .96), (-.018, rr), (.055, rr * .90)], c, (1, 0, 0), 26, CHROME, sharp=(1, 3)); H.lathe([(.045, rr * .84), (.045, .0005)], c, (1, 0, 0), 14, RUBBER, ao=.2); H.lathe([(-.022, rr * .88), (.044, rr * .84)], c, (1, 0, 0), 20, HOT, ao=.4); H.F[-1] = np.concatenate([H.F[-1], H.F[-1][:, ::-1]])
    ailettes(e_, .312, .420, (.10, .23, .36, .49) if d0 else (.2, .45))
    # vitres et pavillon
    q = np.linspace(-.66, 1.16, 40 if d0 else 16); j = np.arange(nv) if d0 else np.unique(np.r_[np.arange(0, nv, 3), nv - 1]); U, W = np.meshgrid(ui(q), np.minimum(j, nv - 1.001), indexing='ij'); P, N = G.ev(U, W); xm, vm = (q[:-1] + q[1:]) / 2, (W[0, :-1] + W[0, 1:]) / 2; kp = np.ones((len(q) - 1, len(j) - 1), bool); kp[np.ix_(xm < .16, vm > a0 + 1)] = False; (GL if d0 else H).grid(P, GLASS, np.cross(P[21 if d0 else 8, 1] - P[20 if d0 else 7, 1], P[20 if d0 else 7, 2] - P[20 if d0 else 7, 1]) @ N[20 if d0 else 7, 1] < 0, N=N, keep=kp)
    pan = lambda *a_, **k_: panneau(H, G, ui, *a_, **k_)
    jb = lambda v: -.62 + .12 * v / (a1 + 1.2); pan([(jb(a0 - .3) + .003, a0 - .3), (.23, a0 - .3)], [(jb(nv - 1.) + .003, nv - 1.001), (.20, nv - 1.001)], PAINT, .008, 14, 14, (1, 1, 1, 0)) # pavillon
    pan([(.20, a0 - .3), (.60, a0 - .1), (1.14, a0 + .2)], [(.17, a1 + 1.6), (.60, a1 - .6), (1.15, a1 - 2.4)], PAINT, .0066, 16, 5, (0, 0, 1, 1)); pan([(.18, a1 + 1.6), (.60, a1 - .6), (1.15, a1 - 2.4)], [(.18, a1 + 2.5), (.60, a1 + .3), (1.15, a1 - 1.3)], GLOSS, .004, 14, 3, (0, 0, 0, 0), False) # montant avant et son joint
    pan([(-.62, 0), (-1.0, 0), (-1.5, 0), (-1.93, 0)], [(-.50, a1 + 1.2), (-.9, a1 + 1.2), (-1.45, a1 + 1.0), (-1.93, a1 - .5)], PAINT, .008, 16, 10, (1, 0, 0, 1)) # arc-boutant
    pan([(-.625, 0), (.2, 0), (1.12, 0)], [(-.620, .55), (.2, .55), (1.12, .55)], GLOSS, .010, 20, 3, (0, 0, 0, 1), False); pan([(-.555, a0 - .9), (.23, a0 - .9), (1.12, a0 - .4)], [(-.555, a0 - .2), (.23, a0 - .2), (1.12, a0 + .3)], GLOSS, .006, 20, 3, (0, 0, 1, 0), False)
    # appui de porte : ferme le jour entre le bas des vitres et la portière de la vue conducteur
    x = np.linspace(-.62, 1.14, 18 if d0 else 6); e = G.ev(ui(x), 0.)[0] + [0, .006, .004]; zi = np.interp(x, [.80, .95, 1.14], [.712, .680, .660]); yi = np.interp(x, [-.5, .3, .8, 1.0, 1.14], [.748, .736, .736, .753, .764]) - .004
    g = np.stack([e, np.stack([x, yi, zi], 1), np.stack([x, yi - .07, zi + .006], 1)], 0); H.grid(g, RUBBER, np.cross(g[1, 3] - g[0, 3], g[0, 4] - g[0, 3])[1] < 0)
    # capot moteur : fond sombre, lames en chevron entre les arcs-boutants, petite lunette
    x = np.linspace(-.50, -1.90, 16 if d0 else 7); E = G.ev(ui(x), np.interp(x, [-1.93, -1.45, -.9], [a1 - .5, a1 + 1.0, a1 + 1.2]))[0]; yc = np.minimum(pch([(-.45, 1.045), (-1.0, .950), (-1.5, .908), (-1.95, .893)], x), E[:, 1] - .004); I = np.stack([x, yc, E[:, 2] - .018], 1); g = np.stack([E + [0, .004, 0], mix(E, I, .5) + [0, .003, 0], I], 1); s = np.cross(g[1, 0] - g[0, 0], g[0, 1] - g[0, 0])[2] > 0; H.grid(g, PAINT, s); z = np.linspace(0, 1, 5); g = np.stack([np.stack([x, yc + .004 * (1 - w * w), I[:, 2] * w], 1) for w in z], 1); s = np.cross(g[1, 0] - g[0, 0], g[0, 1] - g[0, 0])[1] < 0; H.grid(g, RUBBER, s, ao=.4)
    v_ = np.linspace(a1 + 1.2, nv - 1.001, 7); e = G.ev(ui(jb(v_)), v_)[0]; g = np.stack([e, np.stack([np.full(7, -.60), np.full(7, np.interp(-.60, x[::-1], yc[::-1]) + .004), e[:, 2]], 1)], 0); s = np.cross(g[1, 3] - g[0, 3], g[0, 4] - g[0, 3])[1] < 0; H.grid(g, GLASS, s)
    for xx in (np.linspace(-.74, -1.82, 9) if d0 else np.linspace(-.8, -1.6, 4)): w = np.interp(xx, x[::-1], I[::-1, 2]) - .030; z = np.linspace(0, w, 4); y = np.interp(xx, x[::-1], yc[::-1]); H.bar(np.stack([xx + .05 * z / w, np.full(4, y + .018) + .003 * (1 - (z / w) ** 2), z], 1), .078 if d0 else .11, .009, GLOSS, A(.30, 1, 0), .4)
    H.bar([(-.66, np.interp(-.66, x[::-1], yc[::-1]) + .012, 0), (-1.2, np.interp(-1.2, x[::-1], yc[::-1]) + .034, 0), (-1.86, np.interp(-1.86, x[::-1], yc[::-1]) + .014, 0)], [.030, .036, .024], .016, PAINT, (0, 1, 0), .45)
    # aile basse, tendue entre les deux hanches
    a = np.linspace(0, 1, 13 if d0 else 6); q = np.stack([-2.105 - .030 * (1 - a ** 2), .985 - .062 * a ** 7, .800 * a], 1); H.bar(q, .165 - .030 * a ** 2, .015, CARBON, A(.13, 1, 0), .5); H.bar([(-2.050, .895, .47), (-2.088, .976, .47)], [.080, .070], .008, CARBON, (0, 0, 1), .3, False)
    if d0: e, n = sd.at(A(.02, .600)); H.rbox(e + n * .001, (.150, .018, .006), .003, RUBBER, ao=.3); H.rbox(e + n * .004 + [0, .010, 0], (.150, .006, .008), .003, PAINT)
    # rétroviseurs : à la même place que ceux de la vue conducteur
    m_ = A(P0['mir']); H.bar([m_ + [.055, -.105, -.265], m_ + [.045, -.060, -.13], m_ + [.02, -.030, -.03]], [.050, .040, .055], .012, CARBON, (0, 1, 0), .45); hh = Mesh(); q = [(-.062, 0, .050, .046, .094), (-.050, 0, .053, .048, .098), (.0, .001, .052, .045, .096), (.045, .002, .040, .034, .080), (.075, .002, .018, .016, .045), (.082, .002, .002, .002, .006)]; loft(hh, [(*a_, 3.0) for a_ in q], PAINT, 14, 20); loft(hh, [(-.066, 0, .046, .042, .088, 3.0), (-.050, 0, .046, .042, .088, 3.0)], GLOSS, 6, 20); hh.box((-.0665, .001, 0), (.003, .074, .156), CHROME); H.join(hh, False, rot((0, 1, 0), .10), m_)
    # étriers visibles derrière les jantes, emblème, balais, sièges
    for xw, a_ in zip(P0['ax'], (PI - .55, -.30)): b_ = Mesh(); b_.lathe([(-.035, .150), (-.035, .232), (.040, .232), (.048, .215), (.048, .160), (.040, .150)], (0, 0, 0), (0, 0, 1), 60 if d0 else 24, CALIPER, sharp=(1, 2, 3, 4), a0=a_, a1=a_ + .85); H.join(b_, False, None, (xw, .345, .815))
    embleme(.402)(dict(ft=ft, bk=bk, C=C)); X, _, _, _, _, c = body(P0, .5); c['yd'] = c['yd'] - .045; e = dict(H=H, C=C, p=P0, X=X, c=c); n1 = len(H.V), len(C.V); interior(e); import forge; [M.V.__setitem__(i, np.c_[q[:, 0], np.maximum(q[:, 1], forge.lin(P0['fl'], q[:, 0]) + .025), q[:, 2]]) for M, k in ((H, n1[0]), (C, n1[1])) for i in range(k, len(M.V)) for q in [np.asarray(M.V[i], float)] if len(q)]; e3 = dict(id='aurion', H=H, C=C, po=dict(ph=ph, ga=ga, go=go, fl=fl, ou=ou, ar=ar, dif=dif, oa=oa, ec=ec, ca=ca)); forge.ancrer(e3, n0); forge.controle(e3, fine, n0) if d0 else None
    if d0: essuie(dict(p=dict(P0, gx=(-1.95, 1.16)), G=G, ui=ui, a1=a1 - 1, nv=nv, C=C, H=H))
    for V_, C_ in zip(H.V, H.C): # fond des phares : caché en vue conducteur, où le capot est ouvert
        if len(V_) and np.asarray(V_)[:, 0].min() > 1.45 and int(C_[0, 3] * 255 / 8) in (LAMP, NEON, CHROME): C_[:, 2] = 1.
    ombrer([(H, False), (H, True), (C, False)], 36 if d0 else 20); O = Mesh().join(H).join(H, True).join(C); D = {'car': O}; g2 = Mesh().join(GL).join(GL, True)
    if g2.V: D['verre'] = g2
    n = save(nom, forge.feux_lisses(D)); v, _, _, c, f = O.arr(); mk, nb = np.unique((c[f[:, 0], 3] * 255 / 8).astype(int), return_counts=True); print(nom, n, 'triangles', dict(zip(mk.tolist(), nb.tolist())), 'boîte', v.min(0).round(3), v.max(0).round(3), '%.0f s' % (time.time() - t0)); DET[0] = 1.; return n

# ---------- 5. jante de l'Aurion : dix lames jumelées, creusées vers le moyeu, écrou central
def roue():
    from forge import jante, branche
    return jante('r_aurion', lambda M, f, rim: [branche(M, f, rim, i * 2 * PI / 5 + s * .150, (.040, .032, .027, .028, .040), (.044, .034, .026), GLOSS, .36, s * .150, 8, 1.9, CHROME, bout=-.004) for i in range(5) for s in (-1, 1)], ecrou=6)
def poser_jante(): # la fiche ne change que le nom du modèle de roue
    D_ = json.load(open(J, encoding='utf8')); [w.__setitem__('m', 'r_aurion') for w in D_['aurion']['roues']]; json.dump(D_, open(J, 'w', encoding='utf8'), ensure_ascii=False, indent=0)
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if not a or 'v' in a: aurion('v_aurion')
    if not a or '1' in a: aurion('v_aurion_1', 1)
    if not a or 'r' in a: roue(); poser_jante()
