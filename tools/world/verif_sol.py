# Vérifie qu'aucune chaussée n'est recouverte par le relief ou par une autre route, et qu'aucune marche ne coupe la voie. python tools/world/verif_sol.py
import json, math, numpy as np, os
R0 = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'build', 'world')
R = json.load(open(os.path.join(R0, 'roads_final.json'))); G = np.fromfile(os.path.join(R0, 'hfinal.f32'), np.float32).reshape(6144, 6144)
def H(x, z):
    u = (x + 6144) / 2; v = (z + 6144) / 2; i = int(u); j = int(v); a = u - i; b = v - j
    return float((G[j, i] * (1 - a) + G[j, i + 1] * a) * (1 - b) + (G[j + 1, i] * (1 - a) + G[j + 1, i + 1] * a) * b)
cel = {}
for r in R:
    P = r['p']
    for k in range(len(P) - 1): cel.setdefault((int(P[k][0] // 24), int(P[k][2] // 24)), []).append((r['id'], P[k], P[k + 1], r['w']))
mal = {}
for r in R:
    P = r['p']; hw = r['w'] / 2
    for k in range(1, len(P) - 1):
        x, y, z, kd = P[k]
        if kd == 'tunnel': continue
        dx = P[k + 1][0] - P[k - 1][0]; dz = P[k + 1][2] - P[k - 1][2]; l = math.hypot(dx, dz) or 1; rx, rz = -dz / l, dx / l
        for u in (-hw + .4, 0, hw - .4):
            px, pz = x + rx * u, z + rz * u; t = H(px, pz) - y
            if t > .12 and not (kd and t > 8): mal.setdefault((r['id'], 'relief'), []).append((k, round(px), round(pz), round(t, 2)))
            for i in range(-1, 2):
                for j in range(-1, 2):
                    for (id2, a, b, w2) in cel.get((int(px // 24) + i, int(pz // 24) + j), []):
                        if id2 == r['id']: continue
                        ex, ez = b[0] - a[0], b[2] - a[2]; L2 = ex * ex + ez * ez or 1; tt = min(1, max(0, ((px - a[0]) * ex + (pz - a[2]) * ez) / L2)); d = math.hypot(px - a[0] - ex * tt, pz - a[2] - ez * tt); y2 = a[1] + (b[1] - a[1]) * tt - y
                        if d < w2 / 2 + 1 and .14 < abs(y2) < 5.6: mal.setdefault((r['id'], 'marche avec ' + id2), []).append((k, round(px), round(pz), round(y2, 2)))
for (a, b), L in sorted(mal.items()):
    g = []; 
    for q in L:
        if g and q[0] - g[-1][-1][0] <= 3: g[-1].append(q)
        else: g.append([q])
    for q in g: m = max(q, key=lambda v: abs(v[3])); print(f'{a:14s} {b:28s} nœuds {q[0][0]}-{q[-1][0]}  pire {m[3]:+.2f} m en {m[1]},{m[2]}')
if not mal: print('chaussées dégagées')
