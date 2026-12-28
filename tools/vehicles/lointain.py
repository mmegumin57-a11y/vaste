# (la couleur vient de peaux.py, à relancer si une voiture change)
# Versions lointaines (une seule surface) des voitures de circulation, par simplification dans Blender : t_<id> ~3 000 triangles, u2_<id> ~700.
# "blender" -b --python tools/vehicles/lointain.py -- id1 id2 ...
import bpy, bmesh, sys, os, json, struct, numpy as np, time
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); D = R + '/game/assets/models/'
def lire(n):
    p = D + n + '_1.vmsh'; p = p if os.path.exists(p) else D + n + '.vmsh'; b = open(p, 'rb').read(); ns = struct.unpack_from('<I', b, 4)[0]; o = 8; S = []
    for _ in range(ns):
        nm = b[o:o + 32].split(b'\0')[0].decode(); nv, ni, fl = struct.unpack_from('<III', b, o + 32); o += 44; v = np.frombuffer(b, np.float32, nv * 3, o).reshape(-1, 3); o += nv * 12 + nv * 12 + nv * 8 + (nv * 8 if fl & 1 else 0); c = np.frombuffer(b, np.uint8, nv * 4, o).reshape(-1, 4); o += nv * 4; f = np.frombuffer(b, np.uint32, ni, o).reshape(-1, 3); o += ni * 4; S.append((nm, v, c, f))
    return S
V = json.load(open(D + 'vehicules.json')); ids = sys.argv[sys.argv.index('--') + 1:]
def ecrit(q, nom):
    q.polygons.foreach_set('use_smooth', [True] * len(q.polygons)); q.set_sharp_from_angle(angle=.75); q.calc_loop_triangles() if hasattr(q, 'calc_loop_triangles') else None; n = len(q.loops); co = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get('co', co); co = co.reshape(-1, 3); vi = np.empty(n, np.int32); q.loops.foreach_get('vertex_index', vi); no = np.empty(n * 3, np.float32); q.corner_normals.foreach_get('vector', no); no = no.reshape(-1, 3); mi = np.empty(len(q.polygons), np.int32); q.polygons.foreach_get('material_index', mi); mi = np.repeat(mi, 3); ao = np.empty(len(q.vertices), np.float32); q.attributes['ao'].data.foreach_get('value', ao)
    no = -no; K = np.concatenate([vi[:, None], np.round(no * 12).astype(int), mi[:, None]], 1); _, i, inv = np.unique(K, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1); v = co[vi[i]]; nn = no[i]; c = np.zeros((len(i), 4), np.uint8); c[:, 0] = np.clip(ao[vi[i]] * 255, 0, 255); c[:, 3] = mi[i] * 8 + 4; F2 = inv.reshape(-1, 3).astype(np.uint32)
    with open(D + nom + '.vmsh', 'wb') as h: h.write(b'VMSH' + struct.pack('<I', 1) + b'car'.ljust(32, b'\0') + struct.pack('<III', len(v), F2.size, 0)); h.write(v.astype(np.float32).tobytes()); h.write(nn.astype(np.float32).tobytes()); h.write(v[:, [2, 1]].astype(np.float32).tobytes()); h.write(c.tobytes()); h.write(F2.tobytes())
    return len(F2), len(v)
