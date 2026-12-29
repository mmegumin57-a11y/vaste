# Rassemble tous les contrôles de la carte en une seule liste, du plus grave au plus léger : docs/DEFAUTS_CARTE.md
#   bash tools/tout_verifier.sh   puis   PYTHONIOENCODING=utf8 python tools/world/bilan.py
# Lit build/controle/*.txt. Chaque défaut a son lieu : python tools/vues.py nom x,y,z,25 le photographie.
import sys; sys.stdout.reconfigure(encoding="utf8"); import collections, json, math, os, re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); D = 'build/controle/'; R = {r['id']: r for r in json.load(open('game/assets/world/roads.json', encoding='utf8'))}
lire = lambda f: open(D + f + '.txt', encoding='utf8', errors='replace').read().splitlines() if os.path.exists(D + f + '.txt') else []
nom = lambda i: '%s (`%s`)' % (R[i]['name'], i) if i in R and R[i].get('name') else '`%s`' % i
ATTENDUS = ('tour', 'gabarit', 'carte', 'trous', 'marches', 'obst', 'terre', 'surface', 'arbres', 'pose', 'riviere', 'villages', 'droites', 'rues', 'chevauche')
rates = [k for k in ATTENDUS if not lire(k) or any('Traceback' in l or 'MemoryError' in l for l in lire(k))] # un contrôle arrêté en route (mémoire pleine, erreur) ne vaut pas « zéro défaut »
if rates: print('CONTRÔLE INCOMPLET : ' + ', '.join(rates) + ' : aucune liste écrite, relancer bash tools/tout_verifier.sh'); raise SystemExit(1)
L = []; vus = set()
def note(gravite, route, quoi, x, y, z, detail=''): # un même endroit (25 m) et un même genre de défaut ne comptent qu'une fois
    k = (route, quoi, round(x / 25), round(z / 25))
    if k not in vus: vus.add(k); L.append((gravite, quoi, route, round(x), round(y), round(z), detail))
for l in lire('tour'):
    m = re.match(r'DEFAUT (\S+)\s+(\S+)(.*?)\((-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\) à (-?\d+)', l)
    if not m: continue
    r = m[1].rstrip('<>'); q = m[2]; p = [float(m[i]) for i in (4, 5, 6)]; v = float((re.findall(r'[\d.]+', m[3]) or ['0'])[0])
    if q in ('bloquée', 'retournée', 'TROP'): note(3, r, 'une voiture y reste bloquée', *p)
    elif q == 'chute': note(3, r, 'une voiture y tombe', *p, '%.1f m' % v)
    elif q == 'choc': note(3 if v > 7 else 2, r, 'choc au passage', *p, 'force %.0f' % v)
    else: note(2 if v > 3.5 else 1, r, 'secousse au passage', *p, 'force %.1f' % v)
for l in lire('gabarit'):
    m = re.match(r'(\S+)\s+s(\d+)\s+(\w+) (\w+)\s+de (-?[\d.]+) à (-?[\d.]+) m de haut, à ([+-][\d.]+) m de l axe \[(.*)\]', l)
    if not m or m[4] in ('ASPHALT', 'PAINT', 'YELLOW', 'GRAVEL', 'PAVING') or m[1] == 'circuit': continue
    h, u = float(m[6]), abs(float(m[7])); w = R[m[1]]['w'] / 2; c = [float(v) for v in m[8].split(',')]
    if any(q['p'] == m[1] and math.hypot(q['x'] - c[0], q['z'] - c[2]) < q['r'] for q in json.load(open('tools/world/vus_en_photo.json', encoding='utf8'))): continue # regardé en photo : normal
    note(3 if h > .8 and u < w - 1.2 else 1, m[1], 'objet sur la chaussée', *[float(v) for v in m[8].split(',')], '%s, %.1f m de haut, à %.1f m du milieu' % (m[4].lower(), h, u))
for l in lire('marches'):
    m = re.match(r'(\S+)\s+s(\d+)\s*-(\d+)\s+([\d.]+) m .*\[(.*)\]', l)
    if not m: continue
    v = float(m[4]); piste = m[1] in R and R[m[1]]['t'] == 'dirt'; u = re.search(r'à ([+-][\d.]+) de l axe', l)
    if piste and u and abs(float(u[1])) >= .4 * R[m[1]]['w']: continue # la paroi qui borde une piste n'est pas une marche : la voiture d'essai ne la touche pas
    _c = [float(q) for q in m[5].split(',')]
    if any(q['p'] == m[1] and math.hypot(q['x'] - _c[0], q['z'] - _c[2]) < q['r'] for q in json.load(open('tools/world/vus_en_photo.json', encoding='utf8'))): continue # regardé en photo : normal
    # une piste a des bosses : la voiture d'essai dit si elles gênent
    if v > (.45 if piste else .17): note(2 if v > (.7 if piste else .22) else 1, m[1], 'marche dans la chaussée', *[float(q) for q in m[5].split(',')], '%d cm' % round(v * 100))
for l in lire('trous'):
    m = re.match(r'(\S+).*\[(-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\]', l)
    if m and m[1] in R: note(3, m[1], 'trou dans la chaussée', *[float(m[i]) for i in (2, 3, 4)])
for l in lire('riviere'):
    m = re.match(r'RIVIERE (.*?) \| (-?\d+), (-?\d+), (-?\d+) \| (.*)', l)
    if m: note(2 if m[1].startswith('objet') else 3, 'riviere', m[1], *[float(m[i]) for i in (2, 3, 4)], m[5])
