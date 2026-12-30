# Remonte le sol au ras des dalles (places, pistes, parkings, rues) dont le bord flotte à moins de 1,3 m : on ne voit plus dessous. Lancé par refaire_routes.sh.
import json, struct, sys
import numpy as np
from poser_routes import M, W, ecrire_sol, relief
from verif_carte import eau
from verif_pose import STY, charger
from verif_surface import Couches
H = relief(); P, I, m, Q = charger(); V = P[I]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12; hor = np.abs(n[:, 1]) > .93; SOLS = [STY.index(k) for k in ('ASPHALT', 'PAVING', 'GRASS', 'GRAVEL', 'STONE', 'MARBLE', 'CONCRETE', 'LIMESTONE', 'WOOD') if k in STY]; hors = np.isin(m, [STY.index('PAINT'), STY.index('YELLOW')])[I[:, 0]]
def sol(x, z): u, v = (x + 6144) / 2, (z + 6144) / 2; i, j = np.clip(u.astype(int), 0, M - 2), np.clip(v.astype(int), 0, M - 2); s, t = u - i, v - j; return (H[j, i] * (1 - s) + H[j, i + 1] * s) * (1 - t) + (H[j + 1, i] * (1 - s) + H[j + 1, i + 1] * s) * t
g = hor & np.isin(m[I[:, 0]], SOLS) & (Q[I[:, 0]] != 0); K = I[g]; c = V[g].mean(1); hs = c[:, 1] - sol(c[:, 0], c[:, 2]); K = K[(hs < 1.6) & (hs > -.5)]; r = np.round((P + [4200, 300, 4200]) * 50).astype(np.int64); _, w = np.unique(r[K.ravel()] @ np.array([1 << 42, 1, 1 << 21]), return_inverse=True); J = w.reshape(-1, 3)
E = np.concatenate([J[:, [0, 1]], J[:, [1, 2]], J[:, [2, 0]]]); A = np.concatenate([K[:, [0, 1, 2]], K[:, [1, 2, 0]], K[:, [2, 0, 1]]]); k = E.min(1) * (w.max() + 1) + E.max(1); _, iv, ct = np.unique(k, return_inverse=True, return_counts=True); A = A[ct[iv] == 1]; a, b, c = (P[A[:, q]].astype(float) for q in range(3)); L = np.hypot(*(b - a)[:, [0, 2]].T); f = np.stack([(b - a)[:, 2], (b - a)[:, 0] * 0, -(b - a)[:, 0]], 1) / (L[:, None] + 1e-9); f *= np.sign(((a - c) * f).sum(1))[:, None]; q = np.maximum(1, np.ceil(L / 1.)).astype(int); i = np.repeat(np.arange(len(A)), q); t = (np.arange(len(i)) - np.repeat(np.cumsum(q) - q, q) + .5) / q[i]; X = a[i] + (b - a)[i] * t[:, None]; h = X[:, 1] - sol(X[:, 0], X[:, 2]); g = (h > .10) & (h < 1.3); X = X[g]; f = f[i][g]
C = Couches(P, I[~hors]); ii, _, _ = C.toutes(X + f * .5, 1.6, .7); g = np.ones(len(X), bool); g[ii] = False; X = X[g] # seulement les bords à l'air libre
# pieds de murs, hangars, clôtures, maisons : arête basse horizontale, rien dessous, à moins de 75 cm du sol
v = V[:, :, 1]; bas = np.sort(v, 1); g = (np.abs(n[:, 1]) < .5) & (bas[:, 1] - bas[:, 0] < .12) & (bas[:, 2] - bas[:, 0] > .4) & (Q[I[:, 0]] != 0) & ~hors; o = np.argsort(v[g], 1); K = np.take_along_axis(I[g], o, 1)[:, :2]; a, b = P[K[:, 0]].astype(float), P[K[:, 1]].astype(float); h = (a[:, 1] - sol(a[:, 0], a[:, 2])); g = (h > .10) & (h < .75) & (np.hypot(*(b - a)[:, [0, 2]].T) > .35); a, b = a[g], b[g]
q = np.maximum(1, np.ceil(np.hypot(*(b - a)[:, [0, 2]].T))).astype(int); i = np.repeat(np.arange(len(a)), q); t = (np.arange(len(i)) - np.repeat(np.cumsum(q) - q, q) + .5) / q[i]; Y = a[i] + (b - a)[i] * t[:, None]; h = Y[:, 1] - sol(Y[:, 0], Y[:, 2]); Y = Y[(h > .10) & (h < .75)]; ii, _, _ = C.toutes(Y, 1.2, -.02); g = np.ones(len(Y), bool); g[ii] = False; Y = Y[g]; print('pieds de murs au-dessus du sol : %d m' % len(Y)); X = np.concatenate([X, Y])
print('bords de dalles au-dessus du sol : %d m' % len(X)); T = np.full((M, M), -1e9); R = 3.2
for di in range(-2, 3): # nœuds du relief à moins de 3,2 m du bord
    for dj in range(-2, 3): i, j = np.floor((X[:, 0] + 6144) / 2 + .5).astype(int) + di, np.floor((X[:, 2] + 6144) / 2 + .5).astype(int) + dj; ok = (np.hypot(i * 2 - 6144 - X[:, 0], j * 2 - 6144 - X[:, 2]) < R) & (i > 0) & (j > 0) & (i < M) & (j < M); np.maximum.at(T, (j[ok], i[ok]), X[ok, 1] - .06)
