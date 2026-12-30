# V3, étape 1 bis : autoroute en boucle, bretelles, nouvelles liaisons, pistes et sentiers (tâches A3, A4 et A5 de docs/FEUILLE_DE_ROUTE.md).
#   python tools/world/v3/voies.py            (après relief.py, avant infra.mjs)
# Lit le relief et les routes de relief.py (build/v4/h4096_relief.f32, neuf_relief.u8, routes_relief.json), les tracés de tools/world/v3/voies.json et de liaisons.json (chemins.mjs).
# Écrit build/v4/w/h4096.f32, build/v4/neuf.u8, tools/world/v3/routes.json et build/v4/voies_plan.json (échangeurs, aires, péages : autoroute.mjs les construit).
import patient
import json, math, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')); sys.path[:0] = ['tools/world/v3', 'tools/world']
from bruit import spline, ss, fbm
from riviere import RV, bord, grille
M = 6144; H = np.fromfile('build/v4/h4096_relief.f32', np.float32).reshape(M, M).astype(np.float64); NEUF = np.fromfile('build/v4/neuf_relief.u8', np.uint8).reshape(M, M); L = json.load(open('build/v4/routes_relief.json', encoding='utf8')); log = lambda s: print('  ' + s)
PLAN = json.load(open('tools/world/v3/voies.json', encoding='utf8')); DO, DR = np.load('build/v4/cache_dist.npy'); LAC = np.fromfile('game/assets/world/lake.bin', 'u1').reshape(768, 768) > 0; LAC |= np.fromfile('build/v4/lacs.u8', 'u1').reshape(768, 768) > 0 if os.path.exists('build/v4/lacs.u8') else False; LAVE = np.fromfile('build/v4/lave4.f32', np.float32).reshape(3072, 3072) if os.path.exists('build/v4/lave4.f32') else np.zeros((3072, 3072), np.float32)
ROUTES = {r['id']: r for r in json.load(open('build/v4/base/roads.json', encoding='utf8'))}; ROUTES.update({r['id']: r for r in L}) # tracé fini des routes existantes
def lit(A, x, z, c=2.): n = A.shape[0]; u = np.clip((np.asarray(x) + 6144) / c, 0, n - 1.01); v = np.clip((np.asarray(z) + 6144) / c, 0, n - 1.01); i, j = u.astype(int), v.astype(int); a, b = u - i, v - j; return (A[j, i] * (1 - a) + A[j, i + 1] * a) * (1 - b) + (A[j + 1, i] * (1 - a) + A[j + 1, i + 1] * a) * b
RIVE = grille() # distance au bord de la rivière
for r in ROUTES.values(): # une route d'avant qui enjambe la rivière : un pont, même là où un remblai la barrait
    n_ = [i for i, p in enumerate(r['p']) if len(p) > 3 and not p[3] and p[1] - float(H[int((p[2] + 6144) / 2), int((p[0] + 6144) / 2)]) > 1.5 and RIVE[int((p[2] + 6144) / 4), int((p[0] + 6144) / 4)] < 45]
    for i in n_: r['p'][i][3] = 'bridge'
def eau(x, z): d_, y_, _ = bord(x, z, 4.); return np.where(d_ < 1.5, y_, np.where(LAC[np.clip(((np.asarray(z) + 6144) / 16).astype(int), 0, 767), np.clip(((np.asarray(x) + 6144) / 16).astype(int), 0, 767)], 26., 0.))
def repere(P, boucle=False): # tangente et droite en chaque point (x, z)
    d = (np.roll(P, -1, 0) - np.roll(P, 1, 0)) if boucle else np.gradient(P, axis=0); t = d / np.maximum(1e-6, np.linalg.norm(d, axis=1))[:, None]; return t, np.stack([-t[:, 1], t[:, 0]], 1)
def absc(P): return np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, [0, -1]], axis=0).T))]
def croisements(A, B, YB=None): # points où la ligne A (x, z) coupe la ligne B : (indice sur A, indice sur B, x, z)
    O = []
    for i in range(len(A) - 1):
        a, b = A[i], A[i + 1]; n = np.nonzero((np.abs(B[:-1, 0] - a[0]) < 40) & (np.abs(B[:-1, 1] - a[1]) < 40))[0]
        for j in n:
            r, s, q = b - a, B[j + 1] - B[j], B[j] - a; k = r[0] * s[1] - r[1] * s[0]
            if abs(k) < 1e-9: continue
            t, u = (q[0] * s[1] - q[1] * s[0]) / k, (q[0] * r[1] - q[1] * r[0]) / k
            if 0 <= t < 1 and 0 <= u < 1: O.append((i + t, j + u, *(a + r * t)))
    return O
