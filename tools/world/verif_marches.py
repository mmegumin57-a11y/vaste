# Marches qu'une roue rencontre sur une route ou une piste : PYTHONIOENCODING=utf8 python tools/world/verif_marches.py [0.1]
import sys; sys.path.insert(0,'tools/world')
import numpy as np
from verif_surface import Couches
from verif_pose import charger,STY,NOMS
from verif_carte import R,trace,sol
P,I,M,Q=charger(); hs=np.isin(M[I[:,0]],[STY.index(k) for k in ('PAINT','YELLOW','PAINTED','METAL','LAMP','PANEL','GLASS','NEON','LAVA')]); T=I[~hs]; C=Couches(P,T); LIM=float(sys.argv[1]) if len(sys.argv)>1 else .1; tot=0 # hs : objets posés sur la chaussée, vus par verif_gabarit.py
for r in R:
    S,c,D,k=trace(r); hw=r['w']/2-.5; U=np.linspace(-hw,hw,13); N=len(c); X=np.stack([c[:,:1]-D[:,1:]*U,np.repeat(c[:,1:2],13,1),c[:,2:]+D[:,:1]*U],-1).reshape(-1,3); i,t,y=C.toutes(X,1.2,1.9); h=np.full(len(X),-9.); np.maximum.at(h,i,y); who=np.full(len(X),-1); m=y>=h[i]-1e-6; who[i[m]]=t[m]; g=sol(X[:,0],X[:,2])-X[:,1]; g=np.where(np.repeat(k=='tunnel',13),-9,g); who=np.where(g>h,-1,who); h=np.maximum(h,g); H=(h+X[:,1]).reshape(N,13); W=who.reshape(N,13); d=np.abs(np.diff(H,axis=0)); pente=np.abs(np.diff(c[:,1])); d=np.maximum(0,d-pente[:,None]-.02); l=np.abs(np.diff(H,axis=1))
    if r.get('dc') or r['t']=='track': d=np.where((np.abs(U)<1.2)|(np.abs(U)>hw-.6),0,d) # séparateur central, muret au bord
    if r['t']=='dirt': d[(k=='bridge')[1:],0]=d[(k=='bridge')[1:],-1]=d[(k=='bridge')[:-1],0]=d[(k=='bridge')[:-1],-1]=0 # pont de bois plus étroit que la piste
    if r['id'] in ('pont','nord'): d[S[1:]<5,:2]=d[S[1:]<5,-2:]=0 # murette de la place du garage, voulue
    q=np.nonzero((d>LIM).any(1))[0]; nom=lambda w: 'sol' if w<0 else NOMS[Q[T[w,0]]][:4]+' '+STY[M[T[w,0]]]
    for s in (np.split(q,np.nonzero(np.diff(q)>4)[0]+1) if len(q) else []): b=s[d[s].max(1).argmax()]; u=d[b].argmax(); tot+=1; print('%-13s s%-5d-%-5d %.2f m à %+.1f de l axe : %s -> %s'%(r['id'],S[s[0]],S[s[-1]],d[b,u],U[u],nom(W[b,u]),nom(W[b+1,u])),X.reshape(N,13,3)[b,u].round(1).tolist())
print('marches',tot)
