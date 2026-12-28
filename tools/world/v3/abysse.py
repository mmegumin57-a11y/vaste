# V3 : la mer profonde du sud-est. Le plateau du lagon s'arrête net sur un tombant : terrasse à -150 m, fosse à -287 m, chutes en fer à cheval au bord de la cité engloutie, trou bleu relié à une grotte.
import numpy as np
from bruit import dedans, dist, edt, fbm, spline, ss
def mer(X, Z, av, A):
    n1, n2, n3 = fbm(X / 190, Z / 190, 4, 121), fbm(X / 190, Z / 190, 4, 122), fbm(X / 46, Z / 46, 4, 123); B = np.array(A['bord'], float); C = spline(B, 20.); X1, Z1 = X + 46 * n1 + 9 * n3, Z + 46 * n2 + 9 * n3
    d = dist(C, X1, Z1, 1500); large = dedans(np.vstack([B, [[4300, 6000], [1300, 6000]]]), X1, Z1); d = np.where(large, d, -d); T, F = A['terrasse'], A['fond']; H = av.copy(); ile = edt(av[::2, ::2] > -1); ile = np.repeat(np.repeat(ile, 2, 0), 2, 1)[:X.shape[0], :X.shape[1]]
    # la cité : le plateau s'est affaissé d'une quarantaine de mètres
    c = A['cite']; e = np.hypot(np.maximum(0, np.maximum(c['x0'] - X, X - c['x1'])), np.maximum(0, np.maximum(c['z0'] - Z, Z - c['z1'] - 400))) + 26 * n1; k = ss(170, 0, e) * ss(24, 120, ile); H = H * (1 - k) + (c['y'] + 1.2 * n3 * ss(10, 60, e)) * k
    # la voie antique qui y descend depuis la plage
    dr, yr, _ = dist(np.array([[x, 0, z] for x, z in spline(np.array(A['route'], float), 8.)]), X, Z, 40, True); k = ss(26, 7, dr) * (H < -1.2) * (Z < c['z0'] + 6); g = H.copy()
    for ax in (0, 1):
        for _ in range(2): u = np.cumsum(np.pad(g, [(9, 8) if a == ax else (0, 0) for a in (0, 1)], 'edge'), ax); g = (np.take(u, range(16, u.shape[ax]), ax) - np.take(u, range(0, u.shape[ax] - 16), ax)) / 16; g = g[:X.shape[0], :X.shape[1]]
    H = H * (1 - k) + g[:H.shape[0], :H.shape[1]] * k
    # le tombant : lèvre, première paroi, terrasse de largeur changeante, seconde paroi, fond
    ch = A['chutes']; rc = np.hypot(X - ch['x'], (Z - ch['z']) * 1.0); lt = 74 + 46 * n2; lt = lt * ss(ch['r'] + 20, ch['r'] + 120, np.abs(X - ch['x']))
    cre = np.abs(fbm(X / 30, Z / 74, 3, 125)); p1 = ss(0, 46, d + 7 * n3); y = H * (1 - p1) + T * p1; y = np.where(d > 46, T + 4 * n3 - .05 * (d - 46), y); p2 = ss(46 + lt, 96 + lt, d + 9 * n3); fo = F + 9 * n1 + 5 * n3 - 10 * ss(170, 330, d); y = y * (1 - p2) + fo * p2; paroi = ss(2, 20, d) * ss(100 + lt, 70 + lt, d); y -= paroi * 16 * np.maximum(0, .2 - cre) / .2 - paroi * 7 * n3
    H = np.where(d > 0, y, H - 3 * ss(-40, 0, d) * (H < -2) * 0)
    # aiguilles rocheuses au pied des parois
    for x, z, h, r in [(2270, 3965, 92, 30), (2210, 4010, 54, 22), (2700, 3935, 70, 26), (3150, 3935, 60, 22), (3440, 3960, 118, 34), (3490, 4005, 66, 24), (3800, 3890, 128, 38), (1700, 3985, 84, 30), (3960, 3760, 90, 34)]:
        an = np.arctan2(Z - z, X - x); q = np.hypot(X - x, Z - z) * (1 + .30 * fbm(X / 26 + x, Z / 26, 3, 126)) + 9 * n3 + 5 * np.abs(np.sin(an * 2.5 + x)) - 3; y = F + h * (1 - (np.maximum(q, 0) / r) ** .85 * .72); y += 3.2 * np.sin(y / 6.5 + 4 * n2) + 4 * n3; H = np.where(H < -200, np.maximum(H, np.minimum(y, F + h * .93 + 2.5 * n3)), H) # sommet cassé, gradins et nervures
    # chutes : un amphithéâtre de 240 m de haut, sans terrasse, où se jettent les courants de sable
    q = rc + 6 * n3; k = ss(ch['r'] + 5, ch['r'] - 13, q) * (Z > ch['z'] - ch['r'] * 1.02); H = H * (1 - k) + (F - 8 + 3 * n3) * k; k = ss(ch['r'] - 2, ch['r'] - 13, np.abs(X - ch['x']) + 5 * n3) * (Z > ch['z']) * ss(210, 120, Z - ch['z'] + 14 * n3); H = H * (1 - k) + np.minimum(H, F - 6 + 3 * n3) * k
    # trou bleu et couloir de la grotte (le plafond est bâti par ocean.mjs)
    t = A['trou']; q = np.hypot(X - t['x'], Z - t['z']) + 3.5 * n3; k = ss(t['r'] + 4, t['r'] - 5, q); H = H * (1 - k) + (t['y'] + 2 * n3) * k; g = dist(spline(np.array(A['grotte'], float), 5.), X, Z, 60) + 1.6 * n3; k = ss(15, 10.5, g) * (H > t['y']); H = H * (1 - k) + (t['y'] + .8 * n3) * k; x, z, r = A['salle']; k = ss(r + 4, r - 2, np.hypot(X - x, Z - z) + 2 * n3) * (H > t['y']); H = H * (1 - k) + (t['y'] - 1) * k
    # sols aplanis : station, sous-marin, porte ; cuvette du lac de saumure
    for n, y in (('station', T), ('sousmarin', T - 2), ('porte', F)): x, z, r = A[n]; k = ss(r + 26, r, np.hypot(X - x, Z - z)); H = H * (1 - k) + y * k
    x, z, r = A['fumeurs']; k = ss(r + 40, r, np.hypot(X - x, Z - z)); H = H * (1 - k) + (F + 3 + 2 * n3) * k; x, z, r = A['saumure']; q = np.hypot(X - x, Z - z) + 7 * n3; H = H * (1 - ss(r + 30, r + 6, q)) + (F + 1) * ss(r + 30, r + 6, q); H -= 7 * ss(r, r - 14, q)
    for n in ('paquebot', 'baleine'): x, z = A[n]; k = ss(130, 60, np.hypot((X - x) * (.7 if n == 'paquebot' else 1.6), (Z - z) * 1.5)); H = H * (1 - k) + (F + 1.2 * n3) * k
    return H