for vid in ids:
    t0 = time.time(); P, M, A, F = [], [], [], []; k = 0
    def ajoute(S, T, off):
        global k
        for nm, v, c, f in S:
            m = c[:, 3] // 8; mf = m[f[:, 0]] if nm != 'verre' else np.full(len(f), 6); g = ~np.isin(mf, (10, 11, 18, 26, 12, 13, 27, 29)); f = f[g]; mf = mf[g]; P.append(v @ T.T + off); A.append(c[:, 0] / 255.); F.append(f + k); M.append(mf); k += len(v)
    ajoute(lire('v_' + vid), np.eye(3), np.zeros(3)); I = np.eye(3); Y = np.diag([-1., 1., -1.])
    for w in V[vid].get('roues', []): ajoute(lire(w['m']), Y if w['p'][0] < -.01 else I, np.array(w['p']))
    p = np.concatenate(P); a = np.concatenate(A); f = np.concatenate(F); m = np.concatenate(M).astype(int); r = []
    for nom, colle, mini_, cible in (('t_', .006, .10, 1900), ('u2_', .006, .30 * min(3.3, max(1., V[vid]['l'] / 4.8) ** 2.5), 520)):
        u, i, inv = np.unique(np.round(p / colle).astype(int), axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1); f1 = inv[f]; ok = (f1[:, 0] != f1[:, 1]) & (f1[:, 1] != f1[:, 2]) & (f1[:, 0] != f1[:, 2]); f1 = f1[ok]; m1 = m[ok]; q0 = p[i]
        # petites pièces isolées : retirées
        L = np.arange(len(q0))
        while True:
            L2 = L.copy(); mn = L[f1].min(1); [np.minimum.at(L2, f1[:, j], mn) for j in range(3)]; L2 = L2[L2]
            if (L2 == L).all(): break
            L = L2
        lo = np.full((len(q0), 3), 9e9); hi = -lo; [np.minimum.at(lo, L[f1[:, j]], q0[f1[:, j]]) for j in range(3)]; [np.maximum.at(hi, L[f1[:, j]], q0[f1[:, j]]) for j in range(3)]; d = np.linalg.norm(np.maximum(hi - lo, 0), axis=1); g = (d[L[f1[:, 0]]] > mini_) | np.isin(m1, (7, 8));
        if V[vid]['l'] > 6: e2 = np.sort(np.maximum(hi - lo, 0), axis=1)[:, 1]; g &= (e2[L[f1[:, 0]]] > (.30 if nom == 'u2_' else .24)) | np.isin(m1, (7, 8)) # nervures et baguettes des camions : la peau de couleur suffit
        f1 = f1[g]; m1 = m1[g]; _, un = np.unique(np.sort(f1, 1), axis=0, return_index=True); f1 = f1[un]; m1 = m1[un]
        me = bpy.data.meshes.new(vid); me.from_pydata(q0.tolist(), [], f1.tolist()); [me.materials.append(bpy.data.materials.new('m%d' % z)) for z in range(32)]; nf = len(me.polygons); me.polygons.foreach_set('material_index', m1[:nf].astype(np.int32)); at = me.attributes.new('ao', 'FLOAT', 'POINT'); at.data.foreach_set('value', a[i].astype(np.float32)); me.update(); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new(vid, me); bpy.context.collection.objects.link(ob); n = len(me.polygons)
        if True: # enveloppe étanche très simple, matières reprises sur la voiture d'origine
            from mathutils import Vector
            from mathutils.bvhtree import BVHTree
            src = me; bv = BVHTree.FromPolygons([x.co.copy() for x in src.vertices], [tuple(x.vertices) for x in src.polygons]); sm = [x.material_index for x in src.polygons]; md = ob.modifiers.new('r', 'REMESH'); md.mode = 'VOXEL'; md.voxel_size = .062 if nom == 'u2_' else .046; q = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = q
            so = bpy.data.objects.new('src', src); bpy.context.collection.objects.link(so); md = ob.modifiers.new('s', 'SHRINKWRAP'); md.target = so; md.wrap_method = 'NEAREST_SURFACEPOINT'; md.wrap_mode = 'ON_SURFACE'; q = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = q; so.hide_set(True); # l'enveloppe épouse la vraie carrosserie
            md = ob.modifiers.new('d', 'DECIMATE'); md.ratio = min(1., cible / (2 * max(len(q.polygons), 1))); md.use_collapse_triangulate = True; q = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = q
            for z in range(32): q.materials.append(bpy.data.materials.new('n%d' % z)) if len(q.materials) < 32 else None
            q.polygons.foreach_set('material_index', np.array([sm[bv.find_nearest(x.center)[2]] for x in q.polygons], np.int32)); at = q.attributes.get('ao') or q.attributes.new('ao', 'FLOAT', 'POINT'); y = np.array([x.co.z if False else x.co.y for x in q.vertices]); at.data.foreach_set('value', np.clip(.35 + y * 1.1, 0, 1).astype(np.float32)); n = len(q.polygons)
        for _ in range(4):
            if n <= cible * 1.08: break
            md = ob.modifiers.new('d', 'DECIMATE'); md.ratio = cible / n; md.use_collapse_triangulate = True; e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); q = bpy.data.meshes.new_from_object(e); ob.modifiers.clear(); ob.data = q
            if len(q.polygons) > n * .97: n = len(q.polygons); break
            n = len(q.polygons)
        ob.data.flip_normals(); r.append(ecrit(ob.data, nom + vid)) # sens de Godot
    print('LOIN', vid, r, '%.1fs' % (time.time() - t0))
