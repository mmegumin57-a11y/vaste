"""Dernière retouche du relief : sur une piste de terre, le terrain est la chaussée. On le pose exactement au niveau de la piste, d'un bord à l'autre, puis on rejoint le sol voisin en trois mètres.
Les chaussées goudronnées gardent leur bord ; sous un pont ou dans un tunnel, rien ne bouge. Appelé par assembler.py sol, pour le relief du PC (6144) et du téléphone (3072)."""
import numpy as np
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def tracer(M, R, marge, choix, autre=None): # distance au bord et altitude de la chaussée la plus proche, sur la grille ; autre : (altitude) ne compte que les chaussées d'un autre étage
    c = 12288 / M; E = np.full((M, M), 99., np.float32); Y = np.zeros((M, M), np.float32)
    for r in R:
        P = np.array([p[:3] for p in r['p']], float); K = [p[3] if len(p) > 3 else '' for p in r['p']]; hw = r['w'] / 2; n = len(P); K = ['' if i < n - 1 and K[i + 1] == '' else K[i] for i in range(n)] # le tablier s'arrête au dernier point « pont » : après, c'est déjà la terre
        for i in range(n - 1):
            if not choix(K[i]): continue
            a, b = P[i], P[i + 1]; m = hw + marge; i0, i1 = int(np.ceil((min(a[0], b[0]) - m + 6144) / c)), int((max(a[0], b[0]) + m + 6144) / c); j0, j1 = int(np.ceil((min(a[2], b[2]) - m + 6144) / c)), int((max(a[2], b[2]) + m + 6144) / c); i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, M - 1), min(j1, M - 1)
            if i1 < i0 or j1 < j0: continue
            X, Z = np.meshgrid(np.arange(i0, i1 + 1) * c - 6144, np.arange(j0, j1 + 1) * c - 6144); dx, dz = b[0] - a[0], b[2] - a[2]; t = ((X - a[0]) * dx + (Z - a[2]) * dz) / (dx * dx + dz * dz or 1); u = np.clip(t, 0, 1); d = np.hypot(X - a[0] - dx * u, Z - a[2] - dz * u) - hw
            l = np.hypot(dx, dz) or 1; q = 2.2 / l if autre is None and marge < 4 else 0
            if i and not choix(K[i - 1]): d[t < -q] = 99 # avant une culée : c'est le pont qui commence, le sol monte juste sous son bord
            if i < n - 2 and not choix(K[i + 1]): d[t > 1 + q] = 99
            if i in (0, n - 2): d[(t < -.02) if i == 0 else (t > 1.02)] += 1.
            k = np.s_[j0:j1 + 1, i0:i1 + 1]; g = d < E[k]
            if autre is not None: g &= np.abs(a[1] + (b[1] - a[1]) * u - autre[k]) > 1.8
            E[k] = np.where(g, d, E[k]); Y[k] = np.where(g, a[1] + (b[1] - a[1]) * u - .3 * (q > 0) * ((t < 0) & (i > 0) | (t > 1) & (i < n - 2)) * (not (i and choix(K[i - 1]) and i < n - 2 and choix(K[i + 1]))), Y[k])
    return E, Y
def rebord(G, R): # terrasse ronde de l'Observatoire (m1.mjs) : le sol se cache derrière le mur rond au lieu de dépasser en dents de neige
    M = len(G); c = 12288 / M; cx, cz, y = -722, -1980, 599.55; n = int(46 / c); i0, j0 = int((cx + 6144) / c), int((cz + 6144) / c); k = np.s_[j0 - n:j0 + n + 1, i0 - n:i0 + n + 1]; X, Z = np.meshgrid(np.arange(i0 - n, i0 + n + 1) * c - 6144 - cx, np.arange(j0 - n, j0 + n + 1) * c - 6144 - cz); r, a = np.hypot(X, Z), np.arctan2(Z, X)
    E, _ = tracer(M, R, 6., lambda q: q != 'tunnel'); w = ss(2., 5., E[k]) * ss(.40, .60, np.pi - np.abs(a)); u, v = (cx + 42 * np.cos(a) + 6144) / c, (cz + 42 * np.sin(a) + 6144) / c; i, j = u.astype(int), v.astype(int); u, v = u - i, v - j; g = (G[j, i] * (1 - u) + G[j, i + 1] * u) * (1 - v) + (G[j + 1, i] * (1 - u) + G[j + 1, i + 1] * u) * v
    cap = g + np.maximum(y - 1.2 - g, 0) * np.clip((42 - r) / 19, 0, 1) ** 2; cap = np.where(r < 35, np.maximum(cap, y - 36), cap); H = G.copy(); H[k] = np.where((r < 42) & (r > 20), G[k] + np.minimum(cap - G[k], 0) * w, G[k]); return H
def poser(G, R):
    G = rebord(G, R); M = len(G); terre = [r for r in R if r['t'] == 'dirt']; dur = [r for r in R if r['t'] != 'dirt']; D, Y = tracer(M, terre, 3.2, lambda k: k in ('', 'cut')); E, Yo = tracer(M, dur, 3.2, lambda k: k != 'tunnel'); w = 1 - ss(.35, 3., D); pres = (E < 90) & (np.abs(Yo - Y) < 5); w = np.where(pres, w * ss(.2, 2.4, E), w); w[(E < 1.) & ~pres] = 0; # jamais de terre au-dessus ou au-dessous d'une chaussée voisine
    C, _ = tracer(M, terre, 9., lambda k: k != 'tunnel', Y); w *= np.where(C < 90, np.where(D < .3, ss(.4, 2.6, C), ss(1., 7.5, C)), 1); d = (Y - G) * np.where(D < 90, w, 0); # lacets serrés : l'étage voisin garde son talus
    for ch, h1, e1 in ((lambda k: k in ('', 'cut'), .22, 2.6), (lambda k: k not in ('', 'cut', 'tunnel'), .65, 1.)): # à l'embranchement : la terre remplit le creux entre la piste et l'accotement, ou le flanc du pont, sans dépasser la chaussée
        F, Yf = tracer(M, dur, 3.2, ch); t = np.minimum(Y, Yf) - h1; z = (D < .3) & (F < e1) & (np.abs(Yf - Y) < 1.6); d = np.where(z, np.maximum(d, t - G), d)
    d = np.where(pres & (d > 0), np.minimum(d, np.maximum(0, Yo - .12 + np.clip(E - 1.6, 0, 9) * .8 - G)), d) # le bout d'un sentier plus haut que la route ne pousse pas de terre sur la chaussée
    d[np.abs(d) < .03] = 0; n = np.abs(d) > .25
    print('pistes : sol repris sur %d points, dont %d de plus de 25 cm, au plus %+.1f / %+.1f m' % ((d != 0).sum(), n.sum(), d.max(), d.min())); return G + d
