# Visite de contrôle : toujours les mêmes endroits, pour comparer avant et après.
# python tools/visite.py           -> écrit tools/jeux/visite_{jour,nuit,pluie}.json (captures) et visite_perf.json (images par seconde)
# Les 18 points (2 par région, sur une route) sont rangés dans tools/jeux/visite_points.json et ne changent plus une fois choisis.
import json, os, math, struct
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); J = os.path.join(R, 'tools', 'jeux'); PTS = os.path.join(J, 'visite_points.json')
NOMS = ['plaines', 'ville', 'desert', 'neige', 'lac', 'plateau', 'plage', 'jungle', 'volcan']
def choisir():
    surf = open(os.path.join(R, 'game/assets/world/surf.bin'), 'rb').read(589824); L = [[] for _ in NOMS]
    bio = lambda x, z: surf[min(max(int((z + 6144) / 16), 0), 767) * 768 + min(max(int((x + 6144) / 16), 0), 767)]
    for r in json.load(open(os.path.join(R, 'game/assets/world/roads.json'), encoding='utf8')):
        if r['t'] not in ('hwy', 'road', 'pave', 'dirt', 'track'): continue
        p = r['p']
        for i in range(12, len(p) - 12, 4):
            if any(len(q) > 3 and q[3] for q in p[i - 6:i + 7]): continue # ni pont ni tunnel
            b = bio(p[i][0], p[i][2])
            if b < 9 and all(bio(p[i][0] + dx, p[i][2] + dz) == b for dx, dz in ((90, 0), (-90, 0), (0, 90), (0, -90))): L[b].append((p[i], p[i + 2], r['id']))
    out = []
    for b, C in enumerate(L):
        if not C: print('aucune route :', NOMS[b]); continue
        mx = sum(c[0][0] for c in C) / len(C); mz = sum(c[0][2] for c in C) / len(C); d = lambda u, v: math.hypot(u[0][0] - v[0][0], u[0][2] - v[0][2])
        a = min(C, key=lambda c: math.hypot(c[0][0] - mx, c[0][2] - mz)); z = max(C, key=lambda c: d(c, a))
        for k, c in enumerate((a, z)):
            yaw = math.atan2(-(c[1][0] - c[0][0]), -(c[1][2] - c[0][2])); out.append({'n': '%s%d' % (NOMS[b], k + 1), 'p': [round(v, 1) for v in c[0][:3]], 'yaw': round(yaw, 3), 'route': c[2]})
    return out
if not os.path.exists(PTS): json.dump(choisir(), open(PTS, 'w', encoding='utf8'), indent=1)
P = json.load(open(PTS, encoding='utf8'))
def aller(p): # pose le véhicule à la hauteur exacte de la route
    x, y, z = p['p']; return {'code': 'var p := Vector3(%f, %f, %f)\njeu.main.sol.force(p)\njeu.veh.poser(p, %f)\njeu.cam.coupe = true\njeu.main.bati.update(p, true)\njeu.main.veg.update(p, true)' % (x, y + 0.6, z, p['yaw'])}
DEB = [{'w': 1.0}, {'code': 'jeu.main.qualite.appliquer(1)\njeu.main.qualite.auto = false\njeu.monter(jeu.mien)'}]
def ecrire(n, S): json.dump(S, open(os.path.join(J, n + '.json'), 'w', encoding='utf8'), ensure_ascii=False)
for n, tod, met in (('jour', 15.0, 'clair'), ('nuit', 23.0, 'clair'), ('pluie', 13.0, 'pluie')):
    S = DEB + [{'meteo': met}, {'tod': tod}]
    for p in P: S += [aller(p), {'w': 2.0}, {'shot': p['n']}]
    ecrire('visite_' + n, S)
S = DEB + [{'meteo': 'clair'}, {'tod': 15.0}]
for p in P: S += [aller(p), {'w': 1.5}, {'perf': 1.5, 'n': p['n']}]
for n, tod, met in (('nuit', 23.0, 'clair'), ('pluie', 13.0, 'pluie')):
    S += [{'meteo': met}, {'tod': tod}]
    for p in P:
        if p['n'] in ('ville1', 'jungle1', 'plateau1'): S += [aller(p), {'w': 1.5}, {'perf': 1.5, 'n': p['n'] + '_' + n}]
S += [{'meteo': 'clair'}, {'tod': 15.0}, {'code': "jeu.courses.set('auto',true)\njeu.courses.lancer('cala',1,'',false)"}, {'w': 9}, {'perf': 5, 'n': 'course'}, {'p': "get_tree().paused"}, {'shot': 'fin'}]
ecrire('visite_perf', S)
