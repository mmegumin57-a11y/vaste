# Contrôle complet des routes : eau sur la chaussée, routes superposées, sol qui dépasse, chaussée dans le vide, marches. Lancer : PYTHONIOENCODING=utf8 python tools/world/verif_carte.py [route…]
# Mesure les données livrées (game/assets/world), telles que le jeu les lit. Détail complet dans build/audit/routes.json.
import json, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'
R = json.load(open(W + 'roads.json', encoding='utf8')); IX = {r['id']: r for r in R}
T = np.frombuffer(open(W + 'height_hi.bin', 'rb').read(), np.uint16).reshape(6144, 6144) / 65535 * 1600 - 310
LAC = np.frombuffer(open(W + 'lake.bin', 'rb').read(), np.uint8).reshape(768, 768); RIV = np.array(json.load(open(W + 'river.json'))['p'])
def sol(x, z):
    u, v = np.clip((x + 6144) / 2, 0, 6142.9), np.clip((z + 6144) / 2, 0, 6142.9); i, j = u.astype(int), v.astype(int); u, v = u - i, v - j
    return (T[j, i] * (1 - u) + T[j, i + 1] * u) * (1 - v) + (T[j + 1, i] * (1 - u) + T[j + 1, i + 1] * u) * v
def eau(x, z): i, j = np.clip(((x + 6144) / 16).astype(int), 0, 767), np.clip(((z + 6144) / 16).astype(int), 0, 767); return np.where(LAC[j, i] > 0, 26., 0.)
def trace(r, pas=1.):
    P = np.array([q[:3] for q in r['p']], float); K = [q[3] if len(q) > 3 else '' for q in r['p']]; s = np.r_[0, np.cumsum(np.hypot(np.diff(P[:, 0]), np.diff(P[:, 2])))]; S = np.arange(.5, s[-1], pas); C = np.stack([np.interp(S, s, P[:, i]) for i in range(3)], 1); D = np.gradient(C[:, [0, 2]], axis=0); D /= np.hypot(D[:, 0], D[:, 1])[:, None] + 1e-9; k = np.array(K, object)[np.clip(np.searchsorted(s, S) - 1, 0, len(K) - 1)]
    return S, C, D, k
def suites(m, trou=6): # morceaux continus d'une liste de vrais/faux
    i = np.nonzero(m)[0]; return [] if not len(i) else np.split(i, np.nonzero(np.diff(i) > trou)[0] + 1)
SEG = [(r['id'], np.array([q[:3] for q in r['p']], float), [q[3] if len(q) > 3 else '' for q in r['p']], r['w']) for r in R]
def voisines(rid, x, z): # pour chaque autre route : distance au bord, altitude, direction au point le plus proche
    for q, P, K, w in SEG:
        if q == rid or P[:, 0].min() > x.max() + 20 or P[:, 0].max() < x.min() - 20 or P[:, 2].min() > z.max() + 20 or P[:, 2].max() < z.min() - 20: continue
        E = np.full(len(x), 1e9); Y = np.zeros(len(x)); DX = np.zeros((len(x), 2)); KK = np.zeros(len(x), int)
        for i in range(len(P) - 1):
            a, b = P[i], P[i + 1]; m = np.nonzero((x > min(a[0], b[0]) - 20) & (x < max(a[0], b[0]) + 20) & (z > min(a[2], b[2]) - 20) & (z < max(a[2], b[2]) + 20))[0]
            if not len(m): continue
            d = b - a; L = d[0] ** 2 + d[2] ** 2 or 1; t = np.clip(((x[m] - a[0]) * d[0] + (z[m] - a[2]) * d[2]) / L, 0, 1); e = np.hypot(x[m] - a[0] - d[0] * t, z[m] - a[2] - d[2] * t) - w / 2; g = e < E[m]; E[m[g]] = e[g]; Y[m[g]] = (a[1] + d[1] * t)[g]; DX[m[g]] = d[[0, 2]] / L ** .5; KK[m[g]] = i
        yield q, E, Y, DX, np.array(K, object)[KK]
if __name__ == '__main__':
    B = []; add = lambda quoi, r, S, C, i, v, **o: B.append(dict(quoi=quoi, route=r['id'], s=[int(S[i[0]]), int(S[i[-1]])], v=round(float(v), 2), en=[round(float(q), 1) for q in C[i[len(i) // 2]]], **o))
    for r in R:
        if len(sys.argv) > 1 and r['id'] not in sys.argv[1:]: continue
        S, C, D, k = trace(r); hw = r['w'] / 2; U = np.linspace(-hw, hw, 9); X = C[:, :1] - D[:, 1:] * U; Z = C[:, 2:] + D[:, :1] * U; Y = C[:, 1:2]; tun = k == 'tunnel'; st = np.isin(k, ['bridge', 'causeway', 'suspension', 'ramp', 'arch', 'great'])
        e = (Y - eau(X, Z)).min(1)
        for i in suites(e < .25): add('eau', r, S, C, i, e[i].min())
        for i in suites((Y - sol(X, Z)).min(1) < -.03 if r['t'] != 'dirt' else (Y - sol(X, Z)).min(1) < -.6):
            i = i[~tun[i]]
            if len(i): add('sol dessus', r, S, C, i, (Y - sol(X, Z))[i].min())
        bx = np.concatenate([C[:, :1] - D[:, 1:] * u for u in (-hw - .6, hw + .6)], 1); bz = np.concatenate([C[:, 2:] + D[:, :1] * u for u in (-hw - .6, hw + .6)], 1); v = (Y - sol(bx, bz)).max(1)
        for i in suites((v > .55) & ~st & ~tun): add('vide au bord', r, S, C, i, v[i].max())
        p = np.gradient(C[:, 1]); 
        for i in suites(np.abs(np.gradient(p)) > .025, 3): add('cassure', r, S, C, i, np.abs(np.gradient(p))[i].max() * 100)
        for q, E, YQ, DQ, KQ in voisines(r['id'], X.ravel(), Z.ravel()):
            E = E.reshape(X.shape); YQ = YQ.reshape(X.shape); d = YQ - Y; ang = np.abs((DQ.reshape(*X.shape, 2)[:, 4] * D).sum(1)); on = (E < -.05) & (np.abs(d) < 4.6)
            for i in suites(on.any(1)):
                mx = np.where(on[i], np.abs(d[i]), 0).max(); par = int((ang[i] > .9).sum())
                if mx > .12: add('marche', r, S, C, i, mx, avec=q)
                if par > 30 and r['id'] < q: add('superposées', r, S, C, i, par, avec=q)
    os.makedirs('build/audit', exist_ok=True); json.dump(B, open('build/audit/routes.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0)
    for q in ('eau', 'sol dessus', 'vide au bord', 'cassure', 'marche', 'superposées'):
        L = sorted((b for b in B if b['quoi'] == q), key=lambda b: -abs(b['v'])); print(f'== {q} : {len(L)}')
        for b in L[:int(os.environ.get('N', 25))]: print('  %-13s %5d-%-5d %7.2f  %s %s' % (b['route'], *b['s'], b['v'], b['en'], b.get('avec', '')))
