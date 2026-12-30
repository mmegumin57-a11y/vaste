# Refait la ville seule (city.mjs), puis remet ses arbres, ses lampes et sa carte de lumière dans les données livrées, sans toucher au reste du monde. Lancer : python tools/world/poser_ville.py
# Il faut les fichiers de build/v4/monde (terrain.mjs, roads.mjs, infra.mjs) et signs.json (tools/textures/signs.py). L'état d'avant est refait à partir de la dernière version enregistrée dans git.
# Les routes, le relief et les plantes hors de la ceinture ne changent pas : leurs générateurs ne donnent pas le même résultat selon la version de Node.
import io, json, os, struct, subprocess
import numpy as np
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'; B = 'build/v4/monde/'
SP = ['oak', 'oakb', 'birch', 'maple', 'mapleb', 'kapok', 'jungle', 'pin', 'acacia', 'spruce', 'spruceb', 'palm', 'palmb', 'cactus', 'cactusb', 'dead', 'rocka', 'rockb', 'rockc', 'galet']; RAD = np.array([6.2, 5.2, 2.8, 5.2, 4.8, 13, 6.6, 5.6, 5.2, 2.6, 2.2, 3.2, 3.2, 0, 0, 0, 0, 0, 0, 0])
def dedans(R, x, z):
    o = np.zeros(len(x), bool); j = len(R) - 1
    for i in range(len(R)):
        a, b = R[i], R[j]; m = (a[1] > z) != (b[1] > z)
        if a[1] != b[1]: o ^= m & (x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0])
        j = i
    return o
def lire_arbres(): b = open(W + 'trees.bin', 'rb').read(); return np.frombuffer(b, np.uint8, len(b) - 9217 * 4, 9217 * 4).reshape(-1, 12).copy()
def pos(A): U = A.reshape(-1).view(np.uint16).reshape(-1, 6).astype(float); return U[:, 0] * .1875 - 6144, U[:, 1] / 65535 * 1600 - 310, U[:, 2] * .1875 - 6144
def ecrire_arbres(A): # range par tuile puis par espèce, puis refait les arbres lointains et l'ombre des feuillages
    x, y, z = pos(A); cx = np.clip((x + 6144).astype(int) >> 7, 0, 95); cz = np.clip((z + 6144).astype(int) >> 7, 0, 95); k = ((cz >> 2) * 24 + (cx >> 2)) * 16 + (cz & 3) * 4 + (cx & 3); o = np.lexsort((np.arange(len(A)), A[:, 6], k)); A = A[o]; k = k[o]; x, y, z = pos(A)
    off = np.r_[0, np.cumsum(np.bincount(k, minlength=9216))].astype(np.uint32); open(W + 'trees.bin', 'wb').write(off.tobytes() + A.tobytes()); P = []
    for c in range(576):
        i = np.arange(off[c * 16], off[c * 16 + 16]); i = i[A[i, 6] < 16]; n = len(i); L = np.zeros((n, 16)); L[:, 0] = L[:, 5] = L[:, 10] = 1; L[:, 3] = x[i]; L[:, 7] = y[i]; L[:, 11] = z[i]; L[:, 12] = A[i, 6]; L[:, 13] = A[i, 7] / 50; L[:, 14] = A[i, 8] / 255 * 6.2832; P.append(struct.pack('<I', n) + L.astype(np.float32).tobytes())
    open(W + 'veg_far.bin', 'wb').write(b''.join(P)); return A
