# Images des passants réalistes : corps, visage et cheveux réunis en une seule, plus le relief. À lancer après gens_reels.py.
# PYTHONUTF8=1 python tools/persos/gens_images.py <dossier des modèles> [noms]
# game/assets/gens/<nom>.webp (alpha : cheveux découpés ; sur le corps, partie du haut qu'on peut reteindre), <nom>_n.webp (relief), et les mêmes en petit dans assets/m
import sys, os, glob, json, struct, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from multiprocessing import Pool
SRC = sys.argv[1]; ICI = os.path.dirname(os.path.abspath(__file__)); A = os.path.join(ICI, '..', '..', 'game', 'assets'); NOMS = json.load(open(os.path.join(ICI, 'gens_reels.json'), encoding='utf8'))
UNI = {'gf06', 'gf21', 'gm22', 'gf14', 'gf05'} # robe longue ou costume : pas de changement de couleur
def lire(nom):
    b = open(os.path.join(A, 'models', 'p_%s_1.vprs' % nom), 'rb').read(); o = 8 + 17 * 16 + 4 + 32; nv, ni = struct.unpack_from('<II', b, o); o += 8; V = np.frombuffer(b, '<f4', nv * 3, o).reshape(-1, 3); o += nv * 24; C = np.frombuffer(b, 'u1', nv * 4, o).reshape(-1, 4); o += nv * 12; U = np.frombuffer(b, '<f4', nv * 2, o).reshape(-1, 2); o += nv * 8; return V, C[:, 3] // 8, U, np.frombuffer(b, '<u4', ni, o).reshape(-1, 3)
def ycc(a): a = a.astype(np.float32); y = a @ [.299, .587, .114]; return y, (a[..., 2] - y) * .564, (a[..., 0] - y) * .713
def flou(m, r): return np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
def masque(nom, corps, tete): # haut du corps, sans la peau ni le pantalon
    V, mt, U, F = lire(nom); n = 512; H = Image.new('F', (n, n), -1.); d = ImageDraw.Draw(H); px = U * A_([1.5 * n, n])
    for t in F[(mt[F] == 1).all(1)]: d.polygon([tuple(px[k]) for k in t], fill=float(V[t, 1].mean()), outline=float(V[t, 1].mean()))
    H = np.asarray(H); y, cb, cr = ycc(np.asarray(corps.resize((n, n), Image.LANCZOS))); T = np.asarray(tete.resize((256, 256))); ty, tb, tr = ycc(T[70:190, 70:186]); peau = np.hypot(cb - np.median(tb), cr - np.median(tr)); sat = np.hypot(np.median(tb), np.median(tr)); pe = (peau < max(7., sat * .42)) & (np.abs(y - np.median(ty)) < 75)
    L = np.stack([y * .6, cb * 2, cr * 2], -1); h, b = L[(H > 1.12) & (H < 1.36) & ~pe], L[(H > .30) & (H < .75)]
    if len(h) < 200: return np.zeros((n, n), np.float32)
    dist = lambda S: np.min([np.linalg.norm(L - np.percentile(S, q, axis=0), axis=-1) for q in (25, 50, 75)], 0)
    m = (H > .80) & ~pe & ((H > 1.10) | (dist(h) < dist(b))); return flou(flou(m, 2.2) > .5, 1.0)
