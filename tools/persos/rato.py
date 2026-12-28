# Rato, étape 1 : sculpture du corps et patrons des vêtements (champs de distance). Écrit build/rato/base.npz, lu par rato_blender.py (tissu, poids, niveaux de détail).
# python tools/persos/rato.py   puis   blender -b --factory-startup -P tools/persos/rato_blender.py
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from perso import *
RIB, STR, TONG = 10, 13, 5 # bord côtelé, cordons et lacets, langue et peau sombre
q = [(0, .90, .095), (0, .78, .22), (0, .62, .345), (0, .47, .49), (0, .385, .67), (0, .40, .86)]
T = [.92, 1.03, 1.20, 1.375, 1.435, 1.335, .49, .088]; J = [A(p) for p in squelette(T, .166, .090, queue=q)]; NOM = list(BN); PARE = list(PAR)
c = A(0, T[4] + .080, 0); K = 1.16; h_ = lambda *p: c + A(*p) * K # repère de la tête
def os_(n, p, pos): NOM.append(n); PARE.append(NOM.index(p)); J.append(A(pos)); return A(pos)
OEIL = A(.0455, .0165, -.0760); RO = .0158
for s, g in ((-1, 'G'), (1, 'D')): # os d'appoint : épaule, torsions, orteils
    ep, co, po = J[NOM.index('bras' + g)], J[NOM.index('av' + g)], J[NOM.index('main' + g)]; os_('clav' + g, 'torse', (s * .030, 1.340, .012)); os_('brasT' + g, 'torse', ep); os_('avT' + g, 'av' + g, co + (po - co) * .62); os_('cuisT' + g, 'hanches', J[NOM.index('cuis' + g)]); os_('ort' + g, 'pied' + g, J[NOM.index('pied' + g)] + A(0, -.062, -.105))
os_('machoire', 'tete', h_(0, -.034, -.006)); os_('nez', 'tete', h_(0, -.022, -.165))
for s, g in ((-1, 'G'), (1, 'D')):
    o = h_(s * OEIL[0], OEIL[1], OEIL[2]); os_('oeil' + g, 'tete', o); os_('paupH' + g, 'tete', o); os_('paupB' + g, 'tete', o); a = os_('orA' + g, 'tete', h_(s * .050, .050, .026)); os_('orB' + g, 'orA' + g, h_(s * .080, .092, .036))
DO = [(-.029, .074, 'index'), (-.0098, .086, 'majeur'), (.0096, .081, 'annul'), (.0280, .063, 'auric')]; MAIN = {}
for s, g in ((-1, 'G'), (1, 'D')):
    w = J[NOM.index('main' + g)]; L_ = []
    for dz, l, n in DO:
        p = w + A(s * .004, -.080 + abs(dz) * .16, dz); d = unit(A(-s * .05, -1, dz * 5.5)); P = [p]; pr = 'main' + g
        for k, f in enumerate((.44, .31, .25)): pr = (os_(n + str(k) + g, pr, P[-1]), n + str(k) + g)[1]; P.append(P[-1] + unit(d + A(-s * .10 * k, 0, 0)) * l * f)
        L_.append(P)
    p = w + A(-s * .003, -.026, -.022); P = [p]; pr = 'main' + g; d = unit(A(-s * .22, -.72, -.62))
    for k, l in enumerate((.034, .026, .022)): pr = (os_('pouce' + str(k) + g, pr, P[-1]), 'pouce' + str(k) + g)[1]; P.append(P[-1] + unit(d + A(0, -.18 * k, .10 * k)) * l)
    L_.append(P); MAIN[g] = L_
out = {}
class Brut(Corps): # surfaces brutes, sans poids
    def __init__(s): s.J = np.array(J); s.g = []; s.n = ''
    def push(s, V, N, F, mat, bones, ao=1., W=None): out.setdefault(s.n, []).append((V, F, np.full(len(V), mat), bones[0] if len(bones) == 1 else ''))
