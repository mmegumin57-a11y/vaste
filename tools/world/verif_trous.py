# Trous dans la chaussée (ni route ni terre sous la roue) : PYTHONIOENCODING=utf8 python tools/world/verif_trous.py
import sys; sys.path.insert(0,'tools/world')
import numpy as np
from verif_surface import Couches
from verif_pose import charger,STY,NOMS
from verif_carte import R,trace,sol
P,I,M,Q=charger(); hs=np.isin(M[I[:,0]],[STY.index('PAINT'),STY.index('YELLOW')]); C=Couches(P,I[~hs]); T=I[~hs]; tot=0
for r in R:
    if r['t']=='dirt': continue
    S,c,D,k=trace(r); hw=r['w']/2-.15; U=np.linspace(-hw,hw,25); X=np.stack([c[:,:1]-D[:,1:]*U,np.repeat(c[:,1:2],25,1),c[:,2:]+D[:,:1]*U],-1).reshape(-1,3); i,t,y=C.toutes(X,.9,.9); ok=np.zeros(len(X),bool); ok[i]=True; g=sol(X[:,0],X[:,2])-X[:,1]; ok|=g>-.12; ok|=np.repeat(k=='tunnel',25); F=~ok.reshape(-1,25); q=np.nonzero(F.any(1))[0]
    if not len(q): continue
    for s in np.split(q,np.nonzero(np.diff(q)>3)[0]+1): m=F[s]; tot+=m.sum(); b=s[m.sum(1).argmax()]; u=U[F[b]]; print('%-12s s%d-%d  %d points  de %.1f à %.1f m de l axe  sol %.2f plus bas'%(r['id'],S[s[0]],S[s[-1]],m.sum(),u.min(),u.max(),-g.reshape(-1,25)[b][F[b]].min()),(X.reshape(-1,25,3)[b][F[b]].mean(0)).round(1).tolist())
print('points sans surface',tot)
