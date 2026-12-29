# Couleurs propres à chaque région → regions.bin : deux images 512² (16 m) l'une après l'autre, RGBA8.
#   1. sol et plantes : rouge, vert, bleu = multiplicateur (128 = 1), 4e canal = sable mêlé à l'herbe
#   2. roche          : rouge, vert, bleu = multiplicateur (128 = 1), 4e canal = mousse
# Les valeurs sont floutées sur une centaine de mètres : on passe d'une région à l'autre sans ligne visible.
# Usage : python tools/world/regions.py (une seconde, ne touche à aucune autre donnée)
import numpy as np, os
#      nom          sol et plantes          sable  roche                mousse
T = [('plaines',   (1.00, 1.00, 0.96), 0.00, (1.14, 1.06, 0.92), 0.25),
     ('ville',     (0.98, 1.00, 0.98), 0.00, (1.04, 1.02, 0.98), 0.10),
     ('desert',    (1.00, 1.00, 1.00), 0.00, (1.00, 1.00, 1.00), 0.00),
     ('neige',     (0.92, 0.98, 1.06), 0.00, (0.80, 0.88, 1.02), 0.00),
     ('lac',       (0.82, 1.04, 0.92), 0.00, (0.78, 0.92, 0.98), 0.70),
     ('dorees',    (1.06, 1.00, 0.90), 0.00, (1.26, 1.04, 0.76), 0.20),
     ('cote',      (1.26, 1.14, 0.96), 0.75, (1.42, 1.32, 1.12), 0.00),
     ('jungle',    (0.95, 1.32, 0.76), 0.00, (0.84, 0.94, 0.76), 0.80),
     ('volcan',    (0.96, 0.90, 0.86), 0.00, (1.04, 0.96, 0.92), 0.00)]
W = 'game/assets/world/'
bio = np.fromfile(W + 'surf.bin', 'u1')[:589824].reshape(768, 768)
def flou(a, s): f = np.fft.fftfreq(1280)[:, None], np.fft.rfftfreq(1280)[None]; p = np.pad(a, 256, mode='edge'); return np.fft.irfft2(np.fft.rfft2(p) * np.exp(-2 * (np.pi * s) ** 2 * (f[0] ** 2 + f[1] ** 2)), (1280, 1280))[256:1024, 256:1024]
P = np.stack([flou((bio == b).astype(float), 5) for b in range(9)], -1); P = np.clip(P, 0, 1); P /= P.sum(-1, keepdims=True)
# L'île du grand prix est arrosée : pelouse verte à l'intérieur, sable au bord de l'eau
import json, math
I = np.zeros((768, 768)); g = np.arange(768) * 16. - 6136; GX, GZ = np.meshgrid(g, g); GP = next((r['p'] for r in json.load(open(W + 'roads.json', encoding='utf8')) if r['id'] == 'nacre'), [])
for a, b in zip(GP, GP[1:] + GP[:1]): (x0, z0), (x1, z1) = (float(a[0]), float(a[2])), (float(b[0]), float(b[2])); c = (GZ < z0) != (GZ < z1); I[c & (GX < x0 + (GZ - z0) * (x1 - x0) / ((z1 - z0) or 1e-9))] += 1
I = I % 2
for p in GP[::4]: I = np.maximum(I, np.hypot(GX - float(p[0]), GZ - float(p[2])) < 60)
I = np.clip(flou(I.astype(float), 2), 0, 1)[..., None]
# Les Rizières de Céladon sont irriguées : herbe grasse, sans sable, jusqu'à la plage
def dedans(PO):
    M = np.zeros((768, 768))
    for (x0, z0), (x1, z1) in zip(PO, PO[1:] + PO[:1]): c = (GZ < z0) != (GZ < z1); M[c & (GX < x0 + (GZ - z0) * (x1 - x0) / ((z1 - z0) or 1e-9))] += 1
    return M % 2
hb = (np.fromfile(W + 'height_lo.bin', '<u2').reshape(768, 4, 768, 4) / 65535 * 1600 - 310).mean((1, 3))
RZ = np.clip(flou(dedans(json.load(open('tools/world/v3/terres.json', encoding='utf8'))['rizieres']['poly']) * (hb > 2.5), 2.5) * 1.15, 0, 1)[..., None]
def carte(c, k): V = np.array([[*t[c], 2 * t[k]] for t in T]) * 127.5; Q = P @ V; Q = Q * (1 - I) + np.array([.80, 1.10, .62, 0]) * 127.5 * I if c == 1 else Q; Q = Q * (1 - RZ) + np.array([.84, 1.24, .66, 0]) * 127.5 * RZ if c == 1 else Q; return np.clip(np.rint(Q), 0, 255).astype('u1')
def ecrire(f, b): # l'antivirus tient parfois un fichier une seconde : on insiste
    import time
    for k in range(20):
        try: open(f, 'wb').write(b); return
        except OSError:
            if k == 19: raise
            time.sleep(.5)
ecrire(W + 'regions.bin', carte(1, 2).tobytes() + carte(3, 4).tobytes()); print('regions.bin', 768 * 768 * 8)
# Où chercher les oyats des dunes et les roseaux du lac (bits 14 et 15 de cover.bin, les autres plantes ne changent pas)
h = np.fromfile(W + 'height_lo.bin', '<u2').reshape(768, 4, 768, 4) / 65535 * 1600 - 310; lac = np.fromfile(W + 'lake.bin', 'u1').reshape(768, 768) > 0
for ax in (0, 1): lac = lac | np.roll(lac, 1, ax) | np.roll(lac, -1, ax)
rive = lac & (h.min((1, 3)) < 27.2) & (h.max((1, 3)) > 25.3); dune = (P[..., 6] > .06) & (RZ[..., 0] < .5) & (h.max((1, 3)) > 1); c = np.fromfile(W + 'cover.bin', '<u2').reshape(768, 768) & 0x3fff
ecrire(W + 'cover.bin', (c | (np.where(rive, 3, np.where(dune, 3, 0)) << 14).astype('<u2')).astype('<u2').tobytes()); print('rives', rive.sum(), 'dunes', dune.sum())
