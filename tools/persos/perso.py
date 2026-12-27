# Personnages : corps et vêtements en champs de distance, extraction de surface, poids de squelette. Repère Godot : x droite, y haut, avant = -z.
# python tools/persos/perso.py [noms]  → game/assets/models/p_<nom>[_1].vprs
import sys, struct, os, time, numpy as np
A = lambda *v: np.array(v[0] if len(v) == 1 else v, float)
SKIN, TOP, PANT, SHOE, SOLE, HAIR, EYE, FUR, PINK, METAL, ACC, TEETH, WHISK, GLOVE, LENS = range(15)
BN = ['hanches', 'dos', 'torse', 'cou', 'tete', 'brasG', 'avG', 'mainG', 'brasD', 'avD', 'mainD', 'cuisG', 'tibG', 'piedG', 'cuisD', 'tibD', 'piedD', 'q0', 'q1', 'q2', 'q3', 'q4', 'q5']
PAR = [-1, 0, 1, 2, 3, 2, 5, 6, 2, 8, 9, 0, 11, 12, 0, 14, 15, 0, 17, 18, 19, 20, 21]
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
def rx(a): c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def cone(a, b, ra, rb): # cône arrondi
    a, b = A(a), A(b); d = b - a; L2 = d @ d
    def f(P): q = P - a; t = np.clip(q @ d / L2, 0, 1); return np.linalg.norm(q - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
    f.bb = (np.minimum(a - ra, b - rb), np.maximum(a + ra, b + rb)); return f
def ell(c, r, R=None):
    c, r = A(c), A(r)
    def f(P): q = P - c; q = q @ R if R is not None else q; k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / (r * r), axis=-1); return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -r.min())
    m = r.max() if R is not None else r; f.bb = (c - m, c + m); return f
def box(c, s, r, R=None):
    c, s = A(c), A(s) / 2 - r
    def f(P): q = P - c; q = np.abs(q @ R if R is not None else q) - s; return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    m = np.linalg.norm(s) + r; f.bb = (c - m, c + m); return f