j, i = np.nonzero(T > H + .03); h = H[j, i]; cap = T[j, i].copy(); N = [(u, v) for u in (-1.2, 0, 1.2) for v in (-1.2, 0, 1.2)]
for u, v in N: # jamais au-dessus d'une surface voisine, routes comprises
    X = np.stack([i * 2. - 6144 + u, h - .3, j * 2. - 6144 + v], 1); ii, tt, y = C.toutes(X, 0., 2.2); np.minimum.at(cap, ii, X[ii, 1] + y - .06)
for r in range(1): d = np.zeros((M, M)); d[j, i] = np.where(cap - h < 1.8, np.maximum(0, cap - h), 0)
e = eau(i * 2. - 6144, j * 2. - 6144); d[j, i] = np.where((e > h) & (e > -50), 0, d[j, i]); d[d < .025] = 0; gx = np.arange(M) * 2. - 6144; GX, GZ = np.meshgrid(gx, gx); r = np.hypot(GX - 760, GZ + 2080); c = (r >= 113) & (r < 119) & ((np.abs(GX - 760) > 13) | (GZ < -2080)) & (H + d > 473.7); d[c] = 473.6 - H[c] # terrasse de l'Arbre-Soleil : la terre ne traverse plus son mur
for x, z, r0, y0, p_, r1 in [(-1481, -565, 10, 28.4, 1.15, 26)]: r = np.hypot(GX - x, GZ - z); c = r < r1; d[c] = np.minimum(H + d, y0 + p_ * np.maximum(0, r - r0))[c] - H[c] # maison du lac prise dans un éperon rocheux
r = np.hypot(GX + 2594.5, GZ + 339); c = r < 14; d[c] = np.maximum(H + d, 31.2 - np.maximum(0, r - 8))[c] - H[c] # carrefour du lac et de l'académie : fossé de 1,70 m derrière le bout de route
print('sol remonté : %d points, +%.2f m au plus' % ((d > 0).sum(), d.max()))
if 'ecrire' in sys.argv: ecrire_sol(H, d)
# objets qui flottaient au-dessus de leur support (statues, conteneurs, grues, manège, poteaux) : [paquet, centre, taille, hauteur du vide], relevés par verif_pose.py
if 'ecrire' in sys.argv:
    F = json.load(open('tools/world/objets_a_poser.json')); LP = np.fromfile(W + 'lamps.bin', np.float32).reshape(-1, 4); tot = 0
    for nom in sorted({f[0] for f in F}):
        b = bytearray(open(W + nom + '.vpak', 'rb').read())
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36); p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).copy(); dy = np.zeros(nv, np.float32)
            for q, c, t, v in F:
                if q == nom: dy[(np.abs(p - c) < np.array(t) / 2 + .08).all(1)] = -v - .02
            if dy.any(): p[:, 1] += dy; tot += int((dy != 0).sum()); b[off:off + nv * 12] = p.tobytes(); struct.pack_into('<ff', b, 8 + k * 36 + 24, float(p[:, 1].min()), float(p[:, 1].max()))
        open(W + nom + '.vpak', 'wb').write(b)
    # crâne du squelette : hors de la chaussée ; clôture en bois posée sur la Route des Brumes : retirée là où elle est sur la route
    import retouches_outils as ro
    b = bytearray(open(W + 'monuments.vpak', 'rb').read()); nc = no = 0; bois = STY.index('WOOD')
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36); p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).copy(); x0, z0 = cx * sz - 6144, cz * sz - 6144
        g = (np.abs(p - [2581.3, 103., 495.]) < [7.6, 9., 10.4]).all(1) & (True if i == 3 else np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0] == STY.index('BONE'))
        if g.any(): p[g] += np.array([-1.1, 0, -1.9], np.float32); no += int(g.sum()); b[off:off + nv * 12] = p.tobytes()
        if x0 > -1130 or x0 + sz < -1250 or z0 > 60 or z0 + sz < -110: continue
        T = np.arange(nv).reshape(-1, 3) if i == 3 else np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3).copy(); c = p[T].mean(1); g = (c[:, 0] > -1250) & (c[:, 0] < -1130) & (c[:, 2] > -110) & (c[:, 2] < 60)
        if i != 3: g &= np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[T[:, 0], 0] == bois
        if not g.any(): continue
        d, y = ro.route('lac', c); g &= (d < ro.largeur('lac') / 2 + 1.1) & (c[:, 1] > y - 1.5) & (c[:, 1] < y + 2.2); nc += int(g.sum())
        if i == 3: p[T[g, 1]] = p[T[g, 0]]; p[T[g, 2]] = p[T[g, 0]]; b[off:off + nv * 12] = p.tobytes()
        else: T[g] = T[g][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = T.astype(np.uint32).tobytes()
    open(W + 'monuments.vpak', 'wb').write(b); print('clôture sur la route : %d triangles retirés ; crâne : %d sommets déplacés' % (nc, no))
    for q, c, t, v in F: LP[(np.abs(LP[:, :3] - c) < np.array(t) / 2 + .5).all(1), 1] -= v
    LP.tofile(W + 'lamps.bin'); print('objets reposés : %d, %d sommets' % (len(F), tot))
