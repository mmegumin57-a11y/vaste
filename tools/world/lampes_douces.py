# Grandes surfaces lumineuses chaudes (portes, baies, fenêtres) : passées en « fenêtre habitée » (graine > 200 dans bati.gdshader), sinon elles font des blocs aveuglants la nuit. Les vraies lampes (petites) et les projecteurs (blancs) ne changent pas. Appelé par v3/assembler.py fin.
import sys, os; sys.path.insert(0, 'tools/world'); from paquets import NEUFS
import struct
import numpy as np
W = 'game/assets/world/'
def adoucir(noms=('monuments', 'v3', 'v3n', 'v3o', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS), aire=.5):
    n = 0
    for f in noms:
        b = bytearray(open(W + f + '.vpak', 'rb').read()); c = 0
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
            if i == 3 or not ni: continue
            P = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3).astype(float); C = np.frombuffer(b, np.uint8, nv * 4, off + nv * 32).reshape(-1, 4).astype(int); M = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4); I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).astype(np.int64)
            g = I[(M[I[:, 0], 0] == 11) & (M[I[:, 0], 1] <= 200) & (C[I[:, 0], 0] - C[I[:, 0], 2] > 30)]
            if not len(g): continue
            T = P[g]; g = g[np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2 > aire]
            for t in g: m = int(t.min()); s = 201 + m * 7 % 54; c += 1; [b.__setitem__(off + nv * 36 + int(v) * 4 + 1, s) for v in t]
        if c: open(W + f + '.vpak', 'wb').write(b); n += c
    print('lampes : %d grandes surfaces adoucies' % n)
if __name__ == '__main__': adoucir()