def profil(P, larg, pente=.075, fixe=None, boucle=False, gene=(), force=(), pas=20., dy=.2, pont=(6., 7., .05), tunnel=15., mini=None, bande=None, libre=()): # altitude la moins chère : remblai, déblai, pont ou tunnel, pente limitée ; gene = [(x, z, rayon, altitude, écart)]
    S = absc(P); n = int(max(3, round(S[-1] / pas))); s = np.linspace(0, S[-1], n + 1); X = np.stack([np.interp(s, S, P[:, c]) for c in (0, -1)], 1); t, r = repere(X); hw = larg / 2 + 2; h = np.stack([lit(H, X[:, 0] + r[:, 0] * u, X[:, 1] + r[:, 1] * u) for u in (-hw, 0, hw)]); e = eau(X[:, 0], X[:, 1]); mou = h.mean(0) < e + .5; sol = np.maximum(h.mean(0), e)
    lo = max(-2., min(sol.min(), *( [v for v in (fixe or ()) if v is not None] or [1e9])) - 20); Y = np.arange(lo, max(sol.max(), *( [v for v in (fixe or ()) if v is not None] or [-1e9])) + 40, dy); D = Y[None] - sol[:, None]; a, b, c_ = pont
    C = np.where(D >= 0, np.where(D < a, 1 + .25 * D, b + c_ * D), np.where(D > -tunnel, 1 + .5 * -D, 1 + .5 * tunnel + 8)); C = np.where(mou[:, None] & (D < np.where(lit(RIVE, X[:, 0], X[:, 1], 4.) < 6, 2.4, 6.)[:, None]), 60, C) # au-dessus de l'eau : 6 m, ou 2,4 m sur la rivière
    if mini is not None: C = np.where(D < mini, 200, C)
    if bande is not None: lo_, hi_ = np.array([bande(*v) for v in X]).T; C = C + np.where(Y[None] < lo_[:, None], 60 + 60 * (lo_[:, None] - Y[None]), np.where(Y[None] > hi_[:, None], 60 + 60 * (Y[None] - hi_[:, None]), 0)) # altitudes permises, point par point
    do = lit(DO, X[:, 0], X[:, 1], 4.)
    for lx, lz, lr in libre: do = np.where(np.hypot(X[:, 0] - lx, X[:, 1] - lz) < lr, 99., do) # sous un pont : la voie est libre
    C += np.where((do[:, None] < hw + 10) & (D < 24) & (D > -tunnel), (hw + 10 - np.minimum(do, hw + 10))[:, None] * 2., 0)
    for gx, gz, gr, gy, ge in gene: k = np.hypot(X[:, 0] - gx, X[:, 1] - gz) < gr; C[k] += np.where(np.abs(Y - gy) < ge, 120, 0)[None]
    for gx, gz, gr, gy, *_ in force: k = np.hypot(X[:, 0] - gx, X[:, 1] - gz); i = int(k.argmin()); k = (k < gr) | (np.arange(len(k)) == i); C[k] = np.minimum(C[k], 1) + (70 * np.abs(Y - gy))[None] # carrefour : à la hauteur de l'autre route
    q = int(pente * (s[1] - s[0]) / dy); i0 = int(round((fixe[0] - lo) / dy)) if fixe and fixe[0] is not None else (int(round((sol[0] + .6 - lo) / dy)) if boucle else None); i1 = i0 if boucle else (int(round((fixe[1] - lo) / dy)) if fixe and fixe[1] is not None else None)
    V = np.full(len(Y), 1e9); V[slice(None) if i0 is None else i0] = 0; V = V + C[0] * (0 if i0 is not None else 1); B = np.zeros((n + 1, len(Y)), np.int16)
    for i in range(1, n + 1):
        W = np.full(len(Y), 1e9)
        for g in range(-q, q + 1):
            T = np.full(len(Y), 1e9)
            if g > 0: T[g:] = V[:-g]
            elif g < 0: T[:g] = V[-g:]
            else: T = V.copy()
            T += .10 * g * g * (6 / max(q, 1)) ** 2 * .5; m = T < W; W[m] = T[m]; B[i][m] = g
        V = W + C[i]
    j = i1 if i1 is not None else int(V.argmin()); y = np.zeros(n + 1)
    for i in range(n, -1, -1): y[i] = Y[j]; j -= int(B[i][j])
    if boucle:
        for _ in range(5): y = (np.r_[y[-2], y[:-1]] + 2 * y + np.r_[y[1:], y[1]]) / 4
    else:
        for _ in range(4): y[1:-1] = (y[:-2] + 2 * y[1:-1] + y[2:]) / 4
        if fixe: y[0] = fixe[0] if fixe[0] is not None else y[0]; y[-1] = fixe[1] if fixe[1] is not None else y[-1]
    if boucle: k_ = np.interp(S, np.r_[s - S[-1], s[1:], s[1:] + S[-1]], np.r_[y, y[1:], y[1:]]); w = np.ones(5) / 5; k_ = np.convolve(np.r_[k_[-3:-1], k_, k_[1:3]], w, 'valid'); return k_
    return np.interp(S, s, y)
def genres(P, y, larg, boucle=False, tunnels=True, haut=6.): # '' au sol, 'bridge' ou 'tunnel' : d'après la hauteur au-dessus du terrain
    t, r = repere(P); S = absc(P); h = np.stack([lit(H, P[:, 0] + r[:, 0] * u, P[:, 1] + r[:, 1] * u) for u in (-larg / 2 - 1, 0, larg / 2 + 1)]); e = eau(P[:, 0], P[:, 1]); D = y - np.minimum(h.mean(0), h[1]); eaux = (h.min(0) < e + .4); tu = (h.min(0) - y > 11.5) & tunnels; po = (D > haut) | eaux; k = np.where(tu, 2, np.where(po, 1, 0))
    def serie(v, l, par=0): # suites plus courtes que l mètres : remplacées
        i = 0
        while i < len(k):
            j = i
            while j + 1 < len(k) and k[j + 1] == k[i]: j += 1
            if k[i] == v and S[j] - S[i] < l and i > 0 and j < len(k) - 1 and not (v == 0 and (k[i - 1] == 2 or k[j + 1] == 2 or k[i - 1] != k[j + 1])): k[i:j + 1] = par if v else k[i - 1]
            i = j + 1
    serie(0, 45); serie(2, 85); serie(1, 24)
    return np.array(['', 'bridge', 'tunnel'])[k]
