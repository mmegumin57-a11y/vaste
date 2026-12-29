# Écrit les parties d'essai de l'exploration (explo1 à explo4, visites explo_*) d'après build/v4. PYTHONUTF8=1 python tools/jeux/explo_ecrire.py
import json
def pose(p): return {"code":f"var p := Vector3({p[0]}, {p[1]}, {p[2]}); jeu.main.sol.force(p); jeu.joueur.placer(p + Vector3(0, 0.6, 0), 0.0); jeu.cam.coupe = true"}
J=[json.load(open(f'build/v4/t_{n}.json',encoding='utf8'))['J'] for n in('cimes','hanami','attraits','secrets')]
E=lambda s:{"p":s}
PIED=[{"w":1},{"code":"if jeu.veh: jeu.descendre()"},{"w":3}]
def ecrire(n,S): json.dump({"s":S},open(f'tools/jeux/{n}.json','w',encoding='utf8'),ensure_ascii=False)
c=J[1]['coffres'][0];v=J[0]['vues'][0];s=J[3]['explo'][3]
ecrire('explo1',[{"tod":15},*PIED,E("jeu.explo.resume()"),pose([c[0]+1.4,c[1],c[2]+.6]),{"w":3},{"shot":"coffre_avant"},E("jeu.explo.chercher(jeu.pos())"),{"tap":"action"},{"w":1.2},{"shot":"coffre_ouvert"},E("sauve.credits"),E("jeu.explo.d.c.size()"),
 pose([v[0]+1.2,v[1],v[2]+.5]),{"w":2},E("jeu.explo.chercher(jeu.pos())"),{"tap":"action"},{"w":2.5},{"shot":"longue_vue"},{"tap":"action"},{"w":1.5},{"shot":"retour_pied"},E("jeu.libre"),E("jeu.explo.d.v.size()"),
 pose(s['p']),{"w":2.5},{"shot":"decouverte"},{"tap":"carte"},{"w":1.5},{"shot":"carte"},{"tap":"carte"},{"w":1},E("jeu.explo.resume()")])
for a,b,nom in((0,3,'explo2'),(3,6,'explo3')):
    S=[{"tod":17},*PIED]
    for k in range(a,b):
        S+=[E(f"[jeu.explo.balades[{k}].n, jeu.explo.balades.size()]"),{"code":f"var p: Vector3 = jeu.explo.balades[{k}].d; jeu.main.sol.force(p); jeu.joueur.placer(p + Vector3(0, 0.6, 0), 0.0); jeu.cam.coupe = true"},{"w":2.5},{"shot":f"b{k}_depart"},E("[jeu.explo.chercher(jeu.pos()), jeu.pos()]"),{"tap":"action"},{"w":5},{"shot":f"b{k}_route"},{"w":7},{"shot":f"b{k}_plus_loin"},{"tap":"action"},{"w":1.5},{"shot":f"b{k}_descendu"},E("[jeu.libre, jeu.pos()]")]
    ecrire(nom,S)
S=[{"tod":11},*PIED]
for k in (0,2): S+=[{"code":f"var p: Vector3 = jeu.explo.balades[{k}].d; jeu.main.sol.force(p); jeu.joueur.placer(p + Vector3(0, 0.6, 0), 0.0); jeu.explo._partir(jeu.explo.balades[{k}])"},{"w":2},{"code":"jeu.explo.tour.s = jeu.explo.tour.b.L[1][-1] - 25.0"},{"w":6},{"shot":f"arrivee{k}"},E("[jeu.libre, jeu.pos(), jeu.joueur.is_on_floor()]")]
ecrire('explo4',S)
def visite(nom,L,tod):
    S=[{"tod":tod},*PIED]
    for n,x,y,z,a in L:
        S+=[pose([x,y,z]),{"w":2.2},{"code":f"jeu.cam.set_process(false); jeu.cam.fov = 68; jeu.joueur.visible = false; var p: Vector3 = jeu.joueur.global_position; jeu.cam.global_position = p + Vector3(0, 1.75, 0); jeu.cam.rotation = Vector3(0.04, {a}, 0)"},{"w":.8},{"shot":n},{"code":f"jeu.cam.rotation.y = {a} + PI"},{"w":.5},{"shot":n+"_dos"},{"code":"jeu.cam.set_process(true); jeu.joueur.visible = true"}]
    ecrire(nom,S)
