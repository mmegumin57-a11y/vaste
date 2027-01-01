# Immeubles de la mini-carte en relief : lit la carte livrée (sans la changer) et écrit game/assets/world/plan.json, une ligne [base, haut, x, z, x, z…] par volume.
# PYTHONUTF8=1 python tools/world/plan_ville.py (1 min), à relancer après chaque nouvelle carte.
import sys, struct, json, os, numpy as np
from collections import defaultdict
from multiprocessing import Pool
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from verif_pose import STY
W='game/assets/world/'
NOMS=['ville','monuments','decors','v3','v3n','vie','vie2','vie3','vie4','val','cendre','sel','celadon','delta','landes','cite','stade','haltes','neige']
HD=np.fromfile(W+'height_hi.bin','<u2').reshape(6144,6144)
def sol(x,z): i=np.clip(((x+6144)/2).astype(int),0,6143); j=np.clip(((z+6144)/2).astype(int),0,6143); return HD[j,i]*(1600/65535)-310.
OK={STY.index(k) for k in 'ROOF CONCRETE METAL STONE FACADE GLASS SANDSTONE BASALT WOOD PAINTED TILES BRICK MARBLE GOLD LIMESTONE PANEL GOTHIC THATCH'.split() if k in STY}
def un(f):
    b=open(W+f+'.vpak','rb').read(); n=struct.unpack_from('<I',b,4)[0]; R=[]
    for k in range(n):
        id_,cx,cz,nv,ni,o,y0,y1,sz=struct.unpack_from('<IiiIIIffI',b,8+k*36)
        if id_ not in (0,1,2) or not ni: continue
        P=np.frombuffer(b,'<f4',nv*3,o).reshape(-1,3); st=np.frombuffer(b,'u1',nv*4,o+nv*36).reshape(-1,4)[:,0]; I=np.frombuffer(b,'<u4',ni,o+nv*40).reshape(-1,3)
        I=I[np.isin(st[I[:,0]],list(OK))]
        if not len(I): continue
        T=P[I]; N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); a=np.linalg.norm(N,axis=1); m=(np.abs(N[:,1])>.45*a)&(a>.6); T=T[m]; a=a[m]/2
        if not len(T): continue
        c=T.mean(1); h=c[:,1]-sol(c[:,0],c[:,2]); m=(h>2.6)&(h<420); T=T[m]; a=a[m]; h=h[m]
        for t,s,hh in zip(T,a,h):
            q=max(3,min(4000,int(s*3))); r=np.random.default_rng(1).random((q,2)); s1=np.sqrt(r[:,:1]); p=t[0]*(1-s1)+t[1]*s1*(1-r[:,1:])+t[2]*s1*r[:,1:]; R.append(np.c_[p[:,0],p[:,2],np.full(q,hh)].astype('f4'))
    return np.concatenate(R) if R else np.zeros((0,3),'f4')
def dil(a,n=1):
    for _ in range(n): b=a.copy(); b[1:]|=a[:-1]; b[:-1]|=a[1:]; b[:,1:]|=a[:,:-1]; b[:,:-1]|=a[:,1:]; a=b
    return a
def ero(a,n=1): return ~dil(~a,n)
def dp(P,e):
    if len(P)<3: return P
    a,b=P[0],P[-1]; d=b-a; L=np.hypot(*d); q=P-a; D=np.abs(q[:,0]*d[1]-q[:,1]*d[0])/L if L>1e-6 else np.hypot(q[:,0],q[:,1]); i=int(D.argmax())
    return np.vstack([dp(P[:i+1],e)[:-1],dp(P[i:],e)]) if D[i]>e else np.array([a,b])
