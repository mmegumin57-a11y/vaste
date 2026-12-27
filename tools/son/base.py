# Outils de synthèse sonore : tout est circulaire (boucles parfaites) quand on filtre par FFT.
import numpy as np, wave, os
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','assets','audio')+'/'
R=np.random.default_rng(11); PI2=2*np.pi
def fr(n,sr=SR): return np.fft.rfftfreq(n,1/sr)
def filt(x,H): return np.fft.irfft(np.fft.rfft(x)*H,len(x))
def lp(f,fc,o=2): return 1/np.sqrt(1+(f/fc)**(2*o))
def hp(f,fc,o=2): return 1-1/np.sqrt(1+(np.maximum(f,1e-6)/fc)**(2*o)) if o<1 else (f/fc)**o/np.sqrt(1+(f/fc)**(2*o))
def bp(f,fc,q): return 1/np.sqrt(1+(q*(np.maximum(f,1e-3)/fc-fc/np.maximum(f,1e-3)))**2)
def reso(f,fc,q): return 1/(1+1j*q*(np.maximum(f,1e-3)/fc-fc/np.maximum(f,1e-3)))
def bruit(n,H=None,sr=SR,rng=R): # bruit circulaire filtré, écart-type 1
    X=rng.normal(size=n//2+1)+1j*rng.normal(size=n//2+1); X[0]=0; f=fr(n,sr)
    if callable(H): X=X*H(f)
    elif H is not None: X=X*H
    x=np.fft.irfft(X,n); return x/(x.std()+1e-9)
def rose(f): return 1/np.sqrt(np.maximum(f,20))
def lent(n,fmax,sr=SR,rng=R): return bruit(n,lambda f:(f<fmax)*1.0,sr,rng) # modulation lente
def env(n,a,d,sr=SR,p=1.0): t=np.arange(n)/sr; return np.minimum(t/max(a,1e-5),1)*np.exp(-np.maximum(t-a,0)/d)**p
def T(d,sr=SR): return np.arange(int(d*sr))/sr
def norm(x,pic=.89): return x/(np.abs(x).max()+1e-9)*pic
def niveau(x,rms=.16,pic=.97): # niveau perçu : pondération grave atténuée
    f=fr(len(x)); w=filt(x,hp(f,160,1)*lp(f,9000,1)); y=x*rms/(w.std()+1e-9); return np.tanh(y/pic*1.0)*pic if np.abs(y).max()>pic else y
def reverb(x,d=1.6,mix=.3,sr=SR,lpf=5000,rng=R,pre=.012):
    n=int(d*1.3*sr); t=np.arange(n)/sr; h=rng.normal(size=n)*np.exp(-t*6.9/d); H=np.fft.rfft(h); h=np.fft.irfft(H*lp(fr(n,sr),lpf,1),n); h/=np.sqrt((h**2).sum()); p=int(pre*sr); m=len(x)+n+p; y=np.fft.irfft(np.fft.rfft(x,m)*np.fft.rfft(np.concatenate([np.zeros(p),h]),m),m); o=np.zeros(m); o[:len(x)]=x; return o*(1-mix*.3)+y*mix
def ecrire(nom,x,boucle=False,sr=SR,qoa=True):
    os.makedirs(OUT,exist_ok=True); x=np.clip(np.nan_to_num(x),-1,1); w=wave.open(OUT+nom+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x*32700).astype('<i2').tobytes()); w.close()
    open(OUT+nom+'.wav.import','w',newline='\n').write(f'''[remap]

importer="wav"
type="AudioStreamWAV"

[deps]

source_file="res://assets/audio/{nom}.wav"

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode={2 if boucle else 1}
edit/loop_begin=0
edit/loop_end=-1
compress/mode={2 if qoa else 0}
''')
