# Pièces de l'atelier, ajustées à chaque carrosserie : a_<véhicule>.vmsh (une surface par pièce) et atelier.json (contours du capot et des pare-chocs).
# Les modèles des voitures ne sont pas modifiés : tout est mesuré sur v_<véhicule>.vmsh. Lancer : python atelier.py [voitures...]
# Repère de travail : x avant, y haut, z droite.
import json, struct, sys, os, time
from vlib import *
import vlib
ICI = os.path.dirname(os.path.abspath(__file__)); MOD = os.path.join(ICI, '..', '..', 'game', 'assets', 'models'); JS = os.path.join(MOD, 'atelier.json')
# capot : contour du joint de capot (x, demi-largeur), de l'avant vers le pare-brise ; m : moteur ; ar : moteur sous le capot arrière ; aile : coffre ou toit ; tt : tout-terrain
F = {
    'mistral': dict(c=[(1.90, .26), (1.76, .46), (1.45, .600), (1.06, .665)], m='l4', t=1, aile='toit', prise=1),
    'vesta': dict(c=[(2.02, .28), (1.86, .48), (1.45, .600), (.98, .655)], m='l4', aile='coffre', prise=1),
    'kairos': dict(c=[(1.90, .30), (1.76, .56), (1.40, .660), (1.02, .675)], m='l4', t=1),
    'solane': dict(c=[(2.24, .30), (2.10, .50), (1.70, .620), (1.10, .680)], m='v6', aile='coffre', prise=1),
    'brutus': dict(c=[(2.33, .55), (2.24, .70), (1.5, .725), (.74, .725)], m='v8', aile='coffre'),
    'celeste': dict(c=[(2.30, .28), (2.14, .50), (1.5, .635), (.92, .685)], m='v8', aile='coffre', prise=1),
    'ambre61': dict(c=[(1.90, .20), (1.76, .38), (1.30, .505), (.72, .560)], m='v12', aile='coffre'),
    'atlas': dict(c=[(2.20, .40), (2.06, .60), (1.60, .690), (1.06, .715)], m='v6', aile='toit', prise=1, tt=1),
    'nomade': dict(c=[(2.00, .455), (.78, .475)], m='l4', tt=1),
    'titan': dict(c=[(2.00, .66), (.80, .70)], m='v8', tt=1),
    'bucheron': dict(c=[(2.52, .58), (2.36, .70), (1.40, .730), (1.05, .730)], m='v8', tt=1),
    'livreur': dict(c=[(2.42, .40), (2.30, .58), (1.96, .700)], m='l4', t=1, aile='toit'),
    'kryos': dict(c=[(2.02, .24), (1.86, .43), (1.66, .54), (1.48, .58)], m='elec', aile='coffre'),
    'chronos': dict(c=[(1.98, .56), (1.40, .650), (.98, .650)], m='v6'),
    'comete': dict(c=[(2.00, .28), (1.80, .47), (1.40, .600), (.98, .650)], m='v8', prise=1),
    'neon86': dict(c=[(1.98, .60), (1.40, .655), (.98, .665)], m='v8'),
    'aurion': dict(c=[(-1.88, .50), (-1.30, .50), (-.80, .46)], m='v12', ar=1),
    'selene': dict(c=[(-1.90, .30), (-1.40, .40), (-.84, .42)], m='v8', ar=1),
    'vulcan': dict(c=[(-1.88, .42), (-1.30, .42), (-.84, .40)], m='v12', ar=1),
    'tempest': dict(c=[(-1.90, .34), (-1.40, .36), (-.84, .34)], m='v6', ar=1),
}
# ---------- 1. lecture et mesures
def lire(n):
    b = open(os.path.join(MOD, n + '.vmsh'), 'rb').read(); ns = struct.unpack_from('<I', b, 4)[0]; o = 8; S = {}
    for _ in range(ns):
        nm = b[o:o + 32].split(b'\0')[0].decode(); nv, ni, fl = struct.unpack_from('<III', b, o + 32); o += 44; f = lambda k: np.frombuffer(b, np.float32, nv * k, o).reshape(-1, k).astype(float)
        v = f(3); o += nv * 12; n_ = f(3); o += nv * 20 + (nv * 8 if fl & 1 else 0); c = np.frombuffer(b, np.uint8, nv * 4, o).reshape(-1, 4) / 255.; o += nv * 4; t = np.frombuffer(b, np.uint32, ni, o).reshape(-1, 3).astype(int); o += ni * 4; w = lambda a: np.stack([-a[:, 2], a[:, 1], a[:, 0]], 1); S[nm] = (w(v), w(n_), None, c, t[:, ::-1])
    return S
matd = lambda C: np.floor(C[:, 3] * 255 / 8 + .01).astype(int)
class Voiture:
    def __init__(s, id):
        s.id, s.o = id, F[id]; S = lire('v_' + id); s.V, s.N, _, s.C, s.F = S['car']; s.m = matd(s.C)[s.F[:, 0]]; s.g = S.get('verre'); s.j = json.load(open(os.path.join(MOD, 'vehicules.json'), encoding='utf8'))[id]; M = (s.V, s.N, None, s.C, s.F)
        s.peau = [PAINT, PAINT2, GLOSS, PLASTIC, CARBON, WHITE]; s.tp = Proj(M, 1, 1, .008); s.sd = Proj((s.V, s.N, None, s.C, s.F[s.V[s.F].mean(1)[:, 2] > 0]), 2, 1, .008, only=s.peau); s.dess = Proj(M, 1, -1, .010)
        s.R = [(-w['p'][2], w['p'][1], abs(w['p'][0]), w['r'], w['w']) for w in s.j['roues'] if w['p'][0] > 0]; s.R.sort(key=lambda q: -q[0]); s.la = s.j['la'] / 2; s.ra = [s.arche(w) for w in s.R]
        fv = s.V[s.F[np.isin(s.m, s.peau)]].reshape(-1, 3); s.fp = fv; q = fv[fv[:, 1] < .55 * s.j['h']]; s.xf, s.xr = q[:, 0].max(), q[:, 0].min()
    def y(s, x, z): return s.tp.at(np.stack(np.broadcast_arrays(A(x), A(z)), -1).astype(float))[0][..., 1]
    def arche(s, w): # rayon réel du passage de roue, vu de côté
        T = s.V[s.F[np.isin(s.m, s.peau)]]; c = T.mean(1); n = unit(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])); k = (n[:, 2] > .55) & (c[:, 2] > w[2] - .02) & (np.abs(c[:, 0] - w[0]) < .7); q = T[k].reshape(-1, 3); d = np.hypot(q[:, 0] - w[0], q[:, 1] - w[1]); a = np.degrees(np.arctan2(q[:, 1] - w[1], q[:, 0] - w[0]))
        r = [d[(a > t) & (a < t + 8)].min() for t in range(40, 136, 8) if ((a > t) & (a < t + 8)).any()]; return float(np.median(r)) if r else w[3] + .06
    def tranche(s, y, x0=-9, x1=9, tout=False): # points de la peau à la hauteur y
        T = s.V[s.F if tout else s.F[np.isin(s.m, s.peau)]]; T = T[(T[..., 0].max(1) > x0) & (T[..., 0].min(1) < x1)]; P = []
        for i, k in ((0, 1), (1, 2), (2, 0)): a, b = T[:, i], T[:, k]; m = (a[:, 1] - y) * (b[:, 1] - y) < 0; t = ((y - a[m, 1]) / (b[m, 1] - a[m, 1]))[:, None]; P.append(a[m] + (b[m] - a[m]) * t)
        P = np.concatenate(P); return P[(P[:, 0] > x0) & (P[:, 0] < x1)]
    def tour(s, y, xc, sens, amax, n=61, ys=(0., .012, -.012), tout=False): # contour extérieur du pare-chocs vu de dessus : de -amax à amax autour de (xc, 0)
        a = np.linspace(-amax, amax, n); R = np.zeros(n); ys = (*ys, .04, .07) if not sum(len(s.tranche(y + d, *((xc - .02, 9) if sens > 0 else (-9, xc + .02)))) for d in ys) else ys # rien à cette hauteur : un peu plus haut
        for dy in ys:
            P = s.tranche(y + dy, *((xc - .02, 9) if sens > 0 else (-9, xc + .02)), tout)
            if not len(P): continue
            t = np.arctan2(P[:, 2], (P[:, 0] - xc) * sens); r = np.hypot(P[:, 0] - xc, P[:, 2]);
            for i in range(n): m = np.abs(t - a[i]) < 2.2 * amax / n; R[i] = max(R[i], r[m].max() if m.any() else 0)
        R = np.maximum(R, R[::-1]); ok = R > .1
        if not ok.any(): return s.tour(y, xc, sens, amax, n, ys, True) # pas de tôle à cette hauteur : la calandre
        R = np.interp(a, a[ok], R[ok]); k = np.hanning(7); k /= k.sum(); R = np.maximum(np.convolve(np.pad(R, 3, 'edge'), k, 'valid'), 0); return np.stack([xc + sens * R * np.cos(a), np.full(n, y), R * np.sin(a)], 1)
# ---------- 2. formes communes
def lisse_n(G): # normales continues d'une grille
    return None
def section(M, S, mat, cap=True, ao=1.): # S (n stations, k points du profil fermé, 3) : faces franches entre les arêtes du profil, continues dans la longueur
    n, k = S.shape[:2]; c = S.mean(1)
    for i in range(k):
        a, b = S[:, i], S[:, (i + 1) % k]
        if np.linalg.norm(a - b, axis=1).max() < 1e-4: continue
        G = np.stack([a, b], 1); j = n // 2; nr = np.cross(G[min(j + 1, n - 1), 0] - G[j - 1, 0], b[j] - a[j]); M.grid(G, mat, nr.dot((a[j] + b[j]) / 2 - c[j]) < 0, ao=ao)
    if cap:
        for i, sg in ((0, 1), (n - 1, -1)):
            d = unit(c[min(i + sg, n - 1)] - c[i]) * -1; V_ = np.concatenate([[c[i]], S[i]]); f = [[0, q + 1, (q + 1) % k + 1] for q in range(k)]; nr = np.cross(V_[1] - V_[0], V_[2] - V_[0]); M.add(V_, np.repeat(d[None], k + 1, 0), f if nr.dot(d) > 0 else [q[::-1] for q in f], mat, ao=ao)
