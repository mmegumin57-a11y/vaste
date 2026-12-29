# Champ de brume du monde (512², 16 m) → brume.bin : densité, altitude de base, épaisseur, teinte (demi-flottants)
import numpy as np, json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'v3')); import patient
h = np.fromfile(os.environ.get('MONDE', 'build/v4/monde') + '/hfinal1.f32', '<f4').reshape(6144, 6144).reshape(768, 8, 768, 8); hm, hn = h.mean((1, 3)), h.min((1, 3)); lake = np.fromfile('game/assets/world/lake.bin', 'u1').reshape(768, 768) > 0; bio = np.fromfile('game/assets/world/surf.bin', 'u1')[:589824].reshape(768, 768)
def flou(a, s): f = np.fft.fftfreq(1280)[:, None], np.fft.rfftfreq(1280)[None]; p = np.pad(a, 256, mode='edge'); return np.fft.irfft2(np.fft.rfft2(p) * np.exp(-2 * (np.pi * s) ** 2 * (f[0] ** 2 + f[1] ** 2)), (1280, 1280))[256:1024, 256:1024]
def mini(a, r):
    for ax in (0, 1):
        o = a.copy()
        for k in range(1, r + 1):
            for sg in (-k, k): b = np.roll(a, sg, ax); i = [slice(None)] * 2; i[ax] = slice(0, sg) if sg > 0 else slice(sg, None); b[tuple(i)] = 1e9; o = np.minimum(o, b)
        a = o
    return a
w = np.maximum(hn, np.where(lake, 26., 0.)); base = flou(mini(w, 13), 9)
#          plaines ville désert neige lac plateau plage jungle volcan
D = np.array([.30, .07, .03, .80, 1.0, .34, .12, .62, .40]); E_ = np.array([10., 8, 10, 40, 11, 24, 8, 17, 30])
d, e = flou(D[bio], 9), flou(E_[bio], 9); near = flou(lake.astype(float), 10); d = np.maximum(d, np.clip(near * 1.6, 0, 1)); e = e * (1 - np.clip(near * 1.4, 0, 1)) + 12 * np.clip(near * 1.4, 0, 1); lk = np.clip(near * 2.2, 0, 1); base = base * (1 - lk) + 26 * lk
Z, X = np.mgrid[:768, :768] * 16. - 6136; J = json.load(open('game/assets/world/monuments.json')); t = 1.15 * np.exp(-((X - J['soleil'][0]) ** 2 + (Z - J['soleil'][2]) ** 2) / 1300 ** 2) - flou((bio == 8).astype(float), 12)
sea = (hm < -1) & ~lake; d = np.where(sea, np.minimum(d, .10), d); d = flou(d, 2)
open('game/assets/world/brume.bin', 'wb').write(np.stack([d, base, e, t], -1).astype('<f2').tobytes()); print('brume', d.max(), base.min(), base.max(), e.max())

alt = np.clip((hm - 230) / 120, 0, 1); m = lambda b, s: flou((bio == b).astype(float), s)
B = np.stack([np.clip(m(3, 3) * 1.15, 0, 1) * np.maximum(alt, .35), m(2, 3), np.clip(m(5, 4) + .45 * m(0, 4) + .35 * m(1, 3), 0, 1), m(1, 2)], -1); (np.clip(B, 0, 1) * 255).astype('u1').tofile('game/assets/world/bio.bin')
