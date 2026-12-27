# Fabrique des matières de sol PBR répétables : vraie géométrie 3D scannée du dessus par Cycles.
# blender --background --python ground.py -- <matiere> [taille_px]
# Sorties (build/textures) : <m>_a.png = albédo + hauteur, <m>_n.png = normale xy, rugosité, occlusion
import bpy, sys, os, math, numpy as np
import OpenImageIO as oiio
argv = sys.argv[sys.argv.index('--') + 1:]
NAME, PX = argv[0], int(argv[1]) if len(argv) > 1 else 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'build', 'textures'); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(abs(hash(NAME)) % 1000 if False else sum(map(ord, NAME)))

# ---------- bruit répétable (numpy)
def pnoise(n, freq, seed, sx=1, sy=1):
    r = np.random.default_rng(seed); fx, fy = max(1, int(freq * sx)), max(1, int(freq * sy)); a = r.random((fy, fx)) * 2 * np.pi; gx, gy = np.cos(a), np.sin(a)
    u = np.arange(n) / n; X, Y = np.meshgrid(u * fx, u * fy); ix, iy = X.astype(int), Y.astype(int); dx, dy = X - ix, Y - iy; f = lambda t: t * t * t * (t * (t * 6 - 15) + 10); w, v = f(dx), f(dy)
    def g(i, j, ddx, ddy): return gx[j % fy, i % fx] * ddx + gy[j % fy, i % fx] * ddy
    a0 = g(ix, iy, dx, dy); b0 = g(ix + 1, iy, dx - 1, dy); c0 = g(ix, iy + 1, dx, dy - 1); d0 = g(ix + 1, iy + 1, dx - 1, dy - 1)
    return ((a0 + (b0 - a0) * w) * (1 - v) + (c0 + (d0 - c0) * w) * v) * 1.5
def fbm(n, freq, octv, seed, gain=0.5, **k): return sum(gain ** o * pnoise(n, freq * 2 ** o, seed + o, **k) for o in range(octv)) / sum(gain ** o for o in range(octv))
def sample(A, u, v): n = A.shape[0]; return A[(np.mod(v, 1) * n).astype(int) % n, (np.mod(u, 1) * n).astype(int) % n]
sst = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * t
def srgb(c): c = np.asarray(c, float) / 255; return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

# ---------- scène
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
S = {'grass': 2.4, 'golden': 2.4, 'jungle': 2.4, 'beach': 2.6, 'desert': 3.2, 'snow': 3.6, 'gravel': 1.9, 'ash': 2.2, 'meadow': 2.4, 'asphalt': 1.6, 'cobble': 2.0, 'granite': 7.0, 'sandstone': 7.0, 'limestone': 7.0, 'basalt': 6.0, 'bark_oak': 1.0, 'bark_pine': 1.2, 'bark_birch': 1.0, 'bark_palm': 1.0}.get(NAME, 2.4)
def mesh(name, V, F, C, rough=0.9, smooth=True, L=None):
    me = bpy.data.meshes.new(name); nv, nf, k = len(V), len(F), F.shape[1]; me.vertices.add(nv); me.vertices.foreach_set('co', V.astype(np.float32).ravel()); me.loops.add(nf * k); me.loops.foreach_set('vertex_index', F.astype(np.int32).ravel()); me.polygons.add(nf); me.polygons.foreach_set('loop_start', np.arange(0, nf * k, k, dtype=np.int32)); me.polygons.foreach_set('use_smooth', np.full(nf, smooth)); me.update(calc_edges=True)
    ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', np.concatenate([C, np.full((nv, 1), 1.0)], 1).astype(np.float32).ravel()); 
    la = me.attributes.new('Loc', 'FLOAT_VECTOR', 'POINT'); la.data.foreach_set('vector', (np.zeros((nv, 3)) if L is None else L).astype(np.float32).ravel()); me.materials.append(MAT); ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); return ob
