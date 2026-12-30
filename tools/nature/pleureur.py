# Cerisier pleureur géant du Val des Pétales : texture des rameaux fleuris (pleureur_a.png, pleureur_n.png) et trois arbres, de près et de loin (pleureur.vmsh).   python tools/nature/pleureur.py [tex] [arbres]
# Même format que les autres arbres : écorce à uv.y > 50 ; couleur : r ombre douce, g frémissement, b balancement, a hasard.
import numpy as np, math, struct, sys
from PIL import Image, ImageDraw
def flou(v, s): f = np.fft.fftfreq(v.shape[0])[:, None], np.fft.rfftfreq(v.shape[1])[None]; return np.fft.irfft2(np.fft.rfft2(v) * np.exp(-2 * (np.pi * s) ** 2 * (f[0] ** 2 + f[1] ** 2)), v.shape)
A = 'game/assets/'; quoi = sys.argv[1:] or ['tex', 'arbres']
if 'tex' in quoi:
    r = np.random.default_rng(5); N, K = 1024, 2; im = Image.new('RGBA', (N * K, N * K), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    CL = [np.array(c, float) for c in ((252, 244, 249), (246, 230, 240), (240, 216, 230), (234, 204, 222))]
    def fleur(x, y, s, k): # k : 0 au fond, 1 devant
        c = CL[r.integers(4)] * (.60 + .40 * k) * r.uniform(.94, 1.04); a0 = r.uniform(0, 6.28); e = r.uniform(.55, 1)
        for q in range(5): a = a0 + q * 1.2566; px, py = x + math.cos(a) * s * .55, y + math.sin(a) * s * .55 * e; t = s * .46; cc = tuple(int(min(255, v * r.uniform(.93, 1.03))) for v in c); d.ellipse([px - t, py - t, px + t, py + t], fill=cc + (255,))
        t = s * .17; d.ellipse([x - t, y - t, x + t, y + t], fill=(206, 128, 150, 255))
    def rameau(x0, y0, L, s, marge): # un rameau qui pend : tige fine, fleurs serrées en haut, plus rares vers le bas
        w = r.uniform(4, 13) * K; ph = r.uniform(0, 6.28); f = r.uniform(1.2, 2.6); X = lambda t: x0 + w * math.sin(ph + t * f * 3.1) * t; P = [(X(t), y0 + L * t) for t in np.linspace(0, 1, 26)]; d.line(P, fill=(104, 78, 80, 255), width=2 * K)
        n = int(L / (6.4 * K))
        for k in (0, 1):
            for i in range(n):
                t = (i + r.random()) / n; e = (1 - t * .62); 
                if r.random() > .97 - .30 * t: continue
                fleur(X(t) + r.normal(0, 6.5 * K) * e, y0 + L * t, s * K * r.uniform(.75, 1.15) * (1 - .22 * t), k * r.uniform(.7, 1) + (1 - k) * r.uniform(.05, .4))
    for c in range(3): # trois rideaux de rameaux
        x0 = c * 256 * K; o = Image.new('L', im.size, 0)
        for i in range(13): u = (i + .5 + r.uniform(-.3, .3)) / 13; L = (N - 46) * K * r.uniform(.48, .97) * (1 - .34 * abs(u * 2 - 1) ** 3); rameau(x0 + (18 + u * 220) * K, 16 * K, L, 5.6, 0)
    for c in range(4): # quatre touffes pour le dessus de l'arbre
        cx, cy = (768 + 128) * K, (c * 256 + 128) * K
        for k, m in ((0, 420), (1, 560)):
            for i in range(m):
                a = r.uniform(0, 6.28); q = r.random() ** .55 * (104 + 14 * math.sin(a * 5 + c)) * K; fleur(cx + math.cos(a) * q, cy + math.sin(a) * q * .82, 5.6 * K * r.uniform(.8, 1.2), k * r.uniform(.7, 1) + (1 - k) * r.uniform(.1, .45))
    a = np.asarray(im).astype(float); al = a[..., 3:] / 255; a = a.reshape(N, K, N, K, 4); p = (a[..., :3] * a[..., 3:] / 255).mean((1, 3)); q = (a[..., 3:] / 255).mean((1, 3)); col = p / np.maximum(q, 1e-4); moy = p.sum((0, 1)) / q.sum()
    f = np.where(q > .02, col, 0); g = (q > .02).astype(float) # couleur prolongée sous les trous : pas de liseré sombre
    for s in (2, 6, 18): F = lambda v: flou(v, s); fl = np.stack([F(f[..., i] * g[..., 0]) for i in range(3)], -1); gl = F(g[..., 0])[..., None]; m = (g < .5) & (gl > .02); f = np.where(m, fl / np.maximum(gl, 1e-4), f); g = np.where(m, 1, g)
    f = np.where(g > .5, f, moy); Image.fromarray(np.concatenate([f, q * 255], -1).clip(0, 255).astype(np.uint8), 'RGBA').save(A + 'textures/pleureur_a.png')
    h = q[..., 0] * (.6 + .4 * f.mean(-1) / 255); gy, gx = np.gradient(flou(h, 1.6))
    n = np.stack([.5 - gx * 2.2, .5 + gy * 2.2, np.full_like(h, .86), .45 + .55 * f.mean(-1) / 250], -1); Image.fromarray((n * 255).clip(0, 255).astype(np.uint8), 'RGBA').save(A + 'textures/pleureur_n.png'); print('texture', moy.round(), 'plein à %.0f %%' % (100 * q.mean()))
class M:
    def __init__(s): s.P, s.N, s.U, s.C, s.I = [], [], [], [], []
    def quad(s, p, n, u, c): b = len(s.P); s.P += p; s.N += n; s.U += u; s.C += c; s.I += [b, b + 1, b + 2, b, b + 2, b + 3]
    def tube(s, L, R, k, bend): # branche : écorce à uv.y > 50
        X = None; pr = None; l = 0
        for i, p in enumerate(L):
            t = L[min(len(L) - 1, i + 1)] - L[max(0, i - 1)]; t = t / np.linalg.norm(t)
            if X is None: X = np.cross(t, [0, 0, 1.] if abs(t[2]) < .9 else [1., 0, 0])
            X = X - t * X.dot(t); X /= np.linalg.norm(X); Y = np.cross(t, X); l += 0 if not i else np.linalg.norm(p - L[i - 1]); ring = []
            for j in range(k + 1): a = j / k * 6.28318; n = X * math.cos(a) + Y * math.sin(a); ring.append((p + n * R[i] * (1 + .10 * math.sin(a * 3 + i * .7)), n, (j / k * max(1, round(R[0] * 2.6)), 100 + l * .32)))
            if pr:
                for j in range(k): q = [pr[j], ring[j], ring[j + 1], pr[j + 1]]; s.quad([v[0] for v in q], [v[1] for v in q], [v[2] for v in q], [(210, 0, int(bend(v[0]) * 255), 128) for v in q])
            pr = ring
def arbre(seed, H, W, loin): # H : hauteur, W : rayon de la couronne
    r = np.random.default_rng(seed); m = M(); c0 = np.array([0, H * .50, 0]); bend = lambda p: .30 * max(0, p[1] / H) ** 2
    T = [np.array([0, -1.2, 0])]; an = r.uniform(0, 6.28); 
    for i in range(1, 9): t = i / 8; T.append(np.array([math.cos(an + t * 1.6) * H * .055 * math.sin(t * 2.6), H * .46 * t, math.sin(an + t * 1.6) * H * .055 * math.sin(t * 2.6)]))
    rt = H * .042; m.tube(T, [rt * (1.9 if i == 0 else 1.42 if i == 1 else 1.12 - .055 * i) for i in range(9)], 5 if loin else 11, bend); Br = []; nb = 7
    for b in range(nb):
        a = b / nb * 6.28318 + r.uniform(-.3, .3) + an; R_ = W * r.uniform(.74, 1.0); y1 = H * r.uniform(.80, .97); s0 = T[5 + b % 4]; L = []; w = r.uniform(-.35, .35)
        for i in range(9): t = i / 8; q = a + w * t; e = R_ * t ** .86; y = s0[1] + (y1 - s0[1]) * math.sin(min(1, t * 1.32) * 1.5708) - H * .12 * max(0, t - .62) ** 1.4 * 3; L.append(np.array([s0[0] + math.cos(q) * e, y, s0[2] + math.sin(q) * e]))
        m.tube(L, [rt * (.60 - .058 * i) for i in range(9)], 4 if loin else 7, bend); Br.append((L, 1.))
        for k in range(3): # rameaux porteurs
            i0 = 3 + k + (r.random() < .5); p = L[min(i0, 7)]; dq = a + w * i0 / 8 + (1 if k % 2 else -1) * r.uniform(.5, 1.15); l = W * r.uniform(.30, .52); S = []
            for i in range(6): t = i / 5; S.append(p + np.array([math.cos(dq) * l * t, H * .10 * math.sin(t * 2.5) - H * .05 * t * t, math.sin(dq) * l * t]))
            if not loin: m.tube(S, [rt * (.22 - .03 * i) for i in range(6)], 5, bend)
            Br.append((S, .85))
    # cime : deux branches presque droites
    for k in range(2): a = r.uniform(0, 6.28); S = [T[8] + np.array([math.cos(a) * W * .22 * t, H * .50 * t, math.sin(a) * W * .22 * t]) for t in np.linspace(0, 1, 6)]; m.tube(S, [rt * (.55 - .09 * i) for i in range(6)], 4 if loin else 7, bend); Br.append((S, .9))
    def nor(p, dn=0.): v = (p - c0) / np.array([W, H * .55, W]); v = v / max(1e-3, np.linalg.norm(v)); v = v + np.array([0, .35 - dn, 0]); return v / np.linalg.norm(v)
    def ao(p): q = np.linalg.norm((p - c0) / np.array([W * 1.02, H * .56, W * 1.02])); return min(1, max(.34, .30 + .72 * q ** 1.5)) * (.80 + .20 * min(1, max(0, p[1] / H * 1.5)))
    def rideau(p, l, w, yaw):
        sd = np.array([math.cos(yaw), 0, math.sin(yaw)]); out = np.array([p[0], 0, p[2]]); out /= max(1e-3, np.linalg.norm(out)); c = r.integers(3); u0, u1 = c * .25 + .006, c * .25 + .244; 
        if r.random() < .5: u0, u1 = u1, u0
        n = 1 if loin else 2; h = int(r.uniform(0, 255)); pr = None
        for i in range(n + 1):
            t = i / n; q = p + np.array([0, .25 - l * t, 0]) + out * l * .10 * t * (1 - .5 * t); ww = w * (.5 - .10 * t); v = .012 + .97 * t; row = [(q - sd * ww, (u0, v)), (q + sd * ww, (u1, v))]
            if pr:
                Q = [pr[0], pr[1], row[1], row[0]]; T_ = [(i - 1) / n, (i - 1) / n, t, t]; m.quad([x[0] for x in Q], [nor(x[0], .25 * k) for x, k in zip(Q, T_)], [x[1] for x in Q], [(int(255 * ao(x[0])), int(255 * (.15 + .85 * k)), int(255 * min(1, bend(x[0]) + .10 + .55 * k)), h) for x, k in zip(Q, T_)])
            pr = row
    def touffe(p, s):
        v = nor(p) + r.normal(0, .35, 3); v /= np.linalg.norm(v); x = np.cross(v, r.normal(0, 1, 3)); x /= np.linalg.norm(x); y = np.cross(v, x); c = r.integers(4); h = int(r.uniform(0, 255)); Q = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; P = [p + x * s * a + y * s * b for a, b in Q]; m.quad(P, [nor(q) for q in P], [(.75 + .25 * (.5 + .48 * a), (c + .5 + .48 * b) / 4) for a, b in Q], [(int(255 * ao(q)), 60, int(255 * (bend(q) + .08)), h) for q in P])
    pas = 2.1 if loin else .82
    for S, k in Br:
        l = [0]; [l.append(l[-1] + np.linalg.norm(b - a)) for a, b in zip(S, S[1:])]; l = np.array(l); d = l[-1] * (.22 if k == 1. else .10)
        while d < l[-1]:
            p = np.array([np.interp(d, l, [q[i] for q in S]) for i in range(3)]); e = math.hypot(p[0], p[2]) / W; L_ = min(p[1] - H * r.uniform(.06, .24), H * r.uniform(.24, .56) * (.62 + .5 * e))
            for _ in range(1 if loin else 2): rideau(p + r.normal(0, .3, 3) * (1, .4, 1), L_ * r.uniform(.75, 1.1), H * (.20 if loin else .125) * r.uniform(.85, 1.2), r.uniform(0, 3.14))
            if r.random() < (.9 if loin else .8): touffe(p + np.array([0, H * .016, 0]) + r.normal(0, H * .014, 3), H * (.105 if loin else .070) * r.uniform(.8, 1.25))
            d += pas * H / 20 * r.uniform(.8, 1.2)
    return m
if 'arbres' in quoi:
    S = []
    for nom, seed, H, W in (('a', 3, 20., 11.5), ('b', 8, 20., 13.5), ('c', 21, 20., 10.)):
        for k in (0, 1): m = arbre(seed, H, W, k == 1); S.append((nom + str(k), m)); print(nom, k, len(m.P), 'sommets', len(m.I) // 3, 'triangles')
    b = b'VMSH' + struct.pack('<I', len(S))
    for n, m in S: b += n.encode().ljust(32, b'\0') + struct.pack('<3I', len(m.P), len(m.I), 0) + np.array(m.P, '<f4').tobytes() + np.array(m.N, '<f4').tobytes() + np.array(m.U, '<f4').tobytes() + np.array(m.C, 'u1').tobytes() + np.array(m.I, '<i4').tobytes()
    open(A + 'models/pleureur.vmsh', 'wb').write(b); print('pleureur.vmsh', len(b) // 1024, 'ko')
