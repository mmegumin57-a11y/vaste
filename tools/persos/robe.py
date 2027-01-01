# Garde-robe de Rato, étape 1 : patrons des vêtements en plus du sweat, du jean et des baskets. Écrit build/rato/robe.npz, lu par rato_blender.py (robe).
# python tools/persos/robe.py   (refait aussi build/rato/base.npz, à l'identique)
# Matières 16 à 31 : haut 16-19, bas 20-23, pieds 24-27, gants 28-31. La couleur et le tissu de chacune sont choisis dans le jeu (garderobe.gd).
import sys; sys.argv = sys.argv[:1]
from rato import *
import rato
AVANT = set(out); HA, HB, HC, HD, BA, BB, BC, BD, PA, PB, PC, PD, GA, GB, GC, GD_ = range(16, 32)
def piece(n, *a, **k): C.n = n; C.add(*a, **k)
absx = lambda V: np.stack([np.abs(V[:, 0]), V[:, 1], V[:, 2]], 1); br_ = lambda V: np.abs(V[:, 0]) > .19
COU = lambda r: lambda V: np.linalg.norm((V - A(0, 1.43, .012)) / A(1, 1.15, 1), axis=1) > r # encolure
def poignet_libre(V, recul=-.034): return ~(br_(V) & ((absx(V) - d_) @ dA > recul))
uA = unit(b_ - a_); lA = np.linalg.norm(b_ - a_); av_bras = lambda V, t: ~((np.abs(V[:, 0]) > .150 + .35 * np.clip(1.14 - V[:, 1], 0, .1)) & (V[:, 1] < 1.33) & ((absx(V) - a_) @ uA > t * lA)) # coupe la manche à la part t du bras
# --- hauts ---
def large(f, e): h = ell((0, .945, .012), (.146 + e, .125, .120 + e)); g = lambda P: su(f(P), h(P), .02); g.bb = (np.minimum(f.bb[0], h.bb[0]), np.maximum(f.bb[1], h.bb[1])); return g # passe par-dessus la taille du pantalon
piece('tshirt', large(hau(.017), .004), HA, .0110, ['torse'], cut=lambda V: (V[:, 1] > .850) & COU(.088)(V) & av_bras(V, .66))
piece('cuir', large(hau(.012), .001), HA, .0110, ['torse'], cut=lambda V: (V[:, 1] > .880) & COU(.086)(V) & poignet_libre(V, .002))
def boudins(P, pas, creux): return creux * (np.abs(np.sin(P * np.pi / pas)) ** .55 - .55) # tissu gonflé entre deux coutures
def doud(e):
    t = U(.03, gros(tor, e), ell((0, 1.05, .010), (.140 + e * .5, .230, .114 + e * .5))); m = man(e * .85); l_ = lambda P: (np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1) - a_) @ dA
    fr = lambda P: .0016 * bruit(P * A(1, 2.2, 1), 95, 1.) # petits plis
    def f(P): # sous l'aisselle, la manche et le buste s'aplatissent l'un contre l'autre sans se coller
        x = np.abs(P[..., 0]) - (.160 + .10 * np.clip(1.12 - P[..., 1], -.03, .3)); g = 9 * ss1(1.165, 1.215, P[..., 1]); b = t(P) - boudins(P[..., 1] - .885, .066, .0125) - fr(P); c = m(P) - boudins(l_(P), .064, .0100) - fr(P + .3) + .0170 * ss1(-.045, -.004, l_(P)) # poignet resserré
        return su(ss(b, -(x + .0045 - g), .014), ss(c, -(.0045 - g - x), .014), .003 + .037 * ss1(1.19, 1.30, P[..., 1]))
    f.bb = (np.minimum(t.bb[0], m.bb[0]) - .02, np.maximum(t.bb[1], m.bb[1]) + .02); return f
