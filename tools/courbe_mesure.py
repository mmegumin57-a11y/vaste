# Lit les échelles de tools/jeux/courbe.json (lumières connues) et compare la courbe d'image des deux rendus : python tools/courbe_mesure.py
from PIL import Image
import numpy as np, os, glob
X = np.array([0.005, 0.02, 0.05, 0.1, 0.184, 0.3, 0.5, 0.8, 1.3, 2.0, 4.0, 8.0])
def srgb(y): y = np.clip(y, 0, 1); return np.where(y <= .0031308, 12.92 * y, 1.055 * np.maximum(y, 1e-9) ** (1 / 2.4) - .055)
def agx(x): t = x ** 1.2; t = t / (t + .5816); d = x - .1842; w = (14 - .1842) ** 2 / .8158 * .979; s = .979 * d * (1 + d / w) / (1 + 1.2 * d) + .1842; return np.where(x < .1842, t, s)
print('theorie'.ljust(24), np.round(srgb(agx(X)) * 255).astype(int))
for d, n in [(d, os.path.basename(f)[:-4]) for d in ('courbe', 'courbe_pc') for f in sorted(glob.glob(f'build/jeu/{d}/0*.png'))]:
    f = f'build/jeu/{d}/{n}.png'
    if not os.path.exists(f): continue
    a = np.asarray(Image.open(f).convert('RGB')).astype(float)
    for j, y in enumerate((228, 295, 361)):
        V = [np.median(a[y - 12:y + 13, 358 + int(51.2 * i) - 10:358 + int(51.2 * i) + 11].reshape(-1, 3), 0).astype(int) for i in range(12)]
        print((d + ' ' + n[3:]).ljust(24), ['blanc ', 'orange', 'bleu  '][j], ' '.join(str(v[0]) if j == 0 else '%d/%d/%d' % tuple(v) for v in V))
