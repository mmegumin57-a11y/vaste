"""Plantes et rochers des terres nouvelles (terres.json), avec les mêmes règles que veg.mjs. Appelé par assembler.py (fin) ; rend des fiches de 12 octets comme trees.bin."""
import json
import numpy as np
from bruit import fbm, ss
SP = ['oak', 'oakb', 'birch', 'maple', 'mapleb', 'kapok', 'jungle', 'pin', 'acacia', 'spruce', 'spruceb', 'palm', 'palmb', 'cactus', 'cactusb', 'dead', 'rocka', 'rockb', 'rockc', 'galet']; I = {n: i for i, n in enumerate(SP)}
T = json.load(open('tools/world/v3/terres.json', encoding='utf8')); C = np.load('build/v4/terres.npy', allow_pickle=True).item() if __import__('os').path.exists('build/v4/terres.npy') else {}
def tirer(r, x, L): # espèce au hasard selon les poids (nombres ou tableaux)
    w = np.stack([np.broadcast_to(np.asarray(v, float), x.shape) for _, v in L]); c = np.cumsum(w, 0); k = (r.random(x.shape) * c[-1] > c).sum(0).clip(0, len(L) - 1); return np.array([I[n] for n, _ in L])[k]
def semer(G, RD, INTERDIT, LAC): # G : relief 6144 ; RD : distance aux routes ; INTERDIT : sols construits ; LAC : cases du lac (768)
    gz, gx = np.gradient(G, 2.); PENTE = np.hypot(gx, gz).astype(np.float32); del gx, gz; S = []; B = np.load('build/v4/bio.npy', allow_pickle=True).item(); TERRE = G[::2, ::2] > .8
    lire = lambda A, x, z, p: A[np.clip(((z + 6144) / p).astype(int), 0, A.shape[0] - 1), np.clip(((x + 6144) / p).astype(int), 0, A.shape[1] - 1)]
    for nom, t in T.items():
        if nom not in C: continue
        (j0, j1, i0, i1), cu = C[nom]; NEUF = np.zeros((3072, 3072), bool); k = B['t_' + nom][1][::2, ::2]; NEUF[j0 // 2:j0 // 2 + k.shape[0], i0 // 2:i0 // 2 + k.shape[1]] = k; NEUF &= TERRE; r = np.random.default_rng(t['graine']); f = lambda x, z, e, o, k: fbm(x / e, z / e, o, t['graine'] + 300 + k)
        for pas, roc in ((7.2, False), (21., True)):
            ax, az = np.arange(i0 * 2 - 6144, i1 * 2 - 6144, pas), np.arange(j0 * 2 - 6144, j1 * 2 - 6144, pas); x, z = [a.ravel() for a in np.meshgrid(ax, az)]; x = x + (r.random(x.shape) - .5) * pas * .92; z = z + (r.random(x.shape) - .5) * pas * .92
            x, z = np.clip(x, -6130, 6130), np.clip(z, -6130, 6130); k = lire(NEUF, x, z, 4) & ~lire(INTERDIT, x, z, 4) & (lire(RD, x, z, 4) > (3.8 if roc else 4.6)); x, z = x[k], z[k]; h = lire(G, x, z, 2); lac = lire(LAC, x, z, 16) > 0; wl = np.where(lac, h - 26, h); c = cu[np.clip(((z + 6144) / 4 - j0 / 2).astype(int), 0, cu.shape[0] - 1), np.clip(((x + 6144) / 4 - i0 / 2).astype(int), 0, cu.shape[1] - 1)]
            sl = lire(PENTE, x, z, 2); u = r.random(x.shape); v = r.random(x.shape); bois, bosq = f(x, z, 330, 4, 1), f(x, z, 95, 3, 7)
            if roc:
                p = (.045 + .26 * ss(.35, .8, sl) + .10 * (nom in ('cendre', 'sel')) + .12 * ss(5, 0, np.abs(wl))) * (.4 + 1.2 * ss(-.2, .25, f(x, z, 120, 3, 20))); p = np.where((wl < -.4) & (c < -6), 0, p)
                if nom == 'sel': q = t['plat']; p *= ss(1.0, 1.25, np.hypot((x - q['c'][0]) / q['r'][0], (z - q['c'][1]) / q['r'][1]))
                if nom == 'petales': p *= np.where(h < 60, .45, 1)
                e = np.minimum(.42 + 1.1 * v + v ** 5 * 3.4, (lire(RD, x, z, 4) - 1.2) / 2.2); k = (u < p) & (e > .4); s = np.where(nom in ('rizieres',) or lac, I['galet'], I['rocka']) if isinstance(lac, np.ndarray) else I['rocka']; sp = np.choose((r.random(x.shape) * 4).astype(int), [I['rocka'], I['rockb'], I['rockc'], 0]); sp = np.where(sp == 0, s, sp); y = h - .12
            else:
                if nom == 'cendre': # lichens et bois mort ; la vie revient sur les bords
                    p = np.where(h < 70, .16 * ss(.0, .3, bosq + .3 * bois) * ss(330, 60, c), .010); sp = tirer(r, x, [('dead', np.where(c > 150, 5, 1.)), ('pin', 1.6), ('oakb', .7)]); lim, m0, m1 = .7, .5, 1.15
                elif nom == 'petales':
                    val = ss(130, 60, h); p = np.where(val > .5, ss(-.10, .16, bois + .5 * bosq) * .46 + .05, ss(420, 250, h + 60 * bosq) * (.10 + .75 * ss(-.12, .16, bois + .3 * bosq))); a = tirer(r, x, [('maple', 5), ('mapleb', 5), ('pin', 2.6), ('birch', .5)]); sp = np.where(r.random(x.shape) < val, a, tirer(r, x, [('spruce', 5), ('spruceb', 4)])); lim, m0, m1 = .95, .62, 1.35
                elif nom == 'sel':
                    q = t['plat']; e = np.hypot((x - q['c'][0]) / q['r'][0], (z - q['c'][1]) / q['r'][1]); p = (.012 * ss(-.1, .3, bosq) + .004) * ss(1.05, 1.3, e); sp = tirer(r, x, [('cactus', 5), ('cactusb', 6), ('acacia', 2.2)]); lim, m0, m1 = .45, .6, 1.25
                elif nom == 'rizieres':
                    p = np.where(h > 60, .30, np.where(c < 130, .16 * ss(-.05, .25, bosq), .05 + .30 * ss(.10, .34, bois + .3 * bosq))); sp = np.where((c < 170) & (h < 40), tirer(r, x, [('palm', 5), ('palmb', 5)]), tirer(r, x, [('pin', 5), ('oakb', 1.4), ('maple', .8)])); lim, m0, m1 = 1.1, .6, 1.2
                elif nom == 'mangrove':
                    p = np.where(wl < 6, .30 + .34 * ss(-.1, .2, bosq), .66 + .2 * ss(-.1, .2, bosq)) * ss(10, 40, c); sp = tirer(r, x, [('jungle', 10), ('kapok', .8), ('palm', 1.6), ('palmb', 1.8)]); lim, m0, m1 = 1., .62, 1.3
                else:
                    p = ss(.04, .26, bois + .4 * bosq) * .42 * ss(40, 160, c) + .012; sp = tirer(r, x, [('birch', 3), ('oak', 1.6), ('pin', 1.8), ('spruceb', 1.)]); lim, m0, m1 = .8, .55, 1.1
                k = (u < p) & (sl < lim) & (wl > (.9 if nom == 'mangrove' else 1.6 if lac.any() and nom in ('petales', 'landes') else 2.4)); k &= ~((sp == I['kapok']) & (lire(RD, x, z, 4) < 9)); e = m0 + (m1 - m0) * v; y = h - .05 - sl * .35
            n = int(k.sum()); A = np.zeros((n, 12), np.uint8); U = A.view(np.uint16); U[:, 0] = np.round((x[k] + 6144) / .1875); U[:, 1] = np.clip(np.round((y[k] + 310) / 1600 * 65535), 0, 65535); U[:, 2] = np.round((z[k] + 6144) / .1875); A[:, 6] = sp[k]; A[:, 7] = np.clip(np.round(e[k] * 50), 1, 255); A[:, 8] = r.integers(0, 256, n); A[:, 9] = 0 if not roc else {'sel': 10, 'cendre': 12, 'mangrove': 11, 'rizieres': 11}.get(nom, 9); S.append(A)
        print('  semis', nom, len(S[-2]), 'plantes,', len(S[-1]), 'rochers')
    return np.concatenate(S) if S else np.zeros((0, 12), np.uint8)
