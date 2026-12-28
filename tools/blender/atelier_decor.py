# Atelier du Garage Hélios : modèle et lumière précalculée (Cycles).
# python tools/blender/atelier_images.py (logo, affiches), puis :
# blender -b --factory-startup --python tools/blender/atelier_decor.py -- vue   (aperçu)   |   -- cuire   (maillage + lumière dans game/assets/decor)
# Repère du jeu : x à droite, y en haut, z vers la caméra. La voiture est à l'origine.
import bpy, sys, os, math, struct, time, numpy as np
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); OUT = R + '/game/assets/decor/'; TMP = R + '/build/decor/'; MODE = sys.argv[-1]; os.makedirs(OUT, exist_ok=True); os.makedirs(TMP, exist_ok=True)
A = lambda *q: np.array(q, float); PI = math.pi; rng = np.random.default_rng(7)
# matières : numéro lu par le shader (alpha du sommet)
MUR, BETON, SOL, LAQUE, ACIER, GOMME, BOIS, TUBE, VERNI, PLAFOND, IMAGE, NEON, VERRE, DEHORS, CHROME, TISSU, ECRAN, PERFO = range(18)
EMIS = {TUBE: 1., NEON: 1., ECRAN: 1.}
P, F, M, C, U, PI_, GR, DIR = [], [], [], [], [], [], [], []; nb = 0; piece = 0; groupe = 0; force = None # groupe : 0 fixe, 1 retiré pour les très gros véhicules, 2 jamais vu (hors export)
BLANC = (.80, .79, .76); GRIS = (.30, .31, .33); NOIR = (.028, .029, .032); ANTH = (.075, .080, .088); OR = (.86, .42, .055); ROUGE = (.42, .022, .018); CREME = (.74, .68, .56); ALU = (.62, .63, .65); JAUNE = (.80, .52, .03)
T = [np.eye(4)] # pile de repères
class pose: # with pose((x, y, z), rotation autour de y)
    def __init__(s, p, ry=0., rx=0., rz=0.):
        c, n = math.cos(ry), math.sin(ry); Y = np.array([[c, 0, n], [0, 1, 0], [-n, 0, c]]); c, n = math.cos(rx), math.sin(rx); X = np.array([[1, 0, 0], [0, c, -n], [0, n, c]]); c, n = math.cos(rz), math.sin(rz); Z = np.array([[c, -n, 0], [n, c, 0], [0, 0, 1]]); s.m = np.eye(4); s.m[:3, :3] = Y @ X @ Z; s.m[:3, 3] = p
    def __enter__(s): T.append(T[-1] @ s.m)
    def __exit__(s, *a): T.pop()
def add(v, f, m, c, uv=None):
    global nb, piece
    v = np.asarray(v, float); m4 = T[-1]; v = v @ m4[:3, :3].T + m4[:3, 3]; P.append(v); F.extend([[int(i) + nb for i in q] for q in f]); M.extend([m] * len(f)); PI_.extend([piece] * len(f)); GR.extend([groupe] * len(f)); DIR.extend([force] * len(f)); piece += 1; C.append(np.tile(np.array(c, float), (len(v), 1))); U.append(np.zeros((len(v), 2)) if uv is None else np.asarray(uv, float)); nb += len(v)
def box(c, s, m, col, b=.008): # pavé chanfreiné
    c, h = A(*c), A(*s) / 2; b = min(b, h.min() * .45); V = []; I = {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                S = A(sx, sy, sz)
                for ax in range(3): q = h - b; q[ax] = h[ax]; I[(sx, sy, sz, ax)] = len(V); V.append(c + S * q)
    f = []
    def face(L):
        p = np.array([V[i] for i in L]); n = np.cross(p[1] - p[0], p[2] - p[0]); f.append(L if n @ (p.mean(0) - c) > 0 else L[::-1])
    for ax in range(3):
        o = [i for i in range(3) if i != ax]
        for s_ in (-1, 1):
            L = []
            for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)): k = [0, 0, 0]; k[ax] = s_; k[o[0]] = u; k[o[1]] = w; L.append(I[(*k, ax)])
            face(L)
        for u in (-1, 1):
            for w in (-1, 1):
                k = [0, 0, 0]; k[o[0]] = u; k[o[1]] = w; k[ax] = -1; k2 = list(k); k2[ax] = 1; face([I[(*k, o[0])], I[(*k, o[1])], I[(*k2, o[1])], I[(*k2, o[0])]])
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1): face([I[(sx, sy, sz, a)] for a in range(3)])
    add(V, f, m, col)
def base(d): d = d / np.linalg.norm(d); a = A(0, 1, 0) if abs(d[1]) < .9 else A(1, 0, 0); u = np.cross(a, d); u /= np.linalg.norm(u); return u, np.cross(d, u), d
def cyl(p0, p1, r, m, col, n=20, r1=None, cap=True):
    p0, p1 = A(*p0), A(*p1); u, w, d = base(p1 - p0); r1 = r if r1 is None else r1; a = np.arange(n) / n * 2 * PI; ring = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; V = np.concatenate([p0 + ring * r, p1 + ring * r1]); f = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    if cap: f += [list(range(n))[::-1], list(range(n, 2 * n))]
    add(V, f, m, col)
def tube(L, r, m, col, n=8): # tuyau le long d'une ligne
    L = [A(*q) for q in L]; V = []; f = []; u0 = None
    for i, p in enumerate(L):
        d = L[min(i + 1, len(L) - 1)] - L[max(i - 1, 0)]; d /= np.linalg.norm(d)
        if u0 is None: u0 = base(d)[0]
        u0 = u0 - d * (u0 @ d); u0 /= np.linalg.norm(u0); w = np.cross(d, u0); a = np.arange(n) / n * 2 * PI; V += list(p + (np.cos(a)[:, None] * u0 + np.sin(a)[:, None] * w) * r)
    for i in range(len(L) - 1): f += [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for j in range(n)]
    f += [list(range(n))[::-1], [(len(L) - 1) * n + j for j in range(n)]]; add(V, f, m, col)
def courbe(pts, n=24): # Catmull-Rom
    p = np.array([pts[0], *pts, pts[-1]], float); r = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n // (len(pts) - 1) + 1)[(1 if i > 1 else 0):]: r.append(.5 * ((2 * p[i]) + (-p[i - 1] + p[i + 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (-p[i - 1] + 3 * p[i] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return r
def tour(prof, p, ax, m, col, n=32, ferme=False): # solide de révolution : prof = [(rayon, hauteur)]
    u, w, d = base(A(*ax)); p = A(*p); a = np.arange(n) / n * 2 * PI; ring = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; V = np.concatenate([p + d * h + ring * max(r, 1e-4) for r, h in prof]); k = len(prof); f = [[i * n + j, i * n + (j + 1) % n, ((i + 1) % k) * n + (j + 1) % n, ((i + 1) % k) * n + j] for i in range(k if ferme else k - 1) for j in range(n)]; add(V, f, m, col)
def quad(p, u, v, m, col, uv=(0, 0, 1, 1)): # rectangle p, p+u, p+u+v, p+v ; normale u x v ; uv : x0, y0 (haut), x1, y1
    p, u, v = A(*p), A(*u), A(*v); x0, y0, x1, y1 = uv; add([p, p + u, p + u + v, p + v], [[0, 1, 2, 3]], m, col, [(x0, y1), (x1, y1), (x1, y0), (x0, y0)])
import json
IM = json.load(open(TMP + 'images.json')) if os.path.exists(TMP + 'images.json') else {}
def image(nom, c, l, ry=0., m=IMAGE, cadre=None, dy=0.): # panneau plat, face vers +z avant rotation ; l : largeur en mètres
    x0, y0, x1, y1, ra = IM[nom]; h = l / ra
    with pose(c, ry):
        if cadre: box((0, 0, -.012), (l + .05, h + .05, .03), LAQUE, cadre, .006)
        quad((-l / 2, -h / 2, .008), (l, 0, 0), (0, h, 0), m, (.9, .9, .9), (x0, y0, x1, y1))
