# Aperçu d'un véhicule dans Blender, à partir de ses fichiers .vmsh (aucun fichier du jeu n'est modifié).
# Sans fenêtre : "blender" -b --python tools/vehicles/apercu.py -- aurion sortie.png [_1]
# Dans Blender ouvert : exec du fichier puis charger('aurion') ; tout va dans une scène à part, « Aurion V12 » par exemple.
import bpy, sys, os, json, struct, math, numpy as np
from mathutils import Vector
ICI = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else os.environ.get('VASTE_VEH', '')
D = os.path.join(ICI, '..', '..', 'game', 'assets', 'models')
#      couleur, métal, rugosité, émission
MAT = {0: ((.45, .018, .010), .35, .28, 0), 1: ((.02, .02, .025), .3, .3, 0), 2: ((.010, .010, .012), 0, .12, 0), 3: ((.018, .018, .018), 0, .8, 0), 4: ((.62, .63, .65), 1, .12, 0), 5: ((.45, .45, .47), .92, .3, 0), 6: ((.012, .015, .017), 0, .03, 0), 7: ((.8, .8, .8), .2, .1, 2.5), 8: ((.5, .008, .008), 0, .15, 1.5), 9: ((.42, .13, .01), 0, .15, 0), 10: ((.045, .042, .04), 0, .55, 0), 11: ((.35, .05, .04), 0, .5, 0), 12: ((.27, .265, .26), .95, .3, 0), 13: ((.35, .05, .04), 0, .35, 0), 14: ((.013, .013, .013), 0, .86, 0), 15: ((.8, .8, .8), 0, .4, 0), 16: ((.012, .012, .013), 0, .5, 0), 18: ((.07, .065, .06), 0, .9, 0), 19: ((.9, .95, 1.), 0, .5, 4), 20: ((.022, .023, .025), .1, .3, 0), 21: ((.16, .13, .12), .85, .45, 0), 24: ((.022, .022, .024), 0, .58, 0), 26: ((.01, .01, .01), 0, .2, 0)}
def lire(n):
    b = open(os.path.join(D, n + '.vmsh'), 'rb').read(); ns = struct.unpack_from('<I', b, 4)[0]; o = 8; S = []
    for _ in range(ns):
        nm = b[o:o + 32].split(b'\0')[0].decode(); nv, ni, fl = struct.unpack_from('<III', b, o + 32); o += 44
        v = np.frombuffer(b, np.float32, nv * 3, o).reshape(-1, 3); o += nv * 12; nr = np.frombuffer(b, np.float32, nv * 3, o).reshape(-1, 3); o += nv * 12 + nv * 8 + (nv * 8 if fl & 1 else 0)
        c = np.frombuffer(b, np.uint8, nv * 4, o).reshape(-1, 4); o += nv * 4; f = np.frombuffer(b, np.uint32, ni, o).reshape(-1, 3); o += ni * 4; S.append((nm, v, nr, c, f))
    return S
def matiere(k, peinture=None):
    n = 'vaste_%d' % k; m = bpy.data.materials.get(n) or bpy.data.materials.new(n); m.use_nodes = True; p = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); c, me, ro, em = MAT.get(k, ((.3, .3, .3), 0, .5, 0))
    if k in (0,) and peinture: c = peinture
    p.inputs['Base Color'].default_value = (*c, 1); p.inputs['Metallic'].default_value = me; p.inputs['Roughness'].default_value = ro; m.diffuse_color = (*[min(1, x ** .45) for x in c], 1); m.metallic = me; m.roughness = ro
    if em: p.inputs['Emission Color'].default_value = (*c, 1); p.inputs['Emission Strength'].default_value = em
    if k in (0, 1, 2, 20): p.inputs['Coat Weight'].default_value = 1.; p.inputs['Coat Roughness'].default_value = .04
    if k == 99: p.inputs['Base Color'].default_value = (.01, .013, .015, 1); p.inputs['Alpha'].default_value = .78; p.inputs['Roughness'].default_value = .03; m.diffuse_color = (.03, .04, .05, .8)
    return m
def objet(nom, S, col, pos=(0, 0, 0), tourne=False, peinture=None):
    for nm, v, nr, c, f in S: # repère Godot (x droite, y haut, -z avant) -> Blender (x droite, y avant, z haut)
        s = -1. if tourne else 1.; w = np.stack([v[:, 0] * s + pos[0], -(v[:, 2] * s + pos[2]), v[:, 1] + pos[1]], 1); n = np.stack([nr[:, 0] * s, -nr[:, 2] * s, nr[:, 1]], 1)
        me = bpy.data.meshes.new(nom + '_' + nm); g = f[:, ::-1]; me.from_pydata(w.tolist(), [], g.tolist()); mk = c[g[:, 0], 3] // 8 if nm != 'verre' else np.full(len(g), 99); U = sorted(set(mk.tolist()))
        for k in U: me.materials.append(matiere(k, peinture))
        if len(me.polygons) == len(g): me.polygons.foreach_set('material_index', np.array([U.index(k) for k in mk], np.int32)); me.polygons.foreach_set('use_smooth', [True] * len(g)); me.normals_split_custom_set_from_vertices(n.tolist())
        me.update(); o = bpy.data.objects.new(nom + '_' + nm, me); col.objects.link(o)
