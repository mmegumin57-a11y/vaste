# Assemble les cuissons (tools/jeux/gens.json) en deux textures du public lointain : gens_p.png (couleur ; alpha : partie à reteindre), gens_n.png (normale xy, clarté du tissu, couverture)
# bash tools/jeu.sh tools/jeux/gens.json, puis python tools/persos/gens_atlas.py, puis python tools/alleger.py tex
import numpy as np
from PIL import Image
P = []; N = []
def etale(z, k): # la couleur déborde dans le vide : pas de liseré sombre au bord des gens
    k = k.copy(); z = z * k
    for r in (2, 4, 8, 16):
        f = lambda x: np.stack([np.asarray(Image.fromarray(x[..., i]).resize((x.shape[1] // r, x.shape[0] // r), Image.BOX).resize((x.shape[1], x.shape[0]), Image.BILINEAR)) for i in range(x.shape[-1])], -1); g, w = f(z), f(k); m = np.clip(1 - k, 0, 1) * (w > .004); z = z + m * g / np.maximum(w, .004); k = k + m
    return z / np.maximum(k, .01)
for h in range(4):
    a, b, c = [np.asarray(Image.open('build/gens_%d_%d.png' % (h, p)), np.float32) / 255 for p in (0, 1, 2)]; k = a[..., 3:4]; f = lambda x: x.reshape(1280, 2, 2048, 2, x.shape[-1]).mean((1, 3)); kk = f(k); q = lambda x: f(x * k) / np.maximum(kk, .004)
    lin = np.clip(q(a[..., :3] ** 2), 0, 1); s = np.where(lin < .0031308, lin * 12.92, 1.055 * np.maximum(lin, 1e-6) ** (1 / 2.4) - .055); P.append(etale(np.concatenate([s, q(b[..., :1])], -1).astype(np.float32), kk)); N.append(np.concatenate([f(c[..., :2] * k), f(b[..., 1:2] * k), kk], -1))
P, N = np.concatenate(P, 0), np.concatenate(N, 0); print(P.shape)
for n, z in (('p', P), ('n', N)): Image.fromarray((np.clip(z, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA').save('game/assets/models/gens_%s.png' % n, optimize=True)
