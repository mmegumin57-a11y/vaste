# Passants réalistes : personnes de Microsoft Rocketbox (licence MIT) ramenées au squelette du jeu, bras le long du corps, en trois niveaux de détail.
# blender -b --python tools/persos/gens_reels.py -- <dossier des modèles>  puis  python tools/persos/gens_images.py <dossier>
# Sort game/assets/models/p_<nom>_1/_2/_3.vprs (format VPRU : comme VPRS, plus deux flottants d'image par sommet).
import bpy, sys, os, glob, struct, json
import numpy as np
from mathutils import Matrix
SRC = sys.argv[sys.argv.index('--') + 1]; ICI = os.path.dirname(os.path.abspath(__file__)); NOMS = json.load(open(os.path.join(ICI, 'gens_reels.json'), encoding='utf8'))
seul = sys.argv[sys.argv.index('--') + 2:]
PAR = [-1, 0, 1, 2, 3, 2, 5, 6, 2, 8, 9, 0, 11, 12, 0, 14, 15]
OS = ['Pelvis', 'Spine', 'Spine1', 'Neck', 'Head', 'L UpperArm', 'L Forearm', 'L Hand', 'R UpperArm', 'R Forearm', 'R Hand', 'L Thigh', 'L Calf', 'L Foot', 'R Thigh', 'R Calf', 'R Foot']
A = np.array
def vers(p): p = np.asarray(p, float); return np.stack([-p[..., 0], p[..., 2], p[..., 1]], -1) # Blender (face à -y, z en haut) → jeu (face à -z, y en haut)
def tourne(a, b): # plus petite rotation qui amène a sur b
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b; K = A([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def groupe(n, parent): # os du modèle → os du jeu
    while n:
        c = n.replace('Bip01 ', '')
        if c in OS: return OS.index(c)
        if c == 'Spine2' or 'Clavicle' in c: return 2
        n = parent.get(n)
    return 0
def lit(o, a, J, seuil=None): # sommets uniques (position, normale, image) avec leurs poids
    me = o.data; me.calc_loop_triangles(); nl = len(me.loops); vi = np.zeros(nl, int); me.loops.foreach_get('vertex_index', vi); uv = np.zeros(nl * 2, 'f'); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
    no = np.zeros(nl * 3, 'f'); me.corner_normals.foreach_get('vector', no); no = no.reshape(-1, 3); co = np.zeros(len(me.vertices) * 3, 'f'); me.vertices.foreach_get('co', co); M = A(o.matrix_world); co = co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]; no = no @ M[:3, :3].T; no /= np.maximum(np.linalg.norm(no, axis=1, keepdims=True), 1e-9)
    par = {b.name: b.parent.name if b.parent else None for b in a.data.bones}; gi = [groupe(g.name, par) for g in o.vertex_groups]; W = np.zeros((len(co), 17))
    for v in me.vertices:
        for g in v.groups: W[v.index, gi[g.group]] += g.weight
    W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    nt = len(me.loop_triangles); F = np.zeros(nt * 3, int); me.loop_triangles.foreach_get('loops', F); F = F.reshape(-1, 3); mt = np.zeros(nt, int); me.loop_triangles.foreach_get('material_index', mt)
    genre = [0 if 'head' in m.name else 5 if 'opacity' in m.name else 1 for m in me.materials]; ml = np.zeros(nl, int); ml[F.ravel()] = np.repeat(A(genre)[mt], 3)
    return vers(co)[vi], vers(no), uv, ml, W[vi], F
def pose(V, N, W, J): # bras de la pose en A vers le bas ; renvoie les sommets et les articulations déplacés
    R = [np.eye(3)] * 17; T = [np.zeros(3)] * 17; J2 = J.copy()
    for s, o in ((-1, 5), (1, 8)):
        R1 = tourne(J[o + 1] - J[o], A([s * .034, -.27, .012])); e = J[o] + R1 @ (J[o + 1] - J[o]); R2 = tourne(R1 @ (J[o + 2] - J[o + 1]), A([s * .008, -.245, -.050])) @ R1; h = e + R2 @ (J[o + 2] - J[o + 1])
        R[o], T[o] = R1, J[o] - R1 @ J[o]; R[o + 1], T[o + 1] = R2, e - R2 @ J[o + 1]; R[o + 2], T[o + 2] = R2, h - R2 @ J[o + 2]; J2[o + 1], J2[o + 2] = e, h
    P = sum(W[:, k:k + 1] * (V @ R[k].T + T[k]) for k in range(17)); Q = sum(W[:, k:k + 1] * (N @ R[k].T) for k in range(17)); return P, Q / np.maximum(np.linalg.norm(Q, axis=1, keepdims=True), 1e-9), J2
def place(uv, ml): # corps à gauche (carré 1), visage en haut à droite, cheveux en bas à droite ; l'image mesure 1,5 × 1
    u, v = np.clip(uv[:, 0], .001, .999), np.clip(1 - uv[:, 1], .001, .999); c = ml == 1; return np.stack([np.where(c, u, 1 + u / 2) / 1.5, np.where(c, v, np.where(ml == 0, v / 2, .5 + v / 2))], 1)
def ecrit(nom, V, N, uv, ml, W, F, J):
    c = np.concatenate([np.round(V, 5), np.round(N, 2), np.round(uv, 5), ml[:, None]], 1); _, i, inv = np.unique(c, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); V, N, uv, ml, W, F = V[i], N[i], uv[i], ml[i], W[i], inv[F]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F if (fn * N[F[:, 0]]).sum() < 0 else F[:, [0, 2, 1]] # Godot : sens horaire
    o = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, o, 1); w /= w.sum(1, keepdims=True); q = np.round(w * 255).astype(int); q[:, 0] += 255 - q.sum(1)
    C = np.stack([np.full(len(V), 255), np.zeros(len(V)), np.zeros(len(V)), ml * 8 + 4], 1).astype(np.uint8)
    b = b'VPRU' + struct.pack('<I', 17) + b''.join(struct.pack('<i3f', PAR[k], *J[k]) for k in range(17)) + struct.pack('<I', 1) + b'corps'.ljust(32, b'\0') + struct.pack('<II', len(V), F.size) + V.astype('<f4').tobytes() + N.astype('<f4').tobytes() + C.tobytes() + o.astype(np.uint8).tobytes() + q.astype(np.uint8).tobytes() + place(uv, ml).astype('<f4').tobytes() + F.astype('<u4').tobytes()
    open(os.path.join(ICI, '..', '..', 'game', 'assets', 'models', 'p_%s.vprs' % nom), 'wb').write(b); return len(F)
