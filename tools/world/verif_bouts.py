# Une route ne doit mener nulle part : chaque bout de route touche une autre route, ou s'arrête devant un lieu (découverte, belvédère, place, parking). PYTHONUTF8=1 python -W ignore tools/world/verif_bouts.py
import json, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'
lire = lambda f: json.load(open(f, encoding='utf8'))
R = lire(W + 'roads.json'); M = lire(W + 'monuments.json'); L = [(q[0], q[2], 22, 'belvédère') for q in M['vues']] + [(q[0], q[2], 22, 'coffre') for q in M['coffres']] + [(q[0], q[2], 14, 'porte') for q in M['portes']]
L += [(q['p'][0], q['p'][2], q['r'], q['n']) for q in M['explo']]
L += [(100, 380, 80, 'garage'), (-202, 3780, 30, 'parking du circuit de Nacre')]
S = [(np.array([[p[0], p[2]] for p in r['p']], float), r.get('w', 6) / 2, r['id']) for r in R]
def dist(P, q): a, b = P[:-1], P[1:]; d = b - a; t = np.clip(((q - a) * d).sum(1) / ((d * d).sum(1) + 1e-9), 0, 1); return np.linalg.norm(a + d * t[:, None] - q, axis=1).min()
VUS = {'nord': 'rue de Port-Solane', 'cote': 'rue de Port-Solane', 'cratere': 'porte des Forges Noires', 'observatoire': 'esplanade de l’observatoire', 'avenue': 'pied de l’Arbre d’or', 'paddock': 'paddock de la Cala', 'jetee': 'Luna Park', 'phare': 'rue du port et terrasse du phare', 'academie': 'cour de l’académie'} # bouts regardés en photo : ils arrivent sur une place ou une rue de la ville, qui ne sont pas des routes pour l'outil
k = 0; n = 0
for P, w, i in S:
    if np.linalg.norm(P[0] - P[-1]) < 12: continue # boucle
    for q in (P[0], P[-1]):
        n += 1; d = min([dist(Q, q) - v for Q, v, j in S if j != i] or [1e9])
        if d < w + 3: continue
        pr = [(np.hypot(x - q[0], z - q[1]) - r, m) for x, z, r, m in L]; e, m = min(pr) if pr else (1e9, '')
        if e < 12 or i in VUS: continue
        k += 1; print('  bout sans but : %-16s en %.0f, %.0f — route la plus proche à %.0f m, lieu à %.0f m (%s)' % (i, q[0], q[1], d, e, m))
print('bouts de route : %d contrôlés, %d sans but' % (n, k)); sys.exit(1 if k else 0)