piece('doudoune', doud(.030), HA, .0062, ['torse'], cut=lambda V: (V[:, 1] > .872) & COU(.090)(V) & poignet_libre(V, .004))
for n, y, r in (('col_doud', 1.362, .0930), ('col_doud', 1.390, .0920)): to = lambda P, y=y, r=r: np.hypot(np.hypot(P[..., 0], (P[..., 2] - .016) * .92) - r, (P[..., 1] - y - .28 * (P[..., 2] - .016)) * .92) - .0185 - .0012 * bruit(P, 95, 2.); to.bb = (A(-.13, 1.28, -.12), A(.13, 1.46, .15)); piece(n, to, HA, .0050, ['torse'])
# --- bas : au-dessus de la mi-cuisse, jamais plus larges que le jean, pour aller sous tous les hauts ---
def bas_(e, ch=None): # e : ampleur en bas ; ch : rayon à la cheville
    haut = ja(.010); bl = U(.03, cone(e1 + (e2 - e1) * .35, e2 + A(0, .03, 0), .060 + e, .053 + e), cone(e2 + A(0, .03, 0), e3 + A(.004, .02, .002), .053 + e, ch or .047 + e)); f = lambda P: su(haut(P), bl(P), .02); f.bb = (np.minimum(haut.bb[0], bl.bb[0]), np.maximum(haut.bb[1], bl.bb[1])); return f
piece('jogging', sym(bas_(.013, .050)), BA, .0110, ['hanches'], cut=lambda V: (V[:, 1] < .985) & (V[:, 1] > .115))
piece('short', sym(bas_(.030)), BA, .0110, ['hanches'], cut=lambda V: (V[:, 1] < .985) & (V[:, 1] > .575))
poche = X3(box(A(.167, .655, .000), A(.044, .140, .112), .014, rz(.04))); chd = sym(bas_(.018, .056)); cg = lambda P: su(chd(P), poche(P), .012); cg.bb = (chd.bb[0] - .02, chd.bb[1] + .02)
piece('chaud', cg, BA, .0100, ['hanches'], cut=lambda V: (V[:, 1] < .985) & (V[:, 1] > .085))
for s, g in ((-1, 'G'), (1, 'D')):
    x, y, z = J[NOM.index('pied' + g)]; o = A(x, 0, z)
    piece('bord_jog' + g, M(cone(o + A(0, .085, -.001), o + A(-s * .001, .150, -.005), .0475, .0490), lambda d, P: np.abs(d) - .0034, lambda d, P: np.maximum(d, np.abs(P[..., 1] - .118) - .018)), BB, .0040, ['tib' + g])
    piece('chaussette' + g, M(cone(o + A(0, .060, .002), o + A(-s * .001, .195, -.006), .0318, .0392), lambda d, P: np.abs(d) - .0026, lambda d, P: np.maximum(d, np.abs(P[..., 1] - .120) - .062), lambda d, P: d - .0014 * ss1(.158, .164, P[..., 1])), BD, .0036, ['tib' + g])
# --- tenues entières ---
def entiere(e, haut_, bas): h, b = haut_, bas; f = lambda P: np.where(P[..., 1] > 1.02, h(P), np.where(P[..., 1] < .90, b(P), h(P) * ss1(.90, 1.02, P[..., 1]) + b(P) * ss1(1.02, .90, P[..., 1]))); f.bb = (np.minimum(h.bb[0], b.bb[0]), np.maximum(h.bb[1], b.bb[1])); return f
mc = man(.0065); hc = hau(.010); bc = sym(bas_(.006, .050)); bcm = lambda P: su(bc(P), mc(P), .003); bcm.bb = (np.minimum(bc.bb[0], mc.bb[0]), np.maximum(bc.bb[1], mc.bb[1]))
piece('combi', entiere(.010, hc, bcm), HA, .0122, ['torse'], cut=lambda V: (V[:, 1] > .085) & COU(.082)(V) & poignet_libre(V, .002))
piece('salop', sym(bas_(.019, .057)), HB, .0110, ['hanches'], cut=lambda V: (V[:, 1] < .985) & (V[:, 1] > .080))
co_ = U(.03, gros(tor, .0250), ell((0, 1.05, .010), (.144, .230, .121))); ax_ = lambda P: np.abs(P[..., 0]); av = lambda P: P[..., 2] < .012
def bavette(P): # vrai là où il y a du tissu : bavette devant, dos bas, ceinture
    b = np.maximum(ax_(P) - (.098 - .10 * np.clip(P[..., 1] - 1.10, 0, .2)), P[..., 1] - 1.232); d = np.maximum(ax_(P) - (.125 - .42 * np.clip(P[..., 1] - 1.0, 0, .3)), P[..., 1] - 1.165)
    return np.maximum(np.where(av(P), b, d), .958 - P[..., 1])
