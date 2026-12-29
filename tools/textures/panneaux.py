# Panneaux d'autoroute, de routes, de pistes et de sentiers : deuxième page de signs.png (la première, faite par signs.py, ne change pas).   python tools/textures/panneaux.py
# Écrit tools/world/v3/panneaux.json : nom -> u0 v0 u1 v1 rapport ; v entre 1 et 2 désigne la deuxième page.
import json, os, math
from PIL import Image, ImageDraw, ImageFont
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')); F = 'C:/Windows/Fonts/'; W = 2048; K = 2; BA = 'bahnschrift.ttf'; B, V, M, R, J_, BL = (16, 70, 150), (8, 92, 60), (112, 66, 34), (186, 22, 28), (246, 196, 24), (246, 246, 244); L = []
def font(s, var='SemiBold'):
    f = ImageFont.truetype(F + BA, int(s * K))
    try: f.set_variation_by_name(var)
    except Exception: pass
    return f
def fit(t, s, w, var='SemiBold'):
    while s > 9 and font(s, var).getlength(t) > w * K: s -= 1
    return font(s, var)
def fond(w, h, c, bord=BL): im = Image.new('RGB', (w * K, h * K), bord); d = ImageDraw.Draw(im); d.rounded_rectangle([5 * K, 5 * K, (w - 5) * K, (h - 5) * K], 10 * K, c); return im, d
def txt(d, x, y, t, f, c=BL, a='lm'): d.text((x * K, y * K), t, font=f, fill=c, anchor=a)
def fleche(d, x, y, r, ang, c=BL): a = math.radians(ang); d.polygon([((x + r * (u * math.cos(a) - v * math.sin(a))) * K, (y + r * (u * math.sin(a) + v * math.cos(a))) * K) for u, v in [(0, -1), (.8, 0), (.3, 0), (.3, 1), (-.3, 1), (-.3, 0), (-.8, 0)]], c)
def add(n, im): L.append((n, im.resize((round(im.width / K * .8), round(im.height / K * .8)), Image.LANCZOS)))
def cart(d, x, y, t, c, w=None): f = font(26, 'Bold'); w = w or f.getlength(t) / K + 18; d.rounded_rectangle([x * K, (y - 17) * K, (x + w) * K, (y + 17) * K], 6 * K, BL); d.rounded_rectangle([(x + 2) * K, (y - 15) * K, (x + w - 2) * K, (y + 15) * K], 5 * K, c); txt(d, x + w / 2, y + 1, t, f, BL, 'mm'); return w
P = json.load(open(D + '/tools/world/v3/voies.json', encoding='utf8')); E = P['echangeurs']
for e in E: # annonce de sortie, puis flèche au départ de la bretelle
    n = e['dir'][:3]; h = 78 + 50 * len(n); im, d = fond(480, h, B); w = 0; d.rounded_rectangle([20 * K, 16 * K, 150 * K, 56 * K], 8 * K, BL); txt(d, 85, 37, 'Sortie %d' % e['n'], font(27, 'Bold'), B, 'mm'); txt(d, 458, 37, '1000 m', font(34), BL, 'rm')
    for i, t in enumerate(n): txt(d, 26, 88 + 50 * i, t, fit(t, 42, 430))
    add('ann:' + e['id'], im); im, d = fond(480, 30 + 50 * len(n), B)
    for i, t in enumerate(n): txt(d, 26, 40 + 50 * i, t, fit(t, 42, 350))
    fleche(d, 428, 15 + 25 * len(n), 32, 45); add('sor:' + e['id'], im)
    for s in (1, -1): # confirmation après l'entrée : les trois échangeurs suivants
        k = E.index(e); q = [E[(k + s * j) % len(E)] for j in (1, 2, 4)]; im, d = fond(480, 176, B); a = cart(d, 22, 32, 'A1', R); txt(d, 32 + a, 33, 'Grande Boucle', font(28))
        for i, v in enumerate(q): txt(d, 26, 76 + 38 * i, v['nom'], fit(v['nom'], 33, 320)); txt(d, 456, 76 + 38 * i, '%d km' % max(1, round(((v['s'] - e['s']) * s % 18470) / 1000)) if 's' in v else '', font(30), BL, 'rm')
        add('conf:%s%s' % (e['id'], '+' if s > 0 else '-'), im)