for l in lire('droites'): # le bord d'une fenêtre de calcul : un mur parfaitement droit, que la nature ne fait jamais
    m = re.match(r'\s*(\d+) m \S+ de \((-?\d+), (-?\d+)\) à \((-?\d+), (-?\d+)\), marche ([\d.]+) m, altitude (-?\d+)', l)
    if not m: continue
    x, z = (int(m[2]) + int(m[4])) / 2, (int(m[3]) + int(m[5])) / 2
    if not any(q['p'] == 'droites' and math.hypot(q['x'] - x, q['z'] - z) < q['r'] for q in json.load(open('tools/world/vus_en_photo.json', encoding='utf8'))): note(3 if float(m[6]) > 8 else 2, 'relief', 'mur droit dans le relief', x, int(m[7]), z, '%s m de long, %s m de haut' % (m[1], m[6]))
for l in lire('villages'):
    if '<<<<' in l: L.append((2, 'un seul accès', l.split('  ')[0].strip(), 0, 0, 0, ''))
if os.path.exists('build/audit/pose.json') and lire('pose'):
    J = json.load(open('build/audit/pose.json', encoding='utf8'))
    VUS = json.load(open('tools/world/vus_en_photo.json', encoding='utf8')); nv = 0; FILS = json.load(open('build/v4/fils.json')) if os.path.exists('build/v4/fils.json') else [] # cordes, guirlandes et bannières : ancrer() (rues.mjs) a vérifié que chaque bout est tenu
    def tenu(p):
        for a in FILS:
            d = [a[k + 3] - a[k] for k in range(3)]; t = max(0, min(1, sum((p[k] - a[k]) * d[k] for k in range(3)) / (sum(v * v for v in d) or 1)))
            if sum((p[k] - a[k] - d[k] * t) ** 2 for k in (0, 2)) < 2.6 and -4.5 < p[1] - a[1] - d[1] * t < 1: return True
        return False
    # objets surélevés normaux (toits, cabines, barques), vérifiés en photo
    for v in J['flotte']:
        if v['mat'] in ('PAINT', 'YELLOW'): continue # marquages des rues
        if any(q['p'] == v['paquet'] and q['m'] == v['mat'] and (q['x'] - v['en'][0]) ** 2 + (q['z'] - v['en'][2]) ** 2 < q['r'] ** 2 for q in VUS): nv += 1; continue
        if v['mat'] in ('TISSU', 'LAMP', 'PAINTED') and tenu(v['en']): continue
        if max(v['taille']) > 1.2 and v['vide'] > .25 and v['ecart'] > .5: note(2 if v['vide'] > .6 else 1, v['paquet'], 'objet qui flotte', *v['en'], '%s, %.1f m au-dessus du sol, à %.1f m de tout support' % (v['mat'].lower(), v['vide'], v['ecart']))
for l in lire('rues'): # une structure sur une rue de la ville
    q = l.split()
    if q and q[0] == 'RUE': note(3 if int(q[5]) > 6 else 2, 'ville', 'structure sur une rue', float(q[2]), float(q[3]), float(q[4]), '%s, %s m², paquet %s' % (q[1].replace('_', ' '), q[5], q[6]))
for l in lire('chevauche'): # deux structures l'une dans l'autre
    q = l.split()
    if q and q[0] == 'CHEV': note(2, q[1], 'structures l’une dans l’autre', float(q[2]), float(q[3]), float(q[4]), q[5] + ' cases')
L.sort(key=lambda a: (-a[0], a[1], a[2])); C = collections.Counter(a[0] for a in L); T = {3: 'Graves : à réparer avant tout', 2: 'Gênants', 1: 'Légers'}
o = ['# Défauts de la carte', '', 'Liste écrite par `python tools/world/bilan.py` après `bash tools/tout_verifier.sh`. Ne pas la remplir à la main : relancer les deux commandes.', '', '**%d graves, %d gênants, %d légers.** Pour voir un endroit : `python tools/vues.py nom x,y,z,25`.' % (C[3], C[2], C[1]), '']
for g in (3, 2, 1):
    if not C[g]: continue
    o += ['## ' + T[g], '', '| Défaut | Route ou objet | Lieu (x, y, z) | Détail |', '| --- | --- | --- | --- |']; o += ['| %s | %s | %d, %d, %d | %s |' % (a[1], nom(a[2]), a[3], a[4], a[5], a[6]) for a in L if a[0] == g][:80]; o.append('')
h = 'docs/defauts_historique.json'; H = json.load(open(h, encoding='utf8')) if os.path.exists(h) else []
if os.environ.get('NOTE'): H.append(dict(note=os.environ['NOTE'], graves=C[3], genants=C[2], legers=C[1])); json.dump(H, open(h, 'w', encoding='utf8'), ensure_ascii=False, indent=1)
if H: o += ['## Suivi', '', '| Étape | Graves | Gênants | Légers |', '| --- | --- | --- | --- |'] + ['| %s | %d | %d | %d |' % (q['note'], q['graves'], q['genants'], q['legers']) for q in H] + ['']
open('docs/DEFAUTS_CARTE.md', 'w', encoding='utf8', newline='\n').write('\n'.join(o)); print('défauts : %d graves, %d gênants, %d légers → docs/DEFAUTS_CARTE.md' % (C[3], C[2], C[1]))
for g, n in collections.Counter((a[0], a[1]) for a in L).most_common(): print('  %s : %d' % (g, n))
