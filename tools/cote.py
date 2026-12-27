# Compare deux dossiers de captures (téléphone / PC) : python tools/cote.py dossier_gl dossier_pc sortie.jpg
import sys,glob
from PIL import Image,ImageDraw
A=sorted(glob.glob(sys.argv[1]+'/0*.png')); B=sorted(glob.glob(sys.argv[2]+'/0*.png')); W=960; n=min(len(A),len(B)); r=Image.open(A[0]).size; H=round(W*r[1]/r[0]); im=Image.new('RGB',(W*2,H*n))
for i in range(n):
    for k,f in enumerate((A[i],B[i])): im.paste(Image.open(f).convert('RGB').resize((W,H),Image.LANCZOS),(k*W,i*H))
    ImageDraw.Draw(im).text((W-90,i*H+4),'TEL | PC',fill=(255,255,0))
im.save(sys.argv[3],quality=88)
