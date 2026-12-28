# Arbres et rochers plantés sur une route ou sur la piste d'atterrissage : PYTHONIOENCODING=utf8 python -W ignore tools/world/verif_arbres.py
# assembler.py (V3) appelle gene() pour les retirer avant d'écrire trees.bin.
import json
import numpy as np
W = 'game/assets/world/'
def gene(A, marge=0., dit=False): # masque des plantes gênantes ; A : enregistrements de 12 octets de trees.bin
    q = A[:, :6].copy().view('<u2').astype(float); x, y, z = q[:, 0] / 8 - 4096, q[:, 1] / 65535 * 1600 - 310, q[:, 2] / 8 - 4096; sp, s = A[:, 6], A[:, 7] / 50; dur = sp < 19; ray = np.clip(np.where(sp == 5, .95, np.where(sp >= 16, .9, .28)) * s, .1, 2.4); mal = np.zeros(len(x), bool)
    L = [(r['id'], np.array([p[:3] for p in r['p']], float), r['w'] / 2) for r in json.load(open(W + 'roads.json', encoding='utf8'))]; J = json.load(open(W + 'monuments.json', encoding='utf8')); L.append(('aérodrome', np.array([J['piste']['a'][:3], J['piste']['b'][:3]], float), 16.))
    V = [p for p in json.load(open(W + 'river.json', encoding='utf8'))['p'] if p[1] > .35]; L += [('rivière', np.array([p[:3] for p in V[i:i + 13]], float), V[i][3] - .5) for i in range(0, len(V) - 1, 12)]
    for n, P, w in L:
        d = np.full(len(x), 1e9); h = np.zeros(len(x)); lo, hi = P.min(0) - 22, P.max(0) + 22; k = np.nonzero(dur & (x > lo[0]) & (x < hi[0]) & (z > lo[2]) & (z < hi[2]))[0]
        for a, c in zip(P[:-1], P[1:]):
            j = k[(np.abs(x[k] - (a[0] + c[0]) / 2) < abs(c[0] - a[0]) / 2 + 22) & (np.abs(z[k] - (a[2] + c[2]) / 2) < abs(c[2] - a[2]) / 2 + 22)]
            if not len(j): continue
            v = c - a; t = np.clip(((x[j] - a[0]) * v[0] + (z[j] - a[2]) * v[2]) / max(v[0] ** 2 + v[2] ** 2, 1e-6), 0, 1); e = np.hypot(x[j] - a[0] - v[0] * t, z[j] - a[2] - v[2] * t); m = e < d[j]; d[j[m]] = e[m]; h[j[m]] = (a[1] + v[1] * t)[m]
        g = (d < w + ray + marge) & (np.abs(y - h) < 6); mal |= g; k = np.nonzero(g)[0]
        if dit and len(k): print('%-14s %3d : %s' % (n, len(k), ' '.join('(%.0f, %.0f) sorte %d à %.1f m' % (x[i], z[i], sp[i], d[i]) for i in k[:6])))
    return mal
if __name__ == '__main__':
    b = open(W + 'trees.bin', 'rb').read(); A = np.frombuffer(b, np.uint8, len(b) - 4097 * 4, 4097 * 4).reshape(-1, 12); m = gene(A, dit=True); print('plantes sur une route ou une piste : %d, sur %d' % (m.sum(), len(A)))
