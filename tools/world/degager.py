# Garantit que le terrain ne dépasse jamais la chaussée (culées de pont, bosses). python tools/world/degager.py [ecrire] : corrige build/v4/monde/hfinal.f32
import json, sys, os, numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); B = os.environ.get('MONDE', 'build/v4/monde') + '/'; N = 6144; F = np.fromfile(B + 'hfinal.f32', np.float32).reshape(N, N); R = json.load(open(B + 'roads_final.json', encoding='utf8')); G = F.copy(); tot = 0
def bil(x, z):
    a, b = (x + 6144) / 2, (z + 6144) / 2; i, j = a.astype(int), b.astype(int); u, v = a - i, b - j; g = lambda q, p: F[np.clip(q, 0, N - 1), np.clip(p, 0, N - 1)]; return (g(j, i) * (1 - u) + g(j, i + 1) * u) * (1 - v) + (g(j + 1, i) * (1 - u) + g(j + 1, i + 1) * u) * v
for r in R:
    P = np.array([q[:3] for q in r['p']], float); K = [q[3] if len(q) > 3 else '' for q in r['p']]; hw = r['w'] / 2; S, C = [], []
    for i in range(len(P) - 1):
        L = np.linalg.norm(P[i + 1] - P[i]); n = max(1, int(np.ceil(L)))
        if all(k == 'tunnel' for k in K[max(0, i - 1):i + 3]): continue # dedans : rien ; les premiers mètres de l'entrée, si
        for t in np.arange(n) / n: S.append(P[i] * (1 - t) + P[i + 1] * t); C.append(K[i])
    S = np.array(S); T = np.gradient(S[:, [0, 2]], axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9; D = np.max([bil(S[:, 0] - T[:, 1] * o, S[:, 2] + T[:, 0] * o) - S[:, 1] for o in np.linspace(-hw, hw, 7)], axis=0); bad = D > -.12
    if bad.any():
        k = [i for i in np.nonzero(bad)[0] if i == 0 or not bad[i - 1]]; print(r['id'], 'endroits', len(k), 'mètres', int(bad.sum()), 'max +%.2f' % D.max(), [(int(S[i, 0]), int(S[i, 2]), C[i], round(float(D[i:i + 40].max()), 2)) for i in k[:7]])
    pt = np.array([c not in ('', 'slot', 'great', 'arch') for c in C]); dt = np.array([np.linalg.norm(P[[i for i, k in enumerate(K) if k == 'tunnel']] - q, axis=1).min() if 'tunnel' in K else 99. for q in S]); ok = (dt > 14.) | (D < 1.)
    if r['t'] == 'dirt': # le terrain est la piste elle-même : seuls les points dont le bout de tracé le plus proche est un pont descendent, juste sous le tablier
        Q = {}
        for q in np.nonzero(ok & pt)[0]:
            i0, j0 = int((S[q, 0] - hw - 1.4 + 6144) // 2), int((S[q, 2] - hw - 1.4 + 6144) // 2); n_ = int((2 * hw + 2.8) // 2) + 2
            for i in range(i0, i0 + n_):
                for j in range(j0, j0 + n_):
                    d = (S[q, 0] - i * 2 + 6144) ** 2 + (S[q, 2] - j * 2 + 6144) ** 2
                    if d < Q.get((i, j), (1e9,))[0] and d < (hw + 2.2) ** 2: Q[i, j] = (d, q)
        for (i, j), (d, q) in Q.items():
            a, b = max(0, q - 9), min(len(S), q + 10); e = (S[a:b, 0] - i * 2 + 6144) ** 2 + (S[a:b, 2] - j * 2 + 6144) ** 2; k = a + int(e.argmin())
            if pt[k] and 0 <= i < N and 0 <= j < N: G[j, i] = min(G[j, i], S[k, 1] - .10)
        continue
    for o in np.linspace(-hw - 1.4, hw + 1.4, int(hw * 2) + 5): # abaisse les nœuds sous toute la largeur
        x, z = S[:, 0] - T[:, 1] * o, S[:, 2] + T[:, 0] * o; i, j = np.floor((x + 6144) / 2).astype(int), np.floor((z + 6144) / 2).astype(int); piste = r['t'] == 'dirt'; g = ok & (pt | (abs(o) <= hw + .5) & (not piste)); lim = (S[:, 1] - np.where(pt, .10 if piste else 1.70, .16)).astype(np.float32) # piste : le terrain est la chaussée, sauf sous ses ponts
        for di in (0, 1):
            for dj in (0, 1): m = g & (i + di < N) & (j + dj < N) & (i >= 0) & (j >= 0); np.minimum.at(G, (j[m] + dj, i[m] + di), lim[m])
print('noeuds abaissés', int((G < F - .01).sum()), 'baisse max %.2f m' % float((F - G).max()))
if 'ecrire' in sys.argv: G.tofile(B + 'hfinal.f32')
