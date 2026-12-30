# Nettoyage final de la carte livrée, lancé par « tout.sh fin » après l'assemblage (relançable seul : PYTHONUTF8=1 python -W ignore tools/world/nettoyer.py [restes virages pieds sols ponts plans plantes herbe]).
#   restes  : efface en entier les vieux objets retirés à moitié (murs invisibles compris)
#   virages : panneaux à chevrons tournés vers la route, et leur pied sur le parapet des ponts
#   pieds   : poteaux, lampadaires et piliers prolongés jusqu'au sol
#   sols    : la terre qui déborde sur une dalle (tarmac, place, rue) redescend dessous
#   ponts   : pas de goudron peint au sol sous un pont ni au-dessus d'un tunnel
#   plans   : deux surfaces confondues qui clignotent : la plus grande recule de 1 cm vers l'intérieur
#   plantes : ôte celles qui percent une dalle, un mur, un toit ou un pont ; relève celles des bacs ; repose sur le sol celles qui flottent ou s'enfoncent
#   herbe   : aucune touffe à travers un plancher ou une dalle posés près du sol
import json, os, struct, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); sys.path[:0] = ['tools/world', 'tools/world/v3']
import patient # l'antivirus tient parfois un fichier : on recommence
import verif_detail as D
from verif_carte import W, sol, eau
from verif_pose import NOMS, STY, charger
from verif_surface import Couches
S_ = D.S_; SP = ['oak', 'oakb', 'birch', 'maple', 'mapleb', 'kapok', 'jungle', 'pin', 'acacia', 'spruce', 'spruceb', 'palm', 'palmb', 'cactus', 'cactusb', 'dead', 'rocka', 'rockb', 'rockc', 'galet']
def ranger():
    P, I, M, Q = charger(); os.makedirs(D.A_, exist_ok=True); V = P[I[:, 0]]; G = np.stack([P[I].mean(1)[:, 0], P[I].mean(1)[:, 2]], 1)
    for k, a in zip('PIMQG', (P, I, M, Q, G)): np.save(D.A_ + k + '.npy', a)
    D.couleurs()
def morceaux(b): # (en-tête, matière 3 = collisions, sommets, triangles, début des données)
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        e = 8 + k * 36; i, _, _, nv, ni, off = struct.unpack_from('<IiiIII', b, e)
        if nv: yield e, i, np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3).copy(), np.arange(nv).reshape(-1, 3) if i == 3 else np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).copy(), off
def aire(V): return np.linalg.norm(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]), axis=1) / 2
def restes():
    for nom in ('decors', 'monuments'):
        b = bytearray(open(W + nom + '.vpak', 'rb').read()); L = []; n = 0
        for e, i, p, T, off in morceaux(b):
            if i == 3 or not len(T): continue
            nv = len(p); st = np.frombuffer(b, 'u1', nv * 4, off + nv * 36).reshape(-1, 4)[T[:, 0], 0]; V = p[T]; g = V.mean(1); mort = aire(V) < 1e-6
            if not mort.any(): continue
            k = np.arange(len(T)); m0, m1 = np.maximum(k - 10, 0), np.minimum(k + 11, len(T)); fini = np.zeros(len(T), bool)
            for tour in range(8): # un triangle entouré de triangles effacés appartient au même objet
                c = np.r_[0, np.cumsum(mort)]; q = ~mort & ((c[m1] - c[m0]) / (m1 - m0) > .6) & ~np.isin(st, [S_['PAINT'], S_['YELLOW']]) & (np.ptp(V, 1).max(1) < 30)
                if not q.any(): break
                mort |= q; fini |= q
            if fini.any(): n += int(fini.sum()); L += list(V[fini][aire(V[fini]) > 8]); T[fini] = T[fini][:, :1]; b[off + nv * 40:off + nv * 40 + T.size * 4] = T.astype('<u4').tobytes()
        m = 0
        for e, i, p, T, off in morceaux(b): # murs invisibles au même endroit
            if i != 3 or not L: continue
            g = p.reshape(-1, 3, 3).mean(1); o = np.zeros(len(g), bool)
            for v in L: o |= ((g > v.min(0) - .5) & (g < v.max(0) + .5)).all(1)
            if o.any(): q = p.reshape(-1, 3, 3); q[o] = q[o][:, :1]; b[off:off + p.size * 4] = q.astype('<f4').tobytes(); m += int(o.sum())
        if n: open(W + nom + '.vpak', 'wb').write(b)
        print('restes, %s : %d triangles effacés, %d murs invisibles' % (nom, n, m))