MAT = bpy.data.materials.new('m'); MAT.use_nodes = True; nt = MAT.node_tree; bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); at = nt.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'Col'; nt.links.new(at.outputs['Color'], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = 1.0
ROCK = NAME in ('granite', 'sandstone', 'limestone', 'basalt')
if ROCK: # grain, taches et micro-relief
    N_, L_ = nt.nodes.new, nt.links.new; la = N_('ShaderNodeAttribute'); la.attribute_name = 'Loc'
    def nz(sc_, det, ro=.6): t = N_('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = sc_; t.inputs['Detail'].default_value = det; t.inputs['Roughness'].default_value = ro; L_(la.outputs['Vector'], t.inputs['Vector']); return next(o for o in t.outputs if o.name in ('Factor', 'Fac'))
    def ramp(o, a, b, lo, hi): m = N_('ShaderNodeMapRange'); L_(o, m.inputs['Value']); m.inputs['From Min'].default_value = a; m.inputs['From Max'].default_value = b; m.inputs['To Min'].default_value = lo; m.inputs['To Max'].default_value = hi; return m.outputs['Result']
    def mul(a, b): m = N_('ShaderNodeMath'); m.operation = 'MULTIPLY'; L_(a, m.inputs[0]); L_(b, m.inputs[1]); return m.outputs[0]
    v = mul(mul(ramp(nz(2.2, 8), .3, .7, .72, 1.24), ramp(nz(38, 6, .75), .3, .7, .82, 1.16)), ramp(nz(140, 2), .3, .7, .86, 1.12)); vm = N_('ShaderNodeVectorMath'); vm.operation = 'SCALE'; L_(at.outputs['Color'], vm.inputs[0]); L_(v, vm.inputs['Scale']); L_(vm.outputs[0], bs.inputs['Base Color'])
    ge = N_('ShaderNodeNewGeometry'); sx = N_('ShaderNodeSeparateXYZ'); L_(ge.outputs['Position'], sx.inputs[0])
    def mth(op, a, b=None):
        m = N_('ShaderNodeMath'); m.operation = op; L_(a, m.inputs[0])
        if b is not None:
            if isinstance(b, float): m.inputs[1].default_value = b
            else: L_(b, m.inputs[1])
        return m.outputs[0]
    ax_, ay_ = mth('MULTIPLY', sx.outputs[0], 2 * math.pi / S), mth('MULTIPLY', sx.outputs[1], 2 * math.pi / S); cb = N_('ShaderNodeCombineXYZ'); L_(mth('SINE', ax_), cb.inputs[0]); L_(mth('COSINE', ax_), cb.inputs[1]); L_(mth('SINE', ay_), cb.inputs[2]); w4 = mth('COSINE', ay_)
    def tor(sc_, det, ro=.6): t = N_('ShaderNodeTexNoise'); t.noise_dimensions = '4D'; t.inputs['Scale'].default_value = sc_; t.inputs['Detail'].default_value = det; t.inputs['Roughness'].default_value = ro; L_(cb.outputs[0], t.inputs['Vector']); L_(w4, t.inputs['W']); return next(o for o in t.outputs if o.name in ('Factor', 'Fac'))
    vm2 = N_('ShaderNodeVectorMath'); vm2.operation = 'SCALE'; L_(vm.outputs[0], vm2.inputs[0]); L_(mul(ramp(tor(1.1, 9), .32, .68, .66, 1.32), ramp(tor(6.0, 8, .7), .3, .7, .84, 1.16)), vm2.inputs['Scale']); mx = N_('ShaderNodeMix'); mx.data_type = 'RGBA'; ca = [i for i in mx.inputs if i.type == 'RGBA']; L_(ramp(tor(1.7, 10, .65), .50, .66, 0.0, .55), mx.inputs[0]); L_(vm2.outputs[0], ca[0]); tint = dict(granite=(.19, .145, .10), sandstone=(.36, .15, .075), limestone=(.24, .20, .13), basalt=(.10, .055, .035))[NAME]; ca[1].default_value = (*tint, 1); L_(next(o for o in mx.outputs if o.type == 'RGBA'), bs.inputs['Base Color'])
    bp = N_('ShaderNodeBump'); bp.inputs['Strength'].default_value = .85; bp.inputs['Distance'].default_value = .035; ad = N_('ShaderNodeMath'); ad.operation = 'ADD'; L_(nz(7, 12, .68), ad.inputs[0]); L_(mul(nz(55, 5, .7), ramp(nz(3, 2), .4, .6, .1, .5)), ad.inputs[1]); L_(ad.outputs[0], bp.inputs['Height']); L_(bp.outputs['Normal'], bs.inputs['Normal'])
def n3(P, f, seed): # bruit de valeur 3D
    r = np.random.default_rng(seed).random(4096) * 2 - 1; q = P * f + 100; i = np.floor(q).astype(int); d = q - i; w = d * d * (3 - 2 * d); h = lambda a, b, c: r[((i[:, 0] + a) * 73 + (i[:, 1] + b) * 179 + (i[:, 2] + c) * 283) % 4096]; l = lambda a, b, t: a + (b - a) * t
    return l(l(l(h(0, 0, 0), h(1, 0, 0), w[:, 0]), l(h(0, 1, 0), h(1, 1, 0), w[:, 0]), w[:, 1]), l(l(h(0, 0, 1), h(1, 0, 1), w[:, 0]), l(h(0, 1, 1), h(1, 1, 1), w[:, 0]), w[:, 1]), w[:, 2])
def boulder(seed, sub=4, cuts=26, ang=.42, dim=(1, 1, 1), nz_=.09, round_=0.0): # bloc fracture : plans de cassure + bruit fractal
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1); o = bpy.context.object; V = np.array([v.co[:] for v in o.data.vertices]); F = np.array([p.vertices[:] for p in o.data.polygons]); bpy.data.objects.remove(o); r = np.random.default_rng(seed)
    for _ in range(cuts): d = r.normal(size=3); d /= np.linalg.norm(d); lim = r.uniform(1 - ang, .97); t = V @ d; V = V - np.outer(np.maximum(0, t - lim) * (1 - round_), d)
    nrm = V / np.linalg.norm(V, axis=1, keepdims=True); V = V + nrm * (nz_ * (n3(V, 2.3, seed) + .5 * n3(V, 5.1, seed + 1) + .28 * n3(V, 11, seed + 2) + .16 * n3(V, 23, seed + 3)))[:, None]; return V * np.array(dim), F
def ground(H, C, n=None): # plan déplacé : H (n,n) en mètres, C (n,n,3) linéaire
    n = H.shape[0]; m = 6 * n // 100; idx = np.arange(-m, n + m + 1); X, Y = np.meshgrid(idx / n * S, idx / n * S); W = np.ix_(idx % n, idx % n); V = np.stack([X, Y, H[W]], -1).reshape(-1, 3); k = len(idx); q = (np.arange(k - 1)[:, None] * k + np.arange(k - 1)[None]).ravel(); F = np.stack([q, q + 1, q + k + 1, q + k], 1); return mesh('sol', V, F, C[W].reshape(-1, 3))
def scatter(name, TV, TF, n, size, col, zfun, tilt=0.3, embed=0.0, smooth=True, TC=None, yaw=None, pos=None, stretch=0.0):
    p = rng.random((n, 2)) if pos is None else pos; n = len(p); p = p * S; s = size(n); a = rng.random(n) * 2 * np.pi if yaw is None else yaw(n); tx, ty = rng.normal(0, tilt, n), rng.normal(0, tilt, n); z = zfun(p[:, 0] / S, p[:, 1] / S) - embed * s; C = col(n)
    dup = [(0, 0)] + [(i * S, j * S) for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j]; Vs, Fs, Cs, Ls, base = [], [], [], [], 0; off = rng.random((n, 3)) * 50; mg = float(np.max(s)) * 1.3 * np.abs(TV).max() + .02
    for ox, oy in dup:
        k = np.where((p[:, 0] + ox > -mg) & (p[:, 0] + ox < S + mg) & (p[:, 1] + oy > -mg) & (p[:, 1] + oy < S + mg))[0]
        if not len(k): continue
        ca, sa = np.cos(a[k])[:, None], np.sin(a[k])[:, None]; st = 1 + stretch * (sample_r[k] if len(sample_r) >= n else 0)[:, None] if stretch else 1.0; x, y, zz = TV[None, :, 0] * s[k, None] * st, TV[None, :, 1] * s[k, None], TV[None, :, 2] * s[k, None]
        y2, z2 = y * np.cos(tx[k])[:, None] - zz * np.sin(tx[k])[:, None], y * np.sin(tx[k])[:, None] + zz * np.cos(tx[k])[:, None]; x3, z3 = x * np.cos(ty[k])[:, None] + z2 * np.sin(ty[k])[:, None], -x * np.sin(ty[k])[:, None] + z2 * np.cos(ty[k])[:, None]
        V = np.stack([x3 * ca - y2 * sa + p[k, 0, None] + ox, x3 * sa + y2 * ca + p[k, 1, None] + oy, z3 + z[k, None]], -1); Vs.append(V.reshape(-1, 3)); m = TV.shape[0]; Fs.append((TF[None] + (np.arange(len(k)) * m)[:, None, None] + base).reshape(-1, TF.shape[1])); base += len(k) * m
        c = np.repeat(C[k, None], m, 1); c = c if TC is None else c * TC[None]; Cs.append(c.reshape(-1, 3)); Ls.append((TV[None] * s[k, None, None] + off[k, None]).reshape(-1, 3))
    return mesh(name, np.concatenate(Vs), np.concatenate(Fs), np.concatenate(Cs), smooth=smooth, L=np.concatenate(Ls))
sample_r = np.random.default_rng(3).random(400000)
def rock(sub=2, seed=0, flat=0.6, ang=0.35): # galet / éclat : icosphère rabotée par des plans
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1); o = bpy.context.object; V = np.array([v.co[:] for v in o.data.vertices]); F = np.array([p.vertices[:] for p in o.data.polygons]); bpy.data.objects.remove(o); r = np.random.default_rng(seed)
    for _ in range(int(9 + 10 * ang)):
        d = r.normal(size=3); d /= np.linalg.norm(d); lim = r.uniform(1 - ang, 0.98); t = V @ d; V = V - np.outer(np.maximum(0, t - lim), d)
    V = V * np.array([r.uniform(.8, 1.15), r.uniform(.65, 1), flat]); return V, F
