# Reporte dans la carte livrée les routes refaites par infra.mjs, sans régénérer le reste : relief, minmax, normales, plantes, lampes, rampe de l'Arbre-Soleil.
# 1) copier h4096.f32, roads.json, rdist2048.f32, river.json de build/v4/monde vers build/monde_essai/w  2) MONDE=build/monde_essai/w SORTIE=build/monde_essai/o node tools/world/infra.mjs
# 3) python tools/world/poser_routes.py [ecrire] : AVANT = hfinal0.f32 fait par l'infra.mjs d'avant (build/monde_essai/hfinal0_v1.f32)
import json, os, shutil, struct, subprocess, sys
import numpy as np
from PIL import Image
import poser_ville as pv # aussi : dossier de travail à la racine du projet
Image.MAX_IMAGE_PIXELS = None; W = 'game/assets/world/'; E = 'build/monde_essai/'; M = 6144
def relief(): return np.fromfile(W + 'height_hi.bin', np.uint16).reshape(M, M) / 65535 * 1600 - 310
def ecart(S): # nouveau sol - sol livré : nouvelle assise des routes + ce que les monuments et la ville y avaient ajouté
    a, b = (np.fromfile(E + f, np.float32).reshape(M, M).astype(float) for f in ('hfinal0_v1.f32', 'w/hfinal0.f32')); g = np.arange(M) * 2. - 6144; X, Z = np.meshgrid(g, g); e = S - a; A, B = ({r['id']: r for r in json.load(open(f, encoding='utf8'))} for f in (W + 'roads.json', E + 'o/roads.json')); pres = np.zeros((M, M), bool); garde = (np.abs(X - 760) < 268) & (Z < -1829) & (Z > -2350) | (np.hypot(X + 2760, Z + 260) < 100)
    def cercle(c, x, z, r): i0, i1, j0, j1 = int((x - r + 6144) / 2), int((x + r + 6144) / 2) + 2, int((z - r + 6144) / 2), int((z + r + 6144) / 2) + 2; c[j0:j1, i0:i1] |= np.hypot(X[j0:j1, i0:i1] - x, Z[j0:j1, i0:i1] - z) < r
    for k, r in B.items():
        s = 0
        for n, (p, q) in enumerate(zip(A[k]['p'], r['p'])):
            s += np.hypot(q[0] - r['p'][n - 1][0], q[2] - r['p'][n - 1][2]) if n else 0
            if p[3] == 'bridge' and q[3] == '': cercle(pres, q[0], q[2], r['w'] / 2 + 8) # ancien faux pont : le sol n'a plus à être creusé dessous
            if k == 'academie' and s > 780: cercle(garde, q[0], q[2], 27)
    e[pres & (e < 0)] = 0; G = np.where(garde, S, b + e); G.astype(np.float32).tofile(E + 'w/hfinal.f32'); print(subprocess.run([sys.executable, '-W', 'ignore', 'tools/world/degager.py', 'ecrire'], env={**os.environ, 'MONDE': E + 'w'}, capture_output=True, text=True).stdout[-900:]); d = np.fromfile(E + 'w/hfinal.f32', np.float32).reshape(M, M) - S; d[np.abs(d) < .025] = 0; return d
def lire(d, x, z):
    u, v = (np.asarray(x) + 6144) / 2, (np.asarray(z) + 6144) / 2; i, j = np.clip(u.astype(int), 0, M - 2), np.clip(v.astype(int), 0, M - 2); s, t = u - i, v - j; return (d[j, i] * (1 - s) + d[j, i + 1] * s) * (1 - t) + (d[j + 1, i] * (1 - s) + d[j + 1, i + 1] * s) * t
