# Les données de la V2 codent l'altitude de -110 à 1290 m ; la V3 descend à -310 m pour la fosse. Convertit une seule fois les fichiers de départ (build/v3/base).
import os, sys
import numpy as np
from PIL import Image
B = 'build/v3/base/'; os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
if os.path.exists(B + 'alt1600'): sys.exit('déjà converti')
c = lambda u, n: np.clip(np.round((u.astype(np.float64) / n * 1400 - 110 + 310) / 1600 * n), 0, n)
for f in ('height_hi.bin', 'height_lo.bin'): c(np.fromfile(B + f, np.uint16), 65535).astype(np.uint16).tofile(B + f)
b = bytearray(open(B + 'trees.bin', 'rb').read()); U = np.frombuffer(b, np.uint16, offset=4097 * 4).reshape(-1, 6); V = U.copy(); V[:, 1] = c(U[:, 1], 65535); b[4097 * 4:] = V.tobytes(); open(B + 'trees.bin', 'wb').write(b)
a = np.array(Image.open(B + 'lampmap.png')); m = a[..., 3] > 0; a[..., 3][m] = c(a[..., 3][m], 255).astype(np.uint8); Image.fromarray(a).save(B + 'lampmap.png'); open(B + 'alt1600', 'w').write('altitudes de -310 a 1290 m'); print('altitudes converties')
