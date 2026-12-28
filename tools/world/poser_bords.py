# Après les routes : masque du sol (une piste reste en terre à côté d'une route goudronnée) et objets plantés sur une chaussée, poussés au bord. Lancé par refaire_routes.sh.
import json, struct, sys
import numpy as np
from PIL import Image
sys.path.insert(0, 'tools/world')
from verif_pose import STY
W = 'game/assets/world/'; N = 2048; R = json.load(open(W + 'roads.json', encoding='utf8')); H = np.fromfile(W + 'height_hi.bin', np.uint16).reshape(4096, 4096) / 65535 * 1600 - 310
def bord(L, X, Z): # distance au bord de la route la plus proche
    b = np.full(X.shape, 99.)
    for r in L:
        P = np.array([p[:3] for p in r['p']])
        for a, d in zip(P[:-1], P[1:] - P[:-1]):
            g = (np.abs(X - a[0] - d[0] / 2) < abs(d[0]) / 2 + 40) & (np.abs(Z - a[2] - d[2] / 2) < abs(d[2]) / 2 + 40)
            if g.any(): x, z = X[g], Z[g]; t = np.clip(((x - a[0]) * d[0] + (z - a[2]) * d[2]) / (d[0] ** 2 + d[2] ** 2 or 1), 0, 1); b[g] = np.minimum(b[g], np.hypot(x - a[0] - d[0] * t, z - a[2] - d[2] * t) - r['w'] / 2)
    return b
def grille(L): # la même chose sur la grille du masque, seulement près des routes
    b = np.full((N, N), 99., np.float32)
    for r in L:
        P = np.array([p[:3] for p in r['p']])
        for a, c in zip(P[:-1], P[1:]):
            i0, i1 = [int(np.clip((v + 4096) / 4, 0, N - 1)) for v in (min(a[0], c[0]) - 24, max(a[0], c[0]) + 28)]; j0, j1 = [int(np.clip((v + 4096) / 4, 0, N - 1)) for v in (min(a[2], c[2]) - 24, max(a[2], c[2]) + 28)]
            x, z = np.meshgrid(np.arange(i0, i1 + 1) * 4. - 4096, np.arange(j0, j1 + 1) * 4. - 4096); d = c - a; t = np.clip(((x - a[0]) * d[0] + (z - a[2]) * d[2]) / (d[0] ** 2 + d[2] ** 2 or 1), 0, 1); q = b[j0:j1 + 1, i0:i1 + 1]; np.minimum(q, np.hypot(x - a[0] - d[0] * t, z - a[2] - d[2] * t) - r['w'] / 2, out=q)
    return b
T, D = grille([r for r in R if r['t'] == 'dirt']), grille([r for r in R if r['t'] != 'dirt']); im = np.array(Image.open(W + 'road.png')); m = (T < 14) & (T < D + 6); n = int((im[m, 1] < 255).sum()); im[m, 1] = 255; im[(D < T - 6) & (D < 16), 1] = 0
A = grille([dict(r, p=r['p'][:30]) for r in R if r['id'] == 'academie']); g = A < 16; im[g, 0] = np.minimum(im[g, 0], np.clip(np.round((A[g] + 8) / 24 * 255), 0, 255)); Image.fromarray(im).save(W + 'road.png')
b = bytearray(open(W + 'surf.bin', 'rb').read()); q = np.frombuffer(b, np.uint8, N * N, 512 * 512).reshape(N, N).copy(); q[g] = np.minimum(q[g], np.clip((A[g] + 8) * 8, 0, 255)); b[512 * 512:512 * 512 + N * N] = q.tobytes(); open(W + 'surf.bin', 'wb').write(b); print('masque : %d points de piste rendus à la terre' % n)
OB = [('panneau du garage', 75.9, 502.9, 2.6, 2.2, (68.5, 500.5, 11)), ('panneau du canyon', 2469.4, 90.4, 3.4, 2.4, None), ('lampadaire des plaines', -443.85, 412.05, .7, .3, None), ('panneau des plaines', 146.45, 113.5, .9, .5, None)] # x, z, rayon, demi-largeur, voisin à éviter (x, z, distance)
b = bytearray(open(W + 'monuments.vpak', 'rb').read()); LP = np.fromfile(W + 'lamps.bin', np.float32).reshape(-1, 4); MAT = [STY.index(k) for k in ('METAL', 'PANEL', 'PAINTED', 'LAMP')]; sol = lambda x, z: H[int(round((z + 4096) / 2)), int(round((x + 4096) / 2))]
for nom, x, z, r0, dl, vo in OB:
    gx, gz = np.meshgrid(np.arange(x - 16, x + 16.1, .5), np.arange(z - 16, z + 16.1, .5)); d = bord(R, gx, gz); e = np.hypot(gx - x, gz - z); e[d < dl + 1.2] = 999
    if vo: e[np.hypot(gx - vo[0], gz - vo[1]) < vo[2]] = 999
    k = np.unravel_index(e.argmin(), e.shape); dx, dz = gx[k] - x, gz[k] - z; y = sol(x, z); dy = sol(x + dx, z + dz) - y; v = 0
    for c in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + c * 36); x0, z0 = cx * sz - 4096, cz * sz - 4096
        if not (x0 - 20 < x < x0 + sz + 20 and z0 - 20 < z < z0 + sz + 20): continue
        p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).copy(); g = (np.hypot(p[:, 0] - x, p[:, 2] - z) < r0) & (p[:, 1] > y - 2) & (p[:, 1] < y + 8)
        if i == 3: g = np.repeat(g.reshape(-1, 3).all(1), 3)
        else: g &= np.isin(np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0], MAT)
        if g.any(): p[g] += np.array([dx, dy, dz], np.float32); b[off:off + nv * 12] = p.tobytes(); v += int(g.sum())
    g = (np.hypot(LP[:, 0] - x, LP[:, 2] - z) < r0 + .5) & (np.abs(LP[:, 1] - y) < 8); LP[g, :3] += np.array([dx, dy, dz], np.float32); print('%s : %.1f m vers (%.1f, %.1f), %d sommets, %d lumière' % (nom, np.hypot(dx, dz), x + dx, z + dz, v, g.sum()))
open(W + 'monuments.vpak', 'wb').write(b); LP.tofile(W + 'lamps.bin')
