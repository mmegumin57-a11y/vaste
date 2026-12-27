# Cris d'animaux, cigales, grenouilles, cloche et feu d'artifice, entièrement synthétisés. python tools/son/nature.py
from base import *
def rng_(n): return np.random.default_rng(sum(ord(c)*(i+7) for i,c in enumerate(n)))
def coup(nom,x,pic=.8,d=.5,m=.16,r=None): x=reverb(x,d,m,rng=r or rng_(nom)); n=int(.08*SR); x[-n:]*=np.linspace(1,0,n); ecrire(nom,norm(x,pic))
def boucle(nom,x,rms): ecrire(nom,niveau(x,rms),True)
def gorge(f0,formants,r,souffle=.12,rap=.0,fr_=0.): # voix animale : cordes vocales riches, passées dans une gorge (formants)
    L=len(f0); t=np.arange(L)/SR; f=f0*(1+.012*lent(L,9,rng=r)+rap*np.sin(PI2*fr_*t)); p=np.cumsum(f)/SR; s=2*(p%1)-1; s=np.sign(s)*np.abs(s)**.7+souffle*bruit(L,lambda q:lp(q,5000,1),rng=r); q=fr(L); return np.fft.irfft(np.fft.rfft(s)*sum(g*reso(q,c,k) for c,k,g in formants),L)
def pli(L,*P): x=np.linspace(0,1,L); return np.interp(x,[p[0] for p in P],[p[1] for p in P])
def betes():
    r=rng_('mouton'); L=int(.95*SR); t=np.arange(L)/SR; x=gorge(pli(L,(0,300),(.12,345),(.8,320),(1,270)),((720,5,1),(1500,7,.7),(2700,8,.35)),r,.16,.030,9.5)*(1+.42*np.sin(PI2*9.5*t))*pli(L,(0,0),(.06,1),(.75,.8),(1,0)); coup('mouton',x,.7)
    r=rng_('cheval'); L=int(1.7*SR); t=np.arange(L)/SR; x=gorge(pli(L,(0,560),(.10,1050),(.30,920),(.7,560),(1,330)),((1300,3,1),(2500,4,.8),(3900,5,.4)),r,.28,.055,11)*(.62+.38*np.sin(PI2*pli(L,(0,8),(.5,12),(1,15))*t))*pli(L,(0,0),(.05,1),(.6,.8),(1,0)); coup('cheval',x,.65,.8,.2)
    r=rng_('cerf'); L=int(2.3*SR); x=gorge(pli(L,(0,95),(.2,165),(.75,150),(1,88)),((420,4,1),(860,5,.8),(1700,6,.3)),r,.35,.05,24)*pli(L,(0,0),(.10,1),(.75,.9),(1,0)); coup('cerf',x,.75,1.8,.38)
    r=rng_('dromadaire'); L=int(1.6*SR); t=np.arange(L)/SR; x=gorge(pli(L,(0,85),(.3,128),(.7,110),(1,70)),((330,4,1),(740,5,.7),(1350,6,.35)),r,.4,.09,17)*(1+.5*np.sin(PI2*17*t))*pli(L,(0,0),(.12,1),(.7,.85),(1,0)); coup('dromadaire',x,.7)
    r=rng_('corbeau'); L=int(1.5*SR); x=np.zeros(L)
    for k,a in enumerate((.02,.42,.84)): n=int(.27*SR); u=gorge(pli(n,(0,480),(.2,560),(1,430)),((1150,4,1),(1750,5,.9),(3000,6,.4)),r,.55,.10,62)*pli(n,(0,0),(.08,1),(.7,.7),(1,0)); i=int(a*SR); x[i:i+n]+=u*(1-.12*k)
    coup('corbeau',x,.6,.9,.25)
    r=rng_('mouette'); L=int(2.1*SR); x=np.zeros(L)
    for k,a in enumerate((.02,.52,.88,1.20,1.50)): n=int((.44 if k==0 else .25)*SR); u=gorge(pli(n,(0,900),(.22,1500),(.6,1320),(1,820)),((1650,4,1),(3100,5,.7),(4700,6,.3)),r,.12,.02,30)*pli(n,(0,0),(.12,1),(.7,.7),(1,0)); i=int(a*SR); x[i:i+n]+=u*(1-.13*k)
    coup('mouette',x,.6,1.0,.28)
    r=rng_('hibou'); L=int(2.0*SR); x=np.zeros(L)
    for a,d,g in ((.02,.22,.6),(.62,.12,.45),(.82,.62,1)): n=int(d*SR); f=pli(n,(0,372),(.3,398),(1,366)); p=np.cumsum(f)/SR; u=(np.sin(PI2*p)+.18*np.sin(PI2*2*p)+.06*bruit(n,lambda q:bp(q,700,1),rng=r))*pli(n,(0,0),(.25,1),(.7,.85),(1,0)); i=int(a*SR); x[i:i+n]+=u*g
    coup('hibou',x,.5,2.2,.42)
    r=rng_('envol'); L=int(1.5*SR); x=np.zeros(L)
    for k in range(9):
        f=r.uniform(9,13); a=r.uniform(0,.22)
        for j in range(int(1.1*f)): i=int((a+j/f*(1+.02*j))*SR); n=int(.05*SR); (i+n<L) and x.__setitem__(slice(i,i+n),x[i:i+n]+bruit(n,lambda q:bp(q,900,.6),rng=r)*np.hanning(n)*np.exp(-j/f/.6)*r.uniform(.5,1))
    coup('envol',x,.6)