if __name__=='__main__':
    with Pool(5) as P: L=P.map(un,NOMS,1)
    A=np.concatenate(L); g=np.zeros((12288,12288),'f4'); np.maximum.at(g,(np.clip((A[:,1]+6144).astype(int),0,12287),np.clip((A[:,0]+6144).astype(int),0,12287)),A[:,2]); print('points',len(A),'surface m2',(g>0).sum())
    m=g>0
    B=[]
    g0=g.copy()
    for _ in range(2): # hauteur bouchée sur les petits trous
        t=g0.copy()
        for ax,d in ((0,1),(0,-1),(1,1),(1,-1)): t=np.maximum(t,np.roll(g0,d,ax))
        g0=np.where(g0>0,g0,t)
    NIV=[2.6,8,14,21,30,42,60,85,120,170]
    def contours(m,lo,hi,bas):
        m=dil(ero(m,2),2); m=ero(dil(m,2),2)
        Z,X=np.nonzero(m); S=defaultdict(list)
        def add(ok,x0,z0,x1,z1):
            for a,b,c,d in zip((X+x0)[ok],(Z+z0)[ok],(X+x1)[ok],(Z+z1)[ok]): S[(int(a),int(b))].append((int(c),int(d)))
        pad=np.pad(m,1); 
        add(~pad[Z,X+1],0,0,1,0); add(~pad[Z+1,X+2],1,0,1,1); add(~pad[Z+2,X+1],1,1,0,1); add(~pad[Z+1,X],0,1,0,0)
        while S:
            s=next(iter(S)); L=[s]; c=s
            while True:
                o=S.get(c)
                if not o: break
                n=o.pop(); 
                if not o: del S[c]
                L.append(n); c=n
                if c==s: break
            P=np.array(L,float); a=.5*np.sum(P[:-1,0]*P[1:,1]-P[1:,0]*P[:-1,1])
            if a<(30 if bas==0 else 60): continue
            k=int(np.hypot(*(P-P[0]).T).argmax()); Q=np.vstack([dp(P[:k+1],2.1)[:-1],dp(P[k:],2.1)])[:-1]
            if len(Q)<3: continue
            x0,z0=P.min(0).astype(int); x1,z1=P.max(0).astype(int); w=g0[z0:z1+1,x0:x1+1]; w=w[(w>=lo)&(w<hi)]; B.append([int(round(bas)),int(round(float(np.percentile(w,60)))) if len(w) else int(lo+4),*[int(v) for v in (Q-6144).ravel()]])
    for n,lo in enumerate(NIV):
        contours(g0>=lo,lo,NIV[n+1] if n+1<len(NIV) else 1e9,0 if n==0 else lo)
    def dans(P,x,y):
        X,Y=P[:,0],P[:,1]; U,V=np.roll(X,1),np.roll(Y,1); m=(Y>y)!=(V>y); return bool((m&(x<(U-X)*(y-Y)/np.where(V==Y,1,V-Y)+X)).sum()&1)
    # étages presque identiques réunis en une seule tour
    O=[dict(b=q[0],h=q[1],P=np.array(q[2:],float).reshape(-1,2),x=False) for q in B]
    for o in O: P=o['P']; o['c']=P.mean(0); o['lo']=P.min(0); o['hi']=P.max(0); o['S']=abs(.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]))
    def pere(o):
        m=None
        for r in O:
            if not r['x'] and r['b']<o['b'] and (o['c']>=r['lo']).all() and (o['c']<=r['hi']).all() and (m is None or r['b']>m['b']) and dans(r['P'],*o['c']): m=r
        return m
    for o in sorted(O,key=lambda o:-o['b']):
        if o['b']==0: continue
        m=pere(o)
        if m is None or o['S']>.55*m['S'] or o['S']<90:
            if m is not None and o['S']>.55*m['S']: m['h']=max(m['h'],o['h'])
            o['x']=True
    O=[o for o in O if not o['x']]
    for o in O:
        if o['b']: m=pere(o); o['b']=min(m['h'],o['b']) if m else 0
    json.dump([[int(o['b']),int(o['h']),*[int(v) for v in o['P'].ravel()]] for o in O],open('game/assets/world/plan.json','w'),separators=(',',':')); print('volumes',len(O),'points',sum(len(o['P']) for o in O))