def plateau(M, I, O, t, mat, cap=True): # lame horizontale entre deux lignes, bord extérieur arrondi
    U = A(0, 1, 0); d = unit(O - I); S = np.stack([I + U * t / 2, O - d * t * .6 + U * t / 2, O + U * t * .18, O - U * t * .18, O - d * t * .6 - U * t / 2, I - U * t / 2], 1); section(M, S, mat, cap)
def hors(P, xc, d): # décale un contour vers l'extérieur
    T = unit(np.gradient(P, axis=0)); n = np.stack([T[:, 2], 0 * T[:, 0], -T[:, 0]], 1); c = P - A(xc, 0, 0); c[:, 1] = 0; n = n * np.sign((n * c).sum(1))[:, None]; return P + n * np.reshape(d, (-1, 1))
def plaque_v(M, L, ep, mat): # plaque découpée dans un plan : L contour (x, y) à z=z0, épaisseur ep selon z
    L, z = L; L = A(L); P = np.stack([L[:, 0], L[:, 1], np.full(len(L), z)], 1); c = P.mean(0)
    for sg in (-1, 1): V_ = np.concatenate([[c], P]) + A(0, 0, sg * ep / 2); k = len(P); f = [[0, i + 1, (i + 1) % k + 1] for i in range(k)]; nr = np.cross(V_[1] - V_[0], V_[2] - V_[0])[2]; M.add(V_, np.tile([0, 0, sg], (k + 1, 1)), f if nr * sg > 0 else [q[::-1] for q in f], mat)
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]; n = unit(np.cross(b - a, [0, 0, 1.])); n = n if n.dot((a + b) / 2 - c) > 0 else -n; G = np.array([[a - [0, 0, ep / 2], a + [0, 0, ep / 2]], [b - [0, 0, ep / 2], b + [0, 0, ep / 2]]]); nr = np.cross(G[1, 0] - G[0, 0], G[0, 1] - G[0, 0]); M.grid(G, mat, nr.dot(n) < 0, N=np.broadcast_to(n, (2, 2, 3)))
def oriente(M, n0): # retourne les morceaux dont les triangles contredisent leurs normales
    o = 0
    for i, (v, n, f) in enumerate(zip(M.V, M.N, M.F)):
        if i >= n0 and len(f):
            g = f - o; c = np.cross(v[g[:, 1]] - v[g[:, 0]], v[g[:, 2]] - v[g[:, 0]])
            if (c * n[g].sum(1)).sum() < 0: M.F[i] = f[:, ::-1]
        o += len(v)
# ---------- 3. capot : contour convexe, doublure, compartiment
def contour(vo): # demi-plans (nx, nz, d) pour |z| ; bord côté pare-brise : x > b0 + b1 z² (ou < pour l'arrière)
    c = A(vo.o['c']); ar = vo.o.get('ar', 0); sg = -1 if ar else 1; P = [(c[0, 0], 0.), *map(tuple, c)]; pl = []
    for a, b in zip(P[:-1], P[1:]): a, b = A(a), A(b); t = b - a; n = unit(A(-t[1], t[0]) * -1); ce = A(c[:, 0].mean(), 0.); n = n if n.dot(ce - a) < 0 else -n; pl.append((n[0], n[1], float(n.dot(a))))
    if ar: b0, b1 = c[-1, 0], 0.
    else: # bas du pare-brise mesuré sur la vitre et ses joints
        g = vo.g[0]; q = g[(g[:, 0] > 0.) & (g[:, 2] > -.02) & (g[:, 1] > .49 * vo.j['h'])]; Z = np.linspace(.05, c[-1, 1] - .10, 8); X = [q[np.abs(q[:, 2] - z) < .05][:, 0].max() if (np.abs(q[:, 2] - z) < .05).any() else np.nan for z in Z]; m = np.isfinite(X); k = np.polyfit(Z[m] ** 2, A(X)[m], 1); b0, b1 = float(k[1]) + .075, float(min(k[0], 0.))
    return pl, sg, b0, b1
def grille_capot(vo, pl, sg, b0, b1, nu=26, nv=25, marge=0.): # points (u : du pare-brise vers le bout, v : de gauche à droite) à l'intérieur du contour
    G = np.zeros((nu, nv, 3)); zmax = lambda x: min(((d - nx * x) / nz for nx, nz, d in pl if nz > 1e-3), default=1.)
    xe = vo.o['c'][0][0]
    for i, u in enumerate(np.linspace(0, 1, nu)):
        w = .5
        for _ in range(12): xb = b0 + b1 * 0; x = xb + (xe - sg * marge - xb) * u; w = zmax(x) - marge
        for j, v in enumerate(np.linspace(-1, 1, nv)): z = v * w; x_ = b0 + b1 * z * z + sg * marge; xk = x_ + (xe - sg * marge - x_) * u; zz = v * (zmax(xk) - marge); G[i, j] = (xk, 0, zz)
    return G
def capot(vo, D):
    pl, sg, b0, b1 = contour(vo); ar = vo.o.get('ar', 0); G = grille_capot(vo, pl, sg, b0, b1); Y = vo.y(G[..., 0], G[..., 2]);
    for _ in range(3): # les ouïes et prises d'air du capot sont des creux : la doublure passe par-dessus
        S = Y.copy(); S[1:-1, 1:-1] = (Y[:-2, 1:-1] + Y[2:, 1:-1] + Y[1:-1, :-2] + Y[1:-1, 2:]) / 4; Y = np.where(Y < S - .012, S, Y)
    Yb = np.minimum(Y, np.median(Y) + .16); Gs = G.copy(); Gs[..., 1] = Y; L = Mesh(); k = Gs.copy(); u = np.linspace(0, 1, k.shape[0])[:, None]; v = np.linspace(-1, 1, k.shape[1])[None]
    bord = np.minimum(np.minimum(u, 1 - u) * 6, (1 - np.abs(v)) * 5); nerv = np.clip(1 - np.abs(np.abs(v) - .42) / .10, 0, 1) + np.clip(1 - np.abs(u - .5) / .08, 0, 1) + np.clip(1 - bord * 1.6, 0, 1); k[..., 1] = Yb - .010 - .030 * np.clip(bord, 0, 1) * (1 - np.clip(nerv, 0, 1) * .45); q = np.cross(k[1, 0] - k[0, 0], k[0, 1] - k[0, 0]); L.grid(k, PLASTIC, q[1] > 0, ao=.55); D['dcapot'] = L
    # tranche visible du capot : ourlet peint sur le pourtour
    H = Mesh(); R = np.concatenate([Gs[0], Gs[1:, -1], Gs[-1, ::-1][1:], Gs[::-1, 0][1:]]); R1 = R - A(0, .012, 0); a = np.stack([R - A(0, .001, 0), R1], 1); H.grid(a, PAINT); H.grid(a, PAINT, True); D['dcapot'].join(H)
    x = np.linspace(min(b0, vo.o['c'][0][0]), max(b0, vo.o['c'][0][0]), 9); yb = [Y[np.abs(Gs[..., 0] - q) < .10].min() if (np.abs(Gs[..., 0] - q) < .10).any() else np.nan for q in x]; m = np.isfinite(yb); k_ = np.polyfit(x[m], A(yb)[m], 1); marge = float((np.polyval(k_, x[m]) - A(yb)[m]).max()) + .055
    marge += .30 if ar else 0. # moteur central : rien d'utile sous le capot, tout est ouvert
    vo.cap = dict(pl=pl, sg=sg, b0=b0, b1=b1, G=Gs, Y=Y, ya=float(k_[1]) - marge, yb=float(k_[0])); return vo.cap
def baie(vo, D): # cuve du compartiment : bord sous le joint du capot, parois resserrées entre les roues
    c = vo.cap; sg = c['sg']; G = c['G']; w = vo.R[-1 if sg < 0 else 0]; zr = w[2] - w[4] / 2 - .075; R = np.concatenate([G[0], G[1:, -1], G[-1, ::-1][1:], G[::-1, 0][1:]]); y0 = .20 if not vo.o.get('tt') else .34; y0 = max(y0, vo.V[:, 1].min() + .03); M = Mesh(); L = []
    ce = G.mean((0, 1)); xa = [G[..., 0].min(), G[..., 0].max()]
    for t, ins in ((0, .000), (.10, .012), (.35, .05), (.8, .07), (1., .09)):
        P = R.copy(); P[:, 1] = R[:, 1] - .016 + (y0 - R[:, 1] + .016) * t; k = np.clip(t * 3, 0, 1); P[:, 2] = np.sign(R[:, 2]) * np.minimum(np.abs(R[:, 2]) * (1 - ins / np.abs(R[:, 2]).max()), zr if t >= .35 else 9.); P[:, 0] = np.clip(R[:, 0], xa[0] + ins, xa[1] - ins); L.append(P)
    g = np.stack(L, 0); g = np.concatenate([g, g[:, :1]], 1); q = np.cross(g[2, 1] - g[1, 1], g[1, 2] - g[1, 1]); ex = g[1, 1] - ce; fl = q.dot(ex) > 0; ao = np.repeat(np.array([.75, .5, .3, .2, .16])[:, None], g.shape[1], 1).ravel(); M.grid(g, PLASTIC, fl, ao=ao)
    b = g[-1, :-1]; V_ = np.concatenate([[b.mean(0)], b]); n = len(b); f = [[0, i + 1, (i + 1) % n + 1] for i in range(n)]; nr = np.cross(V_[1] - V_[0], V_[2] - V_[0]); M.add(V_, np.tile([0, 1., 0], (n + 1, 1)), f if nr[1] > 0 else [q[::-1] for q in f], GRILLE, ao=.2)
    # rebord : gouttière et joint caoutchouc autour de l'ouverture
    P = R.copy(); P[:, 1] -= .012; P = np.concatenate([P, P[:1]]); ci = ce.copy(); d = unit((P - ci) * [1, 0, 1]); M.tube(P - d * .012 - A(0, .008, 0), .007, 6, RUBBER, cap=False, ao=.6)
    vo.bac = dict(x0=xa[0] + .09, x1=xa[1] - .09, y0=y0, zr=zr, R=R); D['baie'] = M
def plafond(vo, x, z): # hauteur libre sous le capot fermé
    G = vo.cap['G']; d = np.abs(G[..., 0] - x) + np.abs(G[..., 2] - z); return G[..., 1].ravel()[np.argmin(d)] - .045
