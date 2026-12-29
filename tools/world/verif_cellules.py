# Chaque morceau d'un paquet (.vpak) est rangé dans une case de la carte. S'il est rangé dans la mauvaise, on traverse le sol ou le bâtiment n'apparaît pas de près.
#   python tools/world/verif_cellules.py   → une ligne par paquet mal rangé, puis le total (0 attendu)
import glob, os, struct, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); tot = 0
for f in sorted(glob.glob(sys.argv[1] if len(sys.argv) > 1 else 'game/assets/world/*.vpak')):
    b = open(f, 'rb').read(); n = struct.unpack_from('<I', b, 4)[0]; mal = {}
    if n < 3: continue # pièce animée, centrée sur l'origine
    for k in range(n):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if not nv or not sz: continue
        p = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); c = np.median(p, 0); x0, z0 = cx * sz - 6144, cz * sz - 6144; d = max(x0 - c[0], c[0] - x0 - sz, z0 - c[2], c[2] - z0 - sz)
        if d > 300: mal[i] = mal.get(i, 0) + 1 # un grand objet déborde un peu de sa case : normal
    if mal: tot += sum(mal.values()); print('%-18s mal rangés, par genre de morceau (3 = sol solide) : %s' % (os.path.basename(f), mal))
print('morceaux mal rangés : %d' % tot); sys.exit(tot > 0)
