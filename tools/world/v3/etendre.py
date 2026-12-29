# Passage du monde de 8 à 12 km (une seule fois) : reprend les données de départ de build/v3 et build/world, ajoute 2 km de mer tout autour, écrit build/v4.
# Tout garde ses coordonnées. Lancer : python tools/world/v3/etendre.py   (ne touche ni à build/v3, ni à build/world, ni au jeu)
import glob, json, os, shutil, struct, sys
import numpy as np
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')); sys.path.insert(0, 'tools/world/v3'); Image.MAX_IMAGE_PIXELS = None
from bruit import fbm, ss
A, D, MA, MD = 'build/' + 'v3/', 'build/v4/', 'build/' + 'world/', 'build/v4/monde/'
for d in ('base', 'w', 'o', 'o2', 'monde'): os.makedirs(D + d, exist_ok=True)
def bord(a, k=2048, mode='edge', **o): m = a.shape[0] * k // 8192; return np.pad(a, ((m, m), (m, m)) + ((0, 0),) * (a.ndim - 2), mode, **o) # k : mètres ajoutés de chaque côté
def zero(a): return bord(a, mode='constant', constant_values=0)
def fond(h): # fond de la mer : part de la profondeur du bord, puis plateau de 60 à 90 m, avec des hauts-fonds
    n = h.shape[0]; H = bord(h.astype(np.float64)); m = H.shape[0]; x = np.arange(m) * (12288. / m) - 6144; X, Z = np.meshgrid(x, x); d = np.maximum(np.maximum(np.abs(X), np.abs(Z)) - 4096 + 12288. / m, 0)
    # le bord recopié ferait des rayures : on le lisse de plus en plus en s'éloignant
    L = H.copy(); g = d > 0
    for r in (8, 32, 96):
        k = r * n // 4096 * 2 + 1; c = np.cumsum(np.pad(L, ((k // 2 + 1, k // 2), (0, 0)), 'edge'), 0); L1 = (c[k:] - c[:-k]) / k; c = np.cumsum(np.pad(L1, ((0, 0), (k // 2 + 1, k // 2)), 'edge'), 1); L1 = (c[:, k:] - c[:, :-k]) / k; t = ss(0, r * 5., d); L = np.where(g, L * (1 - t) + L1 * t, L)
    c = D + 'mer_loin_%d.npy' % m; P = np.load(c).astype(float) if os.path.exists(c) else -74 + 26 * fbm(X / 900, Z / 900, 4, 1201) + 5 * fbm(X / 120, Z / 120, 3, 1202); os.path.exists(c) or np.save(c, P.astype(np.float32)); t = ss(0, 1100, d); return np.where(g, np.minimum(L * (1 - t) + P * t, -6.), H)
