# Retouches ciblées des données livrées du monde, sans rien régénérer (les tracés de routes changent selon la version de Node). Lancer : PYTHONIOENCODING=utf8 python tools/world/retouches.py [ecrire]
# Chaque retouche ne sert qu'une fois : elle est notée dans game/assets/world/retouches.json. Après un build_world.sh complet, supprimer ce fichier puis relancer.
import json, os, struct, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); W = 'game/assets/world/'; ECRIRE = 'ecrire' in sys.argv; NOTE = W + 'retouches.json'
fait = json.load(open(NOTE, encoding='utf8')) if os.path.exists(NOTE) else []
R = json.load(open(W + 'roads.json', encoding='utf8')); IX = {r['id']: r for r in R}; ORD = [r['id'] for r in R]
B = {}
def buf(n): 
    if n not in B: B[n] = bytearray(open(W + n, 'rb').read())
    return B[n]
def morceaux(n):
    b = buf(n + '.vpak')
    for k in range(struct.unpack_from('<I', b, 4)[0]):
        i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36); yield k, i, cx * sz - 6144, cz * sz - 6144, sz, nv, ni, off
def pts(n, nv, off): return np.frombuffer(buf(n + '.vpak'), np.float32, nv * 3, off).reshape(-1, 3)
def proj(rid, x, z): # distance au tracé, écart signé, abscisse, hauteur
    P = np.array([p[:3] for p in IX[rid]['p']], float); a = P[:-1]; d = P[1:] - a; l = np.hypot(d[:, 0], d[:, 2]); sc = np.r_[0, np.cumsum(l)]; best = np.full(len(x), 1e9); lat = np.zeros(len(x)); S = np.zeros(len(x)); Y = np.zeros(len(x))
    pr = np.nonzero((a[:, 0] > x.min() - 80) & (a[:, 0] < x.max() + 80) & (a[:, 2] > z.min() - 80) & (a[:, 2] < z.max() + 80))[0]
    for i in pr:
        L = l[i] ** 2 or 1; t = np.clip(((x - a[i, 0]) * d[i, 0] + (z - a[i, 2]) * d[i, 2]) / L, 0, 1); ex = x - a[i, 0] - d[i, 0] * t; ez = z - a[i, 2] - d[i, 2] * t; q = np.hypot(ex, ez); m = q < best; best[m] = q[m]; lat[m] = ((ez * d[i, 0] - ex * d[i, 2]) / (l[i] or 1))[m]; S[m] = (sc[i] + t * l[i])[m]; Y[m] = (a[i, 1] + d[i, 1] * t)[m]
    return best, lat, S, Y
def absc(rid): P = np.array([p[:3] for p in IX[rid]['p']], float); return np.r_[0, np.cumsum(np.hypot(np.diff(P[:, 0]), np.diff(P[:, 2])))], P
def residu(rid, p, n): # un morceau de chaussée suit sa route : ses sommets vont par deux au même écart
    _, lat, _, _ = proj(rid, p[:, 0], p[:, 2]); q = np.sort(lat.reshape(-1, n), 1); return np.abs(q[:, 1] - q[:, 0]) + np.abs(q[:, n - 1] - q[:, n - 2])