def canopee(A, zone): # zone : cases de 16 m à refaire
    N = 3072; C = np.zeros((N, N), np.float32); x, _, z = pos(A); r = RAD[A[:, 6]] * A[:, 7] / 50 / 4 * 1.25; g = np.nonzero(r > 0)[0]; x0, x1, z0, z1 = zone; g = g[(x[g] > x0 - 30) & (x[g] < x1 + 30) & (z[g] > z0 - 30) & (z[g] < z1 + 30)]
    for i in g:
        a = r[i]; u = (x[i] + 6144) / 4 - .5; v = (z[i] + 6144) / 4 - .5; k = int(np.ceil(a)); X = np.arange(int(np.floor(u)) - k, int(np.floor(u)) + k + 2); Z = np.arange(int(np.floor(v)) - k, int(np.floor(v)) + k + 2); d = np.hypot(X[None] - u, Z[:, None] - v); C[Z[0]:Z[-1] + 1, X[0]:X[-1] + 1] += np.clip(a + .5 - d, 0, 1) * .55
    q = np.floor(255 * (1 - np.exp(-C))).reshape(768, 4, 768, 4).mean((1, 3)); Q = np.frombuffer(open(W + 'canopee.bin', 'rb').read(), np.uint8).reshape(768, 768).copy(); s = np.s_[int((z0 + 6144) // 16):int((z1 + 6144) // 16) + 1, int((x0 + 6144) // 16):int((x1 + 6144) // 16) + 1]; e = np.abs(Q[s].astype(int) - q[s].astype(int)).mean(); Q[s] = q[s].astype(np.uint8); open(W + 'canopee.bin', 'wb').write(Q.tobytes()); return e
def lumiere(L, G, zone): # même calcul que lampmap.mjs, limité à un rectangle de points (i0, i1, j0, j1)
    i0, i1, j0, j1 = zone; C = np.zeros((j1 - j0, i1 - i0, 3)); H = np.zeros(C.shape[:2]); P = np.zeros(C.shape[:2]); K = {0: (1, .70, .40, 17, 1), 1: (1, .62, .30, 12, .9), 2: (.85, .92, 1, 26, 1.3), 5: (.30, .55, 1, 15, 1), 7: (1, .92, .78, 9, .35)}
    for x, y, z, r, g, b, rad, k in [(*l[:3], *K[int(l[3])]) for l in L if int(l[3]) in K] + [tuple(g) for g in G]:
        h = .42 * rad; f = rad * 1.6; a0 = max(i0, int(np.floor((x - f + 6144) / 4))); a1 = min(i1 - 1, int(np.ceil((x + f + 6144) / 4))); b0 = max(j0, int(np.floor((z - f + 6144) / 4))); b1 = min(j1 - 1, int(np.ceil((z + f + 6144) / 4)))
        if a1 < a0 or b1 < b0: continue
        X = np.arange(a0, a1 + 1) * 4 - 6144.; Z = np.arange(b0, b1 + 1) * 4 - 6144.; s = 0
        for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)): d = np.hypot(X[None] + u - x, Z[:, None] + v - z); q = np.maximum(0, 1 - (d / f) ** 2); s = s + q * q / (1 + (d / h) ** 2) ** 1.2 / 4
        S = np.s_[b0 - j0:b1 - j0 + 1, a0 - i0:a1 - i0 + 1]; C[S] += np.array([r, g, b])[None, None] * k * s[..., None]; H[S] += y * s; P[S] += s
    return C, H, P
