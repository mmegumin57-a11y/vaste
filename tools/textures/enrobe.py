# Enrobé routier : granulats de 5 à 13 mm serrés dans le bitume, usés à plat par les roues. 1,9 m répétable, 1024 px.
# asphalt_a : RGB teinte, A ton (0,5 neutre) ; asphalt_n : RG normale, B rugosité, A creux
import numpy as np, time
from PIL import Image
N, T, C = 1024, 1.9, 176; R = np.random.default_rng(5); t0 = time.time(); c = T / C; px = T / N
f = np.fft.fftfreq(N, px)[:, None]; g = np.fft.rfftfreq(N, px)[None]; F = np.sqrt(f * f + g * g)
def bruit(lo, hi, p): a = np.where((F >= lo) & (F <= hi), np.maximum(F, 1e-3) ** -p, 0); q = np.fft.irfft2(a * np.exp(2j * np.pi * R.random(a.shape)), (N, N)); return q / q.std()
st = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
X, Y = np.meshgrid((np.arange(N) + .5) * px, (np.arange(N) + .5) * px); X = X + bruit(60, 260, .4) * .0005; Y = Y + bruit(60, 260, .4) * .0005
jx, jy = R.uniform(.05, .95, (C, C)), R.uniform(.05, .95, (C, C)); w = (R.uniform(-1, 1, (C, C)) * .0042) * np.abs(R.uniform(-1, 1, (C, C))) ** .5; w = np.sign(w) * w * w * 1.6 # taille : diagramme de puissance
ix, iy = np.floor(X / c).astype(int), np.floor(Y / c).astype(int); d1 = np.full(X.shape, 1e9); d2 = d1.copy(); q1 = np.zeros((4,) + X.shape); q2 = q1.copy()
for oy in range(-2, 3):
    for ox in range(-2, 3):
        gx, gy = ix + ox, iy + oy; k = (gy % C, gx % C); sx, sy = (gx + jx[k]) * c, (gy + jy[k]) * c; d = (sx - X) ** 2 + (sy - Y) ** 2 - w[k]; v = np.stack([sx, sy, k[0], k[1]]); m = d < d1; m2 = ~m & (d < d2)
        d2 = np.where(m, d1, np.where(m2, d, d2)); q2 = np.where(m, q1, np.where(m2, v, q2)); d1 = np.where(m, d, d1); q1 = np.where(m, v, q1)
e = (d2 - d1) / (2 * np.sqrt((q2[0] - q1[0]) ** 2 + (q2[1] - q1[1]) ** 2) + 1e-7) # distance au bord du caillou
K = (q1[2].astype(int), q1[3].astype(int)); ton = R.choice(4, (C, C), p=[.58, .21, .16, .05]); ton = np.array([.44, .31, .59, .74])[ton] * R.lognormal(0, .13, (C, C)); chaud = R.normal(0, 1, (C, C)); prof = R.random((C, C)) # certains cailloux restent noyés
nu = st(.0004, .0016, e + (prof[K] - .62) * .0016 + .0003 * bruit(80, 270, .3)) * st(.02, .20, prof[K] + .10 * bruit(3, 25, .8)); gr = bruit(120, 268, 0)
t = (.225 + .035 * gr) * (1 - nu) + (ton[K] * (1 + .10 * gr) + .012 * bruit(1, 6, 1)) * nu; t *= 1 + .035 * bruit(.6, 4, 1); t = np.clip(.5 + (t - t.mean()) * 1.05, 0, 1)
h = nu * (st(0, .0030, e) * .8 + .2) * .0016 + gr * .00006; gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * px); s = .62; l = np.sqrt(1 + (gx * s) ** 2 + (gy * s) ** 2)
u8 = lambda a: np.clip(a * 255 + .5, 0, 255).astype(np.uint8); col = np.stack([1 + .035 * chaud[K] * nu, np.ones(X.shape), 1 - .045 * chaud[K] * nu], -1) * ((.045 + .30 * t ** 1.6) ** (1 / 1.6))[..., None] * .67
Image.fromarray(np.dstack([u8(col), u8(t)]), 'RGBA').save('build/textures/asphalt_a.png'); Image.fromarray(np.dstack([u8(-gx * s / l * .5 + .5), u8(gy * s / l * .5 + .5), u8(.86 - .16 * nu), u8(.66 + .34 * nu)]), 'RGBA').save('build/textures/asphalt_n.png'); print('enrobé %.1f s, ton %.3f ± %.3f' % (time.time() - t0, t.mean(), t.std()), col.mean((0, 1)))
