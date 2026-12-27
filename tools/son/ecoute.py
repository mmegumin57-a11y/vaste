# Analyse d'un enregistrement du jeu : spectre + niveau dans le temps. python tools/son/ecoute.py sortie.png a.wav b.wav ...
import sys,wave,numpy as np
from PIL import Image,ImageDraw
W,H=1500,230; F=sys.argv[2:]; im=Image.new('RGB',(W,(H+70)*len(F)))
for i,p in enumerate(F):
    w=wave.open(p); sr=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels())/32768; pic=np.abs(x).max(); x=x.mean(1); k=2048; h=max(1,(len(x)-k)//W); S=np.stack([np.abs(np.fft.rfft(x[j*h:j*h+k]*np.hanning(k))) for j in range(W) if j*h+k<=len(x)],1); f=np.geomspace(40,16000,H)[::-1]; S=20*np.log10(S[(f/(sr/2)*(k//2)).astype(int)]+1e-4); S=np.clip((S+30)/72,0,1); rgb=np.stack([np.clip(S*2.2-.5,0,1),np.clip(S*1.8-.75,0,1),np.clip(.15+S*1.1-np.clip(S*2-1.2,0,1),0,1)],-1); Y=i*(H+70); im.paste(Image.fromarray((rgb*255).astype('uint8')),(0,Y+20)); d=ImageDraw.Draw(im)
    n=len(x)//W; r=np.sqrt((x[:n*W].reshape(W,n)**2).mean(1)); 
    for j in range(W): d.line([(j,Y+H+66),(j,Y+H+66-int(r[j]*130))],fill=(90,220,140))
    d.text((4,Y+3),f"{p.split('/')[-1]}  {len(x)/sr:.1f}s  moyen {20*np.log10(x.std()+1e-6):.1f} dB  crete {pic:.2f}",fill=(255,255,120))
im.save(sys.argv[1])
