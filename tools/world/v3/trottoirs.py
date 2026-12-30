# V3 : relève les bandes libres des trottoirs de Port-Solane (ville.vpak, ville.json) → tools/world/v3/trottoirs.json [[x, z, dx, dz, profondeur côté façade, 1 si vitrine, 1 si bord de chaussée libre]].
# (dx, dz) : direction de la chaussée vers la façade. Les piétons marchent entre 1,3 et 3,3 m du bord : cette bande reste vide. Utilisé par solane.mjs. À relancer si la ville change.
import json, struct, sys
import numpy as np
X0, X1, Z0, Z1, Q = -400, 1400, 1600, 3400, 4 # 4 cases par mètre
b = open('game/assets/world/ville.vpak', 'rb').read(); mur = np.zeros(((Z1 - Z0) * Q, (X1 - X0) * Q), bool); obj = mur.copy(); vit = mur.copy(); dal = mur.copy() # dal : vrai dallage du trottoir
for k in range(struct.unpack_from('<I', b, 4)[0]):
    i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
    if i == 3 or not nv: continue
    p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); I = np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3); S = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[I[:, 0], 0]; T = p[I]; lo, hi = T[..., 1].min(1), T[..., 1].max(1); m = (hi > 6.55) & (lo < 8.6)
    for t in T[(S == 13) & (lo > 6.2) & (hi < 6.36)][:, :, [0, 2]]: # triangles de dallage, remplis case par case
        a, c = np.floor((t.min(0) - [X0, Z0]) * Q).astype(int), np.ceil((t.max(0) - [X0, Z0]) * Q).astype(int); a = np.maximum(a, 0); c = np.minimum(c, [dal.shape[1], dal.shape[0]])
        if (c <= a).any(): continue
        gx, gz = np.meshgrid((np.arange(a[0], c[0]) + .5) / Q + X0, (np.arange(a[1], c[1]) + .5) / Q + Z0); e = [(t[(k + 1) % 3][0] - t[k][0]) * (gz - t[k][1]) - (t[(k + 1) % 3][1] - t[k][1]) * (gx - t[k][0]) for k in range(3)]; dal[a[1]:c[1], a[0]:c[0]] |= (e[0] >= -.01) & (e[1] >= -.01) & (e[2] >= -.01) | (e[0] <= .01) & (e[1] <= .01) & (e[2] <= .01)
    for t, s in ((T[m], S[m]),):
        if not len(t): continue
        l = np.linalg.norm(t - t[:, [1, 2, 0]], axis=2).max(1); n = np.clip(np.ceil(l / .22).astype(int), 1, 90)
        for q in np.unique(n):
            u = np.array([(x, y) for x in range(q + 1) for y in range(q + 1 - x)]) / q; g = t[n == q]
            for c0 in range(0, len(g), 200):
                h = g[c0:c0 + 200]; c = h[:, :1] + (h[:, 1:2] - h[:, :1]) * u[None, :, :1] + (h[:, 2:] - h[:, :1]) * u[None, :, 1:]; ok = (c[..., 1] > 6.55) & (c[..., 1] < 8.6); iz = np.clip(((c[..., 2] - Z0) * Q).astype(int), 0, mur.shape[0] - 1)[ok]; ix = np.clip(((c[..., 0] - X0) * Q).astype(int), 0, mur.shape[1] - 1)[ok]; ss = np.repeat(s[n == q][c0:c0 + 200, None], len(u), 1)[ok]
                obj[iz, ix] = True; mur[iz[np.isin(ss, (7, 9, 8, 6, 19, 26, 20))], ix[np.isin(ss, (7, 9, 8, 6, 19, 26, 20))]] = True; vit[iz[ss == 9], ix[ss == 9]] = True
C = json.load(open('game/assets/world/ville.json', encoding='utf8')); A = np.array([[t[0], t[1]] for t in json.load(open('build/v4/monde/citytrees.json'))]); N = C['nodes']; E = C['edges']; R = []; D = []; BM = [] # BM : écart entre le bord calculé et le vrai bord
val = lambda M, x, z: M[np.clip(((z - Z0) * Q).astype(int), 0, M.shape[0] - 1), np.clip(((x - X0) * Q).astype(int), 0, M.shape[1] - 1)]
seg = np.array([[*N[a], *N[c], w] for a, c, w, *_ in E], float)
def route(x, z): # distance au bord de la chaussée la plus proche
    d = seg[:, 2:4] - seg[:, :2]; t = np.clip(((x - seg[:, 0]) * d[:, 0] + (z - seg[:, 1]) * d[:, 1]) / (d ** 2).sum(1), 0, 1); return np.hypot(x - seg[:, 0] - d[:, 0] * t, z - seg[:, 1] - d[:, 1] * t) - seg[:, 4] / 2
for a, c, w, *_ in E:
    p, q = np.array(N[a], float), np.array(N[c], float); L = np.hypot(*(q - p)); t = (q - p) / L
    for s in (1, -1):
        n = np.array([-t[1], t[0]]) * s
        for u in np.arange(16, L - 16, 1.5):
            o = p + t * u + n * w / 2; g = np.arange(-1, 3.5, .125); h = val(dal, o[0] + n[0] * g[:, None] + t[0] * np.array([-1.8, -.9, 0, .9, 1.8]), o[1] + n[1] * g[:, None] + t[1] * np.array([-1.8, -.9, 0, .9, 1.8])).all(1); BM.append(g[int(h.argmax())] if h.any() else np.nan)
            if not h.any() or not h[int(h.argmax()):int(h.argmax()) + 12].all(): continue # pas de vrai trottoir ici
            o = o + n * (g[int(h.argmax())] - .15); r = np.arange(.1, 9, .25); v = np.arange(-2.4, 2.5, .3); X = o[0] + n[0] * r[:, None] + t[0] * v[None]; Z = o[1] + n[1] * r[:, None] + t[1] * v[None]; f = val(mur, X, Z); ob = val(obj, X, Z).any(1); av = f.mean(1) > .5; j = int(np.argmax(av)) if av.any() else -1
            if j < 0: D.append(0); continue
            pf = r[j]; D.append(pf); lib = not ob[(r > 3.3) & (r < pf - .3)].any(); tr = np.hypot(A[:, 0] - o[0] - n[0], A[:, 1] - o[1] - n[1]).min() > 2.6; bord = not ob[r < 1.3].any() and tr
            if route(*(o + n * 1.5)).min() < .9: continue
            R.append([round(o[0], 2), round(o[1], 2), round(n[0], 3), round(n[1], 3), round(float(pf), 2) if lib else 0, int(val(vit, X[max(0, j - 1):j + 2], Z[max(0, j - 1):j + 2]).any()), int(bord)])
D = np.array(D); print(len(E), 'rues ;', len(R), 'places ; largeur des trottoirs', np.percentile(D[D > 0], [5, 25, 50, 75, 95]).round(1), 'sans façade', (D == 0).mean().round(2)); A_ = np.array(R); print('façade libre', int((A_[:, 4] > 4).sum()), 'vitrines', int(((A_[:, 4] > 4) & (A_[:, 5] > 0)).sum()), 'bord libre', int(A_[:, 6].sum())); print('bord réel, écart', np.nanpercentile(BM, [5, 25, 50, 75, 95]).round(2), 'sans dallage', np.isnan(BM).mean().round(2)); json.dump(R, open('tools/world/v3/trottoirs.json', 'w'), separators=(',', ':'))
