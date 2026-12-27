# Version web prête à héberger : découpe et compresse le moteur et les données en morceaux (moins de 26 Mo chacun), écrit la page et les icônes.
# python tools/paquet_web.py <dossier exporté par Godot> <dossier final> [<même jeu exporté avec les textures d'ordinateur>] : la page choisit elle-même les bonnes données
import sys, os, gzip, hashlib, json, shutil
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
from fuites_web import corrige
src, dst = sys.argv[1:3]; pc = sys.argv[3] if len(sys.argv) > 3 else None; N = 24 << 20
os.makedirs(dst + '/d', exist_ok=True); garde = set()
def bloc(b):
    c = gzip.compress(b, 7, mtime=0); n = 'd/%s.bin' % hashlib.sha1(c).hexdigest()[:12]; garde.add(n[2:])
    if not os.path.exists(f'{dst}/{n}'): open(f'{dst}/{n}', 'wb').write(c)
    return [n, len(c), len(b)]
def liste(f, src=src):
    b = open(f'{src}/{f}', 'rb').read()
    with ThreadPoolExecutor(4) as x: return list(x.map(bloc, [b[i:i + N] for i in range(0, len(b), N)]))
M = {'wasm': liste('index.wasm'), 'pck': liste('index.pck')}
if pc: M['pc'] = liste('index.pck', pc)
h = open(f'{src}/index.html', encoding='utf8').read(); assert '/*M*/null/*M*/' in h; h = h.replace('/*M*/null/*M*/', json.dumps(M, separators=(',', ':')))
open(f'{dst}/index.html', 'w', encoding='utf8', newline='\n').write(h)
for f in ('index.audio.worklet.js', 'index.audio.position.worklet.js'): shutil.copy(f'{src}/{f}', f'{dst}/{f}')
open(f'{dst}/index.js', 'w', encoding='utf8', newline='\n').write(corrige(open(f'{src}/index.js', encoding='utf8').read())) # sans cette correction, Safari finit par recharger la page
I = Image.open('game/assets/icons/app.png').convert('RGB')
for t in (180, 192, 512): I.resize((t, t), Image.LANCZOS).save(f'{dst}/icone{t}.png', optimize=True)
json.dump({'name': 'Vaste', 'short_name': 'Vaste', 'start_url': 'index.html', 'display': 'fullscreen', 'orientation': 'landscape', 'background_color': '#05070c', 'theme_color': '#05070c', 'icons': [{'src': f'icone{t}.png', 'sizes': f'{t}x{t}', 'type': 'image/png'} for t in (192, 512)]}, open(dst + '/manifest.json', 'w'), indent=1)
vieux = [f for f in os.listdir(dst + '/d') if f not in garde]
for nom, k in (('téléphone', 'pck'), ('ordinateur', 'pc')):
    if k in M: L = M['wasm'] + M[k]; print(f"  {nom} : {len(L)} morceaux, {sum(m[1] for m in L) / 1e6:.0f} Mo à télécharger (réels : {sum(m[2] for m in L) / 1e6:.0f} Mo)")
if vieux: print(f"  {len(vieux)} morceaux d'une ancienne version restent dans {dst}/d")