# ---------- pièce ----------
X0, X1, Z0, Z1, H = -11., 11., -8.5, 11.5, 5.6
def mur(x0, x1, y0, y1): box(((x0 + x1) / 2, (y0 + y1) / 2, Z0 - .2), (x1 - x0, y1 - y0, .4), MUR, BLANC, .002)
for q in ((X0 - .4, -3.4, 0, H), (-3.4, 1.6, 4., H), (1.6, 3.4, 0, H), (3.4, 9., 4.2, H), (9., X1 + .4, 0, H)): mur(*q)
box((X0 - .2, H / 2, (Z0 + Z1) / 2), (.4, H, Z1 - Z0), MUR, BLANC, .002); box((X1 + .2, H / 2, (Z0 + Z1) / 2), (.4, H, Z1 - Z0), MUR, BLANC, .002)
groupe = 2; box((0, H / 2, Z1 + .2), (X1 - X0 + .8, H, .4), MUR, BLANC, .002); groupe = 0
def soubassement(x0, x1): box(((x0 + x1) / 2, .66, Z0 + .012), (x1 - x0, 1.32, .03), LAQUE, ANTH, .003); box(((x0 + x1) / 2, 1.345, Z0 + .016), (x1 - x0, .05, .036), LAQUE, OR, .003); box(((x0 + x1) / 2, .07, Z0 + .022), (x1 - x0, .14, .05), GOMME, NOIR, .004)
for q in ((X0, -3.62), (1.82, 3.18), (9.22, X1)): soubassement(*q)
for x, s in ((X0, 1), (X1, -1)): zc, zl = (Z0 + Z1) / 2, Z1 - Z0; box((x + s * .012, .66, zc), (.03, 1.32, zl), LAQUE, ANTH, .003); box((x + s * .016, 1.345, zc), (.036, .05, zl), LAQUE, OR, .003); box((x + s * .022, .07, zc), (.05, .14, zl), GOMME, NOIR, .004)
# sol : grande dalle, joints et caniveau faits dans le shader ; trou du plateau tournant
def sol():
    n = 96; a = np.arange(n) / n * 2 * PI; r = 3.72; I = np.stack([np.cos(a) * r, np.zeros(n), np.sin(a) * r], 1); t = np.minimum(np.where(np.cos(a) > 0, X1, -X0) / np.maximum(np.abs(np.cos(a)), 1e-6), np.where(np.sin(a) > 0, Z1, -Z0) / np.maximum(np.abs(np.sin(a)), 1e-6)); E = np.stack([np.cos(a) * t, np.zeros(n), np.sin(a) * t], 1); K = [(X0, Z0), (X1, Z0), (X1, Z1), (X0, Z1)]
    V = np.concatenate([I, E]); f = [[i, n + i, n + (i + 1) % n, (i + 1) % n][::-1] for i in range(n)]; add(V, f, SOL, (.42, .43, .44))
    for x, z in K: # coins laissés vides par la projection radiale
        i = int(np.argmin(np.hypot(E[:, 0] - x, E[:, 2] - z))); L = [E[(i + q) % n] for q in (-1, 0, 1)]; V = np.array([A(x, 0, z), *L]); add(V, [f if np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])[1] > 0 else f[::-1] for f in ([0, 2, 1], [0, 3, 2]) if abs(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])[1]) > 1e-6], SOL, (.42, .43, .44))