D1 = np.full((M, M), 999., np.float32); Y1 = np.zeros((M, M), np.float32); CS = np.zeros((M, M), np.float32); FS = np.zeros((M, M), np.float32); CAP = np.full((M, M), 9e3, np.float32); PO = np.full((M, M), 64, np.float32); AU = None
def terrasser(P3, K, larg, deblai=.95, remblai=.55, R=64, acc=2.2): # note, autour des parties posées au sol, la distance au bord et l'altitude de la chaussée ; talus() taille ensuite le relief
    for a, b, k, k2 in zip(P3[:-1], P3[1:], K[:-1], K[1:]):
        if k == 'tunnel' and k2 == 'tunnel': continue
        if k2 == 'tunnel': k2 = k # jusqu'au pied de l'entrée du tunnel
        elif k == 'tunnel': k = k2
        pont_ = bool(k and k2); q = (36 if pont_ else R) + larg / 2 + acc; i0, i1 = [int(np.clip((v + 6144) // 2, 0, M - 1)) for v in (min(a[0], b[0]) - q, max(a[0], b[0]) + q + 2)]; j0, j1 = [int(np.clip((v + 6144) // 2, 0, M - 1)) for v in (min(a[2], b[2]) - q, max(a[2], b[2]) + q + 2)]; X, Z = np.arange(i0, i1)[None] * 2. - 6144, np.arange(j0, j1)[:, None] * 2. - 6144; dx, dz = b[0] - a[0], b[2] - a[2]; t = np.clip(((X - a[0]) * dx + (Z - a[2]) * dz) / (dx * dx + dz * dz + 1e-9), 0, 1)
        d = np.hypot(X - a[0] - dx * t, Z - a[2] - dz * t) - larg / 2 - acc; s = np.s_[j0:j1, i0:i1]
        if pont_: CAP[s] = np.minimum(CAP[s], np.where(d < 34, a[1] + (b[1] - a[1]) * t - .25 + .95 * np.maximum(0, d), 9e3)); continue # sous un pont, rien n'est remblayé, mais la colline ne dépasse pas du tablier
        m = (d < D1[s]) & (d < R); PO[s] = np.where(m, R, PO[s]); D1[s] = np.where(m, d, D1[s]); # PO : portée du terrassement ; le talus rejoint le sol avant elle, sinon il laisse un mur droit au bord du carré calculé
        Y1[s] = np.where(m, a[1] + (b[1] - a[1]) * t, Y1[s]); CS[s] = np.where(m, deblai, CS[s]); FS[s] = np.where(m, remblai, FS[s])
def talus(): # déblais et remblais en pente, avec un peu de relief ; les routes et les bâtiments existants gardent leur sol
    global H
    n = 0
    for j in range(0, M, 768):
        for i in range(0, M, 768):
            s = np.s_[j:j + 768, i:i + 768]; d = D1[s]
            if not ((d < 60).any() or (CAP[s] < 8e3).any()): continue
            X, Z = np.meshgrid(np.arange(i, i + 768) * 2. - 6144, np.arange(j, j + 768) * 2. - 6144); h = H[s]; e = np.maximum(0, d); g = e * (1 + .35 * fbm(X / 23, Z / 23, 3, 61)); ha = Y1[s] - .15 + CS[s] * g * (.75 + .25 * ss(0, 16, e)); ba = Y1[s] - .15 - FS[s] * g; po = PO[s]; n_ = np.where(d < po, np.clip(h, np.minimum(ba, ha), ha), h); n2 = np.minimum(h, CAP[s]); lib = ss(3, 14, np.minimum(lit(DO, X.ravel(), Z.ravel(), 4.), AU[s].ravel() if AU is not None else 99)).reshape(X.shape); f = np.where(po > 60, ss(60, 44, e), ss(0, 1, (po * .93 - e) / (po * .58))); ri_ = lit(RIVE, X.ravel(), Z.ravel(), 4.).reshape(X.shape); f = np.where(n_ > h, f * ss(-1.5, 3, ri_), f); g_ = h + (n_ - h) * lib * f; # aucun remblai dans la rivière
            g_ = np.where(n2 < h, np.minimum(g_, h + (n2 - h) * lib), g_); m = np.abs(g_ - h) > .05; H[s] = g_; NEUF[s] |= m.astype(np.uint8); n += m.sum()
    log('terrassements : %.2f km²' % (n * 4e-6))
def route(id, nom, t, w, P3, K, **k): L.append(dict(id=id, name=nom, t=t, w=w, p=[[round(float(v), 2) for v in p] + [str(q)] for p, q in zip(P3, K)], v3=1, voie=1, **k)); ROUTES[id] = L[-1]
def degager(P, r, bout): # une piste qui longe sa route de départ commence là où elle la quitte vraiment
    if r is None: return P
    Q = P[::-1] if bout else P; B_ = np.array([p[:3] for p in ROUTES[r]['p']], float)[:, [0, 2]]; a, b = B_[:-1], B_[1:]; d = b - a; t = np.clip(((Q[:, None] - a[None]) * d[None]).sum(2) / np.maximum(1e-6, (d * d).sum(1))[None], 0, 1); e = np.linalg.norm(Q[:, None] - a[None] - d[None] * t[..., None], axis=2).min(1); s = absc(Q); w = ROUTES[r]['w'] / 2; c = 0
    for i in range(1, len(Q)):
        if s[i] > s[-1] * .6 or s[i] - s[c] > 60: break
        if e[i] < w - .5: c = i
    if s[c] < 14: return P
    log('DEGAGE %s : %.0f m le long de %s' % ('fin' if bout else 'début', s[c], r)); Q = Q[c:]; return Q[::-1] if bout else Q
def bilan(nom, P3, K): S = absc(P3); l = np.diff(S); g = np.abs(np.diff(P3[:, 1])) / np.maximum(l, .1); log('%s : %.2f km, ponts %d m, tunnels %d m, pente max %.1f %%, de %.0f à %.0f m' % (nom, S[-1] / 1000, l[np.asarray(K)[1:] == 'bridge'].sum(), l[np.asarray(K)[1:] == 'tunnel'].sum(), 100 * np.percentile(g, 99.5), P3[:, 1].min(), P3[:, 1].max()))

# ---------- 1. la boucle : autoroute à deux chaussées, 2 x 2 voies
B = PLAN['boucle']; P = spline(np.array(B['p'], float), 5., True); LB = B['w']; gene = []
for r in list(ROUTES.values()): # passe à plus de 8 m au-dessus ou au-dessous de chaque route croisée
    R = np.array([p[:3] for p in r['p']], float)
    for i, j, x, z in croisements(P, R[:, [0, 2]]): y = np.interp(j, np.arange(len(R)), R[:, 1]); gene.append((x, z, LB / 2 + r['w'] / 2 + 12, y, 8.4)); log('croise %-13s en (%.0f, %.0f), à %.0f m' % (r['id'], x, z, y))
yb = profil(P, LB, .078, boucle=True, gene=gene + [(*q[:2], 60, q[2], q[3] if len(q) > 3 else 8.4) for q in B.get('gene', [])]); KB = genres(P, yb, LB, True); PB = np.c_[P[:, 0], yb, P[:, 1]]; SB = absc(PB); bilan('Grande Boucle', PB, KB)
json.dump(dict(p=PB.round(2).tolist(), k=KB.tolist()), open('build/v4/boucle.json', 'w'))
if len(sys.argv) > 1 and sys.argv[1] == 'boucle': # prépare aussi la carte des obstacles lue par chemins.mjs : distance (m) à ce qui est déjà bâti, au pas de 8 m
    import struct
    from bruit import edt
    o = np.zeros((1536, 1536), bool)
    for nom in ('v3', 'monuments', 'decors'):
        b = open('game/assets/world/%s.vpak' % nom, 'rb').read()
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
            if i == 3 or not ni: continue
            p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); T = p[np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3)]; l = np.linalg.norm(T - np.roll(T, 1, 1), axis=2).max(1)
            for n_, m in ((1, l < 8), (4, (l >= 8) & (l < 32)), (24, l >= 32)): # grands triangles : points tous les 8 m environ
                if not m.any(): continue
                g_ = np.array([(a / n_, c / n_) for a in range(n_ + 1) for c in range(n_ + 1 - a)]); q = (T[m][:, None, 0] + g_[None, :, :1] * (T[m][:, None, 1] - T[m][:, None, 0]) + g_[None, :, 1:] * (T[m][:, None, 2] - T[m][:, None, 0])).reshape(-1, 3); h_ = q[:, 1] - lit(H, q[:, 0], q[:, 2]); q = q[(h_ > .6) & (h_ < 9)]; o[np.clip((q[:, 2] + 6144) / 8, 0, 1535).astype(int), np.clip((q[:, 0] + 6144) / 8, 0, 1535).astype(int)] = True
    from verif_pose import STY
    lv = np.zeros((3072, 3072), np.float32); b = open('game/assets/world/monuments.vpak', 'rb').read() # altitude du dessus des coulées de lave, au pas de 4 m
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, *_ = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
        if i == 3 or not ni: continue
        p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); t = np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3); T = p[t[np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0][t[:, 0]] == STY.index('LAVA')]]
        if not len(T): continue
        T = T[np.linalg.norm(T - np.roll(T, 1, 1), axis=2).max(1) < 40]; g_ = np.array([(a / 4, c / 4) for a in range(5) for c in range(5 - a)]); q = (T[:, None, 0] + g_[None, :, :1] * (T[:, None, 1] - T[:, None, 0]) + g_[None, :, 1:] * (T[:, None, 2] - T[:, None, 0])).reshape(-1, 3); np.maximum.at(lv, (np.clip(((q[:, 2] + 6144) / 4).round(), 0, 3071).astype(int), np.clip(((q[:, 0] + 6144) / 4).round(), 0, 3071).astype(int)), q[:, 1])
    lv.tofile('build/v4/lave4.f32'); np.minimum(edt(o, 8.), DO[::2, ::2]).astype(np.float32).tofile('build/v4/gene8.f32'); lac = np.zeros((1536, 1536), np.uint8); lac[:] = np.kron(LAC, np.ones((2, 2))); lac.tofile('build/v4/lac8.u8'); json.dump([dict(id=r['id'], t=r['t'], w=r['w'], p=[[round(float(v), 1) for v in p[:3]] + [p[3] if len(p) > 3 else ''] for p in r['p']]) for r in ROUTES.values()], open('build/v4/routes_avant.json', 'w')); sys.exit()