def blade(seg=4, w=0.035, bend=0.6):
    t = np.linspace(0, 1, seg + 1); ww = w * (1 - t ** 1.6) + 0.002; x = np.sin(t * bend) / max(bend, .01); z = (1 - np.cos(t * bend)) / max(bend, .01); x, z = np.sin(t * bend * 1.3) * .8, t * np.cos(t * bend) * .9; V = np.concatenate([np.stack([x, -ww, z], 1), np.stack([x, ww, z], 1)]); k = seg + 1; F = np.array([[i, i + 1, i + 1 + k, i + k] for i in range(seg)]); g = mix(0.45, 1.12, np.concatenate([t, t]))[:, None]; return V, F, np.repeat(g, 3, 1)
def leaf(lobes=0, curl=0.25):
    n = 28; a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    if lobes: r = 0.42 + 0.36 * np.abs(np.cos(a * lobes / 2)) ** 0.55 + 0.05 * np.cos(a * 15); r = r * (1 - .35 * sst(2.6, np.pi, np.abs(np.mod(a + np.pi, 2 * np.pi) - np.pi)))
    else: r = 0.5 / np.sqrt((np.cos(a)) ** 2 + (np.sin(a) * 1.95) ** 2) * (1 + .04 * np.cos(a * 11))
    P = np.stack([np.cos(a) * r, np.sin(a) * r], 1); rings = [np.zeros((1, 2)), P * .5, P]; V = np.concatenate(rings); z = curl * (V[:, 1] ** 2 * 1.6 + V[:, 0] ** 2 * .5) + .03 * np.sin(V[:, 0] * 14); V = np.concatenate([V, z[:, None]], 1); F = [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)]
    for i in range(n): j = (i + 1) % n; F += [[1 + i, 1 + n + i, 1 + n + j], [1 + i, 1 + n + j, 1 + j]]
    vein = np.concatenate([[1.25], np.full(n, 1.05), np.full(n, .82)])[:, None]; return V, np.array(F), np.repeat(vein, 3, 1)