force = 'sol'; sol(); force = None
tour([(3.70, -.004), (3.70, .010), (3.78, .010), (3.80, 0.)], (0, 0, 0), (0, 1, 0), ACIER, ALU, 128)
# rideaux métalliques
def rideau(x0, x1, y0, y1, col, z=Z0 - .12): # lames bombées
    pas = .105; n = int(round((y1 - y0) / pas)); V = []; f = []
    for i in range(n):
        for k in range(6): t = k / 5; y = y0 + (i + t) * (y1 - y0) / n; d = .020 * math.sin(t * PI) ** .6 if k not in (0, 5) else -.006; V += [(x0, y, z + d), (x1, y, z + d)]
    for i in range(len(V) // 2 - 1): f.append([2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2])
    global force
    force = 2; add(V, f, LAQUE, col); force = None
rideau(-3.4, 1.6, .10, 4.0, (.16, .17, .185)); box((-.9, .06, Z0 - .11), (5.0, .12, .07), LAQUE, OR, .01); box((-.9, .012, Z0 - .11), (5.0, .024, .05), GOMME, NOIR); [box((x, .34, Z0 - .07), (.16, .03, .03), ACIER, ALU) for x in (-1.6, -.2)]
rideau(3.4, 9.0, 3.72, 4.2, (.16, .17, .185)); box((6.2, 3.69, Z0 - .11), (5.6, .10, .07), LAQUE, OR, .01)
for x0, x1, h in ((-3.4, 1.6, 4.), (3.4, 9., 4.2)):
    for x, s in ((x0, 1), (x1, -1)): box((x + s * .02, h / 2, Z0 - .10), (.10, h, .16), LAQUE, ANTH, .006); box((x - s * .06, h / 2, Z0 + .03), (.14, h, .08), LAQUE, ANTH, .01)
    box(((x0 + x1) / 2, h + .22, Z0 + .17), (x1 - x0 + .3, .46, .38), LAQUE, ANTH, .03); box((x1 + .02, h + .22, Z0 + .20), (.18, .30, .30), LAQUE, OR, .02); box(((x0 + x1) / 2, h + .22, Z0 + .365), (x1 - x0 + .1, .02, .012), LAQUE, OR, .003)
# dehors : dalle, bordure, potelets
box((6.2, -.06, Z0 - 4.4), (14, .1, 8.4), DEHORS, (.42, .40, .37), .002); box((6.2, .02, Z0 - 8.4), (14, .16, .22), DEHORS, (.55, .53, .50), .02)
for x in (3.75, 8.65): cyl((x, 0, Z0 - .95), (x, .95, Z0 - .95), .07, LAQUE, JAUNE, 20); tour([(.07, 0), (.066, .03), (.04, .06), (0, .07)], (x, .95, Z0 - .95), (0, 1, 0), LAQUE, JAUNE, 20); cyl((x, .60, Z0 - .95), (x, .74, Z0 - .95), .0715, LAQUE, NOIR, 20)
# poteaux en I et tubes verticaux
def poteau(x, z, ry=0., lum=True):
    with pose((x, 0, z), ry):
        box((0, H / 2, 0), (.20, H, .016), LAQUE, ANTH, .003); [box((s * .10, H / 2, 0), (.018, H, .22), LAQUE, ANTH, .003) for s in (-1, 1)]; box((0, .01, 0), (.36, .02, .36), ACIER, GRIS); [cyl((a, .02, b), (a, .05, b), .016, ACIER, ALU, 6) for a in (-.14, .14) for b in (-.14, .14)]
        for i in range(5): box((0, .12 + i * .2, 0), (.226, .1, .236), LAQUE, JAUNE if i % 2 == 0 else NOIR, .004)
        if lum: box((0, 2.72, .125), (.075, 2.5, .045), LAQUE, NOIR, .008); box((0, 2.72, .155), (.042, 2.42, .022), TUBE, (1., .97, .92), .009); [box((0, y, .15), (.06, .05, .05), GOMME, NOIR) for y in (1.48, 3.96)]
for x in (-3.86, 2.5, 9.55): poteau(x, Z0 + .17)
for z in (-3.6, 1.4, 6.4): poteau(X0 + .16, z, PI / 2); poteau(X1 - .16, z, -PI / 2)
# charpente : bac acier, poutrelles, gaines, chemins de câbles
xs = np.arange(X0, X1 + .01, .11); V = []; f = []
for i, x in enumerate(xs): y = H - (.05 if (i // 2) % 2 else 0.); V += [(x, y, Z0), (x, y, Z1)]
for i in range(len(xs) - 1): f.append([2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1])
force = 1; add(V, f, PLAFOND, (.20, .205, .215)); force = None
def poutre(p, l, h, axe):
    ry = 0 if axe == 'x' else PI / 2
    with pose(p, ry): box((0, 0, 0), (l, h, .014), LAQUE, ANTH, .002); [box((0, s * h / 2, 0), (l, .018, .16), LAQUE, ANTH, .003) for s in (-1, 1)]
for z in (-6.9, -3.6, 1.4, 6.4): poutre((0, H - .24, z), X1 - X0, .34, 'x')
for x in (-6.4, 6.4): poutre((x, H - .12, 1.5), Z1 - Z0, .18, 'z')
def gaine(p0, p1, r): # gaine spiralée
    p0, p1 = A(*p0), A(*p1); n = int(np.linalg.norm(p1 - p0) / .14); u, w, d = base(p1 - p0); tour([(r + (.007 if i % 2 else 0), i * np.linalg.norm(p1 - p0) / n) for i in range(n + 1)], p0, d, ACIER, (.50, .51, .53), 28)
gaine((X0, 4.75, -5.4), (X1, 4.75, -5.4), .24)
for x in (-7.6, -.9, 6.2): cyl((x, 4.56, -5.4), (x, 4.28, -5.4), .13, ACIER, (.5, .51, .53), 24, .19); [cyl((x + s * .9, 4.95, -5.4), (x + s * .9, H, -5.4), .006, ACIER, GRIS, 6) for s in (-1, 1)]
box((0, 4.72, -7.7), (X1 - X0, .012, .26), ACIER, GRIS); [box((0, 4.76, -7.7 + s * .13), (X1 - X0, .08, .008), ACIER, GRIS, .002) for s in (-1, 1)]
for i in range(5): tube([(x, 4.735 + .006 * math.sin(x * 2 + i), -7.79 + i * .042) for x in np.linspace(X0, X1, 30)], .014, GOMME, [NOIR, NOIR, (.5, .12, .03), NOIR, (.03, .10, .35)][i], 6)
# réglettes au-dessus du fond
for x in (-8., -4.6, -1.0, 4.4, 8.):
    box((x, 4.42, -6.3), (1.62, .05, .15), LAQUE, (.7, .7, .7), .012); [box((x, 4.385, -6.3 + s * .04), (1.54, .026, .034), TUBE, (1., .96, .90), .010) for s in (-1, 1)]; [cyl((x + s * .7, 4.44, -6.3), (x + s * .7, H, -6.3), .004, ACIER, GRIS, 6) for s in (-1, 1)]
# éclairage hexagonal au-dessus de la voiture
def hexas():
    s = .98; y = 4.52; E = {}
    for q in range(-3, 4):
        for r in range(-2, 3):
            cx = 1.5 * s * q; cz = math.sqrt(3) * s * (r + (q % 2) * .5) - .3
            if abs(cx) > 4.6 or abs(cz) > 3.4: continue
            K = [(round(cx + s * math.cos(k * PI / 3), 3), round(cz + s * math.sin(k * PI / 3), 3)) for k in range(6)]
            for k in range(6): a, b = K[k], K[(k + 1) % 6]; E[tuple(sorted((a, b)))] = 1
    N = {}
    for a, b in E:
        a_, b_ = A(a[0], y, a[1]), A(b[0], y, b[1]); d = (b_ - a_) / np.linalg.norm(b_ - a_); ry = -math.atan2(d[2], d[0]); l = np.linalg.norm(b_ - a_) - .10
        with pose((a_ + b_) / 2, ry): box((0, .012, 0), (l, .022, .036), LAQUE, (.75, .75, .75), .004); box((0, -.010, 0), (l, .026, .030), TUBE, (1., .985, .96), .010)
        N[a] = 1; N[b] = 1
    for k, (x, z) in enumerate(N): cyl((x, y - .018, z), (x, y + .03, z), .042, LAQUE, (.7, .7, .7), 12); (cyl((x, y, z), (x, H - .05, z), .003, ACIER, GRIS, 5) if k % 4 == 0 else None)
hexas()
# ---------- pont élévateur à deux colonnes ----------
groupe = 1
PONT = ((-7.1, 0, -4.05), 1.02); HP = 1.62
with pose(PONT[0], .12):
    for s in (-1, 1):
        x = s * 1.62; box((x, .012, 0), (.46, .024, .62), LAQUE, ANTH, .004); [cyl((x + a, .024, b), (x + a, .055, b), .016, ACIER, ALU, 6) for a in (-.17, .17) for b in (-.25, .25)]
        box((x + s * .10, 1.85, 0), (.02, 3.7, .34), LAQUE, OR, .004); [box((x, 1.85, b * .16), (.21, 3.7, .02), LAQUE, OR, .004) for b in (-1, 1)]; [box((x - s * .10, 1.85, b * .125), (.02, 3.7, .06), LAQUE, OR, .004) for b in (-1, 1)]
        box((x + s * .02, 1.85, 0), (.05, 3.6, .05), ACIER, ALU); cyl((x + s * .02, .1, .07), (x + s * .02, 3.6, .07), .012, ACIER, ALU, 8)
        box((x - s * .06, HP - .12, 0), (.24, .52, .23), LAQUE, ANTH, .012)
        for b in (-1, 1): # bras télescopiques et patins
            p0, p1 = A(x - s * .12, HP - .20, b * .10), A(s * .62, HP - .20, b * .98); d = p1 - p0; l = np.linalg.norm(d); ry = -math.atan2(d[2], d[0])
            with pose((p0 + p1) / 2, ry): box((-l * .16, 0, 0), (l * .70, .09, .10), LAQUE, ANTH, .008); box((l * .22, 0, 0), (l * .56, .062, .070), ACIER, GRIS, .006)
            cyl(p1 + A(0, -.05, 0), p1 + A(0, .13, 0), .034, ACIER, ALU, 16); cyl(p1 + A(0, .13, 0), p1 + A(0, .175, 0), .066, GOMME, NOIR, 20)
            cyl(p0 + A(0, -.08, 0), p0 + A(0, .09, 0), .045, ACIER, ALU, 16)
    box((0, 3.74, 0), (3.5, .10, .26), LAQUE, OR, .01); box((0, 3.665, 0), (3.1, .05, .05), GOMME, JAUNE)
    box((1.86, 1.5, .02), (.16, .46, .22), LAQUE, (.55, .56, .58), .012); cyl((1.86, 1.74, .02), (1.86, 2.10, .02), .085, LAQUE, ANTH, 24); [box((1.86, 1.80 + i * .045, .02), (.19, .010, .19), LAQUE, ANTH, .002) for i in range(6)]; box((1.95, 1.56, .05), (.03, .16, .11), GOMME, NOIR); cyl((1.965, 1.60, .05), (1.985, 1.60, .05), .02, VERNI, (.05, .5, .08), 14); cyl((1.965, 1.53, .05), (1.985, 1.53, .05), .02, VERNI, ROUGE, 14)
    tube(courbe([(1.80, 1.5, .14), (1.72, 2.4, .19), (1.72, 3.5, .19), (1.3, 3.83, .06), (-1.3, 3.83, .06), (-1.7, 3.5, .19), (-1.7, 1.7, .19)], 60), .010, GOMME, NOIR, 6)
groupe = 0
# ---------- mur du fond à gauche : établi, servantes, panneau d'outils ----------
def servante(x, z, l, h, nt, col, ry=0., roul=False, prof=.56):
    with pose((x, 0, z), ry):
        y0 = .14 if roul else .09; box((0, (y0 + h) / 2, 0), (l, h - y0, prof), VERNI, col, .012); H_ = [.20, .20, .15, .12, .095, .075, .075][:nt]; k = (h - y0 - .05) / (sum(H_)); y = y0 + .015
        for q in H_:
            q *= k; box((0, y + q / 2, prof / 2 + .004), (l - .05, q - .012, .018), VERNI, col, .006); box((0, y + q - .026, prof / 2 + .020), (l - .09, .018, .020), CHROME, ALU, .005); y += q
        box((0, h + .016, 0), (l + .03, .035, prof + .03), GOMME if roul else ACIER, NOIR if roul else ALU, .008)
        if roul:
            for a in (-1, 1):
                for b in (-1, 1): cyl((a * (l / 2 - .08) - .018, .065, b * (prof / 2 - .08)), (a * (l / 2 - .08) + .018, .065, b * (prof / 2 - .08)), .062, GOMME, NOIR, 18); box((a * (l / 2 - .08), .125, b * (prof / 2 - .08)), (.06, .04, .07), ACIER, GRIS)
            tube([(l / 2 + .0, h - .14, -.2), (l / 2 + .06, h - .12, -.2), (l / 2 + .06, h - .12, .2), (l / 2, h - .14, .2)], .013, CHROME, ALU)
        else: box((0, .045, 0), (l, .09, prof - .06), GOMME, NOIR)
zb = Z0 + .36
for i in range(6): servante(-10.40 + i * 1.06 + .02, zb, 1.04, .90, [5, 7, 4, 7, 5, 6][i], ROUGE if i not in (2,) else (.05, .052, .058))
box((-7.73, .945, zb), (6.42, .05, .64), BOIS, (.30, .17, .075), .010)
box((-7.73, 1.50, Z0 + .045), (6.4, 1.02, .02), PERFO, (.16, .165, .175), .003); box((-7.73, .98 + .02, Z0 + .05), (6.4, .06, .03), ACIER, ALU)
for i in range(6): # meubles hauts
    x = -10.40 + i * 1.06 + .02; box((x, 2.42, Z0 + .20), (1.04, .60, .36), VERNI, ROUGE if i != 2 else (.05, .052, .058), .010); [box((x + s * .255, 2.42, Z0 + .385), (.49, .565, .014), VERNI, ROUGE if i != 2 else (.05, .052, .058), .006) for s in (-1, 1)]; [box((x + s * .05, 2.28, Z0 + .400), (.014, .18, .018), CHROME, ALU, .004) for s in (-1, 1)]
box((-7.73, 2.10, Z0 + .36), (6.3, .018, .03), TUBE, (1., .93, .82), .005); box((-7.73, 2.112, Z0 + .34), (6.36, .02, .08), LAQUE, ANTH, .004)
def cle(x, y, l, z=Z0 + .066): # clé mixte
    w = l * .11; box((x, y, z), (w * .55, l * .78, .008), CHROME, ALU, .003); tour([(w * .5, -.005), (w * .95, -.005), (w * .95, .005), (w * .5, .005)], (x, y - l * .42, z), (0, 0, 1), CHROME, ALU, 14, True)
    for s in (-1, 1): box((x + s * w * .62, y + l * .46, z), (w * .42, l * .13, .009), CHROME, ALU, .003)
    box((x, y + l * .40, z), (w * 1.5, l * .06, .009), CHROME, ALU, .003)
for i in range(12): cle(-10.55 + i * .082, 1.56, .30 - i * .013)
for i in range(7): x = -9.42 + i * .075; tour([(.004, 0), (.004, .11), (.013, .115), (.017, .14), (.015, .20), (.010, .225), (0, .228)], (x, 1.40, Z0 + .078), (0, 1, 0), VERNI, [OR, ROUGE, (.04, .10, .4), OR, NOIR, ROUGE, OR][i], 10)
for i in range(4): x = -8.70 + i * .15; cyl((x, 1.36, Z0 + .075), (x, 1.66, Z0 + .075), .012, BOIS, (.42, .26, .11), 10); box((x, 1.68, Z0 + .078), (.11 - .012 * i, .042, .042), ACIER, GRIS, .006)
for i in range(5): x = -7.98 + i * .13; [tube(courbe([(x + s * .028, 1.38, Z0 + .075), (x + s * .024, 1.48, Z0 + .075), (x - s * .002, 1.55, Z0 + .075), (x - s * .012, 1.62, Z0 + .075)], 9), .007, VERNI if True else ACIER, OR if i % 2 else ROUGE, 6) for s in (-1, 1)]
tour([(.14, -.012), (.16, -.012), (.16, .012), (.14, .012)], (-7.10, 1.62, Z0 + .075), (0, 0, 1), GOMME, (.02, .02, .02), 28, True); tour([(.10, -.010), (.115, -.010), (.115, .010), (.10, .010)], (-6.72, 1.66, Z0 + .075), (0, 0, 1), GOMME, OR, 24, True)
for i in range(9): x = -6.42 + i * .10; tour([(.0, 0), (.018 + .002 * (i % 4), 0), (.018 + .002 * (i % 4), .035), (.011, .036), (0, .036)], (x, 1.52, Z0 + .058), (0, 0, 1), CHROME, ALU, 14); tour([(.0, 0), (.015, 0), (.015, .035), (0, .036)], (x, 1.68, Z0 + .058), (0, 0, 1), CHROME, ALU, 14)
# sur l'établi : étau, écran de diagnostic, bidons, bombes, chiffon, lampe
with pose((-9.9, .97, zb + .10), .35): box((0, .03, 0), (.18, .05, .20), VERNI, (.03, .08, .25), .012); box((0, .12, -.04), (.12, .14, .10), VERNI, (.03, .08, .25), .014); box((0, .12, .09), (.12, .14, .06), VERNI, (.03, .08, .25), .014); box((0, .19, .032), (.13, .035, .07), ACIER, ALU); cyl((0, .08, .12), (0, .08, .26), .012, CHROME, ALU, 10); cyl((-.09, .08, .255), (.09, .08, .255), .007, CHROME, ALU, 8)
with pose((-6.35, .97, zb - .04), -.16):
    box((0, .012, .02), (.26, .02, .18), GOMME, NOIR, .006); box((0, .12, -.02), (.05, .22, .03), GOMME, NOIR); box((0, .37, 0), (.72, .43, .035), GOMME, NOIR, .010)
    if 'ecran' in IM: x0, y0, x1, y1, _ = IM['ecran']; quad((-.34, .175, .0185), (.68, 0, 0), (0, .39, 0), ECRAN, (.9, .9, .9), (x0, y0, x1, y1))
    box((.02, .012, .20), (.42, .018, .14), GOMME, NOIR, .005)
for i in range(11): x = -8.95 + (i % 6) * .082; z = zb - .16 + (i // 6) * .085; col = [ROUGE, OR, (.05, .12, .42), (.6, .6, .6), NOIR, (.05, .30, .10)][(i * 5) % 6]; tour([(.0, 0), (.032, .002), (.032, .165), (.026, .180), (.013, .187), (.013, .20), (0, .20)], (x, .97, z), (0, 1, 0), VERNI, col, 16); cyl((x, 1.17, z), (x, 1.205, z), .017, GOMME, (.7, .7, .7), 12)
for i, (x, col) in enumerate(((-8.02, (.55, .40, .03)), (-7.82, NOIR), (-7.60, (.05, .14, .45)))): box((x, 1.085, zb - .06), (.17, .23, .11), VERNI, col, .022); cyl((x - .05, 1.20, zb - .06), (x - .05, 1.235, zb - .06), .020, GOMME, OR, 12); box((x + .03, 1.215, zb - .06), (.08, .022, .03), VERNI, col, .008)
groupe = 1; servante(-3.95 - .9, -6.35, .74, .86, 6, OR, .25, True, .46)
with pose((-4.85, .90, -6.35), .25): box((-.12, .025, .03), (.24, .035, .16), VERNI, ROUGE, .008); cyl((.10, .012, -.05), (.32, .012, .08), .011, CHROME, ALU, 8); box((.18, .03, .12), (.09, .05, .06), GOMME, NOIR, .012)
groupe = 0
# ---------- pneus et jantes ----------
def pneu(p, ax, r=.33, w=.225, jante=True, col=ALU, n=36):
    h = w / 2; q = [(r * .66, -h * .80), (r * .74, -h * .98), (r * .88, -h), (r * .965, -h * .86), (r, -h * .62), (r, -h * .30), (r * .975, -h * .28), (r * .975, -h * .20), (r, -h * .18), (r, h * .18), (r * .975, h * .20), (r * .975, h * .28), (r, h * .30), (r, h * .62), (r * .965, h * .86), (r * .88, h), (r * .74, h * .98), (r * .66, h * .80)]; tour(q, p, ax, GOMME, (.022, .022, .023), n, True)
    if jante:
        tour([(r * .67, -h * .8), (r * .60, -h * .5), (r * .60, h * .55), (r * .67, h * .82), (r * .64, h * .84), (r * .57, h * .5)], p, ax, CHROME, col, n); u, v, d = base(A(*ax)); p = A(*p)
        for k in range(10): a = k * PI / 5; e = np.cos(a) * u + np.sin(a) * v; tube([p + d * h * .55 + e * r * .10, p + d * h * .62 + e * r * .35, p + d * h * .66 + e * r * .61], .016, CHROME, col, 6)
        tour([(0, h * .72), (r * .10, h * .70), (r * .13, h * .50), (r * .13, h * .2)][::-1], p, ax, CHROME, col, 18)
TJ = [ALU, (.05, .052, .056), (.55, .36, .12), ALU, (.75, .75, .74), (.05, .052, .056)]
with pose((X0 + .42, 0, -5.55), PI / 2): # rack contre le mur de gauche
    for x in (-1.9, 0, 1.9): [box((x, 1.35, z), (.05, 2.7, .05), LAQUE, OR, .005) for z in (-.24, .24)]
    for k, y in enumerate((.32, 1.10, 1.88, 2.66)):
        [box((0, y, z), (3.85, .07, .035), LAQUE, ANTH, .005) for z in (-.24, .24)]
        if k < 3: [pneu((-1.66 + i * .273 + (.10 if i > 6 else 0), y + .335, 0), (1, 0, 0), .32, .235, i % 3 != 1, TJ[(i + k) % 6], 28) for i in range(13) if (i * 7 + k * 3) % 11 != 4]
for k in range(4): pneu((3.0 - .52, .115 + k * .232, -7.35 + .02 * (k % 2)), (0, 1, 0), .335, .23, False)
for k in range(3): pneu((1.72, .115 + k * .232, -7.55 + .03 * (k % 2)), (0, 1, 0), .33, .23, k == 2, (.55, .36, .12))
# jantes exposées au mur de droite, dévidoirs
for i in range(3):
    for k in range(2): z = -7.2 + i * 1.02; y = 2.0 + k * .98; box((X1 - .03, y, z), (.04, .16, .16), LAQUE, ANTH); pneu((X1 - .20, y, z), (-1, 0, 0), .40, .24, True, TJ[(i * 2 + k) % 6], 40)
for z in (-2.6, -1.7): tour([(.0, -.09), (.25, -.09), (.25, -.075), (.10, -.07), (.10, .07), (.25, .075), (.25, .09), (0, .09)], (X1 - .30, 3.1, z), (0, 0, 1), LAQUE, OR, 28); [tour([(.13 + .03 * j, -.066 + .022 * (i % 6)), (.13 + .03 * j + .02, -.066 + .022 * (i % 6))], (X1 - .30, 3.1, z), (0, 0, 1), GOMME, NOIR, 20) for j in range(3) for i in range(6)]; box((X1 - .08, 3.1, z), (.14, .34, .22), LAQUE, ANTH); tube(courbe([(X1 - .54, 3.05, z), (X1 - .56, 2.2, z + .03), (X1 - .50, 1.35, z)], 14), .011, GOMME, NOIR, 6)
# équilibreuse, compresseur, fûts, extincteur, armoire électrique
groupe = 1
with pose((9.9, 0, -5.3), -.75):
    box((0, .42, 0), (.95, .84, .55), VERNI, (.62, .62, .60), .03); box((0, .86, 0), (.98, .05, .58), GOMME, NOIR, .012); box((-.18, 1.18, -.18), (.50, .40, .10), GOMME, NOIR, .02); cyl((.44, .68, 0), (.80, .68, 0), .028, CHROME, ALU, 16); pneu((.68, .68, 0), (1, 0, 0), .34, .22, True, ALU); box((0, .16, .278), (.9, .05, .01), LAQUE, OR)
    if 'ecran2' in IM: x0, y0, x1, y1, _ = IM['ecran2']; quad((-.40, 1.02, -.128), (.44, 0, 0), (0, .32, 0), ECRAN, (.9, .9, .9), (x0, y0, x1, y1))
groupe = 0
with pose((X0 + .55, 0, -2.45), PI / 2):
    tour([(0, -.72), (.13, -.70), (.235, -.60), (.25, -.5), (.25, .5), (.235, .60), (.13, .70), (0, .72)], (0, .46, 0), (1, 0, 0), VERNI, OR, 32); [box((s * .45, .16, z), (.06, .22, .05), LAQUE, ANTH) for s in (-1, 1) for z in (-.16, .16)]; box((-.18, .76, 0), (.36, .10, .30), LAQUE, ANTH); cyl((-.36, .93, 0), (-.02, .93, 0), .125, LAQUE, ANTH, 24); [box((-.32 + i * .05, .93, 0), (.012, .29, .29), LAQUE, ANTH, .004) for i in range(6)]; box((.34, .95, 0), (.24, .26, .22), LAQUE, GRIS, .02); cyl((.34, 1.08, 0), (.34, 1.20, 0), .05, ACIER, ALU, 16); [tour([(0, .02), (.045, .02), (.045, 0)], (.62, .72 + .12 * i, .12), (0, 0, 1), CHROME, ALU, 18) for i in range(2)]
for (x, z, col) in ((-10.4, -1.25, (.04, .10, .30)), (-9.75, -1.15, ROUGE)): tour([(0, 0), (.285, 0), (.295, .02), (.285, .04), (.285, .28), (.297, .295), (.285, .31), (.285, .57), (.297, .585), (.285, .60), (.285, .84), (.295, .87), (.275, .87), (.27, .85), (0, .85)], (x, 0, z), (0, 1, 0), LAQUE, col, 36); cyl((x + .15, .85, z), (x + .15, .875, z), .035, ACIER, ALU, 14)
with pose((9.95, 0, Z0 + .13)): tour([(0, 0), (.078, .01), (.080, .05), (.080, .44), (.066, .50), (.03, .53), (.03, .57), (0, .57)], (0, .55, 0), (0, 1, 0), VERNI, (.55, .02, .015), 24); box((0, 1.15, .02), (.05, .05, .12), GOMME, NOIR); tube(courbe([(.03, 1.13, 0), (.13, 1.05, .02), (.11, .80, .04), (.09, .70, .05)], 15), .011, GOMME, NOIR, 6)
with pose((10.5, 1.75, Z0 + .10)): box((0, 0, 0), (.62, .84, .20), LAQUE, (.55, .56, .56), .015); box((0, 0, .105), (.57, .79, .014), LAQUE, (.58, .59, .59), .006); box((.22, 0, .12), (.03, .12, .02), GOMME, NOIR); [cyl((-.18 + i * .12, .28, .11), (-.18 + i * .12, .28, .13), .018, VERNI, [(.05, .5, .08), JAUNE, ROUGE][i], 12) for i in range(3)]
[tube([(10.35 + i * .10, 2.17, Z0 + .06), (10.35 + i * .10, 4.70, Z0 + .06)], .014, ACIER, ALU, 8) for i in range(4)]; tube([(9.30, 1.9, Z0 + .04), (9.30, 4.6, Z0 + .04)], .016, ACIER, ALU, 8)
# cric rouleur, planche de visite, cônes, tabouret, moteur sur chèvre (le moteur est posé par le jeu)
groupe = 1
with pose((-3.15, 0, -4.55), .9):
    [box((s * .15, .13, .05), (.025, .11, .66), VERNI, ROUGE, .008) for s in (-1, 1)]; box((0, .16, -.22), (.30, .06, .20), VERNI, ROUGE, .01); box((0, .19, .18), (.10, .05, .40), VERNI, ROUGE, .01); cyl((0, .20, .36), (0, .235, .36), .055, GOMME, NOIR, 18); [cyl((s * .15 - .03, .055, z), (s * .15 + .03, .055, z), .053, ACIER, GRIS, 16) for s in (-1, 1) for z in (.33, -.25)]; tube([(0, .18, -.28), (0, .55, -.62), (0, .98, -.92)], .016, CHROME, ALU, 10); cyl((0, .98, -.92), (0, 1.10, -1.01), .022, GOMME, NOIR, 12)
for x, z in ((3.35, -7.25), (9.15, -7.3), (3.05, -6.8)): box((x, .015, z), (.36, .03, .36), GOMME, (.70, .13, .02), .01); tour([(.13, .03), (.095, .20), (.0925, .20), (.070, .32), (.068, .32), (.03, .52), (.022, .53), (0, .53)], (x, 0, z), (0, 1, 0), GOMME, (.80, .15, .02), 24); tour([(.0965, .20), (.0715, .32)], (x, 0, z), (0, 1, 0), GOMME, (.85, .85, .85), 24)
with pose((-5.95, 0, -6.95), .3): tour([(0, .60), (.17, .60), (.18, .625), (.175, .66), (0, .665)], (0, 0, 0), (0, 1, 0), GOMME, NOIR, 24); cyl((0, .2, 0), (0, .6, 0), .022, CHROME, ALU, 14); [tube([(0, .20, 0), (.22 * math.cos(k), .06, .22 * math.sin(k))], .014, CHROME, ALU, 8) for k in np.arange(5) * 2 * PI / 5]; [cyl((.22 * math.cos(k), .0, .22 * math.sin(k)), (.22 * math.cos(k), .05, .22 * math.sin(k)), .025, GOMME, NOIR, 10) for k in np.arange(5) * 2 * PI / 5]
CHEVRE = (-1.15, 0, -6.75)
with pose(CHEVRE, .5):
    [box((s * .30, .10, .05), (.06, .06, 1.0), VERNI, OR, .008) for s in (-1, 1)]; box((0, .10, -.42), (.66, .06, .06), VERNI, OR, .008); box((0, .48, -.42), (.08, .78, .08), VERNI, OR, .01); cyl((0, .80, -.46), (0, .80, -.22), .055, VERNI, OR, 20); [cyl((s * .30 - .02, .045, z), (s * .30 + .02, .045, z), .045, GOMME, NOIR, 14) for s in (-1, 1) for z in (-.42, .50)]; [tube([(0, .80, -.22), (a, .80 + b, -.10)], .014, ACIER, ALU, 6) for a in (-.16, .16) for b in (-.12, .12)]
    # moteur en réparation, tenu par la chèvre
    with pose((0, .78, .16), 0, 0):
        box((0, -.05, 0), (.26, .30, .50), ACIER, (.42, .43, .45), .015); box((0, -.24, .02), (.22, .09, .42), LAQUE, NOIR, .02); box((0, -.02, -.27), (.34, .34, .05), ACIER, (.45, .46, .48), .02)
        for a in (-1, 1):
            with pose((a * .155, .14, 0), 0, 0, -a * .72): box((0, 0, 0), (.17, .16, .47), ACIER, (.50, .51, .53), .012); box((0, .105, 0), (.15, .06, .45), VERNI, ROUGE, .018); [cyl((0, .13, -.16 + k * .107), (0, .16, -.16 + k * .107), .018, GOMME, NOIR, 10) for k in range(4)]
            for k in range(4): z = -.17 + k * .113; tube(courbe([(a * .24, .10, z), (a * .34, .04, z), (a * .33, -.10, z + .02), (a * .27, -.22, -.12)], 12), .019, CHROME, (.52, .44, .36), 8)
        box((0, .22, 0), (.16, .09, .40), ACIER, ALU, .02); cyl((0, .27, .05), (0, .33, .05), .075, CHROME, ALU, 24)
        for x, y, r in ((0, -.12, .085), (-.11, .03, .055), (.12, .05, .060), (0, .13, .050)): tour([(0, 0), (r, 0), (r * .86, .012), (r * .86, .022), (r, .034), (r * .4, .034), (0, .030)], (x, y, .255), (0, 0, 1), ACIER, (.35, .36, .38), 28)
groupe = 0
# ---------- enseigne, néon, affiches ----------
def lettres(txt, c, h, prof, m, col, ry=0., fonte=R + '/game/assets/ui/aileron.ttf'):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = txt; cu.font = bpy.data.fonts.load(fonte, check_existing=True); cu.size = h; cu.extrude = prof / 2; cu.offset = .010 * h; cu.bevel_depth = min(.004, prof * .2); cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 4; o = bpy.data.objects.new('t', cu); bpy.context.collection.objects.link(o); d = bpy.context.evaluated_depsgraph_get(); me = o.evaluated_get(d).to_mesh(); V = np.array([v.co[:] for v in me.vertices]); f = [list(q.vertices) for q in me.polygons]
    with pose(c, ry): add(V, f, m, col)
    bpy.data.objects.remove(o)
ex, ey, ez = -.9, 2.62, Z0 - .094; PEINT = (.62, .56, .44) # nom du garage peint sur le rideau fermé
lettres('HELIOS', (ex + .52, ey, ez), .86, .004, LAQUE, PEINT); lettres('PORT-SOLANE', (ex + .52, ey - .56, ez), .26, .004, LAQUE, OR)
with pose((ex + .52 - .955, ey + .43, ez), 0, 0, .45): box((0, 0, 0), (.19, .055, .012), LAQUE, PEINT, .002) # accent du É
c = A(ex - 1.72, ey - .10, ez); tour([(.19, -.006), (.19, .006), (0, .006)], c, (0, 0, 1), LAQUE, OR, 40)
for k in range(12): a = k * PI / 6 + PI / 12; e = A(math.cos(a), math.sin(a), 0); w = A(-math.sin(a), math.cos(a), 0); add([c + e * .25 - w * .032, c + e * .42 - w * .045, c + e * .42 + w * .045, c + e * .25 + w * .032], [[0, 1, 2, 3]], LAQUE, OR)
AFF = [('solane', (10.94, 2.15, -.2), .95, -PI / 2, NOIR), ('rallye', (10.94, 2.15, 1.0), .95, -PI / 2, NOIR), ('pneus', (X1 - .05, 2.35, 2.9), 1.35, -PI / 2, ANTH), ('securite', (1.95, 2.75, Z0 + .03), .46, 0, None), ('numero', (-.9, 4.22, Z0 + .378), .92, 0, None), ('pneus', (-7.7, 3.46, Z0 + .03), 1.5, 0, ANTH), ('numero2', (6.2, 4.42, Z0 + .378), .92, 0, None), ('feu', (9.95, 1.55, Z0 + .03), .22, 0, None), ('elec', (10.5, 1.62, Z0 + .22), .16, 0, None), ('pneus', (X0 + .05, 3.6, -5.5), 1.5, PI / 2, ANTH), ('rallye', (X0 + .05, 2.3, .2), .95, PI / 2, NOIR)]
for nom, p, l, ry, cad in AFF:
    if nom in IM: image(nom, p, l, ry, IMAGE, cad)
# verrière lumineuse derrière la caméra : elle n'est vue que dans les reflets
groupe = 2
for i in range(5): x = -7.2 + i * 3.6; box((x, 3.3, Z1 - .02), (3.1, 2.5, .04), VERRE, (.9, .95, 1.), .004); [box((x + d, 3.3, Z1 - .05), (.05, 2.5, .05), LAQUE, ANTH) for d in (-1.55, 0, 1.55)]
groupe = 0
# ---------- vers Blender ----------
P = np.concatenate(P); C = np.concatenate(C); U = np.concatenate(U); M = np.array(M); PI_ = np.array(PI_); GR = np.array(GR)
def norm(f): p = P[f]; n = np.cross(p[1] - p[0], p[2] - p[0]) + (np.cross(p[2] - p[0], p[3] - p[0]) if len(f) > 3 else 0); return n / max(np.linalg.norm(n), 1e-12)
NF = np.array([norm(f) for f in F]); CF = np.array([P[f].mean(0) for f in F])
garde = ~((M == MUR) & (((CF[:, 2] < Z0 - .38) & (NF[:, 2] < 0)) | (np.abs(CF[:, 0]) > X1 + .38) | (CF[:, 1] > H - .01) | (CF[:, 1] < .003) | (CF[:, 2] > Z1 - .01) & (GR != 2))) # faces extérieures des murs
F = [f for f, g in zip(F, garde) if g]; DIR = [q for q, g in zip(DIR, garde) if g]; M, PI_, GR, NF, CF = M[garde], PI_[garde], GR[garde], NF[garde], CF[garde]
# grandes pièces : lumière dans une image ; petites : lumière aux sommets
lo = np.full((piece, 3), 9e9); hi = -lo
for f, q in zip(F, PI_): p = P[f]; lo[q] = np.minimum(lo[q], p.min(0)); hi[q] = np.maximum(hi[q], p.max(0))
GRAND = ((hi - lo).max(1) > .85)[PI_] & ~np.isin(M, list(EMIS)) & (GR != 2) | (M == IMAGE)
TAILLE = 2048; L2 = {} # face -> (u, v) par sommet
def cartes():
    K = {}
    for i in np.nonzero(GRAND)[0]:
        d = DIR[i]; k = 'sol' if d == 'sol' else (PI_[i], d * 2 if d is not None else int(np.argmax(np.abs(NF[i]))) * 2 + int(NF[i][np.argmax(np.abs(NF[i]))] > 0)); K.setdefault(k, []).append(i)
    R_ = []
    for k, L in K.items():
        ax = 1 if k == 'sol' else k[1] // 2; o = [i for i in range(3) if i != ax]; q = np.concatenate([P[F[i]][:, o] for i in L]); a, b = q.min(0), q.max(0); m = M[L[0]]; z = CF[L[0]]
        w = 1.5 if k == 'sol' else {PLAFOND: .45, DEHORS: .5}.get(m, 1.); w *= 1.25 if m == MUR and ax == 2 else 1.; w *= .7 if m == MUR and ax == 0 else 1.; w *= .35 if z[1] > 4.6 and m != MUR else 1.; w *= .5 if z[2] > 4 and k != 'sol' else 1.; R_.append((k, o, a, b - a, w, L))
    def range_(s):
        E = [(k, o, a, d, np.maximum(1, np.ceil(d * s * w)).astype(int) + 4, L) for k, o, a, d, w, L in R_]; E = [(k, o, a, d, t, L, t[1] > t[0]) for k, o, a, d, t, L in E]; E.sort(key=lambda e: -min(e[4])); sky = np.zeros(TAILLE, int); r = []
        for k, o, a, d, t, L, tourne in E:
            w_, h_ = (t[1], t[0]) if tourne else t
            if w_ > TAILLE: return None
            m = np.lib.stride_tricks.sliding_window_view(sky, w_).max(1); x = int(np.argmin(m)); y = int(m[x])
            if y + h_ > TAILLE: return None
            sky[x:x + w_] = y + h_; r.append((k, o, a, d, t, L, tourne, x, y))
        return r
    a, b, best = 5., 90., None
    for _ in range(9):
        m = (a + b) / 2; r = range_(m)
        if r: a, best = m, r
        else: b = m
    print('INFO cartes', len(best), 'pixels par metre', round(a, 1), flush=True); return best
SOLR = None
for k, o, a, d, t, L, tourne, x, y in cartes():
    for i in L:
        q = (P[F[i]][:, o] - a) / np.maximum(d, 1e-6) * (t - 4) + 2; q = q[:, ::-1] if tourne else q; L2[i] = (q + [x, y]) / TAILLE
    if k == 'sol': s_ = (t - 4) / d / TAILLE; SOLR = dict(tourne=bool(tourne), echelle=s_.tolist(), origine=((np.array([x, y]) + 2) / TAILLE).tolist(), coin=a.tolist())
print('INFO sommets', len(P), 'faces', len(F), 'grandes', int(GRAND.sum()), flush=True)
sc = bpy.context.scene; [bpy.data.objects.remove(o) for o in list(sc.objects)]
bp = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
obs = {}
def objet(nom, idx):
    global me
    me = bpy.data.meshes.new(nom); me.from_pydata(bp(P).tolist(), [], [F[i] for i in idx]); ob = bpy.data.objects.new(nom, me); sc.collection.objects.link(ob); obs[nom] = (ob, idx)
    ca = me.color_attributes.new(name='c', type='FLOAT_COLOR', domain='POINT'); ca.data.foreach_set('color', np.concatenate([C, np.ones((len(C), 1))], 1).astype(np.float32).ravel())
    LV = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', LV); ui = me.uv_layers.new(name='image'); ui.data.foreach_set('uv', np.stack([U[LV, 0], 1 - U[LV, 1]], 1).astype(np.float32).ravel())
    if nom == 'grand': ul = me.uv_layers.new(name='lum'); ul.data.foreach_set('uv', np.concatenate([L2[i] for i in idx]).astype(np.float32).ravel()); me.uv_layers.active = ul
    else: cl = me.color_attributes.new(name='lum', type='FLOAT_COLOR', domain='CORNER'); me.color_attributes.active_color = cl
    [me.materials.append(q) for q in MATS]; me.polygons.foreach_set('material_index', M[idx].astype(np.int32)); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(38)); me.update(); return ob
RUG = {MUR: .7, BETON: .8, SOL: .16, LAQUE: .4, ACIER: .4, GOMME: .7, BOIS: .5, VERNI: .15, PLAFOND: .6, IMAGE: .6, VERRE: .1, DEHORS: .8, CHROME: .25, TISSU: .9, PERFO: .5}; FORCE = {TUBE: 17., NEON: 5., ECRAN: 1.6, VERRE: 2.2}; mats = {}; MATS = []
for k in range(18):
    q = bpy.data.materials.new('m%d' % k); q.use_nodes = True; t = q.node_tree; b = next(n for n in t.nodes if n.type == 'BSDF_PRINCIPLED'); a = t.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'c'; b.inputs['Roughness'].default_value = RUG.get(k, .5); src = a.outputs['Color']
    if k in (IMAGE, ECRAN) and os.path.exists(OUT + 'images.png'): im = t.nodes.new('ShaderNodeTexImage'); im.image = bpy.data.images.load(OUT + 'images.png', check_existing=True); uvn = t.nodes.new('ShaderNodeUVMap'); uvn.uv_map = 'image'; t.links.new(uvn.outputs[0], im.inputs[0]); src = im.outputs[0]
    t.links.new(src, b.inputs['Base Color'])
    if k in FORCE: t.links.new(src, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = FORCE[k]
    MATS.append(q); mats[k] = b
objet('grand', np.nonzero(GRAND)[0]); objet('petit', np.nonzero(~GRAND)[0])
# disque du plateau (l'image tourne avec la voiture dans le jeu ; ici, gris moyen)
import bmesh
bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, radius=3.70, segments=96); d = bpy.data.meshes.new('disque'); bm.to_mesh(d); disque = bpy.data.objects.new('disque', d); sc.collection.objects.link(disque); q = bpy.data.materials.new('disque'); q.use_nodes = True; b = next(n for n in q.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (.12, .11, .10, 1); b.inputs['Roughness'].default_value = .2; d.materials.append(q)
# jour : soleil et ciel par la porte ouverte
so = bpy.data.lights.new('soleil', 'SUN'); so.energy = 9.; so.angle = .02; so.color = (1., .95, .88); SO = bpy.data.objects.new('soleil', so); sc.collection.objects.link(SO)
from mathutils import Vector
SO.rotation_euler = Vector((-.62, -1.0, -.60)).to_track_quat('-Z', 'Y').to_euler()
ci = bpy.data.lights.new('ciel', 'AREA'); ci.shape = 'RECTANGLE'; ci.size = 5.4; ci.size_y = 3.6; ci.energy = 900.; ci.color = (.80, .90, 1.); CI = bpy.data.objects.new('ciel', ci); sc.collection.objects.link(CI); CI.location = (6.2, 9.4, 1.9); CI.rotation_euler = Vector((0, -1, -.08)).to_track_quat('-Z', 'Y').to_euler(); CI.visible_camera = False
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; fond = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
def lampes(tubes, jour): # deux éclairages séparés, mélangés ensuite par le jeu selon l'heure
    for k, f_ in FORCE.items(): mats[k].inputs['Emission Strength'].default_value = f_ * (jour if k == VERRE else tubes)
    SO.hide_render = CI.hide_render = not jour; fond.inputs[0].default_value = (.55, .72, 1., 1); fond.inputs[1].default_value = 1.6 * jour
p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.get_devices()
for q in p.devices: q.use = q.type == 'OPTIX'
sc.render.engine = 'CYCLES'; sc.cycles.device = 'GPU'; sc.cycles.max_bounces = 8; sc.cycles.diffuse_bounces = 6; sc.cycles.sample_clamp_indirect = 8.
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); sc.collection.objects.link(cam); sc.camera = cam
def vise(o, but, fov): cam.location = bp(A(o))[0] if False else (o[0], -o[2], o[1]); cam.rotation_euler = (Vector((but[0], -but[2], but[1])) - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler(); cd.type = 'PERSP'; cd.sensor_fit = 'VERTICAL'; cd.angle = math.radians(fov)
if MODE == 'vue':
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900; sc.cycles.samples = 96; sc.cycles.use_denoising = True; sc.view_settings.view_transform = 'AgX'
    for n, (o, b_, fo, t_, j_) in enumerate((((0, 1.6, 8.4), (0, .9, 0), 42, 1, 1), ((.5, 1.7, 3.0), (-7.5, 1.7, -6.), 42, 1, 1), ((-1.5, 1.7, 3.), (8, 1.6, -6.5), 42, 1, 1), ((0, 1.6, 8.4), (0, .9, 0), 42, 1, 0))): vise(o, b_, fo); lampes(t_, j_); sc.render.filepath = TMP + 'vue%d.png' % n; bpy.ops.render.render(write_still=True); print('INFO vue', n, flush=True)

def lit(ch): i = bpy.data.images.load(ch); i.colorspace_settings.name = 'Non-Color'; a = np.empty(len(i.pixels), np.float32); i.pixels.foreach_get(a); return a.reshape(i.size[1], i.size[0], -1)
def ecrit(nom, a): # RVBA 8 bits, valeurs déjà encodées, ligne 0 en haut
    h, w_ = a.shape[:2]; i = bpy.data.images.new(nom, w_, h, alpha=True); i.colorspace_settings.name = 'Non-Color'; i.alpha_mode = 'CHANNEL_PACKED'; i.pixels.foreach_set(np.clip(a[::-1], 0, 1).astype(np.float32).ravel()); i.filepath_raw = OUT + nom + '.png'; i.file_format = 'PNG'; i.save()
LUM = A(.2126, .7152, .0722); enc = lambda x, m: np.clip(np.maximum(x, 0) / m, 0, 1) ** (1 / 2.2)
def lisse(a, r=3, ss=1.8, sr=.035): # enlève le grain du calcul sans adoucir les bords d'ombre (filtre bilatéral, valeurs encodées)
    g = a.mean(2) if a.shape[2] == 3 else a[..., 0]; g0 = sum(np.roll(g, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1)) / 9; S_ = np.zeros_like(a); W_ = np.zeros(g.shape, a.dtype)
    for i in range(-r, r + 1):
        for j in range(-r, r + 1): d = np.roll(g0, (i, j), (0, 1)) - g0; w_ = np.exp(-(i * i + j * j) / (2 * ss * ss) - d * d / (2 * sr * sr)); S_ += np.roll(a, (i, j), (0, 1)) * w_[..., None]; W_ += w_
    return S_ / W_[..., None]
if MODE == 'cuire':
    t0 = time.time(); res = {}; bk = sc.render.bake; bk.use_pass_direct = bk.use_pass_indirect = True; bk.use_pass_color = False; bk.margin = 6
    im = bpy.data.images.new('lum', TAILLE, TAILLE, float_buffer=True); im.colorspace_settings.name = 'Non-Color'
    for q in MATS: n = q.node_tree.nodes.new('ShaderNodeTexImage'); n.image = im; q.node_tree.nodes.active = n
    # le disque du plateau est dessiné dans la même image que le sol
    d = disque.data; ul = d.uv_layers.new(name='lum'); co = [tuple(d.vertices[l.vertex_index].co) for l in d.loops]; e, o_, c0 = np.array(SOLR['echelle']), np.array(SOLR['origine']), np.array(SOLR['coin'])
    for l, (x, y, z) in zip(ul.data, co): q = (np.array([x, -y]) - c0) * e; l.uv = (q[::-1] if SOLR['tourne'] else q) + o_
    n = disque.data.materials[0].node_tree.nodes; q = n.new('ShaderNodeTexImage'); q.image = im; n.active = q
    for nom, a, b in (('tubes', 1, 0), ('jour', 0, 1)):
        lampes(a, b); bpy.ops.object.select_all(action='DESELECT'); g, pt = obs['grand'][0], obs['petit'][0]
        sc.cycles.samples = 512; g.select_set(True); disque.select_set(True); bpy.context.view_layer.objects.active = g; bk.target = 'IMAGE_TEXTURES'; bpy.ops.object.bake(type='DIFFUSE'); x = np.empty(TAILLE * TAILLE * 4, np.float32); im.pixels.foreach_get(x); res[nom] = x.reshape(TAILLE, TAILLE, 4)[..., :3].copy()
        bpy.ops.object.select_all(action='DESELECT'); sc.cycles.samples = 256; pt.select_set(True); bpy.context.view_layer.objects.active = pt; bk.target = 'VERTEX_COLORS'; bpy.ops.object.bake(type='DIFFUSE'); x = np.empty(len(pt.data.loops) * 4, np.float32); pt.data.color_attributes['lum'].data.foreach_get('color', x); res[nom + '_s'] = x.reshape(-1, 4)[:, :3].copy()
        cd.type = 'PANO'; cd.panorama_type = 'EQUIRECTANGULAR'; cam.location = (0, 0, 1.05); cam.rotation_euler = (PI / 2, 0, 0); sc.render.resolution_x, sc.render.resolution_y = 1024, 512; sc.cycles.samples = 256; sc.cycles.use_denoising = True; sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '32'; sc.render.filepath = TMP + nom + '.exr'; bpy.ops.render.render(write_still=True); res[nom + '_p'] = lit(TMP + nom + '.exr')[::-1, :, :3]
        print('INFO', nom, round(time.time() - t0), 's max', res[nom].max(), np.percentile(res[nom], (50, 99)), flush=True)
    LMAX, PMAX = 8., 20.
    ecrit('lumiere', np.concatenate([lisse(enc(res['tubes'], LMAX)), lisse(enc(res['jour'] @ LUM, LMAX)[..., None])], 2)) # u, v comme dans l'atlas : v = 0 en haut
    ecrit('reflets', np.concatenate([enc(res['tubes_p'], PMAX), enc(res['jour_p'] @ LUM, PMAX)[..., None]], 2)); json.dump(SOLR, open(OUT + 'atelier.json', 'w'))
    S = []
    for nom in ('grand', 'petit'):
        o, idx = obs[nom]; me = o.data; me.calc_loop_triangles(); nl = len(me.loops); LV = np.empty(nl, np.int32); me.loops.foreach_get('vertex_index', LV); NO = np.empty(nl * 3, np.float32); me.corner_normals.foreach_get('vector', NO); NO = NO.reshape(-1, 3); NO = np.stack([NO[:, 0], NO[:, 2], -NO[:, 1]], 1); LF = np.repeat(np.arange(len(idx)), [len(F[i]) for i in idx]); T3 = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get('loops', T3); T3 = T3.reshape(-1, 3)
        u2 = np.concatenate([L2[i] for i in idx]) if nom == 'grand' else enc(np.stack([res['tubes_s'] @ LUM, res['jour_s'] @ LUM], 1), LMAX); gl = GR[idx][LF]; ml = M[idx][LF]
        for g, s_ in ((0, nom), (1, nom + '_libre'), (2, 'sol')):
            es = ml[T3[:, 0]] == SOL; t = T3[es if g == 2 else (gl[T3[:, 0]] == g) & ~es]
            if not len(t): continue
            lu = np.unique(t); K = np.concatenate([LV[lu][:, None], np.round(NO[lu] * 40).astype(int), np.round(u2[lu] * 8192).astype(int) if nom == 'grand' else np.zeros((len(lu), 2), int), ml[lu][:, None]], 1); _, i1, inv = np.unique(K, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1); w_ = lu[i1]; q2 = np.stack([np.bincount(inv, u2[lu][:, k]) / np.bincount(inv) for k in (0, 1)], 1); rm = np.zeros(nl, int); rm[lu] = inv
            c = np.concatenate([enc(C[LV[w_]], 1.), (ml[w_][:, None] * 8 + 4) / 255.], 1); S.append((s_, P[LV[w_]], NO[w_], U[LV[w_]], q2, (c * 255 + .5).astype(np.uint8), rm[t][:, ::-1]))
    with open(OUT + 'atelier.vmsh', 'wb') as h:
        h.write(b'VMSH' + struct.pack('<I', len(S)))
        for s_, v, n, u, u2, c, t in S: h.write(s_.encode().ljust(32, b'\0') + struct.pack('<III', len(v), t.size, 1)); [h.write(q.astype(np.float32).tobytes()) for q in (v, n, u, u2)]; h.write(c.tobytes()); h.write(t.astype(np.uint32).tobytes()); print('INFO', s_, len(v), 'sommets', len(t), 'triangles')
