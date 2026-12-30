# Contrôle des détails sur toute la carte, tuile par tuile. Lancer après verif_pose.py (il range la géométrie dans build/audit) : PYTHONUTF8=1 python tools/world/verif_detail.py [clignote arbres herbe gens lampes]
#   clignote : deux surfaces au même endroit (elles se disputent l'image) ; arbres : tronc ou feuillage dans un mur, un toit, une dalle, arbre en l'air ou enterré ; herbe : herbe et buissons qui traversent un sol bâti ; gens, lampes : dans un mur ou sans sol
# Liste complète : build/audit/detail.json, du plus gros au plus petit.
import json, os, struct, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from verif_carte import W, sol, eau
from verif_pose import NOMS, STY, Grille
from verif_surface import Couches
from verif_arbres import HAUT, CIME, BASE
A_ = 'build/audit/'; T = 1024; ECART = float(os.environ.get('ECART', .004)) # en mètres : plus près, deux surfaces clignotent
S_ = {k: i for i, k in enumerate(STY)}
def couleurs(): # teinte de chaque sommet, dans l'ordre de charger()
    C = []
    for f in NOMS:
        b = open(W + f + '.vpak', 'rb').read()
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36)
            if i != 3: C.append(np.frombuffer(b, np.uint8, nv * 4, off + nv * 32).reshape(-1, 4))
    np.save(A_ + 'C.npy', np.concatenate(C))
def geo(tx, tz, marge=40, brut=False): # brut : ajoute le numéro de chaque triangle dans la carte entière
    P, I, M, Q, C = (np.load(A_ + '%s.npy' % k, mmap_mode='r') for k in 'PIMQC'); G = np.load(A_ + 'G.npy', mmap_mode='r'); x0, z0 = tx * T - 6144, tz * T - 6144
    num = np.nonzero((G[:, 0] > x0 - marge) & (G[:, 0] < x0 + T + marge) & (G[:, 1] > z0 - marge) & (G[:, 1] < z0 + T + marge))[0]; I = np.array(I[num])
    if not len(I): return None
    u, inv = np.unique(I, return_inverse=True); return np.array(P[u], float), inv.reshape(-1, 3), np.array(M[u]), np.array(Q[u]), np.array(C[u]), x0, z0, *((num,) if brut else ())
def groupes(L, pas=12): # réunit les points voisins : (genre, clé, somme, pire, lieu)
    D = {}
    for g, k, v, x, y, z, *r in L: D.setdefault((g, k, round(x / pas), round(z / pas)), []).append((v, x, y, z, *r))
    return [dict(genre=g, quoi=k, v=round(float(sum(q[0] for q in l)), 2), n=len(l), en=[round(float(a), 1) for a in max(l, key=lambda q: q[0])[1:4]]) for (g, k, _, _), l in D.items()]