def pal(cols, var=0.12):
    cols = np.array([srgb(c) for c in cols]); return lambda n: np.clip(cols[rng.integers(0, len(cols), n)] * (1 + rng.normal(0, var, (n, 1))) * (1 + rng.normal(0, var * (.12 if ROCK else .3), (n, 3))), .002, 1)
logn = lambda lo, hi: (lambda n: np.exp(rng.uniform(np.log(lo), np.log(hi), n)))
G = 700
soilH = fbm(G, 4, 6, 1) * .02 + fbm(G, 40, 3, 9) * .004; grain = fbm(G, 90, 2, 21); blot = fbm(G, 5, 5, 33)
def soil(c1, c2, H=soilH, g=.35): t = np.clip(.5 + blot * .9 + grain * g, 0, 1)[..., None]; return mix(srgb(c1), srgb(c2), t) * (1 + .3 * grain[..., None])
z0 = lambda H: (lambda u, v: sample(H, u, v))
rough = 0.92; rv = 0.05
if NAME in ('grass', 'meadow', 'golden'):
    ground(soilH, soil((58, 46, 32), (88, 72, 50)))
    if NAME == 'golden': P1, P2 = [(158, 128, 62), (176, 142, 70), (140, 118, 60), (122, 112, 58)], [(128, 108, 54), (164, 138, 74)]
    else: P1, P2 = [(74, 96, 40), (88, 108, 46), (64, 86, 36), (104, 116, 56)], [(112, 116, 62), (138, 128, 78), (80, 100, 42)]
    for i, (n, lo, hi, P, bd) in enumerate([(26000, .05, .10, P1, .5), (30000, .07, .14, P1, .8), (9000, .06, .15, P2, 1.0)]): V, F, C = blade(4, .032, bd); scatter('b%d' % i, V, F, n, logn(lo, hi), pal(P, .16), z0(soilH), tilt=.42, TC=C)
    if NAME == 'meadow': V, F, C = leaf(0, .1); scatter('trefle', V, F, 5200, logn(.018, .034), pal([(70, 104, 48), (86, 118, 58)]), lambda u, v: sample(soilH, u, v) + .05 + rng.random(len(u)) * .03, tilt=.3, TC=C)
    if NAME == 'golden':
        for l, n in ((5, 900), (0, 700)): V, F, C = leaf(l, .35); scatter('f%d' % l, V, F, n, logn(.06, .12), pal([(186, 120, 40), (196, 148, 54), (160, 84, 34), (132, 92, 48), (206, 164, 78)], .15), lambda u, v: sample(soilH, u, v) + .045 + rng.random(len(u)) * .05, tilt=.28, TC=C)
    rough = .82
elif NAME == 'jungle':
    ground(soilH * 1.6, soil((38, 30, 22), (62, 48, 33)))
    V, F = rock(2, 5, .55, .3); scatter('cail', V, F, 260, logn(.012, .05), pal([(84, 80, 70), (66, 64, 56)]), z0(soilH * 1.6), embed=.35)
    t = np.linspace(0, 2 * np.pi, 7)[:-1]; TV = np.concatenate([np.stack([np.full(6, x), np.cos(t) * .018, np.sin(t) * .018], 1) for x in (-.5, 0, .5)]); TV[6:12, 1] += .05; TF = np.array([[a + i, a + (i + 1) % 6, a + 6 + (i + 1) % 6, a + 6 + i] for a in (0, 6) for i in range(6)]); scatter('brind', TV, TF, 420, logn(.12, .5), pal([(74, 58, 42), (92, 76, 56), (54, 42, 32)]), lambda u, v: sample(soilH, u, v) * 1.6 + .03, tilt=.08)
    for l, n, P in ((0, 2600, [(92, 70, 42), (112, 84, 48), (70, 52, 34), (124, 100, 60)]), (0, 1100, [(66, 92, 44), (52, 78, 38), (98, 112, 54)]), (5, 420, [(104, 72, 42), (84, 60, 38)])): V, F, C = leaf(l, .4); scatter('f', V, F, n, logn(.05, .15), pal(P, .2), lambda u, v: sample(soilH, u, v) * 1.6 + .015 + rng.random(len(u)) * .045, tilt=.25, TC=C)
    V, F, C = blade(3, .05, .7); scatter('mousse', V, F, 26000, logn(.012, .03), pal([(74, 98, 38), (92, 112, 46), (58, 82, 34)], .2), lambda u, v: sample(soilH, u, v) * 1.6, tilt=.5, TC=C, pos=(lambda q: q[sample(blot, q[:, 0], q[:, 1]) > .06])(rng.random((90000, 2)))); rough = .85