# un point tous les 10 m : la courbe la plus serrée fait 190 m de rayon
route('boucle', B['nom'], 'hwy', LB, np.vstack([PB[:-1:2], PB[:1]]), np.r_[KB[:-1:2], KB[:1]], dc=1); terrasser(PB, KB, LB); NEUFS = []; ECH = []; INTERDITS = {}
TR = json.load(open('tools/world/v3/traces.json')); LI = {q['id']: q for q in json.load(open('tools/world/v3/liaisons.json', encoding='utf8'))}
def alt(id, x, z): R = ROUTES[id]['p']; q = min(R, key=lambda p: math.hypot(p[0] - x, p[2] - z)); return float(q[1]), math.hypot(q[0] - x, q[2] - z)
def attache(x, z, sauf): # altitude de la route qui passe en ce point
    b = min(((alt(i, x, z)[::-1], i) for i in ROUTES if i not in sauf), key=lambda v: v[0][0]); return (b[0][1], b[1]) if b[0][0] < 9 else (None, None)
def bosser(id, P, y, K, n, loin): # séries de trois bosses de terre sur les bouts droits et plats : de quoi décoller à bonne vitesse
    s = absc(P); T = np.unwrap(np.arctan2(np.gradient(P[:, 1]), np.gradient(P[:, 0]))); y = y.copy(); pose = []; LONG, H_ = 21., .95; aut = np.vstack([np.array([p[:3] for p in r['p']], float)[:, [0, 2]] for r in ROUTES.values()])
    for a in np.arange(60, s[-1] - 60 - 3 * LONG, 12.):
        m = (s > a - 14) & (s < a + 3 * LONG + 14)
        if len(pose) >= n or pose and a - pose[-1] < max(150., s[-1] / (n + 1)) or m.sum() < 5 or np.ptp(T[m]) > .20 or (K[m] != '').any(): continue
        if np.abs(np.diff(y[m]) / np.maximum(np.diff(s[m]), .1)).max() > .07: continue
        c = P[m]
        if any(np.hypot(c[:, 0] - x, c[:, 1] - z).min() < 45 for x, z in loin) or np.hypot(c[:, None, 0] - aut[None, ::3, 0], c[:, None, 1] - aut[None, ::3, 1]).min() < 16: continue
        pose.append(a)
    for a in pose: u = (s - a) / LONG; y = y + np.where((u > 0) & (u < 3), H_ * .5 * (1 - np.cos(2 * np.pi * u)), 0)
    log('BOSSES %s : %d séries%s' % (id, len(pose), ''.join(', (%.0f, %.0f)' % tuple(P[int(np.argmin(np.abs(s - a - 1.5 * LONG)))]) for a in pose))); return y