def relever(rid, S, DY, voisine=None, r0=5., r1=22., borne=None):
    """Ajoute une hauteur DY(S) le long d'une route : chaussée, glissières, collisions, sol, plantes, tracé. voisine : route voisine à ne pas déplacer."""
    f = lambda s: np.interp(s, S, DY); sc, P = absc(rid); m = (sc >= S[0] - 5) & (sc <= S[-1] + 5); x0, z0 = P[m][:, [0, 2]].min(0) - 40; x1, z1 = P[m][:, [0, 2]].max(0) + 40; hw = IX[rid]['w'] / 2; tot = 0
    for k, i, cx, cz, sz, nv, ni, off in morceaux('infra'):
        if cx > x1 or cz > z1 or cx + sz < x0 or cz + sz < z0: continue
        p = pts('infra', nv, off); d, lat, s, y = proj(rid, p[:, 0], p[:, 2]); g = np.ones(nv, bool)
        if voisine and nv >= 4: # les routes sont rangées l'une après l'autre dans chaque morceau : on cherche la coupure
            n = 3 if i == 3 else 4; c = np.r_[0, np.cumsum(residu(rid, p, n) - residu(voisine, p, n))]; premier = ORD.index(rid) < ORD.index(voisine); c = -c if premier else c; k_ = int(c.argmax()) * n; g[:] = False; g[:k_] = premier; g[k_:] = not premier
        g &= (d < hw + 9) & (np.abs(p[:, 1] - y) < 7); v = np.where(g, f(s), 0.); q = p.copy(); q[:, 1] += v.astype(np.float32); buf('infra.vpak')[off:off + nv * 12] = q.tobytes(); tot += int((np.abs(v) > .005).sum())
        e = 8 + k * 36 + 24; lo, hi = struct.unpack_from('<ff', buf('infra.vpak'), e); struct.pack_into('<ff', buf('infra.vpak'), e, min(lo, float(q[:, 1].min())), max(hi, float(q[:, 1].max())))
    def champ(x, z, h): # effet sur le sol et ce qui y est posé
        d, _, s, y = proj(rid, x, z); t = np.clip((d - r0) / (r1 - r0), 0, 1); return f(s) * (1 - t * t * (3 - 2 * t)) * (np.abs(h - y) < 9)
    for n, N in (('height_hi.bin', 6144), ('height_lo.bin', 3072)):
        c = 12288 / N; H = np.frombuffer(buf(n), np.uint16).reshape(N, N).copy(); i0, i1 = int((x0 + 6144) / c), int((x1 + 6144) / c) + 1; j0, j1 = int((z0 + 6144) / c), int((z1 + 6144) / c) + 1; X, Z = np.meshgrid(np.arange(i0, i1) * c - 6144, np.arange(j0, j1) * c - 6144); h = H[j0:j1, i0:i1] / 65535 * 1600 - 310; dy = champ(X.ravel(), Z.ravel(), h.ravel()).reshape(h.shape)
        if borne: d = proj(rid, X.ravel(), Z.ravel())[0].reshape(h.shape); dy = borne(X, Z, h + dy, d) - h
        H[j0:j1, i0:i1] = np.where(np.abs(dy) > .01, np.round((h + dy + 310) / 1600 * 65535), H[j0:j1, i0:i1]).astype(np.uint16); buf(n)[:] = H.tobytes()
    T = buf('trees.bin'); A = np.frombuffer(T, np.uint8, len(T) - 9217 * 4, 9217 * 4).reshape(-1, 12).copy(); U = A.copy().view(np.uint16); x, y, z = U[:, 0] * .1875 - 6144, U[:, 1] / 65535 * 1600 - 310, U[:, 2] * .1875 - 6144; g = np.nonzero((x > x0) & (x < x1) & (z > z0) & (z < z1))[0]
    if len(g): dy = champ(x[g], z[g], y[g]); U[g, 1] = np.round((y[g] + dy + 310) / 1600 * 65535).astype(np.uint16); T[9217 * 4:] = U.tobytes()
    s, _ = absc(rid)
    for p, v in zip(IX[rid]['p'], f(s)): p[1] = round(p[1] + float(v), 2)
    print(' ', rid, 'sommets relevés', tot, 'plantes', len(g), 'max +%.2f m' % max(DY))
def deplacer(paquet, c, r, v, h=9.): # déplace un petit objet (lampadaire) et sa lumière
    n = 0; c = np.array(c)
    for k, i, cx, cz, sz, nv, ni, off in morceaux(paquet):
        if i == 3 or not (cx - 5 < c[0] < cx + sz + 5 and cz - 5 < c[2] < cz + sz + 5): continue
        p = pts(paquet, nv, off).copy(); m = (np.hypot(p[:, 0] - c[0], p[:, 2] - c[2]) < r) & (p[:, 1] > c[1] - 1) & (p[:, 1] < c[1] + h); p[m] += np.array(v, np.float32); buf(paquet + '.vpak')[off:off + nv * 12] = p.tobytes(); n += int(m.sum())
    L = np.frombuffer(buf('lamps.bin'), np.float32).reshape(-1, 4).copy(); m = (np.hypot(L[:, 0] - c[0], L[:, 2] - c[2]) < r) & (abs(L[:, 1] - c[1]) < h); L[m, :3] += np.array(v, np.float32); buf('lamps.bin')[:] = L.tobytes(); print('  objet déplacé', n, 'sommets,', int(m.sum()), 'lumière')
def lisse(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def academie(): # la chaussée arrive au niveau de la place (104,06) avant d'y entrer
    sc, P = absc('academie'); S = np.arange(790., 966., 2.); y = np.interp(S, sc, P[:, 1]); but = np.interp(S, [790, 919, 966], [0, 1, 1]); fin = 104.03 - y; DY = np.where(S >= 919, fin, np.interp(919, S, fin) * lisse(790, 919, S)); 
    def borne(x, z, h, d): r = np.hypot(x + 2760, z + 260); h = np.where(r < 89, np.minimum(h, 103.72), h); return np.where((r >= 89) & (r < 95) & (d > 5) & (d < 26), np.maximum(h, 103.98 - (r - 89) * .14), h) # sous le dallage, et bord comblé
    relever('academie', S, np.maximum(DY, 0), borne=borne)
def lampe(): deplacer('monuments', (751.4, 464.4, -1698), .6, (0, .05, -9)); deplacer('monuments', (768.6, 464.1, -1698), .6, (0, .9, -7)) # carrefour de la citadelle : hors de la chaussée
for nom, f in (('academie', academie), ('lampe-citadelle', lampe)):
    if nom in fait: print(nom, ': déjà fait'); continue
    print(nom); f(); fait.append(nom)
if ECRIRE:
    for n, b in B.items(): open(W + n, 'wb').write(b)
    open(W + 'roads.json', 'w', encoding='utf8', newline='').write(json.dumps(R, ensure_ascii=False, separators=(',', ':'))); json.dump(fait, open(NOTE, 'w', encoding='utf8'), ensure_ascii=False); print('écrit :', ', '.join(B), 'roads.json')