elif NAME in ('gravel', 'ash'):
    A = NAME == 'ash'; H = soilH * .8; ground(H, soil((30, 28, 28), (52, 48, 47)) if A else soil((112, 94, 72), (146, 126, 100)))
    P = [(44, 42, 43), (60, 57, 57), (34, 32, 34), (74, 66, 62)] if A else [(138, 126, 110), (118, 108, 96), (156, 144, 126), (104, 92, 78), (148, 122, 96)]
    for i, (n, lo, hi) in enumerate([(26000, .004, .010), (6500, .009, .02), (900, .018, .042), (110, .035, .07)]): V, F = rock(1 if i == 0 else 2, 11 + i, .62, .5 if A else .28); scatter('c%d' % i, V, F, n, logn(lo, hi), pal(P, .14), z0(H), embed=.25, smooth=not A)
    rough = .93
elif NAME == 'beach':
    x = np.arange(G) / G; X, Y = np.meshgrid(x, x); H = .010 * fbm(G, 3, 4, 5) + .0045 * np.sin(2 * np.pi * (Y * 17 + 1.1 * fbm(G, 3, 3, 8))) * sst(-.2, .3, fbm(G, 3, 2, 9)) + .0012 * grain; t = np.clip(.55 + blot * .55 + .3 * grain, 0, 1)[..., None]; ground(H, mix(srgb((196, 172, 134)), srgb((226, 206, 170)), t) * (1 + .22 * fbm(G, 170, 1, 4)[..., None]))
    V, F = rock(2, 3, .5, .2); scatter('p', V, F, 420, logn(.003, .011), pal([(214, 204, 188), (160, 146, 128), (232, 226, 214), (128, 118, 106)]), z0(H), embed=.3); V, F, C = leaf(0, -.9); scatter('coq', V, F, 70, logn(.012, .03), pal([(238, 226, 208), (222, 190, 168), (206, 172, 150)]), lambda u, v: sample(H, u, v) + .004, tilt=.5); rough = .9
elif NAME == 'desert':
    x = np.arange(G) / G; X, Y = np.meshgrid(x, x); w = fbm(G, 3, 4, 8); ph = (Y * 21 + X * 3 + 2.1 * w) % 1; r = np.where(ph < .68, sst(0, .68, ph), 1 - sst(.68, 1, ph)); H = .017 * r * (.55 + .7 * sst(-.35, .35, fbm(G, 4, 3, 15))) + .012 * fbm(G, 3, 3, 5) + .001 * grain; t = np.clip(.42 + blot * .4 + .35 * (r - .5) + .25 * grain, 0, 1)[..., None]; ground(H, mix(srgb((176, 112, 66)), srgb((214, 156, 100)), t) * (1 + .2 * fbm(G, 170, 1, 4)[..., None])); rough = .88
elif NAME == 'snow':
    H = .035 * fbm(G, 3, 5, 5, gain=.45) + .010 * np.maximum(0, fbm(G, 9, 3, 8, sx=.5)) + .0016 * grain; t = np.clip(.6 + blot * .4, 0, 1)[..., None]; ground(H, mix(srgb((222, 229, 238)), srgb((246, 249, 253)), t)); rough = .62
elif NAME == 'asphalt':
    H = .0016 * fbm(G, 8, 4, 5); ground(H, soil((38, 38, 40), (54, 53, 54), g=.2)); V, F = rock(1, 8, .5, .4)
    for i, (n, lo, hi) in enumerate([(60000, .0022, .0045), (24000, .004, .0072)]): scatter('g%d' % i, V, F, n, logn(lo, hi), pal([(78, 77, 77), (94, 92, 90), (64, 63, 65), (112, 108, 103), (56, 55, 57)], .16), z0(H), embed=.38)
    rough = .86
