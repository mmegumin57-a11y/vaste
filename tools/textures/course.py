# Panneaux de course : marques, départ/arrivée, damier, chevrons, distances de freinage → course_a.png (2048×1024) + rectangles dans course.json
import json, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')); F = 'C:/Windows/Fonts/'; K = 2; im = Image.new('RGB', (2048 * K, 1024 * K), (20, 20, 22)); d = ImageDraw.Draw(im); R = {}
def police(n, s, v=None):
    f = ImageFont.truetype(F + n, int(s * K))
    if v:
        try: f.set_variation_by_name(v)
        except Exception: pass
    return f
def cale(s, n, t, w, v=None):
    while t > 8:
        f = police(n, t, v)
        if f.getlength(s) <= w * K: return f
        t -= 1
def txt(x, y, s, f, c, a='mm'): d.text((x * K, y * K), s, font=f, fill=c, anchor=a)
def rect(x, y, w, h, c): d.rectangle([x * K, y * K, (x + w) * K - 1, (y + h) * K - 1], c)
def poly(p, c): d.polygon([(x * K, y * K) for x, y in p], c)
B = 'bahnschrift.ttf'
M = [('SOLANE', (232, 178, 10), (16, 16, 18), B, 'Bold'), ('FORGIA', (156, 12, 18), (246, 240, 226), 'georgiab.ttf', None), ('HÉLION', (8, 22, 38), (90, 214, 255), B, 'Light'), ('VESTA RACING', (240, 240, 238), (178, 16, 22), 'ariblk.ttf', None), ('NOCTURNE', (12, 12, 15), (214, 216, 222), 'times.ttf', None), ('AÉRION', (18, 66, 140), (255, 255, 255), B, 'SemiBold'), ('CALA MARINE', (6, 92, 108), (250, 246, 232), 'georgiaz.ttf', None), ('RIPASSO', (206, 84, 8), (255, 255, 255), 'ariblk.ttf', None), ('IRONSIDE', (30, 32, 34), (232, 104, 16), 'impact.ttf', None), ('PARADOXE', (62, 20, 104), (240, 214, 255), B, 'Light'), ('ÉCURIE VASTE', (16, 40, 88), (255, 214, 60), B, 'Bold'), ('ABYSSALE', (230, 142, 14), (10, 34, 60), B, 'SemiBold')]
for i, (n, bg, c, f, v) in enumerate(M):
    x, y = (i % 4) * 512, (i // 4) * 128; rect(x, y, 512, 128, bg); fo = cale(n, f, 86, 400, v); txt(x + 256, y + 63, n, fo, c)
    if n == 'SOLANE': poly([(x + 18, y + 104), (x + 52, y + 24), (x + 68, y + 24), (x + 34, y + 104)], c); poly([(x + 444, y + 104), (x + 478, y + 24), (x + 494, y + 24), (x + 460, y + 104)], c)
    if n in ('ÉCURIE VASTE', 'AÉRION'): rect(x, y + 112, 512, 6, c)
    if n == 'HÉLION': rect(x + 60, y + 104, 392, 3, c)
    if n == 'IRONSIDE': [poly([(x + q, y + 128), (x + q + 14, y + 112), (x + q + 28, y + 112), (x + q + 14, y + 128)], c) for q in range(-10, 520, 28)]
    R['m%d' % i] = [x, y, 512, 128]
rect(0, 384, 1024, 128, (8, 9, 11)); txt(512, 449, 'DÉPART', police(B, 104, 'Bold'), (255, 255, 255)); R['depart'] = [0, 384, 1024, 128]
rect(1024, 384, 1024, 128, (8, 9, 11)); txt(1536, 449, 'ARRIVÉE', police(B, 104, 'Bold'), (255, 255, 255)); R['arrivee'] = [1024, 384, 1024, 128]
for i in range(32):
    for j in range(4): rect(i * 32, 512 + j * 32, 32, 32, (244, 244, 242) if (i + j) % 2 else (14, 14, 16))
R['damier'] = [0, 512, 1024, 128]
rect(1024, 512, 512, 128, (238, 238, 236)); [rect(1024 + q * 128, 512, 64, 128, (186, 16, 20)) for q in range(4)]; R['raye'] = [1024, 512, 512, 128]
rect(1536, 512, 128, 128, (236, 190, 14)); poly([(1536 + 26, 512 + 14), (1536 + 66, 512 + 14), (1536 + 106, 512 + 64), (1536 + 66, 512 + 114), (1536 + 26, 512 + 114), (1536 + 66, 512 + 64)], (14, 14, 16)); R['chevron'] = [1536, 512, 128, 128]
rect(1664, 512, 128, 128, (240, 240, 238)); R['blanc'] = [1680, 528, 96, 96]; rect(1792, 512, 128, 128, (120, 122, 126)); R['metal'] = [1808, 528, 96, 96]; rect(1920, 512, 128, 128, (22, 23, 26)); R['noir'] = [1936, 528, 96, 96]
for i, n in enumerate((150, 100, 50)):
    x = i * 192; rect(x, 640, 192, 256, (244, 244, 242)); txt(x + 96, 732, str(n), police(B, 88, 'Bold'), (14, 14, 16)); [poly([(x + 24, 860 - q * 26), (x + 168, 834 - q * 26), (x + 168, 850 - q * 26), (x + 24, 876 - q * 26)], (186, 16, 20)) for q in range(3 - i)]; R['f%d' % n] = [x, 640, 192, 256]
for i, (a, b) in enumerate((((186, 16, 20), 'VASTE'), ((14, 74, 160), 'CALA'), ((236, 178, 10), 'SOLANE'), ((14, 14, 16), 'GRAND PRIX'))): # drapeaux verticaux
    x = 576 + i * 96; rect(x, 640, 96, 384, a); t = Image.new('RGBA', (384 * K, 96 * K), (0, 0, 0, 0)); ImageDraw.Draw(t).text((192 * K, 48 * K), b, font=cale(b, B, 62, 330, 'Bold'), fill=(255, 255, 255) if i != 2 else (16, 16, 18), anchor='mm'); t = t.rotate(90, expand=True); im.paste(t, (x * K, 640 * K), t); R['d%d' % i] = [x, 640, 96, 384]
rect(960, 640, 1088, 128, (8, 9, 11)); txt(1504, 705, 'POINT DE CONTRÔLE', cale('POINT DE CONTRÔLE', B, 92, 980, 'SemiBold'), (255, 255, 255)); R['controle'] = [960, 640, 1088, 128]
im = im.resize((2048, 1024), Image.LANCZOS); im.save(D + '/game/assets/textures/course_a.png'); json.dump({k: [round(v[0] / 2048, 5), round(v[1] / 1024, 5), round(v[2] / 2048, 5), round(v[3] / 1024, 5)] for k, v in R.items()}, open(D + '/game/assets/textures/course.json', 'w')); print(len(R), 'motifs')
