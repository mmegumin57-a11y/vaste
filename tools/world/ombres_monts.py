"""Heures de soleil : pour chaque point de la carte (cases de 16 m), l'heure où le soleil passe au-dessus du relief et celle où il disparaît derrière.
Le téléphone n'a d'ombres portées que jusqu'à 170 m ; grâce à cette carte, une montagne met quand même toute sa vallée à l'ombre (shaders/monts.gdshaderinc).
Sortie : game/assets/world/monts.bin, 768 x 768 x 4 octets : lever et coucher (de 5 h à 19 h), altitude du sol, 255.   python tools/world/ombres_monts.py"""
import os, time
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'; N = 768; C = 12288 / N; H0, H1 = 5., 19.
def soleil(h): # même course que sun_vec() dans atmos.gd
    a = (h - 12) / 12 * np.pi; la, de = np.radians(38), np.radians(9); v = np.array([-np.sin(a) * np.cos(de), np.sin(la) * np.sin(de) + np.cos(la) * np.cos(de) * np.cos(a), np.cos(de) * np.sin(la) * np.cos(a) - np.sin(de) * np.cos(la)]); return v / np.linalg.norm(v)
def faire():
    t0 = time.time(); G = np.fromfile(W + 'height_hi.bin', np.uint16).reshape(6144, 6144).astype(np.float32) / 65535 * 1600 - 310; B = G.reshape(N, 8, N, 8); sol = B.mean((1, 3)); haut = np.maximum(B.max((1, 3)) * .7 + sol * .3, 0); sol = np.maximum(sol, 0)
    P = np.pad(haut, 1, mode='edge'); z, x = np.meshgrid(np.arange(N, dtype=np.float32), np.arange(N, dtype=np.float32), indexing='ij'); D = 30 * 1.16 ** np.arange(34); D = D[D < 3600]; T = np.arange(H0, H1 + .01, .2); L = np.zeros((len(T), N, N), np.float32)
    for k, h in enumerate(T):
        s = soleil(h); o = np.hypot(s[0], s[2])
        if s[1] < -.02: L[k] = -1; continue
        u = np.full((N, N), 9., np.float32); ta = s[1] / o
        for d in D: # marge du rayon au-dessus de chaque relief traversé, ramenée à un angle
            fx = np.clip(x + s[0] / o * d / C, 0, N - 1.01) + 1; fz = np.clip(z + s[2] / o * d / C, 0, N - 1.01) + 1; i, j = fx.astype(np.int32), fz.astype(np.int32); a, b = fx - i, fz - j; r = (P[j, i] * (1 - a) + P[j, i + 1] * a) * (1 - b) + (P[j + 1, i] * (1 - a) + P[j + 1, i + 1] * a) * b
            np.minimum(u, (sol + 3 + d * ta - r) / d, out=u)
        L[k] = np.clip(u, -1, 1)
    j = L > 0; mid = int(np.argmin(np.abs(T - 12))); M = np.where(j.any(0), np.where(j[mid], mid, np.argmax(L, 0)), -1); R = np.zeros((N, N, 4), np.uint8); R[..., 3] = 255; R[..., 2] = np.clip(np.round((sol + 310) / 1600 * 255), 0, 255); lev, cou = np.full((N, N), H1), np.full((N, N), H0); ok = M >= 0
    for sens, out in ((-1, lev), (1, cou)): # du plein jour vers le matin, puis vers le soir : premier passage à l'ombre
        k = M.copy(); viv = ok.copy(); out[ok] = T[M[ok]]
        for _ in range(len(T)):
            n = k + sens; v = viv & (n >= 0) & (n < len(T)); a = np.take_along_axis(L, np.clip(k, 0, len(T) - 1)[None], 0)[0]; b = np.take_along_axis(L, np.clip(n, 0, len(T) - 1)[None], 0)[0]; c = v & (b > 0); f = v & ~c; out[c] = T[n[c]]; out[f] = T[k[f]] + sens * .2 * a[f] / np.maximum(a[f] - b[f], 1e-6); viv = c; k = np.where(c, n, k)
            if not viv.any(): break
    R[..., 0] = np.round((lev - H0) / (H1 - H0) * 255); R[..., 1] = np.round((cou - H0) / (H1 - H0) * 255); R.tofile(W + 'monts.bin'); print('ombres des montagnes : à l’ombre à 8 h %d %%, à 12 h %d %%, à 17 h %d %% de la carte, %.0f s' % (*(100 * (1 - ((lev < h) & (cou > h)).mean()) for h in (8, 12, 17)), time.time() - t0))
if __name__ == '__main__': faire()