# ---------- 2. liaisons (A4), pistes et sentiers (A5)
for id, q in LI.items():
    C = np.array(TR[id], float); P = spline(C, 5.); f0, r0 = attache(*C[0], ()); f1, r1 = attache(*C[-1], ())
    if q['t'] == 'dirt' and 'y' not in q: P = degager(degager(P, r0, 0), r1, 1); C = P[[0, -1]]; f0, _ = attache(*C[0], ()) if r0 else (f0, 0); f1, _ = attache(*C[-1], ()) if r1 else (f1, 0)
    f0 = q.get('y0', f0); f1 = q.get('y1', f1); g = []; sent = q.get('g') == 'sentier'; terre = q['t'] == 'dirt'
    for i, j, x, z in croisements(P, PB[:, [0, 2]]): g.append((x, z, 30, float(np.interp(j, np.arange(len(PB)), PB[:, 1])), 8.6))
    lv = np.nonzero(lit(LAVE, P[:, 0], P[:, 1], 4.) > 0)[0] if terre else []; LV = []
    for s_ in (np.split(lv, np.nonzero(np.diff(lv) > 6)[0] + 1) if len(lv) else []): # coulée de lave : la piste passe dessus, sur un pont
        y_ = max(float(LAVE[np.clip(int(round((b_ + 6144) / 4)) + dj, 0, 3071), np.clip(int(round((a_ + 6144) / 4)) + di, 0, 3071)]) for a_, b_ in P[s_] for dj in (-1, 0, 1) for di in (-1, 0, 1)); c_ = P[s_].mean(0); LV.append((c_, absc(P[s_[0]:s_[-1] + 1])[-1] / 2 + 9)); g.append((*c_, LV[-1][1], y_ - 6, 7.6)); log('%s passe la lave en (%.0f, %.0f), à %.0f m' % (id, *c_, y_))
    fo = []
    for r in list(ROUTES.values()): # traverse les autres routes à leur hauteur, ou dessous si elles passent sur un pont
        if r['id'] == 'boucle' or 'y' in q: continue
        R = np.array([p[:3] for p in r['p']], float)
        for i, j, x, z in croisements(P, R[:, [0, 2]]):
            y_ = float(np.interp(j, np.arange(len(R)), R[:, 1])); h_ = float(lit(H, x, z)); st = next((r['p'][k_][3] for k_ in (int(j), min(int(j) + 1, len(r['p']) - 1)) if len(r['p'][k_]) > 3 and r['p'][k_][3]), '')
            if min(math.dist((x, z), C[0]), math.dist((x, z), C[-1])) < 12: continue
            if st == 'tunnel': continue
            if st and y_ - h_ > 7: g.append((x, z, r['w'] / 2 + q['w'] / 2 + 6, y_, 7.4))
            else: fo.append((x, z, r['w'] / 2 + 5, y_, 3.6 if r['t'] == 'dirt' and not terre else .8))
    for x, z, r_ in q.get('gue', []): assert float(eau(x, z)) > 1, 'gué hors du lac : %s' % id; fo.append((x, z, r_, float(eau(x, z)) - .28, 9.)) # gué : la piste passe dans 28 cm d'eau
    lib_ = [(x, z, 45.) for x, z, *_ in g] if terre else []; Pr = lambda P: profil(P, q['w'], (.34 if sent else .19 if terre else .10), (f0, f1), gene=g, force=fo, pas=10. if terre else 16., dy=.25 if terre else .2, pont=(9., 16., .3) if terre else (5., 8., .06), tunnel=1e3 if terre else 15., libre=lib_)
    if 'y' in q: y = np.interp(absc(P), absc(C), q['y'])
    else:
        y = Pr(P)
        for _ in range(7 if terre else 0): # deux lacets, ou une piste et sa voisine, trop proches pour leur différence de hauteur : la piste s'écarte
            s_ = absc(P); D_ = np.zeros_like(P); n_ = 0
            for r in [None] + [r for r in ROUTES.values()]:
                Q_ = np.c_[P[:, 0], y, P[:, 1]] if r is None else np.array([p[:3] for p in r['p']], float); w_ = q['w'] / 2 + (q['w'] if r is None else r['w']) / 2
                if r is not None:
                    m = (Q_[:, 0] > P[:, 0].min() - 20) & (Q_[:, 0] < P[:, 0].max() + 20) & (Q_[:, 2] > P[:, 1].min() - 20) & (Q_[:, 2] < P[:, 1].max() + 20)
                    if not m.any(): continue
                    Q_ = Q_[m]
                ex, ez = P[:, None, 0] - Q_[None, :, 0], P[:, None, 1] - Q_[None, :, 2]; d = np.hypot(ex, ez); dy_ = np.abs(y[:, None] - Q_[None, :, 1]); be = w_ + 1.5 + np.minimum(dy_ * .9, 5); m = (d < be) & (dy_ > .8 + .1 * d) & (dy_ < 6.5) & (np.minimum(s_, s_[-1] - s_) > 25)[:, None]
                if r is None: m &= np.abs(s_[:, None] - s_[None]) > 50
                k = np.where(m, be - d, 0).argmax(1); a = np.arange(len(P)); v = m[a, k]; n_ += int(v.sum()); f_ = np.where(v, (be[a, k] - d[a, k]) * (.55 if r is None else 1.) / np.maximum(d[a, k], .3), 0); D_[:, 0] += ex[a, k] * f_; D_[:, 1] += ez[a, k] * f_
            if not n_: break
            for _ in range(6): D_[1:-1] = (D_[:-2] + 2 * D_[1:-1] + D_[2:]) / 4
            D_ *= 1.5; D_ *= np.minimum(1, 9 / np.maximum(1e-6, np.hypot(*D_.T)))[:, None]; D_[0] = D_[-1] = 0; P = P + D_; y = Pr(P)
        if terre and n_: log('SERRE %s : %d points' % (id, n_))
    K = genres(P, y, q['w'], tunnels=not terre, haut=8. if terre else 4.2)
    if terre: K = np.where((K == 'bridge') & (y - lit(H, P[:, 0], P[:, 1]) < 3.) & (eau(P[:, 0], P[:, 1]) + .4 < lit(H, P[:, 0], P[:, 1])), '', K)
    for c_, l_ in LV: K = np.where(np.hypot(P[:, 0] - c_[0], P[:, 1] - c_[1]) < l_, 'bridge', K)
    rv_ = lit(RIVE, P[:, 0], P[:, 1], 4.) < q['w'] / 2 - .5; rv_ = np.array([bool(rv_[np.abs(absc(P) - a_) < 13.].any()) for a_ in absc(P)]) if rv_.any() else rv_ # la rivière : toujours sur un pont, jamais un remblai
    if rv_.any(): K = np.where(rv_, 'bridge', K); log('RIVIERE %s : pont de %d m, %.1f m au-dessus de l’eau' % (id, np.diff(absc(P))[rv_[1:]].sum(), (y - eau(P[:, 0], P[:, 1]))[rv_].min()))
    voulu = np.zeros(len(P), bool) # altitudes à ne pas lisser (infra.mjs)
    for x, z, r_ in q.get('gue', []): d_ = np.hypot(P[:, 0] - x, P[:, 1] - z); m_ = np.clip((r_ + 16 - d_) / 16, 0, 1); m_ = m_ * m_ * (3 - 2 * m_); y = y * (1 - m_) + (float(eau(x, z)) - .28) * m_; K = np.where(d_ < r_ + 26, '', K); voulu |= d_ < r_ + 10; log('GUE %s en (%.0f, %.0f), fond naturel à %.1f m sous l’eau' % (id, x, z, float(eau(x, z)) - float(lit(H, x, z))))
    if q.get('bosses'): y0_ = y; y = bosser(id, P, y, K, q['bosses'], [(x, z) for x, z, *_ in g + fo]); voulu |= np.convolve(np.abs(y - y0_) > .02, np.ones(5), 'same') > 0
    for x, z, _, y_, tol in fo: # croisement resté à une mauvaise hauteur : chemins.mjs cherchera un autre passage
        e_ = float(y[int(np.argmin(np.hypot(P[:, 0] - x, P[:, 1] - z)))]) - y_
        if abs(e_) > tol: INTERDITS.setdefault(id, []).append([round(float(x), 1), round(float(z), 1)]); log('CROISEMENT %s en (%.0f, %.0f) : %.1f m' % (id, x, z, e_))
    for x, z, _, y_, m_ in g:
        e_ = float(y[int(np.argmin(np.hypot(P[:, 0] - x, P[:, 1] - z)))]) - y_
        if abs(e_) < m_ - 1.6: INTERDITS.setdefault(id, []).append([round(float(x), 1), round(float(z), 1)]); log('GABARIT %s en (%.0f, %.0f) : %.1f m' % (id, x, z, e_))
    P3 = np.c_[P[:, 0], y, P[:, 1]]; route(id, q['nom'], q['t'], q['w'], P3, K, **({'sent': 1} if sent else {}), **({'gue': q['gue']} if 'gue' in q else {})); [L[-1]['p'][i].append(1) for i in np.nonzero(voulu)[0]]; bilan(id, P3, K); terrasser(P3, K, q['w'], *((1.3, .8, 14, .6) if sent else (1.15, .7, 34, 1.) if terre else (1., .58, 44, 1.8)))