def virages():
    R = json.load(open(W + 'roads.json', encoding='utf8')); C = [] # axe de chaque route, tous les 4 m : x, y, z, demi-largeur
    for r in R:
        P = np.array([[float(v) for v in q[:3]] for q in r['p']]); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; d = np.arange(0, s[-1], 4.); C.append(np.stack([*(np.interp(d, s, P[:, k]) for k in range(3)), np.full(len(d), r['w'] / 2)], 1))
    C = np.concatenate(C); f = W + 'monuments.vpak'; b = bytearray(open(f, 'rb').read()); n = m = r = 0
    for e, i, p, T, off in morceaux(b):
        if i == 3: continue
        nv = len(p); st = np.frombuffer(b, 'u1', nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]; uv = np.frombuffer(b, '<f4', nv * 2, off + nv * 24).reshape(-1, 2); N = np.frombuffer(b, '<f4', nv * 3, off + nv * 12).reshape(-1, 3).copy(); t = False
        for j in np.nonzero((st == st) & (np.abs(uv - [.063, .6841]) < .0006).all(1))[0]:
            if j + 4 > nv or abs(uv[j + 2] - [.1206, .6265]).max() > .0006: continue
            q = p[j:j + 4]; c = q.mean(0); h = np.linalg.norm(q[1] - q[0])
            if not .8 < h < 1.1: continue
            w = C[np.argmin(((C[:, :3] - c) ** 2).sum(1))]; v = w[[0, 2]] - c[[0, 2]]; l = np.hypot(*v); v /= l + 1e-9
            if l > w[3] + 4: continue
            k = np.nonzero((np.abs(p[:, 0] - c[0]) < .62) & (np.abs(p[:, 2] - c[2]) < .62) & (p[:, 1] > c[1] - 2.3) & (p[:, 1] < c[1] + .7) & np.isin(np.arange(nv), np.arange(j, min(j + 28, nv))))[0]
            if N[j][0] * v[0] + N[j][2] * v[1] < 0: p[k, 0] = 2 * c[0] - p[k, 0]; p[k, 2] = 2 * c[2] - p[k, 2]; N[k, 0] *= -1; N[k, 2] *= -1; n += 1; t = True # demi-tour sur place
            g = sol(c[:1], c[2:])[0]
            if c[1] - g > 3.4 and l > w[3] + .75: p[k, 0] += v[0] * (l - w[3] - .55); p[k, 2] += v[1] * (l - w[3] - .55); m += 1; t = True
            if c[1] - g > 3.4 and p[k, 1].min() < c[1] - 1.1: p[k, 1] = np.maximum(p[k, 1], c[1] - 1.05); r += 1; t = True # le poteau ne ressort pas sous le pont # au-dessus du vide : planté dans le parapet
        if t: b[off:off + nv * 12] = p.astype('<f4').tobytes(); b[off + nv * 12:off + nv * 24] = N.astype('<f4').tobytes()
    if n or m or r: open(f, 'wb').write(b)
    print('virages : %d panneaux retournés, %d ramenés sur le parapet, %d poteaux raccourcis' % (n, m, r))
def pieds(): # objets étroits, debout, dont le bas flotte à moins de 80 cm du sol ou de la dalle (liste de verif_pose.py)
    L = [v for v in json.load(open(D.A_ + 'pose.json', encoding='utf8'))['flotte'] if .04 < v['vide'] < .8 and v['ecart'] > .03 and v['taille'][1] > 1.4 and max(v['taille'][0], v['taille'][2]) < 3 and v['mat'] in ('METAL', 'STONE', 'LIMESTONE', 'SANDSTONE', 'WOOD', 'GOTHIC')]; F = {}
    for v in L: F.setdefault(v['paquet'], []).append(v)
    n = 0
    for nom, l in F.items():
        b = bytearray(open(W + nom + '.vpak', 'rb').read()); t = False
        for e, i, p, T, off in morceaux(b):
            for v in l:
                a, z = np.array(v['en']), np.array(v['taille']); y0 = a[1] - z[1] / 2; k = (np.abs(p[:, [0, 2]] - a[[0, 2]]) < z[[0, 2]] / 2 + .06).all(1) & (np.abs(p[:, 1] - y0) < .06)
                if k.any(): p[k, 1] = y0 - v['vide'] - .12; t = True; n += i != 3
            if t: b[off:off + p.size * 4] = p.astype('<f4').tobytes()
        if t: open(W + nom + '.vpak', 'wb').write(b)
    print('pieds : %d prolongés' % n)
