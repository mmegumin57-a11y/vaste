#!/bin/bash
# bash tools/ui/vignettes.sh [aurion ...] (avec des noms : seules ces cases changent) : photographie les véhicules et compose game/assets/ui/vignettes.png + .json
cd "$(dirname "$0")/../.."; bash tools/verif.sh || exit 1; mkdir -p build/vig; . tools/godot.sh
timeout 90 "$G" --path "$(cygpath -w "$PWD/game")" --audio-driver Dummy --position -4000,100 --resolution 320x180 --disable-vsync -- --vignettes="$(cygpath -m "$PWD")/build/vig" 2>&1 | grep -i "error" | grep -v "BUG: Unref" | head -5
if [ $# -gt 0 ]; then python - "$@" <<'P'
import sys,json
from PIL import Image
D='game/assets/ui/vignettes'; j=json.load(open(D+'.json')); W,H=j['w'],j['h']; im=Image.open(D+'.png').convert('RGBA')
for n in sys.argv[1:]:
    if n not in j['i']: # véhicule nouveau : une case de plus, à la suite
        C=im.width//W; k=len(j['i']); j['i'][n]=[k%C*W,k//C*H]; b=Image.new('RGBA',(im.width,max(im.height,(k//C+1)*H))); b.paste(im,(0,0)); im=b
    a=Image.open(f'build/vig/{n}.png').convert('RGBA'); a=a.crop(a.getbbox()); k=min((W-8)/a.width,(H-8)/a.height); a=a.resize((max(1,int(a.width*k)),max(1,int(a.height*k))),Image.LANCZOS); x,y=j['i'][n]; im.paste((0,0,0,0),(x,y,x+W,y+H)); im.paste(a,(x+(W-a.width)//2,y+(H-a.height)//2)); print(n,'refaite')
im.save(D+'.png',optimize=True); json.dump(j,open(D+'.json','w'))
P
exit; fi
python - <<'P'
import json,glob,os
from PIL import Image
W,H,C=288,162,8; L=sorted(os.path.splitext(os.path.basename(f))[0] for f in glob.glob('build/vig/*.png')); im=Image.new('RGBA',(W*C,H*((len(L)+C-1)//C))); J={}
for i,n in enumerate(L):
    a=Image.open(f'build/vig/{n}.png').convert('RGBA'); b=a.getbbox() or (0,0,*a.size); a=a.crop(b); k=min((W-8)/a.width,(H-8)/a.height); a=a.resize((max(1,int(a.width*k)),max(1,int(a.height*k))),Image.LANCZOS); x,y=(i%C)*W,(i//C)*H; im.paste(a,(x+(W-a.width)//2,y+(H-a.height)//2)); J[n]=[x,y]
im.save('game/assets/ui/vignettes.png',optimize=True); json.dump({'w':W,'h':H,'i':J},open('game/assets/ui/vignettes.json','w')); bg=Image.new('RGB',im.size,(38,42,52)); bg.paste(im,mask=im.split()[3]); bg.save('build/vig/_planche.jpg',quality=85); print(len(L),im.size,os.path.getsize('game/assets/ui/vignettes.png')//1024,'Ko')
P
sed -e "s#assets/ui/icones.png#assets/ui/vignettes.png#g" -e '/^uid=/d;/^path=/d;/^dest_files=/d' -e 's/compress\/mode=0/compress\/mode=1/; s/compress\/lossy_quality=0.7/compress\/lossy_quality=0.9/' game/assets/ui/icones.png.import > game/assets/ui/vignettes.png.import
