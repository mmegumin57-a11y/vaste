# Texture de chaussée répétable, 12 m (travers) × 24 m (long) : fissures, joints bitumés, rustines, taches, usure de la peinture.
# route_a : R trait sombre (1 = rien), G ton (0,5 neutre), B bitume brillant, A tache d'huile. route_n : RG normale, B usure peinture, A grain grossier
import numpy as np, time
from PIL import Image
W, H = 2048, 4096; SX, SY = 12.0 / W, 24.0 / H; R = np.random.default_rng(11); T0 = time.time()
fy, fx = np.fft.fftfreq(H, SY)[:, None].astype(np.float32), np.fft.rfftfreq(W, SX)[None].astype(np.float32); FR = np.sqrt(fx * fx + fy * fy)
def bruit(lo, hi, p=1.0, an=1.0): # bruit périodique limité en fréquence (cycles par mètre)
    f = np.sqrt(fx * fx + (fy * an) ** 2); a = np.where((f >= lo) & (f <= hi), np.maximum(f, 1e-3) ** -p, 0); q = np.fft.irfft2(a * np.exp(2j * np.pi * R.random(a.shape)), (H, W)); q = q / q.std(); return q.astype(np.float32)
sst = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
X, Y = np.meshgrid((np.arange(W, dtype=np.float32) + .5) * SX, (np.arange(H, dtype=np.float32) + .5) * SY)
w1, w2, w3, w4 = bruit(.3, 14, 1.9), bruit(.3, 14, 1.9), bruit(3, 40, 1.2), bruit(3, 40, 1.2); wl, wm = bruit(.12, 1.1, 1.6), bruit(.12, 1.1, 1.6) # wl, wm : méandres doux des joints
def voro(nx, ny, wa, wb, u=None): # distance à l'arête de Voronoï la plus proche (m), périodique
    cx, cy = 12.0 / nx, 24.0 / ny; jx, jy = R.uniform(.08, .92, (ny, nx)).astype(np.float32), R.uniform(.08, .92, (ny, nx)).astype(np.float32); x, y = X + wa * (w1 if u is None else u[0]) + wb * w3, Y + wa * (w2 if u is None else u[1]) + wb * w4; ix, iy = np.floor(x / cx).astype(np.int32), np.floor(y / cy).astype(np.int32); d1 = np.full(X.shape, 1e9, np.float32); d2 = d1.copy(); a = [np.zeros(X.shape, np.float32) for _ in range(4)]
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            gx, gy = ix + ox, iy + oy; k = (gy % ny, gx % nx); px, py = (gx + jx[k]) * cx, (gy + jy[k]) * cy; d = (px - x) ** 2 + (py - y) ** 2; m = d < d1; m2 = (~m) & (d < d2); d2 = np.where(m, d1, np.where(m2, d, d2)); a[2] = np.where(m, a[0], np.where(m2, px, a[2])); a[3] = np.where(m, a[1], np.where(m2, py, a[3])); d1 = np.where(m, d, d1); a[0] = np.where(m, px, a[0]); a[1] = np.where(m, py, a[1])
    return (d2 - d1) / (2 * np.sqrt((a[2] - a[0]) ** 2 + (a[3] - a[1]) ** 2) + 1e-6)
