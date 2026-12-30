# Dents de scie du terrain au bord des routes (falaise découpée au pas de la grille) : python tools/world/verif_dents.py
import json,subprocess
import numpy as np
M=6144; lire=lambda b,a=1600,m=310: np.frombuffer(b,np.uint16).reshape(M,M).astype(np.float32)/65535*a-m
H=lire(open('game/assets/world/height_hi.bin','rb').read()); PR=np.zeros((M,M),bool)
for r in json.load(open('game/assets/world/roads.json',encoding='utf8')):
    P=np.array([p[:3] for p in r['p']]); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[:,[0,2]],axis=0),axis=1))]; t=np.arange(0,s[-1],5)
    for x,z in zip(np.interp(t,s,P[:,0]),np.interp(t,s,P[:,2])): i,j=int((x+6144)/2),int((z+6144)/2); PR[max(0,j-7):j+8,max(0,i-7):i+8]=True
def dents(A): # écart d'un point à ses voisins, le long de la falaise (la plus petite des quatre directions)
    L=[np.abs(A-(np.roll(np.roll(A,a,0),b,1)+np.roll(np.roll(A,-a,0),-b,1))/2) for a,b in ((1,0),(0,1),(1,1),(1,-1))]; return np.where(PR,np.minimum.reduce(L),0)
if __name__=='__main__':
    B=lire(subprocess.check_output(['git','show','v2:game/assets/world/height_hi.bin']),1400,110); D,E=dents(H),dents(B)
    for s in (1,1.5,2,3,4): print('dents de plus de %.1f m : v2 %d, maintenant %d'%(s,(E>s).sum(),(D>s).sum()))
    j,i=np.nonzero(D>1.5); C={}
    for a,b in zip(i,j): C.setdefault((a//40,b//40),[]).append(D[b,a])
    for (a,b),L in sorted(C.items(),key=lambda q:-len(q[1]))[:16]: print('  [%d, %d] %d dents, %.1f m'%(a*80+40-6144,b*80+40-6144,len(L),max(L)))