# ---------- 3. échangeurs : quatre bretelles courbes, une par mouvement
TB, RB = repere(PB[:-1, [0, 2]], True); LT = SB[-1]
def sur(s, u=0): s = s % LT; i = np.clip(np.searchsorted(SB, s) - 1, 0, len(PB) - 2); t = (s - SB[i]) / max(1e-6, SB[i + 1] - SB[i]); p = PB[i] + (PB[i + 1] - PB[i]) * t; n = len(TB); a, b = RB[i % n], RB[(i + 1) % n]; r = a + (b - a) * t; r /= np.linalg.norm(r); return np.array([p[0] + r[0] * u, p[1], p[2] + r[1] * u]), np.array([r[1], -r[0]])
def cote(x, z): i = int(np.argmin(np.hypot(PB[:, 0] - x, PB[:, 2] - z))) % len(TB); return (x - PB[i, 0]) * RB[i, 0] + (z - PB[i, 2]) * RB[i, 1]
for e in PLAN['echangeurs']:
    fait = []
    for sens in (1, -1): # chaussée de droite (sens du tracé) puis de gauche
        for sortie in (True, False):
            am = (sens > 0) == sortie; rid = e['amont'] if am else e['aval']; R = np.array([p[:3] for p in ROUTES[rid]['p']], float); KR = [p[3] if len(p) > 3 else '' for p in ROUTES[rid]['p']]; c = min(croisements(R[:, [0, 2]], PB[:, [0, 2]]), key=lambda v: math.hypot(v[2] - e['x'], v[3] - e['z'])); s0 = float(np.interp(c[1], np.arange(len(SB)), SB)); SR = absc(R); sr = float(np.interp(c[0], np.arange(len(SR)), SR)); best = None
            for dr in (1, -1): # point d'arrivée sur la route : du bon côté, au sol
                for E_ in range(e.get('e', 58), e.get('emax', 260), 6):
                    v = sr + dr * E_
                    if v < 0 or v > SR[-1]: break
                    q = np.array([np.interp(v, SR, R[:, k]) for k in range(3)]); iq = int(np.argmin(np.abs(SR - v))); u = cote(q[0], q[2])
                    if u * sens < 40: continue
                    if KR[iq] and not e.get('pont') or abs(q[1] - lit(H, q[0], q[2])) > e.get('sol', 3.5): continue
                    if best is None or E_ < best[0]: best = (E_, q, iq)
                    break
            if best is None: log('ECHANGEUR %s : pas d’arrivée pour %s %d' % (e['nom'], 'sortie' if sortie else 'entrée', sens)); continue
            _, q, iq = best; dv = -1 if sortie else 1; par = e.get('pars', {}).get(str(len(fait) + 1), e.get('par', 130)) # dv : vers l'amont (sortie) ou l'aval (entrée), dans le sens de marche
            s1 = s0 + float(np.dot(q[[0, 2]] - sur(s0)[0][[0, 2]], sur(s0)[1])) # abscisse de l'arrivée, projetée sur l'autoroute
            for D_ in np.arange(e.get('d', 230) + abs(cote(q[0], q[2])) * .5, 620, 20): # plus la différence de hauteur est grande, plus la bretelle s'allonge
                A = []
                for d in np.arange(D_ + par, D_ - .1, -6.): f = ss(D_ + par, D_ + par - 70, d); p, t = sur(s1 + sens * dv * d, sens * (LB / 2 - 3.2 + 6.8 * f)); A.append(p)
                p, t = sur(s1 + sens * dv * D_, sens * (LB / 2 + 3.6)); t = t * sens * -dv; l = np.hypot(q[0] - p[0], q[2] - p[2]); te = np.gradient(R[:, [0, 2]], axis=0)[iq]; te /= np.linalg.norm(te); no = np.array([-te[1], te[0]]); no = no if np.dot(no, q[[0, 2]] - p[[0, 2]]) > 0 else -no; m = no * .75 + t * .45; m /= np.linalg.norm(m)
                for k in np.linspace(0, 1, int(l / 6) + 2)[1:]: h = np.array([2 * k ** 3 - 3 * k * k + 1, k ** 3 - 2 * k * k + k, -2 * k ** 3 + 3 * k * k, k ** 3 - k * k]); c2 = h[0] * p[[0, 2]] + h[1] * l * 1.05 * t + h[2] * q[[0, 2]] + h[3] * l * .9 * m; A.append(np.array([c2[0], 0, c2[1]]))
                V_ = np.array(A)[int(par / 6):, [0, 2]]
                if abs(q[1] - p[1]) < e.get('g', .068) * absc(V_)[-1]: break
            A = np.array(A); n0 = int(par / 6) + 1 # la bretelle s'écarte franchement de l'autoroute, et reste à sa hauteur tant qu'elle la touche
            for _ in range(3):
                e_ = np.r_[0, np.cumsum(np.hypot(*np.diff(A[n0 - 1:][:, [0, 2]], axis=0).T))]; rest = e_[-1] - e_
                for k in range(1, len(e_) - 1):
                    x, z = A[n0 - 1 + k][[0, 2]]; j = int(np.argmin(np.hypot(PB[:, 0] - x, PB[:, 2] - z))) % len(TB); u = ((x - PB[j, 0]) * RB[j, 0] + (z - PB[j, 2]) * RB[j, 1]) * sens; be = LB / 2 + 3.6 + 11 * float(ss(0, 120, e_[k])) * float(ss(0, 60, rest[k]))
                    if u < be: A[n0 - 1 + k][[0, 2]] = [x + RB[j, 0] * sens * (be - u), z + RB[j, 1] * sens * (be - u)]
                for _ in range(3): A[n0:-1, 0] = (A[n0 - 1:-2, 0] + 2 * A[n0:-1, 0] + A[n0 + 1:, 0]) / 4; A[n0:-1, 2] = (A[n0 - 1:-2, 2] + 2 * A[n0:-1, 2] + A[n0 + 1:, 2]) / 4
            def bande(x, z): j = int(np.argmin(np.hypot(PB[:, 0] - x, PB[:, 2] - z))) % len(TB); u = ((x - PB[j, 0]) * RB[j, 0] + (z - PB[j, 2]) * RB[j, 1]) * sens; m_ = .1 + .9 * max(0., u - LB / 2 - 6.2) if u < 40 else 1e3; return PB[j, 1] - m_, PB[j, 1] + m_
            n0 = n0; Q = A[n0 - 1:][:, [0, 2]]; y = profil(Q, 7, e.get('pente', .085), (A[n0 - 1, 1], q[1]), gene=[(x, z, LB / 2 + 9, float(np.interp(j, np.arange(len(PB)), PB[:, 1])), 8.2) for i, j, x, z in croisements(Q[8:], PB[:, [0, 2]])], pas=8., dy=.1, pont=(6., 9., .05), tunnel=40., bande=bande); A[n0 - 1:, 1] = y; K = genres(A[:, [0, 2]], A[:, 1], 7, tunnels=False, haut=5.); KP = [KB[int(np.argmin(np.hypot(PB[:, 0] - a[0], PB[:, 2] - a[2])))] for a in A[:n0]]; K[:n0] = ['bridge' if v == 'bridge' else '' for v in KP]
            if not sortie: A, K = A, K
            else: pass
            if not sortie: A = A[::-1]; K = K[::-1]
            id = 'b_%s_%d' % (e['id'], len(fait) + 1); route(id, ('Sortie ' if sortie else 'Entrée ') + e['nom'], 'road', 6.8, A, K, br=1, sens=1, cote=sens, sortie=int(sortie), ech=e['id'], sur=rid); terrasser(A, K, 6.8, .95, .55, 44, 1.6); fait.append(id); pe = np.abs(np.diff(A[:, 1])) / np.maximum(.1, np.diff(absc(A))); log('%s : %d m, pente %.1f %%, arrive sur %s à %.0f m' % (id, absc(A)[-1], 100 * pe.max(), rid, best[0]))
    ECH.append(dict(id=e['id'], nom=e['nom'], n=e.get('n'), s=round(s0, 1), y=round(float(sur(s0)[0][1]), 2), bretelles=fait, dir=e.get('dir', [])))
