"""Repère les feux de chaque véhicule : python tools/vehicles/feux.py (après un changement de carrosserie).
Écrit game/assets/models/feux.json : [feu arrière dedans, dehors, phare dedans, dehors, a des clignotants avant, arrière].
Le jeu s'en sert pour placer les clignotants et les feux de recul dans les feux existants."""
import json, os, re, struct
import numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/models')
def lire(n):
    b = open(os.path.join(D, n + '.vmsh'), 'rb').read(); o = 8; R = []
    for _ in range(struct.unpack_from('<I', b, 4)[0]):
        nv, ni, fl = struct.unpack_from('<3I', b, o + 32); o += 44
        v = np.frombuffer(b, '<f4', nv * 3, o).reshape(-1, 3); o += nv * (40 if fl & 1 else 32)
        c = np.frombuffer(b, 'u1', nv * 4, o).reshape(-1, 4); o += nv * 4; f = np.frombuffer(b, '<u4', ni, o).reshape(-1, 3); o += ni * 4; R.append((v, c[:, 3] // 8, f))
    return R
def dehors(T): # bloc de feu le plus à l'extérieur : le troisième feu stop, au milieu, ne compte pas
    if not len(T): return [0., 0.]
    a = np.abs(T); lo, hi = a.min(1), a.max(1); lo = np.where(np.sign(T.min(1)) * np.sign(T.max(1)) < 0, 0., lo); m = hi.max(); d = m
    while True:
        q = lo[(hi > d - .05) & (lo < d - 1e-4)]
        if not len(q): break
        d = q.min()
    return [round(float(d), 3), round(float(m), 3)]
if __name__ == '__main__':
    J = json.load(open(os.path.join(D, 'vehicules.json'), encoding='utf8')); O = {}
    for k, d in J.items():
        if d.get('genre', 'voiture') not in ('voiture', 'moto', 'quad', 'bus', 'camion') and 'volant' not in d: continue
        P = lire('v_' + k)
        for p in d.get('pieces', []):
            if p['n'] == 'fourche': P += [(v + np.float32(p['p']), m, f) for v, m, f in lire(p['m'])]
        T = {}
        for M in (7, 8, 9):
            for n, s in ((0, -1), (1, 1)): T[M, n] = np.concatenate([v[f][(m[f[:, 0]] == M) & (v[f][:, :, 2].mean(1) * s > 0)][:, :, 0] for v, m, f in P])
        O[k] = dehors(T[8, 1]) + dehors(T[7, 0]) + [int(len(T[9, 0]) > 0), int(len(T[9, 1]) > 0)]; print(k, d.get('genre'), O[k])
    json.dump(O, open(os.path.join(D, 'feux.json'), 'w'), separators=(',', ':'))
