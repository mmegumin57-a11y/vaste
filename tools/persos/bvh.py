"""Lecture d'une capture de mouvement .bvh : positions et rotations du monde de chaque os, à chaque image (mètres, y vers le haut)."""
import numpy as np
def lire(f, pas=4):
    L = open(f).read().split('\n'); N, par, off, ch, pile, i = [], [], [], [], [], 0
    while not L[i].startswith('MOTION'):
        w = L[i].split(); i += 1
        if not w: continue
        if w[0] in ('ROOT', 'JOINT', 'End'): N.append(w[1] if w[0] != 'End' else N[-1] + '_bout'); par.append(pile[-1] if pile else -1); off.append(None); ch.append([])
        elif w[0] == '{': pile.append(len(N) - 1)
        elif w[0] == '}': pile.pop()
        elif w[0] == 'OFFSET': off[-1] = [float(x) for x in w[1:4]]
        elif w[0] == 'CHANNELS': ch[-1] = w[2:]
    dt = float(L[i + 2].split()[2]) * pas; D = np.array([[float(x) for x in l.split()] for l in L[i + 3:] if l.strip()])[1::pas]  # la 1re image est une pose de repère
    off = np.array(off); n = len(D); P = np.zeros((n, len(N), 3)); R = np.zeros((n, len(N), 3, 3)); k = 0
    for j in range(len(N)):
        M = np.broadcast_to(np.eye(3), (n, 3, 3)); t = np.broadcast_to(off[j], (n, 3)).copy()
        for c in ch[j]:
            v = D[:, k]; k += 1; a = 'XYZ'.index(c[0])
            if c.endswith('position'): t[:, a] = v if par[j] < 0 else t[:, a] + v; continue
            r = np.radians(v); C, S = np.cos(r), np.sin(r); A = np.zeros((n, 3, 3)); A[:, a, a] = 1; b, d = (a + 1) % 3, (a + 2) % 3; A[:, b, b] = C; A[:, d, d] = C; A[:, d, b] = S; A[:, b, d] = -S; M = M @ A
        if par[j] < 0: P[:, j] = t; R[:, j] = M
        else: P[:, j] = P[:, par[j]] + np.einsum('nij,nj->ni', R[:, par[j]], t); R[:, j] = R[:, par[j]] @ M
    return dict(N=N, par=par, P=P, R=R, dt=dt, off=off)
