# Aide de jeu.sh : prépare la liste d'étapes, puis assemble la planche des captures de cette session (les anciennes sont ignorées).
import json, sys, glob, os
if sys.argv[1] == 'liste':
    d = json.load(open(sys.argv[2], encoding='utf8')); d = d if isinstance(d, dict) else {'s': d}; d['out'] = sys.argv[3]; json.dump(d, open(sys.argv[3] + '/_s.json', 'w'))
else:
    from PIL import Image, ImageDraw
    d, t0, c = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); F = [f for f in sorted(glob.glob(d + '/*.png')) if os.path.getmtime(f) >= t0]
    if F:
        a = Image.open(F[0]); w = 960 if c <= 2 else 640; h = round(w * a.height / a.width); im = Image.new('RGB', (w * c, h * ((len(F) + c - 1) // c)))
        for i, f in enumerate(F): a = Image.open(f).convert('RGB').resize((w, h), Image.LANCZOS); ImageDraw.Draw(a).text((w // 2, 6), os.path.basename(f)[:-4], fill=(255, 255, 0)); im.paste(a, ((i % c) * w, (i // c) * h))
        im.save(d + '/_planche.jpg', quality=88)
