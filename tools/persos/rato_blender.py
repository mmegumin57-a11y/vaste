# Rato, étape 2 (Blender) : tissu simulé, poids des os, ombres douces, niveaux de détail. Lit build/rato/base.npz, écrit game/assets/models/p_rato*.vprs et p_hab_*.vprs
# blender -b --factory-startup -P tools/persos/rato_blender.py -- [tissu] [poids]   (sans argument : tout)
import bpy, sys, os, struct, time, numpy as np
from mathutils import Vector, kdtree
from mathutils.bvhtree import BVHTree
T0 = time.time(); arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; D = dict(np.load('build/rato/base.npz')); J, PAR, NOM = D['J'], D['par'], [str(x) for x in D['nom']]; ix = NOM.index
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
B = lambda v: np.asarray(v)[..., [0, 2, 1]] * [1, -1, 1]; G = lambda v: np.asarray(v)[..., [0, 2, 1]] * [1, 1, -1] # Godot <-> Blender
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def obj(n, v, f):
    m = bpy.data.meshes.new(n); f = np.asarray(f)[:, ::-1]; m.from_pydata(B(v).tolist(), [], f.tolist()); m.update(); o = bpy.data.objects.new(n, m); sc.collection.objects.link(o); return o
def lire(o):
    dg = bpy.context.evaluated_depsgraph_get(); m = o.evaluated_get(dg).to_mesh(); m.calc_loop_triangles(); v = np.empty(len(m.vertices) * 3, 'f4'); m.vertices.foreach_get('co', v); f = np.empty(len(m.loop_triangles) * 3, 'i4'); m.loop_triangles.foreach_get('vertices', f); return G(v.reshape(-1, 3)).astype(float), f.reshape(-1, 3)[:, ::-1]
