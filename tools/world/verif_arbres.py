# Arbres et rochers plantés sur une route ou sur la piste d'atterrissage : PYTHONIOENCODING=utf8 python -W ignore tools/world/verif_arbres.py
# assembler.py (V3) appelle gene() pour les retirer avant d'écrire trees.bin.
import json
import numpy as np
W = 'game/assets/world/'
HAUT = np.array([13.8, 11.3, 15, 12.8, 15.5, 37, 19.6, 14.6, 8.6, 19.4, 12.8, 12.8, 9.6, 6.1, 4.2, 9, 0, 0, 0, 0]); CIME = np.array([7.6, 6.8, 3.8, 6.2, 5.7, 14.9, 8.5, 7.4, 6.2, 3.3, 2.7, 5.1, 4.1, 1, .9, 3.1, 0, 0, 0, 0]); BASE = np.array([.3, .3, .3, .25, .3, .6, .4, .6, .4, .03, .03, .7, .7, 0, 0, .3, 0, 0, 0, 0]) # hauteur, rayon et bas du feuillage par espèce (mesurés sur les modèles <espèce>_0.vmsh)
def gene(A, marge=0., dit=False): # masque des plantes gênantes ; A : enregistrements de 12 octets de trees.bin
    q = A[:, :6].copy().view('<u2').astype(float); x, y, z = q[:, 0] * .1875 - 6144, q[:, 1] / 65535 * 1600 - 310, q[:, 2] * .1875 - 6144; sp, s = A[:, 6], A[:, 7] / 50; dur = sp < 19; ray = np.clip(np.where(sp == 5, .95, np.where(sp >= 16, .9, .28)) * s, .1, 2.4); mal = np.zeros(len(x), bool); H_ = HAUT[np.minimum(sp, 19)] * s
    L = [(r['id'], np.array([p[:3] for p in r['p']], float), r['w'] / 2) for r in json.load(open(W + 'roads.json', encoding='utf8'))]; J = json.load(open(W + 'monuments.json', encoding='utf8')); L.append(('aérodrome', np.array([J['piste']['a'][:3], J['piste']['b'][:3]], float), 16.))
    V = [p for p in json.load(open(W + 'river.json', encoding='utf8'))['p'] if p[1] > .35]; L += [('rivière', np.array([p[:3] for p in V[i:i + 13]], float), V[i][3] - .5) for i in range(0, len(V) - 1, 12)]
    for n, P, w in L:
        d = np.full(len(x), 1e9); h = np.zeros(len(x)); lo, hi = P.min(0) - 22, P.max(0) + 22; k = np.nonzero(dur & (x > lo[0]) & (x < hi[0]) & (z > lo[2]) & (z < hi[2]))[0]
        for a, c in zip(P[:-1], P[1:]):
            j = k[(np.abs(x[k] - (a[0] + c[0]) / 2) < abs(c[0] - a[0]) / 2 + 22) & (np.abs(z[k] - (a[2] + c[2]) / 2) < abs(c[2] - a[2]) / 2 + 22)]
            if not len(j): continue
            v = c - a; t = np.clip(((x[j] - a[0]) * v[0] + (z[j] - a[2]) * v[2]) / max(v[0] ** 2 + v[2] ** 2, 1e-6), 0, 1); e = np.hypot(x[j] - a[0] - v[0] * t, z[j] - a[2] - v[2] * t); m = e < d[j]; d[j[m]] = e[m]; h[j[m]] = (a[1] + v[1] * t)[m]
        g = (d < w + ray + marge) & (np.abs(y - h) < 6) | (sp < 16) & (y < h - 2) & (y + H_ > h - .5) & (d < w + np.where(y + H_ * BASE[np.minimum(sp, 19)] < h + 3, CIME[np.minimum(sp, 19)] * s * .8, ray) + marge); mal |= g; # sur la route, ou dessous : un arbre planté sous un pont ne traverse pas le tablier
        k = np.nonzero(g)[0]
        if dit and len(k): print('%-14s %3d : %s' % (n, len(k), ' '.join('(%.0f, %.0f) sorte %d à %.1f m' % (x[i], z[i], sp[i], d[i]) for i in k[:6])))
    return mal
if __name__ == '__main__':
    b = open(W + 'trees.bin', 'rb').read(); A = np.frombuffer(b, np.uint8, len(b) - 9217 * 4, 9217 * 4).reshape(-1, 12); m = gene(A, dit=True); print('plantes sur une route ou une piste : %d, sur %d' % (m.sum(), len(A)))