def bosses(a): # nœuds du relief (2 m) qui passent au-dessus d'une dalle : (numéro, altitude à ne pas dépasser)
    g = D.geo(*a, marge=4)
    if g is None: return np.zeros((0, 2))
    P, I, M, Q, _, x0, z0 = g; V = P[I]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); l = np.linalg.norm(n, axis=1) + 1e-9; k = np.isin(M[I[:, 0]], [S_[q] for q in ('ASPHALT', 'PAVING', 'MARBLE')]) & (np.abs(n[:, 1]) / l > .97) & (l > 1.); V, l = V[k], l[k]
    if not len(V): return np.zeros((0, 2))
    c = np.clip(np.ceil(l / 1.2), 1, 6000).astype(int); i = np.repeat(np.arange(len(V)), c); r = np.random.default_rng(1).random((len(i), 2)); u, v = r[:, 0], r[:, 1]; f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]
    X = V[i, 0] + (V[i, 1] - V[i, 0]) * u[:, None] + (V[i, 2] - V[i, 0]) * v[:, None]; h = sol(X[:, 0], X[:, 2]) - X[:, 1]; X = X[(h > .015) & (h < .8)]
    if not len(X): return np.zeros((0, 2))
    Z = X.copy(); Z[:, 1] = sol(X[:, 0], X[:, 2]); vu = np.ones(len(X), bool); vu[Couches(P, I).toutes(Z, -.02, 3.)[0]] = False; X = X[vu] # caché sous un bâtiment ou un meuble : on n'y touche pas
    o = [(np.clip(np.floor((X[:, 2] + 6144) / 2).astype(int) + j, 0, 6143) * 6144 + np.clip(np.floor((X[:, 0] + 6144) / 2).astype(int) + i, 0, 6143), X[:, 1] - .12) for i in (0, 1) for j in (0, 1)]; return np.stack([np.concatenate([q[0] for q in o]), np.concatenate([q[1] for q in o])], 1)
def sols():
    H = np.fromfile(W + 'height_hi.bin', np.uint16); L = np.fromfile(W + 'height_lo.bin', np.uint16).reshape(3072, 3072)
    with ProcessPoolExecutor(int(os.environ.get('PROC', 7))) as e: R = np.concatenate(list(e.map(bosses, [(x, z) for z in range(12) for x in range(12)])))
    if not len(R): print('sols : rien à baisser'); return
    y = np.full(H.size, 1e9); np.minimum.at(y, R[:, 0].astype(int), R[:, 1]); h = H / 65535 * 1600 - 310; m = (y < h) & (h - y < 1.); H[m] = np.round((y[m] + 310) / 1600 * 65535).astype(np.uint16); H.tofile(W + 'height_hi.bin')
    k = m.reshape(6144, 6144)[::2, ::2]; v = H.reshape(6144, 6144)[::2, ::2]; L[k] = np.minimum(L[k], v[k]); L.tofile(W + 'height_lo.bin'); print('sols : %d points du relief baissés' % m.sum())
