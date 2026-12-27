# Planche de spectres pour contrôler les sons : python tools/son/spectre.py sortie.png nom1 nom2 ...
import sys,wave,numpy as np
from PIL import Image,ImageDraw
D='game/assets/audio/'; N=sys.argv[2:]; W,H=300,150; C=6; im=Image.new('RGB',(W*C,(H+16)*((len(N)+C-1)//C)))
for i,n in enumerate(N):
    w=wave.open(D+n+'.wav'); sr=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768; k=1024; h=max(1,(len(x)-k)//W); F=np.array([np.abs(np.fft.rfft(x[j*h:j*h+k]*np.hanning(k))) if j*h+k<=len(x) else np.zeros(k//2+1) for j in range(W)]).T
    f=np.geomspace(40,sr/2*.98,H)[::-1]; idx=(f/(sr/2)*(k//2)).astype(int); S=20*np.log10(F[idx]+1e-4); S=np.clip((S+38)/72,0,1); rgb=np.stack([np.clip(S*2.2-.5,0,1),np.clip(S*1.8-.75,0,1),np.clip(.15+S*1.1-np.clip(S*2-1.2,0,1),0,1)],-1); a=Image.fromarray((rgb*255).astype('uint8')); X,Y=(i%C)*W,(i//C)*(H+16); im.paste(a,(X,Y+16)); sp=np.abs(np.fft.rfft(x)); fr=np.fft.rfftfreq(len(x),1/sr); ce=(sp*fr).sum()/sp.sum(); ImageDraw.Draw(im).text((X+4,Y+3),f'{n}  {len(x)/sr:.1f}s rms {x.std():.2f} pic {np.abs(x).max():.2f} c {ce:.0f}',fill=(255,255,120))
im.save(sys.argv[1]); print(im.size)
