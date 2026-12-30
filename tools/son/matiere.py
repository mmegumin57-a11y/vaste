# Matière des sons : roulement et foule enregistrés (CC0, voir LICENSE_CC0.txt) ; mécanique, portières et interface « Grand prix » calculées.
# foule_unfa.flac vient de Wikimedia Commons, à ranger dans build/sons_libres. BigSoundBank, OpenGameArt, Kenney et Freesound refusent les assistants IA (robots.txt) :
# une personne doit y télécharger elle-même les nouveaux sons.
# python tools/son/matiere.py   À lancer APRÈS effets.py et reels.py (demande : pip install soundfile)
import os; from base import *; from effets import coup, modes, grains, rng_; import soundfile as sf
ICI=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','build','sons_libres')
def lire(f):
    x,sr=sf.read(os.path.join(ICI,f)); x=x if x.ndim==1 else x.mean(1); X=np.fft.rfft(x); m=int(len(x)*SR/sr); Y=np.zeros(m//2+1,complex); k=min(len(X),len(Y)); Y[:k]=X[:k]; return np.fft.irfft(Y,m)*m/len(x)
def calme(x,L): # le passage le plus régulier : ni pic, ni montée
    n=SR//10; e=np.sqrt((x[:len(x)//n*n].reshape(-1,n)**2).mean(1)); w=L//n; s=[(np.log(e[i:i+w]+1e-6).std()+abs(np.log(e[i:i+w//3].mean()/e[i+2*w//3:i+w].mean())),i) for i in range(0,len(e)-w,2)]; return min(s)[1]*n
def ferme(x,i,L,R=int(.5*SR)): # boucle refermée en fondu de même force
    y=x[i:i+L].copy(); u=np.linspace(0,np.pi/2,R); y[:R]=y[:R]*np.sin(u)+x[i+L:i+L+R]*np.cos(u); return y
def boucle(n,x,rms): ecrire(n,niveau(x/x.std(),rms),True)
def roulement(): # vraie voiture à 80 km/h, sans le ronron du moteur
    x=lire('0505.ogg'); L=6*SR; i=calme(x,L+SR); y=ferme(x,i,L); f=fr(L); r=rng_('roul'); y=filt(y,hp(f,55,2)); y/=y.std()
    boucle('pneu_roule',y+.42*bruit(L,lambda f:bp(f,980,1.1)+.35*bp(f,2300,.9),rng=r)*(1+.12*lent(L,8,rng=r)),.12)
def gens():
    x=lire('foule_unfa.flac'); L=16*SR; i=calme(x,L+SR); y=ferme(x,i,L,SR); y=filt(y,hp(fr(L),130,2)); boucle('marche',y,.10)
    L=11*SR; j=(i+SR*20)%(len(x)-L-SR); r=rng_('stade'); y=ferme(x,j,L,SR); k=ferme(np.interp(np.arange(0,len(x)-1,1.13),np.arange(len(x)),x),SR,L,SR); y=y/y.std()+.8*k/k.std(); y=filt(y,hp(fr(L),160,2)*(1+.8*bp(fr(L),1500,.8)))
    cl=grains(L,300,lambda f:bp(f,1700,1.1),r,.004); boucle('foule',y/y.std()+.35*cl/cl.std()*np.clip(1+.6*lent(L,.6,rng=r),.2,2),.10)
def turbo(): # turbine : deux familles de sifflements et le souffle de l'admission
    r=rng_('turbine'); L=2*SR; t=np.arange(L)/SR; w=.5*np.sin(PI2*3*t)+.3*np.sin(PI2*7*t+1); x=sum(a*np.sin(PI2*f*t+w*b) for f,a,b in ((3150,1,1),(3154,.5,1.1),(6300,.16,2),(4210,.12,1.3)))
    boucle('turbine',x*(1+.12*lent(L,10,rng=r))+1.1*bruit(L,lambda f:bp(f,3150,6),rng=r)+.9*bruit(L,lambda f:bp(f,1500,.8),rng=r),.09)
def boite(): # pignons : fréquence d'engrènement, ses voisines, et le jeu des dents
    r=rng_('pignons'); L=2*SR; t=np.arange(L)/SR; x=0
    for f,a in ((620,1),(1240,.55),(1860,.30),(930,.35),(2480,.12)): x=x+a*(np.sin(PI2*f*t+r.random()*6)+.35*np.sin(PI2*(f+22)*t)+.35*np.sin(PI2*(f-22)*t+1))
    boucle('pignons',x*(1+.10*lent(L,14,rng=r))+.35*bruit(L,lambda f:bp(f,1240,3),rng=r),.09)
def freins(): # disques chauds : grincement grave et léger chant
    r=rng_('disques'); L=2*SR; t=np.arange(L)/SR; x=np.tanh(1.5*(np.sin(PI2*905*t+.7*lent(L,9,rng=r))+.5*np.sin(PI2*1810*t+1.1*lent(L,9,rng=r))))*np.clip(.55+.5*lent(L,5,rng=r),0,1.6)
    boucle('disques',.40*x+bruit(L,lambda f:bp(f,1500,.7),rng=r)*(1+.4*np.sin(PI2*9*t))+.7*bruit(L,lambda f:bp(f,240,1),rng=r),.09)
def chassis():
    for i in range(3): # suspension : coup sourd, ressort, plastiques
        r=rng_(f'amorti{i}'); d=.42; t=T(d); L=len(t); x=np.sin(PI2*(62+7*i)*t*(1+.25*np.exp(-t/.03)))*np.exp(-t/.055)*1.5+bruit(L,lambda f:bp(f,210,.8),rng=r)*np.exp(-t/.030)*.8
        a=int((.012+.006*i)*SR); q=modes(d,r.uniform(420,1900,7),r.uniform(.012,.035,7),r.uniform(.05,.22,7),r); x[a:]+=q[:L-a]; coup(f'amorti{i+1}',x,.8)
    for i in range(3): # gravillon sous la caisse
        r=rng_(f'gravillon{i}'); d=.16; coup(f'gravillon{i+1}',modes(d,r.uniform(900,5200,9),r.uniform(.004,.018,9),r.uniform(.2,1,9),r),.55)
def portieres(): # ouverture : poignée et serrure ; fermeture : joint, gâche, caisse, vitre
    r=rng_('portiere'); d=.75; t=T(d); L=len(t); x=np.zeros(L)
    def met(a,y,g): i=int(a*SR); n=min(len(y),L-i); x[i:i+n]+=y[:n]*g
    met(0,modes(.1,(1650,2380,3420,4700),(.010,.008,.006,.004),(1,.8,.6,.4),r),.25); met(.028,np.sin(PI2*74*t)*np.exp(-t/.060)*1.3+np.sin(PI2*131*t)*np.exp(-t/.040)*.7+bruit(L,lambda f:bp(f,330,.8),rng=r)*np.exp(-t/.032)*.9,1.0)
    met(.036,modes(.3,(505,760,1180,1930),(.040,.030,.020,.012),(.5,.4,.3,.2),r),.55); met(.060,modes(.2,(1450,2600),(.016,.010),(1,.6),r),.12); coup('porte',x,.82)
    d=.5; t=T(d); L=len(t); x=np.zeros(L); met(0,modes(.1,(980,1720,2650,3900),(.012,.010,.008,.005),(1,.9,.6,.4),r),.5); met(.055,modes(.15,(620,1350,2250),(.020,.014,.010),(1,.7,.5),r),.8); met(.075,bruit(L,lambda f:bp(f,900,.6),rng=r)*np.minimum(t/.05,1)*np.exp(-t/.10),.13); met(.06,np.sin(PI2*105*t)*np.exp(-t/.030),.5); coup('ouvre',x,.6)
def interface(): # sec et mécanique : palette au volant, clé à choc, feux de départ
    r=rng_('gp'); 
    def pal(d,f,g=1.0): t=T(d); return (modes(d,(f,f*1.62,f*2.31),(.012,.007,.004),(1,.6,.35),r)+np.sin(PI2*165*t)*np.exp(-t/.016)*.9+bruit(len(t),lambda q:bp(q,3200,.9),rng=r)*np.exp(-t/.0035)*.5)*g
    def met(x,a,y,g=1.0): i=int(a*SR); n=min(len(y),len(x)-i); x[i:i+n]+=y[:n]*g; return x
    def ton(d,f,dec,h=(1,.45,.22,.10)): t=T(d); return sum(b*np.sin(PI2*f*(k+1)*t)*np.exp(-t/dec*(1+.6*k)) for k,b in enumerate(h))*np.minimum(t/.003,1)
    coup('clic',pal(.09,1250),.36); coup('survol',pal(.05,2300,.6),.12)
    t=T(.30); u=t/.30; coup('page',met(bruit(len(t),lambda f:bp(f,1600,.7),rng=r)*np.minimum(u/.25,1)*np.exp(-np.maximum(u-.25,0)*7)*.45,.085,pal(.09,900),.8),.26)
    x=np.zeros(int(.75*SR)); met(x,0,pal(.09,1100),.8); met(x,.05,ton(.6,587,.16)); met(x,.12,ton(.6,880,.22)); coup('ok',reverb(x,.5,.12,rng=r)[:int(.9*SR)],.42)
    x=np.zeros(int(.38*SR)); met(x,0,pal(.09,520)); met(x,.0,ton(.3,196,.07,(1,.7,.5,.3)),.8); met(x,.11,ton(.25,165,.08,(1,.7,.5,.3)),.8); coup('refus',x,.42)
    x=np.zeros(int(.7*SR)); met(x,0,ton(.5,880,.12)); met(x,.10,ton(.5,1175,.20)); coup('notif',reverb(x,.6,.14,rng=r)[:int(.9*SR)],.36)
    x=np.zeros(int(.9*SR)) # clé à choc, puis la somme qui tombe
    for k in range(5): met(x,k*.034,pal(.07,1500+90*k,.5+.08*k))
    met(x,.19,ton(.6,988,.14)); met(x,.27,ton(.6,1319,.24)); coup('credit',reverb(x,.6,.14,rng=r)[:int(1.1*SR)],.40)
if __name__=='__main__':
    for f in (roulement,gens,turbo,boite,freins,chassis,portieres,interface): f(); print(f.__name__,'fait')