def ponts():
    from PIL import Image
    N = 3072; c = np.arange(N) * 4. - 6144 + 2; B = np.full((N, N), 1e3, np.float32); T = B.copy(); R = json.load(open(W + 'roads.json', encoding='utf8')) # distance au bord des tronçons en l'air ou enterrés, et de ceux posés au sol
    for r in R:
        P = np.array([[float(v) for v in p[:3]] for p in r['p']]); hw = r['w'] / 2; Q = np.concatenate([P[:-1] + (P[1:] - P[:-1]) * t for t in (0, .25, .5, .75)] + [P[-1:]]); A = np.stack([P[:-1], P[1:]], 1)
        for a, b in A:
            n = max(1, int(np.hypot(*(b - a)[[0, 2]]) / 8)); p = a + (b - a) * (np.arange(n + 1) / n)[:, None]; dy = p[:, 1] - sol(p[:, 0], p[:, 2])
            for k in range(n):
                u, v = p[k], p[k + 1]; haut = min(dy[k], dy[k + 1]) > 2.6 or max(dy[k], dy[k + 1]) < -2.6; m = hw + 20; i0, i1 = np.clip(((min(u[0], v[0]) - m + 6144) // 4, (max(u[0], v[0]) + m + 6144) // 4 + 1), 0, N).astype(int); j0, j1 = np.clip(((min(u[2], v[2]) - m + 6144) // 4, (max(u[2], v[2]) + m + 6144) // 4 + 1), 0, N).astype(int)
                x, z = np.meshgrid(c[i0:i1], c[j0:j1]); d = (v - u)[[0, 2]]; t = np.clip(((x - u[0]) * d[0] + (z - u[2]) * d[1]) / (d @ d + 1e-9), 0, 1); e = np.hypot(x - u[0] - d[0] * t, z - u[2] - d[1] * t) - hw; G = B if haut else T; G[j0:j1, i0:i1] = np.minimum(G[j0:j1, i0:i1], e)
    a = np.array(Image.open(W + 'road.png')); old = a[..., 0] / 255. * 24 - 8; m = (B < 16) & (T > B + .5) & (old > B - 3.) & (old < B + 3.); a[m, 0] = np.maximum(a[m, 0], np.clip(np.round((np.minimum(T[m], 16) + 8) / 24 * 255), 0, 255)); Image.fromarray(a).save(W + 'road.png')
    trou = (B < 6) & (T > B + .5) & (T > 6.) # sous le pont, la matière du sol voisin remplace le gravier, de proche en proche
    L = {nom: np.array(Image.open(W + nom)).astype(np.float32) for nom in ('splat0.png', 'splat1.png', 'soil.png')}; bon = ~((B < 6) | (T < 6)); r = trou.copy()
    for _ in range(14):
        n = sum(np.roll(bon, d, ax) for ax in (0, 1) for d in (1, -1)); g = r & (n > 0)
        for im in L.values(): im[g] = (sum(np.roll(im * bon[..., None], d, ax) for ax in (0, 1) for d in (1, -1))[g]) / n[g][:, None]
        bon |= g; r &= ~g
    for nom, im in L.items(): Image.fromarray(np.round(im).astype(np.uint8)).save(W + nom)
    b = bytearray(open(W + 'surf.bin', 'rb').read()); q = np.frombuffer(b, np.uint8, N * N, 589824).reshape(N, N).copy(); q[m] = np.maximum(q[m], np.clip((np.minimum(T[m], 23.8) + 8) * 8, 0, 255)).astype(np.uint8); b[589824:589824 + N * N] = q.tobytes(); open(W + 'surf.bin', 'wb').write(b); print('ponts : %d cases de 4 m rendues au sol naturel' % int((m & (old < 2)).sum()))
def paires(a): # couples de triangles confondus d'une tuile : numéros dans la carte entière
    g = D.geo(*a, brut=True); return [] if g is None else D.clignote(g[:-1], numeros=g[-1])
def plans(tours=6):
    TOUT = None
    for tour in range(tours):
        with ProcessPoolExecutor(int(os.environ.get('PROC', 7))) as e: C = [q for r in e.map(paires, [(x, z) for z in range(12) for x in range(12)]) for q in r]
        print('plans, tour %d : %d couples' % (tour + 1, len(C)))
        if not C or tour == tours - 1: break
        P, I, M = (np.load(D.A_ + '%s.npy' % k) for k in 'PIM'); A = np.array([[c[0], c[1]] for c in C]); T = np.unique(A); V = P[I[T]]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); l = np.linalg.norm(n, axis=1); n /= -l[:, None]; aire = dict(zip(T, l)); nor = dict(zip(T, n)); recule = {}
        base = {S_['CONCRETE'], S_['STONE'], S_['GOTHIC'], S_['ROOF']} # un socle passe toujours sous ce qui le recouvre
        for a, b in sorted(set(map(tuple, np.sort(A, 1))), key=lambda q: -max(aire[q[0]], aire[q[1]])):
            if a in recule or b in recule: continue
            ma, mb = M[I[a, 0]] in base, M[I[b, 0]] in base; p = a if ma and not mb else b if mb and not ma else a if aire[a] >= aire[b] else b; recule[p] = nor[p]
        # tout le pan recule d'un bloc : les triangles voisins qui partagent ses sommets et sa direction
        D_ = np.zeros((len(P), 3)); f = np.zeros(len(P), bool); t = np.array(list(recule)); N = np.array([recule[k] for k in t]); D_[I[t].ravel()] = np.repeat(N, 3, 0); f[I[t].ravel()] = True
        for _ in range(3):
            j = np.nonzero(f[I].any(1) & ~f[I].all(1))[0]; V = P[I[j]]; m = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); m /= -(np.linalg.norm(m, axis=1)[:, None] + 1e-12); k = f[I[j]].argmax(1); d = D_[I[j, k]]; j = j[(m * d).sum(1) > .999]; d = d[(m * d).sum(1) > .999]
            for c in range(3): h = ~f[I[j, c]]; D_[I[j[h], c]] = d[h]; f[I[j[h], c]] = True
        cle = lambda p: (np.round((p[:, 0] + 8192) * 500).astype(np.int64) << 42) | (np.round((p[:, 1] + 1024) * 500).astype(np.int64) << 21) | (np.round((p[:, 2] + 8192) * 500).astype(np.int64) % (1 << 21)) # points superposés, à 2 mm près
        for _ in range(2): # les dalles voisines ont leurs propres sommets : ceux qui sont au même endroit suivent, sinon une fente s'ouvre à la jointure
            sens = lambda n: ((np.round(n).astype(np.int64) + 1) * (1, 3, 9)).sum(1); KP = np.unique(cle(P[f])); K, o = np.unique(cle(P[f]) * 31 + sens(D_[f]), return_index=True); DK = D_[f][o]; g = np.concatenate([np.isin(cle(P[i:i + 2000000]), KP) for i in range(0, len(P), 2000000)]) & ~f # même point et même direction : un mur au même endroit ne suit pas la dalle
            if not g.any(): break
            j = np.nonzero(g[I].any(1))[0]; V = P[I[j]]; m = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); m /= -(np.linalg.norm(m, axis=1)[:, None] + 1e-12); q = sens(m)
            for c in range(3): v = I[j, c]; h = np.nonzero(g[v])[0]; w = v[h]; e = cle(P[w]) * 31 + q[h]; z = np.minimum(np.searchsorted(K, e), len(K) - 1); k = K[z] == e; k[k] = (m[h][k] * DK[z[k]]).sum(1) > .9; D_[w[k]] = DK[z[k]]; f[w[k]] = True
        P[f] -= D_[f] * (.010, .007, .013, .017, .008)[tour]; np.save(D.A_ + 'P.npy', P); TOUT = f if TOUT is None else TOUT | f; print('   pans reculés : %d triangles, %d sommets' % (len(recule), f.sum()))
    if TOUT is None: return
    P = np.load(D.A_ + 'P.npy'); f = TOUT; n = 0
    for nom in NOMS: # remet les sommets dans les paquets
        b = bytearray(open(W + nom + '.vpak', 'rb').read()); touche = False
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, _, _, nv, ni, off = struct.unpack_from('<IiiIII', b, 8 + k * 36)
            if i == 3: continue
            if f[n:n + nv].any(): b[off:off + nv * 12] = P[n:n + nv].astype('<f4').tobytes(); touche = True
            n += nv
        if touche: open(W + nom + '.vpak', 'wb').write(b)