for n, t in (('a1', 'A1'),): im, d = fond(90, 54, R); txt(d, 45, 28, t, font(34, 'Bold'), BL, 'mm'); add('a1', im)
def simple(n, w, h, c, lignes, s=40, bord=BL, coul=BL):
    im, d = fond(w, h, c, bord)
    for i, t in enumerate(lignes): txt(d, w / 2, h * (i + .5) / len(lignes) + 1, t, fit(t, s, w - 34), coul, 'mm')
    add(n, im)
simple('peage1', 360, 110, B, ['PÉAGE', '600 m']); simple('peage', 520, 74, (14, 40, 92), ['GARE DE PÉAGE D’ÉMELINE'], 40); simple('telepeage', 150, 60, (232, 120, 16), ['télépéage'], 28); simple('cb', 150, 60, B, ['cartes'], 28)
for i, n in P['aires'].items(): simple('aire:' + i, 440, 116, B, [n, 'station · boutique · vue'], 38); simple('aire1:' + i, 440, 116, B, [n, '800 m'], 38)
for n, t in P['ouvrages'].items(): simple('ouv:' + n, 440, 100 if len(t) > 1 else 64, M, t, 34)
for i, t in enumerate(['Plaines d’Émeline', 'Mer d’Ambre', 'Couronne Blanche', 'Lac Sélène', 'Hautes-Dorées', 'Côte Céladon', 'Sylve d’Émeraude', 'Terres de Cendre']): simple('reg:%d' % i, 440, 64, M, [t], 36)
def rang(n, lignes, c=BL, coul=(18, 20, 24)): # panneaux de carrefour : fond blanc, vert ou bois
    h = 14 + 46 * len(lignes); im, d = fond(400, h, c, (40, 42, 46) if c == BL else BL)
    for i, (t, km, a) in enumerate(lignes): y = 7 + 46 * i + 23; g = a <= 0; fleche(d, 36 if g else 364, y, 15, a, coul); txt(d, 64 if g else 24, y, t, fit(t, 30, 236), coul); txt(d, 382 if g else 332, y, km, font(25), coul, 'rm')
    add('dir:' + n, im)
