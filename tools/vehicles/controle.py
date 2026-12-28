# Contrôle final d'un véhicule, à lancer avant chaque enregistrement : lit les fichiers du jeu, ne modifie rien.
# "blender" -b --python tools/vehicles/controle.py -- sortie id... : écrit les défauts mesurés (côtés différents, pièces détachées) et deux planches de gros plans sans reflets, sur fond gris.
import bpy, sys, os, math, json, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
ICI = os.path.dirname(os.path.abspath(__file__)); ns = {'__name__': 'apercu', '__file__': os.path.join(ICI, 'apercu.py')}; exec(open(ns['__file__'], encoding='utf8').read(), ns); lire, D = ns['lire'], ns['D']
NOMS = 'peinture peinture2 noir caoutchouc chrome métal verre phare feu clignotant cuir accent disque étrier pneu plaque grille bois tissu néon carbone chaud réacteur blanc plastique vitre écran'.split()
COUL = {0: (.50, .58, .68), 1: (.75, .70, .55), 2: (.10, .10, .13), 3: (.05, .05, .05), 4: (.88, .88, .92), 5: (.62, .62, .64), 6: (.12, .22, .26), 7: (1, .95, .55), 8: (.95, .10, .08), 9: (1, .5, .05), 11: (.8, .1, .5), 12: (.45, .45, .42), 13: (.75, .12, .12), 14: (.09, .09, .10), 15: (.95, .95, .95), 16: (.22, .20, .12), 19: (1, 1, .1), 20: (.26, .20, .34), 21: (.9, .3, .05), 22: (1, .35, .1), 24: (.20, .26, .22), 99: (.20, .32, .38)}
def souder(v): # un numéro par position, pour retrouver les morceaux d'un seul tenant
    _, i = np.unique(np.round(v / 2e-4).astype(np.int64), axis=0, return_inverse=True); return i.ravel()
def morceaux(f, n):
    p = np.arange(n)
    while True:
        m = p[f].min(1); q = p.copy()
        for k in range(3): np.minimum.at(q, f[:, k], m)
        q = q[q]
        if (q == p).all(): return p
        p = q
