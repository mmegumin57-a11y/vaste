# Atlas de 32 plaques d'immatriculation (16 longues, 16 carrées) : python tools/ui/plaques.py
import random
from PIL import Image, ImageDraw, ImageFont
S=4; W,H=1024,512; im=Image.new('RGB',(W*S,H*S),(226,228,226)); d=ImageDraw.Draw(im); rnd=random.Random(7)
def police(t,w):
    f=ImageFont.truetype('game/assets/fonts/Inter.woff2',t*S); f.set_variation_by_axes([32,w]); return f
def mot(s,cx,cy,h,sx,w=720,c=(16,18,24)): # texte étroit centré
    f=police(h,w); b=f.getbbox(s); t=Image.new('L',(b[2]-b[0]+8,b[3]-b[1]+8),0); ImageDraw.Draw(t).text((4-b[0],4-b[1]),s,font=f,fill=255); t=t.resize((max(1,int(t.width*sx)),t.height),Image.LANCZOS); im.paste(Image.new('RGB',t.size,c),(int(cx*S-t.width/2),int(cy*S-t.height/2)),t)
L='ABCDEFGHJKLMNPQRSTVWXYZ'; N='0123456789'; l2=lambda: rnd.choice(L)+rnd.choice(L); n3=lambda: ''.join(rnd.choice(N) for _ in range(3))
def cadre(x,y,w,h,r):
    d.rounded_rectangle([x*S,y*S,(x+w)*S-1,(y+h)*S-1],r*S,fill=(24,26,30)); d.rounded_rectangle([(x+2)*S,(y+2)*S,(x+w-2)*S-1,(y+h-2)*S-1],(r-1)*S,fill=(232,234,231))
def bande(x,y,w,h):
    d.rounded_rectangle([(x+2)*S,(y+2)*S,(x+w)*S,(y+h-2)*S-1],3*S,fill=(16,52,140)); d.rectangle([(x+w-4)*S,(y+2)*S,(x+w)*S,(y+h-2)*S-1],fill=(16,52,140)); cx,cy=(x+w/2+1)*S,(y+h*.33)*S; r=5.2*S
    d.ellipse([cx-r*.62,cy-r*.62,cx+r*.62,cy+r*.62],fill=(246,196,60)); mot('PS',x+w/2+1,y+h*.70,13,.9,760,(240,242,246))
for i in range(16):
    x,y=(i%4)*256,(i//4)*64; cadre(x+1,y+1,254,62,6); bande(x+1,y+1,28,62); a,b,c=l2(),n3(),l2(); mot(a,x+66,y+32,46,.80); mot(b,x+142,y+32,46,.80); mot(c,x+218,y+32,46,.80)
    for q in (97,187): d.rounded_rectangle([(x+q-4)*S,(y+30)*S,(x+q+4)*S,(y+34)*S],2*S,fill=(16,18,24))
    x,y=(i%8)*128,256+(i//8)*96; cadre(x+1,y+1,126,94,6); bande(x+1,y+1,22,94); mot(l2()+' '+n3()[:1],x+76,y+27,38,.80); mot(n3()[:2]+' '+l2(),x+76,y+67,38,.80)
im=im.resize((W,H),Image.LANCZOS); im.save('game/assets/ui/plaques.png',optimize=True); print('plaques OK')