commun = {}
for av, nom in NOMS.items():
    if seul and nom not in seul: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=glob.glob(os.path.join(SRC, av, '*.fbx'))[0], use_anim=False)
    a = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]; o = [o for o in bpy.data.objects if o.type == 'MESH'][0]; J = vers(A([list(a.matrix_world @ a.data.bones['Bip01 ' + b].head_local) for b in OS])); J[[0, 1, 2, 3, 4], 0] = 0
    for m in list(o.modifiers): o.modifiers.remove(m)
    bpy.context.view_layer.objects.active = o; o.select_set(True); n0 = sum(len(p.vertices) - 2 for p in o.data.polygons); tri = []
    for lod, but in ((1, None), (2, 2800), (3, 950)):
        if but:
            if lod == 2: # l'intérieur de la bouche et les cils ne se voient pas de loin
                ga = {g.index for g in o.vertex_groups if 'Tongue' in g.name}; import bmesh; bm = bmesh.new(); bm.from_mesh(o.data); d = bm.verts.layers.deform.active; bmesh.ops.delete(bm, geom=[v for v in bm.verts if any(g in ga and w > .3 for g, w in v[d].items())], context='VERTS'); bm.to_mesh(o.data); bm.free()
            n = sum(len(p.vertices) - 2 for p in o.data.polygons); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = but / n; m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d')
            o.data.shade_smooth()
            if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
        V, N, uv, ml, W, F = lit(o, a, J); V, N, J2 = pose(V, N, W, J); cle = nom[1]
        if cle not in commun: commun[cle] = J2
        ec = np.abs(J2 - commun[cle]).max(); tri.append(ecrit('%s_%d' % (nom, lod), V, N, uv, ml, W, F, commun[cle] if ec < .012 else J2))
    print('GENS', av, nom, n0, tri, 'écart squelette %.1f mm' % (ec * 1000), 'taille %.2f' % V[:, 1].max(), 'bas %.3f' % V[:, 1].min(), flush=True)