C = Brut(); ss1 = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
# --- tête ---
ybo = lambda z: -.0535 + .10 * (z + .085) + .9 * np.clip(z + .100, 0, 1) ** 2 * 8 # ligne de la bouche, qui remonte au coin
def tete():
    tet = U(.040, ell((0, .016, .020), (.0690, .0640, .0830)), cone((0, .014, -.045), (0, -.018, -.172), .0490, .0215), sym(ell((.036, -.024, -.028), (.0370, .0420, .0580))), sym(ell((.022, .000, -.080), (.0330, .0330, .0420))))
    bas = cone((0, -.050, -.030), (0, -.0600, -.146), .0330, .0135); mus = sym(ell((.0150, -.0350, -.1690), (.0195, .0190, .0310))); arc = sym(cone((.028, .040, -.082), (.058, .034, -.052), .0125, .0100)); men = ell((0, -.0610, -.1500), (.0125, .0105, .0160))
    orb = sym(ell(tuple(OEIL + A(.0045, .0005, -.0020)), (.0190, .0165, .0190))); sil = lambda P: np.hypot(P[..., 0] * 1., (P[..., 1] + .0400) * .30) - .0011 # sillon sous le nez
    fen = lambda P: np.maximum(np.abs(P[..., 1] - ybo(P[..., 2])) - .0036 * ss1(-.080, -.100, P[..., 2]) - .0006, P[..., 2] + .084); cav = ell((0, -.0535, -.125), (.0150, .0090, .0480))
    cre = lambda P: .0010 * bruit(P * A(1, 1, .45), 150, 1.) * ss1(-.17, -.06, P[..., 2])
    f = M(U(.016, tet, mus, arc), lambda d, P: su(d, bas(P), .012), lambda d, P: su(d, men(P), .008), lambda d, P: ss(d, orb(P), .008), lambda d, P: ss(d, cav(P), .003), lambda d, P: ss(d, fen(P), .0025), lambda d, P: np.where((P[..., 2] < -.17) & (P[..., 1] < -.030), ss(d, sil(P), .003), d), lambda d, P: d + cre(P)); return f
def T_(f): # du repère de la tête au monde
    g = lambda P: f((P - c) / K) * K; g.bb = (c + f.bb[0] * K, c + f.bb[1] * K); return g
ft = tete(); cou = U(.05, cone((0, T[3] - .06, .022), h_(0, -.030, .024), .070, .066), cone((0, T[3] - .06, .012), h_(0, -.05, -.02), .060, .048)); C.n = 'tete'; C.add(M(T_(ft), lambda d, P: su(d, cou(P), .034)), FUR, .0042, ['cou', 'tete'])
nez = U(.0040, ell((0, -.0215, -.1960), (.0110, .0085, .0095)), sym(ell((.0070, -.0255, -.1930), (.0068, .0066, .0090))), ell((0, -.0310, -.1935), (.0050, .0075, .0060))); nar = sym(ell((.0068, -.0245, -.2025), (.0030, .0022, .0048), ry(-.5) @ rz(.5))); C.n = 'nez'; C.add(T_(M(nez, lambda d, P: ss(d, nar(P), .0014))), PINK, .0014, ['nez'])
for s, g in ((-1, 'G'), (1, 'D')):
    o = A(s, 1, 1) * OEIL; C.n = 'oeil' + g; C.add(T_(ell(o, (RO,) * 3)), EYE, .0022, ['oeil' + g]); ax = unit(A(s * .62, .10, -.78)) # axe du regard
    for nm, sg in (('paupH', 1), ('paupB', -1)): # coques articulées autour de l'œil
        R_ = RO + .0024; up = unit(A(0, 1, 0) - ax * ax[1]); pl = unit(up * sg * .86 + ax * (-.52 if sg > 0 else -.60))
        L = lambda P, pl=pl, o=o: np.maximum(np.maximum(np.linalg.norm(P - o, axis=-1) - R_, RO + .0001 - np.linalg.norm(P - o, axis=-1)), .0045 - (P - o) @ pl); L.bb = (o - R_, o + R_); C.n = nm + g; C.add(T_(M(L, lambda d, P: d - .0004)), TONG, .0011, [nm + g])
    ec, R = A(s * .083, .088, .034), ry(-s * .62) @ rz(-s * .36) @ rx(-.12); e = ell(ec, (.0520, .0600, .0300), R); cr = ell(ec + R @ A(0, .004, -.0190), (.0484, .0564, .0292), R) # pavillon creusé, bord fin
    pied = U(.018, cone(A(s * .050, .046, .028), ec + R @ A(-s * .012, -.034, .004), .0240, .0150)); f = M(U(.012, e, pied), lambda d, P: ss(d, cr(P) , .0030), lambda d, P: d + .0008 * bruit(P, 120, 3.)); C.n = 'oreille' + g; C.add(T_(f), PINK, .0024, ['orB' + g])
