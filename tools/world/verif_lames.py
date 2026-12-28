# Lames de terrain oubliées au bord des routes (relief très haut et très mince, restes d'une tranchée) : PYTHONIOENCODING=utf8 python tools/world/verif_lames.py
import json
import numpy as np
from PIL import Image, ImageFilter
M=4096; H=np.fromfile('game/assets/world/height_hi.bin',np.uint16).reshape(M,M).astype(np.float32)/65535*1600-310
def ouvre(A,n): # ouverture : enlève tout ce qui est plus étroit que 2n+1 points
    def f(B,op):
        for ax in (0,1):
            C=B.copy()
            for k in range(1,n+1): C=op(C,op(np.roll(B,k,ax),np.roll(B,-k,ax)))
            B=C
        return B
    return f(f(A,np.minimum),np.maximum)
D=H-ouvre(H,3); bas=np.full((M,M),1e9,np.float32) # chaussée la plus basse à moins de 16 m
for r in json.load(open('game/assets/world/roads.json',encoding='utf8')):
    P=np.array([p[:3] for p in r['p']]); L=np.linalg.norm(np.diff(P[:,[0,2]],axis=0),axis=1); s=np.r_[0,np.cumsum(L)]; t=np.arange(0,s[-1],4); X,Y,Z=(np.interp(t,s,P[:,k]) for k in range(3))
    for x,y,z in zip(X,Y,Z): i,j=int((x+4096)/2),int((z+4096)/2); q=bas[max(0,j-8):j+9,max(0,i-8):i+9]; np.minimum(q,y,out=q)
G=(D>6)&(H>bas+7); j,i=np.nonzero(G); o=np.argsort(-D[j,i]); pris=[]
if __name__=='__main__':
    for k in o:
        x,z=int(i[k]*2-4096),int(j[k]*2-4096)
        if any(abs(x-a)+abs(z-b)<50 for a,b in pris): continue
        pris.append((x,z)); print('%6.1f m de haut  [%d, %d, %d]  %d points'%(D[j[k],i[k]],x,H[j[k],i[k]],z,((np.abs(i-i[k])<13)&(np.abs(j-j[k])<13)).sum()))
    print('lames au bord des routes',len(pris))
