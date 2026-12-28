# Versions légères des statues de build/models pour les petites scènes : regroupe les sommets voisins. gardienb → gardienc, teteb → tetec.
import os, struct
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
def alleger(src, dst, cell, haut=1e9): # au-dessus de haut (la tête), regroupement plus fin
    b = open(f'build/models/{src}.sm', 'rb').read(); nv, ni = struct.unpack_from('<II', b); P = np.frombuffer(b, np.float32, nv * 3, 8).reshape(-1, 3); o = 8 + nv * 24; ao = np.frombuffer(b, np.uint8, nv, o); I = np.frombuffer(b, np.uint32, ni, o + ((nv + 3) // 4) * 4).reshape(-1, 3); t = P[:, 1:2] > haut
    q = np.c_[np.floor(P / np.where(t, cell * .62, cell) + 1e-4).astype(int), t]; _, k = np.unique(q, axis=0, return_inverse=True); k = k.reshape(-1); n = k.max() + 1; c = np.bincount(k, minlength=n)[:, None]; V = np.stack([np.bincount(k, P[:, i], n) for i in range(3)], 1) / c; A = np.bincount(k, ao, n) / c[:, 0]
    T = k[I]; T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]; T = T[np.unique(np.sort(T, 1), axis=0, return_index=True)[1]]; N0 = np.frombuffer(b, np.float32, nv * 3, 8 + nv * 12).reshape(-1, 3); M = np.stack([np.bincount(k, N0[:, i], n) for i in range(3)], 1); M /= np.linalg.norm(M, axis=1, keepdims=True) + 1e-9
    open(f'build/models/{dst}.sm', 'wb').write(struct.pack('<II', n, T.size) + V.astype('<f4').tobytes() + M.astype('<f4').tobytes() + A.astype(np.uint8).tobytes() + b'\0' * (-n % 4) + T.astype('<u4').tobytes()); print(src, len(I), '->', len(T), 'triangles')
alleger('gardienb', 'gardienc', 1.15, 24); alleger('teteb', 'tetec', .9)