SOUPLE = ('PAINT', 'YELLOW', 'TISSU', 'LAMP')
def plante(a): # sort de chaque plante d'une tuile : (numéro, 0 ôter | 1 déplacer, nouvelle altitude, raison)
    g = D.geo(*a); X, sp, s = D.lire_arbres(); x0, z0 = a[0] * D.T - 6144, a[1] * D.T - 6144; num = np.nonzero(D.ici(X, x0, z0))[0]; X, sp, s = X[num], np.minimum(sp[num], 19), s[num]; R = []
    if not len(X): return R
    so = sol(X[:, 0], X[:, 2]); H = D.HAUT[sp] * s; roc = sp >= 16; fait = np.zeros(len(X), bool); appui = np.zeros(len(X), bool)
    if g is not None:
        P, I, M, Q, C, *_ = g; K = Couches(P, I); mt = M[I[:, 0]]; pq = Q[I[:, 0]]; i, t, y = K.toutes(X, 1.2, 40.); ok = ~np.isin(mt[t], [S_[k] for k in SOUPLE]); i, t, y = i[ok], t[ok], y[ok]; appui[i[y < .35]] = True; L = {}
        for j, tt, v in zip(i, t, y):
            if v > .35 and v < (H[j] * .92 if not roc[j] else 2.): L.setdefault(j, []).append((v, tt))
        for j, l in L.items():
            l.sort(); v, tt = l[0]; m, p = STY[mt[tt]], NOMS[pq[tt]]; haut = l[-1][0]
            if m == 'WATER':
                if SP[sp[j]] not in ('jungle', 'kapok', 'palm', 'palmb', 'dead') and v > .3 and not roc[j]: R.append((num[j], 0, 0, 'arbre dans l’eau')); fait[j] = True
                continue
            if roc[j]:
                if v < 1.6 and m in ('ASPHALT', 'PAVING', 'WOOD', 'CONCRETE', 'MARBLE'): R.append((num[j], 0, 0, 'rocher à travers une dalle')); fait[j] = True
                continue
            if m == 'WOOD' and SP[sp[j]] in ('kapok', 'jungle') and p in ('v3n', 'vie3', 'delta', 'grands', 'v3', 'landes', 'celadon'): fait[j] = True; continue # cabanes et passerelles bâties autour d'un tronc
            if haut < 1.3 and m in ('GRASS', 'BRICK', 'BASALT', 'SANDSTONE') or haut < 1.3 and p == 'grands' and m in ('PAINTED', 'LIMESTONE') and H[j] < 5: R.append((num[j], 1, X[j, 1] + haut - .04, 'relevé dans son bac')); fait[j] = True; continue
            R.append((num[j], 0, 0, 'perce ' + ('une dalle' if haut < 1.3 else 'un mur, un toit ou un pont'))); fait[j] = True
        arb = np.nonzero((D.CIME[sp] > 1.5) & ~roc & ~fait)[0]
        if len(arb):
            q = np.arange(8) * .7854; r = D.CIME[sp[arb]] * s[arb] * .55; Y = np.stack([X[arb, None, 0] + np.cos(q) * r[:, None], np.repeat(X[arb, 1:2], 8, 1), X[arb, None, 2] + np.sin(q) * r[:, None]], -1).reshape(-1, 3); i, t, y = K.toutes(Y, 0., 40.); h = H[arb][i // 8]; ba = np.maximum(D.BASE[sp[arb]][i // 8] * h, 1.5)
            ok = ~np.isin(mt[t], [S_[k] for k in (*SOUPLE, 'WATER', 'METAL')]) & (y > ba * 1.05) & (y < h * .85); ok &= ~((mt[t] == S_['WOOD']) & np.isin(sp[arb][i // 8], (5, 6))); f = np.zeros((len(arb), 8), bool); f[i[ok] // 8, i[ok] % 8] = True; R += [(num[arb[k]], 2, 0, 'feuillage dans un bâtiment') for k in np.nonzero(f.sum(1) >= 2)[0]]
    # posé sur le sol, au plus bas du tour du tronc ; une plante portée par un ouvrage ne bouge pas
    ray = np.where(roc, .0, np.where(sp == 5, .8, .22) * s); q = np.arange(6) * 1.0472; bas = sol((X[:, 0:1] + np.cos(q) * ray[:, None]).ravel(), (X[:, 2:3] + np.sin(q) * ray[:, None]).ravel()).reshape(-1, 6).min(1); dy = X[:, 1] - so
    porte = np.zeros(len(X), bool)
    if g is not None: k0 = np.full(len(X), -9.); np.maximum.at(k0, i_ := Couches.toutes(K, X, 1.5, .35)[0], Couches.toutes(K, X, 1.5, .35)[2]); porte = k0 > -.6
    v = ~fait & ~roc & ~(porte & (dy > .3)); d = X[:, 1] - (bas - .06); R += [(num[j], 1, bas[j] - .06, 'reposé sur le sol') for j in np.nonzero(v & ((d > .10) & (d < 3.) | (d < -.35)))[0]]; R += [(num[j], 3, 0, 'perché à plus de 3 m, laissé : (%.0f, %.0f, %.0f) %s' % (*X[j], SP[sp[j]])) for j in np.nonzero(v & (d >= 3.) & (dy >= 1.))[0]]; R += [(num[j], 0, 0, 'au bord d’une paroi, racines dans le vide') for j in np.nonzero(v & (d >= 3.) & (dy < 1.))[0]]; return R
COQUES = [(3280, 2384), (-2224, 3600), (-3872, 1840), (5488, -3232), (-5104, 2880), (2489, 2528), (1314, 3179)] # épaves : aucun arbre dans la coque (GREVES dans nature.mjs)
def plantes():
    import poser_ville as pv; A = pv.lire_arbres()
    with ProcessPoolExecutor(int(os.environ.get('PROC', 7))) as e: R = [q for r in e.map(plante, [(x, z) for z in range(12) for x in range(12)]) for q in r]
    C = {}; U = A.view(np.uint16).reshape(-1, 6); ote = np.zeros(len(A), bool); H_ = []
    for n, q, y, r in R:
        if q == 3: H_.append(r); r = 'perché à plus de 3 m, laissé'
        C[r] = C.get(r, 0) + 1
        if q == 0: ote[n] = True
        elif q == 1: U[n, 1] = int(np.clip(round((y + 310) / 1600 * 65535), 0, 65535))
        elif q == 2: # une cime un peu trop large rétrécit ; trop près d'un mur, l'arbre s'en va
            if A[n, 7] > 34: A[n, 7] = int(A[n, 7] * .68)
            else: ote[n] = True
    x, _, z = pv.pos(A)
    for cx, cz in COQUES: ote |= np.hypot(x - cx, z - cz) < 13
    for r, k in sorted(C.items(), key=lambda q: -q[1]): print('   %6d %s' % (k, r))
    print('\n'.join(H_[:int(os.environ.get('N', 0))])); K = pv.ecrire_arbres(A[~ote]); pv.canopee(K, (-6050, 6050, -6050, 6050)); print('plantes : %d ôtées, %d restent' % (ote.sum(), len(K)))
def dalle(a): # points de sol bâti où l'herbe passerait à travers
    g = D.geo(*a, marge=4)
    return np.zeros((0, 2)) if g is None else D.herbe(g, points=True)
def herbe():
    from PIL import Image
    with ProcessPoolExecutor(int(os.environ.get('PROC', 7))) as e: X = np.concatenate(list(e.map(dalle, [(x, z) for z in range(12) for x in range(12)])))
    a = np.array(Image.open(W + 'soil.png')); N = a.shape[0]; m = np.zeros((N, N), bool); u, v = (X[:, 0] + 6144) / 12288 * N - .5, (X[:, 1] + 6144) / 12288 * N - .5
    for i in (0, 1):
        for j in (0, 1): m[np.clip(np.floor(v).astype(int) + j, 0, N - 1), np.clip(np.floor(u).astype(int) + i, 0, N - 1)] = True # les quatre cases que la carte mélange à cet endroit
    n = int((m & (a[..., 2] > 8)).sum()); a[m, 2] = 0; Image.fromarray(a).save(W + 'soil.png'); print('herbe : %d cases de 4 m dégagées' % n)
if __name__ == '__main__':
    K = sys.argv[1:] or ['restes', 'virages', 'pieds', 'sols', 'ponts', 'plans', 'plantes', 'herbe']
    if 'restes' in K: restes()
    if 'virages' in K: virages()
    if 'pieds' in K: import subprocess; subprocess.run([sys.executable, '-W', 'ignore', 'tools/world/verif_pose.py'], stdout=subprocess.DEVNULL); pieds()
    ranger()
    if 'sols' in K: sols()
    if 'ponts' in K: ponts()
    if 'plans' in K: plans()
    if 'plantes' in K: plantes()
    if 'herbe' in K: herbe()