def su(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def ss(a, b, k): return -su(-a, b, k) # a privé de b
def U(k, *F):
    def f(P):
        d = F[0](P)
        for g in F[1:]: d = su(d, g(P), k)
        return d
    f.bb = (np.min([g.bb[0] for g in F], 0), np.max([g.bb[1] for g in F], 0)); return f
def M(f, *op): # op : (fonction(d,P)->d)
    def g(P):
        d = f(P)
        for o in op: d = o(d, P)
        return d
    g.bb = f.bb; return g
def sym(f): g = lambda P: f(np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1)); b = f.bb; m = max(abs(b[0][0]), abs(b[1][0])); g.bb = (A(-m, b[0][1], b[0][2]), A(m, b[1][1], b[1][2])); return g
def bruit(P, f, s=0.): x, y, z = P[..., 0] * f, P[..., 1] * f, P[..., 2] * f; return (np.sin(x * 1.0 + 1.7 * np.sin(y * .9 + s)) + np.sin(y * 1.1 + 1.9 * np.sin(z * 1.2 + s * 2)) + np.sin(z * 1.3 + 1.6 * np.sin(x * .8 - s))) / 3
class Corps:
    def __init__(s, J): s.J = np.array(J, float); s.g = []
    def add(s, f, mat, h, bones, pad=.02, ao=1., cut=None, bras=None): # extraction (surface nets)
        lo, hi = f.bb[0] - pad - 2 * h, f.bb[1] + pad + 2 * h; n = np.maximum(np.ceil((hi - lo) / h).astype(int) + 1, 4); ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]; P = np.stack(np.meshgrid(*ax, indexing='ij'), -1); D = f(P).astype(np.float64); S = D < 0; c = S[:-1, :-1, :-1].astype(int)
        for d in ((1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (1, 0, 1), (0, 1, 1), (1, 1, 1)): c += S[d[0]:n[0] - 1 + d[0], d[1]:n[1] - 1 + d[1], d[2]:n[2] - 1 + d[2]]
        act = (c > 0) & (c < 8); I = np.argwhere(act); idx = -np.ones(act.shape, int); idx[act] = np.arange(len(I)); acc = np.zeros((len(I), 3)); cnt = np.zeros(len(I)); O = [(0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
        for a, b in ((0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)):
            pa, pb = I + O[a], I + O[b]; da, db = D[tuple(pa.T)], D[tuple(pb.T)]; m = (da < 0) != (db < 0); t = np.where(m, da / np.where(m, da - db, 1), 0)[:, None]; acc += np.where(m[:, None], pa + t * (pb - pa), 0); cnt += m
        V = lo + acc / cnt[:, None] * h; F = []
        for d in range(3):
            e, u, w = np.eye(3, dtype=int)[d], np.eye(3, dtype=int)[(d + 1) % 3], np.eye(3, dtype=int)[(d + 2) % 3]; sl = [slice(1, -1)] * 3; sl[d] = slice(0, -1); A0 = S[tuple(sl)]; sl2 = list(sl); sl2[d] = slice(1, None); B0 = S[tuple(sl2)]; q = np.argwhere(A0 != B0); off = np.ones(3, int); off[d] = 0; q = q + off; s0 = S[tuple(q.T)]; k = [idx[tuple((q - x).T)] for x in (u * 0, u, u + w, w)]; Q = np.stack(k, 1); ok = (Q >= 0).all(1); Q, s0 = Q[ok], s0[ok]; F += [np.where(s0[:, None], Q[:, [0, 1, 2]], Q[:, [0, 2, 1]]), np.where(s0[:, None], Q[:, [0, 2, 3]], Q[:, [0, 3, 2]])]
        F = np.concatenate(F); e = h * .5
        def grad(V): return np.stack([f(V + d) - f(V - d) for d in np.eye(3) * e], -1)
        for _ in range(2): g = grad(V); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); V = V - g * np.clip(f(V), -h * .6, h * .6)[:, None]
        N = grad(V); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F if (fn * N[F[:, 0]]).sum() < 0 else F[:, [0, 2, 1]] # Godot : sens horaire
        if cut is not None: keep = cut(V); F = F[keep[F].all(1)]
        s.push(V, N, F, mat, bones, ao, None if bras is None else np.clip(bras[0](V) - .010, 0, 1) * np.clip((bras[1] - V[:, 1]) / .16, 0, 1) * 6.); return len(F)
    def push(s, V, N, F, mat, bones, ao=1., W=None): # W : éloignement ajouté aux os des bras
        J = s.J; B = [BN.index(b) for b in bones]; d = []
        for b in B:
            ch = [k for k in range(len(J)) if PAR[k] == b and k < len(J)]; a = J[b]; ends = [J[k] for k in ch] or [a + {'tete': A(0, .16, 0), 'mainG': A(-.01, -.12, 0), 'mainD': A(.01, -.12, 0), 'piedG': A(0, -.03, -.16), 'piedD': A(0, -.03, -.16)}.get(BN[b], (a - J[PAR[b]]) * .8)]; q = []
            for e in ends: u = e - a; t = np.clip((V - a) @ u / max(u @ u, 1e-9), 0, 1); q.append(np.linalg.norm(V - a - t[:, None] * u, axis=1))
            d.append(np.min(q, 0) + (W if W is not None and BN[b][:2] in ('br', 'av', 'ma') else .022 if W is not None and BN[b][:4] == 'cuis' else 0))
        d = np.stack(d, 1); w = 1 / (d + (.012 if 'q3' not in bones else .055)) ** (5 if 'q3' not in bones else 4); # queue : flexion douce
        o = np.argsort(-w, 1)[:, :4]; w = np.take_along_axis(w, o, 1); w /= w.sum(1, keepdims=True); bi = np.array(B)[o]
        if bi.shape[1] < 4: z = 4 - bi.shape[1]; bi, w = np.pad(bi, ((0, 0), (0, z))), np.pad(w, ((0, 0), (0, z)))
        s.g.append((V, N, F, np.full(len(V), mat), bi, w, np.broadcast_to(np.asarray(ao, float), (len(V),))))
    def tube(s, P, r, mat, bones, k=5): # fil (moustaches)
        P = A(P); r = np.broadcast_to(np.asarray(r, float), (len(P),)); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); up = np.cross(T, A(0, 1, .01)); up /= np.linalg.norm(up, axis=1, keepdims=True); bi = np.cross(T, up); a = np.arange(k) * 2 * np.pi / k; N = up[:, None] * np.cos(a)[None, :, None] + bi[:, None] * np.sin(a)[None, :, None]; V = P[:, None] + N * r[:, None, None]; F = []
        for i in range(len(P) - 1):
            for j in range(k): p, q = i * k + j, i * k + (j + 1) % k; F += [[p, q, p + k], [q, q + k, p + k]]
        F = np.array(F); V, N = V.reshape(-1, 3), N.reshape(-1, 3); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F if (fn * N[F[:, 0]]).sum() < 0 else F[:, [0, 2, 1]]; s.push(V, N, F, mat, bones)
    def save(s, name, sel=None, nm='corps'):
        out = []
        for lab, mats in (sel or {nm: None}).items():
            g = [q for q in s.g if mats is None or int(q[3][0]) in mats]
            if not g: continue
            o = 0; F = []
            for q in g: F.append(q[2] + o); o += len(q[0])
            V, N, F, Mt, B, W, AO = np.concatenate([q[0] for q in g]), np.concatenate([q[1] for q in g]), np.concatenate(F), np.concatenate([q[3] for q in g]), np.concatenate([q[4] for q in g]), np.concatenate([q[5] for q in g]), np.concatenate([q[6] for q in g]); use = np.zeros(len(V), bool); use[F.ravel()] = 1; mp = np.cumsum(use) - 1; V, N, Mt, B, W, AO, F = V[use], N[use], Mt[use], B[use], W[use], AO[use], mp[F]
            C = np.stack([np.clip(AO, 0, 1) * 255, V[:, 1] * 0, V[:, 1] * 0, Mt * 8 + 4], 1).astype(np.uint8); w = np.round(W * 255).astype(int); w[:, 0] += 255 - w.sum(1); out.append((lab, V, N, C, B, w, F))
        J = s.J; b = b'VPRS' + struct.pack('<I', len(J)) + b''.join(struct.pack('<i3f', PAR[i], *J[i]) for i in range(len(J))) + struct.pack('<I', len(out))
        for lab, V, N, C, B, w, F in out: b += lab.encode().ljust(32, b'\0') + struct.pack('<II', len(V), F.size) + V.astype('<f4').tobytes() + N.astype('<f4').tobytes() + C.tobytes() + B.astype(np.uint8).tobytes() + w.astype(np.uint8).tobytes() + F.astype('<u4').tobytes()
        p = 'game/assets/models/p_%s.vprs' % name; open(p, 'wb').write(b); return sum(len(q[6]) for q in out)
SP, BD, BG, JD, JG = ['hanches', 'dos', 'torse', 'cou'], ['brasD', 'avD', 'mainD'], ['brasG', 'avG', 'mainG'], ['cuisD', 'tibD', 'piedD'], ['cuisG', 'tibG', 'piedG']
def squelette(T, sh=.175, hip=.092, el=(.055, -.27, .01), wr=(.030, -.245, -.035), queue=None): # T : hauteurs hanches, dos, torse, cou, tête, épaule, genou, cheville
    J = [(0, T[0], 0), (0, T[1], .01), (0, T[2], .015), (0, T[3], .02), (0, T[4], .0)]
    for s in (-1, 1): a = A(s * sh, T[5], .02); b = a + A(s * el[0], el[1], el[2]); c = b + A(s * wr[0], wr[1], wr[2]); J += [a, b, c]
    for s in (-1, 1): J += [(s * hip, T[0] - .03, 0), (s * (hip + .010), T[6], -.012), (s * (hip + .016), T[7], .022)]
    return J + (queue or [])
def main_(C, h, w, s, gl): # main ouverte détendue, 4 doigts et pouce
    x, y, z = w; F = [ell((x + s * .004, y - .045, z - .004), (.018, .048, .036))]
    for i, (dz, l) in enumerate(((-.026, .062), (-.009, .072), (.009, .068), (.025, .052))): a = A(x + s * .004, y - .078, z + dz); b = a + A(-s * .004, -l * .55, -.004); F += [cone(a, b, .0085, .0080), cone(b, b + A(-s * .013, -l * .48, -.006), .0080, .0066)]
    F += [cone((x + s * .002, y - .022, z - .030), (x - s * .006, y - .062, z - .056), .0115, .0085)]; C.add(U(.012, *F), gl, h * .5, ['mainD' if s > 0 else 'mainG'])
def chaussure(C, h, a, s, mat=SHOE): x, y, z = a; f = U(.03, ell((x, y - .010, z + .012), (.043, .062, .055)), ell((x + s * .002, y - .036, z - .075), (.044, .040, .095)), ell((x + s * .003, y - .046, z - .135), (.042, .028, .050))); pl = lambda d, P: np.maximum(d, (y - .062) - P[..., 1]); b = ['piedD' if s > 0 else 'piedG']; C.add(M(f, pl), mat, h, b); so = lambda d, P: np.maximum(np.maximum(d - .007, P[..., 1] - (y - .056)), (y - .083) - P[..., 1]); C.add(M(U(.03, ell((x, y - .06, z + .012), (.043, .06, .056)), ell((x + s * .002, y - .06, z - .085), (.046, .06, .098))), so), SOLE, h * .8, b)
def plis(a, f, s=0., y0=None, dy=.1): # plis de tissu, plus marqués près d'une hauteur donnée
    return lambda d, P: d + a * bruit(P * A(1, 1.7, 1), f, s) * (1 if y0 is None else (.35 + sum(np.exp(-((P[..., 1] - y) / dy) ** 2) for y in y0)))
def gros(f, e): # épaissit une forme
    g = lambda P: f(P) - e
    g.bb = (f.bb[0] - e, f.bb[1] + e); return g
def ech(f, c, k): # agrandit une forme autour d'un point
    g = lambda P: f(c + (P - c) / k) * k; g.bb = (c + (f.bb[0] - c) * k, c + (f.bb[1] - c) * k); return g
def humain(nom, h, femme=False, cheveux=0, manteau=False, casq=False, capuche=False):
    k = .94 if femme else 1.; T = [.97 * k, 1.09 * k, 1.28 * k, 1.485 * k, 1.555 * k, 1.435 * k, .51 * k, .088]; sh = .150 if femme else .172; C = Corps(squelette(T, sh, .088 if not femme else .086)); J = C.J; hy = T[4] + .098; g = 1. if not femme else .87
    P = sym(U(.05, cone(J[14] + A(0, .02, 0), J[15], .086 * (1.02 if femme else 1), .058), cone(J[15], J[16] + A(0, .025, 0), .058, .054 if not femme else .044), ell((.045, T[0] + .01, .012), (.090 if not femme else .096, .105, .094 if not femme else .104)))); C.add(M(P, plis(.004, 38, 1., (T[6], .16), .09), lambda d, P: np.maximum(d, P[..., 1] - T[0] - .05), lambda d, P: np.maximum(d, .072 - P[..., 1])), PANT, h, ['hanches', 'dos'] + JD + JG)
    bas = T[0] - .075; ourlet = T[0] - .40; lar = 1.0 if not manteau else 1.03
    t = [ell((0, T[2] + .02, .012), (.146 * g, .165, .102 * g)), ell((0, T[1] + .02, .006), ((.147 if not femme else .134) * g, .17, .104 * g)), ell((0, T[0] + .0, .010), (.150 * (1. if not manteau else .96), .14, .122)), cone((-.09, T[5] + .004, .018), (.09, T[5] + .004, .018), .058 * g, .058 * g), sym(cone((.036, T[3] + .006, .026), (sh - .03, T[5] + .028, .022), .040, .034))] + [gros(P, .011)] + ([ell((.058, T[2] + .010, -.058), (.052, .054, .046)), ell((-.058, T[2] + .010, -.058), (.052, .054, .046))] if femme else [])
    nu = nom in ('homme2', 'femme'); ep, co = J[8] + A(-.012, -.004, 0), J[9]; f_ = .62 if nu else .50; ar = [cone(ep, ep + (co - ep) * f_, .054 * g, .050 * g)]; C.add(M(U(.045, *t, sym(ar[0])), plis(.0035, 34, 3., (T[1], T[1] - .07), .10), lambda d, P: np.maximum(d, bas - P[..., 1] - .003 * np.sin(P[..., 0] * 40)), lambda d, P: ss(d, np.linalg.norm((P - A(0, T[3] + .058, .006)) / A(1, 1.35, 1), axis=-1) - .064, .010)), TOP, h, SP + ['brasD', 'brasG', 'cuisD', 'cuisG'], bras=(sym(ar[0]), T[2] + .02))
    rb = (.0405, .0385, .0300) if nu else (.0490, .0455, .0385)
    for s_ in (-1, 1): m_ = A(s_, 1, 1); C.add(M(U(.02, cone((ep + (co - ep) * .34) * m_, co * m_, rb[0] * g, rb[1] * g), cone(co * m_, (J[10] + A(0, .012 if nu else .02, 0)) * m_, rb[1] * g, rb[2] * g)), (lambda d, P: d) if nu else plis(.0030, 36, 5., (J[9][1],), .10)), SKIN if nu else TOP, h, ['brasD', 'avD', 'mainD'] if s_ > 0 else ['brasG', 'avG', 'mainG'])
    if manteau: C.add(M(U(.045, ell((0, T[0] + .0, .010), (.150 * lar + .005, .150, .122 * lar + .005)), cone((0, T[0], .012), (0, ourlet, .012), .153, .176)), plis(.0045, 26, 3.), lambda d, P: np.maximum(d, ourlet - P[..., 1] - .003 * np.sin(P[..., 0] * 40)), lambda d, P: np.maximum(d, P[..., 1] - T[0] - .060)), TOP, h, ['hanches', 'dos', 'cuisD', 'cuisG'])
    if capuche: hd = lambda P: np.hypot(np.hypot(P[..., 0] * .92, (P[..., 2] - .03) * 1.05) - .078, (P[..., 1] - T[3] - .012 - (P[..., 2] - .03) * .30) * .62) - .026; hd.bb = (A(-.15, T[3] - .10, -.12), A(.15, T[3] + .11, .17)); C.add(M(hd, plis(.004, 40, 2.)), TOP, h * .9, ['cou', 'torse'])
    c = A(0, hy, -.004); H = U(.030, ell(c + A(0, .030, .014), (.0735, .089, .093)), ell(c + A(0, -.020, -.030), (.0605, .084, .0605)), ell(c + A(0, -.066, -.034), (.047 if not femme else .042, .038, .048))); chin = ell(c + A(0, -.095, -.066), (.017, .013, .015)); cou = cone((0, T[3] - .03, .026), (0, T[4] + .035, .012), .054 * g, .049 * g)
    nez = U(.010, cone(c + A(0, .012, -.0885), c + A(0, -.026, -.1035), .0058, .0088), sym(ell(c + A(.0088, -.0295, -.0935), (.0065, .0058, .0085)))); le = U(.004, ell(c + A(0, -.0570, -.0885), (.0205, .0036, .0060)), ell(c + A(0, -.0648, -.0875), (.0170, .0046, .0068))); arc = sym(cone(c + A(.012, .0245, -.0815), c + A(.046, .0215, -.0660), .0095, .0080)); jo = sym(ell(c + A(.041, -.014, -.0560), (.019, .014, .021))); ore = sym(ell(c + A(.0745, -.002, .012), (.0085, .029, .0165), rz(-.20) @ ry(.32))); orb = sym(ell(c + A(.031, .0055, -.0955), (.0165, .0090, .0120))); pau = sym(ell(c + A(.031, .0040, -.0745), (.0132, .0100, .0118)))
    C.add(M(U(.026, H, arc, jo, chin), lambda d, P: su(d, cou(P), .020), lambda d, P: ss(d, orb(P), .014), lambda d, P: su(d, pau(P), .005), lambda d, P: su(d, nez(P), .010), lambda d, P: su(d, le(P), .007), lambda d, P: su(d, ore(P), .010)), SKIN, h * (.46 if h < .02 else .62), ['cou', 'tete']); [main_(C, h, J[10 if s > 0 else 7], s, SKIN) for s in (-1, 1)]; [chaussure(C, h, J[16 if s > 0 else 13], s) for s in (-1, 1)]
    if cheveux >= 0:
        fr = ell(c + A(0, -.022, -.088), (.0635, .086, .072)); cot = lambda P: np.where(P[..., 2] < .020, (c[1] - .012) - P[..., 1], (c[1] - .052) - P[..., 1])
        if cheveux == 0: b = [ell(c + A(0, .037, .015), (.0785, .0925, .0975))]
        elif cheveux == 1: b = [ell(c + A(0, .036, .016), (.081, .096, .099)), ell(c + A(0, -.03, .050), (.078, .13, .050)), sym(cone(c + A(.070, -.005, .012), c + A(.064, -.15, .018), .020, .015))]
        else: b = [ell(c + A(0, .036, .015), (.078, .0925, .0965)), ell(c + A(0, .062, .108), (.040, .040, .040))]
        C.add(M(U(.02, *b), lambda d, P: ss(d, fr(P), .012), (lambda d, P: np.maximum(d, cot(P))) if cheveux != 1 else (lambda d, P: d), lambda d, P: d + (.0032 if cheveux else .0042) * bruit(P * A(1.3, .5 if cheveux else 1., 1.3), 95 if cheveux else 120, 2.)), HAIR, h * .6, ['tete', 'cou'])
    if casq: b = U(.01, ell(c + A(0, .040, .014), (.0815, .096, .100)), ell(c + A(0, .046, -.105), (.060, .008, .056))); C.add(M(b, lambda d, P: np.maximum(d, (c[1] + .034) - P[..., 1])), ACC, h * .6, ['tete'])
    return C
KR = 1.16 # agrandissement de la tête de Rato
def rato_tete(y):
    c = A(0, y, 0); tet = U(.045, ell(c + A(0, .012, .012), (.078, .074, .092)), cone(c + A(0, -.004, -.05), c + A(0, -.036, -.196), .062, .0235), sym(ell(c + A(.034, -.026, -.070), (.036, .036, .052)))); mach = cone(c + A(0, -.052, -.055), c + A(0, -.062, -.158), .030, .0125); mus = sym(ell(c + A(.0145, -.040, -.186), (.0175, .0165, .025))); arc = sym(cone(c + A(.030, .040, -.074), c + A(.062, .030, -.040), .012, .010)); orb = sym(ell(c + A(.050, .015, -.074), (.0195, .0185, .0195))); bou = lambda P: np.abs(P[..., 1] - (c[1] - .056 + (P[..., 2] + .10) * -.10)) - .0014
    return c, M(U(.014, tet, mus, arc), lambda d, P: su(d, mach(P), .010), lambda d, P: ss(d, orb(P), .006), lambda d, P: np.where(P[..., 2] < -.075, ss(d, bou(P), .004), d), lambda d, P: d + .0012 * bruit(P * A(1, 1, .5), 160, 1.))
def rato(h):
    q = [(0, .90, .095), (0, .78, .22), (0, .62, .345), (0, .47, .49), (0, .385, .67), (0, .40, .86)]; T = [.92, 1.03, 1.20, 1.375, 1.435, 1.335, .49, .088]; C = Corps(squelette(T, .166, .090, queue=q)); J = C.J
    P = sym(U(.05, cone(J[14] + A(0, .02, 0), J[15], .090, .062), cone(J[15], J[16] + A(0, .03, 0), .062, .054), ell((.045, T[0] + .0, .012), (.094, .105, .100)))); C.add(M(P, plis(.0048, 36, 1., (T[6], .17), .09), lambda d, P: np.maximum(d, P[..., 1] - T[0] - .03), lambda d, P: np.maximum(d, .074 - P[..., 1])), PANT, h, ['hanches', 'dos'] + JD + JG)
    bas = T[0] - .070; t = [ell((0, T[2] + .01, .012), (.160, .165, .120)), ell((0, T[1] + .0, .004), (.158, .15, .124)), ell((0, T[0] + .03, .010), (.158, .10, .128)), cone((-.09, T[5] - .002, .018), (.09, T[5] - .002, .018), .064, .064), sym(cone((.040, T[3] + .0, .026), (.140, T[5] + .024, .022), .042, .038))]; ep, co = J[8] + A(-.012, -.004, 0), J[9]; ar = [cone(ep, ep + (co - ep) * .50, .063, .0605)]; t.append(gros(P, .012))
    C.add(M(U(.05, *t, sym(ar[0])), plis(.0050, 32, 5., (T[1] - .03, T[1] - .10, T[1] + .02), .09), lambda d, P: np.maximum(d, bas + .046 - P[..., 1]), lambda d, P: ss(d, np.linalg.norm((P - A(0, T[3] + .060, .006)) / A(1, 1.25, 1.02), axis=-1) - .072, .012)), TOP, h, SP + ['brasD', 'brasG', 'cuisD', 'cuisG'], bras=(sym(ar[0]), T[2] + .02))
    for s_ in (-1, 1): m_ = A(s_, 1, 1); C.add(M(U(.03, cone((ep + (co - ep) * .32) * m_, co * m_, .0600, .058), cone(co * m_, (J[10] + A(0, .045, 0)) * m_, .058, .052)), plis(.0052, 32, 5., (co[1] - .02, J[10][1] + .08), .07)), TOP, h, ['brasD', 'avD', 'mainD'] if s_ > 0 else ['brasG', 'avG', 'mainG'])
    hem = U(.03, ell((0, bas + .025, .010), (.153, .30, .124)), gros(P, .0165)); C.add(M(hem, lambda d, P: np.maximum(np.maximum(d, bas - P[..., 1]), P[..., 1] - bas - .055)), ACC, h, ['hanches', 'dos']); col = lambda P: np.hypot(np.hypot(P[..., 0], (P[..., 2] - .010 + (P[..., 1] - T[3]) * .25) * .95) - (.083 - (P[..., 1] - T[3]) * .10), np.maximum(np.abs(P[..., 1] - T[3] - .020) - .022, 0)) - .0085; col.bb = (A(-.12, T[3] - .06, -.13), A(.12, T[3] + .09, .13)); C.add(M(col, lambda d, P: np.maximum(d, -(P[..., 2] + .088 - np.maximum(P[..., 1] - T[3], 0) * .5) + np.maximum(np.abs(P[..., 0]) - .010, 0) * -9.)), ACC, h * .55, ['cou', 'torse'])
    [C.add(cone(J[10 if s > 0 else 7] + A(0, .052, .003), J[10 if s > 0 else 7] + A(0, .018, 0), .0475, .0430), ACC, h * .8, ['avD', 'mainD'] if s > 0 else ['avG', 'mainG']) for s in (-1, 1)]
    y = T[4] + .080; c, tt = rato_tete(y); X = lambda f: ech(f, c, KR); cou = cone((0, T[3] - .04, .022), c + A(0, -.02, .022), .068, .070); C.add(M(X(tt), lambda d, P: su(d, cou(P), .03)), FUR, h * .6, ['cou', 'tete']); C.add(X(sym(ell(c + A(.0470, .015, -.0718), (.0182, .0182, .0182)))), EYE, h * .38, ['tete']); C.add(X(U(.004, ell(c + A(0, -.028, -.2145), (.0125, .0095, .010)), sym(ell(c + A(.0070, -.031, -.2125), (.0065, .0065, .0085))))), PINK, h * .32, ['tete'])
    R = ry(-.55) @ rz(-.42) @ rx(-.10); ec = c + A(.086, .086, .030); e = ell(ec, (.054, .062, .0095), R); ein = ell(ec + R @ A(0, .002, -.0095), (.045, .052, .0095), R); C.add(X(M(sym(U(.012, e, cone(c + A(.052, .046, .026), ec + A(-.02, -.03, 0), .022, .016))), lambda d, P: ss(d, sym(ein)(P), .003))), FUR, h * .5, ['tete'], ao=1.); C.add(X(sym(ell(ec + R @ A(0, .001, -.0015), (.0465, .0535, .0045), R))), PINK, h * .5, ['tete']); [C.add(X(box(c + A(s * .0045, -.061, -.187), (.0078, .020, .0040), .0015, rx(.18))), TEETH, h * .28, ['tete']) for s in (-1, 1)]
    r = np.random.default_rng(4)
    for s in (-1, 1):
        for i in range(9): a = c + A(s * .022, -.036 - .007 * (i % 3), -.188 + .010 * (i // 3)) * KR; d = unit(A(s * 1., .28 - .22 * (i % 3) + r.uniform(-.05, .05), -.10 + .22 * (i // 3))); L = r.uniform(.095, .14); t_ = np.linspace(0, 1, 7)[:, None]; C.tube(a + d * L * t_ + A(0, -.025, .02) * t_ ** 2, np.linspace(.00055, .00015, 7), WHISK, ['tete'], 3)
    K = A((0, .97, .0), (0, .93, .05), *q, (0, .47, 1.03), (0, .58, 1.18)); cr = lambda i, t: .5 * (2 * K[i] + (K[i + 1] - K[i - 1]) * t + (2 * K[i - 1] - 5 * K[i] + 4 * K[i + 1] - K[i + 2]) * t * t + (3 * K[i] - K[i - 1] - 3 * K[i + 1] + K[i + 2]) * t ** 3); W_ = [cr(i, k / 6) for i in range(1, len(K) - 2) for k in range(6)] + [K[-2]]; nq = len(W_) - 1; ry_ = lambda i: .0052 + .0190 * (1 - i / nq) ** 1.15; an = lambda d, P: d + .0007 * np.sin((P[..., 2] * 1. - P[..., 1] * .75) * 420); C.add(M(U(.010, *[cone(W_[i], W_[i + 1], ry_(i), ry_(i + 1)) for i in range(nq)]), an), PINK, h * .55, ['hanches', 'q0', 'q1', 'q2', 'q3', 'q4', 'q5'])
    [main_(C, h, J[10 if s > 0 else 7], s, GLOVE) for s in (-1, 1)]; [chaussure(C, h, J[16 if s > 0 else 13], s) for s in (-1, 1)]; return C
def acc(nom, h): # accessoires de Rato, portés par l'os de la tête
    T4 = 1.435; C = Corps(rato(.06).J); c, tt = rato_tete(T4 + .080); X = lambda f: ech(f, c, KR); trou = sym(ell(c + A(.086, .086, .030), (.062, .072, .030), ry(-.55) @ rz(-.42))); b = ['tete']
    if nom == 'casquette': f = U(.012, ell(c + A(0, .030, .006), (.0835, .0755, .098)), ell(c + A(0, .040, -.105), (.060, .0075, .062), rx(.10))); C.add(X(M(f, lambda d, P: np.maximum(d, (c[1] + .036 + (P[..., 2]) * .06) - P[..., 1]), lambda d, P: ss(d, trou(P) - .004, .004))), ACC, h, b)
    if nom == 'lunettes':
        for s in (-1, 1): L_ = ell(c + A(s * .049, .017, -.094), (.026, .021, .0055), ry(-s * .62)); C.add(X(L_), LENS, h * .4, b); m = lambda P, s=s, L_=L_: np.abs(L_(P)) - .0022; m.bb = L_.bb; C.add(X(M(m, lambda d, P, s=s: d)), METAL, h * .4, b); C.add(X(cone(c + A(s * .070, .022, -.080), c + A(s * .084, .030, .020), .0024, .0020)), METAL, h * .3, b)
        C.add(X(cone(c + A(-.026, .024, -.108), c + A(.026, .024, -.108), .0026, .0026)), METAL, h * .3, b)
    if nom == 'casque': f = ell(c + A(0, .024, .004), (.100, .094, .118)); vis = lambda P: np.maximum(np.maximum(P[..., 2] + .012, P[..., 1] - c[1] - .062), 0 * P[..., 0] - 1); C.add(X(M(f, lambda d, P: np.maximum(d, -(f(P) + .010)), lambda d, P: ss(d, vis(P), .006), lambda d, P: np.maximum(d, (c[1] - .050) - P[..., 1]), lambda d, P: ss(d, trou(P) - .006, .006))), 15, h, b); v = ell(c + A(0, .020, -.012), (.0975, .062, .120)); C.add(X(M(v, lambda d, P: np.maximum(d, -(v(P) + .004)), lambda d, P: np.maximum(np.maximum(d, P[..., 2] + .030), np.maximum(P[..., 1] - c[1] - .064, c[1] + .000 - P[..., 1])))), LENS, h * .7, b)
    if nom == 'bonnet': C.add(X(M(ell(c + A(0, .036, .010), (.086, .082, .100)), lambda d, P: np.maximum(d, (c[1] + .040 - P[..., 2] * .25) - P[..., 1]), lambda d, P: d - .006 * np.exp(-((P[..., 1] - c[1] - .052 + P[..., 2] * .25) / .013) ** 2), lambda d, P: ss(d, trou(P) - .004, .004))), ACC, h * .8, b)
    if nom == 'audio': [C.add(X(ell(c + A(s * .088, .010, .012), (.017, .034, .034))), 15, h * .7, b) for s in (-1, 1)]; m = lambda P: np.hypot(np.hypot(P[..., 0], P[..., 1] - c[1] - .010) - .098, P[..., 2] - .012) - .0075; m.bb = (c + A(-.12, -.02, -.02), c + A(.12, .13, .04)); C.add(X(M(m, lambda d, P: np.maximum(d, c[1] + .02 - P[..., 1]))), 15, h * .6, b)
    return C
L = {'rato': lambda h: rato(h), 'homme': lambda h: humain('homme', h, cheveux=0), 'homme2': lambda h: humain('homme2', h, cheveux=-1, casq=True), 'femme': lambda h: humain('femme', h, True, 1), 'femme2': lambda h: humain('femme2', h, True, 2, manteau=True), 'homme3': lambda h: humain('homme3', h, cheveux=0, capuche=True)}
L.update({'acc_' + n: (lambda h, n=n: acc(n, h)) for n in ('casquette', 'lunettes', 'casque', 'bonnet', 'audio')})
def un(k):
    t = time.time(); out = []
    for lod, h in ((0, .0085 if k == 'rato' else .0080), ) if k.startswith('acc_') else ((0, .0085 if k == 'rato' else .0140), (1, .026), (2, .050), (3, .078)): # 3 : passants lointains du téléphone
        if os.environ.get('NIVEAU', str(lod)) != str(lod) or (k == 'rato' and lod == 3): continue
        C = L[k](h); nm = k + ('' if lod == 0 else '_%d' % lod); out.append(C.save(nm, {'corps': [m for m in range(15) if m != FUR], 'poil': [FUR]} if k == 'rato' and lod == 0 else None))
    return '%s %s tri %.1f s' % (k, out, time.time() - t)
if __name__ == '__main__':
    from multiprocessing import Pool
    with Pool(6) as p: [print(r) for r in p.imap_unordered(un, sys.argv[1:] or list(L))]
