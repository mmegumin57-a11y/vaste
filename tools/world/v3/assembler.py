# V3, étapes 3 et 5 : reporte le nouveau relief, les routes, les bâtiments et les matières dans les données livrées.
#   python tools/world/v3/assembler.py sol   (après infra.mjs)   puis   node tools/world/v3/batir.mjs   puis   python tools/world/v3/assembler.py fin
# Part toujours de build/v4/base (version v2-corrigee) : relançable autant de fois qu'on veut.
import sys, os, functools; sys.path.insert(0, 'tools/world'); from paquets import NEUFS; TERRES = [n for n in NEUFS if n != 'voies2']
import patient
import json, math, os, shutil, struct, subprocess, sys
import numpy as np
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')); sys.path[:0] = ['tools/world/v3', 'tools/world']
import verif_arbres, debris
from bruit import edt, fbm, ss
from sites import CHATEAU, CAPITALE, TERRASSES
Image.MAX_IMAGE_PIXELS = None; M = 6144; N = 3072; W = 'game/assets/world/'; B = 'build/v4/base/'; E = 'build/v4/w/'; O = 'build/v4/o/'; mode = sys.argv[1]
f32 = lambda f, n: np.fromfile(f, np.float32).reshape(n, n)
GARDES = [] # églises et moulins conservés au milieu des nouveaux villages
def bourgs(): # carte (pas de 2 m) des anciennes maisons de village à ôter, des deux côtés d'un bout de route (bourgs.json) ; bourgs.mjs bâtit les nouvelles
    Rt = {r['id']: r for r in json.load(open(W + 'roads.json', encoding='utf8'))}; K = np.zeros((M, M), bool); X, Z = np.meshgrid(np.arange(M) * 2. - 6144, np.arange(M) * 2. - 6144)
    def sur(i, s, e):
        P = np.array([p[:3] for p in Rt[i]['p']], float)[:, [0, 2]]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; k = min(int(np.searchsorted(L, s, 'right')) - 1, len(P) - 2); t = (P[k + 1] - P[k]) / (L[k + 1] - L[k]); return P[k] + t * (s - L[k]) + np.array([-t[1], t[0]]) * e
    for b in json.load(open('tools/world/v3/bourgs.json', encoding='utf8')):
        w = Rt[b['route']]['w'] / 2 + 4; P = [sur(b['route'], s, 0) for s in range(b['s0'], b['s1'] + 1, 5)]; k = np.zeros((M, M), bool); pr = np.zeros((M, M), bool)
        for p in P: i0, j0 = [int((v - b['large'] + 6144) // 2) for v in p]; n = b['large'] + 2; s = np.s_[j0:j0 + n, i0:i0 + n]; d = np.hypot(X[s] - p[0], Z[s] - p[1]); k[s] |= d < b['large']; pr[s] |= d < w
        for q in b.get('garder', []): c, ray = (q[1:3], q[3]) if q[0] == 'x' else (sur(*q[:3]), q[3]); GARDES.append((*c, ray)); k &= np.hypot(X - c[0], Z - c[1]) > ray
        K |= k & ~pr
    K |= np.hypot(X + 1073.3, Z + 2291.6) < 3.2 # vieux panneau au milieu du départ de la route du Grand Vent
    return K
BETES = [] # points des vaches ôtées
def troupeaux(): # une vache = plusieurs points : regroupe tout ce qui est à moins de 26 m
    P = np.array(BETES); L = []
    while len(P): q = np.hypot(P[:, 0] - P[0, 0], P[:, 2] - P[0, 2]) < 26; c = P[q].mean(0); L.append([round(float(c[0]), 1), round(float(c[1]), 1), round(float(c[2]), 1), round(float(np.clip(np.hypot(P[q][:, 0] - c[0], P[q][:, 2] - c[2]).max() + 2, 6, 14)), 1), 'vache']); P = P[~q]
    json.dump(L, open(W + 'betes.json', 'w')); print('troupeaux', len(L))
def purger(nom): # ôte les triangles de collision sans surface et les morceaux devenus vides : le moteur physique les refuse
    b = bytearray(open(W + nom + '.vpak', 'rb').read()); G2 = []; tot = 0
    if nom == 'monuments': RV = np.concatenate([np.array([q[:3] for q in r['p']]) for r in json.load(open(O + 'roads.json', encoding='utf8')) if r['id'].startswith('cendre_')]) # les routes nouvelles passent sur les anciennes coulées de lave
    for e, (k, i, cx, cz, nv, ni, off, *_) in enumerate(vpak(b)):
        s = bytearray(b[8 + e * 36:44 + e * 36])
        if nom == 'monuments' and i != 3 and ni:
            mt = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[:, 0]; I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).copy(); lv = np.nonzero(mt[I[:, 0]] == 33)[0]
            if len(lv):
                c = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3)[I[lv]].mean(1); d = np.array([((RV[:, [0, 2]] - q[[0, 2]]) ** 2).sum(1).min() for q in c]) ** .5; ot = lv[d < 12]
                if len(ot): I[ot] = I[ot][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = I.astype('<u4').tobytes(); print('lave ôtée sous la route', len(ot))
        if nom in ('vie', 'vie2', 'monuments'): # deux maisons de la capitale prises dans une tour du rempart, un ancien panneau du pont Royal dont le poteau descendait au milieu du carrefour, et deux cubes de verre au milieu de la place de l'Académie : ôtées en entier, collisions comprises
            c = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); I = np.arange(nv, dtype='<u4').reshape(-1, 3) if i == 3 else np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).copy(); ce = c[I].mean(1)
            if nom == 'vie': ot = (ce[:, 0] > 719.5) & (ce[:, 0] < 748.5) & (ce[:, 2] > -1728.6) & (ce[:, 2] < -1708) & (ce[:, 1] > 455) & (ce[:, 1] < 500) & ~((ce[:, 0] > 743) & (ce[:, 2] < -1724.5))
            elif nom == 'monuments': ot = (np.abs(ce[:, 0] + 187.3) < 1.2) & (np.abs(ce[:, 2] - 2357.8) < 2.4) & (ce[:, 1] > 3) & (ce[:, 1] < 19)
            else: ot = (((ce[:, 0] > -2613.2) & (ce[:, 0] < -2608.4) & (ce[:, 2] > -51.7) & (ce[:, 2] < -47.0)) | ((ce[:, 0] > -2600.4) & (ce[:, 0] < -2595.7) & (ce[:, 2] > -61.3) & (ce[:, 2] < -56.7))) & (ce[:, 1] > 95.9) & (ce[:, 1] < 101)
            if ot.any():
                print('ôté :', nom, i, int(ot.sum()))
                if i == 3: v = c.copy(); v[I[ot].ravel()] = v[I[ot][:, 0]].repeat(3, 0); b[off:off + nv * 12] = v.astype('<f4').tobytes()
                else: I[ot] = I[ot][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = I.astype('<u4').tobytes()
        if nom == 'decors': # grange à moitié coupée par la terre, près du garage : ses toits restaient en l'air
            c = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); I = np.arange(nv, dtype='<u4').reshape(-1, 3) if i == 3 else np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).copy(); ce = c[I].mean(1); ot = (ce[:, 0] > 21) & (ce[:, 0] < 51) & (ce[:, 2] > 466) & (ce[:, 2] < 515) & (ce[:, 1] > 107)
            if ot.any() and i == 3: c = c.copy(); c[I[ot]] = c[I[ot]][:, :1]; b[off:off + nv * 12] = c.astype('<f4').tobytes()
            elif ot.any(): I[ot] = I[ot][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = I.astype('<u4').tobytes()
            if ot.any(): print('grange ôtée', i, int(ot.sum()))
        if i == 3:
            q = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3, 3).copy(); g = np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1) > 2e-3; tot += int((~g).sum())
            if not g.any(): continue
            if not g.all(): v = q[g].tobytes(); b[off:off + len(v)] = v; s[12:16] = struct.pack('<I', int(g.sum()) * 3)
        if nom in ('monuments', 'decors') and i != 3 and ni: # vaches immobiles (graine 210) : ôtées, le jeu met un vrai troupeau à leur place (betes.json, faune.gd)
            c = np.frombuffer(b, '<f4', nv * 3, off).reshape(-1, 3); I = np.frombuffer(b, '<u4', ni, off + nv * 40).reshape(-1, 3).copy(); mt = np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4); ot = (mt[I[:, 0], 0] == 17) & (mt[I[:, 0], 1] == 210)
            if ot.any(): BETES.extend(c[I[ot]].mean(1)[::20].tolist()); I[ot] = I[ot][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = I.astype('<u4').tobytes()
        G2.append(bytes(s))
    b[4:8] = struct.pack('<I', len(G2)); b[8:8 + len(G2) * 36] = b''.join(G2); open(W + nom + '.vpak', 'wb').write(b); print('purge', nom, tot, 'triangles nuls')
def vpak(b): # morceaux d'un paquet
    for k in range(struct.unpack_from('<I', b, 4)[0]): yield (k, *struct.unpack_from('<IiiIIIffI', b, 8 + k * 36))
def hors_zones(K, Z): # plantes semées : aucune dans une zone dégagée (rues, monuments)
    U = np.ascontiguousarray(K).reshape(-1).view(np.uint16).reshape(-1, 6); x = U[:, 0] * .1875 - 6144; z = U[:, 2] * .1875 - 6144; m = np.zeros(len(K), bool)
    for a, b, r in Z: k = np.abs(x - a) < r + 1.5; k[k] = np.hypot(x[k] - a, z[k] - b) < r + 1.5; m |= k
    print('semis ôtés des zones dégagées', int(m.sum())); return K[~m]
if mode == 'sol':
    S = np.fromfile(B + 'height_hi.bin', np.uint16).reshape(M, M) / 65535 * 1600 - 310; a = f32('build/v4/hfinal0_base.f32', M); b = f32(E + 'hfinal0.f32', M); U = np.fromfile('build/v4/neuf.u8', np.uint8).reshape(M, M); x = np.arange(M) * 2. - 6144; X, Z = np.meshgrid(x, x)
    r = np.hypot(X - CHATEAU['c'][0], Z - CHATEAU['c'][1]); r2 = np.hypot(X - CAPITALE['c'][0], Z - CAPITALE['c'][1]); G = np.where((r < 480) | ((r2 > 258) & (r2 < CAPITALE['r'] + 8)), b, S + (b.astype(float) - a)); G.astype(np.float32).tofile(E + 'hfinal.f32')
    print(subprocess.run([sys.executable, '-W', 'ignore', 'tools/world/degager.py', 'ecrire'], env={**os.environ, 'MONDE': E}, capture_output=True, text=True, encoding='utf8').stdout[-300:]); G = f32(E + 'hfinal.f32', M).astype(float); sys.path.insert(0, 'tools/world'); import terre_murs, verif_puits; hh_, na_, ro_ = verif_puits.lire(E); G, np_ = verif_puits.combler(G, na_, ro_, [(*CHATEAU['c'][:2], 480), (*CAPITALE['c'][:2], CAPITALE['r'] + 10)]); G = G.astype(float); print('puits comblés', np_); G0 = G.copy(); PR = [O + n + '.vpak' for n in ('infra', 'voies', 'voies2')]; G = functools.reduce(lambda g, f: terre_murs.tout(g, f, [v for v in PR if v != f]), PR, G); import pistes_sol; RT = json.load(open(O + 'roads.json', encoding='utf8')); G = pistes_sol.poser(G, RT); G.astype(np.float32).tofile(E + 'hfinal.f32'); G = np.where(np.abs(G - S) < .025, S, G); V = np.clip(np.round((G + 310) / 1600 * 65535), 0, 65535).astype(np.uint16); m = np.abs(G - S) > 0; V0 = np.fromfile(B + 'height_hi.bin', np.uint16).reshape(M, M); V[~m] = V0[~m]; V.tofile(W + 'height_hi.bin'); B4 = V[::2, ::2]; b4 = pistes_sol.poser(terre_murs.tout(terre_murs.tout(G0[::2, ::2].copy(), O + 'infra.vpak', [O + 'voies.vpak']), O + 'voies.vpak', [O + 'infra.vpak']), RT); v4 = np.clip(np.round((b4 + 310) / 1600 * 65535), 0, 65535).astype(np.uint16); np.where(np.abs(b4 - (B4 / 65535 * 1600 - 310)) > .02, v4, B4).astype(np.uint16).tofile(W + 'height_lo.bin'); G = V / 65535 * 1600 - 310; G.astype(np.float32).tofile(E + 'hfinal.f32'); shutil.copy(E + 'hfinal.f32', E + 'hfinal1.f32')
    g = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1); dx, dz = np.gradient(G, 2., axis=1), np.gradient(G, 2., axis=0); l = 1 / np.sqrt(dx * dx + dz * dz + 1); n = np.array(Image.open(B + 'normal.png').convert('RGB')); n[g, 0] = np.round(127.5 - 127.5 * (dx * l)[g]); n[g, 1] = np.round(127.5 - 127.5 * (dz * l)[g]); Image.fromarray(n).save(W + 'normal.png')
    P = np.pad(G, ((0, 1), (0, 1)), 'edge'); q = 192; lo = np.full((q, q), 1e9); hi = -lo
    for u in range(33): # tuiles de 32 pas, bords compris
        c = P[np.arange(q) * 32 + u]; c2 = np.stack([c[:, np.arange(q) * 32 + w] for w in range(33)]); lo = np.minimum(lo, c2.min(0)); hi = np.maximum(hi, c2.max(0))
    A = np.stack([lo, hi], -1); L = []
    while True:
        L.append(A.astype(np.float32).ravel()); q //= 2
        if q < 3: break
        Y = A.reshape(q, 2, q, 2, 2); A = np.stack([Y[..., 0].min((1, 3)), Y[..., 1].max((1, 3))], -1)
    np.concatenate(L).tofile(W + 'minmax.bin')
    lac = np.fromfile(B + 'lake.bin', np.uint8).reshape(768, 768); q = G.reshape(768, 8, 768, 8).min((1, 3)); k = (lac > 0) & (q > 26.1) & m.reshape(768, 8, 768, 8).any((1, 3)); lac = lac.copy(); lac[k] = 0; lac = np.maximum(lac, np.fromfile('build/v4/lacs.u8', np.uint8).reshape(768, 768) * (q < 26.05)) if os.path.exists('build/v4/lacs.u8') else lac; lac.tofile(W + 'lake.bin'); print('cases sorties du lac', int(k.sum()))
    h = G[::2, ::2]; terre = h > 0; av = S[::2, ::2] > 0; ch = terre != av; dc = edt(ch); co = f32('build/v4/monde/coast2048.f32', N).copy(); sg = np.where(terre, edt(~terre), -edt(terre)); k = ss(160, 90, dc) * (np.abs(sg) < 900); co = np.where((dc < 160), co * (1 - k) + sg * k, co); (j0, j1, i0, i1), kk = np.load('build/v4/bio.npy', allow_pickle=True).item()['ile']; F = np.zeros((M, M), bool); F[j0:j1, i0:i1] = kk; F = F[::2, ::2]; x4 = np.arange(N) * 4. - 6144; X4, Z4 = np.meshgrid(x4, x4); vert = F * ss(30, 46, sg + 7 * fbm(X4 / 60, Z4 / 60, 3, 77)); co = np.maximum(co, vert * 620.); print('pelouses de l’île : %d %%' % (100 * (vert > .5).sum() / F.sum()))
    for nom, l0, l1 in (('t_rizieres', 14, 34),): # la plaine des rizières est verte jusqu'au bord de l'eau : sable sur quelques mètres seulement
        (j0, j1, i0, i1), kk = np.load('build/v4/bio.npy', allow_pickle=True).item()[nom]; F = np.zeros((M, M), bool); F[j0:j1, i0:i1] = kk; co = np.maximum(co, F[::2, ::2] * ss(l0, l1, sg + 9 * fbm(X4 / 60, Z4 / 60, 3, 78)) * 620.)
    co.astype(np.float32).tofile(E + 'coast2048.f32')
    BW = np.fromfile('build/v4/monde/bw2048.u8', np.uint8).reshape(N, N, 9).astype(np.float32); D = np.load('build/v4/bio.npy', allow_pickle=True).item(); gros = np.zeros((N, N), bool)
    for nom, bi in (('ile', 6), ('desert', 2), ('ski', 3)):
        (j0, j1, i0, i1), k = D[nom]; F = np.zeros((M, M), bool); F[j0:j1, i0:i1] = k; F = F[::2, ::2]; w = ss({'ski': 60, 'desert': 45}[nom], 0, edt(F)) if nom != 'ile' else F.astype(np.float32); t = np.zeros(9); t[bi] = 255; BW = BW * (1 - w[..., None]) + t * w[..., None]; gros |= w > .02
    TE = json.load(open('tools/world/v3/terres.json', encoding='utf8'))
    for nom in [n for n in D if n.startswith('t_')]: # terres nouvelles (terres.py) : leur sol, fondu dans l'ancien sur une centaine de mètres
        (j0, j1, i0, i1), k = D[nom]; k = k[::2, ::2]; s_ = np.s_[j0 // 2:j0 // 2 + k.shape[0], i0 // 2:i0 // 2 + k.shape[1]]; w = ss(110, 0, edt(k) + 60 * np.abs(fbm(X4[s_] / 90, Z4[s_] / 90, 3, 88)) * (edt(k) > 0))[..., None]; t = np.zeros(k.shape + (9,), np.float32); hh = h[s_] + 90 * fbm(X4[s_] / 240, Z4[s_] / 240, 3, 89); bi = TE[nom[2:]]['bio']; q = ss(150, 230, hh) if nom == 't_petales' else np.zeros(k.shape); t[..., bi] = 255 * (1 - q); t[..., 3] += 255 * q; BW[s_] = BW[s_] * (1 - w) + t * w; gros[s_] |= w[..., 0] > .02
    BW.round().astype(np.uint8).tofile(E + 'bw2048.u8'); gros.tofile('build/v4/gros.u8')
    for f in ('vdist2048.f32', 'citymask2048.u8', 'canopy2048.u8', 'signs.json'): shutil.copy('build/v4/monde/' + f, E + f)
    vd = f32(E + 'vdist2048.f32', N).copy(); (j0, j1, i0, i1), kk = D['ile']; F = np.zeros((M, M), bool); F[j0:j1, i0:i1] = kk; vd[F[::2, ::2]] = 90; vd.astype(np.float32).tofile(E + 'vdist2048.f32') # l'ancienne embouchure de la rivière laissait un disque de gravier brun sous l'île
    # paquets : ancien château ôté, décors dont le sol a changé ôtés
    DH = np.abs(G - S)[::2, ::2]; ot = []; oc = np.zeros((1536, 1536), bool); b = open(B + 'decors.vpak', 'rb').read()
    for k, i, cx, cz, nv, ni, off, *_ in vpak(b): p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3); oc[((p[:, 2] + 6144) / 8).astype(int), ((p[:, 0] + 6144) / 8).astype(int)] = True
    vu = np.zeros_like(oc); j, i = np.nonzero(oc); Q = set(zip(j.tolist(), i.tolist())); supp = np.zeros_like(oc)
    while Q: # amas de cases voisines = un décor
        g = [Q.pop()]; 
        for c in g:
            for u in (-1, 0, 1):
                for w in (-1, 0, 1):
                    e = (c[0] + u, c[1] + w)
                    if e in Q: Q.discard(e); g.append(e)
        if max(DH[c[0] * 2:c[0] * 2 + 3, c[1] * 2:c[1] * 2 + 3].max() for c in g) > .25:
            for c in g: supp[c] = True
            ot.append([round(float(np.mean([c[1] for c in g])) * 8 - 6140), round(float(np.mean([c[0] for c in g])) * 8 - 6140), len(g)])
    print('décors ôtés', len(ot), ot[:40]); supp.tofile('build/v4/supp.u8'); json.dump(ot, open('build/v4/otes.json', 'w')); cx0, cz0 = CHATEAU['c']; res = {}; px0, px1, pz0, pz1 = TERRASSES['pyramides']; eol = [q for q in json.load(open(B + 'monuments.json', encoding='utf8'))['turbines'] if px0 - 20 < q[0] < px1 + 90 and pz0 - 20 < q[2] < pz1 + 40]; print('éoliennes ôtées', len(eol))
    BO = bourgs(); BO.tofile('build/v4/bourgs.u8'); NOYES = [(-559, 292.5, 12), (-523, 373.5, 12.5), (-504.5, 854, 3), (-507.5, 657, 3)] # deux maisons et deux vaches du village posées dans la rivière
    for nom in ('monuments', 'decors'):
        b = bytearray(open(B + nom + '.vpak', 'rb').read()); tot = 0; reste = {}; EN = debris.entieres(bytes(b), BO, GARDES, G) if nom == 'monuments' else ({}, {})
        for k, i, cx, cz, nv, ni, off, lo, hi, sz in vpak(b):
            p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).copy(); T = np.arange(nv).reshape(-1, 3) if i == 3 else np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3).copy(); c = p[T].mean(1)
            if nom == 'decors': g = supp[((c[:, 2] + 6144) / 8).astype(int), ((c[:, 0] + 6144) / 8).astype(int)]
            else:
                g = (np.hypot(c[:, 0] - cx0, c[:, 2] - cz0) < 330)
                for q in eol: g |= np.hypot(c[:, 0] - q[0], c[:, 2] - q[2]) < 14
                g |= BO[((c[:, 2] + 6144) / 2).astype(int).clip(0, M - 1), ((c[:, 0] + 6144) / 2).astype(int).clip(0, M - 1)]
                for x_, z_, r_ in NOYES: g |= np.hypot(c[:, 0] - x_, c[:, 2] - z_) < r_
                rc = np.hypot(c[:, 0] - CAPITALE['c'][0], c[:, 2] - CAPITALE['c'][1]); ac = np.degrees(np.arctan2(c[:, 2] - CAPITALE['c'][1], c[:, 0] - CAPITALE['c'][0])) % 90; g |= (np.abs(rc - 115) < 1.6) & (np.abs(ac - 45) < 3.76) & (c[:, 1] > 470) & (c[:, 1] < 485.98) & (p[T][:, :, 1].max(1) < 486.1) # quatre portails de la crypte dans le mur de la terrasse (vie.mjs)
                d = DH[((c[:, 2] + 6144) / 4).astype(int), ((c[:, 0] + 6144) / 4).astype(int)] > .3; r2 = np.hypot(c[:, 0] - CAPITALE['c'][0], c[:, 2] - CAPITALE['c'][1]); d &= ~g & (r2 > 262)
                for u, v in zip((c[d, 0] // 40).astype(int), (c[d, 2] // 40).astype(int)): reste[(u * 40, v * 40)] = reste.get((u * 40, v * 40), 0) + 1
            if k in EN[0]: g[EN[0][k]] = True
            if k in EN[1]: g[EN[1][k]] = False
            if not g.any(): continue
            tot += int(g.sum())
            if i == 3: p[T[g, 1]] = p[T[g, 0]]; p[T[g, 2]] = p[T[g, 0]]; b[off:off + nv * 12] = p.tobytes()
            else: T[g] = T[g][:, :1]; b[off + nv * 40:off + nv * 40 + ni * 4] = T.astype(np.uint32).tobytes()
        open(W + nom + '.vpak', 'wb').write(b); print(nom, 'triangles ôtés', tot, '; monuments dont le sol change :', sorted(reste.items(), key=lambda q: -q[1])[:24])
    for f in ('infra.vpak', 'voies.vpak', 'voies2.vpak', 'roads.json', 'holes.json', 'tunnels.json'): shutil.copy(O + f, W + f)
    oc = np.zeros((1536, 1536), np.uint8) # ce qui est déjà bâti, par cases de 8 m (batir.mjs y cherche des places libres)
    for nom in ('ville', 'monuments', 'decors'):
        b = open(W + nom + '.vpak', 'rb').read()
        for k, i, cx, cz, nv, ni, off, *_ in vpak(b):
            if i == 3: continue
            p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3)[np.unique(np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3)[:, 0] if nom != 'ville' else np.arange(nv))]; oc[np.clip((p[:, 2] + 6144) / 8, 0, 1535).astype(int), np.clip((p[:, 0] + 6144) / 8, 0, 1535).astype(int)] = 1
    oc[BO.reshape(1536, 4, 1536, 4).any((1, 3))] = 1; oc.tofile(E + 'occ1024.u8') # place gardée aux villages de bourgs.mjs
