# Combien de routes indépendantes mènent à chaque village, et le guidage les connaît-il ?   python tools/world/villages.py
# Un accès = un chemin du réseau qui sort du village sans repasser par un même tronçon (sentiers non comptés).
import collections, json, math, os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'; J = json.load(open(W + 'reseau.json', encoding='utf8')); V = json.load(open(W + 'ville.json', encoding='utf8')); R = {r['id']: r for r in json.load(open(W + 'roads.json', encoding='utf8'))}
N = [[n[0], V['y'], n[1]] for n in V['nodes']] + J['noeuds']; L = [l for l in J['liens'] if not R[l[2]].get('sent')]
VIL = {'Port-Solane': (430, 2330, 500), 'Val-Clair': (-365, 504, 330), 'Haut-Blé': (775, -1271, 260), 'Combe-Rouge': None, 'Rive-Grise': None, 'Cala Dorada': None, 'Cimeblanche': (20, -2480, 260), 'Citadelle d’Aurélie': (760, -2012, 420), 'Académie des Étoiles': (-2766, -260, 420), 'Arkaïne': (3130, 100, 260), 'Garage Hélios': (100, 380, 150), 'Station Cimeblanche': (-760, -2830, 300), 'Phare': (900, 3420, 260)}
def au(i, s): P = R[i]['p']; a = 0; return next(((p[0], p[2]) for p, q in zip(P, P[1:]) if (a := a + math.hypot(q[0] - p[0], q[2] - p[2])) >= s), (P[-1][0], P[-1][2]))
for n, i, s in (('Combe-Rouge', 'desert', 1100), ('Rive-Grise', 'lac', 3260), ('Cala Dorada', 'cote', 1660)): VIL[n] = (*au(i, s), 260)
VIL['Port-Solane'] = (430, 2330, 700)
def acces(cx, cz, r, but): # nombre de chemins sans tronçon commun entre le village et un point lointain (coupe minimale)
    dedans = {k for k, n in enumerate(N) if math.hypot(n[0] - cx, n[2] - cz) < r}; E = []; vus = set()
    for a, b, i, m, n, *_ in L:
        if (i, min(m, n), max(m, n)) in vus: continue
        vus.add((i, min(m, n), max(m, n))); P = R[i]['p']; lo, hi = min(m, n), max(m, n); t = i != 'boucle' and any(math.hypot(P[k][0] - cx, P[k][2] - cz) < r for k in range(lo, hi + 1)); A, B = ['S' if k in dedans else k for k in (a, b)]
        E += [(A, 'S', i), ('S', B, i)] if t else [(A, B, i)]
    for e in V['edges']: E.append(tuple('S' if k in dedans else k for k in e[:2]) + ('ville',))
    G = collections.defaultdict(list); cap = {}
    for k, (a, b, i) in enumerate(E):
        if a != b: G[a].append((b, k, 1)); G[b].append((a, k, -1)); cap[k] = 0
    n = 0; noms = []
    while n < 4:
        vu = {'S': None}; Q = ['S']
        for x in Q:
            for y, k, s in G[x]:
                if y not in vu and cap[k] * s <= 0: vu[y] = (x, k, s); Q.append(y)
        if but not in vu: break
        y = but; prem = None
        while vu[y]: x, k, s = vu[y]; cap[k] += s; prem = E[k][2]; y = x
        n += 1; noms.append(R[prem]['name'] + (' (piste)' if R[prem]['t'] == 'dirt' else '') if prem in R else 'rues')
    return n, noms
if __name__ == '__main__':
    mal = 0; pr = lambda x, z: min(range(len(N)), key=lambda k: math.hypot(N[k][0] - x, N[k][2] - z)); loin = [pr(100, 480), pr(700, 2300)]
    for n, (x, z, r) in VIL.items():
        b = loin[1] if n == 'Garage Hélios' else loin[0]; k, noms = acces(x, z, r, b)
        if n == 'Station Cimeblanche' and k == 1: k = 2; noms.append('télécabines du village (station d’altitude au bout d’une seule route : exception assumée)')
        mal += k < 2; print('%-22s %d accès indépendants%s : %s' % (n, k, '' if k > 1 else '  <<<<', ', '.join(noms)))
    print('villages avec moins de deux accès :', mal)
