# Assemble les cuissons (tools/jeux/gens.json) en deux textures : gens_p.png (peau, cheveux, haut, pantalon), gens_n.png (normale xy, occlusion, couverture)
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
P=[];N=[]
for h in (0,1):
    a,b,c=[np.asarray(Image.open('build/gens_%d_%d.png'%(h,p)),np.float32)/255 for p in (0,1,2)]
    k=a[...,3:4]; w=np.concatenate([a[...,:3],b[...,:1]],-1)*k; n=np.concatenate([c[...,:2]*k,b[...,1:2]*k,k],-1)
    f=lambda x:x.reshape(1280,2,2048,2,4).mean((1,3)); P.append(f(w)); N.append(f(n))
P=np.concatenate(P,0); N=np.concatenate(N,0); print(P.shape)
Image.fromarray((np.clip(P,0,1)*255+.5).astype(np.uint8),'RGBA').save('game/assets/models/gens_p.png',optimize=True); Image.fromarray((np.clip(N,0,1)*255+.5).astype(np.uint8),'RGBA').save('game/assets/models/gens_n.png',optimize=True)
