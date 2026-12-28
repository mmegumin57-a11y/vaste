# Peau des voitures de circulation : vues orthographiques (côté, avant, arrière, dessus) de la voiture détaillée, projetées sur les versions légères t_ et u2_.
# python tools/vehicles/peaux.py [aurion ...] (sans nom : toutes)  ->  game/assets/models/peaux.png (4 x 4 cases de 512 x 256) + peaux.json
# R = peinture x ombre, V = gris (racine) x ombre, B = feux, A = brillance
import numpy as np, struct, json, re, os, sys, time
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); D = R + '/game/assets/models/'; V = json.load(open(D + 'vehicules.json', encoding='utf8')); cat = open(R + '/game/scripts/catalogue.gd', encoding='utf8').read()
ids = sorted(f[2:-5] for f in os.listdir(D) if f.startswith('t_') and f.endswith('.vmsh'))
def lire(n):
    b = open(D + n + '.vmsh', 'rb').read(); ns = struct.unpack_from('<I', b, 4)[0]; o = 8; S = []
    for _ in range(ns):
        nm = b[o:o + 32].split(b'\0')[0].decode(); nv, ni, fl = struct.unpack_from('<III', b, o + 32); o += 44; v = np.frombuffer(b, np.float32, nv * 3, o).reshape(-1, 3); o += nv * 12 + nv * 12 + nv * 8 + (nv * 8 if fl & 1 else 0); c = np.frombuffer(b, np.uint8, nv * 4, o).reshape(-1, 4); o += nv * 4; f = np.frombuffer(b, np.uint32, ni, o).reshape(-1, 3); o += ni * 4; S.append((nm, v, c, f))
    return S
#        gris, feux, brillance
T = np.zeros((32, 3)); T[:] = (.03, 0, .3); T[[2, 25]] = (.012, 0, .92); T[6] = (.012, 0, 1); T[[3, 14]] = (.022, 0, .08); T[[4, 5]] = (.48, 0, .7); T[7] = (.6, 1, .9); T[8] = (.10, 1, .85); T[9] = (.25, .55, .8); T[[15, 23]] = (.55, 0, .3)
def lin(h): c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); return float((c ** 2.2).mean())
K = 3; atlas = np.zeros((1024, 2048, 4), np.float32); J = {}
SEULS = sys.argv[1:]
if SEULS: atlas = np.asarray(Image.open(D + 'peaux.png').convert('RGBA'), np.float32) / 255; J = json.load(open(D + 'peaux.json')) # les autres cases restent telles quelles
def vue(p, val, W, H): # p : u, v (0..1), profondeur ; triangles (n, 3, 3)
    W2, H2 = W * K, H * K; q = p.copy(); q[:, :, 0] *= W2; q[:, :, 1] *= H2; e = np.max([np.hypot(*(q[:, a, :2] - q[:, b, :2]).T) for a, b in ((0, 1), (1, 2), (2, 0))], axis=0); n = np.clip(np.ceil(e * 1.5).astype(int) + 1, 1, 900); X, Z, I = [], [], []
    for k in np.unique(n):
        g = np.nonzero(n == k)[0]; a, b = np.meshgrid(np.arange(k + 1), np.arange(k + 1)); m = a + b <= k; a = a[m] / k; b = b[m] / k; w = np.stack([1 - a - b, a, b], 1).astype(np.float32); s = np.einsum('ij,njk->nik', w, q[g].astype(np.float32)).reshape(-1, 3); X.append(np.clip(s[:, 0].astype(int), 0, W2 - 1) + np.clip(s[:, 1].astype(int), 0, H2 - 1) * W2); Z.append(s[:, 2]); I.append(np.repeat(g, len(w)))
    X = np.concatenate(X); Z = np.concatenate(Z); I = np.concatenate(I); o = np.argsort(Z, kind='stable'); im = np.zeros((W2 * H2, 5), np.float32); im[X[o], :4] = val[I[o]]; im[X[o], 4] = 1; im = im.reshape(H, K, W, K, 5).sum((1, 3)); a = im[:, :, 4:]; c = np.where(a > 0, im[:, :, :4] / np.maximum(a, 1e-6), 0); ok = a[:, :, 0] > 0
    for _ in range(64): # bouche les vides avec les couleurs voisines
        if ok.all(): break
        s = np.zeros_like(c); t = np.zeros(ok.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): m = np.roll(ok, (dy, dx), (0, 1)); s += np.roll(c, (dy, dx), (0, 1)) * m[:, :, None]; t += m
        n_ = ~ok & (t > 0); c[n_] = s[n_] / t[n_][:, None]; ok = ok | n_
    return c