def mesures(vid, fiche):
    S = lire('v_' + vid) + [(a, b + np.float32(p['p']), c, d, e) for p in fiche.get('pieces', []) for a, b, c, d, e in lire(p['m'])]; L = []; V = np.concatenate([s[1] for s in S]); C = np.concatenate([s[3] for s in S]); F = []; o = 0
    for s in S: F.append(s[4] + o); o += len(s[1])
    F = np.concatenate(F); mt = C[:, 3] // 8; cab = fiche.get('cab', [0, 0, 0, 0]); vit = (V[:, 2] > cab[0] - .75) & (V[:, 2] < cab[2]) & (np.abs(V[:, 0]) < cab[1] + .02) # intérieur et essuie-glaces : pas symétriques, c'est normal
    kd = KDTree(len(V)); [kd.insert(p, i) for i, p in enumerate(V.tolist())]; kd.balance(); W = V[~vit]; ec = np.array([kd.find((-a, b, c))[2] for a, b, c in W.tolist()]) if len(W) else np.zeros(1); mw = mt[~vit]
    for k in np.unique(mw[ec > .004]): j = (mw == k) & (ec > .004); L.append('côtés différents : %s, %d points, jusqu\'à %.0f mm vers %s' % (NOMS[k], j.sum(), ec[j].max() * 1000, W[j][ec[j].argmax()].round(2)))
    i = souder(V); f = i[F]; p = morceaux(f, i.max() + 1); g = p[f[:, 0]]; U, g = np.unique(g, return_inverse=True); T = BVHTree.FromPolygons(V.tolist(), F.tolist()); par = np.arange(len(U))
    def rac(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    ov = T.overlap(T); mf = mt[F[:, 0]]; peau = np.bincount(g).argmax(); lame = {}; bo = lambda k: (lambda q: (q.min(0), q.max(0)))(V[np.unique(F[g == k])])
    for a, b in ov: # lame ou nervure qui traverse un feu ; un boîtier plus grand que son feu est normal
        if mf[a] in (7, 8, 19) and mf[b] in (20, 24) and g[b] != peau: lame[g[a], g[b]] = V[F[a]].mean(0)
    lame = [c for (a, b), c in lame.items() if not ((bo(b)[0][:2] < bo(a)[0][:2] + .004) & (bo(b)[1][:2] > bo(a)[1][:2] - .004)).all()]
    if lame: L.append('%d lame(s) dans un feu, vers %s' % (len(lame), lame[0].round(2)))
    for a, b in ov: # morceaux qui se touchent
        if g[a] != g[b]: par[rac(g[a])] = rac(g[b])
    r = np.array([rac(a) for a in range(len(U))]); corps = np.bincount(r[g]).argmax()
    for _ in range(3): # tolérance : 5 mm
        for k in np.unique(r):
            if k == corps: continue
            t = np.nonzero(r[g] == k)[0]; pts = V[np.unique(F[t])]; pts = pts[::max(1, len(pts) // 60)]
            if any(r[g[h[2]]] == corps for q in pts.tolist() for h in T.find_nearest_range(q, .015 if mt[F[t[0], 0]] == 15 else .005)) : r[r == k] = corps # la plaque est posée dans son cadre
    for k in np.unique(r):
        if k == corps: continue
        t = np.nonzero(r[g] == k)[0]; pts = V[np.unique(F[t])]; c = pts.mean(0); m = mt[F[t[0], 0]]; dedans = cab[0] - .3 < c[2] < cab[2] and abs(c[0]) < cab[1] + .05
        if m != 13 and (not dedans or c[1] > cab[3] + .25): L.append('pièce détachée : %s, %d triangles, vers %s, taille %s' % (NOMS[m] if m < len(NOMS) else m, len(t), c.round(2), np.ptp(pts, 0).round(2)))
    return L
def planches(vid, fiche, sortie):
    sc = bpy.data.scenes.new('controle_' + vid); bpy.context.window.scene = sc; ns['charger'](vid, sc)
    for k, c in COUL.items():
        m = bpy.data.materials.get('vaste_%d' % k)
        if m: m.diffuse_color = (*c, .45 if k == 99 else 1); m.metallic = 0; m.roughness = 1
    sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'MATERIAL'; sh.show_cavity = True; sh.cavity_type = 'BOTH'; sh.show_backface_culling = True; sh.show_specular_highlight = False; sh.background_type = 'VIEWPORT'; sh.background_color = (.42, .42, .42); sc.display.render_aa = '8'; sc.render.resolution_x, sc.render.resolution_y = 640, 440; sc.view_settings.view_transform = 'Standard'
    l, h, la = fiche['l'], fiche['h'], fiche['la'] / 2; w = fiche['roues']; ya = -min(q['p'][2] for q in w); yb = -max(q['p'][2] for q in w); xw = abs(w[0]['p'][0]); av = l / 2; hp = min(h * .45, .75)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; I = []
    def vue(t, dirv, r, fov=30):
        t = Vector(t); cam.location = t + Vector(dirv).normalized() * r; cam.data.angle = math.radians(fov); cam.data.clip_start = .02; cam.rotation_euler = (t - cam.location).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = '%s_%s_%d.png' % (sortie, vid, len(I)); bpy.ops.render.render(write_still=True, scene=sc.name); I.append(sc.render.filepath)
    for s in (-1, 1): # phare de face, phare de trois quarts, roue avant, flanc, roue arrière, feu, vitres
        vue((s * la * .68, av - .25, hp), (s * .25, 1, .15), 1.7); vue((s * la * .80, av - .40, hp), (s * 1, .75, .25), 1.7); vue((s * xw, ya, .36), (s * 1, .25, .10), 1.9); vue((s * la, yb + .75, hp), (s * 1, -.35, .15), 2.3); vue((s * xw, yb, .36), (s * 1, -.25, .10), 1.9); vue((s * la * .68, -av + .15, hp + .08), (s * .30, -1, .20), 1.7)
    vue((0, 0, h * .7), (-1, .25, .55), 4.2, 34); vue((0, -.2, h * .7), (1, -.45, .60), 4.2, 34); vue((0, 0, .2), (.05, .15, -1), 5.4, 48); vue((0, -av + .4, h * .75), (-.45, -1, .45), 3.2, 32); vue((0, av, hp * .8), (0, 1, .05), 3.6, 32); vue((0, -av, hp * .9), (0, -1, .05), 3.6, 32)
    A = []
    for q in I: i = bpy.data.images.load(q); a = np.empty(640 * 440 * 4, np.float32); i.pixels.foreach_get(a); A.append(a.reshape(440, 640, 4)); bpy.data.images.remove(i); os.remove(q)
    for k in (0, 1):
        B = A[k * 9:k * 9 + 9]; P = np.concatenate([np.concatenate(B[j:j + 3], 1) for j in (0, 3, 6)][::-1], 0); o = bpy.data.images.new('p', P.shape[1], P.shape[0]); o.pixels.foreach_set(P.ravel()); o.filepath_raw = '%s_%s_%d.png' % (sortie, vid, 'ab'.index('ab'[k]) + 1); o.file_format = 'PNG'; o.save()
if __name__ == '__main__' and '--' in sys.argv:
    a = sys.argv[sys.argv.index('--') + 1:]; J = json.load(open(os.path.join(D, 'vehicules.json'), encoding='utf8'))
    for vid in a[1:]: L = mesures(vid, J[vid]); print('CONTROLE', vid, ':', 'rien à signaler' if not L else ''); [print('   -', x) for x in L]; planches(vid, J[vid], a[0]) if a[0] != '-' and J[vid]['roues'] else None