def bretelle(P): xb = np.where(av(P), .070, .070 - .048 * ss1(1.33, 1.13, P[..., 1])); return np.maximum(np.maximum(np.abs(ax_(P) - xb) - .0165, np.where(av(P), 1.195, 1.13) - P[..., 1]), np.where(av(P), -9., -9.))
piece('bavette', M(co_, lambda d, P: np.abs(d) - .0040, lambda d, P: np.maximum(d, bavette(P))), HB, .0050, ['torse'])
ep_ = U(.03, gros(tor, .0285), ell((0, 1.05, .010), (.148, .230, .125)), X3(gros(cone(a_ + A(-.03, .004, 0), a_, .052, .050), .013))); piece('bretelles', M(ep_, lambda d, P: np.abs(d) - .0036, lambda d, P: np.maximum(d, bretelle(P))), HC, .0044, ['torse'])
for s in (-1, 1): piece('boucle', box(A(s * .070, 1.205, -.128), A(.040, .028, .006), .003), HD, .0030, ['torse'])
tl = U(.03, gros(tor, .0070), gros(sym(jam), .014), ell((0, .945, .012), (.146, .085, .118))); piece('taille', M(tl, lambda d, P: np.abs(d - .003) - .0040, lambda d, P: np.maximum(d, np.abs(P[..., 1] - .968) - .0170)), HB, .0050, ['hanches'])
# ceinture de la combinaison
cc = U(.03, gros(tor, .0070), gros(sym(jam), .014), ell((0, 1.05, .010), (.136, .230, .113))); piece('ceinture', M(cc, lambda d, P: np.abs(d - .0075) - .0042, lambda d, P: np.maximum(d, np.abs(P[..., 1] - .985) - .0200), lambda d, P: d), HB, .0050, ['dos'])
# --- chaussures ---
for s, g in ((-1, 'G'), (1, 'D')):
    x, y, z = J[NOM.index('pied' + g)]; o = A(x, 0, z); p = lambda *v: o + A(v[0] * s, v[1], v[2]); b = ['pied' + g]; zo = lambda P: P[..., 2] - o[2]; ti = lambda yy: p(-.006 * (yy - .088) / .402, yy, -.034 * (yy - .088) / .402) # axe du tibia
    pied = lambda e=0., L=0.: U(.028, ell(p(0, .072, .010), (.0360 + e, .060, .0440 + e)), ell(p(.001, .050, -.050), (.0370 + e, .038 + e, .070)), ell(p(.002, .040, -.115 - L), (.0405 + e, .030 + e * .8, .052 + e)), ell(p(.0, .045, .024), (.0350 + e, .045, .040 + e)))
    def tige(e, y1, r0, r1, L=0., ouv=.0055): # chaussure montante : pied, tige creuse
        f = U(.022, pied(e, L), cone(ti(.080), ti(y1), r0, r1)); cr = cone(ti(.135), ti(y1 + .08), r0 - ouv - .001, r1 - ouv + .002); return M(f, lambda d, P: np.maximum(d, P[..., 1] - y1 - .05 * zo(P)), lambda d, P: ss(d, cr(P), .004), lambda d, P: np.maximum(d, .022 - P[..., 1]))
    def semelle(n, mat, ep, e=0., talon=0., L=0., cr=.0022, fq=420): # ep : épaisseur ; talon : creux sous la cambrure
        pl = U(.030, ell(p(.0, .02, .016), (.0400 + e, .08, .0480 + e)), ell(p(.003, .02, -.092 - L), (.0455 + e, .08, .0790 + e))); c_ = .0015 + ep / 2
        piece(n + g, M(pl, lambda d, P: su(np.maximum(d, np.abs(P[..., 1] - c_ - .008 * ss1(-.10, -.17, zo(P))) - ep / 2), 9., .001), lambda d, P: np.where(P[..., 1] < .006, d + cr * (np.sin(zo(P) * fq) > .2), d), lambda d, P: np.maximum(d, -(np.maximum(np.abs(zo(P) + .030) - .022, P[..., 1] - talon))) if talon else d), mat, .0040, b)
    def lacets(n, N, z0, dz, y0, dy, w0, mat):
        for i in range(N): t = i / (N - 1); u = np.linspace(-1, 1, 11); C.n = n + g; C.tube(np.stack([o[0] + u * (w0 - .002 * t), np.full(11, y0 + dy * t) - .0085 * u * u - .001, o[2] + z0 + dz * t + .004 * u * (1 if i % 2 else -1)], 1), .0024, mat, b, 6)
    sangle = lambda n, a, r, h_s, mat, inc=0.: piece(n + g, M(cone(a - A(0, .03, 0), a + A(0, .03, 0), r, r), lambda d, P: np.abs(d + .0008) - .0030, lambda d, P: np.maximum(d, np.abs(P[..., 1] - a[1] - inc * (P[..., 2] - a[2])) - h_s)), mat, .0036, b)
    # baskets montantes
    piece('mont' + g, M(tige(.0, .172, .0385, .0405), lambda d, P: d - .0020 * ss1(.004, -.004, zo(P) + .108 + .22 * (P[..., 1] - .03)), lambda d, P: d - .0022 * ss1(.150, .156, P[..., 1])), PA, .0038, b); semelle('mont_s', PB, .030); piece('mont_l' + g, ell(p(0, .118, -.030), (.0200, .050, .0080), rx(.40)), PA, .0036, b); lacets('mont_c', 5, -.040, -.046, .108, -.027, .0205, PC); lacets('mont_d', 4, -.0375, .0060, .118, .044, .0185, PC)
    # bottines de pilote : fines, semelle plate, bride en haut
    piece('pilo' + g, M(tige(-.0010, .180, .0370, .0395), lambda d, P: d - .0016 * ss1(-.004, .004, .030 - np.abs(zo(P) + .118)) * (P[..., 1] < .06)), PA, .0038, b); semelle('pilo_s', PB, .020, -.0020); sangle('pilo_b', ti(.158), .0412, .0130, PC); sangle('pilo_v', p(0, .086, -.006), .0420, .0090, PC, .75); lacets('pilo_c', 5, -.044, -.040, .1030, -.024, .0165, PD)
    # bottes de moto : cuir, talon, boucles
    piece('moto' + g, M(tige(.0015, .305, .0400, .0415), lambda d, P: d - .0008 * bruit(P, 80, 1.) * (np.abs(P[..., 1] - .13) < .05)), PA, .0042, b); semelle('moto_s', PB, .032, .0020, .013, cr=.0035, fq=300)
    for yy, i_, r in ((.262, .0, .0428), (.150, .10, .0424)): sangle('moto_b', ti(yy), r, .0095, PC, i_); q_b = ti(yy) + A(s * (r + .001), 0, -.006); piece('moto_m' + g, box(q_b, A(.006, .026, .024), .002), PD, .0028, b)
    # bottes de neige : larges, le pantalon rentre dedans, bord en fourrure
    piece('neig' + g, M(U(.030, pied(.0150, .004), cone(ti(.080), ti(.250), .0600, .0730)), lambda d, P: np.maximum(d, P[..., 1] - .252), lambda d, P: ss(d, cone(ti(.200), ti(.330), .0640, .0680)(P), .004), lambda d, P: np.maximum(d, .024 - P[..., 1]), lambda d, P: d - boudins(P[..., 1] - .085, .056, .0070) * ss1(.075, .095, P[..., 1]) - .0010 * bruit(P, 90, 1.)), PA, .0048, b); semelle('neig_s', PB, .036, .0140, .0, .004, .0050, 230)
    fo = lambda P, c=ti(.254): np.hypot(np.hypot(P[..., 0] - c[0], P[..., 2] - c[2]) - .0685, P[..., 1] - c[1]) - .0135 - .0030 * bruit(P, 260, 1.); fo.bb = (ti(.254) - .09, ti(.254) + .09); piece('neig_f' + g, fo, PC, .0042, b)
