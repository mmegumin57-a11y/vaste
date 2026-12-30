# Images des intérieurs : symboles et vitres des machines à sous, roue de la fortune, tapis de roulette et de cartes, enseignes, photos du monde.   python tools/interieurs/images.py
# Écrit game/assets/interieurs/salles.png et tools/interieurs/images.json (nom -> u0 v0 u1 v1 rapport).
import json, math, os, colorsys, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')); W = 2048; K = 3; L = []; random.seed(5); PO = 'C:/Windows/Fonts/'
def F(s, f='georgiab.ttf'): return ImageFont.truetype(PO + f, int(s * K))
def toile(w, h, c=(0, 0, 0)): im = Image.new('RGB', (w * K, h * K), c); return im, ImageDraw.Draw(im)
def add(n, im): L.append((n, im.resize((im.width // K, im.height // K), Image.LANCZOS)))
def mel(a, b, t): return tuple(int(x + (y - x) * t) for x, y in zip(a, b))
def degr(w, h, a, b, r=False): # dégradé vertical, ou du centre vers le bord
    im = Image.new('RGB', (w * K // 4, h * K // 4)); p = im.load()
    for y in range(im.height):
        for x in range(im.width): t = y / im.height if not r else min(1, math.hypot(x / im.width - .5, y / im.height - .5) * 1.7); p[x, y] = mel(a, b, t)
    im = im.resize((w * K, h * K), Image.BICUBIC); return im, ImageDraw.Draw(im)
def poly(d, cx, cy, r, n, c, r2=None, a0=-90, **o): # étoile ou polygone
    P = []
    for i in range(n * (2 if r2 else 1)): a = math.radians(a0 + i * 360 / (n * (2 if r2 else 1))); q = r2 if r2 and i % 2 else r; P.append(((cx + q * math.cos(a)) * K, (cy + q * math.sin(a)) * K))
    d.polygon(P, c, **o)
def rond(d, cx, cy, r, c, **o): d.ellipse([(cx - r) * K, (cy - r) * K, (cx + r) * K, (cy + r) * K], c, **o)
OR, OR2, NO = (240, 190, 84), (150, 96, 30), (16, 12, 14)
def txt(d, x, y, t, f, c, a='mm', lis=None, ep=0): d.text((x * K, y * K), t, font=f, fill=c, anchor=a, stroke_width=int(ep * K), stroke_fill=lis)
def soleil(d, cx, cy, r, c=OR, c2=OR2): poly(d, cx, cy, r, 16, c2, r * .62); poly(d, cx, cy, r * .93, 16, c, r * .60, a0=-90 + 11.25); rond(d, cx, cy, r * .56, c2); rond(d, cx, cy, r * .50, c); rond(d, cx - r * .12, cy - r * .14, r * .26, mel(c, (255, 255, 255), .55))
# huit symboles : soleil, sept, diamant, cloche, vague, étoile, fleur, barre
def sym(i, s=128):
    im, d = degr(s, s, (252, 246, 232), (214, 200, 176), True); c = s / 2
    if i == 0: soleil(d, c, c, 52)
    elif i == 1: txt(d, c, c, '7', F(118, 'timesbd.ttf'), (206, 24, 34), lis=(94, 8, 14), ep=4)
    elif i == 2:
        P = lambda *q: [((c + x) * K, (c + y) * K) for x, y in q]; d.polygon(P((-46, -14), (-26, -38), (26, -38), (46, -14), (0, 46)), (70, 170, 226)); d.polygon(P((-46, -14), (-18, -14), (0, 46)), (36, 116, 190)); d.polygon(P((46, -14), (18, -14), (0, 46)), (28, 92, 164)); d.polygon(P((-26, -38), (-18, -14), (0, -38)), (170, 224, 246)); d.polygon(P((26, -38), (18, -14), (0, -38)), (120, 200, 238)); d.polygon(P((-18, -14), (18, -14), (0, -38)), (214, 242, 252))
    elif i == 3: d.pieslice([(c - 36) * K, (c - 44) * K, (c + 36) * K, (c + 28) * K], 180, 360, OR); d.polygon([((c + x) * K, (c + y) * K) for x, y in ((-36, -8), (36, -8), (48, 30), (-48, 30))], OR); d.rounded_rectangle([(c - 52) * K, (c + 26) * K, (c + 52) * K, (c + 37) * K], 5 * K, OR2); rond(d, c, c + 43, 9, (110, 62, 20)); d.ellipse([(c - 24) * K, (c - 30) * K, (c - 8) * K, (c + 14) * K], (255, 234, 170))
    elif i == 4:
        for k in range(3): d.arc([(c - 50) * K, (c - 40 + k * 26) * K, (c + 2) * K, (c + 4 + k * 26) * K], 180, 360, (24 + k * 20, 110 + k * 26, 150 + k * 20), 11 * K); d.arc([(c - 6) * K, (c - 40 + k * 26) * K, (c + 46) * K, (c + 4 + k * 26) * K], 0, 180, (24 + k * 20, 110 + k * 26, 150 + k * 20), 11 * K)
    elif i == 5: poly(d, c, c + 3, 54, 5, (130, 40, 150), 23); poly(d, c, c + 3, 45, 5, (196, 84, 214), 19)
    elif i == 6:
        for k in range(5): a = math.radians(-90 + 72 * k); rond(d, c + 27 * math.cos(a), c + 27 * math.sin(a), 22, (236, 120, 160)); rond(d, c + 25 * math.cos(a), c + 25 * math.sin(a), 15, (250, 176, 200))
        rond(d, c, c, 13, OR)
    else:
        for k in range(3): d.rounded_rectangle([(c - 50) * K, (c - 40 + k * 28) * K, (c + 50) * K, (c - 16 + k * 28) * K], 5 * K, NO); txt(d, c, c - 27.5 + k * 28, 'BARRE', F(19), OR)
    return im
im = Image.new('RGB', (1024 * K, 128 * K))
for i in range(8): im.paste(sym(i), (i * 128 * K, 0))
add('symboles', im)
# vitres hautes des machines : six thèmes, titre et décor
def vitre(n, a, b, motif, c):
    im, d = degr(256, 200, a, b)
    for i in range(24): q = math.radians(i * 15); d.polygon([(128 * K, 118 * K)] + [((128 + 300 * math.cos(q + e)) * K, (118 + 300 * math.sin(q + e)) * K) for e in (-.045, .045)], mel(a, c, .28))
    motif(d); t = n.split(' '); f = 46 if max(map(len, t)) < 7 else 36
    for i, l in enumerate(t): txt(d, 128, (36 if len(t) > 1 else 44) + i * f * .98, l, F(f), (255, 236, 176), lis=(70, 14, 10), ep=3)
    d.rectangle([0, 0, 256 * K - 1, 200 * K - 1], outline=OR, width=4 * K); add('vitre:%d' % len([1 for q in L if q[0].startswith('vitre')]), im)
def dunes(d):
    for k in range(3): d.polygon([(0, 200 * K)] + [(x * K, (146 + k * 18 + 10 * math.sin(x / 38 + k * 2)) * K) for x in range(0, 260, 8)] + [(256 * K, 200 * K)], mel((226, 150, 70), (120, 60, 30), k / 2))
def mer(d):
    for k in range(4): d.polygon([(0, 200 * K)] + [(x * K, (138 + k * 15 + 6 * math.sin(x / 15 + k * 1.7)) * K) for x in range(0, 260, 6)] + [(256 * K, 200 * K)], mel((60, 180, 190), (8, 40, 80), k / 3))
def petales(d):
    for i in range(40): x, y = random.uniform(0, 256), random.uniform(90, 200); d.ellipse([(x - 7) * K, (y - 4) * K, (x + 7) * K, (y + 4) * K], mel((255, 190, 210), (230, 110, 150), random.random()))
def volcan(d): d.polygon([(30 * K, 200 * K), (108 * K, 108 * K), (148 * K, 108 * K), (226 * K, 200 * K)], (50, 24, 24)); d.polygon([(112 * K, 108 * K), (144 * K, 108 * K), (152 * K, 160 * K), (136 * K, 200 * K), (118 * K, 200 * K), (124 * K, 150 * K)], (255, 130, 40))
def turbo(d):
    for i in range(18): y = 100 + i * 5.6; d.line([(random.uniform(0, 80) * K, y * K), (random.uniform(160, 256) * K, y * K)], mel((255, 220, 90), (255, 60, 40), i / 18), 2 * K)
    d.polygon([(x * K, y * K) for x, y in ((40, 178), (56, 160), (98, 154), (126, 136), (168, 138), (190, 154), (218, 162), (222, 178))], (230, 34, 34)); [rond(d, x, 178, 13, NO) for x in (78, 188)]; [rond(d, x, 178, 6, (190, 190, 196)) for x in (78, 188)]
vitre('SOLEIL D’OR', (120, 24, 20), (30, 8, 20), lambda d: soleil(d, 128, 152, 44), (255, 190, 70)); vitre('DUNES', (240, 160, 70), (120, 40, 60), dunes, (255, 230, 150)); vitre('ABYSSES', (12, 60, 110), (4, 14, 40), mer, (90, 220, 230)); vitre('PÉTALES', (110, 50, 110), (40, 16, 60), petales, (255, 180, 210)); vitre('VOLCAN', (90, 14, 10), (20, 6, 12), volcan, (255, 110, 40)); vitre('TURBO', (30, 34, 60), (10, 10, 20), turbo, (120, 170, 255))
# roue de la fortune : vingt parts
LOTS = ['500', '2 000', 'RATÉ', '1 000', '10 ÉCLATS', '750', '5 000', '250', 'REJOUE', '1 500', '20 ÉCLATS', '500', '3 000', 'RATÉ', '1 000', '250', '40 ÉCLATS', '750', '2 500', 'GROS LOT']
im, d = toile(512, 512, (24, 12, 16)); rond(d, 256, 256, 255, OR2); rond(d, 256, 256, 248, OR); CO = [(170, 22, 32), (238, 226, 200), (20, 62, 110), (226, 160, 50), (24, 104, 84)]
for i, t in enumerate(LOTS):
    a0 = -90 + (i - .5) * 18; c = (120, 30, 140) if t == 'GROS LOT' else (30, 28, 32) if t == 'RATÉ' else CO[i % 5]; d.pieslice([20 * K, 20 * K, 492 * K, 492 * K], a0, a0 + 18, c, OR, 2 * K); q = Image.new('RGBA', (210 * K, 44 * K), (0, 0, 0, 0)); e = ImageDraw.Draw(q); e.text((200 * K, 22 * K), t, font=F(24 if len(t) < 7 else 21), fill=(30, 20, 20) if sum(c) > 430 else (255, 244, 220), anchor='rm')
    q = q.rotate(-(a0 + 9), Image.BICUBIC, expand=True); a = math.radians(a0 + 9); x, y = 256 + 125 * math.cos(a), 256 + 125 * math.sin(a); im.paste(q, (int(x * K - q.width / 2), int(y * K - q.height / 2)), q)
d = ImageDraw.Draw(im); rond(d, 256, 256, 62, OR2); soleil(d, 256, 256, 58); json.dump(LOTS, open(D + '/game/assets/interieurs/roue.json', 'w', encoding='utf8'), ensure_ascii=False); add('roue', im)
# cylindre et tapis de roulette
NUM = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]; RO = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}; RG, NR, VT = (168, 20, 28), (18, 18, 20), (14, 92, 52)
im, d = toile(256, 256, (70, 36, 20)); rond(d, 128, 128, 127, (96, 52, 28)); rond(d, 128, 128, 112, OR)
for i, n in enumerate(NUM):
    a = -90 + (i - .5) * 360 / 37; d.pieslice([18 * K, 18 * K, 238 * K, 238 * K], a, a + 360 / 37, VT if n == 0 else RG if n in RO else NR, OR, K); q = Image.new('RGBA', (22 * K, 22 * K), (0, 0, 0, 0)); ImageDraw.Draw(q).text((11 * K, 11 * K), str(n), font=F(12), fill=(255, 250, 240), anchor='mm'); m = a + 180 / 37; q = q.rotate(-m - 90, Image.BICUBIC); r = math.radians(m); im.paste(q, (int((128 + 99 * math.cos(r)) * K - q.width / 2), int((128 + 99 * math.sin(r)) * K - q.height / 2)), q)
d = ImageDraw.Draw(im); rond(d, 128, 128, 76, (110, 62, 32)); rond(d, 128, 128, 60, (134, 80, 42)); poly(d, 128, 128, 56, 4, OR, 9); rond(d, 128, 128, 17, OR); rond(d, 125, 125, 8, (255, 238, 190)); add('cylindre', im)
im, d = toile(560, 256, VT); BL = (236, 232, 214)
def cs(x0, y0, x1, y1, t, c=None, f=19): (d.rectangle([x0 * K, y0 * K, x1 * K, y1 * K], c, BL, 2 * K)); txt(d, (x0 + x1) / 2, (y0 + y1) / 2, t, F(f), BL)
cs(14, 20, 50, 149, '0', VT, 26)
for n in range(1, 37): x, y = 50 + (n - 1) // 3 * 38, 106 - (n - 1) % 3 * 43; cs(x, y, x + 38, y + 43, str(n), RG if n in RO else NR)
for k in range(3): cs(506, 20 + k * 43, 546, 63 + k * 43, '2:1', None, 14); cs(50 + k * 152, 149, 202 + k * 152, 190, ['1re DOUZAINE', '2e DOUZAINE', '3e DOUZAINE'][k], None, 14)
for k, (t, c) in enumerate((('1-18', None), ('PAIR', None), ('', RG), ('', NR), ('IMPAIR', None), ('19-36', None))): cs(50 + k * 76, 190, 126 + k * 76, 232, t, c, 15)
add('tapis:roulette', im)
im, d = toile(512, 288, (18, 78, 92)); d.arc([60 * K, -210 * K, 452 * K, 182 * K], 12, 168, OR, 3 * K); d.arc([36 * K, -200 * K, 476 * K, 226 * K], 12, 168, OR, 3 * K); txt(d, 256, 66, 'VINGT ET UN', F(34), OR); txt(d, 256, 104, 'le croupier tire à 16', F(17, 'georgiai.ttf'), BL); soleil(d, 256, 148, 20)
for k in range(7): a = math.radians(160 - k * 140 / 6); x, y = 256 + 214 * math.cos(a), 14 + 214 * math.sin(a) + 14; rond(d, x, y, 23, OR); rond(d, x, y, 20, (18, 78, 92))
add('tapis:cartes', im)
im, d = toile(512, 256, (92, 18, 30)); d.ellipse([14 * K, 10 * K, 498 * K, 246 * K], (110, 22, 36), OR, 4 * K); d.ellipse([70 * K, 46 * K, 442 * K, 210 * K], None, OR, 2 * K); soleil(d, 256, 100, 34); txt(d, 256, 162, 'GRAND SOLEIL', F(30), OR); add('tapis:poker', im)
# enseignes à lettres d'or
def ens(n, t, s=44, h=80, c=(38, 12, 18), co=(255, 224, 150), sous=None):
    w = int(F(s).getlength(t) / K + 70); im, d = degr(w, h, mel(c, (255, 255, 255), .06), c); d.rounded_rectangle([4 * K, 4 * K, (w - 4) * K, (h - 4) * K], 10 * K, None, OR, 3 * K); txt(d, w / 2, h / 2 - (12 if sous else 1), t, F(s), co)
    if sous: txt(d, w / 2, h - 20, sous, F(17, 'georgiai.ttf'), co)
    add(n, im)
for n, t in (('casino', 'GRAND SOLEIL'), ('caisse', 'CAISSE'), ('reception', 'RÉCEPTION'), ('machines', 'MACHINES'), ('roulette', 'ROULETTE'), ('cartes', 'VINGT ET UN'), ('poker', 'POKER'), ('eclipse', 'L’ÉCLIPSE'), ('zenith', 'LE ZÉNITH'), ('courses', 'SALON DES COURSES'), ('prive', 'SALON PRIVÉ'), ('jackpot', 'GROS LOT'), ('buffet', 'LE BANQUET'), ('gagner', 'À GAGNER')): ens(n, t)
ens('sortie', 'SORTIE', 34, 56, (10, 70, 44), (240, 255, 244)); ens('toilettes', 'TOILETTES', 34, 56, (28, 30, 36))
# photos du monde, pour les écrans, les tableaux et les affiches
import glob
PH = sorted(f for f in glob.glob(D + '/game/assets/ui/courses/*.*') if f.endswith(('.jpg', '.png')))[:18]
for i, f in enumerate(PH): q = Image.open(f).convert('RGB'); w, h = q.size; r = 1.6; q = q.crop((int((w - min(w, h * r)) / 2), int((h - min(h, w / r)) / 2), int((w + min(w, h * r)) / 2), int((h + min(h, w / r)) / 2))).resize((256, 160), Image.LANCZOS); L.append(('photo:%d' % i, q))
# rangement par étagères
H, out, x, y, hl = 2048, {}, 4, 4, 0; P = Image.new('RGB', (W, H), (20, 18, 20))
for n, im in sorted(L, key=lambda q: -q[1].height):
    if x + im.width + 4 > W: x, y, hl = 4, y + hl + 8, 0
    e = Image.new('RGB', (im.width + 6, im.height + 6)); e.paste(im.resize(e.size), (0, 0)); e.paste(im, (3, 3)); P.paste(e, (x - 3, y - 3)); out[n] = [round(v, 5) for v in (x / W, y / H, (x + im.width) / W, (y + im.height) / H, im.width / im.height)]; x += im.width + 10; hl = max(hl, im.height)
assert y + hl < H, 'page pleine'; P.save(D + '/game/assets/interieurs/salles.png'); json.dump(out, open(D + '/tools/interieurs/images.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0); print(len(out), 'images, hauteur', y + hl, ';', len(PH), 'photos'); json.dump({'sym': out['symboles'][:4], 'photos': [out['photo:%d' % i][:4] for i in range(18)]}, open(D + '/game/assets/interieurs/reperes.json', 'w'))