def ecrire_sol(H, d): # relief, normales, minmax, plantes
    G = H + d; U = np.fromfile(W + 'height_hi.bin', np.uint16).reshape(M, M); m = d != 0; U[m] = np.clip(np.round((G[m] + 310) / 1600 * 65535), 0, 65535).astype(np.uint16); U.tofile(W + 'height_hi.bin'); U[::2, ::2].astype(np.uint16).tofile(W + 'height_lo.bin') if (np.fromfile(W + 'height_lo.bin', np.uint16).reshape(3072, 3072) == np.where(m, 0, U)[::2, ::2])[~m[::2, ::2]].all() else sys.exit('height_lo ne suit pas height_hi')
    G = U / 65535 * 1600 - 310; g = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1); dx, dz = np.gradient(G, 2., axis=1), np.gradient(G, 2., axis=0); l = 1 / np.sqrt(dx * dx + dz * dz + 1); N = np.array(Image.open(W + 'normal.png').convert('RGB')); N[g, 0] = np.round(127.5 - 127.5 * (dx * l)[g]); N[g, 1] = np.round(127.5 - 127.5 * (dz * l)[g]); Image.fromarray(N).save(W + 'normal.png')
    A = np.fromfile(W + 'minmax.bin', np.float32); q = 128; B = A[:q * q * 2].reshape(q, q, 2).copy(); O = []
    for j, i in {(a // 32 - u, e // 32 - w) for a, e in zip(*np.nonzero(m)) for u in ((0, 1) if a % 32 == 0 else (0,)) for w in ((0, 1) if e % 32 == 0 else (0,))}: v = G[max(j, 0) * 32:j * 32 + 33, max(i, 0) * 32:i * 32 + 33]; B[max(j, 0), max(i, 0)] = min(B[max(j, 0), max(i, 0), 0], v.min()), max(B[max(j, 0), max(i, 0), 1], v.max())
    while True:
        O.append(B.astype(np.float32).ravel()); q //= 2
        if q < 1: break
        X = B.reshape(q, 2, q, 2, 2); B = np.stack([X[..., 0].min((1, 3)), X[..., 1].max((1, 3))], -1)
    O = np.concatenate(O)[:len(A)]; assert len(O) == len(A); O.tofile(W + 'minmax.bin')
    A = pv.lire_arbres(); x, y, z = pv.pos(A); v = lire(d, x, z); q = np.abs(v) > .02; u = A.reshape(-1).view(np.uint16).reshape(-1, 6); u[q, 1] = np.round((y[q] + v[q] + 310) / 1600 * 65535); A = u.view(np.uint8).reshape(-1, 12); pv.ecrire_arbres(A); print('plantes relevées', int(q.sum()))
def rampe(z, neuf): # hauteur de l'avenue le long des murs : avant (m1.mjs) et maintenant (infra.mjs)
    z = -z; 
    if not neuf: return 474.4 + 11.6 * np.clip((z - 1866) / 119, 0, 1)
    t = np.clip((z - 1854) / 111.5, 0, 1); c = .09; r = np.where(t < c, t * t / (2 * c), np.where(t > 1 - c, 1 - c - (1 - t) ** 2 / (2 * c), t - c / 2)); return 474.03 + 11.99 * r / (1 - c)
def paquets(n, d): # objets des paquets posés sur un sol qui change, murs de la rampe
    b = bytearray(open(W + n + '.vpak', 'rb').read()); L = []; nb = 0
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36); p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); t = np.arange(nv).reshape(-1, 3) if i == 3 else np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3).astype(int); L.append([k, i, off, p.copy(), t])
    P = np.concatenate([q[3] for q in L]); c = np.cumsum([0] + [len(q[3]) for q in L]); T = np.concatenate([q[4] + c[j] for j, q in enumerate(L)]); m = (np.abs(P[:, 0] - 760) > 7.8) & (np.abs(P[:, 0] - 760) < 10.8) & (P[:, 2] < -1861) & (P[:, 2] > -1975); dy = np.zeros(len(P))
    if n == 'monuments': y = P[:, 1] - rampe(P[:, 2], False); g = m & (y > .3) & (y < 6.5); dy[g] = np.maximum(0, rampe(P[g, 2], True) - rampe(P[g, 2], False)); print('  murs et lanternes de la rampe', int(g.sum()), 'sommets, +%.2f m' % dy.max())
    return b, L, c, P, T, dy, None
if __name__ == '__main__':
    H = relief(); d = ecart(H); print('sol : %d points, de %.2f à %.2f m' % ((d != 0).sum(), d.min(), d.max())); n = 'monuments'; b, L, c, P, T, dy, pr = paquets(n, d)
    if 'ecrire' not in sys.argv: sys.exit()
    for j, (k, i, off, p, t) in enumerate(L): # murs de la rampe
        v = dy[c[j]:c[j + 1]]
        if v.any(): p[:, 1] += v.astype(np.float32); b[off:off + len(p) * 12] = p.tobytes(); e = 8 + k * 36 + 24; lo, hi = struct.unpack_from('<ff', b, e); struct.pack_into('<ff', b, e, min(lo, float(p[:, 1].min())), max(hi, float(p[:, 1].max())))
    open(W + n + '.vpak', 'wb').write(b); ecrire_sol(H, d)
    a = np.fromfile('build/v4/monde/lamps_road.f32', np.float32).reshape(-1, 4); e = np.fromfile(E + 'o/lamps.bin', np.float32).reshape(-1, 4); K = np.fromfile(W + 'lamps.bin', np.float32).reshape(-1, 4)
    for s in a: j = np.hypot(K[:, 0] - s[0], K[:, 2] - s[2]).argmin(); f = np.hypot(e[:, 0] - s[0], e[:, 2] - s[2]).argmin(); K[j, 1] = e[f, 1] if np.hypot(e[f, 0] - s[0], e[f, 2] - s[2]) < .1 else K[j, 1]
    g = (np.abs(np.abs(K[:, 0] - 760) - 9.3) < .6) & (K[:, 2] < -1862) & (K[:, 2] > -1975); K[g, 1] += np.maximum(0, rampe(K[g, 2], True) - rampe(K[g, 2], False)).astype(np.float32); K.tofile(W + 'lamps.bin'); print('lampes de la rampe', int(g.sum()))
    for f in ('infra.vpak', 'roads.json'): shutil.copy(E + 'o/' + f, W + f)
    N = json.load(open(W + 'retouches.json', encoding='utf8')); N += [v for v in ('routes-v2',) if v not in N]; json.dump(N, open(W + 'retouches.json', 'w', encoding='utf8'), ensure_ascii=False); print('écrit')
