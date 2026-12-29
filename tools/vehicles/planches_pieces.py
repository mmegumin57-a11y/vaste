# Contrôle en photo : chaque pièce de l'atelier sur chaque voiture. Lancé par : bash tools/pieces.sh [voitures…] [-- familles…] : planches dans build/pieces/<famille>_<n>.jpg
# GL=1 : rendu du téléphone. Trois jeux tournent en parallèle, environ une minute pour une famille sur les vingt voitures.
import json, os, subprocess, sys, re
from PIL import Image, ImageDraw
ICI = os.path.dirname(os.path.abspath(__file__)); RAC = os.path.abspath(os.path.join(ICI, '..', '..')); OUT = os.path.join(RAC, 'build', 'pieces'); os.makedirs(OUT, exist_ok=True)
A = json.load(open(os.path.join(RAC, 'game/assets/models/atelier.json'), encoding='utf8'))
H_ = json.load(open(os.path.join(RAC, 'game/assets/models/vehicules.json'), encoding='utf8'))
# vues : [azimut (0 : devant, 180 : derrière), hauteur, recul (en longueurs de voiture), angle, décalage x, y, z]. z négatif : vers l'avant
VUES = {'lame': [[32, .55, .95, 30, 0, -.2, -1.2], [0, .25, .9, 28, 0, -.15, -1.2], [84, .2, .72, 26, 0, -.2, -1.35]], 'ail': [[148, 1.0, 1.0, 30, 0, .2, 1.2], [92, .35, .85, 28, 0, .2, 1.2]], 'jupe': [[62, .5, 1.0, 30, 0, -.25, 0], [90, .1, 1.0, 28, 0, -.25, 0]], 'ailes': [[50, .7, 1.0, 32, 0, -.1, -.3], [90, .3, 1.15, 32, 0, -.1, 0]],
        'diff': [[158, .15, .85, 30, 0, -.2, 1.2], [90, .1, .7, 26, 0, -.2, 1.5]], 'echap': [[152, .2, .75, 28, 0, -.2, 1.3]], 'prise': [[28, 1.5, .95, 30, 0, .1, -.9]], 'capot': [[28, 1.5, .95, 30, 0, .1, -.9]], 'siege': [0, 0], 'arceau': [0, 0, 0], 'toit': [[35, .9, 1.0, 30, 0, .4, 0]], 'pcav': [[32, .55, .95, 30, 0, -.2, -1.2], [84, .2, .72, 26, 0, -.2, -1.35]], 'pcar': [[150, .5, .95, 30, 0, -.2, 1.2]]}
def vues(k, id): # vues d'une famille ; l'intérieur se regarde depuis la cabine
    if k not in ('siege', 'arceau'): return [[*w[:5], w[5] + (H_[id]['h'] - 1.35) * {'ail': .75, 'toit': .8}.get(k, 0), w[6]] for w in VUES[k]]
    s, h, l = H_[id]['siege'], H_[id]['h'], H_[id]['l']; y = s[1] - h * .45
    return [[-14, .28, .92 / l, 62, -.12, y + .30, s[2] + .05], [62, .55, 2.6 / l, 34, 0, y + .30, s[2] + .1]] if k == 'siege' else [[-10, .20, 1.05 / l, 72, 0, y + .42, s[2] + .20], [58, .75, 3.6 / l, 34, 0, y + .35, s[2] + .1], [150, .75, 3.6 / l, 34, 0, y + .35, s[2] + .1]]
NUM = [int(q) for q in os.environ.get('NUM', '').split(',') if q] # NUM=2,5 : seulement ces numéros de pièce
def lancer(L, k):
    f = os.path.join(OUT, 'liste%d_%d.json' % (os.getpid(), k)); json.dump(L, open(f, 'w')); G = os.environ['G_PC']
    return subprocess.Popen([G, *(['--rendering-method', 'gl_compatibility'] if os.environ.get('GL') else []), '--path', os.path.join(RAC, 'game'), 'res://scenes/studio.tscn', '--audio-driver', 'Dummy', '--position', '-4000,100', '--disable-vsync', '--', '--studio=' + f.replace('\\', '/')], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf8', errors='replace', env={**os.environ, 'STUDIO_T': '170'})
def main():
    a = sys.argv[1:]; i = a.index('--') if '--' in a else len(a); ids = a[:i] or list(A); fam = a[i + 1:] or list(VUES); J = []; P = {}
    for id in ids:
        E = [q for q in A[id]['p'] if re.sub(r'\d+$', '', q) in fam]; e = []; n = 0
        for q in E:
            k = re.sub(r'\d+$', '', q); v = int(q[len(k):] or 1)
            if NUM and v not in NUM: continue
            e.append(dict(p={k: v}, vues=vues(k, id))); P.setdefault(k, []).append((id, q, [os.path.join(OUT, 'x_%s_%d.png' % (id, n + j)) for j in range(len(VUES[k]))])); n += len(VUES[k])
        if e: J.append(dict(id=id, out=os.path.join(OUT, 'x_' + id).replace('\\', '/'), c=[.62, .64, .66], metal=.3, tod=10.5, cover=.6, planche=float(bool(e) and any(q in ('siege', 'arceau') for q in e[0]['p'])), essais=e))
    for f in P.values():
        for _, _, L in f: [os.remove(x) for x in L if os.path.exists(x)]
    R = [lancer(J[k::3], k) for k in range(3) if J[k::3]]
    for r in R:
        try: o = r.communicate(timeout=200)[0]
        except subprocess.TimeoutExpired: r.kill(); o = 'ERROR : trop long, arrêté'
        [print(l) for l in o.splitlines() if 'ERROR' in l and 'BUG' not in l][:5]
    W, H = 480, 270
    for k, L in P.items():
        nv = len(VUES[k]); col = max(1, 6 // nv); par = col * 6
        for g in range(0, len(L), par):
            S = L[g:g + par]; im = Image.new('RGB', (col * nv * W, -(-len(S) // col) * H)); d = ImageDraw.Draw(im)
            for n, (id, q, F) in enumerate(S):
                for j, x in enumerate(F):
                    if os.path.exists(x): im.paste(Image.open(x).convert('RGB').resize((W, H)), ((n % col * nv + j) * W, n // col * H))
                d.text((n % col * nv * W + 8, n // col * H + 6), id + ' ' + q, fill=(255, 40, 40))
            o = os.path.join(OUT, '%s_%d.jpg' % (k, g // par)); im.save(o, quality=88); print(os.path.relpath(o, RAC), im.size)
if __name__ == '__main__': main()
