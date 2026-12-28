# Images de l'atelier : plateau tournant (logo), affiches, panneaux et écrans. Tout est dessiné ici, aucune vraie marque. python tools/blender/atelier_images.py
import os, json, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); O = R + '/game/assets/decor/'; T = R + '/build/decor/'; os.makedirs(O, exist_ok=True); os.makedirs(T, exist_ok=True)
FO = R + '/game/assets/fonts/Inter.woff2'
def ft(s, gras='Bold'): f = ImageFont.truetype(FO, int(s * .86)); f.set_variation_by_name(gras); return f
rng = np.random.default_rng(3)
OR, CREME, NOIR, ORANGE, ROUGE, BLEU = (240, 172, 52), (238, 226, 200), (24, 25, 28), (226, 104, 28), (176, 32, 26), (30, 74, 128)
V = json.load(open(R + '/game/assets/ui/vignettes.json')); VG = Image.open(R + '/game/assets/ui/vignettes.png').convert('RGBA')
def voiture(id, l): x, y = V['i'][id][:2]; m = VG.crop((x, y, x + V['w'], y + V['h'])); return m.resize((l, l * V['h'] // V['w']), Image.LANCZOS)
def centre(d, x, y, t, s, c, esp=0):
    f = ft(s)
    if not esp: d.text((x, y), t, font=f, fill=c, anchor='mm'); return
    L = [f.getlength(q) + esp for q in t]; x -= (sum(L) - esp) / 2
    for q, l in zip(t, L): d.text((x, y), q, font=f, fill=c, anchor='lm'); x += l
def rayons(d, c, r0, r1, n, col, dec=0., part=.5):
    for k in range(n): a = (k + dec) * 2 * math.pi / n; b = a + 2 * math.pi / n * part; d.polygon([(c[0] + math.cos(q) * r, c[1] + math.sin(q) * r) for q, r in ((a, r0), (a, r1), (b, r1), (b, r0))], fill=col)
def use(im, f=.10, g=6): # usure et grain de peinture
    a = np.asarray(im).astype(float); h, w = a.shape[:2]; n = np.zeros((h, w))
    for k in (4, 16, 64): q = Image.fromarray((rng.random((k * h // max(h, w) + 2, k * w // max(h, w) + 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); n += np.asarray(q) / 255. / 3
    a[..., :3] = a[..., :3] * (1 - f + 2 * f * n[..., None]) + rng.normal(0, g, (h, w, 1)); return Image.fromarray(a.clip(0, 255).astype(np.uint8), im.mode)
# ---------- plateau tournant ----------
S = 2048; q = S * 2; im = Image.new('RGB', (q, q), NOIR); d = ImageDraw.Draw(im); c = q / 2; rond = lambda r, col: d.ellipse((c - r * c, c - r * c, c + r * c, c + r * c), fill=col)
OR_, CR_, GR_, OG_ = (184, 128, 40), (206, 196, 172), (44, 45, 49), (150, 66, 22) # teintes sourdes : la voiture doit rester la vedette
rond(.985, OR_); rond(.972, NOIR); rond(.735, OR_); rond(.722, NOIR); rayons(d, (c, c), 0, .722 * c, 24, GR_); rayons(d, (c, c), .50 * c, .700 * c, 24, OR_, .20, .10); rond(.44, NOIR); rond(.42, OG_); rond(.398, NOIR); rond(.365, OR_)
# soleil et route
rond(.365, OR_); d.pieslice((c - .365 * c, c - .365 * c, c + .365 * c, c + .365 * c), 12, 168, fill=NOIR); y0 = c + .365 * c * math.sin(math.radians(12))
d.polygon([(c - .025 * c, y0), (c + .025 * c, y0), (c + .15 * c, c + .333 * c), (c - .15 * c, c + .333 * c)], fill=CR_)
for k in range(4): a, b = .10 + k * .24, .22 + k * .24; h = c + .345 * c - y0; w = lambda t: .004 * c + .016 * c * t; d.polygon([(c - w(a), y0 + h * a), (c + w(a), y0 + h * a), (c + w(b), y0 + h * b), (c - w(b), y0 + h * b)], fill=NOIR)
def arc(txt, r, s, col, a0, sens=1):
    global im
    f = ft(s); L = [f.getlength(t) * 1.08 for t in txt]; tot = sum(L) / (r * c); a = a0 - tot / 2 * sens
    for t, l in zip(txt, L):
        a += l / 2 / (r * c) * sens; g = Image.new('L', (s * 2, s * 2), 0); ImageDraw.Draw(g).text((s, s), t, font=f, fill=255, anchor='mm'); g = g.rotate(-math.degrees(a) - (90 if sens > 0 else -90), Image.BICUBIC); im.paste(Image.new('RGB', g.size, col), (int(c + math.cos(a) * r * c - s), int(c + math.sin(a) * r * c - s)), g); a += l / 2 / (r * c) * sens
arc('GARAGE HÉLIOS', .848, 400, CR_, -math.pi / 2); arc('PORT-SOLANE', .848, 330, OR_, math.pi / 2, -1); d = ImageDraw.Draw(im)
for a in (0.0, math.pi): x, y = c + math.cos(a) * .848 * c, c + math.sin(a) * .848 * c; rayons(d, (x, y), 78, 150, 12, OR_); d.ellipse((x - 58, y - 58, x + 58, y + 58), fill=OR_)
use(im.resize((S, S), Image.LANCZOS), .07, 2.5).save(O + 'plateau.png')
# ---------- atlas ----------
W = 2048; at = Image.new('RGB', (W, W), (128, 128, 128)); J = {}; px, py, ph = 8, 8, 0
def pose(nom, m):
    global px, py, ph
    m = m.convert('RGB'); w, h = m.size
    if px + w + 8 > W: px = 8; py += ph + 8; ph = 0
    assert py + h <= W, nom
    at.paste(m.resize((w + 8, h + 8)), (px - 4, py - 4)); at.paste(m, (px, py)); J[nom] = [px / W, py / W, (px + w) / W, (py + h) / W, w / h]; px += w + 8; ph = max(ph, h)
def degrade(w, h, a, b): t = np.linspace(0, 1, h)[:, None, None]; return Image.fromarray(np.broadcast_to(np.array(a) * (1 - t) + np.array(b) * t, (h, w, 3)).astype(np.uint8))
m = degrade(640, 900, (28, 70, 120), (240, 150, 60)); d = ImageDraw.Draw(m); rayons(d, (320, 560), 150, 900, 36, (250, 190, 90)); d.ellipse((150, 390, 490, 730), fill=(252, 214, 120)); d.rectangle((0, 640, 640, 900), fill=(24, 30, 44)); d.polygon([(250, 640), (390, 640), (640, 900), (0, 900)], fill=(52, 56, 66)); v = voiture('vulcan', 560); m.paste(v, (40, 520), v); d.rectangle((0, 0, 640, 250), fill=(20, 40, 72)); d.rectangle((0, 250, 640, 262), fill=CREME); centre(d, 320, 90, 'GRAND PRIX', 92, CREME); centre(d, 320, 190, 'DE LA CALA', 92, OR); centre(d, 320, 850, 'CIRCUIT DE LA CALA', 40, CREME, 4); pose('solane', use(m))
m = degrade(640, 900, (206, 190, 160), (188, 120, 62)); d = ImageDraw.Draw(m); d.polygon([(0, 520), (150, 330), (260, 430), (420, 250), (640, 500), (640, 900), (0, 900)], fill=(150, 78, 40)); d.polygon([(0, 640), (200, 540), (640, 660), (640, 900), (0, 900)], fill=(96, 50, 30)); v = voiture('kairos', 580); m.paste(v, (30, 500), v); centre(d, 320, 90, 'RALLYE', 128, ROUGE); centre(d, 320, 200, 'MER DE SABLE', 66, NOIR); centre(d, 320, 850, '3 JOURS  ·  900 KM', 44, CREME, 3); pose('rallye', use(m))
m = Image.new('RGB', (640, 420), OR); d = ImageDraw.Draw(m); d.rectangle((18, 18, 622, 402), outline=NOIR, width=8); d.ellipse((40, 90, 280, 330), fill=NOIR); d.ellipse((92, 142, 228, 278), fill=CREME); rayons(d, (160, 210), 20, 66, 10, NOIR); centre(d, 450, 150, 'PNEUS', 96, NOIR); centre(d, 450, 245, 'MÉRIDIEN', 60, ROUGE); centre(d, 450, 320, 'tiennent la route', 32, NOIR); pose('pneus', use(m))
m = Image.new('RGB', (420, 560), (235, 235, 230)); d = ImageDraw.Draw(m); d.rectangle((0, 0, 420, 110), fill=BLEU); centre(d, 210, 56, 'SÉCURITÉ', 60, (255, 255, 255))
for k, t in enumerate(('Lunettes', 'Gants', 'Chaussures', 'Cales posées')): d.ellipse((30, 135 + k * 103, 110, 215 + k * 103), fill=BLEU); d.line((52, 176 + k * 103, 66, 192 + k * 103, 92, 158 + k * 103), fill=(255, 255, 255), width=10); d.text((130, 175 + k * 103), t, font=ft(40), fill=NOIR, anchor='lm')
pose('securite', use(m, .04, 2))
for nom, t in (('numero', 'POSTE 1'), ('numero2', 'POSTE 2')): m = Image.new('RGB', (520, 130), (30, 32, 36)); centre(ImageDraw.Draw(m), 260, 66, t, 92, CREME, 6); pose(nom, m)
m = Image.new('RGB', (200, 200), ROUGE); d = ImageDraw.Draw(m); d.rectangle((8, 8, 192, 192), outline=(255, 255, 255), width=5); d.rounded_rectangle((78, 66, 122, 172), 16, fill=(255, 255, 255)); d.rectangle((92, 42, 108, 70), fill=(255, 255, 255)); d.line((108, 50, 148, 62), fill=(255, 255, 255), width=9); pose('feu', m)
m = Image.new('RGB', (200, 180), (236, 190, 20)); d = ImageDraw.Draw(m); d.polygon([(100, 12), (190, 168), (10, 168)], outline=NOIR, width=10); d.polygon([(108, 50), (74, 112), (98, 112), (88, 152), (128, 92), (102, 92)], fill=NOIR); pose('elec', m)
m = Image.new('RGB', (760, 436), (12, 18, 28)); d = ImageDraw.Draw(m); d.rectangle((0, 0, 760, 52), fill=(20, 32, 48)); d.text((20, 26), 'HÉLIOS  Diagnostic', font=ft(28), fill=CREME, anchor='lm'); v = voiture('aurion', 380); m.paste(v, (12, 90), v)
for k, (t, x) in enumerate((('Moteur', .92), ('Freins', .78), ('Pneus', .64), ('Batterie', .97))): y = 90 + k * 56; d.text((430, y), t, font=ft(26), fill=(190, 205, 220), anchor='lm'); d.rounded_rectangle((560, y - 8, 735, y + 8), 8, fill=(36, 50, 68)); d.rounded_rectangle((560, y - 8, 560 + 175 * x, y + 8), 8, fill=(70, 200, 130) if x > .7 else OR)
P = [(20 + i * 7.2, 400 - 90 * (.5 + .5 * math.sin(i * .11)) * (.4 + i / 170) - rng.random() * 6) for i in range(101)]; d.line(P, fill=OR, width=4); d.line([(x, 410 - (410 - y) * .6) for x, y in P], fill=(70, 150, 230), width=3); pose('ecran', m)
m = Image.new('RGB', (440, 320), (10, 26, 18)); d = ImageDraw.Draw(m); centre(d, 220, 50, 'ÉQUILIBRAGE', 38, (120, 230, 150)); centre(d, 120, 160, '05', 110, (150, 255, 180)); centre(d, 320, 160, '00', 110, (150, 255, 180)); centre(d, 120, 260, 'INT  g', 34, (90, 170, 110)); centre(d, 320, 260, 'EXT  g', 34, (90, 170, 110)); pose('ecran2', m)
at.save(O + 'images.png'); json.dump(J, open(T + 'images.json', 'w')); print('atlas rempli jusque', py + ph)
