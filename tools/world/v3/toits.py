# V3 : relève les toits plats et dégagés de Port-Solane dans ville.vpak → tools/world/v3/toits.json [[x, y, z, largeur en x, profondeur en z, 1 si une échelle y mène]]. Utilisé par solane.mjs. À relancer si les immeubles changent.
import json, struct
import numpy as np
X0, X1, Z0, Z1 = -700, 1500, 1500, 3500 # au pas de 1 m
b = open('game/assets/world/ville.vpak', 'rb').read(); T = []; ST = []
for k in range(struct.unpack_from('<I', b, 4)[0]):
    i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
    if i == 3 or not nv: continue
    p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); I = np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3); T.append(p[I]); ST.append(np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[I[:, 0], 0])
T = np.concatenate(T); ST = np.concatenate(ST); dec = np.zeros((Z1 - Z0, X1 - X0), np.float32); top = np.zeros((Z1 - Z0, X1 - X0), np.float32); plat = np.zeros_like(top)
n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); l = np.linalg.norm(n, axis=1) + 1e-9; h = np.abs(n[:, 1]) / l > .995; y = T[..., 1].max(1); g = y > 11; print(len(T), 'triangles')
def poser(A, t): # remplit chaque triangle vu de dessus
    lo = np.floor(t[..., [0, 2]].min(1)).astype(int) - [X0, Z0]; hi = np.ceil(t[..., [0, 2]].max(1)).astype(int) - [X0, Z0]
    for q, a, c in zip(t, lo, hi):
        a = np.maximum(a, 0); c = np.minimum(c, [X1 - X0 - 1, Z1 - Z0 - 1])
        if (c < a).any(): continue
        u, v = np.meshgrid(np.arange(a[0], c[0] + 1) + X0 + .5, np.arange(a[1], c[1] + 1) + Z0 + .5); e = [(q[(i + 1) % 3, 0] - q[i, 0]) * (v - q[i, 2]) - (q[(i + 1) % 3, 2] - q[i, 2]) * (u - q[i, 0]) for i in range(3)]; m = ((e[0] >= -.3) & (e[1] >= -.3) & (e[2] >= -.3)) | ((e[0] <= .3) & (e[1] <= .3) & (e[2] <= .3)); s = np.s_[a[1]:c[1] + 1, a[0]:c[0] + 1]; A[s] = np.where(m, np.maximum(A[s], q[:, 1].max()), A[s])
gr = g & h & (l > 24); poser(plat, T[gr]); poser(top, T[g & ~gr]); poser(dec, T[(y > 11) & h & np.isin(ST, [12, 13, 18, 23, 24])]); libre = (plat > 11) & (top < plat + .12) & (dec < plat - .5) # dec : piscines, jardins et terrasses déjà posés par city.mjs
EC = np.array([e['w'] for e in json.load(open('game/assets/decor/echelles.json'))]); pris = ~libre; R = []
for c in (22, 18, 14, 11, 9): # du plus grand au plus petit : carrés libres de même hauteur, élargis ensuite
    for j in range(0, top.shape[0] - c, 2):
        for i in range(0, top.shape[1] - c, 2):
            if pris[j, i] or pris[j + c - 1, i + c - 1] or pris[j:j + c, i:i + c].any(): continue
            y = plat[j, i]
            if np.ptp(plat[j:j + c, i:i + c]) > .1: continue
            a, b_, d, e = i, i + c, j, j + c; ok = lambda s: not pris[s].any() and np.ptp(np.r_[plat[s].ravel(), y]) < .1
            while b_ < top.shape[1] and b_ - a < 40 and ok(np.s_[d:e, b_:b_ + 1]): b_ += 1
            while a > 0 and b_ - a < 40 and ok(np.s_[d:e, a - 1:a]): a -= 1
            while e < top.shape[0] and e - d < 40 and ok(np.s_[e:e + 1, a:b_]): e += 1
            while d > 0 and e - d < 40 and ok(np.s_[d - 1:d, a:b_]): d -= 1
            pris[max(0, d - 1):e + 1, max(0, a - 1):b_ + 1] = True; x, z = (a + b_) / 2 + X0, (d + e) / 2 + Z0; R.append([x, round(float(y), 2), z, b_ - a, e - d, int(np.hypot(EC[:, 0] - x, EC[:, 2] - z).min() < 34)])
json.dump(R, open('tools/world/v3/toits.json', 'w'), separators=(',', ':')); A = np.array(R); print(len(R), 'toits,', int(A[:, 5].sum()), 'avec échelle ; hauteurs', np.percentile(A[:, 1], [5, 25, 50, 75, 95]).round(1).tolist())
