# Contrôle des routes : rayons, pentes, tranchées et raccords. python tools/world/verif_routes.py [fichier]
import json, math, sys, os, numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
f = sys.argv[1] if len(sys.argv) > 1 else 'build/v4/monde/roads.json'; R = json.load(open(f, encoding='utf8')); H = np.fromfile('build/v4/monde/h2048.f32', np.float32).reshape(3072, 3072)
def h(x, z): return float(H[int(np.clip((z + 6144) / 4, 0, 3071)), int(np.clip((x + 6144) / 4, 0, 3071))])
A = {r['id']: np.array([q[:3] for q in r['p']]) for r in R}
for r in R:
    p = A[r['id']]; k = [q[3] if len(q) > 3 else '' for q in r['p']]; ser = []
    for i in range(2, len(p) - 2):
        a, b, c = p[i - 2][[0, 2]], p[i][[0, 2]], p[i + 2][[0, 2]]; s = abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])); rr = 1e9 if s < 1e-6 else math.dist(a, b) * math.dist(b, c) * math.dist(a, c) / (2 * s)
        if rr < (60 if r['t'] == 'hwy' else 8.4 if r['t'] == 'dirt' else 11.8): ser.append((round(rr, 1), i, [round(v) for v in b], k[i]))
    dh = np.array([h(q[0], q[2]) - q[1] for q in p]); libre = np.array([not t for t in k]); L = np.linalg.norm(np.diff(p, axis=0), axis=1).sum(); ti = dh * libre
    ends = []
    for e in (p[0], p[-1]): d = min(((np.linalg.norm(A[o] - e, axis=1).min(), o) for o in A if o != r['id'])); ends.append(f"{d[1]} {d[0]:.1f}")
    print(f"{r['id']:13s} {L:6.0f} m  tranchée max {ti.max():4.0f} m ({(ti > 12).mean() * 100:2.0f} % > 12 m)  remblai {-ti.min():3.0f} m  raccords {ends}  serrés {len(ser)} {ser[:3]}")