# ---------- 3 bis. gare de péage et aires de repos : plates-formes au bord de l'autoroute
PE = PLAN['peage']; SP = PE['s']
for d in np.arange(-170, 170, 6.): f = float(ss(170, 95, abs(d + 3))); a, b = sur(SP + d)[0], sur(SP + d + 6)[0]; terrasser(np.array([a, b]), ['', ''], LB + 2 * PE['large'] * f, .95, .55, 44, 3.)
RONDS = []; AIRES = []; GN = np.fromfile('build/v4/gene8.f32', np.float32).reshape(1536, 1536); AUTRES = [np.array([p[:3] for p in r['p']], float)[:, [0, 2]] for r in ROUTES.values() if r['id'] != 'boucle']
def libre(p): return min(float(np.min(np.hypot(R[:, 0] - p[0], R[:, 1] - p[2]))) for R in AUTRES)
for id, nom in PLAN['aires'].items():
    z = PLAN['sites_aires'][id]; best = None; lp = z.get('large', 46)
    for s in np.arange(z['s0'], z['s1'], 20.):
        for sens in z.get('cote', (1, -1)):
            Q = [sur(s + d, sens * u)[0] for d in range(-100, 101, 25) for u in (LB / 2 + 8, LB / 2 + 30, LB / 2 + 12 + lp)]; e = [lit(H, q[0], q[2]) - q[1] for q in Q]; g = min(float(lit(GN, q[0], q[2], 8.)) for q in Q); o = min(libre(q) for q in Q[::4]); y = [sur(s + d)[0][1] for d in (-200, 200)]; c = np.percentile(np.abs(e), 90) + 30 * max(0, 16 - g) + 30 * max(0, 24 - o) + 60 * abs(y[1] - y[0]) / 400
            if best is None or c < best[0]: best = (c, s, sens)
    c, s, sens = best; A = []; hb = LB / 2 + 3.6; D_ = 330
    for d in np.arange(-D_, D_ + .1, 6.): e = D_ - abs(d); u = LB / 2 - 3.2 + 6.8 * ss(0, 70, e) + (24 if lp > 30 else 9) * ss(125, 235, e); A.append(sur(s + sens * d, sens * u)[0])
    A = np.array(A); K = np.array(['bridge' if KB[int(np.argmin(np.hypot(PB[:, 0] - a[0], PB[:, 2] - a[2])))] == 'bridge' and D_ - abs(d) < 125 else '' for a, d in zip(A, np.arange(-D_, D_ + .1, 6.))]); rid = 'aire_' + id; route(rid, nom, 'road', 6.8, A, K, br=1, sens=1, cote=sens, sortie=2, ech=rid); terrasser(A, K, 6.8, .95, .55, 44, 1.6)
    dc_ = 24 if lp > 30 else 9; p = np.array([sur(s + d, sens * (hb + dc_ + 2 + lp / 2))[0] for d in np.arange(-84, 85, 12.)]); terrasser(p, [''] * len(p), lp, .95, .6, 50, 2.5); c0, t0 = sur(s); AIRES.append(dict(id=id, nom=nom, s=round(float(s), 1), sens=sens, u0=hb + dc_ + 3.4, large=lp)); log('%s : s = %.0f, (%.0f, %.0f), côté %d, écart au terrain %.1f m' % (nom, s, c0[0], c0[2], sens, c))
