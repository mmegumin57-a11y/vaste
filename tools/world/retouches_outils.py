# Distance horizontale d'un point au tracé d'une route et altitude de la chaussée à cet endroit.
import json
import numpy as np
R = {r['id']: r for r in json.load(open('game/assets/world/roads.json', encoding='utf8'))}
def largeur(k): return R[k]['w']
def route(k, X):
    P = np.array([p[:3] for p in R[k]['p']], float); a, d = P[:-1], P[1:] - P[:-1]; best = np.full(len(X), 1e9); Y = np.zeros(len(X)); pr = (a[:, 0] > X[:, 0].min() - 40) & (a[:, 0] < X[:, 0].max() + 40) & (a[:, 2] > X[:, 2].min() - 40) & (a[:, 2] < X[:, 2].max() + 40)
    for p, v in zip(a[pr], d[pr]): t = np.clip(((X[:, 0] - p[0]) * v[0] + (X[:, 2] - p[2]) * v[2]) / (v[0] ** 2 + v[2] ** 2 or 1), 0, 1); y = p[1] + v[1] * t; q = np.hypot(X[:, 0] - p[0] - v[0] * t, X[:, 2] - p[2] - v[2] * t) + np.abs(X[:, 1] - y) * .3; m = q < best; best[m] = q[m]; Y[m] = y[m]
    return best, Y
