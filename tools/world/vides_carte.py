# Où la carte est-elle vide ? Pour chaque point de terre, distance au bâtiment ou décor construit le plus proche (routes, panneaux et arbres ne comptent pas).
#   python tools/world/vides_carte.py [distance mini = 170]  → liste des trous (x, y, z, distance, région, pente), et l'image build/exploration/vides.png
import json, os, struct, sys
import numpy as np
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); sys.path[:0] = ['tools/world', 'tools/world/v3']
from bruit import edt
W = 'game/assets/world/'; MINI = float(sys.argv[1]) if len(sys.argv) > 1 else 170; P = 16; N = 12288 // P
H = np.fromfile(W + 'height_lo.bin', '<u2').reshape(3072, 3072)[::4, ::4] / 65535 * 1600 - 310; HH = np.fromfile(W + 'height_lo.bin', '<u2').reshape(3072, 3072)
O = np.zeros((N, N), np.int32); SANS = {1, 2, 23, 24, 33}
from paquets import NEUFS
for nom in ['ville', 'monuments', 'decors', 'v3', 'v3n', 'vie', 'vie2', 'vie3', 'vie4'] + [n for n in NEUFS if n not in ('voies2', *os.environ.get('SANS', '').split(','))]:
    b = open(W + nom + '.vpak', 'rb').read()
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i != 0 or not ni: continue
        p = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); mt = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]
        g = HH[np.clip((p[:, 2] + 6144) / 4, 0, 3071).astype(int), np.clip((p[:, 0] + 6144) / 4, 0, 3071).astype(int)] / 65535 * 1600 - 310
        q = (p[:, 1] > g + 1.6) & ~np.isin(mt, list(SANS)); u = np.clip((p[q][:, [0, 2]] + 6144) / P, 0, N - 1).astype(int); np.add.at(O, (u[:, 1], u[:, 0]), 1)
bati = O > 24; D = edt(bati, P)
D = np.asarray(D); L = np.fromfile(W + 'lake.bin', np.uint8).reshape(N, N) > 0; terre = (H > 1.5) & ~L
gz, gx = np.gradient(H, P); pente = np.hypot(gx, gz); np.savez_compressed('build/exploration/vides.npz', D=D.astype('f4'), terre=terre, pente=pente.astype('f4'), H=H.astype('f4'), O=O)
A = np.where(terre, D, 0); Z = A.copy(); C = []; jj, ii = np.mgrid[:N, :N]
while len(C) < 260:
    k = Z.argmax(); j, i = divmod(k, N)
    if Z[j, i] < MINI: break
    r = Z[j, i]; C.append((i * P - 6136, H[j, i], j * P - 6136, r, pente[j, i])); Z[np.hypot(jj - j, ii - i) * P < r * 1.1] = 0
B = np.fromfile(W + 'bio.bin', 'u1'); print('terre', terre.sum() * P * P / 1e6, 'km² ; à plus de 100/150/200/300 m de tout :', *[f'{(A[terre] > d).mean() * 100:.0f} %' for d in (100, 150, 200, 300)])
json.dump([[int(c[0]), int(c[2]), int(c[3])] for c in C], open('build/exploration/vides.json', 'w'))
for c in C: print('VIDE %d %d %d distance %d pente %.2f' % c)
im = np.zeros((N, N, 3), 'u1'); sh = np.clip(.75 - (gx + gz) * .5, .3, 1.1); im[...] = (np.where(terre, 120, 40) * sh)[..., None]; im[..., 0] = np.where(terre, np.clip(im[..., 0] + np.clip(D - 100, 0, 250) * .6, 0, 255), im[..., 0]); im[..., 1][bati] = 230
for r in json.load(open(W + 'roads.json', encoding='utf8')):
    for q in r['p']: im[int((q[2] + 6144) / P) % N, int((q[0] + 6144) / P) % N] = (255, 255, 255)
Image.fromarray(im).resize((1536, 1536), 0).save('build/exploration/vides.png')
