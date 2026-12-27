# from godot import GODOT : chemin de Godot 4.8, mêmes règles que tools/godot.sh.
import os, glob, re
def _cherche():
    if os.environ.get('GODOT'): g = os.environ['GODOT']; return re.sub(r'^/([a-z])/', lambda m: m[1].upper() + ':/', g)
    r = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); l = os.path.join(r, 'tools', 'local.sh')
    if os.path.exists(l):
        m = re.search(r'GODOT="?([^"\n]+)', open(l, encoding='utf8').read())
        if m: return re.sub(r'^/([a-z])/', lambda x: x[1].upper() + ':/', m[1])
    h = os.path.expanduser('~'); n = 'Godot_v4.8*console.exe'
    for d in [r + '/outils/', r + '/outils/*/', h + '/Downloads/', h + '/Downloads/*/', h + '/Downloads/*/*/', h + '/Desktop/', h + '/Desktop/*/', 'C:/Godot*/', 'C:/Program Files/Godot*/']:
        for g in glob.glob(d + n):
            if os.path.isfile(g): return g
    raise SystemExit('Godot 4.8 introuvable : écris son chemin dans tools/local.sh (GODOT="/c/.../Godot_v4.8-stable_win64_console.exe")')
GODOT = _cherche()
