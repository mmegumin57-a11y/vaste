# Fabrique les données légères des versions exportées : géométrie arrondie et compressée (.z, .vpz) et textures réduites pour le téléphone (assets/m).
# Lancer : python tools/alleger.py [geo] [tex] [tel]   (sans argument : tout)
import sys, os; sys.path.insert(0, 'tools/world'); from paquets import NEUFS
import os, sys, struct, subprocess, shutil, re, time
import numpy as np
from multiprocessing import Pool
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); A = 'game/assets/'; T = 'build/leger/'
sys.path.insert(0, 'tools'); from godot import GODOT
def arr(b, o, n, q): # arrondit n flottants au multiple de q (puissance de 2) : la compression en profite
    v = np.frombuffer(b, '<f4', n, o); return (np.round(v / q) * q + 0.0).astype('<f4').tobytes()
def vmsh(b):
    r = [b[:8]]; ns = struct.unpack_from('<I', b, 4)[0]; o = 8
    for _ in range(ns):
        nv, ni, fl = struct.unpack_from('<III', b, o + 32); r.append(b[o:o + 44]); o += 44
        r += [arr(b, o, nv * 3, 2 ** -13), arr(b, o + nv * 12, nv * 3, 2 ** -7), arr(b, o + nv * 24, nv * 2, 2 ** -13)]; o += nv * 32
        if fl & 1: r.append(arr(b, o, nv * 2, 2 ** -13)); o += nv * 8
        k = nv * 4 + ni * 4; r.append(b[o:o + k]); o += k
    r.append(b[o:]); return b''.join(r)
def vprs(b):
    nj = struct.unpack_from('<I', b, 4)[0]; o = 8 + nj * 16 + 4; ns = struct.unpack_from('<I', b, o - 4)[0]; r = [b[:o]]
    for _ in range(ns):
        nv, ni = struct.unpack_from('<II', b, o + 32); r.append(b[o:o + 40]); o += 40; r += [arr(b, o, nv * 3, 2 ** -14), arr(b, o + nv * 12, nv * 3, 2 ** -7)]; o += nv * 24; k = nv * (20 if b[3:4] == b'U' else 12) + ni * 4; r.append(b[o:o + k]); o += k
    r.append(b[o:]); return b''.join(r)
def vpak(b, fin=(9, 7, 10)): # précision gardée : positions, normales, dessin (2^-n) ; les secteurs lointains du téléphone se contentent de 3 cm
    B = bytearray(b)
    for i in range(struct.unpack_from('<I', b, 4)[0]):
        id_, cx, cz, nv, ni, o, y0, y1, sz = struct.unpack_from('<IiiIIIffI', b, 8 + i * 36)
        B[o:o + nv * 12] = arr(b, o, nv * 3, 2. ** -(5 if id_ == 4 else fin[0]))
        if id_ != 3: B[o + nv * 12:o + nv * 24] = arr(b, o + nv * 12, nv * 3, 2. ** -(5 if id_ == 4 else fin[1])); B[o + nv * 24:o + nv * 32] = arr(b, o + nv * 24, nv * 2, 2. ** -(6 if id_ == 4 else fin[2]))
    return bytes(B)
GD = '''extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var L := FileAccess.get_file_as_string(a[0]).split("\\n", false)
	for l: String in L:
		var q := l.strip_edges().split("|"); var b := FileAccess.get_file_as_bytes(q[0]); var f := FileAccess.open(q[1], FileAccess.WRITE)
		if f == null or b.is_empty(): printerr("ERREUR ", q); quit(1); return
		if q[1].ends_with(".vpz"): # table inchangée (décalages mis à jour), puis un bloc compressé par cellule
			var n := b.decode_u32(4); var t := b.slice(0, 8 + n * 36); var o := t.size(); var bl: Array[PackedByteArray] = []
			for i in n:
				var k := 8 + i * 36; var nv := b.decode_u32(k + 12); var ni := b.decode_u32(k + 16); var s := b.decode_u32(k + 20); var tl := nv * 12 if b.decode_u32(k) == 3 else nv * 40 + ni * 4
				var c := b.slice(s, s + tl).compress(FileAccess.COMPRESSION_ZSTD); t.encode_u32(k + 20, o); bl.append(c); o += 8 + c.size()
			f.store_buffer(t)
			for i in n: var k := 8 + i * 36; var nv := b.decode_u32(k + 12); f.store_32(nv * 12 if b.decode_u32(k) == 3 else nv * 40 + b.decode_u32(k + 16) * 4); f.store_32(bl[i].size()); f.store_buffer(bl[i])
		else: f.store_32(b.size()); f.store_buffer(b.compress(FileAccess.COMPRESSION_ZSTD))
		f.close()
	quit()
'''
def prep(p):
    b = open(p, 'rb').read(); e = p.rsplit('.', 1)[1]; r = vmsh(b) if e == 'vmsh' else vprs(b) if e == 'vprs' else vpak(b) if e == 'vpak' else b; assert len(r) == len(b), p
    d = T + os.path.relpath(p, A).replace(os.sep, '-').replace('/', '-'); open(d, 'wb').write(r); z = p[:-5] + '.vpz' if e == 'vpak' and len(b) > 5e6 and '/world/' in p else p + '.z'; return d, z, len(b)
