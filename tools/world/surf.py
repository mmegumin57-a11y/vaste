# surf.bin : carte 1024² (8 m) des biomes (u8) + distance au bord de route 2048² (u8, 0..255 = -8..24 m)
import numpy as np, os
B='build/v4/monde/'; O='game/assets/world/'; n=3072
bw=np.fromfile(B+'bw2048.u8',np.uint8).reshape(n,n,9); bio=bw[::4,::4].argmax(-1).astype(np.uint8); mx=bw[::4,::4].max(-1)
r=np.fromfile(B+'rdistf.f32',np.float32).reshape(n,n); c=np.fromfile(B+'citymask2048.u8',np.uint8).reshape(n,n); r=np.where(c>0,-8,r); import json; J=json.load(open(O+'monuments.json')); g=(np.arange(n)+.5)*4-6144; X,Z=np.meshgrid(g,g)
def seg(a,b,w): d=np.array([b[0]-a[0],b[2]-a[2]]); t=np.clip(((X-a[0])*d[0]+(Z-a[2])*d[1])/(d@d),0,1); return np.hypot(X-a[0]-t*d[0],Z-a[2]-t*d[1])-w
r=np.minimum(r,np.minimum(seg(J['piste']['a'],J['piste']['b'],26),np.hypot(X-100,Z-392)-34)); q=np.clip((r+8)*8,0,255).astype(np.uint8)
open(O+'surf.bin','wb').write(bio.tobytes()+q.tobytes()); print('surf.bin',bio.shape,np.bincount(bio.ravel()).tolist())