# ---------- 4. moteurs visibles : commun, puis dessus au choix (stock, stade 1, 2, 3)
def moteur_visible(vo, D, quoi): # quoi : bloc (moteur commun, au nominal) ou autour (accessoires propres à la voiture)
    b = vo.bac; sg = vo.cap['sg']; ty = vo.o['m']; tr = vo.o.get('t', 0); X0, X1 = b['x0'], b['x1']; y0 = b['y0']; lon = X1 - X0; av = X1 if sg > 0 else X0; ar = X0 if sg > 0 else X1 # av : côté radiateur, ar : côté cabine
    cx = (X0 + X1) / 2 + (.02 if sg > 0 else 0.); xR = b['R'][:, 0]; zl = lambda x: max(.16, min(b['zr'], np.abs(b['R'][np.abs(xR - np.clip(x, xR.min(), xR.max())) < .12][:, 2]).max() - .06)); W = min(zl(cx), .56)
    n = {'l4': 4, 'v6': 3, 'v8': 4, 'v12': 6}.get(ty, 0); vee = ty[0] == 'v'; L = min(lon * .64, {3: .54, 4: .70, 6: .84}.get(n, .66)); dw = min(.37, W * .72) if vee else .22
    if tr: L, dw = min(.66, W * 1.5), .24
    H0 = 0.; foot = [(cx + dx, dz) for dx in ((-L / 2, 0, L / 2) if not tr else (-dw / 2, 0, dw / 2)) for dz in ((-dw, 0, dw) if not tr else (-L / 2, 0, L / 2))]; yt = min(plafond(vo, *p) for p in foot); H = yt - y0; K = Mesh(); Q = [Mesh() for _ in range(4)]
    if tr: P = lambda a, y, c: A(cx + c, y, a) # a : le long du vilebrequin, c : en travers
    else: P = lambda a, y, c: A(cx + sg * a, y, c)
    S = (lambda a, y, c: (c, y, a)) if tr else (lambda a, y, c: (a, y, c)); ax_a = A(0, 0, 1.) if tr else A(sg, 0, 0.); ax_c = A(1., 0, 0) if tr else A(0, 0, 1.); up = A(0, 1., 0)
    bx = lambda M, p, s, r, m, ro=None, ao=1.: M.rbox(P(*p), S(*s), r, m, ro, ao=ao)
    cyl = lambda M, prof, p, ax, k, m, sh=(): M.lathe(prof, P(*p), ax, k, m, sharp=sh)
    tb = lambda M, pts, r, m, k=9: M.tube(spline([P(*p) for p in pts], 4 * len(pts)), r, max(6, k - 2), m)
    yb = y0 + H * .10; ys = y0 + H * .52 # dessus du bloc
    if quoi == 'autour': pass
    elif ty == 'elec':
        bx(K, (0, y0 + H * .30, 0), (L, H * .5, .46), .04, METAL); [bx(K, (-L / 2 + L * (i + .5) / 9, y0 + H * .57, 0), (.012, .035, .42), .003, METAL) for i in range(9)]
        for lv, M in enumerate(Q):
            m0 = [PLASTIC, ACCENT, METAL, CARBON][lv]; bx(M, (0, y0 + H * .74, 0), (L * .82, H * .22, .40), .035, m0); bx(M, (0, y0 + H * .74 + H * .11 + .006, 0), (L * .5, .012, .22), .005, [METAL, METAL, ACCENT, ACCENT][lv])
            for s_ in (-1, 1):
                for i in range(2 + lv): tb(M, [(L * .30 - i * .05, y0 + H * .80, s_ * .19), (L * .36 - i * .05, y0 + H * .88, s_ * .25), (L * .30 - i * .05, y0 + H * .55, s_ * .30), (L * .1, y0 + H * .35, s_ * .30)], .011, TURN)
                if lv >= 2: cyl(M, [(-.13, .001), (-.13, .075), (-.10, .085), (.10, .085), (.13, .075), (.13, .001)], (-L * .12, y0 + H * .62, s_ * (W - .10)), ax_a, 28, METAL, (1, 2, 3, 4)); [cyl(M, [(-.006, .092), (.006, .092)], (-L * .12 + q, y0 + H * .62, s_ * (W - .10)), ax_a, 28, ACCENT if lv == 3 else METAL) for q in (-.07, -.035, 0, .035, .07)]
            if lv == 3: [tb(M, [(L * .42, y0 + H * .60, s_ * .10), (L * .55, y0 + H * .74, s_ * .16), (L * .44, y0 + H * .72, s_ * .34)], .018, CHROME) for s_ in (-1, 1)]
    else:
        # bloc, carter, joint de culasse, poulies et courroie
        bx(K, (0, (yb + ys) / 2, 0), (L * .96, ys - yb, dw * 1.10 if vee else dw), .02, METAL, ao=.7); bx(K, (0, yb, 0), (L * .86, .08, dw * .9), .02, RUBBER, ao=.5); [bx(K, (-L / 2 + L * (i + .5) / (n + 1), (yb + ys) / 2, 0), (.014, (ys - yb) * .8, dw * 1.10 + .02 if vee else dw + .02), .004, METAL, ao=.7) for i in range(n + 1)]
        fa = L * .48 + .022; pu = [(yb + .05, 0, .070), (ys - .02, -.085, .038), (ys - .03, .095, .042), ((yb + ys) / 2 + .01, -.02, .030)]
        for y_, c_, r_ in pu: cyl(K, [(-.014, .0005), (-.014, r_), (-.006, r_ * .93), (.006, r_ * .93), (.014, r_), (.014, r_ * .55), (.004, r_ * .5), (.004, .0005)], (fa, y_, c_), ax_a, 26, METAL, (1, 2, 3, 4, 5, 6))
        be = [(pu[0][0] - .070, 0), (pu[0][0], .072), (pu[2][0], pu[2][1] + .044), (pu[2][0] + .044, pu[2][1]), (pu[1][0] + .040, pu[1][1]), (pu[1][0], pu[1][1] - .040), (pu[0][0], -.072), (pu[0][0] - .070, 0)]; B_ = np.array([P(fa, y_, c_) for y_, c_ in be]); [K.bar(np.linspace(B_[i], B_[i + 1], 3), .020, .005, RUBBER, unit((B_[i] + B_[i + 1]) / 2 - B_[:-1].mean(0)), .3) for i in range(len(B_) - 1)]
        cyl(K, [(-.10, .001), (-.10, .050), (-.08, .058), (0, .058), (.012, .050), (.012, .001)], (L * .36, ys - .05, dw * .5 + .075 if not vee else dw * .55 + .06), ax_a, 22, METAL, (1, 4)) # alternateur
        # culasses
        ang = .62 if vee else 0.; hc = min(H * .17, .075); cote = (-1, 1) if vee else (0,); yo = ys + .035 if vee else ys + hc * .5; co = dw * .36 if vee else 0.; wc = .135 if vee else min(.17, dw * .8)
        def tete(M, s_, dy, sz, r, m, da=0.): RO = rot(ax_a, -s_ * ang * (1 if not tr else 1)) if vee else np.eye(3); c0 = P(da, yo, s_ * co) + RO @ (up * dy); M.rbox(c0, S(*sz), r, m, RO); return c0, RO
        for s_ in cote: tete(K, s_, 0, (L * .94, hc, wc), .010, METAL)
        cache = hc * .5 + .030
        for lv, M in enumerate(Q):
            cm = [PLASTIC, ACCENT, ACCENT, CARBON][lv]
            for s_ in cote:
                c0, RO = tete(M, s_, cache, (L * .92, .058, wc * .86), .020, cm); u_ = RO @ up
                for i in range(n): p = c0 + ax_a * (-L * .46 + L * .92 * (i + .5) / n) + u_ * .030; M.lathe([(-.004, .021), (.010, .019), (.018, .013), (.018, .0005)], p, u_, 8, [RUBBER, METAL, METAL, ACCENT][lv]) # bobines
                for i in range(n + 1): [boulon(M, c0 + ax_a * (-L * .44 + L * .88 * i / n) + u_ * .022 + RO @ (ax_c * q_ * wc * .40), u_, .0065, CHROME if lv else METAL) for q_ in (-1, 1)]
                if lv >= 2: M.bar([c0 + ax_a * q + u_ * .031 for q in np.linspace(-L * .40, L * .40, 4)], .016, .006, CHROME, u_, .3)
            # admission
            ym = yt - .045; hautv = ys + hc + .02
            if vee:
                if lv == 0: bx(M, (0, ym, 0), (L * .86, .060, .24), .024, PLASTIC); [bx(M, (-L * .3 + L * .6 * i / 4, ym + .031, 0), (.012, .010, .18), .004, GLOSS) for i in range(5)]; bx(M, (L * .02, ym + .034, 0), (.10, .006, .07), .003, METAL)
                else:
                    pm = [0, METAL, METAL, CARBON][lv]; bx(M, (0, ym + .004, 0), (L * .80, .070, .13 if lv < 3 else .16), .032, pm)
                    for s_ in (-1, 1):
                        for i in range(n): a_ = -L * .36 + L * .72 * (i + .5) / n; tb(M, [(a_, ym + .010, s_ * .05), (a_, ym + .012, s_ * .105), (a_, ym - .035, s_ * .135), (a_, hautv - .01, s_ * .105)], .019 if n < 6 else .015, [0, METAL, CHROME, CHROME][lv], 10)
                        if lv >= 2: tb(M, [(-L * .40, ym - .030, s_ * .088), (0, ym - .028, s_ * .088), (L * .40, ym - .030, s_ * .088)], .009, ACCENT, 8) # rampes d'injection
                    if lv == 3: [bx(M, (-L * .28 + L * .56 * i / 5, ym + .040, 0), (.010, .008, .12), .003, ACCENT) for i in range(6)]
            else:
                s_ = -1; bx(M, (0, ys + .06, s_ * (dw * .5 + .085)), (L * .84, .075, .085), .030, [PLASTIC, METAL, METAL, CARBON][lv]); [tb(M, [(-L * .36 + L * .72 * (i + .5) / n, ys + .07, s_ * (dw * .5 + .05)), (-L * .36 + L * .72 * (i + .5) / n, ys + .085, s_ * (dw * .5 + .005)), (-L * .36 + L * .72 * (i + .5) / n, ys + .045, s_ * (dw * .32))], .020, [PLASTIC, METAL, CHROME, CHROME][lv], 10) for i in range(n)]
                if lv == 0: bx(M, (0, yt - .016, 0), (L * .80, .026, wc * .98), .011, PLASTIC); [bx(M, (-L * .3 + L * .6 * i / 5, yt - .002, 0), (.010, .006, wc * .7), .002, GLOSS) for i in range(6)]
                if lv >= 2: tb(M, [(-L * .38, ys + .115, s_ * (dw * .5 + .02)), (L * .38, ys + .115, s_ * (dw * .5 + .02))], .009, ACCENT, 8)
            # échappement et turbos
            for s_ in (cote if vee else (1,)):
                c_ = s_ * (dw * .5 + .055 if not vee else dw * .55 + .055)
                if lv >= 1: [tb(M, [(-L * .36 + L * .72 * (i + .5) / n, ys + .005, c_ - s_ * .06), (-L * .36 + L * .72 * (i + .5) / n, ys - .02, c_ + s_ * .015), (-L * .30 + L * .5 * (i + .5) / n, ys - .10, c_ + s_ * .02), (-L * .16, ys - .16, c_)], .016, HOT if lv >= 2 else METAL, 9) for i in range(n)]
                else: bx(M, (0, ys - .03, c_ - s_ * .02), (L * .82, .07, .05), .015, METAL)
                if lv == 3 or (lv == 2 and not vee): # turbo : volute, turbine, conduit de charge
                    q = (L * .30, ys - .005, c_ + s_ * .055); r_ = .062 if vee else .072
                    a_ = np.linspace(0, 2 * PI * .94, 26); e1 = ax_c * s_; e2 = up; ce = P(*q); M.tube(np.array([ce + (e1 * np.cos(t) + e2 * np.sin(t)) * r_ * .78 for t in a_]), np.linspace(.040, .018, 26) * r_ / .072, 12, CHROME); M.lathe([(-.05, .001), (-.05, r_ * .5), (-.015, r_ * .72), (.02, r_ * .74), (.05, r_ * .52), (.075, r_ * .52), (.075, r_ * .42), (.03, r_ * .36), (.03, .0005)], ce, ax_a, 28, METAL, sharp=(1, 4, 5, 6, 7))
                    M.lathe([(-.055, .001), (-.055, r_ * .66), (-.03, r_ * .82), (.02, r_ * .82), (.03, r_ * .5)], ce - ax_a * .095, ax_a, 26, HOT, sharp=(1,)); tb(M, [(L * .30, ys + .07, c_ + s_ * .05), (L * .42, ys + .10, c_ + s_ * .03), (L * .44, ym - .01 if vee else ys + .10, c_ * .4), (L * .40, ym if vee else ys + .07, 0 if vee else -dw * .35)], .027, CHROME, 14); [cyl(M, [(-.022, .031), (.022, .031)], (L * .435, ym - .012 if vee else ys + .10, c_ * .5), ax_c, 18, ACCENT)]
    if quoi == 'bloc': return admission(vo, D, K, Q, locals())
    # tout autour : radiateur, batterie, bocaux, tours d'amortisseur, faisceaux
    s1 = sg; xr = av - s1 * .055; zw = min(W, zl(xr - s1 * .02)) - .03; hr = max(plafond(vo, xr, 0) - .02, y0 + .15); hz = max(plafond(vo, xr, zw) - .02, y0 + .12); hr = min(hr, hz + .03, y0 + .33) - .02
    if ty != 'elec' or 1: K.rbox((xr, (y0 + hr) / 2, 0), (.040, hr - y0, zw * 1.9), .010, RUBBER, ao=.6); K.rbox((xr, hr - .012, 0), (.056, .034, zw * 1.86), .010, PLASTIC); K.rbox((xr - s1 * .024, (y0 + hr) / 2 - .01, 0), (.012, (hr - y0) * .82, zw * 1.6), .004, GRILLE, ao=.7); K.lathe([(0, .0005), (0, .017), (.014, .020), (.020, .016), (.020, .0005)], (xr, hr + .003, zw * .55), (0, 1, 0), 14, CHROME, sharp=(1, 3))
    xb = ar + s1 * .10; za = zl(xb) - .10; pb = plafond(vo, xb, za)
    if ty != 'elec': K.rbox((xb + s1 * .02, min(pb - .10, y0 + .34), -za), (.19, .16, .15), .010, RUBBER); K.rbox((xb + s1 * .02, min(pb - .10, y0 + .34) + .083, -za), (.194, .014, .154), .005, PLASTIC); [K.lathe([(0, .010), (.014, .009), (.014, .0005)], (xb + s1 * .02 + q, min(pb - .10, y0 + .34) + .090, -za + .04), (0, 1, 0), 10, ACCENT if q > 0 else METAL) for q in (-.055, .055)]
    yk = min(pb - .06, y0 + .40); K.lathe([(-.07, .001), (-.07, .070), (-.05, .088), (.0, .092), (.03, .080), (.05, .035), (.12, .020), (.12, .001)], (xb - s1 * .02, yk - .02, za), (s1, 0, 0), 26, RUBBER, sharp=(1,)); K.rbox((xb + s1 * .13, yk + .015, za), (.10, .05, .05), .014, WHITE) # servofrein, liquide de frein
    x2 = av - s1 * .20; z2 = zl(x2) - .055; y2 = min(plafond(vo, x2, z2) - .055, y0 + .42); K.rbox((x2, y2, z2), (.12, .10, .085), .022, WHITE); K.lathe([(0, .0005), (0, .020), (.016, .020), (.022, .015), (.022, .0005)], (x2, y2 + .050, z2), (0, 1, 0), 14, TURN, sharp=(1, 2)) # vase d'expansion
    w = vo.R[-1 if sg < 0 else 0]; T = []
    for s_ in (-1, 1):
        zt = min(b['zr'] - .005, zl(w[0]) - .02); yy = min(plafond(vo, np.clip(w[0], X0, X1), zt) - .035, w[1] + .46); xt = float(np.clip(w[0], X0 + .06, X1 - .06)); K.lathe([(-.10, .085), (-.01, .078), (.0, .066), (.0, .030), (.012, .026), (.016, .0005)], (xt, yy, s_ * zt), (0, 1, 0), 28, METAL, sharp=(1, 2, 3, 4)); [boulon(K, A(xt + .050 * np.cos(q), yy + .002, s_ * zt + .050 * np.sin(q)), (0, 1, 0), .008) for q in (0, 2.09, 4.19)]; T.append(A(xt, yy + .012, s_ * zt))
    tb_ = lambda M, L_, r, m, k=8: M.tube(spline(L_, 5 * len(L_)), r, k, m)
    tb_(K, [(xr - s1 * .03, hr - .03, -zw * .5), (xr - s1 * .10, hr + .0, -zw * .45), (cx + s1 * L * .40, ys + .04, -.10)], .022, RUBBER, 12) if not tr else tb_(K, [(xr - s1 * .03, hr - .03, -zw * .5), (xr - s1 * .08, hr - .02, -zw * .55), (cx, ys + .03, -L * .5)], .022, RUBBER, 12)
    for i, q in enumerate((.0, .018, .036)): tb_(K, [(xb, yk - .10 + q * .3, -za + .10), (xb - s1 * .02, y0 + .30, -.10 + q), (xb - s1 * .02, y0 + .31, .12), (xb, yk - .10, za - .10)], .007, [RUBBER, RUBBER, TURN if ty == 'elec' else RUBBER][i], 6)
    for lv, M in enumerate(Q[1:], 1): # barre anti-rapprochement
        h = min(plafond(vo, T[0][0], 0) - .004, max(T[0][1], T[1][1]) + .05); m0 = [0, ACCENT, CHROME, CARBON][lv]; tb_(M, [T[0], T[0] * [1, 0, .72] + A(0, h, 0), T[1] * [1, 0, .72] + A(0, h, 0), T[1]], .014, m0, 10); [M.lathe([(-.006, .050), (.006, .050), (.006, .020)], t + A(0, .004, 0), (0, 1, 0), 20, m0, sharp=(1,)) for t in T]
        if lv == 3: [M.bar(np.linspace(t * [1, 1, .9] + A(0, .015, 0), A(ar + s1 * .02, min(plafond(vo, ar + s1 * .02, .05) - .01, h), np.sign(t[2]) * .05), 4), .026, .012, CARBON, (0, 1, 0), .4) for t in T]
        oriente(M, 0); D['barre%d' % lv] = M
    oriente(K, 0); D['acc'] = K
    N = Mesh(); xn = ar + s1 * .20; zn = zl(xn) - .075; yn = min(plafond(vo, xn, zn) - .075, yk + .13); a = [A(xn - .15, yn, zn), A(xn + .19, yn, zn)]; dn = A(1., 0, 0) # bouteille de nitro
    N.lathe([(-.15, .001), (-.15, .040), (-.135, .056), (.10, .056), (.135, .036), (.150, .018), (.165, .018), (.165, .001)], (xn, yn, zn), dn, 28, NEON if 0 else ACCENT, sharp=(1,)); N.lathe([(.150, .021), (.185, .021), (.185, .001)], (xn, yn, zn), dn, 16, CHROME, sharp=(1,)); [N.lathe([(q, .0575), (q + .022, .0575)], (xn, yn, zn), dn, 28, METAL) for q in (-.09, .06)]; N.lathe([(-.004, .001), (-.004, .020), (.010, .020), (.010, .001)], (xn + .172, yn + .035, zn), (0, 1, 0), 16, CHROME, sharp=(1, 2)); tb_(N, [(xn + .175, yn, zn - .015), (xn + .16, yn + .02, zn - .10), P(L * .2, yt - .03, .06 if not tr else 0)], .008, CHROME, 8); oriente(N, 0); D['nitro'] = N
    for k in ('acc', 'barre1', 'barre2', 'barre3', 'nitro'): # ombre du compartiment, et rien ne touche le capot fermé
        for v, c in zip(D[k].V, D[k].C):
            c[:, 0] *= np.clip(.22 + .85 * (v[:, 1] - y0) / max(yt - y0, .1), .2, 1.); G = vo.cap['G']; g = G.reshape(-1, 3); d2 = ((v[:, None, [0, 2]] - g[None, :, [0, 2]]) ** 2).sum(-1); i = np.argsort(d2, 1)[:, :3]; h = g[i, 1].min(1) - .042; v[:, 1] = np.minimum(v[:, 1], h)
    # moteur commun : à l'échelle du compartiment, sans jamais dépasser sous le capot
    nom = ty + ('t' if tr else ''); m = MOTEURS[nom]; sx, sz = float(np.clip(lon / m['lon'], .62, 1.25)), float(np.clip(W / m['W'], .66, 1.15)); v = m['v'] * [sg * sx, 1, sg * sz]; g = G.reshape(-1, 3); x_ = v[:, [0, 2]] + A(cx, 0)
    q = [np.argmin(((g[:, [0, 2]] - x) ** 2).sum(1)) for x in x_]; sy = float(np.clip(((g[q, 1] - .040 - y0) / np.maximum(v[:, 1], .02))[v[:, 1] > .10].min(), .55, 1.30)); vo.mo = [nom, *[round(float(k), 4) for k in (cx, y0, sx, sy, sz)], 0 if sg > 0 else 1]
