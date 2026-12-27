# Tableau du coût graphique par passe et par élément retiré. python tools/gpu.py sortie.txt  (sortie de : MOTEUR="--gpu-profile" jeu.sh)
import re,sys
sec={};cur=None;blk=None
for l in open(sys.argv[1],encoding='utf8',errors='replace'):
    m=re.match(r'## (.+)',l)
    if m: cur=m[1].strip(); sec[cur]=[]; blk=None; continue
    m=re.match(r'GPU PROFILE \(total ([\d.]+)ms\)',l)
    if m: blk={'total':float(m[1])}; 
    if m and cur: sec[cur].append(blk); continue
    m=re.match(r'\s*-(.+?): ([\d.]+)ms',l)
    if m and blk is not None: blk[m[1]]=blk.get(m[1],0)+float(m[2])
C=['total','Setup Sky','Setup Sky Resolution Buffers','Render Depth Pre-Pass','Render Opaque Pass','Render Directional/SpotLight Shadows','Render Motion Pass','Render 3D Transparent Pass','FSR2','Render CanvasItems']
print('%-22s'%''+' '.join('%8s'%c.replace('Render ','').replace('Setup ','')[:8] for c in C))
for k,L in sec.items():
    L=L[1:] or L
    if L: print('%-22s'%k+' '.join('%8.2f'%(sum(b.get(c,0) for b in L)/len(L)) for c in C)+'  (%d)'%len(L))