def lieux():
    r=rng_('cigales'); L=8*SR; t=np.arange(L)/SR; x=np.zeros(L)
    for k in range(6): c=r.uniform(4300,7600); v=round(r.uniform(9,17)*8)/8; pu=np.clip(np.sin(PI2*v*t+r.random()*6),-.2,1)+.2; x+=bruit(L,lambda f:bp(f,c,9),rng=r)*pu**1.6*(1+.35*np.sin(PI2*round(r.uniform(.15,.5)*8)/8*t+r.random()*6))*r.uniform(.25,.9)
    boucle('cigales',x,.05)
    r=rng_('grenouilles'); L=9*SR; x=.10*bruit(L,lambda f:rose(f)*lp(f,700,1),rng=r)
    for k in range(9):
        f0=r.uniform(420,1250); per=r.uniform(.8,2.2); a0=r.uniform(0,per); g=r.uniform(.12,.6)
        for j in range(int(9/per)):
            if r.random()<.28: continue
            n=int(r.uniform(.14,.26)*SR); u=np.arange(n)/SR; s=np.sin(PI2*np.cumsum(f0*(1+.10*u/u[-1]))/SR)*(.5+.5*np.sign(np.sin(PI2*r.uniform(26,34)*u)))*np.sin(np.pi*u/u[-1])*g; np.add.at(x,(int((a0+j*per)*SR)+np.arange(n))%L,s)
    y=reverb(x,1.1,.28,rng=r); z=y[:L].copy(); z[:len(y)-L]+=y[L:]; boucle('grenouilles',z,.06)
    r=rng_('cloche'); L=int(4.5*SR); t=np.arange(L)/SR; x=sum(g*np.sin(PI2*392*q*t+r.random()*6)*np.exp(-t/d) for q,g,d in ((.5,.55,2.6),(1,.8,1.9),(1.19,.6,1.5),(1.5,.4,1.1),(2,.75,1.0),(2.52,.32,.6),(3.01,.22,.42),(4.1,.16,.25)))*np.minimum(t/.002,1); coup('cloche',x,.55,2.4,.35)
    r=rng_('feu'); L=int(2.6*SR); t=np.arange(L)/SR; x=1.5*bruit(L,lambda f:rose(f)*lp(f,240,1),rng=r)*np.exp(-t/.16)+.5*bruit(L,lambda f:bp(f,900,.5),rng=r)*np.exp(-t/.07)
    for k in range(150): a=int(r.beta(1.6,3)*2.2*SR); n=int(.018*SR); (a+n<L) and x.__setitem__(slice(a,a+n),x[a:a+n]+bruit(n,lambda f:bp(f,3400,.5),rng=r)*np.exp(-np.arange(n)/SR/.004)*r.uniform(.05,.28))
    coup('feu',x,.8,2.0,.4)
betes(); lieux(); print('nature : sons faits')