elif NAME.startswith('bark'):
    x = np.arange(G) / G; X, Y = np.meshgrid(x, x); a_ = lambda f, s, sy: pnoise(G, f, s, 1, sy)
    if NAME == 'bark_oak': f1 = np.abs(a_(11, 1, .22) + .45 * a_(23, 2, .25)); f2 = np.abs(a_(26, 3, .3) + .4 * a_(51, 4, .4)); rd = sst(.02, .42, f1) * .75 + sst(.0, .35, f2) * .25; H = .050 * rd + .006 * fbm(G, 30, 4, 5); ground(H, mix(srgb((46, 38, 31)), srgb((138, 126, 110)), (rd * (.75 + .5 * fbm(G, 9, 4, 8)))[..., None]))
    elif NAME == 'bark_pine':
        cx, cy = 7, 4; r_ = np.random.default_rng(3); jx, jy = r_.random((cy, cx)) * .8 + .1, r_.random((cy, cx)) * .8 + .1; xx, yy = np.mod(X + .035 * fbm(G, 6, 4, 11), 1) * cx, np.mod(Y + .03 * fbm(G, 5, 4, 12), 1) * cy; f1 = np.full(X.shape, 9.); f2 = f1.copy(); pid = np.zeros(X.shape)
        for j in range(-1, 2):
            for i in range(-1, 2): ix, iy = np.floor(xx).astype(int) + i, np.floor(yy).astype(int) + j; d = np.hypot(xx - ix - jx[iy % cy, ix % cx], (yy - iy - jy[iy % cy, ix % cx])); n_ = d < f1; f2 = np.where(n_, f1, np.minimum(f2, d)); pid = np.where(n_, jx[iy % cy, ix % cx], pid); f1 = np.where(n_, d, f1)
        rd = sst(.02, .30, f2 - f1 + .06 * fbm(G, 24, 3, 6)); fl = .5 + .5 * np.sin(fbm(G, 9, 4, 21) * 26); H = .040 * rd + .008 * fl * rd + .008 * fbm(G, 30, 4, 5); t = np.clip(.35 + .5 * (pid - .5) + .8 * fbm(G, 16, 4, 9), 0, 1)[..., None]; ground(H, mix(srgb((48, 36, 30)), mix(srgb((118, 88, 70)), srgb((156, 124, 100)), t), rd[..., None]))
    elif NAME == 'bark_birch': m = sst(.26, .42, pnoise(G, 40, 1, .28, 1.7) * .8 + pnoise(G, 14, 2, .5, 2.0) * .55); k = sst(.44, .62, fbm(G, 4, 4, 5) + .35 * a_(30, 3, 1)); H = .004 * fbm(G, 20, 4, 4) - .004 * m + .012 * k; ground(H, mix(mix(srgb((186, 180, 168)), srgb((216, 211, 200)), np.clip(.5 + fbm(G, 6, 3, 6), 0, 1)[..., None]), srgb((74, 64, 56)), np.clip(m * .8 + k, 0, 1)[..., None]))
    else: y = Y * 11 + .35 * fbm(G, 4, 3, 1); s_ = np.mod(y, 1); H = .020 * s_ ** 2.2 + .006 * a_(34, 2, .3); ground(H, mix(srgb((96, 84, 70)), srgb((164, 150, 130)), np.clip(s_ * .9 + .35 * a_(26, 5, .25), 0, 1)[..., None]))
    rough = .92
elif NAME == 'concrete':
    x = np.arange(G) / G; X, Y = np.meshgrid(x, x); jx, jy = np.minimum(np.mod(X * 2, 1), 1 - np.mod(X * 2, 1)), np.minimum(np.mod(Y * 2, 1), 1 - np.mod(Y * 2, 1)); j = np.minimum(jx, jy); H = -.012 * np.exp(-(j / .006) ** 2) + .0012 * fbm(G, 12, 5, 5) - .003 * sst(.3, .5, fbm(G, 60, 2, 8)); t = np.clip(.5 + .7 * fbm(G, 3, 6, 33) + .18 * grain, 0, 1)[..., None]; pid = np.random.default_rng(4).random((2, 2))[(Y * 2).astype(int) % 2, (X * 2).astype(int) % 2][..., None]
    ground(H, mix(srgb((118, 114, 108)), srgb((158, 153, 145)), t) * (.93 + .12 * pid) * (1 - .45 * np.exp(-(j / .008) ** 2))[..., None]); rough = .84
elif NAME == 'cobble':
    ground(soilH * .4 - .012, soil((84, 76, 64), (108, 98, 84))); bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; md = o.modifiers.new('b', 'BEVEL'); md.width = .13; md.segments = 4; dg = bpy.context.evaluated_depsgraph_get(); me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); V = np.array([v.co[:] for v in me.vertices]); F = np.array([t.vertices[:] for t in me.loop_triangles]); V[:, 2] *= .6; bpy.data.objects.remove(o); q = []
    nx, ny = 16, 16
    for j in range(ny):
        for i in range(nx): q.append(((i + .5 * (j % 2) + .5 + rng.normal(0, .03)) / nx, (j + .5 + rng.normal(0, .03)) / ny))
    scatter('pav', V, F, 0, lambda n: rng.uniform(.112, .121, n), pal([(136, 128, 118), (118, 112, 104), (152, 142, 128), (102, 98, 94)], .1), lambda u, v: sample(soilH, u, v) * .4 - .022 + rng.normal(0, .003, len(u)), tilt=.03, pos=np.array(q) % 1, yaw=lambda n: rng.normal(0, .05, n)); rough = .78

