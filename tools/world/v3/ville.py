"""Refait Port-Solane (city.mjs, batir.mjs) dans la carte V3 : python -W ignore tools/world/v3/ville.py, puis batir.mjs, terres_bat.mjs cite et assembler.py fin.
Les îlots d'ilots.json restent vides (grands lieux de cite.mjs). Arbres, lampes, lueurs et échelles des immeubles qui changent sont remplacés dans build/v4/base ; le reste de la ville ne bouge pas.
Repart toujours de l'état d'avant (build/v4/base/*.avant_ville) : on peut le relancer autant de fois que l'on veut."""
import json, os, shutil, struct, subprocess, sys, collections
import numpy as np
from PIL import Image
sys.path.insert(0, 'tools/world'); from poser_ville import lumiere, SP
B, E, V = 'build/v4/base/', 'build/ville_essai/', 'build/world/'; os.makedirs(E + 'w', exist_ok=True); os.makedirs(E + 'o', exist_ok=True)
def avant(f): # première version gardée à part
    if not os.path.exists(f + '.avant_ville'): shutil.copy(f, f + '.avant_ville')
    return f + '.avant_ville'
for f in ('hfinal0.f32', 'coast2048.f32', 'roads_final.json', 'lamps_road.f32', 'signs.json'): shutil.copy(V + f, E + 'w/' + f)
print(subprocess.run(['node', 'tools/world/city.mjs'], env={**os.environ, 'MONDE': E + 'w', 'SORTIE': E + 'o'}, capture_output=True, text=True, encoding='utf8', check=True).stdout[-260:].strip())
b = bytearray(open(E + 'o/ville.vpak', 'rb').read()) # cellules renumérotées depuis le coin du monde de 12 km (comme etendre.py)
for k in range(struct.unpack_from('<I', b, 4)[0]): e = 8 + k * 36; cx, cz = struct.unpack_from('<ii', b, e + 4); sz = struct.unpack_from('<I', b, e + 32)[0]; struct.pack_into('<ii', b, e + 4, cx + 2048 // sz, cz + 2048 // sz)
avant(B + 'ville.vpak'); open(B + 'ville.vpak', 'wb').write(b); open('game/assets/world/ville.vpak', 'wb').write(b); avant(B + 'ville.json'); shutil.copy(E + 'o/ville.json', B + 'ville.json'); shutil.copy(E + 'o/ville.json', 'game/assets/world/ville.json')
BL = [np.array(p) for p in json.load(open(E + 'o/ville.json', encoding='utf8'))['blocks']]; RES = [int(k) for k in json.load(open('tools/world/v3/ilots.json', encoding='utf8'))]
def dans(P, x, z):
    o = np.zeros(np.shape(x), bool); j = len(P) - 1
    for i in range(len(P)):
        a, q = P[i], P[j]; m = (a[1] > z) != (q[1] > z)
        if a[1] != q[1]: o ^= m & (x < (q[0] - a[0]) * (z - a[1]) / (q[1] - a[1]) + a[0])
        j = i
    return o
# arbres : ceux d'un îlot qui ont changé (cours, toits). Ceux des trottoirs restent les mêmes.
a, n = (json.load(open(f)) for f in (E + 'arbres_avant.json', E + 'w/citytrees.json')); sa, sn = {str(t) for t in a}, {str(t) for t in n}; ilot = lambda t: any(dans(P, t[0], t[1]) for P in BL); part, neuf = [t for t in a if str(t) not in sn and ilot(t)], [t for t in n if str(t) not in sa and ilot(t)]
r = open(avant(B + 'trees.bin'), 'rb').read(); off = np.frombuffer(r, np.uint32, 9217); A = np.frombuffer(r, np.uint8, len(r) - 9217 * 4, 9217 * 4).reshape(-1, 12).copy(); U = A.reshape(-1).view(np.uint16).reshape(-1, 6).astype(float); x, y, z = U[:, 0] * .1875 - 6144, U[:, 1] / 65535 * 1600 - 310, U[:, 2] * .1875 - 6144
g = np.ones(len(A), bool); loc = np.nonzero((np.abs(x - 430) < 900) & (np.abs(z - 2500) < 900))[0]
for t in part: d = np.hypot(x[loc] - t[0], z[loc] - t[1]) + .3 * np.abs(y[loc] - t[2]); k = d.argmin(); g[loc[k]] &= d[k] > .8
F = np.zeros((len(neuf), 12), np.uint8); W = F.view(np.uint16)
for i, t in enumerate(neuf): W[i, 0] = int((t[0] + 6144) / .1875 + .5); W[i, 1] = int((t[2] - .05 + 310) / 1600 * 65535 + .5); W[i, 2] = int((t[1] + 6144) / .1875 + .5); F[i, 6] = SP.index(t[3]); F[i, 7] = max(1, min(255, int(t[4] * 50 + .5))); F[i, 8] = i * 37 % 256
K = np.concatenate([A[g], F]); q = K.reshape(-1).view(np.uint16).reshape(-1, 6) * .1875; cx, cz = q[:, 0].astype(int) >> 7, q[:, 2].astype(int) >> 7; k = ((cz >> 2) * 24 + (cx >> 2)) * 16 + (cz & 3) * 4 + (cx & 3); o = np.lexsort((np.arange(len(K)), K[:, 6], k)); open(B + 'trees.bin', 'wb').write(np.r_[0, np.cumsum(np.bincount(k, minlength=9216))].astype(np.uint32).tobytes() + K[o].tobytes()); print('arbres : %d partis (%d retrouvés), %d nouveaux' % (len(part), (~g).sum(), len(neuf)))
# lampes
la, lb = (np.fromfile(f, np.float32).reshape(-1, 4) for f in (E + 'lampes_avant.f32', E + 'w/lamps_city.f32')); SA, SB = {tuple(t) for t in la.tolist()}, {tuple(t) for t in lb.tolist()}; L = np.fromfile(avant(B + 'lamps.bin'), np.float32).reshape(-1, 4); g = np.ones(len(L), bool)
for t in SA - SB: d = np.abs(L[:, :3] - np.array(t[:3])).sum(1); g[d.argmin()] &= d.min() > .5
np.concatenate([L[g], np.array(sorted(SB - SA), np.float32).reshape(-1, 4)]).astype(np.float32).tofile(B + 'lamps.bin'); print('lampes : %d ôtées, %d nouvelles' % ((~g).sum(), len(SB - SA)))
# lueurs au sol : on ôte celles des façades disparues
cg = lambda f: collections.Counter(tuple(t) for t in json.load(open(f))); G = list(((cg(E + 'glow_avant.json') - cg(E + 'w/glow.json')) + collections.Counter()).elements()); I = np.array(Image.open(avant(B + 'lampmap.png'))); m = I.shape[0]; C, _, _ = lumiere([t for t in SA - SB], G, (0, m, 0, m)); s = C.max(-1) > 0
I[..., :3][s] = np.clip(np.sqrt(np.maximum((I[..., :3][s] / 255.) ** 2 * 2 - C[s], 0) / 2) * 255, 0, 255).astype(np.uint8); Image.fromarray(I).save(B + 'lampmap.png'); print('lueurs ôtées :', len(G))
f = 'game/assets/decor/echelles.json'; e = json.load(open(f)); q = [t for t in e if not any(dans(BL[i], t['w'][0] + t['n'][0] * -1.5, t['w'][2] + t['n'][1] * -1.5) for i in RES)]; json.dump(q, open(f, 'w'), separators=(',', ':')); print('échelles : %d gardées sur %d' % (len(q), len(e)))