# --- gants : la main de Rato, à peine plus grosse ---
for s, g in ((-1, 'G'), (1, 'D')):
    w = J[NOM.index('main' + g)]
    def main_(e, bout=True): 
        F = [ell(w + A(s * .003, -.050, .000), (.0150 + e, .040 + e, .0330 + e)), cone(w + A(0, .040, .002), w + A(s * .001, -.020, 0), .0222 + min(e, .0012), .0200 + e)]
        for i, P in enumerate(MAIN[g]): r0, r1 = ((.0078, .0056) if i < 4 else (.0094, .0066)); rr = np.linspace(r0, r1, 4) + e; F += [cone(P[k], P[k + 1], rr[k], rr[k + 1]) for k in range(3)] + [ell(P[k] + A(s * .0010, 0, 0), (rr[k] * 1.05,) * 3) for k in range(1, 3)] + [ell(P[3] + A(-s * .0018, .002, 0), (rr[3] * 1.05, rr[3] * 1.35, rr[3] * 1.05))] + [cone(P[3], P[3] + unit(P[3] - P[2]) * .006, rr[3], rr[3] * .8)]
        return U(.0045, *F)
    MI = [P[1] * .75 + P[2] * .25 for P in MAIN[g]]; dirs = [unit(P[2] - P[0]) for P in MAIN[g]]; base_ = [P[0] for P in MAIN[g]]
    def court(V): # mitaines : coupe chaque doigt après la première phalange
        D_ = np.stack([np.linalg.norm(np.cross(V - b0, d), axis=1) + 9 * ((V - b0) @ d < -.004) for b0, d in zip(base_, dirs)], 1); i = D_.argmin(1); return ~((D_.min(1) < .016) & (np.stack([(V - m) @ d for m, d in zip(MI, dirs)], 1)[np.arange(len(V)), i] > 0))
    dos_ = lambda P: s * (P[..., 0] - w[0] - .008)
    piece('gant' + g, main_(.0016), GA, .0025, ['main' + g]); piece('mita' + g, main_(.0014), GA, .0022, ['main' + g], cut=court); piece('lain' + g, M(main_(.0030), lambda d, P: d - .0004 * np.sin(P[..., 1] * 2300)), GA, .0025, ['main' + g])
    piece('gant_p' + g, U(.004, *[ell(MAIN[g][i][0] + A(s * .0066, .005, 0), (.0050, .0125, .0070)) for i in range(4)]), GB, .0022, ['main' + g]) # coque des phalanges
# --- peau visible sous les habits courts ---
R_ = {}
for k in [k for k in out if k not in AVANT]:
    L = out[k]; oo = np.cumsum([0] + [len(q[0]) for q in L]); R_['v_' + k] = np.concatenate([q[0] for q in L]); R_['f_' + k] = np.concatenate([q[1] + oo[i] for i, q in enumerate(L)]); R_['m_' + k] = np.concatenate([q[2] for q in L]); R_['b_' + k] = np.concatenate([np.full(len(q[0]), NOM.index(q[3]) if q[3] else -1) for q in L])
np.savez('build/rato/robe.npz', **R_); print('robe', {k[2:]: len(R_[k]) for k in R_ if k[0] == 'v'})