if mode == 'fin':
    from aplomb import aplomb
    aplomb(f32(E + 'hfinal.f32', M)); from aplomb import vignes; vignes(json.load(open(O + 'roads.json', encoding='utf8')))
    for nom in ('infra', 'voies', 'monuments', 'decors', 'v3', 'v3o', 'v3n', 'vie', 'vie2', 'vie3', 'vie4', *NEUFS): purger(nom)
    if BETES: troupeaux() # rien à refaire si les paquets sont déjà nettoyés
    from concurrent.futures import ThreadPoolExecutor
    import poser_ville as pv
    J = json.load(open('build/v4/v3.json', encoding='utf8'))
    for n in TERRES: # terres nouvelles, construites à part par terres_bat.mjs
        q = json.load(open('build/v4/t_%s.json' % n, encoding='utf8'))
        for k in ('arbres', 'lampes', 'lueurs', 'zones', 'sols', 'gens'): J[k] += q[k]
        for k, v in q['J'].items(): J['J'][k] = J['J'][k] + v if isinstance(v, list) and isinstance(J['J'].get(k), list) else v
    G = f32(E + 'hfinal.f32', M); S = np.fromfile(B + 'height_hi.bin', np.uint16).reshape(M, M) / 65535 * 1600 - 310; D = G - S; g2 = np.arange(N) * 4. - 6144; X2, Z2 = np.meshgrid(g2, g2)
    # sols construits : ni herbe ni buissons
    ba = np.fromfile('build/v4/monde/bare2048.u8', np.uint8).reshape(N, N).copy(); r = np.hypot(X2 - CHATEAU['c'][0], Z2 - CHATEAU['c'][1]); ba[r < 330] = 0; neuf = np.zeros((N, N), bool); PQ = [open(W + f, 'rb').read() for f in ('v3.vpak', 'v3n.vpak', 'vie.vpak', 'vie2.vpak', 'vie3.vpak', 'vie4.vpak', *(n + '.vpak' for n in TERRES))]
    for b, (k, i, cx, cz, nv, ni, off, *_) in ((b, e) for b in PQ for e in vpak(b)):
        if i != 3: continue
        T = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3, 3).astype(float); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); l = np.linalg.norm(n, axis=1) + 1e-9; T = T[(np.abs(n[:, 1]) / l > .9) & (l > .5)]
        if not len(T): continue
        x0, x1, z0, z1 = T[..., 0].min(1), T[..., 0].max(1), T[..., 2].min(1), T[..., 2].max(1)
        for t, a0, a1, c0, c1 in zip(T, x0, x1, z0, z1):
            i0, i1, j0, j1 = int((a0 + 6144) // 4), int((a1 + 6144) // 4) + 1, int((c0 + 6144) // 4), int((c1 + 6144) // 4) + 1; X, Z = np.meshgrid(np.arange(i0, i1 + 1) * 4. - 6144, np.arange(j0, j1 + 1) * 4. - 6144); s = [(t[(q + 1) % 3, 0] - t[q, 0]) * (Z - t[q, 2]) - (t[(q + 1) % 3, 2] - t[q, 2]) * (X - t[q, 0]) for q in range(3)]; m = (np.minimum.reduce(s) >= -6) | (np.maximum.reduce(s) <= 6)
            if not m.any(): continue
            h = G[np.clip(np.arange(j0, j1 + 1) * 2, 0, M - 1)][:, np.clip(np.arange(i0, i1 + 1) * 2, 0, M - 1)]; m &= np.abs(t[:, 1].mean() - h) < 1.4; neuf[j0:j1 + 1, i0:i1 + 1] |= m
    for x, z, q in J['sols']: neuf |= np.hypot(X2 - x, Z2 - z) < q
    ba[neuf] = 255; ba.tofile(E + 'bare2048.u8')
    # matières : recalcul complet, gardé seulement là où quelque chose a changé
    cp = f32('build/v4/rdistf_base.f32', N); rd = f32(E + 'rdistf.f32', N); gros = np.fromfile('build/v4/gros.u8', np.uint8).reshape(N, N) > 0; m = (np.abs(D[::2, ::2]) > .04) | gros | (np.abs(cp - rd) > .05) | neuf | (r < 340); dm = edt(m); m = dm < 26; fondu = np.clip((110 - dm) / 84, 0, 1)[..., None] # nouvelles matières fondues dans les anciennes sur 80 m : sinon une couture droite se voit dans le sable
    os.makedirs('build/v4/o2', exist_ok=True); print(subprocess.run(['node', 'tools/world/export.mjs'], env={**os.environ, 'MONDE': E.rstrip('/'), 'SORTIE': 'build/v4/o2'}, capture_output=True, text=True, encoding='utf8').stderr[-400:])
    def png(f): a = np.array(Image.open(B + f)); n = np.array(Image.open('build/v4/o2/' + f)); a[m] = n[m]; a = a if f == 'road.png' else np.round(a * (1 - fondu) + n * fondu).astype(np.uint8); Image.fromarray(a).save(W + f)
    with ThreadPoolExecutor(4) as ex: list(ex.map(png, ['splat0.png', 'splat1.png', 'soil.png', 'road.png']))
    sys.path.insert(0, 'tools/world'); import masque_pistes; masque_pistes.corriger()
    a = np.array(Image.open(W + 'soil.png')); dur = np.zeros((N, N), bool) # rues, places, dégagements du circuit, cours pavées : aucune touffe d'herbe ne perce le sol
    for nom, b, (k, i, cx, cz, nv, ni, off, *_) in ((f_, b_, e) for f_ in ('ville', 'v3', 'v3n', 'vie', 'vie2', 'vie3', 'vie4', *TERRES) for b_ in [open(W + f_ + '.vpak', 'rb').read()] for e in vpak(b_)):
        if i == 3 or not nv: continue
        p = np.frombuffer(b, np.float32, nv * 3, off).reshape(-1, 3).astype(float); T = np.frombuffer(b, np.uint32, ni, off + nv * 40).reshape(-1, 3); T = T[np.isin(np.frombuffer(b, np.uint8, nv * 4, off + nv * 36).reshape(-1, 4)[T[:, 0], 0], (0, 1, 2, 4, 13))]; t = p[T]
        if nom == 'ville': t = t[(np.ptp(t[..., 1], axis=1) < .3) & (t[..., 1].mean(1) > 5.5) & (t[..., 1].mean(1) < 7.2)]
        else: g = t.mean(1); nn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); ln = np.linalg.norm(nn, axis=1) + 1e-9; t = t[(np.abs(nn[:, 1]) / ln > .94) & (ln > 1.5) & (np.abs(g[:, 1] - G[np.clip(((g[:, 2] + 6144) / 2).astype(int), 0, M - 1), np.clip(((g[:, 0] + 6144) / 2).astype(int), 0, M - 1)]) < .45)]
        if not len(t): continue
        l = np.linalg.norm(t - t[:, [1, 2, 0]], axis=2).max(1); n = np.clip(np.ceil(l / 2.5).astype(int), 1, 60)
        for q in np.unique(n): u = np.array([(x, y) for x in range(q + 1) for y in range(q + 1 - x)]) / q; g = t[n == q]; c = g[:, :1] + (g[:, 1:2] - g[:, :1]) * u[None, :, :1] + (g[:, 2:] - g[:, :1]) * u[None, :, 1:]; dur[np.clip(((c[..., 2] + 6144) / 4).astype(int), 0, N - 1), np.clip(((c[..., 0] + 6144) / 4).astype(int), 0, N - 1)] = True
    for ax in (0, 1): dur = dur | np.roll(dur, 1, ax) | np.roll(dur, -1, ax)
    a[dur, 2] = 0; Image.fromarray(a).save(W + 'soil.png'); print('sols durs', int(dur.sum()), 'cases')
    a = np.array(Image.open(B + 'macro.png')); (j0, j1, i0, i1), kk = np.load('build/v4/bio.npy', allow_pickle=True).item()['ile']; F = np.zeros((M, M), bool); F[j0:j1, i0:i1] = kk; k = ss(60, 0, edt(F[::2, ::2])); a[..., 1] = np.round(a[..., 1] * (1 - k) + 26 * k); Image.fromarray(a).save(W + 'macro.png')
    g = np.load('build/v4/glacier.npy', allow_pickle=True).item(); a = np.array(Image.open(W + 'splat1.png')); F = np.zeros((N, N), bool); q = g['ou'] + np.array(g['o']) // 2; F[q[:, 0], q[:, 1]] = True; k = ss(3, 0, edt(F)); a[..., 1] = np.maximum(a[..., 1], np.round(255 * k)); a[..., 2] = np.maximum(a[..., 2], np.round(255 * k)); a[..., 0] = np.round(a[..., 0] * (1 - k)); a[..., 3] = np.round(a[..., 3] * (1 - k)); Image.fromarray(a).save(W + 'splat1.png'); print('glacier', int(F.sum()), 'cases') # neige + cendre = glace (terrain.gdshader)
    # île du grand prix : gazon frais partout, sans plaques d'herbe sèche
    m16 = m.reshape(768, 4, 768, 4).any((1, 3)); c = np.fromfile(B + 'cover.bin', np.uint16).reshape(768, 768).copy(); c[m16] = np.fromfile('build/v4/o2/cover.bin', np.uint16).reshape(768, 768)[m16]; c.tofile(W + 'cover.bin')
    b = bytearray(open(B + 'surf.bin', 'rb').read()); bio = np.frombuffer(b, np.uint8, 589824).reshape(768, 768).copy(); bw = np.fromfile(E + 'bw2048.u8', np.uint8).reshape(N, N, 9)[::4, ::4].argmax(-1).astype(np.uint8); k = gros.reshape(768, 4, 768, 4).any((1, 3)); bio[k] = bw[k]; q = np.frombuffer(b, np.uint8, N * N, 589824).reshape(N, N).copy(); q[m] = np.clip((rd[m] + 8) * 8, 0, 255).astype(np.uint8); open(W + 'surf.bin', 'wb').write(bio.tobytes() + q.tobytes())
    # repères, passants
    M3 = json.load(open(B + 'monuments.json', encoding='utf8')); mo = J['J'].pop('moulins3', []); M3.update(J['J']); M3['moulins'] = M3['moulins'] + mo; px0, px1, pz0, pz1 = TERRASSES['pyramides']; M3['turbines'] = [q for q in M3['turbines'] if not (px0 - 20 < q[0] < px1 + 90 and pz0 - 20 < q[2] < pz1 + 40)]; json.dump(M3, open(W + 'monuments.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':')); ot = json.load(open('build/v4/otes.json')); ge = [g for g in json.load(open(B + 'gens.json')) if not any(math.hypot(g[0] - o[0], g[2] - o[1]) < 26 for o in ot)]; print('passants', len(ge), '+', len(J['gens'])); json.dump(ge + J['gens'], open(W + 'gens.json', 'w', newline='\n'))
    def ages(K): # une forêt n'est pas une plantation : jeunes et vieux arbres, bosquets d'une autre espèce, arbres morts, lisières plus basses
        x, y, z = pv.pos(K); r = np.random.default_rng(1111); n = len(K); f = K[:, 6] < 16; o = lambda Q: Q[np.clip(((z + 6144) / 4).astype(int), 0, N - 1), np.clip(((x + 6144) / 4).astype(int), 0, N - 1)]; bi = o(np.fromfile(E + 'bw2048.u8', np.uint8).reshape(N, N, 9).argmax(-1)); s = K[:, 7] / 50.; a, b, c = r.random((3, n)); id = pv.SP.index
        g = np.zeros((512, 512)); q = (np.clip((z + 6144) / 24, 0, 511).astype(int), np.clip((x + 6144) / 24, 0, 511).astype(int)); np.add.at(g, q, f * 1.); v = (g + sum(np.roll(g, d, e) for d in (1, -1) for e in (0, 1)))[q]; lis = np.clip((v - 3) / 14, 0, 1) # voisins à moins de 40 m
        k = np.where(a < .17, .40 + .24 * b, np.where(a > .94, 1.24 + .22 * b, .84 + .32 * b)) * (.80 + .20 * lis); s = np.where(f & (bi > -1), s * k, s)
        AUT = {0: ['pin', 'birch', 'oakb'], 2: ['acacia'], 3: ['pin', 'spruceb'], 4: ['spruce', 'pin', 'birch'], 5: ['oakb', 'birch', 'maple'], 6: ['acacia', 'oakb', 'pin'], 7: ['palmb', 'kapok', 'palm']}
        w = fbm(x / 150, z / 150, 3, 501) > .16; ch = f & (c < np.where(w, .5, .05)); j = (np.abs(fbm(x / 260, z / 260, 2, 502)) * 40).astype(int)
        for u, L in AUT.items(): m = ch & (bi == u); K[m, 6] = np.array([id(e) for e in L], np.uint8)[j[m] % len(L)]
        kap = ch & (K[:, 6] == id('kapok')); s[kap] = np.minimum(s[kap], .8); mo = f & (r.random(n) < np.select([bi == 7, bi == 3, bi == 2], [.006, .045, .10], .02)); K[mo, 6] = id('dead'); K[:, 7] = np.where(f, np.clip(np.round(s * 50), 12, 92), K[:, 7]); print('arbres : %d jeunes, %d vieux, %d changés d\'espèce, %d morts' % ((f & (a < .17)).sum(), (f & (a > .94)).sum(), ch.sum(), mo.sum())); return K
    # plantes : suivent le sol ; ôtées sur les zones construites, les pistes de ski, dans l'eau et sur les parois
    b = open(B + 'trees.bin', 'rb').read(); A = np.frombuffer(b, np.uint8, len(b) - 9217 * 4, 9217 * 4).reshape(-1, 12).copy(); x, y, z = pv.pos(A); ii, jj = np.clip((x + 6144) / 2, 0, M - 2), np.clip((z + 6144) / 2, 0, M - 2); a, c = ii.astype(int), jj.astype(int); u, v = ii - a, jj - c; lit = lambda Q: (Q[c, a] * (1 - u) + Q[c, a + 1] * u) * (1 - v) + (Q[c + 1, a] * (1 - u) + Q[c + 1, a + 1] * u) * v; dy = lit(D); h = lit(G); px, pz = np.gradient(G, 2., axis=1), np.gradient(G, 2., axis=0); sl = np.hypot(px[c, a], pz[c, a]); ch = np.abs(dy) > .04; inter = np.zeros((N, N), bool); inter |= edt(neuf) < 5
    ski = np.zeros((N, N), bool)
    for p in json.load(open('build/v4/pistes.json')).values():
        P = np.array(p['p'])
        for q in P[::1]: k = np.s_[int((q[2] - 40 + 6144) / 4):int((q[2] + 40 + 6144) / 4), int((q[0] - 40 + 6144) / 4):int((q[0] + 40 + 6144) / 4)]; ski[k] |= np.hypot(X2[k] - q[0], Z2[k] - q[2]) < p['l'] / 2 + 5
    o = lambda Q: Q[np.clip(((z + 6144) / 4 + .5).astype(int), 0, N - 1), np.clip(((x + 6144) / 4 + .5).astype(int), 0, N - 1)]; feuil = A[:, 6] < 16; ote = o(inter) | o(ski) & (h > 300) | ch & ((h < 1.5) | (sl > np.where(feuil, .95, 1.6))) | ch & (o(rd) < 3.5) | ch & (np.abs(dy) > 25) & feuil & (x > 1400)
    q = np.load('build/v4/glacier.npy', allow_pickle=True).item(); gl = np.zeros((N, N), bool); q = q['ou'] + np.array(q['o']) // 2; gl[q[:, 0], q[:, 1]] = True; ote |= o(gl) & feuil # aucun arbre sur la glace
    for x0, z0, r0 in J['zones']: ote |= np.hypot(x - x0, z - z0) < r0 + 1.5
    for o0 in ot: ote |= (np.hypot(x - o0[0], z - o0[1]) < 9)
    bn = np.fromfile(E + 'bw2048.u8', np.uint8).reshape(N, N, 9).argmax(-1); neige = o((bn == 3) & gros) & (A[:, 6] < 9) & (h > 380); A[neige, 6] = np.where(np.arange(neige.sum()) % 3, 9, 10); A[neige, 7] = np.clip(A[neige, 7] * .9, 20, 70) # feuillus des anciennes collines devenues domaine skiable : des sapins
    K = A[~ote]; U = K.reshape(-1).view(np.uint16).reshape(-1, 6); yy = y + dy; U[:, 1] = np.where(ch[~ote], np.round((yy[~ote] + 310) / 1600 * 65535), U[:, 1]); import semis; K = U.view(np.uint8).reshape(-1, 12); K = np.concatenate([K, hors_zones(semis.semer(G, rd, edt(neuf) < 5, np.fromfile(W + 'lake.bin', np.uint8).reshape(768, 768)), J['zones'])]) if semis.C else K; K = ages(K); T = J['arbres']; F = np.zeros((len(T), 12), np.uint8); U = F.view(np.uint16)
    for i, t in enumerate(T): U[i, 0] = int((t[0] + 6144) / .1875 + .5); U[i, 1] = int((t[2] - .1 + 310) / 1600 * 65535 + .5); U[i, 2] = int((t[1] + 6144) / .1875 + .5); F[i, 6] = pv.SP.index(t[3]); F[i, 7] = max(1, min(255, int(t[4] * 50 + .5))); F[i, 8] = i * 97 % 256
    print('plantes ôtées %d, plantées %d, relevées %d' % (ote.sum(), len(F), ch.sum())); Q = np.concatenate([K, F]); g = verif_arbres.gene(Q, .5); print('plantes retirées des routes', g.sum()); K = pv.ecrire_arbres(Q[~g]); shutil.copy(B + 'canopee.bin', W + 'canopee.bin'); pv.canopee(K, (-6050, 6050, -6050, 6050))
    # lampes et lueurs
    L = np.fromfile(B + 'lamps.bin', np.float32).reshape(-1, 4); a = np.fromfile('build/v4/lampes_routes_base.bin', np.float32).reshape(-1, 4); n = np.fromfile(O + 'lamps.bin', np.float32).reshape(-1, 4); k = np.ones(len(L), bool); garde = []
    for q in json.load(open('tools/world/v3/aplomb.json', encoding='utf8')): # la lumière d'un objet ôté s'en va avec lui
        if q['f'] == 'oter': k &= ~((np.abs(L[:, :3] - np.array(q['en'])) < np.array(q['t']) / 2 + .6).all(1))
    BO = np.fromfile('build/v4/bourgs.u8', bool).reshape(M, M); k &= ~BO[((L[:, 2] + 6144) / 2).astype(int).clip(0, M - 1), ((L[:, 0] + 6144) / 2).astype(int).clip(0, M - 1)] # lampes des anciennes maisons de village
    for s in a: k[np.hypot(L[:, 0] - s[0], L[:, 2] - s[2]).argmin()] = False
    k &= ~(np.hypot(L[:, 0] - CHATEAU['c'][0], L[:, 2] - CHATEAU['c'][1]) < 330)
    for o0 in ot: k &= ~(np.hypot(L[:, 0] - o0[0], L[:, 2] - o0[1]) < 22)
    av = np.array(json.load(open('build/v4/monde/glow2.json')) or [], object); R = np.concatenate([n, L[k], np.array(J['lampes'], np.float32).reshape(-1, 4)]).astype(np.float32); R.tofile(W + 'lamps.bin'); print('lampes', len(L), '→', len(R))
    z0 = (0, N, 0, N); ch2 = [np.concatenate([L[~k], np.zeros((0, 4))]), np.concatenate([n, np.array(J['lampes'], np.float32).reshape(-1, 4)])]; vieux = [q for q in json.load(open('build/v4/monde/glow2.json')) if math.hypot(q[0] - CHATEAU['c'][0], q[2] - CHATEAU['c'][1]) < 330]; I = np.array(Image.open(B + 'lampmap.png'))
    with ThreadPoolExecutor(2) as ex: (C0, _, _), (C1, H1, P1) = ex.map(lambda q: pv.lumiere(q[0], q[1], z0), [(ch2[0], vieux), (ch2[1], J['lueurs'])])
    m = (C0.max(-1) > 0) | (C1.max(-1) > 0); C = np.maximum((I[..., :3] / 255.) ** 2 * 2 - C0, 0) + C1; I[..., :3][m] = np.clip(np.sqrt(C[m] / 2) * 255, 0, 255).astype(np.uint8); h = m & (P1 > 0); I[..., 3][h] = np.clip((H1[h] / P1[h] + 310) / 1600 * 255 + .5, 0, 255).astype(np.uint8); Image.fromarray(I).save(W + 'lampmap.png')
    for s in ('regions.py', 'brume.py'): q = subprocess.run([sys.executable, '-W', 'ignore', 'tools/world/' + s], env={**os.environ, 'MONDE': E.rstrip('/')}, capture_output=True, text=True, encoding='utf8'); print(s, (q.stdout + q.stderr)[-200:].strip()); q.check_returncode()
    sys.path.insert(0, 'tools/world'); import lampes_douces; lampes_douces.adoucir(); import ombres_monts; ombres_monts.faire() # ombres des montagnes pour le téléphone