# ---------- 3 ter. ronds-points : un anneau à sens unique, les routes qui y mènent s'arrêtent à son bord et arrivent à sa hauteur
for q in PLAN.get('ronds', []):
    if 'c' in q: cx, cz = q['c']
    else: # au débouché des bretelles d'un côté de l'autoroute
        E_ = [r['p'][-1] if r['sortie'] else r['p'][0] for r in L if r['id'].startswith(q['bretelle']) and r.get('cote') == q['cote']]; cx, cz = np.mean([[p[0], p[2]] for p in E_], 0)
    r_ = q['r']; w_ = q.get('w', 7.5); PR = []; y0 = None
    for r in L:
        if r['id'] == 'boucle': continue
        P_ = np.array([p[:3] for p in r['p']], float); d = np.hypot(P_[:, 0] - cx, P_[:, 2] - cz)
        if d.min() > r_ - 2 and min(d[0], d[-1]) > 9: continue
        i = int(d.argmin()); PR.append((r, P_, d, i)); y0 = P_[i, 1] if y0 is None or r['id'] == q.get('sur') else y0
    for r, P_, d, i in PR:
        s = absc(P_); av = s[i] > s[-1] - s[i]; k = list(range(i, -1, -1)) if av else list(range(i, len(P_))); j = next(a for a, v in enumerate(k) if d[v] > r_); a, b = k[j - 1] if j else k[0], k[j]; t = (r_ - d[a]) / max(1e-6, d[b] - d[a]) if j else 0; m = P_[a] + (P_[b] - P_[a]) * t; Q = [m] + [P_[v] for v in k[j:]]; K_ = [r['p'][b][3] if len(r['p'][b]) > 3 else ''] + [r['p'][v][3] if len(r['p'][v]) > 3 else '' for v in k[j:]]; e = absc(np.array(Q)); Q = [[p[0], p[1] + (y0 - m[1]) * (1 - ss(0, 70, u)), p[2]] for p, u in zip(Q, e)]
        if av: Q = Q[::-1]; K_ = K_[::-1]
        r['p'] = [[round(float(v), 2) for v in p] + [str(z)] for p, z in zip(Q, K_)]
    A = -np.arange(0, 49) / 48 * 2 * np.pi; C = np.c_[cx + r_ * np.cos(A), np.full(49, y0), cz + r_ * np.sin(A)]; route(q['id'], q['nom'], 'road', w_, C, [''] * 49, rond=1, sens=1); L.insert(0, L.pop()); c1 = np.array([[cx - .5, y0, cz], [cx + .5, y0, cz]]); terrasser(c1, ['', ''], 2 * r_ + w_, .8, .5, 50, 3.); RONDS.append(dict(id=q['id'], nom=q['nom'], c=[round(float(cx), 2), round(float(y0), 2), round(float(cz), 2)], r=r_, w=w_)); log('%s en (%.0f, %.0f), %d branches : %s' % (q['nom'], cx, cz, len(PR), ', '.join(r['id'] for r, *_ in PR)))
# ---------- 4. relief
rt = np.zeros((3072, 3072), bool)
for r in ROUTES.values(): # les routes d'avant gardent leur sol
    if r['id'] == 'boucle' or r['id'] in LI or r.get('br') or r.get('rond'): continue
    p_ = np.array([[float(v) for v in p[:3]] for p in r['p']]); a_ = absc(p_); e_ = np.arange(0, a_[-1], 3.); k_ = np.array([p[3] if len(p) > 3 else '' for p in r['p']]); st = np.isin(k_[np.clip(np.searchsorted(a_, e_) - 1, 0, len(k_) - 1)], ['bridge', 'tunnel', 'causeway', 'suspension', 'great', 'arch']); e_ = e_[~st]; rt[np.clip(((np.interp(e_, a_, p_[:, 2]) + 6144) / 4).astype(int), 0, 3071), np.clip(((np.interp(e_, a_, p_[:, 0]) + 6144) / 4).astype(int), 0, 3071)] = True
from bruit import edt
X4 = np.maximum(0, edt(rt) - 7); AU = np.kron(X4, np.ones((2, 2), np.float32)); talus()
for r in L: # bout de tunnel resté sous terre (le sol appartient à une route voisine) : le tunnel continue
    p_ = np.array([p[:3] for p in r['p']], float)
    if r['t'] == 'dirt' or not any(p[3] == 'tunnel' for p in r['p']): continue
    d_, n_ = repere(p_[:, [0, 2]]); h_ = np.max([lit(H, p_[:, 0] + n_[:, 0] * u, p_[:, 2] + n_[:, 1] * u) for u in (-r['w'] * .35, 0, r['w'] * .35)], 0) - p_[:, 1]
    for sens in (1, -1):
        for k_ in (range(1, len(p_)) if sens > 0 else range(len(p_) - 2, -1, -1)):
            if r['p'][k_ - sens][3] == 'tunnel' and r['p'][k_][3] != 'tunnel' and h_[k_] > 1.2: r['p'][k_][3] = 'tunnel'; log('tunnel prolongé en (%.0f, %.0f)' % (p_[k_, 0], p_[k_, 2]))
for r in L: # une piste restée au-dessus du sol (coulée de lave, abord d'un bâtiment : terrassement impossible) passe sur un pont de bois
    if r['t'] != 'dirt': continue
    p_ = np.array([p[:3] for p in r['p']], float); v_ = p_[:, 1] - lit(H, p_[:, 0], p_[:, 2]) > 1.1; v_[1:-1] |= v_[:-2] | v_[2:]; v_[[0, -1]] = False
    for k_ in np.nonzero(v_)[0]: r['p'][k_][3] = 'bridge'
H.astype(np.float32).tofile('build/v4/w/h4096.f32'); NEUF.tofile('build/v4/neuf.u8'); json.dump(L, open('tools/world/v3/routes.json', 'w', encoding='utf8', newline='\n'), ensure_ascii=False, separators=(',', ':')); json.dump(dict(ech=ECH, L=LT, peage=PE, aires=AIRES, ronds=RONDS, haubans=B.get('haubans', [])), open('build/v4/voies_plan.json', 'w', encoding='utf8'), ensure_ascii=False); json.dump(INTERDITS, open('build/v4/interdits.json', 'w')); print('voies : %d routes ajoutées, %.1f km' % (len(L), sum(absc(np.array([p[:3] for p in r['p']], float))[-1] for r in L) / 1000))