class Nominal: # compartiment type, pour modéliser les moteurs une seule fois
    def __init__(s, ty, tr):
        s.lon, s.W, s.H = (.85, .50, .46) if tr else (1.15 if ty == 'v12' else 1.02, .54, .46); s.o = dict(m=ty, t=tr); s.R = []; u, v = np.meshgrid(np.linspace(-.5, .5, 21), np.linspace(-1, 1, 21), indexing='ij'); x = u * s.lon; s.cap = dict(sg=1, G=np.stack([x, s.H + .045 - .07 * np.clip((x - s.lon * .22) / (s.lon * .28), 0, 1), v * s.W], -1)); b = np.linspace(-.5, .5, 9) * s.lon; s.bac = dict(x0=-s.lon / 2, x1=s.lon / 2, y0=0., zr=s.W, R=np.stack([np.r_[b, b], np.zeros(18), np.r_[np.full(9, s.W + .06), np.full(9, -s.W - .06)]], 1))
def admission(vo, D, K, Q, l): # filtre et conduit d'admission, puis mise en forme du moteur commun
    ty, tr, L, dw, W, yt, ys, P, zl, y0, X1, H, n = (l[k] for k in ('ty', 'tr', 'L', 'dw', 'W', 'yt', 'ys', 'P', 'zl', 'y0', 'X1', 'H', 'n')); vee = ty[0] == 'v'; tb_ = lambda M, L_, r, m, k=8: M.tube(spline(L_, 4 * len(L_)), r, k, m)
    for lv, M in enumerate(Q):
        zf = W - .13; xf = X1 - .21; yf = min(plafond(vo, xf, -zf) - .075, yt - .02); ent = P(L * .45, yt - .05, 0) if vee else P(L * .42 if not tr else -L * .42, ys + .06, -(dw * .5 + .085))
        if ty != 'elec':
            if lv == 0: M.rbox((xf, yf - .02, -zf), (.20, .14, .17), .022, PLASTIC); M.rbox((xf, yf + .055, -zf), (.19, .012, .16), .005, GLOSS); tb_(M, [(xf - .08, yf + .01, -zf + .05), ((xf + ent[0]) / 2, yf + .03, (-zf + ent[2]) / 2), ent], .030, RUBBER, 12)
            else:
                p0 = A(xf, yf, -zf); d = unit(p0 - ent); M.lathe([(-.075, .001), (-.075, .034), (-.070, .040), (.045, .058), (.055, .058), (.060, .050), (.060, .001)], p0, d, 22, [0, ACCENT, ACCENT, CARBON][lv], sharp=(1, 3, 4, 5)); [M.lathe([(q, .042 + (q + .07) * .145), (q + .004, .046 + (q + .07) * .145), (q + .008, .042 + (q + .07) * .145)], p0, d, 20, RUBBER) for q in np.linspace(-.060, .032, 6)]
                tb_(M, [p0 - d * .07, (p0 * .55 + ent * .45) + A(0, .012, 0), ent], .030, CHROME, 14); q = p0 * .40 + ent * .60 + A(0, .012, 0); M.lathe([(-.022, .034), (.022, .034)], q, d, 18, ACCENT)
        oriente(M, 0)
    oriente(K, 0); D['mot'] = K; [D.__setitem__('mot%d' % i, M) for i, M in enumerate(Q)]
    for M in D.values():
        for v, c in zip(M.V, M.C): c[:, 0] *= np.clip(.24 + .86 * v[:, 1] / yt, .2, 1.)
