# Sons enregistrés pour de vrai, libres de droits (CC0, voir game/assets/audio/LICENSE_CC0.txt) : feu, verre, tôle, gros chocs, démarreurs, pneus, pluie sur le toit.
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
def fort(): # gros choc : coup sourd, tôle écrasée lentement, débris
    for i,(a,b) in enumerate((('metal_hit_05','metal_falling_01'),('metal_hit_02','metal_falling_05'))):
        d=1.7; t=T(d); g=np.sin(PI2*np.cumsum(44+75*np.exp(-t/.03))/SR)*np.exp(-t/.20); x=pile(d,(a,0,1,.42+.06*i),(a,.015,.8,.75),('breaking_01',.02,.9,.6),(b,.10,.6,.62),('glass_falling_02',.35,.18,.9)); ef.coup(f'fort{i+1}',np.tanh((x+g*1.1)*1.3),.95)
def demarreurs(): # du coup de clé au moteur qui prend ; le moteur en boucle arrive par-dessus à 1 s
    from reels import lire as r
    for n,s,a,d in (('demarre','0966',2.45,2.0),('demarre_v8','0534',.5,2.3),('demarre_diesel','1145',.05,2.1),('demarre_bicyl','0884',1.0,2.1)):
        x=r(s)[int(a*SR):int((a+d)*SR)]; x=filt(x,hp(fr(len(x)),45,2)); k=np.arange(len(x))/SR; w=np.minimum(k/.01,1)*np.clip((d-k)/(d-1.05),0,1)**1.3; ef.coup(n,np.tanh(x/np.abs(x).max()*1.8)*w,.85)
def crissement(): # dérapages enregistrés, bout à bout en fondu, sans les silences
    from reels import lire as r
    x=r('0500'); x=filt(x,hp(fr(len(x)),350,3)); n=int(.05*SR); e=np.sqrt(np.convolve(x*x,np.ones(n)/n,'same')); ok=e>.22*np.percentile(e,97); P=[]; i=0
    while i<len(x):
        if ok[i]:
            j=i
            while j<len(x) and ok[j]: j+=1
            if j-i>.45*SR: P.append(x[i+int(.06*SR):j-int(.04*SR)]/e[i:j].mean())
            i=j
        i+=1
    P.sort(key=len,reverse=True); P=P[:7]; F=int(.10*SR); L=sum(len(p)-F for p in P); y=np.zeros(L+F); o=0; u=np.linspace(0,np.pi/2,F)
    for p in P: p=p.copy(); p[:F]*=np.sin(u); p[-F:]*=np.cos(u); y[o:o+len(p)]+=p; o+=len(p)-F
    y[:F]+=y[L:]; y=y[:L]; e=np.sqrt(filt(y*y,lp(fr(L),6,2)).clip(1e-4)); print('crissement',len(P),'prises',round(L/SR,1),'s'); ef.boucle('pneu_cri',filt(y/e,lp(fr(L),7000,1)),.15)
def toit(): # grosses gouttes sur le toit, micro dans la voiture
    from reels import lire as r
    L=7*SR; F=SR; x=r('1294')[20*SR:20*SR+L+F]; x=filt(x,hp(fr(len(x)),90,2)); u=np.linspace(0,np.pi/2,F); y=x[:L].copy(); y[:F]=y[:F]*np.sin(u)+x[L:]*np.cos(u); ef.boucle('pluie_toit',y,.13)
if __name__=='__main__':
    import sys
    for f in [globals()[n] for n in sys.argv[1:]] or [brasier,verre,tole,fort,demarreurs,crissement,toit]: f()