def actif(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
def simuler(n, depart, fin, tenu, obstacles, images, raideur, pli): # depart : patron trop long ; fin : place des bords cousus ; tenu : force d'attache par point
    v, f = D['v_' + n], D['f_' + n]; u = np.unique(f); mp = np.zeros(len(v), int); mp[u] = np.arange(len(u)); v, f = v[u], mp[f]; o = obj(n, depart(v), f); actif(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.tris_convert_to_quads(face_threshold=1.2, shape_threshold=1.2); bpy.ops.object.mode_set(mode='OBJECT')
    g = o.vertex_groups.new(name='t'); w = tenu(v); [g.add([int(i)], float(w[i]), 'REPLACE') for i in np.nonzero(w > .01)[0]]
    o.shape_key_add(name='a'); k = o.shape_key_add(name='b'); e = B(fin(v)); k.data.foreach_set('co', e.astype('f4').ravel()); k.value = 0; k.keyframe_insert('value', frame=1); k.value = 1; k.keyframe_insert('value', frame=int(images * .6))
    for q in obstacles:
        if not any(m.type == 'COLLISION' for m in q.modifiers): q.modifiers.new('c', 'COLLISION')
        q.collision.thickness_outer = .0035; q.collision.cloth_friction = 12
    c = o.modifiers.new('tissu', 'CLOTH'); s = c.settings; s.quality = 7; s.mass = .25; s.tension_stiffness = s.compression_stiffness = raideur; s.shear_stiffness = raideur * .5; s.bending_stiffness = pli; s.tension_damping = s.compression_damping = 12; s.bending_damping = 1.2; s.air_damping = 3; s.vertex_group_mass = 't'; s.pin_stiffness = 6
    k_ = c.collision_settings; k_.collision_quality = 4; k_.distance_min = .003; k_.use_self_collision = True; k_.self_distance_min = .003; c.point_cache.frame_start = 1; c.point_cache.frame_end = images; sc.frame_end = images
    for i in range(1, images + 1): sc.frame_set(i)
    v2, f2 = lire(o); print('tissu', n, len(v2), 'pts', 'ecart max %.3f' % np.abs(v2 - fin(v)).max(), '%.0f s' % (time.time() - T0)); return v2, f2
corps = obj('corps', D['v_corps'], D['f_corps'])
def adoucir(v, f, niveaux=1, lisse=1): # subdivision : plis ronds
    o = obj('x', v, f); actif(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.tris_convert_to_quads(face_threshold=1.2, shape_threshold=1.2); bpy.ops.object.mode_set(mode='OBJECT'); m = o.modifiers.new('s', 'SMOOTH'); m.iterations = lisse; m.factor = .4; m = o.modifiers.new('d', 'SUBSURF'); m.levels = niveaux; r = lire(o); bpy.data.objects.remove(o); return r
for quoi in [a for a in ('jean', 'sweat') if a in arg]:
    ch = J[ix('piedD')]; ge = J[ix('tibD')]
    def jd(v): v = v.copy(); b = np.clip((ge[1] + .05 - v[:, 1]) / .45, 0, 1); v[:, 1] -= .085 * b; return v
    def jf(v): v = v.copy(); s = np.sign(v[:, 0]); b = ss(.14, .08, v[:, 1]); ax = np.stack([s * ch[0], v[:, 1] * 0, v[:, 1] * 0 + ch[2] - .004], 1); d = v - ax; d[:, 1] = 0; d *= (1 - .10 * b)[:, None]; r = ax + d; r[:, 1] = v[:, 1] - .012 * b; return r
    if quoi == 'jean': v, f = simuler('jean', jd, jf, lambda v: np.maximum(ss(.945, .965, v[:, 1]), ss(.095, .083, v[:, 1])), [corps], 46, 14, .35); v, f = adoucir(v, f); np.savez('build/rato/jean.npz', v_jean_s=v, f_jean_s=f); continue
    dp = J[ix('mainD')]; co = J[ix('avD')]; dA = (dp - co) / np.linalg.norm(dp - co); mi = lambda v: np.stack([np.abs(v[:, 0]), v[:, 1], v[:, 2]], 1); br = lambda v: ss(.165, .205, np.abs(v[:, 0]) + .10 * (1.2 - v[:, 1]))
    def sd(v): m = mi(v); t = np.clip((m - co) @ dA + .06, 0, 1) / .27; m = m + dA * (.070 * t * br(v))[:, None]; m[:, 1] -= (1 - br(v)) * .034 * np.clip((1.08 - v[:, 1]) / .2, 0, 1); m[:, 0] *= np.sign(v[:, 0]); return m
    def sf(v):
        m = mi(v); l = (m - dp) @ dA; b = ss(-.075, -.045, l) * br(v); ax = dp + dA * l[:, None]; m = m + (ax + (m - ax) * (.0290 / np.maximum(np.linalg.norm(m - ax, axis=1), .02))[:, None] - m) * b[:, None]
        q = (1 - br(v)) * ss(.915, .885, v[:, 1]); cx = np.stack([m[:, 0] * 0, m[:, 1], m[:, 2] * 0 + .012], 1); m = m + (cx + (m - cx) * .975 - m) * q[:, None]; m[:, 1] += .018 * q; m[:, 0] *= np.sign(v[:, 0]); return m
    def sw(v): m = mi(v); l = (m - dp) @ dA; return np.maximum.reduce([ss(-.056, -.044, l) * br(v), (1 - br(v)) * ss(.900, .885, v[:, 1]), ss(.115, .100, np.linalg.norm((v - [0, 1.43, .012]) / [1, 1.15, 1], axis=1))])
    jo = obj('jeanc', D['v_jean'], D['f_jean']); v, f = simuler('sweat', sd, sf, sw, [corps, jo], 50, 11, .8); v, f = adoucir(v, f); np.savez('build/rato/sweat.npz', v_sweat_s=v, f_sweat_s=f)
if 'jean' in arg or 'sweat' in arg: sys.exit()
for n in ('jean', 'sweat'): D.update(np.load(f'build/rato/{n}.npz'))
if 'voir' in arg:
    E = {k: D[k] for k in D if not (k[2:] in ('sweat', 'jean', 'corps') and k[1] == '_')}
    for n, m in (('sweat', 1), ('jean', 2)): E['v_' + n], E['f_' + n], E['m_' + n] = D[f'v_{n}_s'], D[f'f_{n}_s'], np.full(len(D[f'v_{n}_s']), m); [E.pop(f'{a}_{n}_s') for a in 'vf']
    np.savez('build/rato/voir.npz', **E)
    sys.exit()
# --- poids des os ---
N_ = len(J); joindre = lambda L: (np.concatenate([D['v_' + k] for k in L]), np.concatenate([D['f_' + k] + o for k, o in zip(L, np.cumsum([0] + [len(D['v_' + k]) for k in L]))]))
def chaleur(): # os visibles du corps, coupés pour répartir la torsion
    arm = bpy.data.armatures.new('a'); ao = bpy.data.objects.new('a', arm); sc.collection.objects.link(ao); actif(ao); bpy.ops.object.mode_set(mode='EDIT'); P = lambda n: J[ix(n)]; L = [('hanches', P('hanches') + [0, -.05, 0], P('dos')), ('dos', P('dos'), P('torse')), ('torse', P('torse'), P('cou') - [0, .03, 0]), ('cou', P('cou'), P('tete') + [0, .02, 0])]
    for g in 'GD':
        b, a, m, c, t, p = (P(n + g) for n in ('bras', 'av', 'main', 'cuis', 'tib', 'pied')); L += [('clav' + g, P('clav' + g), b + (P('clav' + g) - b) * .22), ('brasT' + g, b, b + (a - b) * .34), ('bras' + g, b + (a - b) * .34, a), ('av' + g, a, a + (m - a) * .58), ('avT' + g, a + (m - a) * .58, m), ('main' + g, m, m + (m - a) * .1), ('cuisT' + g, c, c + (t - c) * .30), ('cuis' + g, c + (t - c) * .30, t), ('tib' + g, t, p), ('pied' + g, p, p + np.array([0, -.03, -.02]))]
    for n, h, t in L: b = arm.edit_bones.new(n); b.head = B(h); b.tail = B(t)
    bpy.ops.object.mode_set(mode='OBJECT'); bpy.ops.object.select_all(action='DESELECT'); corps.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active = ao; bpy.ops.object.parent_set(type='ARMATURE_AUTO'); W = np.zeros((len(D['v_corps']), N_)); noms = [g.name for g in corps.vertex_groups]
    for v in corps.data.vertices:
        for g in v.groups: W[v.index, ix(noms[g.group])] = g.weight
    s = W.sum(1); print('poids corps : sans os', int((s < .01).sum()), '%.0f s' % (time.time() - T0)); W[s < .01, 0] = 1; return W / W.sum(1, keepdims=True)
def voisins(v, f): # lissage le long de la surface
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); return np.concatenate([e, e[:, ::-1]])
def lisser(W, v, f, n, k=.5):
    e = voisins(v, f); c = np.bincount(e[:, 0], minlength=len(v))[:, None]
    for _ in range(n): S = np.zeros_like(W); np.add.at(S, e[:, 0], W[e[:, 1]]); W = np.where(c > 0, W * (1 - k) + k * S / np.maximum(c, 1), W)
    return W
def proches(src, v, k=8):
    t = kdtree.KDTree(len(src)); [t.insert(p, i) for i, p in enumerate(src)]; t.balance(); I = np.zeros((len(v), k), int); R = np.zeros((len(v), k))
    for i, p in enumerate(v): q = t.find_n(p, k); I[i] = [x[1] for x in q]; R[i] = [x[2] for x in q]
    return I, R
def segs(v, S, e, p): # S : [(os, a, b)] ; poids selon la distance à chaque os
    d = np.zeros((len(v), len(S)));
    for i, (_, a, b) in enumerate(S): u = b - a; t = np.clip((v - a) @ u / max(u @ u, 1e-9), 0, 1); d[:, i] = np.linalg.norm(v - a - t[:, None] * u, axis=1)
    w = 1 / (d + e) ** p; w /= w.sum(1, keepdims=True); W = np.zeros((len(v), N_)); [np.add.at(W, (slice(None), ix(o)), w[:, i]) for i, (o, _, _) in enumerate(S)]; return W
# le bas du sweat rentre dans le bord-côte
v = D['v_sweat_s']; vb = D['v_bord']; ab, av_ = (np.arctan2(q[:, 0], q[:, 2] - .012) for q in (vb, v)); rb, rv = (np.hypot(q[:, 0], q[:, 2] - .012) for q in (vb, v)); cote = np.array([rb[np.abs(np.angle(np.exp(1j * (ab - t)))) < .06].max() for t in np.linspace(-np.pi, np.pi, 90)]); lim = np.interp(av_, np.linspace(-np.pi, np.pi, 90), cote) - .0085
t = ss(.922, .900, v[:, 1]) * (rv < .19) * (zone_x := np.abs(v[:, 0]) < .185); k_ = np.where(rv > lim, 1 + (lim / rv - 1) * t, 1); v[:, 0] *= k_; v[:, 2] = .012 + (v[:, 2] - .012) * k_
Wc = chaleur(); c_, K = D['tete_c'], float(D['K']); PO = {}
def rigide(v, *L): W = np.zeros((len(v), N_)); [W.__setitem__((slice(None), ix(o)), w) for o, w in L]; return W
ZO = np.isin(Wc.argmax(1), [ix(a + g) for a in ('brasT', 'bras', 'av', 'avT', 'main') for g in 'GD']); ZT = {k: BVHTree.FromPolygons(D['v_' + k].tolist(), D['f_' + k].tolist()) for k in ('zt', 'zb')}
def zone(v): d = {k: np.array([t.find_nearest(p)[3] for p in v]) for k, t in ZT.items()}; return ss(-.012, .012, d['zt'] - d['zb']) # 1 : manche, 0 : buste
for k in [k[2:] for k in D if k.startswith('v_') and k[2:] not in ('zt', 'zb')]:
    v, f, b = D['v_' + k], D['f_' + k], D.get('b_' + k); q = (v - c_) / K
    if k == 'corps': W = Wc
    elif k in ('jean_s', 'sweat_s', 'bord', 'poignetG', 'poignetD'):
        i_ = np.nonzero(~ZO)[0]; I, R = proches(D['v_corps'][i_], v); I = i_[I]; w = 1 / (R + .004) ** 2; W = (Wc[I] * (w / w.sum(1, keepdims=True))[..., None]).sum(1); W = lisser(W, v, f, 14 if k.endswith('_s') else 4)
        if k == 'sweat_s': # la manche ne suit que le bras, le buste que le buste ; l'épaule fait le lien
            a = zone(v); a = lisser(a[:, None], v, f, 3)[:, 0]; S = []
            for z in (ZO, ~ZO): i_ = np.nonzero(z)[0]; I, R = proches(D['v_corps'][i_], v); w = 1 / (R + .004) ** 2; S.append((Wc[i_[I]] * (w / w.sum(1, keepdims=True))[..., None]).sum(1))
            e = voisins(v, f); bas = v[:, 1] < 1.13; e = e[bas[e[:, 0]] & bas[e[:, 1]]]; lab = np.arange(len(v)) # sous l'aisselle, chaque morceau de tissu est tout manche ou tout buste
            while True:
                n_ = lab.copy(); np.minimum.at(n_, e[:, 0], lab[e[:, 1]]); n_ = n_[n_]
                if (n_ == lab).all(): break
                lab = n_
            mo = [np.nonzero(bas & (lab == l))[0] for l in np.unique(lab[bas])]; print('poids sweat, morceaux sous l\'aisselle (3 attendus) :', [(len(m), round(float(a[m].mean()), 2)) for m in mo])
            for m in mo: x = float(a[m].mean() > .5); t = ss(1.13, 1.08, v[m, 1]); a[m] = a[m] * (1 - t) + x * t
            W = lisser(S[0] * a[:, None] + S[1] * (1 - a[:, None]), v, f, 9)
        if k in ('sweat_s', 'bord'): h = np.zeros(N_); h[0] = 1; t = (.6 * ss(.99, .92, v[:, 1]) * (a < .5 if k == 'sweat_s' else 1))[:, None]; W = W * (1 - t) + h * t # le bas du sweat tient aux hanches
        if k.startswith('poi'): g = k[-1]; W = rigide(v, ('avT' + g, .85), ('av' + g, .15))
    elif k == 'tete':
        y = v[:, 1]; t = ss(J[3][1] - .02, J[4][1] + .035, y - .25 * v[:, 2]); co = ss(J[3][1] - .075, J[3][1] + .02, y); yb = -.0535 + .10 * (q[:, 2] + .085); de = ss(.004, -.004, q[:, 1] - yb); ma = de * ss(-.030, -.085, q[:, 2]) * ss(-.086, -.080, q[:, 1]) ** 0; ma = np.where(q[:, 2] < -.084, (q[:, 1] < yb) * 1. * ss(-.030, -.084, q[:, 2]), ma)
        ne = ss(-.150, -.185, q[:, 2]) * (1 - ma) * .8; W = rigide(v, ('torse', (1 - co)), ('cou', co * (1 - t)), ('tete', co * t * (1 - ma) * (1 - ne)), ('machoire', co * t * ma), ('nez', co * t * (1 - ma) * ne))
    elif k[:4] == 'main':
        g = k[-1]; m = J[ix(k)]; S = [(k, m + [0, -.012, 0], J[ix(n + '0' + g)] * .97 + m * .03) for n in ('index', 'majeur', 'annul', 'auric', 'pouce')] + [('avT' + g, m + [0, .035, 0], m + [0, .006, 0])]
        for n in ('index', 'majeur', 'annul', 'auric', 'pouce'):
            P = [J[ix(n + str(i) + g)] for i in range(3)]; P.append(P[2] + (P[2] - P[1]) * .95); S += [(n + str(i) + g, P[i], P[i + 1]) for i in range(3)]
        W = segs(v, S, .0022, 6); W = lisser(W, v, f, 3)
    elif k == 'queue': Q = [J[ix('hanches')] * [0, 1, 0] + [0, .02, .02]] + [J[ix(f'q{i}')] for i in range(6)]; Q.append(Q[-1] * 2 - Q[-2]); u = np.repeat(np.arange(len(v) // 12) / 9, 12); W = np.zeros((len(v), N_)); L = [0] + [ix(f'q{i}') for i in range(6)]; [W.__setitem__((slice(None), L[i]), (lambda x: np.where(x < .5, .75 - x * x, .5 * np.clip(1.5 - x, 0, 9) ** 2))(np.abs(np.clip(u, .5, 6.5) - i - .5))) for i in range(7)]
    elif k[:7] == 'oreille': g = k[-1]; a = J[ix('orA' + g)]; h = np.linalg.norm(v - a, axis=1); t = ss(.030, .095, h); u = ss(.010, .040, h); W = rigide(v, ('tete', 1 - u), ('orA' + g, u * (1 - t)), ('orB' + g, u * t))
    elif k in ('capuche', 'cordon'): t = ss(1.36, 1.46, v[:, 1]) * .35; W = rigide(v, ('torse', 1 - t), ('cou', t))
    elif k[:-1] in ('basket', 'semelle', 'languette', 'lacet'): g = k[-1]; t = ss(.020, -.030, v[:, 2] - J[ix('ort' + g)][2]) if k[0] in 'bs' else 0.; W = rigide(v, ('pied' + g, 1 - t), ('ort' + g, t))
    else: W = np.zeros((len(v), N_)); W[np.arange(len(v)), b] = 1
    PO[k] = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
# cordons posés sur le sweat
def normales(v, f): n = np.cross(v[f[:, 2]] - v[f[:, 0]], v[f[:, 1]] - v[f[:, 0]]); N = np.zeros_like(v); [np.add.at(N, f[:, i], n) for i in range(3)]; return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
bv = BVHTree.FromPolygons(np.concatenate([D['v_sweat_s'], D['v_capuche']]).tolist(), np.concatenate([D['f_sweat_s'], D['f_capuche'] + len(D['v_sweat_s'])]).tolist()); v = D['v_cordon']; n1 = 18 * 7 + 2 * 7
for a, b in ((0, 20), (20, 40)): # chaque cordon, 20 anneaux de 7 points
    m = v[a * 7:b * 7].reshape(-1, 7, 3).mean(1); z = np.array([(lambda h: h[0].z if h[0] else np.nan)(bv.ray_cast(Vector((p[0], p[1], -.4)), Vector((0, 0, 1)))) for p in m]); z = np.where(np.isnan(z), np.nanmin(z), z); z = np.array([z[max(0, i - 2):i + 3].min() for i in range(len(z))]); z = np.convolve(np.pad(z, 2, 'edge'), np.ones(5) / 5, 'valid'); v[a * 7:b * 7, 2] += np.repeat(z - .0028 - m[:, 2], 7)
# --- groupes, ombres douces, niveaux ---
GR = {'rato': {'poil': ['tete'], 'corps': ['nez', 'oeilG', 'oeilD', 'paupHG', 'paupBG', 'paupHD', 'paupBD', 'oreilleG', 'oreilleD', 'dentH', 'dentB', 'langue', 'moustaches', 'griffe', 'mainG', 'mainD', 'queue']}, 'rato_nu': {'corps': ['corps']}, 'hab_sweat': {'corps': ['sweat_s', 'capuche', 'poignetG', 'poignetD', 'bord', 'cordon']}, 'hab_jean': {'corps': ['jean_s']}, 'hab_baskets': {'corps': [a + g for a in ('basket', 'semelle', 'languette', 'lacet') for g in 'GD']}}
tout = joindre([k for k in PO if k not in ('corps', 'jean', 'sweat', 'moustaches')]); BV = BVHTree.FromPolygons(tout[0].tolist(), tout[1].tolist()); rg = np.random.default_rng(1); RA = rg.normal(size=(22, 3)); RA /= np.linalg.norm(RA, axis=1, keepdims=True)
def ombre(v, n, portee=.11):
    r = np.zeros(len(v))
    for i in range(len(v)):
        o = Vector(v[i] + n[i] * .0028); s = 0.
        for d in RA:
            e = d if d @ n[i] > 0 else -d; e = e + n[i] * .35; h = BV.ray_cast(o, Vector(e), portee)
            if h[0]: s += 1 - h[3] / portee * .7
        r[i] = s / len(RA)
    return np.clip(1.06 - r * 1.05, .12, 1)
MAT = {'sweat_s': 1, 'jean_s': 2}; F_ = {}
def pieces(k): # surface complète d'une pièce
    if k in F_: return F_[k]
    v, f = D['v_' + k], D['f_' + k]; v = lisser(v, v, f, {'main': 3, 'orei': 4, 'capu': 3, 'tete': 1, 'baske': 1, 'bask': 1, 'nez': 1}.get(k[:4], 0)); n = normales(v, f); m = D.get('m_' + k, np.full(len(v), MAT.get(k, 0))).astype(int); a = ombre(v, n) if k != 'moustaches' else np.ones(len(v)); a = lisser(a[:, None], v, f, 2)[:, 0]; g = np.zeros(len(v)); q = (v - c_) / K
    if k == 'tete': # longueur du poil : court sur le museau, nul autour de l'œil, du nez et dans la bouche
        x = np.abs(q[:, 0]); g = .30 + .70 * ss(-.175, -.040, q[:, 2]); g *= ss(.0195, .0300, np.linalg.norm(np.stack([x, q[:, 1], q[:, 2]], 1) - [.0475, .0165, -.0770], axis=1)); g *= ss(.010, .020, np.linalg.norm(q - [0, -.024, -.196], axis=1)); yb = -.0535 + .10 * (q[:, 2] + .085); dedans = (n[:, 1] * np.sign(q[:, 1] - yb) < -.2) & (np.abs(q[:, 1] - yb) < .0135) & (q[:, 2] < -.080); g *= np.where(q[:, 2] < -.080, ss(.0012, .0060, np.abs(q[:, 1] - yb)), 1); g[dedans] = 0; m = np.where(dedans, 8, 7); g *= 1 - .75 * ss(.030, .012, np.linalg.norm(np.stack([x, q[:, 1], q[:, 2]], 1) - [.058, .058, .024], axis=1)); g *= .55 + .45 * a
    F_[k] = (v, f, n, m, a, g, PO[k]); return F_[k]
def reduire(v, f, taux):
    o = obj('r', v, f); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = taux; r = lire(o); bpy.data.objects.remove(o); return r
def ecrire(nom, surf):
    b = b'VPRS' + struct.pack('<I', N_) + b''.join(struct.pack('<i3f', int(PAR[i]), *J[i]) for i in range(N_)) + struct.pack('<I', len(surf)); nt = 0
    for lab, L in surf:
        o = np.cumsum([0] + [len(x[0]) for x in L]); v, n, m, a, g, W = (np.concatenate([x[i] for x in L]) for i in (0, 2, 3, 4, 5, 6)); f = np.concatenate([x[1] + o[i] for i, x in enumerate(L)]); u = np.unique(f); mp = np.zeros(len(v), int); mp[u] = np.arange(len(u)); f = mp[f]; v, n, m, a, g, W = v[u], n[u], m[u], a[u], g[u], W[u]
        I = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, I, 1); w = w / w.sum(1, keepdims=True); w = np.round(w * 255).astype(int); w[:, 0] += 255 - w.sum(1); I[w == 0] = 0; C = np.stack([a * 255, np.clip(g, 0, 1) * 255, v[:, 0] * 0, m * 8 + 4], 1).astype(np.uint8)
        b += lab.encode().ljust(32, b'\0') + struct.pack('<II', len(v), f.size) + v.astype('<f4').tobytes() + n.astype('<f4').tobytes() + C.tobytes() + I.astype(np.uint8).tobytes() + w.astype(np.uint8).tobytes() + f.astype('<u4').tobytes(); nt += len(f)
    open('game/assets/models/p_%s.vprs' % nom, 'wb').write(b); print('ecrit', nom, nt, 'triangles, %.0f ko, %.0f s' % (len(b) / 1024, time.time() - T0), flush=True)
TAUX = {'queue': (1, .55, .22), 'tete': (1, .11, .03), 'jean_s': (.42, .055, .014), 'sweat_s': (.50, .075, .018), 'corps': (.45, .12, .04)}
for nom, S in GR.items():
    for lod in range(3):
        out = []
        for lab, L in S.items():
            E = []
            for k in L:
                x = pieces(k); t = TAUX.get(k, (.36 if k[:4] in ('paup', 'oeil') else (.62 if k[:4] in ('main', 'orei', 'bask', 'seme') else .8), .075, .018))[lod]
                if lod == 2 and k in ('moustaches', 'langue', 'griffe', 'dentB', 'cordon') or (lod == 1 and k in ('langue',)) or (lod == 2 and k[:5] in ('lacet',)): continue
                if k == 'moustaches': t = 1
                if t < 1:
                    v, f = reduire(x[0], x[1], t); I, R = proches(x[0], v, 3); w = 1 / (R + 1e-5); w /= w.sum(1, keepdims=True); mel = lambda q: (q[I] * (w if q.ndim == 1 else w[..., None])).sum(1); n = mel(x[2]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); E.append((v, f, n, x[3][I[:, 0]], mel(x[4]), mel(x[5]), mel(x[6])))
                else: E.append(x)
            out.append((lab, E))
        ecrire(nom + ('_%d' % lod if lod else ''), out)