def case(i, vid): # chaque voiture remplit sa propre case
    t0 = time.time(); P, C = [], []; m2 = re.search(r'"%s": \[(.*?)\],?\n' % vid, cat); c2 = re.findall(r'"([0-9a-f]{6})"', m2.group(1))[1] if m2 and len(re.findall(r'"([0-9a-f]{6})"', m2.group(1))) > 1 else '101010'
    def ajoute(S, M, off):
        for nm, v, c, f in S:
            m = c[:, 3] // 8; mf = m[f[:, 0]] if nm != 'verre' else np.full(len(f), 6); g = ~np.isin(mf, (10, 11, 18, 26, 12, 13, 27, 29)); f = f[g]; mf = mf[g]; ao = c[:, 0][f].mean(1) / 255.; t = T[mf]; val = np.zeros((len(f), 4), np.float32); pe = mf == 0; val[:, 0] = np.where(pe, ao, 0); gr = np.where(mf == 1, lin(c2), t[:, 0]); val[:, 1] = np.where(pe, 0, np.sqrt(gr * ao)); val[:, 2] = t[:, 1]; val[:, 3] = np.where(mf <= 1, .6, t[:, 2]); P.append((v @ M.T + off)[f]); C.append(val)
    ajoute(lire('v_' + vid), np.eye(3), np.zeros(3)); Y = np.diag([-1., 1., -1.])
    for w in V[vid].get('roues', []): ajoute(lire(w['m']), Y if w['p'][0] < -.01 else np.eye(3), np.array(w['p']))
    p = np.concatenate(P).astype(np.float64); c = np.concatenate(C); a = p.reshape(-1, 3).min(0); b = p.reshape(-1, 3).max(0); q = (p - a) / (b - a); x, y, z = q[:, :, 0], q[:, :, 1], q[:, :, 2]; cx, cy = (i % 4) * 512, (i // 4) * 256
    atlas[cy:cy + 128, cx:cx + 512] = vue(np.stack([z, 1 - y, x], 2), c, 512, 128); atlas[cy + 128:cy + 256, cx:cx + 128] = vue(np.stack([x, 1 - y, -z], 2), c, 128, 128); atlas[cy + 128:cy + 256, cx + 128:cx + 256] = vue(np.stack([x, 1 - y, z], 2), c, 128, 128); atlas[cy + 128:cy + 256, cx + 256:cx + 512] = vue(np.stack([z, x, y], 2), c, 256, 128)
    J[vid] = [i] + [round(float(k), 4) for k in (*a, *b)]; print(vid, len(p), '%.1fs' % (time.time() - t0))
from concurrent.futures import ThreadPoolExecutor
with ThreadPoolExecutor(4) as F_: list(F_.map(lambda q: case(*q), [(i, v_) for i, v_ in enumerate(ids) if not SEULS or v_ in SEULS]))
J = {k: J[k] for k in sorted(J)}
Image.fromarray(np.clip(atlas * 255 + .5, 0, 255).astype(np.uint8), 'RGBA').save(D + 'peaux.png'); json.dump(J, open(D + 'peaux.json', 'w'))
v = atlas.copy(); g = v[:, :, 1:2] ** 2; ap = np.concatenate([v[:, :, :1] * .45 + g + v[:, :, 2:3], v[:, :, :1] * .06 + g + v[:, :, 2:3] * .6, v[:, :, :1] * .05 + g], 2); Image.fromarray((np.clip(ap, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(R + '/build/peaux_vue.jpg', quality=90)
