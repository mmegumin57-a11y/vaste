# La rivière, pour tous les outils de la carte : distance au bord de l'eau (négative dans l'eau) et niveau de l'eau, en chaque point.
# Écrit aussi build/v4/riv4.f32 (distance, cases de 4 m) pour chemins.mjs.   python tools/world/v3/riviere.py
import json, os
import numpy as np
RV = np.array(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'game', 'assets', 'world', 'river.json')))['p'], float); FIN = int(np.nonzero(RV[:, 1] > .3)[0][-1]) # au-delà : la mer
def bord(x, z, portee=30., n0=0, n1=None): # distance au bord, niveau de l'eau, position le long de la rivière ; loin : 1e9
    x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float)); f = x.shape; x, z = x.ravel(), z.ravel(); D = np.full(x.size, 1e9); Y = np.zeros(x.size); I = np.zeros(x.size)
    for i in range(n0, min(FIN, len(RV) - 1 if n1 is None else n1)):
        a, b = RV[i], RV[i + 1]; w = max(a[3], b[3]) + portee; m = np.nonzero((x > min(a[0], b[0]) - w) & (x < max(a[0], b[0]) + w) & (z > min(a[2], b[2]) - w) & (z < max(a[2], b[2]) + w))[0]
        if not m.size: continue
        dx, dz = b[0] - a[0], b[2] - a[2]; t = np.clip(((x[m] - a[0]) * dx + (z[m] - a[2]) * dz) / (dx * dx + dz * dz + 1e-9), 0, 1); d = np.hypot(x[m] - a[0] - dx * t, z[m] - a[2] - dz * t) - a[3] - (b[3] - a[3]) * t; g = d < D[m]; k = m[g]; D[k] = d[g]; Y[k] = (a[1] + (b[1] - a[1]) * t)[g]; I[k] = (i + t)[g]
    return D.reshape(f), Y.reshape(f), I.reshape(f)
def grille(pas=4, portee=40.): # sur toute la carte
    n = 12288 // pas; D = np.full((n, n), 999., np.float32); g = np.arange(n) * float(pas) - 6144; w = RV[:FIN + 1, 3].max() + portee; i0, i1 = np.searchsorted(g, [RV[:FIN + 1, 0].min() - w, RV[:FIN + 1, 0].max() + w]); j0, j1 = np.searchsorted(g, [RV[:FIN + 1, 2].min() - w, RV[:FIN + 1, 2].max() + w])
    d, _, _ = bord(g[None, i0:i1], g[j0:j1, None], portee); D[j0:j1, i0:i1] = np.minimum(d, 999); return D
if __name__ == '__main__': D = grille(); D.tofile('build/v4/riv4.f32'); print('rivière : %.2f km², jusqu’à z = %.0f' % ((D < 0).sum() * 16e-6, RV[FIN, 2]))
