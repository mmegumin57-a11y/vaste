# Bancs où les passants peuvent s'asseoir : retrouvés dans les boîtes du mobilier (dossier + pieds). Écrit game/assets/world/bancs.json : [x, sol, z, cap]. Lancé par mobilier.py ; seul : python tools/world/bancs.py
import json, os, numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
def bancs():
    V = np.frombuffer(open('game/assets/world/mobilier.bin', 'rb').read(), '<f4', offset=16388).reshape(-1, 7).astype(float); g = {}; R = []; A = np.maximum(V[:, 4], V[:, 6]); C = np.minimum(V[:, 4], V[:, 6]); H = V[:, 5]
    for i, c in enumerate(map(tuple, np.floor(V[:, [0, 2]] / 4).astype(int))): g.setdefault(c, []).append(i)
    for a, h, haut, prof in [(.95, .30, .62, .24), (.85, .42, .50, .22)]: # bancs de village, bancs de ville
        for i in np.nonzero((abs(A - a) < .006) & (C < .035) & (abs(H - h) < .006))[0]:
            x, y, z = V[i, :3]; t = V[i, 3] + (0 if V[i, 4] > V[i, 6] else np.pi / 2); c = np.floor([x / 4, z / 4]).astype(int); p = []
            for j in [j for u in (-1, 0, 1) for v in (-1, 0, 1) for j in g.get((c[0] + u, c[1] + v), [])]:
                dx, dz = V[j, 0] - x, V[j, 2] - z; l = dx * np.cos(t) + dz * np.sin(t); q = -dx * np.sin(t) + dz * np.cos(t)
                if abs(abs(l) - .70) < .06 and abs(abs(q) - prof) < .06 and abs(V[j, 1] - y + haut) < .08: p.append(np.sign(q))
            if not p: continue
            s = np.sign(sum(p)); fx, fz = -np.sin(t) * s, np.cos(t) * s; R.append([round(x + fx * prof, 2), round(y - haut, 2), round(z + fz * prof, 2), round(float(np.arctan2(-fx, -fz)), 3)])
    json.dump(R, open('game/assets/world/bancs.json', 'w'), separators=(',', ':')); print('bancs', len(R))
if __name__ == '__main__': bancs()