def charger(vid, scene=None, suf='', dx=0., peinture=None):
    sc = scene or bpy.context.scene; col = bpy.data.collections.get(vid + suf)
    if col: [bpy.data.meshes.remove(o.data) for o in list(col.objects) if o.type == 'MESH']
    else: col = bpy.data.collections.new(vid + suf)
    if col.name not in [c.name for c in sc.collection.children]: sc.collection.children.link(col)
    V = json.load(open(os.path.join(D, 'vehicules.json'), encoding='utf8'))[vid]; objet(vid, lire('v_' + vid + suf), col, (dx, 0, 0), peinture=peinture)
    for p in V.get('pieces', []): objet('%s_%s' % (vid, p['n']), lire(p['m'] + suf), col, (p['p'][0] + dx, p['p'][1], p['p'][2]), peinture=peinture)
    for i, w in enumerate(V.get('roues', [])): objet('%s_roue%d' % (vid, i), lire(w['m']), col, (w['p'][0] + dx, w['p'][1], w['p'][2]), w['p'][0] < 0)
    return col
def studio(sc): # panneaux lumineux et sol gris : montre les arêtes
    w = bpy.data.worlds.new('studio'); sc.world = w; w.use_nodes = True; b = next(x for x in w.node_tree.nodes if x.type == 'BACKGROUND'); b.inputs[0].default_value = (.30, .33, .38, 1); b.inputs[1].default_value = .55
    for p, t, e, s in (((0, 0, 5.5), (0, 0, 0), 420, (1.6, 7)), ((5.5, 2.5, 3.2), (0, 0, .5), 260, (1.2, 6)), ((-5.5, 2., 3.2), (0, 0, .5), 260, (1.2, 6)), ((0, 7.5, 2.6), (0, 0, .5), 260, (6, 1.)), ((0, -7.5, 2.6), (0, 0, .5), 260, (6, 1.))):
        l = bpy.data.lights.new('panneau', 'AREA'); l.shape = 'RECTANGLE'; l.size, l.size_y = s; l.energy = e; o = bpy.data.objects.new('panneau', l); o.location = p; o.rotation_euler = (Vector(t) - Vector(p)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o)
    me = bpy.data.meshes.new('sol'); me.from_pydata([(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [], [(0, 1, 2, 3)]); m = bpy.data.materials.new('sol'); m.use_nodes = True; p = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); p.inputs['Base Color'].default_value = (.16, .165, .175, 1); p.inputs['Roughness'].default_value = .55; me.materials.append(m); o = bpy.data.objects.new('sol', me); sc.collection.objects.link(o)
VUES = {'avant34': (-38, 1.15, 7.2, 40), 'arriere34': (-142, 1.55, 7.2, 40), 'profil': (-90, .35, 8.2, 38), 'face': (0, .45, 7.0, 26), 'arriere': (180, .75, 7.0, 26), 'dessus': (-60, 5.2, 5.0, 42), 'phare': (-28, .95, 3.6, 30), 'prise': (-112, .9, 3.6, 34), 'proue': (-20, .3, 4.2, 34), 'poupe': (-160, .7, 4.2, 34), 'capot': (-70, 2.2, 3.0, 36), 'moteur': (-150, 1.6, 3.2, 40)}
CIBLE = {'phare': (-.45, 1.6, .5), 'prise': (-.8, -.6, .5), 'proue': (0, 1.9, .4), 'poupe': (0, -2., .55), 'capot': (0, 1.2, .7), 'moteur': (0, -1.1, .9)}
def camera(sc, v): az, h, r, fov = VUES[v]; a = math.radians(az); t = Vector(CIBLE.get(v, (0, 0, .52))); c = sc.camera or bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); (sc.collection.objects.link(c) if c.name not in sc.collection.all_objects else None); sc.camera = c; c.location = t + Vector((math.sin(a) * r, math.cos(a) * r, h - .0)); c.rotation_euler = (t - c.location).to_track_quat('-Z', 'Y').to_euler(); c.data.angle = math.radians(fov)
def rendre(vid, sortie, suf='', vues=('avant34', 'arriere34', 'profil', 'face', 'arriere', 'dessus'), w=800, h=450):
    sc = bpy.data.scenes.new('apercu'); bpy.context.window.scene = sc; studio(sc); charger(vid, sc, suf); sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = w, h; sc.view_settings.view_transform = 'AgX'; sc.eevee.taa_render_samples = 24
    try: sc.eevee.use_raytracing = True
    except AttributeError: pass
    L = []
    for v in vues: camera(sc, v); sc.render.filepath = '%s_%s.png' % (sortie, v); bpy.ops.render.render(write_still=True, scene=sc.name); L.append(sc.render.filepath)
    I = [];
    for f in L: i = bpy.data.images.load(f); a = np.empty(w * h * 4, np.float32); i.pixels.foreach_get(a); I.append(a.reshape(h, w, 4))
    n = 2; R = [np.concatenate(I[k:k + n], 1) for k in range(0, len(I) - len(I) % n, n)][::-1]; P = np.concatenate(R, 0); o = bpy.data.images.new('planche', P.shape[1], P.shape[0]); o.pixels.foreach_set(P.ravel()); o.filepath_raw = sortie + '.png'; o.file_format = 'PNG'; o.save(); [os.remove(f) for f in L]; print('PLANCHE', sortie + '.png')
if __name__ == '__main__' and bpy.app.background and '--' in sys.argv:
    a = sys.argv[sys.argv.index('--') + 1:]; rendre(a[0], a[1].replace('.png', ''), a[2] if len(a) > 2 and a[2] != '-' else '', **({'vues': a[3].split(',')} if len(a) > 3 else {}))
