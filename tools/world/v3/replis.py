"""Coupe un aller-retour inutile : la Piste des Lianes descendait 290 m dans un cul-de-sac puis remontait sur elle-même, les deux chaussées l'une dans l'autre.
Appelé par relief.py. Seul, corrige build/v4/w/roads.json sans refaire le relief : python tools/world/v3/replis.py"""
import json, numpy as np
COUPES = {'piste_jungle': ((-2817.3, 2675.3), (-2782.1, 2669.6))} # dernier point gardé avant le repli, premier point gardé après
def couper(r):
    if r['id'] not in COUPES: return False
    a, b = COUPES[r['id']]; P = r['p']; i, j = (min(range(len(P)), key=lambda k: np.hypot(float(P[k][0]) - q[0], float(P[k][2]) - q[1])) for q in (a, b))
    if j - i < 40: return False # déjà fait
    V = lambda k: np.array([float(v) for v in P[k][:3]]); p, q = V(i), V(j); t0, t1 = p - V(i - 2), V(j + 2) - q; l = np.hypot(*(q - p)[[0, 2]]) * 1.25; t0 *= l / np.hypot(t0[0], t0[2]); t1 *= l / np.hypot(t1[0], t1[2]); n = int(np.ceil(l / 4)); N = []
    for k in range(1, n):
        t = k / n; c = p * (2 * t ** 3 - 3 * t * t + 1) + t0 * (t ** 3 - 2 * t * t + t) + q * (3 * t * t - 2 * t ** 3) + t1 * (t ** 3 - t * t); c[1] = p[1] + (q[1] - p[1]) * t; N.append([round(float(v), 2) for v in c] + [''])
    r['p'] = P[:i + 1] + N + P[j:]; print('  %s : repli de %d points coupé, %d points de raccord' % (r['id'], j - i, len(N))); return True
if __name__ == '__main__':
    f = 'build/v4/w/roads.json'; R = json.load(open(f, encoding='utf8'))
    if sum([couper(r) for r in R]): json.dump(R, open(f, 'w', encoding='utf8'), ensure_ascii=False)