for n, q in P['directions'].items(): rang(n, q, *((V, BL) if n.startswith('v_') else (M, BL) if n.startswith('b_') else ()))
def disque(n, bord, fnd, dessin): im = Image.new('RGB', (110 * K, 110 * K), (120, 124, 128)); d = ImageDraw.Draw(im); d.ellipse([3 * K, 3 * K, 107 * K, 107 * K], bord); d.ellipse([15 * K, 15 * K, 95 * K, 95 * K], fnd); dessin(d); add(n, im)
for v in ('30', '70', '110'): disque('lim:' + v, R, (250, 250, 248), lambda d, v=v: txt(d, 55, 57, v, font(50 if len(v) < 3 else 38, 'Bold'), (14, 14, 16), 'mm'))
def carre(n, c, dessin, w=110): im, d = fond(w, w, c); dessin(d, w); add(n, im)
def pieton(d, w): d.polygon([(55 * K, 14 * K), (96 * K, 92 * K), (14 * K, 92 * K)], BL); d.ellipse([50 * K, 32 * K, 61 * K, 43 * K], (14, 14, 16)); d.line([(55 * K, 44 * K), (54 * K, 62 * K), (44 * K, 80 * K)], (14, 14, 16), 5 * K); d.line([(54 * K, 62 * K), (66 * K, 80 * K)], (14, 14, 16), 5 * K); d.line([(42 * K, 56 * K), (56 * K, 48 * K), (68 * K, 58 * K)], (14, 14, 16), 4 * K)
carre('pieton', B, pieton)
def tri(n, dessin, haut=True): im = Image.new('RGB', (120 * K, 106 * K), (120, 124, 128)); d = ImageDraw.Draw(im); P_ = [(60, 2), (118, 103), (2, 103)] if haut else [(2, 3), (118, 3), (60, 104)]; Q = [(60, 24), (99, 92), (21, 92)] if haut else [(21, 14), (99, 14), (60, 82)]; d.polygon([(x * K, y * K) for x, y in P_], R); d.polygon([(x * K, y * K) for x, y in Q], (250, 250, 246)); dessin(d); add(n, im)
tri('cedez', lambda d: None, False); tri('pente', lambda d: (d.polygon([(38 * K, 84 * K), (82 * K, 84 * K), (38 * K, 58 * K)], (14, 14, 16)), txt(d, 66, 58, '8%', font(19, 'Bold'), (14, 14, 16), 'mm'))); tri('virages', lambda d: d.line([(56 * K, 86 * K), (56 * K, 74 * K), (66 * K, 64 * K), (56 * K, 54 * K), (62 * K, 42 * K)], (14, 14, 16), 6 * K, 'curve')); tri('gibier', lambda d: (d.polygon([(40 * K, 78 * K), (52 * K, 62 * K), (72 * K, 60 * K), (82 * K, 78 * K), (74 * K, 72 * K), (56 * K, 74 * K)], (14, 14, 16)), d.line([(74 * K, 60 * K), (80 * K, 46 * K)], (14, 14, 16), 4 * K))); tri('giratoire', lambda d: d.arc([42 * K, 50 * K, 78 * K, 86 * K], 20, 320, (14, 14, 16), 6 * K))
im = Image.new('RGB', (110 * K, 110 * K), (120, 124, 128)); d = ImageDraw.Draw(im); o = [(55 + 53 * math.cos(math.radians(22.5 + 45 * i)), 55 + 53 * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]; d.polygon([(x * K, y * K) for x, y in o], R); txt(d, 55, 57, 'STOP', font(33, 'Bold'), BL, 'mm'); add('stop', im)
carre('priorite', BL, lambda d, w: (d.polygon([(55 * K, 8 * K), (102 * K, 55 * K), (55 * K, 102 * K), (8 * K, 55 * K)], (250, 250, 246), (40, 40, 42)), d.polygon([(55 * K, 22 * K), (88 * K, 55 * K), (55 * K, 88 * K), (22 * K, 55 * K)], J_)))
im, d = fond(260, 90, (16, 18, 22), (16, 18, 22)); [d.polygon([((18 + i * 62) * K, 12 * K), ((44 + i * 62) * K, 12 * K), ((70 + i * 62) * K, 45 * K), ((44 + i * 62) * K, 78 * K), ((18 + i * 62) * K, 78 * K), ((44 + i * 62) * K, 45 * K)], BL) for i in range(3)]; add('chevron', im)
L.sort(key=lambda q: (-q[1].height, -q[1].width)); A = Image.new('RGB', (W, W), (90, 92, 96)); x = y = h = 0; J = {}
for n, im in L:
    if x + im.width + 6 > W: x = 0; y += h + 6; h = 0
    A.paste(im.resize((im.width + 4, im.height + 4)), (x, y)); A.paste(im, (x + 2, y + 2)); J[n] = [round(v, 6) for v in ((x + 3) / W, 1 + (y + 3) / W, (x + im.width + 1) / W, 1 + (y + im.height + 1) / W, im.width / im.height)]; h = max(h, im.height); x += im.width + 6
print('deuxième page :', y + h, 'sur', W, ',', len(L), 'panneaux'); assert y + h < W
f = D + '/game/assets/textures/signs.png'; O = Image.new('RGB', (W, 2 * W)); O.paste(Image.open(f).convert('RGB').crop((0, 0, W, W)), (0, 0)); O.paste(A, (0, W)); O.save(f); json.dump(J, open(D + '/tools/world/v3/panneaux.json', 'w', encoding='utf8'), ensure_ascii=False)
