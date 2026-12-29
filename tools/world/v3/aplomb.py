"""Remet d'aplomb les objets sans support des paquets anciens (ville, monuments), listés dans aplomb.json (repérés par verif_pose.py, vus en photo). Appelé par assembler.py fin.
f : « oter » retire l'objet ; « pied » prolonge son pied jusqu'au sol ; « poser » le descend sur ce qu'il y a dessous (d : hauteur). en, t : centre et taille de sa boîte."""
import json, os, struct
import numpy as np
W = 'game/assets/world/'
def aplomb(G): # G : relief 4096 en mètres
    L = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'aplomb.json'), encoding='utf8')); fait = {}
    def sol(x, z): i, j = np.clip((x + 4096) / 2, 0, 4094), np.clip((z + 4096) / 2, 0, 4094); a, b = i.astype(int), j.astype(int); u, v = i - a, j - b; return (G[b, a] * (1 - u) + G[b, a + 1] * u) * (1 - v) + (G[b + 1, a] * (1 - u) + G[b + 1, a + 1] * u) * v
    for nom in sorted({q['p'] for q in L}):
        b = bytearray(open(W + nom + '.vpak', 'rb').read()); Q = [q for q in L if q['p'] == nom]
        def morceaux():
            for k in range(struct.unpack_from('<I', b, 4)[0]):
                e = 8 + k * 36; i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, e); x0, z0 = cx * sz - 4096, cz * sz - 4096; R = [q for q in Q if x0 - 60 < q['en'][0] < x0 + sz + 60 and z0 - 60 < q['en'][2] < z0 + sz + 60]
                if R and nv: yield e, i, nv, ni, off, lo, hi, R, np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).copy(), np.arange(nv).reshape(-1, 3) if i == 3 else np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3).copy()
        def dans(q, p, T): return (np.abs(p - np.array(q['en'])) < np.array(q['t']) / 2 + .08).all(1)[T].all(1) & (T[:, 0] != T[:, 1])
        for q in Q: q['y'] = [1e9, -1e9]
        for e, i, nv, ni, off, lo, hi, R, p, T in morceaux(): # l'objet peut être réparti dans plusieurs morceaux : sa hauteur totale dit s'il est encore à sa place d'origine
            for q in R:
                g = dans(q, p, T) if i != 3 else np.zeros(1, bool)
                if g.any(): y = p[T[g], 1]; q['y'] = [min(q['y'][0], float(y.min())), max(q['y'][1], float(y.max()))]
        Q = [q for q in Q if abs(q['y'][0] - q['en'][1] + q['t'][1] / 2) < .15 and abs(q['y'][1] - q['en'][1] - q['t'][1] / 2) < .15]; fait[nom] = len(Q)
        for e, i, nv, ni, off, lo, hi, R, p, T in morceaux():
            m = False
            for q in R:
                g = dans(q, p, T)
                if not g.any(): continue
                v = np.unique(T[g]); y = p[v, 1]
                if q['f'] == 'oter':
                    if i == 3: p[T[g, 1]] = p[T[g, 0]]; p[T[g, 2]] = p[T[g, 0]]
                    else: T[g] = T[g][:, :1]
                elif q['f'] == 'poser': p[v, 1] -= q['d']
                else:
                    w = v[y < q['y'][0] + .06]
                    if len(w): p[w, 1] = np.minimum(p[w, 1], sol(p[w, 0], p[w, 2]).min() - .3)
                m = True
            if m:
                b[off:off + nv * 12] = p.tobytes(); struct.pack_into('<ff', b, e + 24, min(lo, float(p[:, 1].min())), hi)
                if i != 3: b[off + nv * 40:off + nv * 40 + ni * 4] = T.astype(np.uint32).tobytes()
        open(W + nom + '.vpak', 'wb').write(b)
    print('aplomb :', ', '.join('%s %d' % v for v in fait.items()) or 'rien à reprendre')
VIGNES = [(-560, 220, .4, 90, 70), (-300, 760, -.7, 80, 60)] # les deux vignes de Clairlac (m3.mjs) : centre, angle, longueur, largeur ; rangs tous les 2,8 m, tronçons de 5 m
def vignes(R): # arrache les tronçons de haie qu'une route ou une piste plus récente traverse, en gardant le bout fermé des rangs qui restent
    from pistes_sol import tracer
    D, _ = tracer(4096, R, 4., lambda k: k != 'tunnel'); f = W + 'monuments.vpak'; b = bytearray(open(f, 'rb').read()); n = 0
    from riviere import bord
    def pris(x, z): return float(D[int(round((z + 4096) / 2)), int(round((x + 4096) / 2))]) < 1.3 or float(bord(x, z, 6.)[0]) < 3 # ni dans la rivière
    for cx0, cz0, a, w, h in VIGNES:
        X = np.array([np.cos(a), np.sin(a)]); Z = np.array([-X[1], X[0]]); lignes = np.arange(-h / 2, h / 2, 2.8); bouts = np.arange(-w / 2, w / 2, 5.); at = lambda i, j: np.array([cx0, cz0]) + X * i + Z * j
        O = np.array([[any(pris(*at(i + e, j)) for e in np.linspace(0, 5, 6)) for i in bouts] for j in lignes]); n += O.sum()
        if not O.any(): continue
        for k in range(struct.unpack_from('<I', b, 4)[0]):
            i, cx, cz, nv, ni, off, lo, hi, sz = struct.unpack_from('<IiiIIIffI', b, 8 + k * 36); x0, z0 = cx * sz - 4096, cz * sz - 4096
            if not nv or not (x0 - 60 < cx0 < x0 + sz + 60 and z0 - 60 < cz0 < z0 + sz + 60): continue
            p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).copy(); T = np.arange(nv).reshape(-1, 3) if i == 3 else np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3).copy(); q = p[:, [0, 2]] - [cx0, cz0]; U, N = q @ X, q @ Z; u, v = U[T], N[T]; c, r = u.mean(1), v.mean(1); l = np.round((r + h / 2) / 2.8).astype(int); ok = (l >= 0) & (l < len(lignes)); l = np.clip(l, 0, len(lignes) - 1); ok &= (np.abs(v - lignes[l][:, None]) < .4).all(1) & (np.abs(c) < w / 2 + .1)
            t = (c + w / 2) / 5; g = np.clip(np.floor(t).astype(int), 0, len(bouts) - 1); bout = np.ptp(u, axis=1) < .05; B = np.pad(O, ((0, 0), (1, 1)), constant_values=True); m = np.round(t).astype(int).clip(0, len(bouts)); ote = ok & np.where(bout, B[l, m] & B[l, m + 1] & (O[l, np.clip(m - 1, 0, len(bouts) - 1)] | O[l, np.clip(m, 0, len(bouts) - 1)]), O[l, g])
            if not ote.any(): continue
            if i == 3: p[T[ote, 1]] = p[T[ote, 0]]; p[T[ote, 2]] = p[T[ote, 0]]; b[off:off + nv * 12] = p.tobytes()
            else: T[ote] = T[ote][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = T.astype(np.uint32).tobytes()
    open(f, 'wb').write(b); print('vignes : %d tronçons de haie arrachés sur le passage des pistes' % n)
