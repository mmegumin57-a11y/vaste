# Photographie des endroits de la carte et les réunit en une planche. python tools/vues.py nom x,y,z[,distance[,azimut°]] … ; ou un fichier JSON [[nom, x, y, z, distance, azimut]…]
# Options (variables) : GL=1 rendu téléphone, TOD=13 heure, COLS=4, L=480 largeur d'une image, FOV=62, EXE=chemin d'une version exportée (pour photographier pendant que la carte se refait). Résultat : build/vues/<PLANCHE>.jpg
import json, math, os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'world'))
from verif_carte import sol, eau
from PIL import Image, ImageDraw
def camera(x, y, z, r, az): # azimut donné, ou le mieux dégagé
    best = None
    for a in ([az] if az is not None else range(0, 360, 20)):
        d = np.array([math.sin(math.radians(a)), math.cos(math.radians(a))]); cx, cz = x + d[0] * r, z + d[1] * r; g = max(float(sol(np.array([cx]), np.array([cz]))[0]), float(eau(np.array([cx]), np.array([cz]))[0])); cy = max(g + 1.8, y + r * .30); t = np.linspace(.08, 1, 30); X, Z = x + d[0] * r * t, z + d[1] * r * t; jeu = (y + (cy - y) * t + .4 - sol(X, Z)).min(); n = min(jeu, 1.) - max(0, cy - y - r * .55) * .15
        if best is None or n > best[0]: best = (n, [cx, cy, cz])
    return [round(float(v), 2) for v in best[1]]
def photos(L, nom='planche', gl=False, tod=13., cols=4, larg=480, fov=62., par=3):
    d = os.path.abspath('build/vues/' + nom); os.makedirs(d, exist_ok=True); S = []
    for i, q in enumerate(L): q = list(q) + [None] * (6 - len(q)); f = f'{d}/{i:03d}.png'; os.path.exists(f) and os.remove(f); S.append(dict(p=q[6] if len(q) > 6 and q[6] else camera(q[1], q[2], q[3], q[4] or 22., q[5]), t=q[1:4], g=False, tod=tod, cover=.3, fov=fov, wait=40, out=f.replace('\\', '/'))); len(q) > 7 and S[-1].update(q[7]); os.environ.get('SAISON') and S[-1].update(saison=int(os.environ['SAISON']))
    G = subprocess.run([shutil.which('bash') or 'bash', '-c', '. tools/godot.sh; cygpath -m "$G"'], capture_output=True, text=True).stdout.strip(); P = [S[i::par] for i in range(par) if S[i::par]]
    def un(k): f = f'{d}/s{k}.json'; json.dump(P[k], open(f, 'w')); r = subprocess.run(([os.path.abspath(os.environ['EXE'])] if os.environ.get('EXE') else [G, '--path', os.path.abspath('game')]) + (['--rendering-method', 'gl_compatibility'] if gl else []) + ['--audio-driver', 'Dummy', '--position', '-4000,100', '--disable-vsync', '--', '--shots=' + f.replace('\\', '/'), '--neuf'] + (['--tel'] if gl else ['--purge']), capture_output=True, text=True, encoding='utf8', errors='replace', env={**os.environ, 'WIN': '960x540'}, timeout=500, cwd=os.path.dirname(os.path.abspath(os.environ['EXE'])) if os.environ.get('EXE') else None); return [l for l in (r.stdout + r.stderr).splitlines() if 'SCRIPT ERROR' in l or 'SHADER ERROR' in l or l.startswith('PURGE')] # PURGE : pixel au calcul impossible, voir purge.gd
    with ThreadPoolExecutor(par) as e: err = sum(e.map(un, range(len(P))), [])
    if err: print('ERREURS', err[:4])
    h = larg * 9 // 16; im = Image.new('RGB', (larg * cols, h * -(-len(L) // cols)))
    for i, q in enumerate(L):
        if not os.path.exists(S[i]['out']): print('manque', q[0]); continue
        a = Image.open(S[i]['out']).convert('RGB').resize((larg, h), Image.LANCZOS); D = ImageDraw.Draw(a); D.rectangle((0, 0, 8 * len(f'{i} {q[0]}') + 6, 14), fill=(0, 0, 0)); D.text((3, 1), f'{i} {q[0]}', fill=(255, 255, 0)); im.paste(a, (i % cols * larg, i // cols * h))
    f = f'build/vues/{nom}.jpg'; im.save(f, quality=86); print(f, im.size); return f
if __name__ == '__main__':
    A = sys.argv[1:]; e = os.environ.get; L = json.load(open(A[0], encoding='utf8')) if A[0].endswith('.json') else [[n, *map(float, p.split(','))] for n, p in zip(A[::2], A[1::2])]
    photos(L, e('PLANCHE', 'planche'), e('GL') == '1', float(e('TOD', 13)), int(e('COLS', 4)), int(e('L', 480)), float(e('FOV', 62)), int(e('PAR', 3)))
