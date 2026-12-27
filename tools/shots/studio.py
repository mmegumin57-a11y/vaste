# python tools/shots/studio.py id[:r,g,b[:tod]] ... [--v "az,h,recul,fov;..."] [--gl] [--col n] : planche des modèles
import sys, json, subprocess, os, re
from PIL import Image, ImageDraw
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')); sys.path.insert(0, D + '/tools'); from godot import GODOT as G; O = D + '/build/studio'; os.makedirs(O, exist_ok=True); a = sys.argv[1:]; opt = lambda k, d: a[a.index(k) + 1] if k in a else d
V = [[float(x) for x in v.split(',')] for v in opt('--v', '35,1.1,1.15,38;-145,1.3,1.15,38;90,.5,1.3,34;0,.6,1.2,34').split(';')]; col = int(opt('--col', 4 if len(V) > 3 else 3)); skip = {i + 1 for i, x in enumerate(a) if x in ('--v', '--col', '--o', '--extra')}; ids = [x for i, x in enumerate(a) if not x.startswith('--') and i not in skip]; L = []; ex = json.loads(opt('--extra', '{}'))
for q in ids:
    P_ = q.startswith('p='); p = q.split(':'); s = dict(id=('p:' + p[0][2:]) if P_ else p[0], vues=V, out=O + '/' + p[0].replace('=', '') + '_' + str(os.getpid())); s.update(ex)
    if P_:
        if len(p) > 1: s['anim'] = p[1]
        if len(p) > 2: s['ph'] = float(p[2])
        s['out'] += '_' + str(len(L)); L.append(s); continue
    if len(p) > 1 and p[1]: s['c'] = [float(x) for x in p[1].split(',')]
    if len(p) > 2: s['tod'] = float(p[2])
    L.append(s)
n = min(3, len(L)); J = []
for k in range(n):
    f = f'{O}/_l{os.getpid()}_{k}.json'
    with open(f, 'w') as h_: json.dump(L[k::n], h_)
    J.append(subprocess.Popen([G, '--path', D + '/game', 'res://scenes/studio.tscn', '--position', '-4000,100', '--disable-vsync'] + (['--rendering-method', 'gl_compatibility'] if '--gl' in a else []) + ['--', '--studio=' + f], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf8', errors='replace'))
for j in J:
    try: o = j.communicate(timeout=50)[0]
    except subprocess.TimeoutExpired: j.kill(); o = j.communicate()[0] + '\nTEMPS DÉPASSÉ'
    print('\n'.join([l for l in o.split('\n') if re.search('ERROR|error|at:|DÉPASS', l)][:14]))
w, h = (960, 540) if col <= 2 else (640, 360) if col == 3 else (560, 315); m = len(L) * len(V); im = Image.new('RGB', (w * min(col, m), h * ((m + col - 1) // col)))
for i, s in enumerate(L):
    for k in range(len(V)):
        f = f"{s['out']}_{k}.png"; q = i * len(V) + k
        if os.path.exists(f): b = Image.open(f).convert('RGB').resize((w, h), Image.LANCZOS); ImageDraw.Draw(b).text((6, 4), s['id'], fill=(255, 220, 0)); im.paste(b, (q % col * w, q // col * h)); os.remove(f)
[os.remove(f'{O}/_l{os.getpid()}_{k}.json') for k in range(n)]
im.save(opt('--o', O + '/planche.jpg'), quality=91); print('planche', im.size)
