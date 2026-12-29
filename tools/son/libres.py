# Sons enregistrés pour de vrai, libres de droits (CC0, voir game/assets/audio/LICENSE_CC0.txt) : feu, verre, tôle.
# python tools/son/libres.py   (demande : pip install soundfile). Les originaux vont dans build/sons_libres, hors de git.
import io, os, urllib.request, zipfile
from base import *; import effets as ef
SITE='https://opengameart.org/sites/default/files/'; ICI=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','build','sons_libres')
def brut(f):
    p=os.path.join(ICI,f)
    if not os.path.exists(p): os.makedirs(ICI,exist_ok=True); q=urllib.request.Request(SITE+f,headers={'User-Agent':'Mozilla/5.0'}); open(p,'wb').write(urllib.request.urlopen(q,timeout=60).read())
    return p
def lire(src): # mono, à la cadence du jeu
    import soundfile as sf; x,sr=sf.read(src); x=x if x.ndim==1 else x.mean(1); X=np.fft.rfft(x); m=int(len(x)*SR/sr); Y=np.zeros(m//2+1,complex); n=min(len(X),len(Y)); Y[:n]=X[:n]; return np.fft.irfft(Y,m)*m/len(x)
Z=zipfile.ZipFile(brut('sfx_breaking_and_falling.zip'))
def casse(n): x=lire(io.BytesIO(Z.read('bfh1_'+n+'.ogg'))); return x/np.abs(x).max()
def pile(d,*C): # superpose des bruits : (nom, départ en s, force, vitesse)
    L=int(d*SR); y=np.zeros(L)
    for n,a,g,v in C: x=casse(n); x=np.interp(np.arange(0,len(x)-1,v),np.arange(len(x)),x); i=int(a*SR); k=min(len(x),L-i); y[i:i+k]+=x[:k]*g
    return y
def brasier(): # crépitement enregistré, bouclé en fondu, sur un ronflement grave calculé
    L=9*SR; F=int(1.2*SR); x=lire(brut('fire.wav'))[2*SR:2*SR+L+F]; x=filt(x,hp(fr(len(x)),240,2)); u=np.linspace(0,np.pi/2,F); y=x[:L].copy(); y[:F]=y[:F]*np.sin(u)+x[L:]*np.cos(u); y/=y.std()
    r=ef.rng_('brasier'); g=bruit(L,lambda f:rose(f)*lp(f,240,1),rng=r)*(1+.5*lent(L,3.0,rng=r)); ef.boucle('brasier',np.tanh(y*.30)*2.6+g*.75)
def verre():
    ef.coup('verre1',pile(1.3,('glass_breaking_03',0,1,1),('glass_falling_02',.22,.55,1),('glass_falling_04',.55,.3,1.1)),.75)
    ef.coup('verre2',pile(1.3,('glass_breaking_04',0,1,.94),('glass_falling_03',.30,.5,1),('glass_falling_01',.6,.3,1)),.75)
    ef.coup('verre3',pile(1.4,('glass_breaking_05',0,1,.9),('glass_breaking_06',.08,.7,1),('glass_falling_02',.45,.35,1.08)),.75)
def tole(): # pièce de carrosserie qui lâche ou qui tombe : ralentie, donc plus grave et plus lourde
    ef.coup('tole1',pile(1.5,('metal_hit_05',0,1,.7),('metal_falling_01',.04,.9,.8)),.85)
    ef.coup('tole2',pile(1.3,('metal_hit_02',0,1,.75),('metal_falling_02',.08,.8,.75),('metal_hit_04',.55,.3,.8)),.85)
    ef.coup('tole3',pile(1.2,('metal_hit_04',0,1,.65),('breaking_01',.03,.6,.8),('metal_falling_05',.35,.45,.7)),.85)
if __name__=='__main__': brasier(); verre(); tole()