elif NAME == 'granite': # paroi massive : grandes dalles imbriquées de même teinte, fissures, écailles
    H = .35 * fbm(G, 3, 5, 3) - .25; ground(H, soil((104, 101, 97), (122, 118, 112), H)); Pg = [(124, 121, 116), (120, 117, 112), (127, 123, 117)]
    for q in range(6): V, F = boulder(40 + q, 5, 34, .5, (1, 1.25, .42), .05); scatter('g%d' % q, V, F, 15, logn(1.05, 2.3), pal(Pg, .02), lambda u, v: rng.uniform(-.55, -.22, len(u)), tilt=.13, yaw=lambda n: rng.normal(.25, .35, n), smooth=True)
    for q in range(5): V, F = boulder(60 + q, 4, 30, .5, (1, 1.2, .5), .05); scatter('h%d' % q, V, F, 34, logn(.35, .95), pal(Pg, .025), lambda u, v: rng.uniform(-.34, -.02, len(u)), tilt=.2, yaw=lambda n: rng.normal(.25, .5, n))
    V, F = boulder(70, 3, 26, .5, (1, .8, .5), .06); scatter('p', V, F, 130, logn(.05, .2), pal(Pg, .04), lambda u, v: rng.uniform(-.24, .02, len(u)), tilt=.5); rough = .87
elif NAME == 'sandstone':
    ys = np.sort(rng.random(30)); hz = rng.uniform(-.25, .25, 30); cl = pal([(168, 108, 78), (180, 124, 92), (154, 94, 68), (192, 146, 112), (174, 116, 84), (200, 164, 132)], .04)(30); ground(np.zeros((G, G)) - .5, soil((130, 82, 58), (150, 98, 70)))
    for q in range(6):
        V, F = boulder(110 + q, 4, 24, .4, (1.9, .34, .55), .055, .25); m = 150; k = rng.integers(0, 30, m); pos = np.stack([rng.random(m), np.mod(ys[k] + rng.normal(0, .006, m), 1)], 1); scatter('s%d' % q, V, F, m, logn(.35, .95), lambda n, k=k: np.clip(cl[k] * (1 + rng.normal(0, .05, (n, 1))), 0, 1), lambda u, v, k=k: hz[k] - .28 + rng.normal(0, .05, len(u)), tilt=.05, yaw=lambda n: rng.normal(0, .035, n), pos=pos)
    V, F = boulder(130, 3, 22, .45, (1.3, .5, .6), .06); scatter('e', V, F, 60, logn(.07, .24), pal([(172, 110, 78), (190, 134, 98), (156, 96, 66)], .08), lambda u, v: rng.uniform(-.2, .16, len(u)), tilt=.2, yaw=lambda n: rng.normal(0, .25, n)); rough = .92
elif NAME == 'limestone': # calcaire érodé : masses arrondies, cannelures verticales, mousse
    X_, Y_ = np.meshgrid(np.arange(G) / G, np.arange(G) / G); H = .30 * fbm(G, 3, 6, 3) + .10 * np.abs(np.sin(2 * np.pi * (X_ * 11 + .5 * fbm(G, 3, 4, 8)))) - .2; ground(H, soil((150, 145, 132), (168, 162, 148), H)); Pl = [(166, 160, 146), (160, 154, 140), (171, 165, 151)]
    for q in range(6): V, F = boulder(210 + q, 5, 14, .32, (.7, 1.5, .42), .13, .5); scatter('l%d' % q, V, F, 17, logn(.8, 1.9), pal(Pl, .02), lambda u, v: rng.uniform(-.5, -.2, len(u)), tilt=.12, yaw=lambda n: rng.normal(0, .16, n), smooth=True)
    for q in range(3): V, F = boulder(240 + q, 4, 18, .4, (.75, 1.3, .5), .12, .35); scatter('m%d' % q, V, F, 50, logn(.2, .6), pal(Pl, .03), lambda u, v: rng.uniform(-.28, .0, len(u)), tilt=.25, yaw=lambda n: rng.normal(0, .3, n))
    V, F, C = blade(3, .06, .8); scatter('mousse', V, F, 60000, logn(.02, .06), pal([(74, 84, 40), (88, 96, 50), (62, 72, 34)], .18), lambda u, v: rng.uniform(-.05, .25, len(u)), tilt=.9, TC=C, pos=(lambda p: p[sample(fbm(G, 4, 5, 77), p[:, 0], p[:, 1]) > .22])(rng.random((190000, 2)))); rough = .9