MOTEURS = {}
def charger_moteurs(ecrire=True):
    for ty, tr in (('l4', 1), ('l4', 0), ('v6', 0), ('v8', 0), ('v12', 0), ('elec', 0)):
        n = Nominal(ty, tr); D = {}; moteur_visible(n, D, 'bloc'); souder(D); k = ty + ('t' if tr else ''); MOTEURS[k] = dict(lon=n.lon, W=n.W, v=np.concatenate([v for M in D.values() for v in M.V]))
        if ecrire: save('moteur_' + k, D); print('moteur_%-5s %s' % (k, ' '.join('%s %d' % (q, sum(len(f) for f in M.F)) for q, M in D.items())))
        u = np.unique(np.round(MOTEURS[k]['v'], 2), axis=0); MOTEURS[k]['v'] = u
def souder(D): # sommets identiques réunis
    for k, M in D.items():
        v, n, u, c, f = M.arr(); u = np.where(np.isin(matd(c), [LAMP])[:, None], u, 0.); q = np.round(np.concatenate([v * 4000, n * 60, c * 255], 1)).astype(np.int64)
        q = np.concatenate([q, np.round(u * 1000).astype(np.int64)], 1)
        _, i, j = np.unique(q, axis=0, return_index=True, return_inverse=True); j = np.ravel(j); f = j[f]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]; o = Mesh(); o.V, o.N, o.U, o.C, o.F, o.k = [v[i]], [n[i]], [u[i]], [c[i]], [f], len(i); D[k] = o
# ---------- 5. pare-chocs arrachés : doublure et structure dessous
def coupe_plan(T, N, C, n, d): # garde le côté n.p < d
    V_, N_, C_ = [], [], []; s = (T * n).sum(-1) - d
    a = (s <= 0).all(1); V_.append(T[a]); N_.append(N[a]); C_.append(C[a])
    for t, nn, c, q in zip(T[~a], N[~a], C[~a], s[~a]):
        if (q > 0).all(): continue
        P = []
        for i in range(3):
            j = (i + 1) % 3
            if q[i] <= 0: P.append((t[i], nn[i], c[i]))
            if (q[i] <= 0) != (q[j] <= 0): u = q[i] / (q[i] - q[j]); P.append(tuple(a_[i] + (a_[j] - a_[i]) * u for a_ in (t, nn, c)))
        for k in range(1, len(P) - 1): V_.append(A([[P[0][0], P[k][0], P[k + 1][0]]])); N_.append(A([[P[0][1], P[k][1], P[k + 1][1]]])); C_.append(A([[P[0][2], P[k][2], P[k + 1][2]]]))
    return np.concatenate(V_), np.concatenate(N_), np.concatenate(C_)
def pare_chocs(vo, D):
    S = lire('v_%s_1' % vo.id)['car']; mt = matd(S[3])[S[4][:, 0]]; r = {}
    for k, sg, w, ra in (('av', 1, vo.R[0], vo.ra[0]), ('ar', -1, vo.R[-1], vo.ra[-1])):
        xa = w[0] + sg * (ra + .035); bout = vo.xf if sg > 0 else vo.xr; L = vo.V[vo.F[np.isin(vo.m, [LAMP] if sg > 0 else [TAIL])]].reshape(-1, 3); L = L[(L[:, 0] - xa) * sg > 0]; big = L[:, 1] if len(L) else A([.6]); fy = vo.fp[(vo.fp[:, 0] - (bout - sg * .25)) * sg > 0]; y0 = fy[:, 1].min(); ya = float(np.clip(np.percentile(big, 3) - .025, y0 + .16, y0 + .40 + (.12 if vo.o.get('tt') else 0)))
        pq = vo.V[vo.F[vo.m == PLATE]].reshape(-1, 3); pq = pq[(pq[:, 0] - xa) * sg > 0]
        if len(pq) and pq[:, 1].min() - .02 < ya < pq[:, 1].max() + .02: ya = float(pq[:, 1].min() - .02 if pq[:, 1].min() - .02 > y0 + .12 else pq[:, 1].max() + .02) # la déchirure passe au-dessous ou au-dessus de la plaque, jamais au travers
        f = S[4][~np.isin(mt, [LAMP, TAIL, PLATE, LEATHER, CLOTH])]; T, N, C = S[0][f], S[1][f], S[3][f]; T, N, C = coupe_plan(T, N, C, A(-sg, 0, 0.), -sg * xa); T, N, C = coupe_plan(T, N, C, A(0, 1., 0), ya); m = Mesh(); q = Mesh()
        fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); g = np.linalg.norm(fn, axis=1) > 1e-10; T, N, C = T[g], N[g], C[g]; n = len(T); idx = np.arange(n * 3).reshape(-1, 3); v = T.reshape(-1, 3); nn = unit(N.reshape(-1, 3)); m.add(v - nn * .007, -nn, idx[:, ::-1], PLASTIC, ao=.5); D['dpc' + k] = m; mk = matd(C.reshape(-1, 4))[::3]; pe = np.isin(mk, vo.peau) if len(mk) == n else np.ones(n, bool); idx = idx[pe]
        ce = A(xa, (y0 + ya) / 2, 0); vi = v - nn * .030; vi = ce + (vi - ce) * [.93, .90, .955]; q.add(vi, nn, idx, RUBBER, ao=.5) # fond noir, en retrait : jamais de jour à travers
        P = vo.tour((y0 + ya) / 2 + .02, xa - sg * .05, sg, 1.15, 25); I = hors(P, xa, -.085); q.bar(I, .085, .035, METAL, (0, 1, 0), .3, ao=.85); q.bar(hors(P, xa, -.066) + A(0, .0, 0), .050, .016, PLASTIC, (0, 1, 0), .3)
        for s_ in (-1, 1): q.bar(np.linspace(A(I[12 + s_ * 7][0] - sg * .01, I[0][1], I[12 + s_ * 7][2]), A(xa + sg * .02, I[0][1], I[12 + s_ * 7][2] * .92), 4), .06, .06, METAL, (0, 1, 0), .3)
        if sg > 0: zc = abs(I[12 + 5][2]); [q.rbox((min(I[12][0], I[12 + 5][0]) + .012, y, 0), (.012, .006, zc * 1.7), .002, METAL, ao=.8) for y in np.linspace(y0 + .06, ya - .03, 9)]
        D['fpc' + k] = q; r[k] = (xa, ya)
    vo.pc = r