for s in (-1, 1): C.n = 'dentH'; C.add(T_(M(cone((s * .0042, -.044, -.181), (s * .0036, -.0585, -.1785), .0036, .0028), lambda d, P: np.maximum(d, np.abs(P[..., 0]) * 0 + (P[..., 2] + .1745)))), TEETH, .0011, ['tete']); C.n = 'dentB'; C.add(T_(cone((s * .0032, -.0640, -.1540), (s * .0028, -.0490, -.1640), .0030, .0022)), TEETH, .0010, ['machoire'])
C.n = 'langue'; C.add(T_(ell((0, -.0590, -.1180), (.0095, .0042, .0400))), PINK, .0024, ['machoire'])
r = np.random.default_rng(4); C.n = 'moustaches'
for s in (-1, 1):
    for i in range(14): a = h_(s * (.027 + .002 * (i // 5)), -.027 - .0062 * (i % 4), -.180 + .0085 * (i // 4)); d = unit(A(s * 1., .34 - .22 * (i % 4) + r.uniform(-.06, .06), -.16 + .24 * (i // 4))); L = r.uniform(.080, .150); t_ = np.linspace(0, 1, 8)[:, None]; C.tube(a + d * L * t_ + A(0, -.030, .030) * t_ ** 2, np.linspace(.00052, .00010, 8), WHISK, ['nez'], 3)
# --- accessoires taillés sur la tête : python tools/persos/rato.py acc ---
if 'acc' in sys.argv:
    def acc(nom, L): # L : [(forme, matière, finesse)] dans le repère de la tête
        K_ = Corps(np.array(J[:23])); [K_.add(T_(f), m, h, ['tete']) for f, m, h in L]; print(nom, K_.save('acc_' + nom), 'triangles')
    tr = sym(cone((.046, .038, .028), (.086, .108, .036), .0290, .0360)); tro = lambda e: (lambda d, P: ss(d, tr(P) - e, .004)); bas_ = lambda y, p: (lambda d, P: np.maximum(d, y + p * P[..., 2] - P[..., 1])); g_ = lambda e, *o: M(gros(ft, e), *[(lambda d, P, x=x: su(d, x(P), .014)) for x in o])
    acc('casquette', [(M(g_(.0105, ell((0, .034, .014), (.0760, .0660, .0880))), bas_(.041, -.10), tro(0), lambda d, P: su(d, ell((0, .0535, -.118), (.0530, .0042, .0560), rx(.14))(P), .006)), ACC, .0032)])
    acc('bonnet', [(M(g_(.0110, ell((0, .042, .024), (.0770, .0760, .0900))), bas_(.044, -.20), lambda d, P: d - .0045 * np.exp(-((P[..., 1] - .056 + .20 * P[..., 2]) / .012) ** 4), tro(0)), ACC, .0032)])
    vi = ell((0, .020, -.022), (.0940, .0680, .1300)); peau_ = gros(ft, .0110)
    acc('casque', [(M(g_(.0150, ell((0, .028, .018), (.0860, .0760, .0960))), bas_(-.050, 0), lambda d, P: ss(d, np.maximum(P[..., 2] + .034, P[..., 1] - .058), .008), tro(.003)), 15, .0042), (M(vi, lambda d, P: np.maximum(d, -(vi(P) + .0032)), lambda d, P: np.maximum(np.maximum(d, P[..., 2] + .026), np.maximum(P[..., 1] - .058, -.016 - P[..., 1])), lambda d, P: np.maximum(d, -peau_(P))), LENS, .0017)])
    l_ = []
    for s in (-1, 1):
        ax = unit(A(s * .62, .06, -.78)); o = A(s, 1, 1) * OEIL + ax * .0315; u_ = unit(np.cross(A(0, 1, 0), ax)); v_ = np.cross(ax, u_); co = lambda P, o=o, u_=u_, v_=v_, ax=ax: ((P - o) @ u_, (P - o) @ v_, (P - o) @ ax); de = o + u_ * -s * .0232 if (u_ * -s)[0] * s < 0 else o + u_ * s * .0232
        ve = lambda P, co=co: (lambda c: np.maximum(np.hypot(c[0], c[1] * 1.12) - .0222, np.abs(c[2]) - .0010))(co(P)); ve.bb = (o - .027, o + .027); mo = lambda P, co=co: (lambda c: np.hypot(np.hypot(c[0], c[1] * 1.12) - .0226, c[2]) - .0019)(co(P)); mo.bb = ve.bb
        ex = max((o + u_ * .0230, o - u_ * .0230), key=lambda p: p[0] * s); in_ = min((o + u_ * .0220, o - u_ * .0220), key=lambda p: p[0] * s); l_ += [(ve, LENS, .0014), (mo, ACC, .0015), (U(.002, cone(ex + A(0, .004, 0), (s * .0850, .034, -.030), .0019, .0019), cone((s * .0850, .034, -.030), (s * .0800, .034, .020), .0019, .0017)), ACC, .0016), (cone(in_ + A(0, .006, 0), (0, .0480, -.1130), .0019, .0019), ACC, .0015)]
    acc('lunettes', l_)
    an = lambda P: np.maximum(np.hypot(np.hypot(P[..., 0], P[..., 1] - .012) - .0940, P[..., 2] * .55) - .0062, .020 - P[..., 1]); an.bb = (A(-.11, .01, -.02), A(.11, .12, .02))
    acc('audio', [(sym(ell((.0870, .008, .000), (.0150, .0310, .0310))), 15, .0032), (sym(ell((.0760, .008, .000), (.0110, .0270, .0270))), ACC, .0032), (an, 15, .0032)]); sys.exit()
# --- mains ---
for s, g in ((-1, 'G'), (1, 'D')):
    w = J[NOM.index('main' + g)]; F = [ell(w + A(s * .003, -.050, .000), (.0150, .040, .0330)), cone(w + A(0, .030, 0), w + A(s * .001, -.020, 0), .0215, .0200)]; pads = []
    for i, P in enumerate(MAIN[g]):
        r0, r1 = ((.0078, .0056) if i < 4 else (.0094, .0066)); rr = np.linspace(r0, r1, 4)
        for k in range(3): F.append(cone(P[k], P[k + 1], rr[k], rr[k + 1]))
        F += [ell(P[k] + A(s * .0010, 0, 0), (rr[k] * 1.05,) * 3) for k in range(1, 3)]; pads.append(ell(P[3] + A(-s * .0018, .002, 0), (r1 * 1.05, r1 * 1.35, r1 * 1.05)))
        dd = unit(P[3] - P[2]); C.n = 'griffe'; C.add(cone(P[3] + dd * r1 * .5 + A(s * .0022, 0, 0), P[3] + dd * (r1 + .0085) + A(-s * .0010, 0, 0), .0030, .0007), TEETH, .0011, [('index', 'majeur', 'annul', 'auric', 'pouce')[i] + '2' + g])
    pa = [ell(w + A(-s * .010, -.066, z), (.0070, .012, .0095)) for z in (-.018, .001, .019)] + [ell(w + A(-s * .0085, -.030, -.014), (.0085, .018, .012)), ell(w + A(-s * .0085, -.032, .014), (.0080, .018, .011))]; C.n = 'main' + g; C.add(M(U(.0045, *F, *pads), lambda d, P: su(d, U(.004, *pa)(P), .007), lambda d, P: d + .00025 * np.sin((P[..., 1] - w[1]) * 1500) * ss1(-.08, -.10, P[..., 1] - w[1])), SKIN, .0025, ['main' + g])
# --- corps sous les vêtements : sert aussi de forme d'appui au tissu ---
a_, b_, d_ = J[8], J[9], J[10]; X3 = lambda f: sym(f)
tor = U(.055, ell((0, 1.225, .012), (.134, .150, .094)), ell((0, 1.06, .008), (.126, .150, .086)), ell((0, .935, .012), (.128, .100, .098)), X3(ell((.058, 1.250, -.050), (.062, .048, .036))), X3(cone((.050, 1.372, .026), (.150, 1.345, .020), .040, .044)), X3(ell((.095, 1.24, .062), (.060, .095, .036))))
bra = U(.022, cone(a_ + A(-.006, .002, 0), a_ + (b_ - a_) * .45, .0480, .0440), cone(a_ + (b_ - a_) * .45, b_, .0440, .0340), ell(a_ + (b_ - a_) * .52 + A(0, 0, -.014), (.030, .070, .030)), cone(b_, b_ + (d_ - b_) * .35, .0355, .0365), cone(b_ + (d_ - b_) * .35, d_ + A(0, .015, 0), .0365, .0225))
e1, e2, e3 = J[14], J[15], J[16]; jam = U(.035, cone(e1 + A(-.004, .01, .004), e1 + (e2 - e1) * .5, .0705, .0620), cone(e1 + (e2 - e1) * .5, e2 + A(0, .03, 0), .0620, .0490), cone(e2 + A(0, .02, -.004), e2 + (e3 - e2) * .35 + A(0, 0, .010), .0490, .0510), cone(e2 + (e3 - e2) * .35 + A(0, 0, .010), e3 + A(0, .03, 0), .0500, .0310), ell(e1 + A(.000, .030, .050), (.066, .085, .060)))
corps = U(.032, tor, X3(bra), X3(jam), cone((0, 1.33, .022), (0, 1.42, .02), .064, .062)); C.n = 'corps'; C.add(corps, FUR, .0085, ['hanches'])
q_ = A((0, .97, .0), (0, .93, .05), *q, (0, .47, 1.03), (0, .58, 1.18)); cr_ = lambda i, t: .5 * (2 * q_[i] + (q_[i + 1] - q_[i - 1]) * t + (2 * q_[i - 1] - 5 * q_[i] + 4 * q_[i + 1] - q_[i + 2]) * t * t + (3 * q_[i] - q_[i - 1] - 3 * q_[i + 1] + q_[i + 2]) * t ** 3)
W_ = [cr_(i, k / 9) for i in range(1, len(q_) - 2) for k in range(9)] + [q_[-2]]; nq = len(W_) - 1; rq = lambda i: .0045 + .0180 * (1 - i / nq) ** 1.1; C.n = 'queue'; C.tube(np.array(W_), np.array([rq(i) for i in range(nq)] + [.0012]), PINK, ['hanches'], 12)
# --- patrons des vêtements : amples, un peu trop longs ; la simulation les pose et les plisse ---
man = lambda e: X3(gros(U(.02, cone(a_ + A(-.03, .004, 0), a_ + (b_ - a_) * .35 + A(.006, 0, 0), .052, .046), cone(a_ + (b_ - a_) * .35 + A(.006, 0, 0), b_ + A(.010, 0, 0), .046, .040), cone(b_ + A(.010, 0, 0), d_ + A(.002, .030, 0), .040, .032)), e))
def hau(e): t = U(.03, gros(tor, e * .7), gros(sym(jam), e + .004), ell((0, 1.05, .010), (.131 + e * .5, .230, .108 + e * .5))); m = man(e * .8); f = M(t, lambda d, P: su(d, m(P), .004 + .036 * ss1(1.17, 1.29, P[..., 1]))); f.bb = (np.minimum(t.bb[0], m.bb[0]), np.maximum(t.bb[1], m.bb[1])); return f
C.n = 'zt'; C.add(U(.03, tor, sym(jam)), 0, .012, ['torse']); C.n = 'zb'; C.add(X3(bra), 0, .010, ['torse']) # zones buste et bras, pour les poids
dA = unit(d_ - b_); C.n = 'sweat'; C.add(hau(.016), TOP, .0110, ['torse'], cut=lambda V: (V[:, 1] > .872) & (np.linalg.norm((V - A(0, 1.43, .012)) / A(1, 1.15, 1), axis=1) > .084) & ~((np.abs(V[:, 0]) > .19) & ((np.stack([np.abs(V[:, 0]), V[:, 1], V[:, 2]], 1) - d_) @ dA > -.034)))
ja = lambda e: U(.035, gros(jam, e), ell((0, .945, .012), (.132 + e, .085, .104 + e)), X3(cone(e2 + A(0, .03, 0), e3 + A(.004, .02, .002), .053 + e, .047 + e)))
C.n = 'jean'; C.add(sym(ja(.010)), PANT, .0110, ['hanches'], cut=lambda V: (V[:, 1] < .985) & (V[:, 1] > .075))
cap = lambda P: np.hypot(np.hypot(P[..., 0] * .84, (P[..., 2] - .034) * np.where(P[..., 2] > .034, 1.02, .86)) - (.088 + .10 * np.clip(P[..., 1] - 1.385, -.05, .1)), (P[..., 1] - 1.398 + np.where(P[..., 2] > 0, P[..., 2] * .42, -P[..., 2] * .34)) * .62) - (.0230 + .16 * np.clip(P[..., 2] - .02, 0, .12)); cap.bb = (A(-.17, 1.26, -.12), A(.17, 1.50, .20))
C.n = 'capuche'; C.add(M(cap, lambda d, P: d + .0042 * bruit(P * A(1, 1.3, 1), 42, 2.), lambda d, P: ss(d, np.linalg.norm((P - A(0, 1.445, .010)) / A(1, 1.6, 1.0), axis=-1) - .080, .012)), TOP, .0070, ['torse'])
for s in (-1, 1): m_ = A(s, 1, 1); C.n = 'poignet' + ('D' if s > 0 else 'G'); C.add(M(cone((d_ - dA * .058) * m_, (d_ - dA * .008) * m_, .0308, .0268), lambda d, P: np.abs(d) - .0032, lambda d, P, m_=m_: np.maximum(d, np.abs((P * m_ - d_) @ dA + .033) - .026)), RIB, .0036, ['av' + ('D' if s > 0 else 'G')])
ceinture = U(.03, ell((0, .90, .012), (.156, .30, .132)), sym(gros(jam, .020))); C.n = 'bord'; C.add(M(ceinture, lambda d, P: np.abs(d) - .0040, lambda d, P: np.maximum(d, np.abs(P[..., 1] - .886) - .027)), RIB, .0052, ['hanches'])
for s in (-1, 1): C.n = 'cordon'; P = A((s * .034, 1.352, -.08), (s * .037, 1.325, -.10), (s * .039, 1.29, -.11), (s * .038, 1.25, -.12), (s * .040, 1.205, -.12)); P = np.stack([np.interp(np.linspace(0, 4, 18), range(5), P[:, k]) for k in range(3)], 1); C.tube(P, .0026, STR, ['torse'], 7); C.tube(P[-1] + A((0, .006, 0), (0, -.016, 0)), .0033, METAL, ['torse'], 7)
# --- baskets ---
for s, g in ((-1, 'G'), (1, 'D')):
    x, y, z = J[NOM.index('pied' + g)]; o = A(x, 0, z); p = lambda *v: o + A(v[0] * s, v[1], v[2]); b = ['pied' + g]
    form = U(.028, ell(p(0, .072, .010), (.0360, .060, .0440)), ell(p(.001, .050, -.050), (.0370, .038, .070)), ell(p(.002, .040, -.115), (.0405, .030, .052)), ell(p(.0, .045, .024), (.0350, .045, .040)))
    trou = ell(p(0, .135, .010), (.0275, .070, .0350)); sem = lambda P: np.maximum(0, 0) # empeigne
    C.n = 'basket' + g; C.add(M(form, lambda d, P: np.maximum(d, .024 - P[..., 1]), lambda d, P: ss(d, trou(P), .006), lambda d, P: d - .0022 * ss1(.004, -.004, P[..., 2] - o[2] + .108 + .22 * (P[..., 1] - .03)) , lambda d, P: d - .0020 * ss1(-.004, .004, P[..., 2] - o[2] - .024 - .25 * (P[..., 1] - .05)) * (P[..., 1] < .085)), SHOE, .0040, b)
    plan = U(.030, ell(p(.0, .02, .016), (.0400, .08, .0480)), ell(p(.003, .02, -.092), (.0455, .08, .0790))); C.n = 'semelle' + g; C.add(M(plan, lambda d, P: su(np.maximum(d, np.abs(P[..., 1] - .0165 - .010 * ss1(-.10, -.17, P[..., 2] - o[2])) - .0150), 9., .001), lambda d, P: d + .0012 * (np.abs(P[..., 1] - .021) < .0016), lambda d, P: np.where(P[..., 1] < .006, d + .0022 * (np.sin((P[..., 2] - o[2]) * 420) > .2), d)), SOLE, .0040, b)
    lan = ell(p(0, .105, -.034), (.0215, .034, .0075), rx(.62)); C.n = 'languette' + g; C.add(lan, SHOE, .0036, b)
    for i in range(5):
        t = i / 4; zz, yy = -.036 - .050 * t, .1060 - .0270 * t; wv = .0200 - .001 * i; u = np.linspace(-1, 1, 11); P = np.stack([o[0] + u * wv, np.full(11, yy) - .0085 * u * u - .001, o[2] + zz + .004 * u * (1 if i % 2 else -1)], 1); C.n = 'lacet' + g; C.tube(P, .0024, STR, b, 6)
    for k in (-1, 1): u = np.linspace(0, np.pi * 1.9, 16); B_ = np.stack([o[0] + k * (.004 + .0165 * np.sin(u / 2) ** 1. * (1 - .1 * np.cos(u))), .1100 + .0040 * np.sin(u) - .010 * np.sin(u / 2), o[2] - .036 - .010 * np.sin(u)], 1); C.tube(B_, .0021, STR, b, 6)
D = {'J': np.array(J), 'par': np.array(PARE), 'nom': np.array(NOM)}
for k, L in out.items():
    v = np.concatenate([x[0] for x in L]); o = np.cumsum([0] + [len(x[0]) for x in L]); D['v_' + k] = v; D['f_' + k] = np.concatenate([x[1] + o[i] for i, x in enumerate(L)]); D['m_' + k] = np.concatenate([x[2] for x in L]); D['b_' + k] = np.concatenate([np.full(len(x[0]), NOM.index(x[3]) if x[3] else -1) for x in L])
D['tete_c'] = c; D['K'] = K; os.makedirs('build/rato', exist_ok=True); np.savez('build/rato/base.npz', **D); print(len(J), 'os', {k: len(D['v_' + k]) for k in out})
