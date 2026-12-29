# Pose les petits décors de campagne (decors.mjs) dans les données livrées : ôte les plantes gênantes, ajoute arbres, lampes et lueurs. Lancer : python tools/world/poser_decors.py
# tools/world/decors_pose.json retient ce qui a été ajouté et ôté : relancer la commande défait l'ancienne pose avant de refaire la nouvelle.
import base64, json, os, subprocess
import numpy as np
from PIL import Image
from poser_ville import SP, W, B, canopee, ecrire_arbres, lire_arbres, lumiere, pos
NOTE = 'tools/world/decors_pose.json'; av = json.load(open(NOTE)) if os.path.exists(NOTE) else {'mis': '', 'otes': '', 'lampes': [], 'lueurs': []}
fic = lambda t: np.frombuffer(base64.b64decode(t), np.uint8).reshape(-1, 12); txt = lambda A: base64.b64encode(A.tobytes()).decode(); cle = lambda A: np.ascontiguousarray(A).view('V12').ravel()
A = lire_arbres(); A = np.concatenate([A[~np.isin(cle(A), cle(fic(av['mis'])))], fic(av['otes'])]) if av['mis'] or av['otes'] else A
print(subprocess.run(['node', 'decors.mjs'], cwd='tools/world', check=True, capture_output=True, encoding='utf8').stdout.strip()); D = json.load(open(B + 'decors.json'))
x, y, z = pos(A); ote = np.zeros(len(A), bool)
for a, b, r, *_ in D['zones']: ote |= np.hypot(x - a, z - b) < r + 1.5
T = D['arbres']; N = np.zeros((len(T), 12), np.uint8); U = N.view(np.uint16)
for i, t in enumerate(T): U[i, 0] = int((t[0] + 6144) / .1875 + .5); U[i, 1] = int((t[2] - .1 + 310) / 1600 * 65535 + .5); U[i, 2] = int((t[1] + 6144) / .1875 + .5); N[i, 6] = SP.index(t[3]); N[i, 7] = max(1, min(255, int(t[4] * 50 + .5))); N[i, 8] = i * 97 % 256
print('plantes ôtées %d, arbres plantés %d' % (ote.sum(), len(N))); F = ecrire_arbres(np.concatenate([A[~ote], N])); canopee(F, (-4000, 4000, -4000, 4000))
L = np.frombuffer(open(W + 'lamps.bin', 'rb').read(), np.float32).reshape(-1, 4); p = np.array(av['lampes'], np.float32).reshape(-1, 4); n = np.array(D['lampes'], np.float32).reshape(-1, 4); L = L[:len(L) - len(p)] if len(p) and np.array_equal(L[len(L) - len(p):], p) else L; open(W + 'lamps.bin', 'wb').write(np.concatenate([L, n]).tobytes())
I = np.array(Image.open(W + 'lampmap.png')); z0 = (0, 3072, 0, 3072); C0, _, _ = lumiere(p, av['lueurs'], z0); C1, H1, P1 = lumiere(n, D['lueurs'], z0); m = (C0.max(-1) > 0) | (C1.max(-1) > 0); C = np.maximum((I[..., :3] / 255.) ** 2 * 2 - C0, 0) + C1; I[..., :3][m] = np.clip(np.sqrt(C[m] / 2) * 255, 0, 255).astype(np.uint8); h = m & (P1 > 0) & (I[..., 3] == 0); I[..., 3][h] = np.clip((H1[h] / P1[h] + 310) / 1600 * 255 + .5, 0, 255).astype(np.uint8); Image.fromarray(I).save(W + 'lampmap.png')
# Passants des décors : [x, sol, z, rayon, nombre, part qui reste la nuit], lus par foule.gd
G = dict(ferme=(9, 4, .2), verger=(8, 3, 0), halte=(5, 5, .3), kiosque=(6, 6, .3), villa=(7, 4, .5), pecheur=(6, 4, .3), plage=(8, 7, .2), lavoir=(5, 3, 0), temple=(8, 5, .1), bivouac=(5, 4, 1), exploration=(5, 4, 1), refuge=(6, 4, .5), chalet=(6, 3, .5), potager=(5, 2, 0), bucheron=(6, 3, 0), adobe=(7, 4, .4), hutte=(5, 3, .6), cabanon=(5, 2, 0), ruine=(7, 3, 0), steles=(5, 2, 0))
json.dump([[round(q[0], 1), round(q[4] + .05, 2), round(q[1], 1), *G[q[3]]] for q in D['zones'] if q[3] in G], open(W + 'gens.json', 'w', newline='\n'))
json.dump({'mis': txt(N), 'otes': txt(A[ote]), 'lampes': n.tolist(), 'lueurs': D['lueurs']}, open(NOTE, 'w')); print('lampes', len(L), '+', len(n))