if __name__ == '__main__':
    lit = lambda f: subprocess.run(['git', 'show', 'HEAD:' + f], capture_output=True).stdout # état d'avant : la dernière version enregistrée dans git
    ici = 'tools/world/'
    for f, g in (('city.mjs', 'avant_city.mjs'), ('batir.mjs', 'avant_batir.mjs')): open(ici + g, 'wb').write(lit(ici + f).replace(b"'./batir.mjs'", b"'./avant_batir.mjs'"))
    subprocess.run(['node', 'avant_city.mjs'], cwd=ici, check=True, capture_output=True); nr = os.path.getsize(B + 'lamps_road.f32') // 16; av = {'ville': os.path.getsize(B + 'lamps_city.f32') // 16 - nr, 'lueurs': json.load(open(B + 'glow.json'))}; os.remove(ici + 'avant_city.mjs'); os.remove(ici + 'avant_batir.mjs')
    print(subprocess.run(['node', 'city.mjs'], cwd=ici, check=True, capture_output=True, encoding='utf8').stdout.strip())
    ring = np.array(json.load(open(W + 'ville.json', encoding='utf8'))['ring'])
    A = lire_arbres(); x, y, z = pos(A); ext = A[~dedans(ring, x, z)]; T = json.load(open(B + 'citytrees.json')); N = np.zeros((len(T), 12), np.uint8); U = N.view(np.uint16)
    for i, t in enumerate(T): # les grands axes gardent leurs érables dorés
        g = t[3] in ('oak', 'oakb', 'birch') and t[2] < 7 and (abs(t[1] - 2347) < 34 or abs(t[0] - 680) < 20 or abs(t[1] - 2587) < 20 or abs(t[0] - 930) < 18 or np.hypot(t[0] - 430, t[1] - 2330) < 130); k = abs(np.sin(t[0] * 12.9 + t[1] * 78.2) * 43758.5) % 1
        n, s = (('maple' if k < .5 else 'mapleb'), t[4] * (1. if t[3] == 'birch' else .92)) if g else (t[3], t[4]); U[i, 0] = int((t[0] + 6144) / .1875 + .5); U[i, 1] = int((t[2] - .05 + 310) / 1600 * 65535 + .5); U[i, 2] = int((t[1] + 6144) / .1875 + .5); N[i, 6] = SP.index(n); N[i, 7] = max(1, min(255, int(s * 50 + .5))); N[i, 8] = int(k * 255)
    nx, _, nz = pos(N); bord = ~dedans(ring, nx, nz) # les arbres de la promenade sont hors de la ceinture : ils ne changent pas
    dc = np.min(np.hypot(ext.view(np.uint16)[:, 0][None, :] * .1875 - 6144 - nx[bord][:, None], ext.view(np.uint16)[:, 2][None, :] * .1875 - 6144 - nz[bord][:, None]), 1) if bord.any() else np.zeros(0); garde = ~bord; garde[np.nonzero(bord)[0][dc > .3]] = True
    print('arbres : %d gardés, %d en ville (avant %d)' % (len(ext), garde.sum(), len(A) - len(ext))); A = ecrire_arbres(np.concatenate([ext, N[garde]])); x0, z0 = ring.min(0) - 40; x1, z1 = ring.max(0) + 40; print('ombre des feuillages, écart moyen %.1f' % canopee(A, (x0, x1, z0, z1)))
    r = np.frombuffer(open(B + 'lamps_road.f32', 'rb').read(), np.float32).reshape(-1, 4); c = np.frombuffer(open(B + 'lamps_city.f32', 'rb').read(), np.float32).reshape(-1, 4)[len(r):]; V = np.frombuffer(lit(W + 'lamps.bin'), np.float32).reshape(-1, 4)
    deb, nb = len(r), av['ville']; L = np.concatenate([V[:deb], c, V[deb + nb:]]); open(W + 'lamps.bin', 'wb').write(L.astype(np.float32).tobytes()); print('lampes :', len(V), '→', len(L))
    zone = (int((x0 + 6104) // 4), int((x1 + 6184) // 4), int((z0 + 6104) // 4), int((z1 + 6184) // 4)); s = np.s_[zone[2]:zone[3], zone[0]:zone[1]]; I = np.array(Image.open(io.BytesIO(lit(W + 'lampmap.png')))); old = (I[s][..., :3] / 255.) ** 2 * 2
    C0, H0, P0 = lumiere(V, av['lueurs'], zone); C1, H1, P1 = lumiere(L, json.load(open(B + 'glow.json')), zone); enc = lambda C: np.clip(np.sqrt(C / 2) * 255, 0, 255); reste = np.where(np.abs(enc(C0) - I[s][..., :3]) > 4, np.maximum(old - C0, 0), 0); C1 = C1 + reste; print('lumière : écart de la méthode %.2f, lueurs des monuments gardées %d points' % (np.abs(enc(C0) - I[s][..., :3]).mean(), (reste.max(-1) > 0).sum()))
    a = np.where(P1 > 0, np.clip((H1 / np.maximum(P1, 1e-9) + 310) / 1600 * 255 + .5, 0, 255), 0).astype(np.uint8); J = I.copy(); J[s][..., :3] = enc(C1).astype(np.uint8)
    for _ in range(2): q = np.pad(a, 1); a = np.where(a > 0, a, np.maximum.reduce([q[1:-1, :-2], q[1:-1, 2:], q[:-2, 1:-1], q[2:, 1:-1]]))
    J[s][..., 3] = np.where(a > 0, a, I[s][..., 3]); Image.fromarray(J).save(W + 'lampmap.png')
