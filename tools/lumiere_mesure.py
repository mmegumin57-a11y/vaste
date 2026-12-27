# Lit les captures de tools/jeux/amb.json (cartes grises sans soleil) et donne l'éclairement ambiant : python tools/lumiere_mesure.py
from PIL import Image
import numpy as np, glob, re
def inv(s): # couleur affichée → lumière de la scène (AgX contraste 1,2 puis sRGB)
    s=np.asarray(s)/255.; y=np.where(s<=.04045,s/12.92,((s+.055)/1.055)**2.4); y=np.minimum(y,.95)
    return np.where(y<.1842,(0.5816*y/(1-y))**(1/1.2),.1842+(y-.1842)/(.979-1.2*(y-.1842)))
if __name__=='__main__':
    L=[l for l in open('build/jeu/amb.log',encoding='utf8',errors='replace') if 'LUM' in l and '= [' in l]
    for f,l in zip(sorted(glob.glob('build/jeu/amb/[0-9]*.png')),L):
        n=[float(x) for x in re.findall(r'-?\d+(?:\.\d+)?(?:e-?\d+)?',l.split('= [')[-1])]; ex=n[0]; am=np.array(n[1:4]); sk=np.array(n[5:8]); a=np.asarray(Image.open(f).convert('RGB')).astype(float); face=np.median(a[330:380,415:470].reshape(-1,3),0); haut=np.median(a[283:289,400:500].reshape(-1,3),0)
        print(f[-9:-4],'expo %.2f'%ex,'couleur ambiante x1 %s'%np.round(am,3),'sky_amb %s'%np.round(sk,3),' face %s -> %s   dessus -> %s'%(face.astype(int),np.round(inv(face)/ex/.5,3),np.round(inv(haut)/ex/.5,3)))
