"""Mesure sur le banc d'essai ce que chaque niveau de moteur, de freins et de pneus fait gagner aux voitures, pour l'atelier.
   PYTHONUTF8=1 python tools/vehicles/mesures.py   (après un réglage de conduite ; environ 1 min) -> game/assets/models/mesures.json"""
import json, re, subprocess, sys, os, shutil
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); os.chdir(R)
ids = list(json.load(open('game/assets/models/atelier.json', encoding='utf8'))); lots = [ids[i::4] for i in range(4)]
SH = shutil.which('bash')  # celui de Git, pas celui de Windows
def un(l): return subprocess.run([SH, 'tools/essai.sh', 'niveaux:' + ','.join(l)], capture_output=True, text=True, encoding='utf8', errors='replace', env={**os.environ, 'N': '60'}).stdout
with ThreadPoolExecutor(4) as p: txt = '\n'.join(p.map(un, lots))
M = {}
for m in re.finditer(r'^(\w+)\s+niveau (\d) \| 0-100 ([\d.]+) s \| 100-0 ([\d.]+) m \| virage ([\d.]+) g', txt, re.M):
    q = M.setdefault(m[1], {'moteur': [], 'freins': [], 'pneus': []}); q['moteur'].append(float(m[3])); q['freins'].append(float(m[4])); q['pneus'].append(float(m[5]))
manque = [i for i in ids if len(M.get(i, {}).get('pneus', [])) != 4]
if manque: print(txt[-3000:]); sys.exit('mesures manquantes : ' + ', '.join(manque))
s = json.dumps(M, separators=(',', ':')); open('game/assets/models/mesures.json', 'w', encoding='utf8', newline='\n').write(s + '\n')
for k, q in M.items(): print('%-9s' % k, q, '' if q['moteur'] == sorted(q['moteur'], reverse=True) and q['freins'] == sorted(q['freins'], reverse=True) and q['pneus'] == sorted(q['pneus']) else '<- PAS DE GAIN')