def clignote(g, numeros=None): # numeros : rend les couples de triangles au lieu des endroits
    P, I, M, Q, C, x0, z0 = g; V = P[I]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); a = np.linalg.norm(n, axis=1); ok = (a > .12) & (V.mean(1)[:, 0] >= x0) & (V.mean(1)[:, 0] < x0 + T) & (V.mean(1)[:, 2] >= z0) & (V.mean(1)[:, 2] < z0 + T) & ~np.isin(M[I[:, 0]], [S_['WATER'], S_['LAVA']]); V, n, a, I = V[ok], n[ok] / a[ok, None], a[ok] / 2, I[ok]; num = None if numeros is None else numeros[ok]; CO = set()
    if not len(V): return []
    m, q, c = M[I[:, 0]], Q[I[:, 0]], C[I[:, 0]].astype(int); o = np.array([x0 + T / 2, 0, z0 + T / 2]); d = ((V.mean(1) - o) * n).sum(1); L = []
    # points d'essai dans chaque triangle, puis triangles du même plan qui les contiennent
    k = np.clip(np.ceil(a / .8), 1, 60).astype(int); i = np.repeat(np.arange(len(V)), k); r = np.random.default_rng(3); u, v = r.random(len(i)), r.random(len(i)); f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]; X = V[i, 0] + (V[i, 1] - V[i, 0]) * u[:, None] + (V[i, 2] - V[i, 0]) * v[:, None]
    ax = np.abs(n).argmax(1); lo, hi = V.min(1), V.max(1); vus = set()
    for axe in range(3):
        p, s = [j for j in range(3) if j != axe]; t = np.nonzero(ax == axe)[0]; g_ = np.nonzero(ax[i] == axe)[0]
        if not len(t) or not len(g_): continue
        sg = np.sign(n[t, axe]).astype(int); c0 = np.floor((lo[t][:, [p, s]] - o[[p, s]] + 3000) / 4).astype(np.int64); c1 = np.floor((hi[t][:, [p, s]] - o[[p, s]] + 3000) / 4).astype(np.int64); nx, ny = (c1 - c0 + 1).T; ct = nx * ny; tt = np.repeat(np.arange(len(t)), ct); w = np.arange(ct.sum()) - np.repeat(np.cumsum(ct) - ct, ct)
        ce = (c0[tt, 0] + w % nx[tt]) * 2048 + c0[tt, 1] + w // nx[tt]
        # hauteur du plan au centre de la case : range par tranches de 0,5 m selon l'axe
        nn = n[t]; pt = V[t, 0]; cx = (c0[tt, 0] + w % nx[tt]) * 4 - 3000 + 2 + o[p]; cy = (c0[tt, 1] + w // nx[tt]) * 4 - 3000 + 2 + o[s]; hc = pt[tt, axe] - (nn[tt, p] * (cx - pt[tt, p]) + nn[tt, s] * (cy - pt[tt, s])) / nn[tt, axe]
        cle = ((ce * 2 + (sg[tt] > 0)) * 8192 + np.clip(np.floor((hc - o[axe] + 2000) * 2), 0, 8191).astype(np.int64)); od = np.argsort(cle, kind='stable'); cle, tt = cle[od], tt[od]
        Y = X[g_]; ii = i[g_]; n2 = n[ii]; ca = np.floor((Y[:, [p, s]] - o[[p, s]] + 3000) / 4).astype(np.int64); cx = ca[:, 0] * 4 - 2998 + o[p]; cy = ca[:, 1] * 4 - 2998 + o[s]; hc = Y[:, axe] - (n2[:, p] * (cx - Y[:, p]) + n2[:, s] * (cy - Y[:, s])) / n2[:, axe]; b0 = np.floor((hc - o[axe] + 2000) * 2).astype(np.int64)
        for dk in (-1, 0, 1):
            kk = (((ca[:, 0] * 2048 + ca[:, 1]) * 2 + (n2[:, axe] > 0)) * 8192 + np.clip(b0 + dk, 0, 8191)); a0 = np.searchsorted(cle, kk, 'left'); nb = np.searchsorted(cle, kk, 'right') - a0
            for part in np.array_split(np.arange(len(kk)), max(1, int(nb.sum() // 5e6) + 1)):
                e = np.repeat(part, nb[part]); w = np.arange(nb[part].sum()) - np.repeat(np.cumsum(nb[part]) - nb[part], nb[part]); j = t[tt[a0[e] + w]]; g2 = j != ii[e]; e, j = e[g2], j[g2]
                if not len(e): continue
                y = Y[e]; ec = ((y - V[j, 0]) * n[j]).sum(1); g2 = (np.abs(ec) < ECART) & ((n[j] * n2[e]).sum(1) > .995); e, j, y, ec = e[g2], j[g2], y[g2], ec[g2]; A, B, D = V[j, 0], V[j, 1], V[j, 2]; de = (B[:, s] - D[:, s]) * (A[:, p] - D[:, p]) + (D[:, p] - B[:, p]) * (A[:, s] - D[:, s]); u = ((B[:, s] - D[:, s]) * (y[:, p] - D[:, p]) + (D[:, p] - B[:, p]) * (y[:, s] - D[:, s])) / de; v = ((D[:, s] - A[:, s]) * (y[:, p] - D[:, p]) + (A[:, p] - D[:, p]) * (y[:, s] - D[:, s])) / de
                h = (u > .02) & (v > .02) & (u + v < .98); src = ii[e[h]]; j = j[h]; y = y[h]; dif = (m[src] != m[j]) | (np.abs(c[src] - c[j])[:, :3].sum(1) > 24)
                if num is not None: v_ = y[dif]; w_ = v_[:, 1] > sol(v_[:, 0], v_[:, 2]) - .05; CO.update(map(tuple, np.unique(np.stack([num[src[dif]][w_], num[j[dif]][w_]], 1), axis=0))); continue
                for a_, b_, x in zip(src[dif], j[dif], y[dif]):
                    x_ = (a_, round(x[0], 2), round(x[1], 2), round(x[2], 2))
                    if x_ in vus: continue
                    vus.add(x_); L.append(('clignote', ' + '.join(sorted((NOMS[q[a_]] + ' ' + STY[m[a_]], NOMS[q[b_]] + ' ' + STY[m[b_]]))), a[a_] / k[a_] / 2, *x))
    if num is not None: return list(CO)
    if L: # sous la terre ou couvert : personne ne le voit
        X = np.array([l[3:6] for l in L]); vis = X[:, 1] > sol(X[:, 0], X[:, 2]) - .02; L = [l for l, b in zip(L, vis) if b]
    return groupes(L, 20)
def lire_arbres(): b = open(W + 'trees.bin', 'rb').read(); A = np.frombuffer(b, np.uint8, len(b) - 9217 * 4, 9217 * 4).reshape(-1, 12); q = A[:, :6].copy().view('<u2').astype(float); return np.stack([q[:, 0] * .1875 - 6144, q[:, 1] / 65535 * 1600 - 310, q[:, 2] * .1875 - 6144], 1), A[:, 6], A[:, 7] / 50
def ici(X, x0, z0): return (X[:, 0] >= x0) & (X[:, 0] < x0 + T) & (X[:, 2] >= z0) & (X[:, 2] < z0 + T)
def arbres(g):
    P, I, M, Q, C, x0, z0 = g; X, sp, s = lire_arbres(); o = ici(X, x0, z0); X, sp, s = X[o], np.minimum(sp[o], 19), s[o]; H = HAUT[sp] * s; L = []; roc = sp >= 16
    if not len(X): return []
    K = Couches(P, I); mt = M[I[:, 0]]; pq = Q[I[:, 0]]; i, t, y = K.toutes(X, 1.2, 40.); ok = ~np.isin(mt[t], [S_['PAINT'], S_['YELLOW'], S_['WATER'], S_['TISSU'], S_['LAMP']]); i, t, y = i[ok], t[ok], y[ok]
    nom = lambda t: NOMS[pq[t]] + ' ' + STY[mt[t]]; so = sol(X[:, 0], X[:, 2]); dy = X[:, 1] - so; sup = np.full(len(X), -9.); q = y < .35; np.maximum.at(sup, i[q], y[q])
    for j in np.nonzero((dy > .45) & (sup < -.45) & ~roc | (dy > 1.) & (sup < -1.))[0]: L.append(('arbre en l’air', 'sorte %d' % sp[j], dy[j], *X[j]))
    for j in np.nonzero((dy < -np.where(roc, 3., 1.2)) & (sup < -1.))[0]: L.append(('arbre enterré', 'sorte %d' % sp[j], -dy[j], *X[j]))
    q = (y > .35) & (y < np.where(roc, 2.2, H * .92)[i]); vu = {}
    for j, tt, v in zip(i[q], t[q], y[q]): vu.setdefault(j, []).append((v, tt))
    for j, l in vu.items():
        v, tt = min(l); dalle = v < 1.3 and len(l) == 1; L.append(('plante sous une dalle' if dalle else 'plante sous un toit ou dans un mur', nom(tt), min(H[j], 20), *X[j]))
    # feuillage dans un bâtiment : huit points à mi-rayon de la cime, un toit ou un plancher les coupe
    arb = np.nonzero((CIME[sp] > 1.5) & ~roc)[0]; a = np.arange(8) * .7854; r = CIME[sp[arb]] * s[arb] * .55; Y = np.stack([X[arb, None, 0] + np.cos(a) * r[:, None], np.repeat(X[arb, 1:2], 8, 1), X[arb, None, 2] + np.sin(a) * r[:, None]], -1).reshape(-1, 3); i, t, y = K.toutes(Y, 0., 40.); h = H[arb][i // 8]; ba = np.maximum(BASE[sp[arb]][i // 8] * h, 1.5); ok = ~np.isin(mt[t], [S_['PAINT'], S_['YELLOW'], S_['WATER'], S_['TISSU'], S_['LAMP'], S_['METAL']]) & (y > ba * 1.05) & (y < h * .85); f = np.zeros((len(arb), 8), bool); f[i[ok] // 8, i[ok] % 8] = True; ex = {}
    for k, tt in zip(i[ok] // 8, t[ok]): ex[k] = tt
    for k in np.nonzero(f.sum(1) >= 2)[0]:
        if arb[k] not in vu: L.append(('feuillage dans un bâtiment', nom(ex[k]), f[k].sum(), *X[arb[k]]))
    return groupes(L, 8)
def cartes():
    from PIL import Image
    return {k: np.asarray(Image.open(W + k + '.png')) for k in ('splat0', 'splat1', 'soil', 'road')}
def herbe(g, points=False):
    P, I, M, Q, C, x0, z0 = g; V = P[I]; n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); l = np.linalg.norm(n, axis=1); ok = (l > .6) & (n[:, 1] > .85 * l) & ~np.isin(M[I[:, 0]], [S_[k] for k in ('GRASS', 'WATER', 'LAVA', 'THATCH')]); V, I_, a = V[ok], I[ok], l[ok] / 2
    if not len(V): return np.zeros((0, 2)) if points else []
    k = np.clip(np.ceil(a / 1.), 1, 300).astype(int); i = np.repeat(np.arange(len(V)), k); r = np.random.default_rng(5); u, v = r.random(len(i)), r.random(len(i)); f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]; X = V[i, 0] + (V[i, 1] - V[i, 0]) * u[:, None] + (V[i, 2] - V[i, 0]) * v[:, None]; e = X[:, 1] - sol(X[:, 0], X[:, 2]); g_ = (e > -.05) & (e < .45) & ici(X, x0, z0); X, i, e = X[g_], i[g_], e[g_]
    if points: return X[:, [0, 2]]
    if not len(X): return []
    c = cartes(); lit = lambda k: (lambda A: A[np.clip(((X[:, 2] + 6144) / 12288 * A.shape[0]).astype(int), 0, A.shape[0] - 1), np.clip(((X[:, 0] + 6144) / 12288 * A.shape[1]).astype(int), 0, A.shape[1] - 1)].astype(float) / 255)(c[k]); s0, s1, so, rd = lit('splat0'), lit('splat1'), lit('soil'), lit('road'); m = (s0[:, 0] * 1.15 + s0[:, 1] * .85 + s0[:, 2] * .9 + s1[:, 2] * .12) * so[:, 2] * np.clip(((rd[:, 0] if rd.ndim > 1 else rd) - .35) / .03, 0, 1); b = m > .22; L = [('herbe à travers un sol', NOMS[Q[I_[j, 0]]] + ' ' + STY[M[I_[j, 0]]], a[j] / k[j], *x) for j, x in zip(i[b], X[b])]
    return groupes(L, 24)
def dans_un_mur(K, X, h, r): # part de seize rayons courts qui touchent un mur, à hauteur h
    V = K.V; return None
def gens(g):
    P, I, M, Q, C, x0, z0 = g; G = json.load(open(W + 'gens.json', encoding='utf8')); X = np.array([q[:3] for q in G], float); o = ici(X, x0, z0); X = X[o]; R = np.array([q[3] if len(q) > 3 else 2 for q in G], float)[o]
    if not len(X): return []
    K = Couches(P, I); mt = M[I[:, 0]]; i, t, y = K.toutes(X, 1.5, 2.2); sup = np.full(len(X), -9.); np.maximum.at(sup, i[y < .4], y[y < .4]); so = sol(X[:, 0], X[:, 2]) - X[:, 1]; so = np.where(so < .4, so, -9); base = np.maximum(sup, so); L = [('passants en l’air ou enterrés', '', 1, *X[j]) for j in np.nonzero(np.abs(base) > .3)[0]]; q = (y > .5) & (y < 1.8); L += [('passants dans un objet', NOMS[Q[I[t_, 0]]] + ' ' + STY[mt[t_]], 1, *X[j]) for j, t_ in {j: t_ for j, t_ in zip(i[q], t[q]) if mt[t_] not in (S_['TISSU'], S_['LAMP'])}.items()]; return groupes(L, 3)
QUOI = dict(clignote=clignote, arbres=arbres, herbe=herbe, gens=gens)
def tuile(a):
    g = geo(*a[:2])
    if g is None: return []
    return [q for k in a[2] for q in QUOI[k](g)]
if __name__ == '__main__':
    K = [k for k in sys.argv[1:] if k in QUOI] or list(QUOI); couleurs(); L = []
    with ProcessPoolExecutor(int(os.environ.get('PROC', 7))) as e: [L.extend(r) for r in e.map(tuile, [(x, z, K) for z in range(12) for x in range(12)])]
    f = A_ + 'detail_%s.json' % ('_'.join(K) if len(K) < 4 else 'tout'); L.sort(key=lambda q: -q['v']); json.dump(L, open(f, 'w', encoding='utf8'), ensure_ascii=False)
    for g in dict.fromkeys(q['genre'] for q in L):
        l = [q for q in L if q['genre'] == g]; print('== %s : %d endroits, total %.0f' % (g, len(l), sum(q['v'] for q in l))); [print('  %7.1f n%-4d %s %s' % (q['v'], q['n'], q['en'], q['quoi'])) for q in l[:int(os.environ.get('N', 25))]]
