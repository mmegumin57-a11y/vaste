# Panneaux routiers, enseignes et affiches : signs.png (atlas) + build/world/signs.json (nom -> u0 v0 u1 v1 rapport). python tools/textures/signs.py
import json, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')); F = 'C:/Windows/Fonts/'; W = 2048; K = 2
def font(n, s, var=None):
    f = ImageFont.truetype(F + n, int(s * K))
    if var:
        try: f.set_variation_by_name(var)
        except Exception: pass
    return f
L = []  # (nom, image)
def new(w, h, bg): im = Image.new('RGB', (w * K, h * K), bg); return im, ImageDraw.Draw(im)
def text(d, x, y, s, f, c, a='mm'): d.text((x * K, y * K), s, font=f, fill=c, anchor=a)
def fit(s, n, size, w, var=None):
    while size > 8:
        f = font(n, size, var)
        if f.getlength(s) <= w * K: return f
        size -= 1
    return f
def add(n, im): L.append((n, im.resize((im.width // K, im.height // K), Image.LANCZOS)))
BA = 'bahnschrift.ttf'
for n in ['PORT-SOLANE', 'VAL-CLAIR', 'COMBE-ROUGE', 'HAUT-BLÉ', 'RIVE-GRISE', 'CALA DORADA', 'CIMEBLANCHE', 'CITADELLE D’AURÉLIE', 'ACADÉMIE DES BRUMES']:
    im, d = new(400, 104, (186, 24, 28)); d.rounded_rectangle([9 * K, 9 * K, 391 * K, 95 * K], 7 * K, (246, 246, 242)); text(d, 200, 54, n, fit(n, BA, 58, 350, 'SemiBold'), (16, 16, 18)); add('ville:' + n, im)
ARW = {'up': [(0, -1), (.8, 0), (.3, 0), (.3, 1), (-.3, 1), (-.3, 0), (-.8, 0)]}
def arrow(d, cx, cy, r, ang, c): a = math.radians(ang); d.polygon([((cx + r * (x * math.cos(a) - y * math.sin(a))) * K, (cy + r * (x * math.sin(a) + y * math.cos(a))) * K) for x, y in ARW['up']], c)
def direction(name, rows, bg):
    h = 20 + 62 * len(rows); im, d = new(430, h, (240, 240, 238)); d.rounded_rectangle([5 * K, 5 * K, 425 * K, (h - 5) * K], 9 * K, bg)
    for i, (t, km, ang) in enumerate(rows):
        y = 10 + 62 * i + 31
        if i: d.rectangle([14 * K, (y - 32) * K, 416 * K, (y - 30.5) * K], (240, 240, 238))
        lx = 44 if ang <= 0 else 386; arrow(d, lx, y, 19, ang, (246, 246, 244)); x0 = 78 if ang <= 0 else 22; text(d, x0, y, t, fit(t, BA, 36, 250, 'SemiBold'), (246, 246, 244), 'lm'); text(d, 408 if ang <= 0 else 352, y, km, font(BA, 30, 'SemiBold'), (246, 246, 244), 'rm')
    add('dir:' + name, im)
B, V = (18, 74, 142), (10, 96, 62)
direction('garage_s', [('Port-Solane', '2 km', 0), ('Aéroport', '1,5 km', 0), ('Pont de Sélène', '3 km', 45)], B); direction('garage_o', [('Lac des Brumes', '2 km', -90), ('Académie', '4 km', -90)], V); direction('garage_n', [('Plateau d’Or', '5 km', 0), ('Aurélie', '5,5 km', 0), ('Cimeblanche', '10 km', -45)], V); direction('garage_e', [('Passe Rouge', '1,3 km', 90), ('Désert des Os', '3 km', 90)], V)
direction('desert', [('Canyon', '1 km', 0), ('Fort Cendre', '5 km', 0), ('Cala Dorada', '3 km', 90)], V); direction('cote', [('Cala Dorada', '1 km', 0), ('Circuit', '1 km', -45), ('Désert des Os', '3 km', -90)], B); direction('lac', [('Académie', '1 km', 0), ('Cimeblanche', '6 km', 45), ('Balcon de Sélène', '1 km', -90)], V); direction('plateau', [('Citadelle', '300 m', 0), ('Cimeblanche', '5 km', -90), ('Descente de l’Est', '2 km', 90)], V); direction('nord', [('Centre-ville', '600 m', 0), ('Aéroport', '500 m', -45)], B); direction('pont', [('Port-Solane', '1 km', 0), ('Jungle de Sélène', '500 m', 90)], B)
def grad(w, h, a, b, ang=0):
    im = Image.new('RGB', (w * K, h * K)); px = Image.linear_gradient('L').rotate(ang, expand=False).resize((w * K, h * K)); return Image.composite(Image.new('RGB', im.size, b), Image.new('RGB', im.size, a), px)
def pub(name, a, b, draw, ang=0): im = grad(480, 240, a, b, ang); d = ImageDraw.Draw(im, 'RGBA'); draw(im, d); add('pub:' + name, im)
def p1(im, d):
    for r, al in [(150, 40), (112, 70), (76, 120), (46, 255)]: d.ellipse([(360 - r) * K, (120 - r) * K, (360 + r) * K, (120 + r) * K], (255, 214, 130, al))
    text(d, 34, 92, 'solaris', font('segoeuil.ttf', 74), (255, 255, 255), 'lm'); text(d, 38, 156, 'L’énergie du désert.', font('segoeui.ttf', 24), (255, 240, 215), 'lm')
pub('solaris', (214, 96, 40), (92, 30, 44), p1)
def p2(im, d):
    for i in range(9): d.line([(-20 * K, (250 - i * 7) * K), (500 * K, (120 + i * 4) * K)], (255, 255, 255, 18 + i * 9), K)
    d.polygon([(150 * K, 176 * K), (188 * K, 168 * K), (236 * K, 142 * K), (318 * K, 138 * K), (372 * K, 160 * K), (428 * K, 168 * K), (438 * K, 184 * K), (150 * K, 186 * K)], (12, 14, 18, 255)); d.line([(160 * K, 172 * K), (236 * K, 144 * K), (318 * K, 140 * K), (374 * K, 161 * K), (430 * K, 170 * K)], (255, 255, 255, 230), 2 * K); d.ellipse([186 * K, 166 * K, 222 * K, 202 * K], (6, 6, 8)); d.ellipse([366 * K, 166 * K, 402 * K, 202 * K], (6, 6, 8)); text(d, 32, 58, 'ÉCLAT', font(BA, 64, 'Bold'), (255, 255, 255), 'lm'); text(d, 34, 104, 'La lumière a une forme.', font('segoeui.ttf', 21), (220, 226, 236), 'lm')
pub('eclat', (30, 34, 44), (92, 106, 130), p2)
def p3(im, d):
    for i in range(26): x = 250 + i * 9; h = 20 + 70 * abs(math.sin(i * .7) * math.cos(i * .23)); d.rounded_rectangle([x * K, (120 - h) * K, (x + 5) * K, (120 + h) * K], 2 * K, (255, 255, 255, 235))
    text(d, 30, 96, 'marée', font('segoeuib.ttf', 66), (255, 255, 255), 'lm'); text(d, 34, 152, '98.4 FM', font(BA, 34, 'SemiBold'), (190, 255, 246), 'lm')
pub('maree', (8, 120, 132), (10, 40, 86), p3, 90)
def p4(im, d):
    d.polygon([(0, 240 * K), (0, 170 * K), (90 * K, 96 * K), (150 * K, 140 * K), (240 * K, 40 * K), (330 * K, 130 * K), (390 * K, 92 * K), (480 * K, 160 * K), (480 * K, 240 * K)], (236, 244, 252, 255)); d.polygon([(240 * K, 40 * K), (330 * K, 130 * K), (270 * K, 118 * K), (250 * K, 90 * K)], (170, 194, 222, 255)); text(d, 240, 204, 'CIMEBLANCHE', font(BA, 44, 'Bold'), (20, 52, 96)); text(d, 240, 24, 'La neige toute l’année', font('segoeui.ttf', 20), (255, 255, 255))
pub('cimeblanche', (70, 130, 200), (150, 200, 238), p4)
def p5(im, d):
    for i in range(14):
        for j in range(4):
            if (i + j) % 2: d.rectangle([(i * 36 - 10) * K, (176 + j * 18) * K, (i * 36 + 26) * K, (194 + j * 18) * K], (255, 255, 255, 235))
    text(d, 240, 66, 'GRAND PRIX', font('impact.ttf', 74), (255, 255, 255)); text(d, 240, 130, 'CIRCUIT DE LA CALA', font(BA, 34, 'Bold'), (255, 220, 90))
pub('circuit', (196, 26, 32), (90, 8, 20), p5)
def p6(im, d):
    random.seed(4)
    for i in range(70): x, y, r = random.random() * 480, random.random() * 240, 2 + 9 * random.random() ** 3; d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], (255, 255, 255, 26 + int(60 * random.random())))
    text(d, 240, 96, 'VOLTA', font(BA, 100, 'Bold'), (14, 26, 12)); text(d, 240, 176, 'Agrumes. Glace. Rien d’autre.', font('segoeui.ttf', 25), (22, 44, 18))
pub('volta', (206, 236, 74), (120, 206, 90), p6)
def p7(im, d): text(d, 240, 100, 'Aurélie', font('georgiai.ttf', 92), (255, 236, 190)); text(d, 240, 172, 'LA CITADELLE SOUS L’ARBRE-SOLEIL', font('georgia.ttf', 20), (255, 230, 180)); d.line([(150 * K, 146 * K), (330 * K, 146 * K)], (255, 226, 160, 200), K)
pub('aurelie', (120, 74, 18), (40, 22, 14), p7)
def p8(im, d):
    d.polygon([(300 * K, 60 * K), (450 * K, 96 * K), (454 * K, 106 * K), (300 * K, 100 * K), (250 * K, 150 * K), (232 * K, 150 * K), (262 * K, 96 * K), (200 * K, 88 * K), (180 * K, 108 * K), (168 * K, 106 * K), (178 * K, 80 * K), (172 * K, 58 * K), (186 * K, 58 * K), (206 * K, 74 * K), (262 * K, 76 * K)], (255, 255, 255, 245)); text(d, 30, 200, 'Aéro Solane', font('segoeuib.ttf', 46), (255, 255, 255), 'lm')
pub('aero', (52, 110, 200), (138, 190, 240), p8)
SH = [('CAFÉ MISTRAL', 'georgiab.ttf', (60, 30, 20), (244, 226, 196)), ('Boulangerie Lina', 'georgiai.ttf', (236, 214, 170), (96, 46, 18)), ('LIBRAIRIE', 'georgiab.ttf', (22, 52, 44), (240, 232, 210)), ('PHARMACIE', BA, (244, 246, 244), (10, 140, 70)), ('CINÉMA ORPHÉE', 'impact.ttf', (120, 14, 22), (255, 226, 160)), ('HÔTEL MIRAMAR', 'georgia.ttf', (24, 38, 64), (236, 210, 150)), ('SUSHI KAÏTO', BA, (18, 18, 20), (240, 60, 50)), ('Fleurs & Cie', 'georgiai.ttf', (226, 238, 220), (40, 90, 50)), ('VINYLES', 'impact.ttf', (250, 200, 40), (24, 22, 22)), ('GALERIE NORD', 'segoeuil.ttf', (246, 246, 246), (20, 20, 22)), ('TAPAS BAR', BA, (170, 60, 30), (255, 236, 200)), ('OPTIQUE', 'segoeuib.ttf', (232, 240, 248), (20, 60, 120)), ('ÉPICERIE FINE', 'georgiab.ttf', (50, 70, 40), (244, 230, 190)), ('CYCLES ROCHE', BA, (24, 78, 120), (250, 250, 250)), ('GLACIER POLO', 'segoeuib.ttf', (250, 214, 224), (200, 50, 90)), ('MUSÉE DES ONDES', 'segoeuil.ttf', (30, 34, 44), (190, 224, 255)), ('BANQUE SOLANE', 'georgiab.ttf', (14, 34, 58), (230, 236, 242)), ('RAMEN 24/7', BA, (200, 30, 34), (255, 250, 240)), ('ATELIER 9', 'segoeuil.ttf', (226, 220, 208), (30, 28, 26)), ('MODE CÉLESTE', 'georgia.ttf', (240, 234, 226), (30, 30, 34)), ('PIZZERIA NOVA', 'georgiai.ttf', (30, 90, 56), (255, 246, 226)), ('ARCADE', 'impact.ttf', (30, 14, 60), (110, 240, 255)), ('BIJOUX ORÉA', 'georgia.ttf', (34, 22, 30), (236, 200, 150)), ('SPORT CLUB', BA, (246, 246, 244), (220, 70, 20))]
for i, (t, f, bg, c) in enumerate(SH): im, d = new(336, 58, bg); text(d, 168, 29, t, fit(t, f, 40, 300, 'SemiBold' if f == BA else None), c); add('shop:%d' % i, im)
im, d = new(260, 420, (246, 248, 250)); d.rectangle([0, 0, 260 * K, 150 * K], (240, 90, 24)); d.ellipse([92 * K, 26 * K, 168 * K, 102 * K], (255, 236, 200)); text(d, 130, 126, 'HÉLIOS', font(BA, 38, 'Bold'), (255, 255, 255))
for i, (a, b) in enumerate([('Sans plomb', '1,72'), ('Gazole', '1,64'), ('Recharge', '0,39'), ('Aviation', '2,18')]): text(d, 16, 186 + i * 60, a, font(BA, 25, 'SemiBold'), (30, 34, 40), 'lm'); text(d, 246, 186 + i * 60, b, font(BA, 34, 'Bold'), (240, 80, 20), 'rm')
add('helios', im); im, d = new(420, 80, (240, 90, 24)); text(d, 210, 42, 'HÉLIOS', font(BA, 60, 'Bold'), (255, 255, 255)); add('helios2', im)
im, d = new(560, 110, (14, 16, 20)); text(d, 280, 56, 'V A S T E', font('segoeuil.ttf', 84), (255, 255, 255)); add('vaste', im)
im, d = new(560, 90, (14, 16, 20)); text(d, 280, 46, 'LE GARAGE', font(BA, 62, 'SemiBold'), (255, 255, 255)); add('garage', im)
im, d = new(700, 80, (236, 240, 244)); text(d, 350, 41, 'AÉROPORT DE PORT-SOLANE', font(BA, 46, 'SemiBold'), (18, 60, 120)); add('aeroport', im)
for n in ['11', '29', 'H']: im, d = new(150, 200, (40, 42, 44)); text(d, 75, 100, n, font(BA, 170, 'Bold'), (236, 234, 226)); add('piste:' + n, im)
im, d = new(256, 64, (240, 240, 240)); [d.rectangle([i * 16 * K, j * 16 * K, (i + 1) * 16 * K, (j + 1) * 16 * K], (14, 14, 16)) for i in range(16) for j in range(4) if (i + j) % 2]; add('damier', im)
im, d = new(360, 70, (180, 20, 26)); text(d, 180, 36, 'CIRCUIT DE LA CALA', font(BA, 32, 'Bold'), (255, 255, 255)); add('circuit', im)
im, d = new(300, 80, (30, 22, 60)); text(d, 150, 42, 'LUNA PARK', font('impact.ttf', 54), (255, 214, 90)); add('luna', im)
for i, (v, c) in enumerate([('50', 0), ('90', 0), ('130', 0)]): im, d = new(120, 120, (120, 124, 128)); d.ellipse([4 * K, 4 * K, 116 * K, 116 * K], (200, 20, 26)); d.ellipse([20 * K, 20 * K, 100 * K, 100 * K], (250, 250, 248)); text(d, 60, 62, v, font(BA, 58 if len(v) < 3 else 44, 'Bold'), (14, 14, 16)); add('lim:' + v, im)
im, d = new(120, 120, (120, 124, 128)); [d.polygon([((x + o) * K, y * K) for x, y in [(30, 20), (60, 60), (30, 100), (10, 100), (40, 60), (10, 20)]], (20, 20, 22)) for o in (6, 44)] if False else None; d.rectangle([0, 0, 120 * K, 120 * K], (245, 245, 240)); d.polygon([(18 * K, 14 * K), (62 * K, 14 * K), (104 * K, 60 * K), (62 * K, 106 * K), (18 * K, 106 * K), (60 * K, 60 * K)], (190, 20, 26)); add('virage', im)
L.sort(key=lambda q: -q[1].height); A = Image.new('RGB', (W, W), (90, 92, 96)); x = y = h = 0; J = {}
for n, im in L:
    if x + im.width + 6 > W: x = 0; y += h + 6; h = 0
    A.paste(im.resize((im.width + 4, im.height + 4)), (x, y)); A.paste(im, (x + 2, y + 2)); J[n] = [(x + 3) / W, (y + 3) / W, (x + im.width + 1) / W, (y + im.height + 1) / W, im.width / im.height]; h = max(h, im.height); x += im.width + 6
# panneaux ajoutés après coup : dans les places libres, pour ne déplacer aucun ancien panneau (leurs positions sont écrites dans les paquets du monde)
n0 = len(L)
im, d = new(420, 80, (14, 52, 92)); text(d, 210, 41, 'CIRCUIT DE NACRE', font(BA, 44, 'Bold'), (246, 240, 226)); d.rectangle([0, 74 * K, 420 * K, 80 * K], (236, 178, 74)); add('nacre', im)
im, d = new(420, 150, (92, 66, 44)); d.rectangle([8 * K, 8 * K, 412 * K, 142 * K], outline=(244, 238, 224), width=3 * K); text(d, 210, 50, 'COL DU GRAND VENT', font(BA, 40, 'Bold'), (246, 240, 226)); text(d, 210, 104, 'ALTITUDE 725 m', font(BA, 30, 'Bold'), (240, 204, 120)); add('col:grandvent', im)
for n, im in L[n0:]: # première place libre de l'image
    vide = np.pad((np.abs(np.asarray(A).astype(int) - [90, 92, 96]).max(2) <= 1).astype(np.int64).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    w_, h_ = im.width + 10, im.height + 10; T = vide[h_:, w_:] - vide[:-h_, w_:] - vide[h_:, :-w_] + vide[:-h_, :-w_]; y_, x_ = [int(v[0]) for v in np.nonzero(T == w_ * h_)]
    A.paste(im.resize((im.width + 4, im.height + 4)), (x_ + 3, y_ + 3)); A.paste(im, (x_ + 5, y_ + 5)); J[n] = [(x_ + 6) / W, (y_ + 6) / W, (x_ + im.width + 4) / W, (y_ + im.height + 4) / W, im.width / im.height]
print('hauteur utilisée', y + h, 'sur', W, len(L), 'panneaux'); assert y + h < W
f = D + '/game/assets/textures/signs.png'; O = Image.open(f).convert('RGB') if os.path.exists(f) else A; O = O if O.height > W else A; O.paste(A, (0, 0)); O.save(f); # la deuxième page (panneaux.py) reste
json.dump(J, open(D + '/build/world/signs.json', 'w', encoding='utf8'), ensure_ascii=False)