nom=lambda s:s.encode('ascii','ignore').decode().replace(' ','_')[:22]
V=[("place",10,409,-2394,.4),("guides",-38,409,-2438,.2),("guides2",-14,409,-2374,1.2),("hauts",-106,424,-2350,.3)]
for l in J[0]['explo']:
    if 'glace' in l['n'].lower(): V.append(("anneau",*l['p'],.5))
H=[("quai1",-600,37,-4299,1.4),("quai2",-690,32,-4329,1.4),("quai3",-740,31,-4339,-1.6)]
for l in J[1]['explo'][1:]: H.append((nom(l['n']),l['p'][0],l['p'][1]+.5,l['p'][2],1.5))
A=[(nom(l['n']),l['p'][0],l['p'][1]+1,l['p'][2]+(l['r']-10)*.95,0.0) for l in J[2]['explo']]
visite('explo_ski',V,14);visite('explo_ski_nuit',V[:4],21.5);visite('explo_val',H,17);visite('explo_val_nuit',H[:4],22);visite('explo_attraits1',A[:7],15);visite('explo_attraits2',A[7:],15);print('coffres',sum(len(j.get('coffres',[])) for j in J),'attraits',len(A),len(H))
# visites des grands monuments, à hauteur de joueur : l'arrivée par l'allée, l'entrée, puis les coffres
import math; GR=json.load(open('build/v4/t_grands.json',encoding='utf8'))['J']; SI=json.load(open('tools/world/v3/grands.json',encoding='utf8'))
def regard(a,h=.1): return {"code":f"jeu.cam.set_process(false); jeu.cam.fov = 72; jeu.joueur.visible = false; jeu.cam.global_position = jeu.joueur.global_position + Vector3(0, 1.75, 0); jeu.cam.rotation = Vector3({h}, {a}, 0)"}
LIBRE={"code":"jeu.cam.set_process(true); jeu.joueur.visible = true"}
SOL_=lambda x,z:{"code":f"var y := World.height({x}, {z}) + 2.0; var p := Vector3({x}, y, {z}); jeu.main.sol.force(p); jeu.joueur.placer(p, 0.0); jeu.cam.coupe = true"}
def monument(nm,L,tod=15.5):
    S=[{"tod":tod},*PIED]
    for k,l in L:
        p=l['p'];q=SI[k];al=q['allee'];ax=q['axe'];cs=[c for c in GR['coffres'] if math.hypot(c[0]-p[0],c[2]-p[2])<l['r']+20]
        for i,(x,z) in enumerate((al[-2] if len(al)>2 else al[-1],[p[0]+ax[0]*(q['r']+4),p[2]+ax[1]*(q['r']+4)])):
            a=math.atan2(-(p[0]-x),-(p[2]-z)); S+=[SOL_(x,z),{"w":2.4},regard(a,.16),{"w":.8},{"shot":f"{k}_{'arrivee' if i==0 else 'entree'}"},LIBRE]
        for i,c in enumerate(cs[:2]):
            a=math.atan2(-(p[0]-c[0]),-(p[2]-c[2])); S+=[pose([c[0]+.9,c[1]+.3,c[2]+.9]),{"w":2.2},E("[jeu.pos(), jeu.joueur.is_on_floor(), %s]"%json.dumps(c[:3])),regard(a+(math.pi if i==0 else 0),.02),{"w":.8},{"shot":f"{k}_coffre{i}"},LIBRE]
    ecrire(nm,S)
KG=list(zip(SI,GR['explo']))
for k in range(4): monument(f'explo_grands{k}',KG[k*3:k*3+3])
monument('explo_grands_nuit',[KG[i] for i in (0,3,7,11)],22)
bg=GR['balades'];S=[{"tod":17},*PIED]
for i,b in enumerate(bg): S+=[pose(b['d']),{"w":2.5},E("[jeu.pos(), jeu.explo.chercher(jeu.pos())]"),{"shot":f"balade{i}_depart"},{"tap":"action"},{"w":7},{"shot":f"balade{i}_7s"},{"w":14},{"shot":f"balade{i}_21s"},{"w":24},{"shot":f"balade{i}_45s"},E("jeu.libre"),{"tap":"action"},{"w":3},E("[jeu.pos(), jeu.libre]")]
ecrire('explo_balades2',S)
