# Sols solides mais invisibles (face dessinée à l'envers, dessus oublié) : on marcherait dans le vide. PYTHONUTF8=1 python -W ignore tools/world/verif_invisible.py   (après verif_pose.py)
# Un volume solide caché sous un toit ou un sol visible, jusqu'à 12 m plus haut, ne compte pas : le joueur ne peut pas s'y tenir sans voir ce toit.
import json, os, struct, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); sys.path[:0] = ['tools/world', 'tools/world/v3']
import verif_detail as D
from verif_carte import W, sol, eau
from verif_pose import NOMS, STY
from verif_surface import Couches
def solides(): # triangles de collision presque plats, plus de 1 m²
    L, N = [], []
    for q, nom in enumerate(NOMS):
        b = np.fromfile(W + nom + '.vpak', 'u1').tobytes()
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, _, _, nv, ni, off = struct.unpack_from('<IiiIII', b, 8 + k * 36)
            if i != 3 or not nv: continue
            V = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3, 3).astype(float); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); l = np.linalg.norm(n, axis=1) + 1e-9; g = (np.abs(n[:, 1]) / l > .8) & (l > 2.); L.append(V[g]); N.append(np.full(g.sum(), q))
    return np.concatenate(L), np.concatenate(N)
def tuile(a):
    g = D.geo(*a, marge=30)
    if g is None: return []
    P, I, M, Q, _, x0, z0 = g; V = np.load(D.A_ + 'solV.npy', mmap_mode='r'); q = np.load(D.A_ + 'solQ.npy'); G = np.load(D.A_ + 'solG.npy'); k = np.nonzero((G[:, 0] >= x0) & (G[:, 0] < x0 + D.T) & (G[:, 1] >= z0) & (G[:, 1] < z0 + D.T))[0]
    if not len(k): return []
    gp, gi = np.load(D.A_ + 'grandsP.npy'), np.load(D.A_ + 'grandsI.npy'); g = gp[gi]; g = gi[(g[:, :, 0].max(1) > x0) & (g[:, :, 0].min(1) < x0 + D.T) & (g[:, :, 2].max(1) > z0) & (g[:, :, 2].min(1) < z0 + D.T)]; I = np.concatenate([np.asarray(I), g + len(P)]); P = np.concatenate([np.asarray(P), gp]) # très grands triangles (places, pelouse), dont le centre est loin
    v = np.array(V[k]); q = q[k]; l = np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1) / 2; c = np.clip(np.ceil(l / 3.), 1, 400).astype(int); i = np.repeat(np.arange(len(k)), c); r = np.random.default_rng(2).random((len(i), 2)); u, w = r[:, 0], r[:, 1]; f = u + w > 1; u[f], w[f] = 1 - u[f], 1 - w[f]
    X = v[i, 0] + (v[i, 1] - v[i, 0]) * u[:, None] + (v[i, 2] - v[i, 0]) * w[:, None]; ok = (X[:, 1] > sol(X[:, 0], X[:, 2]) + .35) & (X[:, 1] > eau(X[:, 0], X[:, 2]) + .1); X, i = X[ok], i[ok]
    if not len(X): return []
    n = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]])[:, 1]; j, t, y = Couches(P, I).toutes(X, .6, 12.); haut = np.zeros(len(X), bool); bas = haut.copy(); s = SENS * n[t] > 0; haut[j[s]] = True; bas[j[~s & (np.abs(y) < .6)]] = True; o = np.nonzero(~haut)[0]
    return [(NOMS[q[i[e]]], bool(bas[e]), float((l / c)[i[e]]), *X[e]) for e in o]
SENS = -1 # le jeu dessine la face dont les sommets tournent dans l'autre sens
if __name__ == '__main__':
    V, Q = solides(); np.save(D.A_ + 'solV.npy', V.astype('f4')); np.save(D.A_ + 'solQ.npy', Q); np.save(D.A_ + 'solG.npy', V.mean(1)[:, [0, 2]])
    P, I = np.load(D.A_ + 'P.npy', mmap_mode='r'), np.load(D.A_ + 'I.npy'); g = np.concatenate([i[np.ptp(np.asarray(P)[i][:, :, [0, 2]], axis=1).max(1) > 40] for i in np.array_split(I, 24)]); u, r = np.unique(g, return_inverse=True); np.save(D.A_ + 'grandsP.npy', np.asarray(P)[u]); np.save(D.A_ + 'grandsI.npy', r.reshape(-1, 3))
    with ProcessPoolExecutor(int(os.environ.get('PROC', 6))) as e: R = [q for r in e.map(tuile, [(x, z) for z in range(12) for x in range(12)]) for q in r]
    C = {}
    for nom, b, a, x, y, z in R: C.setdefault((nom, b, round(x / 25), round(z / 25)), []).append((a, x, y, z))
    L = sorted(((sum(q[0] for q in l), k[0], 'à l’envers' if k[1] else 'rien', [round(float(v), 1) for v in max(l)[1:]]) for k, l in C.items()), key=lambda q: -q[0]); L = [q for q in L if q[0] > 3]
    print('== sol invisible : %d endroits, %d m² (dont à l’envers : %d endroits)' % (len(L), sum(q[0] for q in L), sum(q[2] != 'rien' for q in L)))
    for q in L[:int(os.environ.get('N', 25))]: print('  %7.0f m² %-10s %-10s %s' % (q[0], q[1], q[2], q[3]))
    json.dump(L, open(D.A_ + 'invisible.json', 'w', encoding='utf8'), ensure_ascii=False)
