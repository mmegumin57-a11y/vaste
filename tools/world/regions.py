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
bio = np.fromfile(W + 'surf.bin', 'u1')[:262144].reshape(512, 512)
def flou(a, s): f = np.fft.fftfreq(1024)[:, None], np.fft.rfftfreq(1024)[None]; p = np.pad(a, 256, mode='edge'); return np.fft.irfft2(np.fft.rfft2(p) * np.exp(-2 * (np.pi * s) ** 2 * (f[0] ** 2 + f[1] ** 2)), (1024, 1024))[256:768, 256:768]
P = np.stack([flou((bio == b).astype(float), 5) for b in range(9)], -1); P = np.clip(P, 0, 1); P /= P.sum(-1, keepdims=True)
def carte(c, k): V = np.array([[*t[c], 2 * t[k]] for t in T]) * 127.5; return np.clip(np.rint(P @ V), 0, 255).astype('u1')
open(W + 'regions.bin', 'wb').write(carte(1, 2).tobytes() + carte(3, 4).tobytes()); print('regions.bin', 512 * 512 * 8)
# Où chercher les oyats des dunes et les roseaux du lac (bits 14 et 15 de cover.bin, les autres plantes ne changent pas)
h = np.fromfile(W + 'height_lo.bin', '<u2').reshape(512, 4, 512, 4) / 65535 * 1400 - 110; lac = np.fromfile(W + 'lake.bin', 'u1').reshape(512, 512) > 0
for ax in (0, 1): lac = lac | np.roll(lac, 1, ax) | np.roll(lac, -1, ax)
rive = lac & (h.min((1, 3)) < 27.2) & (h.max((1, 3)) > 25.3); dune = (P[..., 6] > .06) & (h.max((1, 3)) > 1); c = np.fromfile(W + 'cover.bin', '<u2').reshape(512, 512) & 0x3fff
(c | (np.where(rive, 3, np.where(dune, 3, 0)) << 14).astype('<u2')).astype('<u2').tofile(W + 'cover.bin'); print('rives', rive.sum(), 'dunes', dune.sum())