# ---------- 6. carrosserie
def bord_ar(vo, toit): # arête arrière du coffre ou du toit : point d'appui d'une règle penchée
    zs = np.linspace(0, vo.la * (.80 if not toit else .62), 15); xm = vo.xr; h = vo.j['h']; P = []
    for z in zs:
        x = np.arange(xm + .005, xm + (.75 if not toit else 1.2), .006); y = vo.y(x, np.full(len(x), z)); ok = (y > (.80 if toit else .35) * h); k = np.argmax(np.where(ok, -x * .55 + y * (1. if not toit else 1.6), -9)); P.append((x[k], y[k], z))
    P = A(P); k = np.hanning(5); k /= k.sum(); [P.__setitem__((slice(None), i), np.convolve(np.pad(P[:, i], 2, 'edge'), k, 'valid')) for i in (0, 1)]; P[:, 1] = vo.y(P[:, 0], P[:, 2]); return np.concatenate([P[:0:-1] * [1, 1, -1], P])
def ailerons(vo, D):
    ty = vo.o.get('aile')
    if not ty: return
    toit = ty == 'toit'; E = bord_ar(vo, toit); n = len(E); s = np.abs(E[:, 2]) / E[-1, 2]; t = np.clip((1.02 - s) / .16, 0, 1) ** .6 # bouts effilés
    M = Mesh(); av = .11 if not toit else .14; haut = (.050 if not toit else .004) * t; rec = (.028 if not toit else .125) * t; xa = E[:, 0] + av * mix(.45, 1, t); Y0 = vo.y(xa, E[:, 2]); f = np.linspace(0, 1, 7); G = []
    for i, u in enumerate(f): x = xa + (E[:, 0] - rec - xa) * u; base = np.where(x > E[:, 0], vo.y(np.maximum(x, E[:, 0]), E[:, 2]), E[:, 1]); G.append(np.stack([x, base - .004 + .010 * min(u * 6, 1) + haut * u ** 1.8, E[:, 2]], 1))
    G = np.array(G); q = np.cross(G[1, n // 2] - G[0, n // 2], G[0, n // 2 + 1] - G[0, n // 2]); M.grid(G, PAINT, q[1] < 0); lev = G[-1]; dos = np.stack([lev, lev - A(.004, .011, 0)]); q = np.cross(dos[1, n // 2] - dos[0, n // 2], dos[0, n // 2 + 1] - dos[0, n // 2]); M.grid(dos, CARBON, q[0] > 0); bas_ = np.stack([dos[1], E * [1, 1, 1] + A(.03, -.022 if not toit else -.012, 0)]); q = np.cross(bas_[1, n // 2] - bas_[0, n // 2], bas_[0, n // 2 + 1] - bas_[0, n // 2]); M.grid(bas_, CARBON, q[1] > 0)
    for j in (0, n - 1): L = np.concatenate([G[:, j], dos[1:2, j], bas_[1:2, j]]); c = L.mean(0); V_ = np.concatenate([[c], L]); d = A(0, 0, np.sign(E[j, 2])); f_ = [[0, i + 1, (i + 1) % len(L) + 1] for i in range(len(L))]; nr = np.cross(V_[1] - V_[0], V_[3] - V_[0]); M.add(V_, np.repeat(d[None], len(V_), 0), f_, PAINT)
    oriente(M, 0); D['ail1'] = M
    xe, ye = E[n // 2, 0], E[n // 2, 1]; zpieds = .36 if not toit else .30; hb = vo.la
    for k, (env, corde, h, el) in enumerate((((min(.70, hb - .16)), .215, .19 if not toit else .10, 1), ((hb - .10), .27, .29 if not toit else .15, 2))):
        M = Mesh(); xc = xe + (corde * .80 if not toit else corde * .55); y_ = ye + h; H = Mesh(); aile(H, (xc, y_, 0., corde), (xc - .01, y_ - .012, env, corde * .92), CARBON, .11, 13, 12, (0, 1, 0), True, 0.); M.join(H).join(H, True)
        if el == 2: H = Mesh(); aile(H, (xc - corde * .84, y_ + .052, 0., corde * .42), (xc - corde * .84, y_ + .042, env, corde * .40), CARBON, .12, 9, 8, (0, 1, 0), True, 0.); [H.V.__setitem__(i, (v - A(xc - corde * .84, y_ + .05, 0)) @ rot((0, 0, 1), -.30).T.T + A(xc - corde * .84, y_ + .05, 0)) for i, v in enumerate(H.V)]; M.join(H).join(H, True)
        for s_ in (-1, 1): # dérives et pieds
            e = env + .004; dv = [(xc + .02, y_ + .022), (xc + .012, y_ - .034), (xc - corde * .15, y_ - .045 * el), (xc - corde * 1.02, y_ - .045 * el), (xc - corde * (1.10 if el == 1 else 1.27), y_ - .010), (xc - corde * (1.10 if el == 1 else 1.27), y_ + .040 * el + .012), (xc - corde * .75, y_ + .040 * el + .012), (xc - corde * .10, y_ + .034)]; plaque_v(M, (dv, s_ * e), .008, CARBON)
            zp = s_ * min(zpieds + .06 * k, E[-1, 2] - .06); xb = [xe + (.17 if not toit else .16), xe + (.03 if not toit else .035)]; yb = vo.y(xb, [zp, zp]) - .006
            if el == 1: L = [(xb[0], yb[0]), (xb[1], yb[1]), (xc - corde * .62, y_ - .004), (xc - corde * .22, y_ - .006)]
            else: cr = spline([(xb[0], yb[0]), (xb[0] + .015, yb[0] + (y_ - yb[0]) * .45), (xc + .045, y_ + .010), (xc + .010, y_ + .052), (xc - corde * .30, y_ + .056), (xc - corde * .55, y_ + .040)], 22); cb_ = spline([(xb[1], yb[1]), (xb[1] + .050, yb[1] + (y_ - yb[1]) * .50), (xc + .005, y_ + .000), (xc - corde * .10, y_ + .026), (xc - corde * .30, y_ + .030), (xc - corde * .54, y_ + .020)], 22); G_ = np.array([[(*a, zp) for a in cr], [(*a, zp) for a in cb_]]).transpose(1, 0, 2); [M.grid(G_ + A(0, 0, g * .005), CARBON, N=np.broadcast_to(A(0, 0, float(g)), G_.shape)) for g in (-1, 1)]; [M.grid(np.stack([G_[:, i] - A(0, 0, .005), G_[:, i] + A(0, 0, .005)], 1), CARBON) for i in (0, 1)]; L = None
            L and plaque_v(M, (L, zp), .010, CARBON if el == 2 else PAINT); M.rbox((np.mean(xb), float(np.mean(yb)) + .006, zp), (.17, .014, .045), .005, PLASTIC, rot((0, 0, 1), float(np.arctan2(yb[0] - yb[1], xb[0] - xb[1]))))
        oriente(M, 0); D['ail%d' % (k + 2)] = M
def fond_pc(vo, sg): # bas du pare-chocs au milieu
    b = vo.xf if sg > 0 else vo.xr; q = vo.fp[((vo.fp[:, 0] - (b - sg * .16)) * sg > 0) & (np.abs(vo.fp[:, 2]) < .45)]; return float(q[:, 1].min())
def lames(vo, D):
    w = vo.R[0]; xc = w[0] + vo.ra[0] + .05 - .10; yb = fond_pc(vo, 1); tt = vo.o.get('tt'); am = 1.30
    if tt: # pare-buffle tubulaire
        P = vo.tour(yb + .20, xc, 1, 1.0, 41); M = Mesh(); y1 = yb + .10; O = hors(P, xc, .075); mi = 20
        for k, dy in enumerate((.06, .30)): L = hors(vo.tour(yb + dy, xc, 1, 1.0 - .45 * k, 31), xc, .075); L[:, 1] = yb + dy; L[[0, -1]] = hors(vo.tour(yb + dy, xc, 1, 1.0 - .45 * k, 31), xc, -.01)[[0, -1]]; M.tube(spline(L[::3], 40), .026, 14, METAL if k == 0 else GLOSS)
        for s_ in (-1, 1):
            z = s_ * .30; X = lambda y: np.interp(z, *(lambda q: (q[:, 2], q[:, 0]))(vo.tour(y, xc, 1, .8, 31))) + .078; M.tube(spline([(X(yb + .06), yb + .04, z), (X(yb + .20), yb + .20, z), (X(yb + .30) + .004, yb + .42, z * .92)], 14), .024, 14, GLOSS); M.bar([(X(yb + .10) - .12, yb + .10, z), (X(yb + .10), yb + .10, z)], .07, .012, METAL, (0, 0, 1), .3)
            M.lathe([(-.045, .001), (-.045, .040), (.0, .068), (.018, .070), (.020, .060)], (X(yb + .30) + .062, yb + .365, z * .5), (1, 0, 0), 24, PLASTIC, sharp=(1, 3)); M.lathe([(.012, .062), (.020, .040), (.022, .0005)], (X(yb + .30) + .060, yb + .365, z * .5), (1, 0, 0), 24, LAMP, g=.12); M.bar([(X(yb + .30) + .03, yb + .30, z * .5), (X(yb + .30) + .05, yb + .33, z * .5)], .03, .012, METAL, (1, 0, 0), .3)
        L = spline([(X(yb + .30) + .004, yb + .42, -.276), (X(yb + .30) + .010, yb + .435, 0), (X(yb + .30) + .004, yb + .42, .276)], 14); M.tube(L, .024, 14, GLOSS); oriente(M, 0); D['lame1'] = M; return
    P = vo.tour(yb + .020, xc, 1, am, 61); a = np.abs(np.linspace(-1, 1, 61))
    for k, (out, t) in enumerate(((.040, .013), (.085, .015))):
        M = Mesh(); d = out * np.clip((1.02 - a) / .30, .12, 1) ** .7; I = hors(P, xc, -.09); O = hors(P, xc, d); y = yb - .004; I[:, 1] = O[:, 1] = y; plateau(M, I, O, t, CARBON)
        if k == 0: L = hors(P, xc, d - .012); L[:, 1] = y + t * .55; M.tube(L[3:-3], .0035, 6, ACCENT)
        if k:
            for s_ in (-1, 1):
                j = 30 + s_ * 25; p, q = I[j], O[j]; T = unit(O[j + 1] - O[j - 1]); H = [q + T * s_ * -.09 + A(0, -.002, 0), q + T * s_ * .02, q + T * s_ * .02 + A(0, .070, 0), q + T * s_ * -.05 + A(0, .075, 0), q + T * s_ * -.10 + A(0, .02, 0)]; n = unit(np.cross(T, [0, 1., 0])); H = A(H); S_ = np.stack([H + n * .003, H - n * .003]); [M.add(np.concatenate([[x.mean(0)], x]), np.repeat((n * g)[None], 6, 0), [[0, i + 1, (i + 1) % 5 + 1] for i in range(5)], CARBON) for x, g in ((S_[0], 1), (S_[1], -1))]; M.grid(np.concatenate([S_, S_[:, :1]], 1), CARBON)
                j = 30 + s_ * 8; q = O[j] - A(.022, 0, 0); h = yb + .17; r_ = np.interp(q[2], *(lambda z: (z[:, 2], z[:, 0]))(vo.tour(h, xc, 1, .9, 41))); M.tube([q + A(0, .005, 0), (r_ - .006, h, q[2] * .96)], .0048, 8, METAL); M.lathe([(-.004, .012), (.006, .012), (.006, .001)], (r_, h, q[2] * .96), (1, 0, 0), 12, METAL, sharp=(1,))
                for dy, lg in ((.12, 1.), (.21, .75)): # moustaches
                    C = vo.tour(yb + dy, xc, 1, am, 61); i0, i1 = (30 + s_ * int(17), 30 + s_ * 26); I_ = np.arange(min(i0, i1), max(i0, i1) + 1); C = C[I_]; u = np.linspace(0, 1, len(C)); u = u if s_ > 0 else 1 - u; l_ = .060 * lg * np.sin(np.clip(u * 1.0 + .18, 0, 1) * PI * .62); a1, a2 = hors(C, xc, -.018), hors(C, xc, l_); lift = u * .055; a1[:, 1] = yb + dy + lift; a2[:, 1] = yb + dy + lift + .010; plateau(M, a1, a2, .007, CARBON)
        oriente(M, 0); D['lame%d' % (k + 1)] = M
def jupes(vo, D):
    if vo.o.get('tt') and vo.id in ('nomade',): return
    a, b = vo.R[0], vo.R[1]; x1, x0 = a[0] - vo.ra[0] - .035, b[0] + vo.ra[1] + .035; m = (vo.fp[:, 0] > x0 + .2) & (vo.fp[:, 0] < x1 - .2) & (vo.fp[:, 2] > .5 * vo.la); yb = float(np.percentile(vo.fp[m][:, 1], .5)); X = np.linspace(x0, x1, 25); T = np.concatenate([vo.tranche(yb + q, x0 - .05, x1 + .05) for q in (.015, .03, .045)]); T = T[T[:, 2] > 0]; Z = A([T[np.abs(T[:, 0] - x) < .06][:, 2].max() if (np.abs(T[:, 0] - x) < .06).any() else np.nan for x in X]); ok = np.isfinite(Z); Z = np.interp(X, X[ok], Z[ok]); k = np.hanning(7); k /= k.sum(); Z = np.convolve(np.pad(Z, 3, 'edge'), k, 'valid'); u = np.linspace(0, 1, 25)
    for i, (out, h) in enumerate(((.022, .015), (.045, .017))):
        H = Mesh(); d = out * np.clip(np.minimum(u, 1 - u) / .10, .1, 1) ** .6 * mix(1.15, .85, u); I = np.stack([X, np.full(25, yb - .002), Z - .11], 1); O = np.stack([X, np.full(25, yb - .002), Z + d], 1); plateau(H, I, O, h, CARBON)
        if i == 0: L = O + A(0, h * .55, -.010); H.tube(L[2:-2], .0035, 6, ACCENT)
        else:
            L = np.stack([O - A(0, 0, .004), O + A(0, .030, .002)], 0); g = np.clip(np.minimum(u, 1 - u) / .08, 0, 1); L[1, :, 1] = O[:, 1] + .008 + .026 * g; H.grid(L, CARBON); H.grid(L, CARBON, True)
            z = float(O[3][2]); plaque_v(H, ([(x0 + .02, yb), (x0 + .20, yb), (x0 + .15, yb + .055), (x0 + .05, yb + .12), (x0 + .015, yb + .11)], z), .008, CARBON)
        oriente(H, 0); M = Mesh(); M.join(H).join(H, True); D['jupe%d' % (i + 1)] = M
def elargisseurs(vo, D):
    if vo.id in ('nomade', 'titan', 'kairos', 'neon86', 'livreur'): return # déjà élargies
    M = Mesh(); lon = []
    for w, ra in zip(vo.R, vo.ra):
        a = np.radians(np.linspace(-20, 200, 40)); Rk = np.maximum(ra + A([.078, .060, .040, .018, .002, -.006, -.004]), w[3] + .020); ou = A([-.003, .010, .026, .036, .034, .024, -.030]); base = np.stack([w[0] + (ra + .050) * np.cos(a), w[1] + (ra + .050) * np.sin(a)], 1); ymin = float(np.percentile(vo.fp[(np.abs(vo.fp[:, 0] - w[0]) < ra + .15) & (vo.fp[:, 2] > .5)][:, 1], 1)); ok = base[:, 1] > ymin + .035; a = a[ok]; n = len(a); t = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 7., 0, 1) ** .7
        G = np.zeros((n, 7, 3))
        for j in range(7):
            r = np.maximum(Rk[j], ra + .010) if j < 4 else ra + .012; p = np.stack([w[0] + r * np.cos(a), w[1] + r * np.sin(a)], 1); z = vo.sd.at(p)[0][:, 2]; k = np.hanning(7); k /= k.sum(); z = np.convolve(np.pad(z, 3, 'edge'), k, 'valid'); G[:, j] = np.stack([w[0] + Rk[j] * np.cos(a), w[1] + Rk[j] * np.sin(a), z + ou[j] * (t if ou[j] > 0 else 1) + (0 if ou[j] > 0 else 0)], 1)
        ref = G[:, :4, 2].max(1); G[:, 4:6, 2] = np.maximum(G[:, 4:6, 2], ref[:, None] - A([.002, .012])); G[:, 6, 2] = ref - .055; H = Mesh(); q = np.cross(G[n // 2 + 1, 1] - G[n // 2, 1], G[n // 2, 2] - G[n // 2, 1]); H.grid(G, PAINT, q[2] < 0)
        for i in range(3, n - 2, max(1, n // 7)): p = (G[i, 1] + G[i, 2]) / 2; nr = unit(np.cross(G[i + 1, 1] - G[i, 1], G[i, 2] - G[i, 1])); nr = nr * np.sign(nr[2]); H.lathe([(-.003, .0085), (.002, .0080), (.0045, .0055), (.0045, .0004)], p, nr, 6, METAL)
        M.join(H).join(H, True); lon.append(n)
    oriente(M, 0); D['ailes'] = M
def diffuseur(vo, D):
    if vo.o.get('tt') or vo.id == 'livreur': return
    w = vo.R[-1]; yb = fond_pc(vo, -1); xc = w[0] - vo.ra[-1] + .05; P = vo.tour(yb + .025, xc, -1, .95, 41); M = Mesh(); a = np.abs(np.linspace(-1, 1, 41)); I = hors(P, xc, -.24); O = hors(P, xc, .030 * np.clip((1.02 - a) / .25, .1, 1)); I[:, 1] = yb - .035; O[:, 1] = yb + .004; plateau(M, I, O, .012, CARBON)
    for z in np.linspace(-.46, .46, 6): xq = float(np.interp(z, P[:, 2], P[:, 0])); plaque_v(M, ([(xq + .26, yb - .040), (xq + .20, yb - .075), (xq - .020, yb - .055), (xq - .050, yb + .000), (xq - .022, yb + .004)], z), .009, CARBON)
    M.rbox((float(P[20][0]) - .012, yb + .022, 0), (.03, .022, .11), .006, TAIL); oriente(M, 0); D['diff1'] = M
def sorties(vo): # échappements d'origine, retrouvés par paquets de triangles chromés ronds à l'arrière
    T = vo.V[vo.F[np.isin(vo.m, [CHROME, METAL, HOT])]]; c = T.mean(1); c = T[(c[:, 0] < vo.xr + .32) & (c[:, 1] < .72)].reshape(-1, 3); L = []
    if not len(c): return L
    c = c[c[:, 0] < vo.xr + .32]; k = np.round(c[:, 1:] / .012).astype(int); U = {tuple(q) for q in k}
    while U:
        s = [U.pop()]; g = [s[0]]
        while s:
            y, z = s.pop()
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    q = (y + dy, z + dz)
                    if q in U: U.remove(q); s.append(q); g.append(q)
        g = A(g) * .012; lo, hi = g.min(0), g.max(0); d = hi - lo + .012; m = ((c[:, 1:] >= lo - .007) & (c[:, 1:] <= hi + .007)).all(1); x = c[m][:, 0].min()
        if .045 < d[0] < .17 and 1.55 < d[1] / d[0] < 2.9: L += [(float(x), float((lo[0] + hi[0]) / 2), float((lo[1] + hi[1]) / 2 + q * (d[1] - d[0]) / 2), float(d[0]) / 2 - .004) for q in (-1, 1)] # double sortie
        elif .045 < d[0] < .17 and .72 < d[1] / d[0] < 1.4: L.append((float(x), *map(float, (lo + hi) / 2), float(max(d)) / 2 - .004))
    return L
def echappements(vo, D):
    if vo.o['m'] == 'elec' or vo.id in ('comete', 'chronos', 'nomade', 'bucheron', 'livreur', 'atlas', 'titan'): return
    L = [q for q in sorties(vo) if q[2] > -.01]; yb = fond_pc(vo, -1); vo.ech = L
    if not L: P = vo.tour(yb + .02, vo.R[-1][0] - vo.ra[-1] + .05, -1, .95, 41); z = .46; L = [(float(np.interp(z, P[:, 2], P[:, 0])) + .02, yb - .012, z, .036)]
    for k in (1, 2):
        M = Mesh(); H = Mesh(); G = L; ec = min([np.hypot(a[1] - b[1], a[2] - b[2]) for i, a in enumerate(L) for b in L[:i]] + [2 * q[2] for q in L if q[2] > .012] + [9.]) # deux sorties voisines ne se touchent pas
        for x, y, z, r in G:
            r = max(r, .034) * (1.14 if k == 1 else 1.24) + .003; r = min(r, ec / 2.12); lg = .055 if k == 1 else .085; cen = abs(z) < .012; X = Mesh(); X.lathe([(-.09, r * .97), (.0, r), (lg - .012, r * 1.03), (lg - .003, r * 1.05), (lg, r * 1.02), (lg - .004, r * .94), (lg - .03, r * .90), (-.02, r * .86)], (x, y, z), (-1, -.03, 0), 28, CHROME if k == 1 else HOT, sharp=()); X.lathe([(-.018, r * .87), (-.018, .0005)], (x, y, z), (-1, -.03, 0), 24, RUBBER, ao=.2)
            if k == 2: [X.lathe([(q, r * 1.012 + .001), (q + .004, r * 1.012 + .0025), (q + .008, r * 1.012 + .001)], (x, y, z), (-1, -.03, 0), 28, METAL) for q in (.004, .034)]
            oriente(X, 0); M.join(X); M.join(X, True) if not cen else None
        D['echap%d' % k] = M
def prises(vo, D):
    if not vo.o.get('prise'): return
    c = vo.cap; G = c['G']; b0, xe = c['b0'], vo.o['c'][0][0]; lo = xe - b0; xm = b0 + lo * .44; M = Mesh() # bossage à bouche ouverte
    l, w = min(.52, lo * .62), .20; U, V_ = np.linspace(0, 1, 15), np.linspace(-1, 1, 15); g = np.zeros((15, 15, 3)); u, v = np.meshgrid(U, V_, indexing='ij'); x = xm - l * .5 + l * u; z = v * w * mix(.80, 1., u); h = .062 * (np.sin(np.clip(u * 1.25, 0, 1) * PI / 2)) * np.clip((1 - np.abs(v) ** 3.2), 0, 1) ** .55; g[..., 0], g[..., 1], g[..., 2] = x + .035 * (1 - np.abs(v) ** 2) * (u > .99), vo.y(x, z) - .004 + h, z; q = np.cross(g[1, 7] - g[0, 7], g[0, 8] - g[0, 7]); M.grid(g, PAINT, q[1] < 0)
    f = g[-1]; b = f.copy(); b[:, 1] = vo.y(b[:, 0], b[:, 2]) - .004; e = np.stack([f - A(.012, .009, 0) * (np.abs(V_) < .95)[:, None], b - A(.012, 0, 0)]); M.grid(e, GRILLE); M.grid(e, GRILLE, True); M.tube(f - A(.004, .003, 0), .0055, 8, PAINT); oriente(M, 0); D['prise1'] = M
    M = Mesh() # capot aéré : deux panneaux carbone à persiennes
    for s_ in (-1, 1):
        l, w = min(.40, lo * .46), .115; zc = s_ * min(.30, G[13][-1, 2] * .52); x0 = xm - l * .45; a = np.linspace(x0, x0 + l, 9); inc = .10 * s_ * -1; Z = lambda x_: zc + (x_ - x0 - l / 2) * inc
        P = np.array([[(x_, float(vo.y(x_, Z(x_) + q)) + .0035, Z(x_) + q) for q in np.linspace(-w / 2, w / 2, 5)] for x_ in a]); q = np.cross(P[1, 2] - P[0, 2], P[0, 3] - P[0, 2]); M.grid(P, CARBON, q[1] < 0); [M.bar(np.array([(x_, float(vo.y(x_, Z(x_) + q)) + .003, Z(x_) + q) for x_ in a]), .008, .008, PAINT, (0, 1, 0), .4) for q in (-w / 2, w / 2)]
        for x_ in np.linspace(x0 + .04, x0 + l - .04, 6): p = [A(x_, float(vo.y(x_, Z(x_) + q)) + .011, Z(x_) + q) for q in np.linspace(-w * .44, w * .44, 3)]; M.bar(p, .042, .005, CARBON, unit(A(.42, 1, 0)), .3); r = [q_ - A(.022, .006, 0) for q_ in p]; M.bar(r, .014, .003, GRILLE, (0, 1, 0), .3)
    oriente(M, 0); D['prise2'] = M
def rampe(vo, D): # barre de phares sur l'avant du toit
    if not vo.o.get('tt') : return
    h = vo.j['h']; x = np.arange(-1.2, 1.4, .02); z0 = .50; y = vo.y(x, np.full(len(x), .30)); top = np.nanmax(vo.sd.o) if 0 else y.max(); ok = y > top - .09; xa = float(x[ok].max()) - .06; M = Mesh(); yy = float(min(vo.y(xa, 0.), vo.y(xa, z0))) ; Yc = float(vo.y(xa, 0.)) + .062
    M.rbox((xa, Yc, 0), (.075, .075, z0 * 2), .018, PLASTIC); M.rbox((xa + .036, Yc, 0), (.010, .056, z0 * 1.92), .004, LAMP); [M.rbox((xa + .040, Yc, z), (.010, .066, .010), .003, PLASTIC) for z in np.linspace(-z0 * .96, z0 * .96, 9)]
    for s_ in (-1, 1): ys = float(vo.y(xa - .02, s_ * (z0 - .06))); M.bar([(xa - .02, ys - .006, s_ * (z0 - .06)), (xa - .02, Yc - .01, s_ * (z0 - .06))], .050, .010, METAL, (0, 0, 1), .3); M.rbox((xa - .02, ys + .003, s_ * (z0 - .06)), (.09, .012, .07), .005, RUBBER)
    [M.rbox((xa - .044, Yc, z), (.016, .060, .012), .003, METAL) for z in np.linspace(-z0 * .9, z0 * .9, 13)]; oriente(M, 0); D['toit1'] = M
# ---------- 7. contrôle et écriture
def controle(vo, D):
    pts = vo.V[vo.F].mean(1); cell = .03; H = {tuple(q) for q in np.round(np.concatenate([vo.V, pts]) / cell).astype(int)}; e = []
    for k, M in D.items():
        v = np.concatenate(M.V)
        if not np.isfinite(v).all() or not np.isfinite(np.concatenate(M.N)).all(): e.append('%s : valeurs invalides' % k)
        if k[:4] in ('lame', 'jupe', 'diff', 'echa', 'aile', 'ail1', 'ail2', 'ail3', 'pris', 'toit'):
            q = np.round(v / cell).astype(int); pres = sum(any((a + i, b + j, c + l) in H for i in (-1, 0, 1) for j in (-1, 0, 1) for l in (-1, 0, 1)) for a, b, c in q[::max(1, len(q) // 400)])
            if pres < 3: e.append('%s flotte' % k)
            if v[:, 1].min() < .065 - (0 if not vo.o.get('tt') else -.1): e.append('%s trop bas : %.3f' % (k, v[:, 1].min()))
            for w in vo.R: # jamais dans la roue, même braquée
                d = v - A(w[0], w[1], w[2]); d[:, 2] = np.abs(v[:, 2]) - w[2]; m = (np.hypot(d[:, 0], d[:, 1]) < w[3] + .012) & (np.abs(d[:, 2]) < w[4] / 2 + .01)
                if m.any(): e.append('%s touche une roue (%d points)' % (k, m.sum()))
            if np.abs(v[:, 2]).max() > vo.la + .125: e.append('%s trop large : %.2f' % (k, np.abs(v[:, 2]).max()))
    return e
def faire(id):
    t = time.time(); vo = Voiture(id); D = {}; capot(vo, D); baie(vo, D); moteur_visible(vo, D, 'autour'); pare_chocs(vo, D); e = []
    for f in (ailerons, lames, jupes, elargisseurs, diffuseur, echappements, prises, rampe):
        try: f(vo, D)
        except Exception as x: import traceback; e.append('%s : %s ligne %s' % (f.__name__, x, [q.lineno for q in traceback.extract_tb(x.__traceback__)][1:]))
    e += controle(vo, D); souder(D); n = save('a_' + id, D); T = {k: sum(len(f) for f in m.F) for k, m in D.items()}; c = vo.cap
    G = c['G']; h = G[0][G.shape[1] // 2]; r = lambda q: round(float(q), 4)
    f = dict(cp=[[r(b), r(-a), r(d)] for a, b, d in c['pl']], cy=[r(c['ya']), r(-c['yb'])], cb=[r(-c['b0']), r(-c['b1'])], cs=c['sg'], ch=[r(G[0][:, 1].min() - .01), r(-c['b0'])], av=[r(-vo.pc['av'][0]), r(vo.pc['av'][1])], ar=[r(-vo.pc['ar'][0]), r(vo.pc['ar'][1])], mo=vo.mo, p=[k for k in D if k[:3] in ('ail', 'lam', 'jup', 'dif', 'ech', 'pri', 'toi')])
    if vo.o.get('tt'): f['tt'] = 1
    print('%-9s %6d triangles, %.0f s | arches %s | %s%s' % (id, n, time.time() - t, [round(x, 3) for x in vo.ra], ' '.join('%s %d' % q for q in T.items()), ''.join('\n   CONTROLE ' + x for x in e)), flush=True); return id, f
if __name__ == '__main__':
    from multiprocessing import Pool
    ids = [a for a in sys.argv[1:] if a in F] or list(F)
    charger_moteurs()
    with Pool(min(6, len(ids)), charger_moteurs, (False,)) as P: R = P.map(faire, ids, 1)
    J = json.load(open(JS, encoding='utf8')) if os.path.exists(JS) else {}; J.update(dict(R)); open(JS, 'w', encoding='utf8', newline='\n').write(json.dumps(J, ensure_ascii=False, separators=(',', ':')).replace('},"', '},\n"') + '\n')
