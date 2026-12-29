# Réseau du guidage et de la circulation, calculé une fois pour toutes : game/assets/world/reseau.json (lu par reseau.gd).   python tools/world/graphe.py
# noeuds : [x, y, z] après ceux de la ville ; liens : [de, vers, route, i0, i1, longueur, coût]. Un lien ne se parcourt que de « de » vers « vers » : bretelles et chaussées d'autoroute sont à sens unique.
import json, math, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'; R = json.load(open(sys.argv[1] if len(sys.argv) > 1 else W + 'roads.json', encoding='utf8')); V = json.load(open(W + 'ville.json', encoding='utf8'))
N = [[n[0], V['y'], n[1]] for n in V['nodes']]; NV = len(N); L = []; P = {r['id']: np.array([p[:3] for p in r['p']], float) for r in R}; D = {r['id']: r for r in R}; S = {i: np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))] for i, p in P.items()}; J = {i: {0, len(p) - 1} for i, p in P.items()}; J.pop('boucle', None); BO = 'boucle' in P; fus = []
def pres(i, q): d = np.linalg.norm(P[i] - q, axis=1); k = int(d.argmin()); return k, float(d[k])
def noeud(q, r=30.): # nœud existant le plus proche, sinon un nouveau
    A = np.array(N); d = np.linalg.norm(A - q, axis=1); k = int(d.argmin())
    if d[k] < r: return k
    N.append([round(float(v), 2) for v in q]); return len(N) - 1
for i, p in P.items(): # bouts des autres routes et croisements à niveau
    if i == 'boucle': continue
    for j, q in P.items():
        if j == i or j == 'boucle': continue
        if (p.min(0) - 30 > q.max(0)).any() or (q.min(0) - 30 > p.max(0)).any(): continue
        for e in (q[0], q[-1]):
            k, d = pres(i, e)
            if d < 26: J[i].add(k)
        if not (D[i].get('voie') or D[j].get('voie')) or j < i: continue
        a, u, b, v = p[:-1], np.diff(p, axis=0), q[:-1], np.diff(q, axis=0); w = b[None] - a[:, None]; k_ = u[:, None, 0] * v[None, :, 2] - u[:, None, 2] * v[None, :, 0]; k_ = np.where(np.abs(k_) < 1e-9, 1e-9, k_); t = (w[..., 0] * v[None, :, 2] - w[..., 2] * v[None, :, 0]) / k_; s = (w[..., 0] * u[:, None, 2] - w[..., 2] * u[:, None, 0]) / k_
        for m, n in zip(*np.nonzero((t >= 0) & (t < 1) & (s >= 0) & (s < 1))):
            if abs(p[m, 1] - q[n, 1]) < 3: J[i].add(int(m)); J[j].add(int(n))
VIT = lambda r: .62 if r.get('dc') else 8. if r.get('sent') else {'hwy': .85, 'road': 1., 'track': 1.6, 'pave': 1.3, 'dirt': 1.9}[r['t']] # le guidage préfère l'autoroute, évite les pistes, ne prend un sentier qu'en dernier recours
def lien(a, b, i, m, n, deux):
    l = abs(float(S[i][n] - S[i][m])); c = l * VIT(D[i])
    if a == b or l < 1: return
    L.append([a, b, i, int(m), int(n), round(l, 1), round(c, 1)])
    if deux: L.append([b, a, i, int(n), int(m), round(l, 1), round(c, 1)])
bret = [r for r in R if r.get('br')]; ATT = [] # (sens, indice sur la boucle, bretelle, début ?)
for i in sorted((i for i in P if i != 'boucle'), key=lambda i: not D[i].get('rond')):
    r = D[i]; ks = sorted(J[i]); pn = pk = None
    if r.get('rond'): # un nœud à chaque branche, puis l'anneau dans l'ordre
        m = len(P[i]) - 1; ks = sorted({int(pres(i, e)[0]) % m for j, q in P.items() if j != i for e in (q[0], q[-1]) if pres(i, e)[1] < 5}); ns = []
        for k in ks: N.append([round(float(v), 2) for v in P[i][k]]); ns.append(len(N) - 1)
        for a in range(len(ks)): b = (a + 1) % len(ks); l = (S[i][ks[b]] - S[i][ks[a]]) % S[i][-1] or S[i][-1]; L.append([ns[a], ns[b], i, ks[a], ks[b], round(float(l), 1), round(float(l), 1)])
        continue
    for k in ks:
        if r.get('br') and (k == 0 and r['sortie'] or k == len(P[i]) - 1 and r['sortie'] in (0, 2)): # raccord à l'autoroute : un nœud par chaussée
            q, _ = pres('boucle', P[i][k]); N.append([round(float(v), 2) for v in P[i][k]]); n = len(N) - 1; ATT.append((r['cote'], q, n))
        else: n = noeud(P[i][k])
        if pk is not None and n != pn: lien(pn, n, i, pk, k, not r.get('br'))
        pk, pn = k, n
if BO: # chaussée de droite (indices croissants) puis de gauche ; la boucle se referme
    m = len(P['boucle']) - 1
    for sens in (1, -1):
        A = sorted((q, n) for s, q, n in ATT if s == sens)
        for a, b in zip(A, A[1:] + A[:1]):
            if sens > 0 and b[0] <= a[0]: b0 = b[0] + m
            else: b0 = b[0]
            if sens < 0: a, b = b, a
            q0, q1 = a[0], b[0]; T = S['boucle'][-1]; l = (S['boucle'][q1] - S['boucle'][q0]) * sens % T
            if l < 1: continue
            L.append([a[1], b[1], 'boucle', int(q0), int(q1), round(float(l), 1), round(float(l) * .62, 1)])
json.dump(dict(villes=NV, noeuds=N[NV:], liens=L), open(W + 'reseau.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
# contrôle : tout est-il relié, dans les deux sens ?
import collections
A = collections.defaultdict(list); B = collections.defaultdict(list)
for a, b, *_ in L: A[a].append(b); B[b].append(a)
for e in V['edges']:
    A[e[0]].append(e[1]); B[e[1]].append(e[0])
    if len(e) <= 4: A[e[1]].append(e[0]); B[e[0]].append(e[1])
def atteint(G, d): vu = {d}; Q = [d]; [(vu.add(y), Q.append(y)) for x in Q for y in G[x] if y not in vu]; return vu
tous = set(A) | set(B); d = 0; aller, retour = atteint(A, d), atteint(B, d); nul = tous - (aller & retour); print('réseau : %d nœuds, %d liens, %d routes' % (len(N), len(L), len(P))); print('nœuds coupés du reste :', len(nul), sorted({l[2] for l in L if l[0] in nul or l[1] in nul}))
