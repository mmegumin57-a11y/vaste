"""Contrôle les portes d'immeuble et les piliers de vitrine de Port-Solane : rien ne doit se trouver devant une porte (1,3 m) ni dans un pilier. Lit reliefs.json (écrit par city.mjs) et tous les paquets.
python -W ignore tools/world/v3/portes.py [dossier] : ajoute les places prises à portes_prises.json ; relancer city.mjs, puis ce script, jusqu'à « 0 gêne »."""
import json, os, struct, sys
import numpy as np
D = sys.argv[1] if len(sys.argv) > 1 else 'build/ville_essai/'; W = 'game/assets/world/'; F = 'tools/world/v3/portes_prises.json'; P = []
for f in sorted(os.listdir(W)):
    if not f.endswith('.vpak'): continue
    v = f == 'ville.vpak'; b = open(D + 'o/ville.vpak' if v else W + f, 'rb').read()
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36); x, z = cx * sz - 6144, cz * sz - 6144
        if i == 3 or not ni or x > 1250 or x + sz < -450 or z > 3350 or z + sz < 1750 or lo > 8.4 or hi < 6.5: continue
        t = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3)[np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3)]; t = t[(t[..., 1].max(1) > 6.55) & (t[..., 1].min(1) < 8.3)]
        if not len(t): continue
        L = np.linalg.norm(t - np.roll(t, 1, 1), axis=2).max(1)
        for m, n in ((L < .5, 2), ((L >= .5) & (L < 3), 9), (L >= 3, 40)): # points semés sur chaque triangle, tous les 20 cm environ
            q = t[m]
            if len(q): u = np.array([(a / n, c / n) for a in range(n + 1) for c in range(n + 1 - a)]); p = (q[:, None, 0] + (q[:, None, 1] - q[:, None, 0]) * u[None, :, :1] + (q[:, None, 2] - q[:, None, 0]) * u[None, :, 1:]).reshape(-1, 3); p = p[(p[:, 1] > 6.55) & (p[:, 1] < 8.3)]; P.append(np.c_[p, np.full(len(p), v)].astype(np.float32))
P = np.concatenate(P); c = np.floor(P[:, 0] / 4).astype(int) * 10000 + np.floor(P[:, 2] / 4).astype(int); o = np.argsort(c); P, c = P[o], c[o]; pris = json.load(open(F)) if os.path.exists(F) else []; g = {'porte': 0, 'pilier': 0}; n = dict(g)
for nom, x, z, dx, dz, w in json.load(open(D + 'w/reliefs.json')):
    n[nom] += 1; q = [P[np.searchsorted(c, k):np.searchsorted(c, k, 'right')] for a in (-1, 0, 1) for b_ in (-1, 0, 1) for k in [(int(np.floor(x / 4)) + a) * 10000 + int(np.floor(z / 4)) + b_]]; q = np.concatenate(q); u = (q[:, 0] - x) * dx + (q[:, 2] - z) * dz; d = (q[:, 0] - x) * dz - (q[:, 2] - z) * dx
    m = (np.abs(u) < w / 2 - .1) & (d > .45) & (d < 1.3) if nom == 'porte' else (np.abs(u) < w / 2) & (d > -.05) & (d < .2) & (q[:, 3] < .5)
    if m.any(): g[nom] += 1; pris.append([round(x, 2), round(z, 2)])
json.dump(pris, open(F, 'w'), separators=(',', ':')); print('portes %d (%d gênées), piliers %d (%d gênés) : %d gêne' % (n['porte'], g['porte'], n['pilier'], g['pilier'], sum(g.values())))
