# Compare les images par seconde de deux séries de mesures (sorties de jeu.sh visite_perf.json, un ou plusieurs fichiers séparés par des virgules).
# python tools/visite_bilan.py ref1.txt[,ref2.txt] [apres1.txt,apres2.txt] ; « pc » ou « tel » : référence de l'étape 0 (docs/mesures_etape0.json)
# python tools/visite_bilan.py --image avant.png apres.png sortie.jpg : avant à gauche, après à droite
import json, re, statistics as st, sys, os
REF = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'docs', 'mesures_etape0.json')
def lire(fs):
    if fs in ('pc', 'tel'): return json.load(open(REF, encoding='utf8'))[fs]
    D = {}
    for f in fs.split(','):
        for l in open(f, encoding='utf8', errors='replace'):
            m = re.match(r'PERF (\S+) : .*?moy ([\d.]+) ms, 1% pires ([\d.]+) ms, max (\d+)\) gpu ([\d.]+) ms.*dessins (\d+), tri ([\d.]+)', l)
            if m: D.setdefault(m[1], []).append([float(x) for x in m.groups()[1:]])
    return {k: [round(st.median(c), 2) for c in zip(*v)] for k, v in D.items()}
if sys.argv[1] == '--image':
    from PIL import Image, ImageDraw
    a, b = (Image.open(f).convert('RGB') for f in sys.argv[2:4]); h = 620; r = [i.resize((round(h * i.width / i.height), h), Image.LANCZOS) for i in (a, b)]; im = Image.new('RGB', (r[0].width + r[1].width + 6, h), 'white'); im.paste(r[0], (0, 0)); im.paste(r[1], (r[0].width + 6, 0)); d = ImageDraw.Draw(im)
    for x, t in ((12, 'AVANT'), (r[0].width + 18, 'APRES')): d.rectangle((x, 10, x + 92, 38), fill=(0, 0, 0)); d.text((x + 10, 13), t, fill='white', font_size=19)
    im.save(sys.argv[4], quality=80); sys.exit()
A = lire(sys.argv[1]); B = lire(sys.argv[2]) if len(sys.argv) > 2 else None; print('| Lieu | images/s | 1 % pires (ms) | carte graphique (ms) | dessins | triangles (M) |' + (' après | écart |' if B else '')); print('| --- ' * (8 if B else 6) + '|')
E_ = []
for k, a in A.items():
    s = '| %s | %d | %.1f | %.1f | %d | %.1f |' % (k, round(1000 / a[0]), a[1], a[3], a[4], a[5])
    if B and k in B: e = (a[0] / B[k][0] - 1) * 100; E_.append(e); s += ' %d | %+.0f %% |' % (round(1000 / B[k][0]), e)
    print(s)
print('\nmoyenne : %.0f images/s' % (1000 / st.mean(a[0] for a in A.values())) + (' -> %.0f, écart médian %+.1f %%' % (1000 / st.mean(b[0] for b in B.values()), st.median(E_)) if B else ''))
