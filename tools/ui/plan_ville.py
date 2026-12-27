# Ajoute sous les chiffres de car.png le plan de la ville (distance signée au bord des rues) lu par le GPS de bord (cadran.gdshaderinc, plan).
# Lancer : python tools/ui/plan_ville.py
import json, os
import numpy as np
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
V = json.load(open('game/assets/world/ville.json', encoding='utf8')); I = Image.open('game/assets/ui/car.png').convert('L').crop((0, 0, 1536, 256))
X0, X1, Z0, Z1, N = -420., 1330., 1700., 3260., 1536
x = X0 + (np.arange(N) + .5) / N * (X1 - X0); z = Z0 + (np.arange(N) + .5) / N * (Z1 - Z0); D = np.full((N, N), 99., np.float32); P = np.array(V['nodes'], float)
seg = [(P[e[0]], P[e[1]], e[2] / 2) for e in V['edges']]; r = np.array(V['ring'], float); seg += [(r[i], r[(i + 1) % len(r)], 9.) for i in range(len(r))]
for a, b, h in seg:
    m = h + 18; i0, i1 = np.searchsorted(x, [min(a[0], b[0]) - m, max(a[0], b[0]) + m]); j0, j1 = np.searchsorted(z, [min(a[1], b[1]) - m, max(a[1], b[1]) + m])
    if i0 >= i1 or j0 >= j1: continue
    gx, gz = np.meshgrid(x[i0:i1], z[j0:j1]); d = b - a; t = np.clip(((gx - a[0]) * d[0] + (gz - a[1]) * d[1]) / max(d @ d, 1e-6), 0, 1); D[j0:j1, i0:i1] = np.minimum(D[j0:j1, i0:i1], np.hypot(gx - a[0] - d[0] * t, gz - a[1] - d[1] * t) - h * .62)
A = np.zeros((256 + N, 1536), 'u1'); A[:256] = np.asarray(I); A[256:] = np.clip((D + 16) / 32 * 255, 0, 255); Image.fromarray(A, 'L').save('game/assets/ui/car.png', optimize=True); print('car.png', A.shape, os.path.getsize('game/assets/ui/car.png') // 1024, 'Ko')
