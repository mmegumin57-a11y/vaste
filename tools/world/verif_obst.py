# Cherche tout ce qui dépasse sur les chaussées (collisions des ouvrages, de la ville, des monuments et du terrain). Lancer : PYTHONIOENCODING=utf8 python tools/world/verif_obst.py [route…]
import sys, os; sys.path.insert(0, 'tools/world'); from paquets import NEUFS
import json, math, sys, os, struct
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'
CEL = 32; B = {}; NOM = ['infra', 'voies', 'ville', 'monuments', 'decors', 'v3', 'v3n', 'v3o', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS]; tri = []; org = []
for q, f in enumerate(NOM):
    b = open(W + f + '.vpak', 'rb').read()
    for i in range(struct.unpack_from('<I', b, 4)[0]):
        id_, cx, cz, n, vo, io, y0, y1, sz = struct.unpack_from('<IiiIIIffI', b, 8 + i * 36)
        if id_ == 3: t = np.frombuffer(b, '<f4', n * 3, io).reshape(-1, 3, 3).copy(); tri.append(t); org.append(np.full(len(t), q))
T = np.concatenate(tri); O = np.concatenate(org); print('triangles', len(T), 'x', T[:, :, 0].min(), T[:, :, 0].max())
lo = np.floor(T[:, :, [0, 2]].min(1) / CEL).astype(int); hi = np.floor(T[:, :, [0, 2]].max(1) / CEL).astype(int)
for d in range(0, 12):
    for e in range(0, 12):
        m = np.nonzero((lo[:, 0] + d <= hi[:, 0]) & (lo[:, 1] + e <= hi[:, 1]))[0]
        if len(m): 
            k = (lo[m, 0] + d) * 6144 + lo[m, 1] + e; o = np.argsort(k); k = k[o]; m = m[o]; u, s = np.unique(k, return_index=True)
            for a, p, q in zip(u, s, list(s[1:]) + [len(m)]): B.setdefault(int(a), []).append(m[p:q])
B = {k: np.unique(np.concatenate(v)) for k, v in B.items()}
R = json.load(open(W + 'roads.json', encoding='utf8'))
if 'traces' in sys.argv: # pistes de ski et courses au sol, au lieu des routes : rien ne doit être bâti dessus
    sys.argv.remove('traces'); C_ = json.load(open(W + 'courses.json', encoding='utf8')); R = [{'id': 'course ' + k, 't': 'dirt', 'w': 4, 'p': [[v / 100 for v in c['p'][i:i + 3]] for i in range(0, len(c['p']), 3)]} for k, c in C_.items() if k not in ('regate', 'ciel', 'canyon')]
    R += [{'id': 'piste ' + k, 't': 'dirt', 'w': 20, 'p': v['p']} for k, v in json.load(open(W + 'monuments.json', encoding='utf8'))['pistes'].items()] if isinstance(next(iter(json.load(open(W + 'monuments.json', encoding='utf8'))['pistes'].values())), dict) else [{'id': 'piste ' + k, 't': 'dirt', 'w': 20, 'p': v} for k, v in json.load(open(W + 'monuments.json', encoding='utf8'))['pistes'].items()]
res = []; vide = []
for r in R:
    if len(sys.argv) > 1 and r['id'] not in sys.argv[1:]: continue
    p = np.array([q[:3] for q in r['p']], float); s = np.r_[0, np.cumsum(np.hypot(np.diff(p[:, 0]), np.diff(p[:, 2])))]; S = np.arange(1, s[-1], 1.5); C = np.stack([np.interp(S, s, p[:, i]) for i in range(3)], 1); D = np.gradient(C, axis=0); D /= np.hypot(D[:, 0], D[:, 2])[:, None]; hw = r['w'] / 2 - .5; L = np.linspace(-hw, hw, int(hw * 2 / .7) + 1)
    X = C[:, None, 0] - D[:, None, 2] * L; Z = C[:, None, 2] + D[:, None, 0] * L; Y = np.repeat(C[:, 1:2], len(L), 1); X, Y, Z = X.ravel(), Y.ravel(), Z.ravel(); K = np.floor(X / CEL).astype(int) * 6144 + np.floor(Z / CEL).astype(int); best = np.full(len(X), -9.); qui = np.full(len(X), -1); H = 2.2
    for k in np.unique(K):
        m = B.get(int(k)); j = np.nonzero(K == k)[0]
        if m is None: continue
        t = T[m]; y0, y1 = Y[j].min() - 1, Y[j].max() + H; g = (t[:, :, 1].max(1) > y0) & (t[:, :, 1].min(1) < y1); t = t[g]; mm = m[g]; a, b_, c = t[:, 0], t[:, 1], t[:, 2]; d = (b_[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b_[:, 0]) * (a[:, 2] - c[:, 2]); ok = np.abs(d) > 1e-5; a, b_, c, d, mm = a[ok], b_[ok], c[ok], d[ok], mm[ok]
        if not len(mm): continue
        for q in range(0, len(j), 400):
            jj = j[q:q + 400]; x = X[jj][:, None]; z = Z[jj][:, None]; u = ((b_[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b_[:, 0]) * (z - c[:, 2])) / d; v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / d; h = u * a[:, 1] + v * b_[:, 1] + (1 - u - v) * c[:, 1] - Y[jj][:, None]; h = np.where((u >= 0) & (v >= 0) & (u + v <= 1) & (h < H), h, -9.); f = h.argmax(1); best[jj] = h[np.arange(len(jj)), f]; qui[jj] = O[mm[f]] if len(mm) else -1
    bad = np.nonzero(best > .22)[0]; no = np.nonzero(best < -.6)[0]; G = {}
    for i in bad: G.setdefault(int(i // len(L)) // 8, []).append(i)
    for q, i in G.items(): i = np.array(i); w = i[best[i].argmax()]; res.append((r['id'], round(float(S[w // len(L)])), len(i), round(float(best[w]), 2), round(float(L[w % len(L)]), 1), NOM[qui[w]], [round(float(v), 1) for v in (X[w], Y[w], Z[w])]))
    G = {}
    for i in no: G.setdefault(int(i // len(L)) // 8, []).append(i)
    vide += [(r['id'], round(float(S[v[0] // len(L)])), len(v)) for v in G.values()]
print('OBSTACLES', len(res)); [print('  %-14s s=%-6d %3d points  h %.2f  écart %+.1f  %-9s %s' % q) for q in res[:int(os.environ.get('N', 60))]]; T_ = {r['id']: r['t'] for r in R}; vide = [v for v in vide if T_[v[0]] != 'dirt']; print('TROUS hors pistes de terre', len(vide), vide[:20])