A_ = np.array
LOGOS = {'gm17': [(533, 509, 574, 531)], 'gm06': [(611, 825, 635, 851)], 'gm16': [(438, 538, 586, 756), (503, 431, 523, 451), (331, 921, 354, 958), (670, 921, 693, 958), (250, 792, 302, 828), (720, 792, 774, 828)]} # aucune marque dans le jeu : le tissu voisin recouvre ces endroits
def sans_logo(corps, L):
    a = np.asarray(corps).astype(np.float32).copy()
    for x0, y0, x1, y1 in L:
        if L == LOGOS['gm17']: z = a[y0:y1, x0:x1]; e = z.max(-1) - z.min(-1); z[(z.max(-1) > 34) & (e < 45 + z.max(-1) * .12)] = (23, 24, 23); continue # texte blanc sur bande noire : on noircit seulement le texte
        m = 6; z = a[y0 - m:y1 + m, x0 - m:x1 + m].copy(); t = np.zeros(z.shape[:2], bool); t[m:-m, m:-m] = True; h, w = t.shape; Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
        g, d, u, b = z[:, :m].mean(1), z[:, -m:].mean(1), z[:m].mean(0), z[-m:].mean(0); fx, fy = (X / (w - 1))[..., None], (Y / (h - 1))[..., None]
        wx = 1 / (np.minimum(fx, 1 - fx) * w + 1); wy = 1 / (np.minimum(fy, 1 - fy) * h + 1); f = ((g[:, None] * (1 - fx) + d[:, None] * fx) * wx + (u[None] * (1 - fy) + b[None] * fy) * wy) / (wx + wy)
        if y1 - y0 > 100: s = a[150:150 + h, x0 - m:x1 + m]; f = f + s - np.asarray(Image.fromarray(s.astype(np.uint8)).filter(ImageFilter.GaussianBlur(9)), np.float32) # grande surface : on y remet les plis et la trame du dos
        z[t] = f[t]; a[y0 - m:y1 + m, x0 - m:x1 + m] = z
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
def un(q):
    av, nom = q; f = lambda k: glob.glob(os.path.join(SRC, av, '*' + k + '.tga')); im = lambda k, m, n: Image.open(f(k)[0]).convert(m).resize((n, n), Image.LANCZOS) if f(k) else Image.new(m, (n, n))
    corps, tete, op = im('body_color', 'RGB', 1024), im('head_color', 'RGB', 512), im('opacity_color', 'RGBA', 512)
    if nom in LOGOS: corps = sans_logo(corps, LOGOS[nom])
    c = np.asarray(op).astype(np.float32); a = c[..., 3:] / 255; rgb = c[..., :3] * a; k = a.copy() # couleur des cheveux étalée dans le vide, pour des bords sans liseré
    for r in (4, 16, 64, 256): fl = lambda z: np.stack([np.asarray(Image.fromarray(z[..., i]).resize((512 // r,) * 2, Image.BOX).resize((512, 512), Image.BILINEAR)) for i in range(z.shape[-1])], -1); g, w = fl(rgb), fl(k); m = np.clip(1 - k, 0, 1) * (w > .002); rgb = rgb + m * g / np.maximum(w, .002); k = k + m
    op = np.concatenate([np.clip(rgb / np.maximum(k, .01), 0, 255), a * 255], -1).astype(np.uint8)
    I = np.zeros((1024, 1536, 4), np.uint8); I[:, :1024, :3] = corps; I[:512, 1024:, :3] = tete; I[:512, 1024:, 3] = 255; I[512:, 1024:] = op; mq = np.zeros((512, 512), np.float32) if nom in UNI else masque(nom, corps, tete); I[:, :1024, 3] = np.asarray(Image.fromarray((mq * 255).astype(np.uint8)).resize((1024, 1024), Image.BILINEAR))
    N = Image.new('RGB', (1536, 1024), (128, 128, 255)); N.paste(im('body_normal', 'RGB', 1024), (0, 0)); N.paste(im('head_normal', 'RGB', 512), (1024, 0)); I = Image.fromarray(I)
    for D, t in ((os.path.join(A, 'gens'), 1), (os.path.join(A, 'm'), 2)):
        os.makedirs(D, exist_ok=True); red = lambda z: z if t == 1 else Image.merge(z.mode, [b.reduce(2) for b in z.split()]); red(I).save(os.path.join(D, nom + '.webp'), quality=90, method=5, exact=True)
        if t == 1: N.resize((768, 512), Image.LANCZOS).save(os.path.join(D, nom + '_n.webp'), quality=88, method=5)
        for s in ('', '_n')[:3 - t]:
            p = os.path.join(D, nom + s + '.webp.import')
            if not os.path.exists(p): open(p, 'w', encoding='utf8').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/%s/%s%s.webp"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/normal_map=2\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\ndetect_3d/compress_to=0\n' % (os.path.basename(D), nom, s))
    q = np.asarray(corps.resize((512, 512), Image.BOX)).astype(np.float32) / 255; l = (q ** 2.2) @ [.30, .59, .11]; return nom, round(float((l * mq).sum() / max(mq.sum(), 1)), 4) if mq.any() else .2
if __name__ == '__main__':
    L = [(a, n) for a, n in NOMS.items() if len(sys.argv) < 3 or n in sys.argv[2:]]
    with Pool(6) as P: R = dict(P.map(un, L, 1)); p = os.path.join(A, 'gens', 'clairs.json'); R = {**(json.load(open(p)) if os.path.exists(p) else {}), **R}; json.dump(R, open(p, 'w')); print(R)
    open(os.path.join(A, 'gens', 'LICENCE.txt'), 'w', encoding='utf8').write('Passants : Microsoft Rocketbox Avatar Library, https://github.com/microsoft/Microsoft-Rocketbox (licence MIT, ci-dessous).\nModifiés pour Vaste : bras le long du corps, squelette réduit, trois niveaux de détail, images réunies et réduites.\nModèles utilisés : %s\n\n' % ', '.join(NOMS) + open(glob.glob(os.path.join(SRC, '**', 'LICENSE.md'), recursive=True)[0], encoding='utf8').read())