def f32(f, n): return np.fromfile(f, np.float32).reshape(n, n)
if __name__ == '__main__':
    H = fond(f32(A + 'h4096_base.f32', 4096)); s = np.s_[1024:5120, 1024:5120]; anneau = np.ones(H.shape, bool); anneau[s] = False
    for f in ('h4096_base.f32', 'hfinal0_base.f32'): q = H.copy(); q[s] = f32(A + f, 4096); q.astype(np.float32).tofile(D + f)
    V = np.clip(np.round((H + 310) / 1600 * 65535), 0, 65535).astype(np.uint16); V[s] = np.fromfile(A + 'base/height_hi.bin', np.uint16).reshape(4096, 4096); V.tofile(D + 'base/height_hi.bin'); V2 = V[::2, ::2].copy(); V2[512:2560, 512:2560] = np.fromfile(A + 'base/height_lo.bin', np.uint16).reshape(2048, 2048); V2.tofile(D + 'base/height_lo.bin')
    dx, dz = np.gradient(H, 2., axis=1), np.gradient(H, 2., axis=0); l = 1 / np.sqrt(dx * dx + dz * dz + 1); n = bord(np.array(Image.open(A + 'base/normal.png').convert('RGB'))); n[anneau, 0] = np.round(127.5 - 127.5 * dx * l)[anneau]; n[anneau, 1] = np.round(127.5 - 127.5 * dz * l)[anneau]; Image.fromarray(n).save(D + 'base/normal.png'); del n, dx, dz, l
    for f in ('lampmap.png', 'macro.png', 'road.png', 'soil.png', 'splat0.png', 'splat1.png'):
        a = np.array(Image.open(A + 'base/' + f)); b = zero(a) if f == 'lampmap.png' else bord(a, mode='reflect') if f == 'macro.png' else bord(a)
        if f == 'road.png': k = np.ones(b.shape[:2], bool); k[512:2560, 512:2560] = False; b[k] = (255, 0, 255, 0)
        Image.fromarray(b).save(D + 'base/' + f)
    for f, t, c in (('bio.bin', 'u1', 4), ('brume.bin', '<f2', 4), ('canopee.bin', 'u1', 0), ('cover.bin', '<u2', 0), ('lake.bin', 'u1', 0)):
        a = np.fromfile(A + 'base/' + f, t).reshape((512, 512) + ((c,) if c else ())); (bord(a) if f in ('bio.bin', 'brume.bin') else zero(a)).tofile(D + 'base/' + f)
    a = np.fromfile(A + 'base/regions.bin', 'u1').reshape(2, 512, 512, 4); np.stack([bord(q) for q in a]).tofile(D + 'base/regions.bin')
    b = np.fromfile(A + 'base/surf.bin', 'u1'); open(D + 'base/surf.bin', 'wb').write(bord(b[:262144].reshape(512, 512)).tobytes() + bord(b[262144:].reshape(2048, 2048), mode='constant', constant_values=255).tobytes())
    # arbres : positions sur 16 bits, pas de 3/16 m au lieu de 1/8
    b = open(A + 'base/trees.bin', 'rb').read(); T = np.frombuffer(b, np.uint8, len(b) - 4097 * 4, 4097 * 4).reshape(-1, 12).copy(); U = T.reshape(-1).view(np.uint16).reshape(-1, 6)
    for k in (0, 2): U[:, k] = np.round((U[:, k] / 8 + 2048) / .1875)
    x, z = U[:, 0] * .1875, U[:, 2] * .1875; cx, cz = x.astype(int) >> 7, z.astype(int) >> 7; k = ((cz >> 2) * 24 + (cx >> 2)) * 16 + (cz & 3) * 4 + (cx & 3); o = np.lexsort((np.arange(len(T)), T[:, 6], k)); open(D + 'base/trees.bin', 'wb').write(np.r_[0, np.cumsum(np.bincount(k, minlength=9216))].astype(np.uint32).tobytes() + T[o].tobytes()); print('arbres', len(T))
    for f in glob.glob(A + 'base/*.vpak'): # cellules renumérotées depuis le nouveau coin
        b = bytearray(open(f, 'rb').read())
        for k in range(struct.unpack_from('<I', b, 4)[0]): e = 8 + k * 36; cx, cz = struct.unpack_from('<ii', b, e + 4); sz = struct.unpack_from('<I', b, e + 32)[0]; assert 2048 % sz == 0; struct.pack_into('<ii', b, e + 4, cx + 2048 // sz, cz + 2048 // sz)
        open(D + 'base/' + os.path.basename(f), 'wb').write(b)
    for f in os.listdir(A + 'base'):
        if not os.path.exists(D + 'base/' + f) and f not in ('minmax.bin', 'veg_far.bin'): shutil.copy(A + 'base/' + f, D + 'base/' + f)
    # cartes de travail
    for f, n, t, v in (('rdistf_base.f32', 2048, '<f4', 1e4), ('w/rdist2048.f32', 2048, '<f4', 1e4), ('occupe.u8', 2048, 'u1', 0), ('riv4.f32', 2048, '<f4', None), ('lave4.f32', 2048, '<f4', None)):
        a = np.fromfile(A + f, t).reshape(n, n); print(f, a.min(), a.max()); (bord(a) if v is None else bord(a, mode='constant', constant_values=min(v, a.max()) if t == '<f4' else v)).tofile(D + f)
    for f, c, t, m in (('coast2048.f32', 0, '<f4', 'edge'), ('bw2048.u8', 9, 'u1', 'edge'), ('vdist2048.f32', 0, '<f4', 'edge'), ('citymask2048.u8', 0, 'u1', 'zero'), ('canopy2048.u8', 0, 'u1', 'zero'), ('bare2048.u8', 0, 'u1', 'zero')):
        a = np.fromfile(MA + f, t).reshape((2048, 2048) + ((c,) if c else ())); (zero(a) if m == 'zero' else bord(a)).tofile(MD + f)
    a = f32(MA + 'hfinal.f32', 4096); q = H.copy(); q[s] = a; q.astype(np.float32).tofile(MD + 'hfinal.f32')
    for f in os.listdir(MA):
        if f.endswith(('.json', '.bin')) and os.path.getsize(MA + f) < 3e7 and not os.path.exists(MD + f): shutil.copy(MA + f, MD + f)
    for f in ('lampes_routes_base.bin', 'roads_base.json', 'w/river.json', 'pistes.json'): shutil.copy(A + f, D + f)
    print('fait : fond de %.0f à %.0f m dans l’anneau' % (H[anneau].min(), H[anneau].max()))