from concurrent.futures import ThreadPoolExecutor
blk, fin, all_ = voro(4, 7, .13, .012), voro(13, 27, .06, .012), voro(60, 118, .016, .005); jnt = voro(3, 5, .22, .002, (wl, wm))
big, mid, sm = bruit(.08, .5, 1.0), bruit(.4, 3, 1.0), bruit(2, 14, .8)
line = lambda d, w: 1 - sst(w * .45, w, np.abs(d))
pr = sst(.45, .95, big + .35 * mid); pj = sst(.30, .42, bruit(.05, .22, 1.0)) * (1 - pr) # présence des grandes fissures
c_blk = line(blk, .0135 + .004 * sm) * pr; m_all = sst(.95, 1.35, bruit(.12, .9, 1.0) + .25 * mid); c_all = line(all_, .0085) * m_all; c_fin = line(fin, .0080) * sst(.9, 1.3, bruit(.15, 1, 1.) + .3 * mid) * .75
tr = np.full(X.shape, 9., np.float32) # fissures transversales thermiques
for y0 in (6.2, 19.4): d = Y - y0 - .07 * w2 - .012 * w4 - .10 * wl - .16 * np.sin(X * np.pi / 6 + y0); tr = np.where(np.abs(d) < np.abs(tr), d, tr)
c_tr = line(tr, .011 + .003 * sm)
ts = Y - 12.9 - .10 * wl - .004 * w4 - .12 * np.sin(X * np.pi / 6); seal = np.maximum(line(jnt, .030 + .005 * mid + .002 * sm) * pj, line(ts, .034 + .005 * mid + .002 * sm))
# rustines : rectangles d'enrobé neuf, bords bitumés
pat, edge = np.zeros(X.shape, np.float32), np.zeros(X.shape, np.float32)
for cx, cy, sx, sy, v in ((2.1, 3.0, 1.5, 3.4, -.17), (8.6, 7.6, 2.4, 1.6, .12), (5.2, 13.4, 1.1, 5.2, -.13), (10.3, 18.2, 1.4, 2.6, -.20), (3.2, 20.4, 2.6, 1.3, .10), (7.4, 22.6, .9, .9, -.16)):
    dx, dy = np.abs((X - cx + 6) % 12 - 6) - sx / 2, np.abs((Y - cy + 12) % 24 - 12) - sy / 2; d = np.maximum(dx, dy) + .006 * w3; m = 1 - sst(-.006, .006, d); pat = np.where(m > .5, v, pat); edge = np.maximum(edge, line(d + .012, .020 + .006 * sm)); dn_ = 1 - m; c_blk *= dn_; c_all *= dn_; c_fin *= dn_; seal *= dn_; c_tr *= dn_
crack = np.clip(np.maximum.reduce([c_blk * .9, c_all * .8, c_fin * .7, c_tr * .95]) * (1 - seal * .9), 0, 1); tar = np.clip(np.maximum(seal, edge * .8), 0, 1)
oil = np.zeros(X.shape, np.float32)
for n, r0, r1, s in ((520, .012, .045, .9), (90, .05, .16, .55), (26, .18, .5, .35)):
    for _ in range(n):
        x, y, r, e = R.uniform(0, 12), R.uniform(0, 24), R.uniform(r0, r1), R.uniform(1, 1.9); k = int(r * 2.2 * e / SX) + 2; ii, jj = np.arange(int(y / SY) - k, int(y / SY) + k), np.arange(int(x / SX) - k, int(x / SX) + k); yy, xx = (ii[:, None] * SY - y) / e, jj[None] * SX - x; I = np.ix_(ii % H, jj % W); d = np.sqrt(xx * xx + yy * yy) / r + .22 * mid[I]; oil[I] = np.maximum(oil[I], (1 - sst(.45, 1.25, d)) * s * R.uniform(.5, 1))
gr = bruit(8, 80, .35); grc = bruit(30, 85, 0); tone = .5 + pat + .034 * big + .022 * mid + .020 * sm + .048 * gr; hgt = gr * .16 + grc * .10 - crack * 2.6 + tar * .9 + np.where(pat != 0, .5, 0) - c_all * .6
gx, gy = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)), (np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)); k = .30; nx, ny = -gx * k, -gy * k; l = np.sqrt(nx * nx + ny * ny + 1); wear = np.clip(.5 + .20 * mid + .16 * sm + .15 * gr + .10 * big - crack * .5, 0, 1)
u8 = lambda a: np.clip(a * 255 + .5, 0, 255).astype(np.uint8); O = 'game/assets/textures/'
Image.fromarray(np.dstack([u8(1 - crack), u8(tone), u8(tar), u8(oil)]), 'RGBA').save(O + 'route_a.png', compress_level=1); Image.fromarray(np.dstack([u8(nx / l * .5 + .5), u8(ny / l * .5 + .5), u8(wear), u8(.5 + .22 * gr + .12 * grc)]), 'RGBA').save(O + 'route_n.png', compress_level=1)
v = Image.fromarray(u8(np.clip((.42 * (tone * 2) * (1 - crack * .8) * (1 - oil * .5)) * (1 - tar * .8), 0, 1))); v.resize((512, 1024), Image.LANCZOS).crop((0, 0, 512, 1024)).save('build/route_apercu.png'); print('route %.1f s' % (time.time() - T0))
