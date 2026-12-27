# Format maillage binaire commun : 'VMSH', nb surfaces, puis par surface : nom matière (32 o), nv, ni, drapeaux ; pos, normale, uv, uv2, couleur, index
import numpy as np, struct, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'models')
def write(name, surfs):
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + '.vmsh'), 'wb') as f:
        S = [s for s in surfs if len(s['f'])]; f.write(b'VMSH' + struct.pack('<I', len(S)))
        for s in S:
            v = np.asarray(s['v'], np.float32); n = len(v); i = np.asarray(s['f'], np.uint32).reshape(-1); uv2 = s.get('uv2'); c = s.get('c'); c = np.full((n, 4), 255, np.uint8) if c is None else (np.clip(np.asarray(c), 0, 1) * 255 + .5).astype(np.uint8)
            f.write(s['mat'].encode()[:31].ljust(32, b'\0') + struct.pack('<III', n, len(i), 1 if uv2 is not None else 0)); f.write(v.tobytes()); f.write(np.asarray(s['n'], np.float32).tobytes()); f.write(np.asarray(s['uv'], np.float32).tobytes())
            if uv2 is not None: f.write(np.asarray(uv2, np.float32).tobytes())
            f.write(c.tobytes()); f.write(i.tobytes())
    return sum(len(np.asarray(s['f']).reshape(-1)) // 3 for s in S)
def normals(v, f): v = np.asarray(v, float); f = np.asarray(f).reshape(-1, 3); n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); [np.add.at(n, f[:, k], c) for k in range(3)]; return n / np.maximum(1e-9, np.linalg.norm(n, axis=1, keepdims=True))