def geo():
    t = time.time(); shutil.rmtree(T, ignore_errors=True); os.makedirs(T); open(T + 'project.godot', 'w').write('config_version=5\n[application]\nconfig/name="leger"\n[compression]\nformats/zstd/compression_level=17\nformats/zstd/long_distance_matching=false\n'); open(T + 'z.gd', 'w', encoding='utf8').write(GD)
    F = [os.path.join(r, f).replace('\\', '/') for r, _, fs in os.walk(A) for f in fs if f.endswith(('.vmsh', '.vprs', '.vpak', '.bin', '.lum')) and not (f == 'height_hi.bin' and False)]
    with Pool(8) as P: R = P.map(prep, F, 4)
    R.sort(key=lambda q: -q[2]); n = 6; lots = [[] for _ in range(n)]; ch = [0] * n
    for q in R: i = ch.index(min(ch)); lots[i].append(q); ch[i] += q[2]
    ps = []
    for i, l in enumerate(lots): open(T + f'l{i}.txt', 'w').write('\n'.join('%s|%s' % (os.path.abspath(a), os.path.abspath(b)) for a, b, _ in l)); ps.append(subprocess.Popen([GODOT, '--headless', '--path', os.path.abspath(T), '-s', 'z.gd', '--', os.path.abspath(T + f'l{i}.txt')], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    assert all(p.wait(timeout=400) == 0 for p in ps), 'compression en échec'; # deux fichiers de même nom dans deux dossiers ne doivent jamais se mélanger (roue du casino, V3.8)
    import struct
    for a, b, n in R: assert b.endswith('.vpz') or struct.unpack('<I', open(b, 'rb').read(4))[0] == n, 'mauvais contenu : ' + b
    S = {}
    for a, b, s in R: e = a.rsplit('.', 1)[1] if s < 5e6 or not a.endswith('.vpak') else a.rsplit('-', 1)[-1]; q = S.setdefault(e, [0, 0]); q[0] += s; q[1] += os.path.getsize(b)
    for e, (a, b) in sorted(S.items(), key=lambda q: -q[1][1]): print('  %-16s %7.1f Mo → %6.1f Mo' % (e, a / 1e6, b / 1e6))
    print('  total %.1f → %.1f Mo, %.0f s' % (sum(q[0] for q in S.values()) / 1e6, sum(q[1] for q in S.values()) / 1e6, time.time() - t)); shutil.rmtree(T, ignore_errors=True)
DEMI = ['textures/ground_albedo', 'textures/ground_normal', 'textures/impostor_a', 'textures/impostor_n', 'textures/route_a', 'textures/route_n', 'world/normal', 'world/splat0', 'world/splat1', 'world/soil', 'world/macro', 'models/gens_p', 'models/gens_n', 'decor/images', 'decor/plateau']
PLEIN = ['world/lampmap'] # même taille mais compressée
def tex():
    os.makedirs(A + 'm', exist_ok=True)
    for n in DEMI + PLEIN:
        I = Image.open(A + n + '.png'); f = n.split('/')[1]
        if n in DEMI: I = Image.merge(I.mode, [b.reduce(2) for b in I.split()])
        I.save(A + 'm/' + f + '.png'); s = open(A + n + '.png.import', encoding='utf8').read(); par = s[s.index('[params]'):]; imp = re.search(r'importer="(\w+)"', s)[1]; typ = re.search(r'\ntype="(\w+)"', s)[1]
        if n in PLEIN or n == 'world/macro': par = par.replace('compress/mode=0', 'compress/mode=2')
        d = A + 'm/' + f + '.png.import'; neuf = f'[remap]\n\nimporter="{imp}"\ntype="{typ}"\n\n[deps]\n\nsource_file="res://assets/m/{f}.png"\n\n{par}'
        if not os.path.exists(d) or par.strip() not in open(d, encoding='utf8').read(): open(d, 'w', encoding='utf8').write(neuf)
    print('  textures réduites :', len(DEMI) + len(PLEIN)); print(subprocess.run([GODOT, '--headless', '--path', os.path.abspath('game'), '--import'], capture_output=True, text=True, encoding='utf8', errors='replace').stdout[-300:])
# --- téléphone : un seul paquet de cellules (infra + ville + monuments réunis), et des secteurs de 1024 m simplifiés pour le lointain ---
GDL = """extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var b := FileAccess.get_file_as_bytes(a[0]); var f := FileAccess.open(a[1], FileAccess.WRITE); var o := 4
	for c in b.decode_u32(0):
		var nv := b.decode_u32(o); var ni := b.decode_u32(o + 4); o += 8; var q := []; q.resize(Mesh.ARRAY_MAX)
		q[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; q[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; q[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array(); o += ni * 4
		var m := ImporterMesh.new(); m.add_surface(Mesh.PRIMITIVE_TRIANGLES, q); m.generate_lods(60.0, 25.0, []); var I: PackedInt32Array = q[Mesh.ARRAY_INDEX]
		for l in m.get_surface_lod_count(0): if m.get_surface_lod_size(0, l) <= float(a[2]) and m.get_surface_lod_indices(0, l).size() < I.size(): I = m.get_surface_lod_indices(0, l)
		f.store_32(I.size()); f.store_buffer(I.to_byte_array())
	f.close(); quit()
"""
def groupes(P, F): # numéro du morceau d'un seul tenant auquel appartient chaque triangle
    _, inv = np.unique(np.round(P * 50).astype(np.int64), axis=0, return_inverse=True); f = inv.ravel()[F]; lab = np.arange(f.max() + 1)
    while True:
        m = lab[f].min(1); n = lab.copy(); np.minimum.at(n, f.ravel(), np.repeat(m, 3)); n = n[n]
        if (n == lab).all(): return lab[f[:, 0]]
        lab = n
def lire_vpak(p, C):
    b = open(p, 'rb').read()
    for i in range(struct.unpack_from('<I', b, 4)[0]):
        id_, cx, cz, nv, ni, o, y0, y1, sz = struct.unpack_from('<IiiIIIffI', b, 8 + i * 36); g = lambda t, k, o: np.frombuffer(b, t, nv * k, o).reshape(-1, k)
        q = [g('<f4', 3, o)] if id_ == 3 else [g('<f4', 3, o), g('<f4', 3, o + nv * 12), g('<f4', 2, o + nv * 24), g('u1', 4, o + nv * 32), g('u1', 4, o + nv * 36), np.frombuffer(b, '<i4', ni, o + nv * 40).reshape(-1, 3)]
        C.setdefault((id_, cx, cz, sz), []).append((q, y0, y1))
def reunir(L):
    if len(L[0][0]) == 1: return [np.concatenate([q[0][0] for q in L])]
    d = np.cumsum([0] + [len(q[0][0]) for q in L]); return [np.concatenate([q[0][k] for q in L]) for k in range(5)] + [np.concatenate([q[0][5] + d[i] for i, q in enumerate(L)]).astype('<i4')]
def serrer(q, F): # ne garde que les sommets utilisés
    u, inv = np.unique(F, return_inverse=True); return [a[u] for a in q[:5]] + [inv.reshape(-1, 3).astype('<i4')]
def forets(D): # forêts lointaines : secteurs de 1024 m, arbres mélangés avec leur rang (au loin, seuls les premiers sont dessinés, un peu plus grands)
    b = open(A + 'world/veg_far.bin', 'rb').read(); o = 0; S = {}; r = np.random.default_rng(7)
    for c in range(576):
        n = struct.unpack_from('<I', b, o)[0]; o += 4; S.setdefault(((c // 24) >> 1) * 12 + ((c % 24) >> 1), []).append(np.frombuffer(b, '<f4', n * 16, o).reshape(-1, 16)); o += n * 64
    with open(D + 'veg_loin.bin', 'wb') as f:
        for k in range(144):
            a = np.concatenate(S[k]).copy(); a = a[r.permutation(len(a))]; a[:, 15] = (np.arange(len(a)) + .5) / max(len(a), 1); f.write(struct.pack('<Iff', len(a), a[:, 7].min() if len(a) else 0, a[:, 7].max() if len(a) else 0) + a.astype('<f4').tobytes())
def tel():
    t = time.time(); D = 'build/leger_tel/'; os.makedirs(D, exist_ok=True); open(D + 'project.godot', 'w').write('config_version=5\n[application]\nconfig/name="tel"\n[compression]\nformats/zstd/compression_level=17\n'); C = {}
    for f in ('infra', 'voies', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS): lire_vpak(A + f'world/{f}.vpak', C)
    R = {}; G = {}
    for (id_, cx, cz, sz), L in C.items():
        q = reunir(L); lo, hi = min(e[1] for e in L), max(e[2] for e in L); R[(id_, cx, cz, sz)] = (q, lo, hi)
        if id_ == 0: G.setdefault((4, cx >> 1, cz >> 1, 1024), []).append((q, lo, hi))
    H = {}
    for k, L in G.items():
        q = reunir(L); F = q[5]; u, g = np.unique(groupes(q[0], F), return_inverse=True); g = g.ravel(); v = q[0][F]; mn = np.full((len(u), 3), 1e9); mx = -mn; np.minimum.at(mn, g, v.min(1)); np.maximum.at(mx, g, v.max(1)); d = np.sort(mx - mn, 1)
        ok = ((d[:, 2] >= 7) & (d[:, 1] >= 2.2)) | (d[:, 2] > 60); H[k] = (serrer(q, F[ok[g]]), min(e[1] for e in L), max(e[2] for e in L)) # à plus de 700 m, plus petit qu'un point de l'écran
    K = [k for k in H if len(H[k][0][5])]; av = sum(len(H[k][0][5]) for k in K)
    with open(D + 'b.bin', 'wb') as f:
        f.write(struct.pack('<I', len(K)))
        for k in K: q = H[k][0]; f.write(struct.pack('<II', len(q[0]), q[5].size) + q[0].tobytes() + q[1].tobytes() + q[5].astype('<i4').tobytes())
    open(D + 'l.gd', 'w', encoding='utf8').write(GDL); subprocess.run([GODOT, '--headless', '--path', os.path.abspath(D), '-s', 'l.gd', '--', os.path.abspath(D + 'b.bin'), os.path.abspath(D + 'i.bin'), '1.1'], check=True, timeout=200, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    b = open(D + 'i.bin', 'rb').read(); o = 0
    for k in K:
        n = struct.unpack_from('<I', b, o)[0]; F = np.frombuffer(b, '<i4', n, o + 4).reshape(-1, 3); o += 4 + n * 4
        if n: R[k] = (serrer(H[k][0], F), H[k][1], H[k][2])
    ks = sorted(R); o = 8 + len(ks) * 36; T_ = b''; B = []
    for k in ks:
        q, lo, hi = R[k]; d = b''.join(a.tobytes() for a in q); ni = q[5].size if len(q) > 1 else 0; T_ += struct.pack('<IiiIIIffI', k[0], k[1], k[2], len(q[0]), ni, o, lo, hi, k[3]); B.append(d); o += len(d)
    b = open(A + 'world/infra.vpak', 'rb').read(4) + struct.pack('<I', len(ks)) + T_ + b''.join(B); open(D + 'tel_brut.vpak', 'wb').write(b); open(D + 'tel.vpak', 'wb').write(vpak(b, (8, 6, 8))); open(D + 'z.gd', 'w', encoding='utf8').write(GD); os.makedirs(A + 'm', exist_ok=True)
    forets(D); open(D + 'l.txt', 'w').write(os.path.abspath(D + 'tel.vpak') + '|' + os.path.abspath(A + 'm/tel.vpz') + '\n' + os.path.abspath(D + 'veg_loin.bin') + '|' + os.path.abspath(A + 'm/veg_loin.bin.z')); subprocess.run([GODOT, '--headless', '--path', os.path.abspath(D), '-s', 'z.gd', '--', os.path.abspath(D + 'l.txt')], check=True, timeout=200, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    ap = sum(len(R[k][0][5]) for k in K if k in R); print('  téléphone : %d cellules ; secteurs lointains %d, %d k → %d k triangles (détail %d k) ; %.1f Mo, %.0f s' % (len(ks), len(K), av / 1e3, ap / 1e3, sum(len(R[k][0][5]) for k in ks if k[0] == 0) / 1e3, os.path.getsize(A + 'm/tel.vpz') / 1e6, time.time() - t))
if __name__ == '__main__':
    q = sys.argv[1:] or ['geo', 'tex', 'tel']; [dict(geo=geo, tex=tex, tel=tel)[k]() for k in q]