elif NAME == 'basalt':
    ground(np.zeros((G, G)) - .6, soil((34, 32, 32), (48, 45, 44))); t = np.linspace(0, 2 * np.pi, 7)[:-1]; nx = 13; seg = 26; Pb = pal([(70, 67, 66), (58, 56, 57), (82, 77, 74), (64, 58, 55)], .07)
    for q in range(5): # colonnes prismatiques brisees
        r = np.random.default_rng(q); TV = np.concatenate([np.stack([np.cos(t) * (.5 + .015 * np.sin(j)), np.full(6, -1.2 + 2.4 * j / seg), np.sin(t) * .5], 1) for j in range(seg + 1)]); TV += .012 * np.stack([n3(TV, 3, 5 + q), n3(TV, 3, 6 + q), n3(TV, 3, 7 + q)], 1); TF = [[a * 6 + i, a * 6 + (i + 1) % 6, a * 6 + 6 + (i + 1) % 6, a * 6 + 6 + i] for a in range(seg) for i in range(6)] + [[0, 1, 2, 3], [0, 3, 4, 5], [seg * 6 + 3, seg * 6 + 2, seg * 6 + 1, seg * 6], [seg * 6 + 5, seg * 6 + 4, seg * 6 + 3, seg * 6]]
        m = 60; ix = rng.integers(0, nx, m); pos = np.stack([(ix + .5) / nx, rng.random(m)], 1); lev = np.random.default_rng(9).uniform(-.32, .05, nx); scatter('b%d' % q, TV, np.array(TF), m, lambda n: rng.uniform(.47, .55, n), Pb, lambda u, v, ix=ix, lev=lev: lev[ix] - .2 + rng.normal(0, .05, len(u)), tilt=.015, yaw=lambda n: rng.normal(0, .02, n), pos=pos, smooth=False)
    for q in range(3): V, F = boulder(310 + q, 3, 24, .45, (1, .8, .6), .06); scatter('c%d' % q, V, F, 16, logn(.06, .2), Pb, lambda u, v: rng.uniform(-.2, .12, len(u)), tilt=.6)
    rough = .85

# ---------- rendu orthographique des passes
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = S; cam.clip_end = 10; co = bpy.data.objects.new('c', cam); co.location = (S / 2, S / 2, 3); sc.collection.objects.link(co); sc.camera = co
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = False; sc.cycles.pixel_filter_type = 'BLACKMAN_HARRIS'; sc.cycles.max_bounces = 1; sc.render.resolution_x = sc.render.resolution_y = PX; sc.render.resolution_percentage = 100
pr = bpy.context.preferences.addons['cycles'].preferences
for t in ('OPTIX', 'CUDA'):
    try: pr.compute_device_type = t; pr.get_devices(); [setattr(d, 'use', d.type == t) for d in pr.devices]; sc.cycles.device = 'GPU'; break
    except Exception as e: print('gpu', t, e)
vl = sc.view_layers[0]; vl.use_pass_normal = vl.use_pass_z = vl.use_pass_diffuse_color = vl.use_pass_ambient_occlusion = True; w.light_settings.distance = .55 if ROCK else .10
f = os.path.join(OUT, NAME + '_raw.exr'); ims = sc.render.image_settings
try: ims.media_type = 'MULTI_LAYER_IMAGE'
except Exception: pass
ims.file_format = 'OPEN_EXR_MULTILAYER'; ims.color_depth = '32'; sc.render.filepath = f; bpy.ops.render.render(write_still=True)
i = oiio.ImageInput.open(f); ch, parts, k = [], [], 0
while i.seek_subimage(k, 0):
    sp = i.spec(); nm = sp.getattribute('name') or ''; a = np.asarray(i.read_image(k, 0, 0, sp.nchannels, oiio.FLOAT)).reshape(sp.height, sp.width, -1); parts.append(a); ch += [c if '.' in c and len(c) > 2 else nm + '.' + c for c in sp.channelnames]; k += 1
i.close(); px = np.concatenate(parts, -1); os.remove(f)
def P(*names): return np.stack([px[..., next(k for k, c in enumerate(ch) if c.lower().endswith(n))] for n in names], -1)
try: col = P('diffuse color.r', 'diffuse color.g', 'diffuse color.b')
except StopIteration: print('CANAUX', ch); col = P('diffcol.r', 'diffcol.g', 'diffcol.b')
nrm = P('normal.x', 'normal.y', 'normal.z'); z = P('depth.z')[..., 0] if any(c.lower().endswith('depth.z') for c in ch) else P('depth.v')[..., 0]
try: ao = P('ambient occlusion.r')[..., 0]
except StopIteration: ao = P('ao.r')[..., 0]
h = 3 - z; lo, hi = np.percentile(h, .5), np.percentile(h, 99.7); h = np.clip((h - lo) / (hi - lo), 0, 1); nrm /= np.maximum(1e-4, np.linalg.norm(nrm, axis=-1, keepdims=True)); ao = np.clip(ao / max(1e-3, np.percentile(ao, 97)), 0, 1)
col = col * ((.30 + .70 * ao[..., None]) if ROCK else (.55 + .45 * ao[..., None])); s8 = np.where(col <= .0031308, col * 12.92, 1.055 * np.power(np.maximum(col, 1e-6), 1 / 2.4) - .055)
R = np.clip(rough + rv * (h - .5) * 2, 0, 1); to8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
def save(n, a): o = oiio.ImageOutput.create(n); q = oiio.ImageSpec(a.shape[1], a.shape[0], a.shape[2], oiio.UINT8); q.attribute('oiio:UnassociatedAlpha', 1); o.open(n, q); o.write_image(np.ascontiguousarray(a)); o.close()
save(os.path.join(OUT, NAME + '_a.png'), to8(np.concatenate([s8, h[..., None]], -1))); save(os.path.join(OUT, NAME + '_n.png'), to8(np.stack([nrm[..., 0] * .5 + .5, nrm[..., 1] * .5 + .5, R, ao], -1))); print('OK', NAME, 'moyenne sRGB', (s8.reshape(-1, 3).mean(0) * 255).round())
