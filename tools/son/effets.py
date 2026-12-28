# Bruitages et ambiances. python tools/son/effets.py
import sys; from base import *; from concurrent.futures import ProcessPoolExecutor
def rng_(n): return np.random.default_rng(sum(ord(c)*(i+7) for i,c in enumerate(n)))
def boucle(nom,x,rms=.14): ecrire(nom,niveau(x,rms),True)
def coup(nom,x,pic=.9): n=min(400,len(x)//8); x=x.copy(); x[-n:]*=np.linspace(1,0,n); ecrire(nom,norm(x,pic))
def grains(L,dens,H,rng,forme=.004,puiss=2.2): # pluie de petits chocs
    e=np.zeros(L); k=int(L/SR*dens); e[rng.integers(0,L,k)]=rng.pareto(puiss,k).clip(0,8)*rng.choice([-1,1],k); f=fr(L); return np.fft.irfft(np.fft.rfft(e)*H(f)/(1+1j*PI2*f*forme*.2),L)
def modes(d,fs,ds,gs,rng,sr=SR): t=T(d); return sum(g*np.sin(PI2*f*t+rng.random()*6.28)*np.exp(-t/dd) for f,dd,g in zip(fs,ds,gs))
def b_(L,H,r): return bruit(L,H,rng=r)
def pneus():
    r=rng_('pneus'); L=int(2*SR); t=np.arange(L)/SR
    j=np.cumsum(1+.020*lent(L,7,rng=r)+.012*lent(L,40,rng=r)); j=j/j[-1]*L/SR # crissement : glissement saccadé, hauteur qui flotte
    x=sum(a*np.sin(PI2*round(f*2)/2*j+p) for f,a,p in ((742,1,.1),(1484,.55,.8),(2226,.32,2),(2968,.16,1),(811,.45,3),(1622,.22,.4),(1105,.30,1.7))); x=np.tanh(x*.9)*(1+.30*lent(L,18,rng=r))+.55*b_(L,lambda f:bp(f,1150,1.6)+.5*bp(f,2700,1.4),r); boucle('pneu_cri',x,.15)
    boucle('pneu_roule',b_(L,lambda f:rose(f)*lp(f,850,1)*hp(f,60,1),r)*(1+.10*lent(L,9,rng=r))+.20*b_(L,lambda f:bp(f,1050,1.5),r),.12)
    boucle('pneu_eau',b_(L,lambda f:bp(f,3600,.55)*hp(f,500,1),r)*(1+.18*lent(L,11,rng=r))+.35*b_(L,lambda f:bp(f,650,.8),r),.12)
    boucle('pneu_terre',grains(L,2600,lambda f:bp(f,1900,.7)+.7*bp(f,700,.8),r)*6+.5*b_(L,lambda f:rose(f)*lp(f,700,1),r)*(1+.35*lent(L,20,rng=r)),.13)
    boucle('pneu_neige',grains(L,1500,lambda f:bp(f,1100,.9)+.5*bp(f,420,1),r,.008)*5*(1+.5*np.clip(lent(L,16,rng=r),-1,1))+.35*b_(L,lambda f:bp(f,500,.7),r),.12)
    boucle('pneu_sable',b_(L,lambda f:bp(f,900,.5)*lp(f,2600,1),r)*(1+.28*lent(L,15,rng=r))+grains(L,1800,lambda f:bp(f,2300,.8),r)*2,.11)
    e=np.zeros(L); P=44; # vibreurs
    for k in range(P): e[int(k*L/P)]=1+.2*r.normal()
    f=fr(L); boucle('vibreur',np.fft.irfft(np.fft.rfft(e)*(reso(f,95,4)*2.2+reso(f,240,3)+.6*reso(f,780,4)),L)*60+.12*b_(L,lambda f:bp(f,900,.8),r),.16)
    fs=np.array([410,655,980,1390,1870,2560,3390,4480]); boucle('frotte',sum(b_(L,lambda f,q=q:bp(f,q,22),r)*g for q,g in zip(fs*r.uniform(.97,1.03,8),(.5,.9,1,1,.8,.7,.5,.35)))*(1+.55*np.clip(lent(L,26,rng=r),-1,1.6))+.8*b_(L,lambda f:bp(f,2200,.5),r),.14)
def vents():
    r=rng_('vents'); L=6*SR; g=lent(L,.7,rng=r); boucle('vent',b_(L,lambda f:rose(f)*lp(f,620,1)*hp(f,70,1),r)*(1+.30*g)+.22*b_(L,lambda f:bp(f,1500,.9),r)*(1+.5*g),.13)
    h=0
    for q in (330,520,790): n=b_(L,lambda f:bp(f,q,9),r); h=h+n*np.clip(.6+.8*lent(L,.5,rng=r),0,2)
    boucle('vent_froid',h*.8+b_(L,lambda f:rose(f)*lp(f,500,1),r)*(1+.4*g),.12); boucle('sousleau',b_(L,lambda f:rose(f)*lp(f,170,2),r)*(1+.3*lent(L,.8,rng=r))+.10*grains(L,14,lambda f:bp(f,900,3),r,.02)*30,.13)
    L=3*SR; boucle('nitro',b_(L,lambda f:bp(f,1500,.45)*hp(f,140,1),r)*(1+.12*lent(L,30,rng=r))+.7*b_(L,lambda f:bp(f,130,1.2),r)*(1+.4*lent(L,24,rng=r)),.16); boucle('coque',b_(L,lambda f:rose(f)*lp(f,1300,1),r)*np.clip(1+.65*lent(L,5,rng=r),.2,3)+grains(L,420,lambda f:bp(f,1700,1),r)*3,.13)
def chocs():
    for i in range(3):
        r=rng_(f'choc{i}'); d=1.5; L=int(d*SR); t=T(d); th=np.sin(PI2*((58-9*i)*t+1.5*(1-np.exp(-t*55))))*np.exp(-t/.095)*1.7; cr=b_(L,lambda f:bp(f,950,.45),r)*np.exp(-t/.05)*1.6; fs=np.sort(r.uniform(260,5200,34)); me=modes(d,fs,r.uniform(.02,.11,34)*(1200/fs)**.2,r.uniform(.05,.35,34),r); e=np.zeros(L)
        for k in range(26): a=int(abs(r.normal())*.22*SR+.02*SR); n=int(.10*SR); a=min(a,L-n-1); e[a:a+n]+=modes(.1,r.uniform(900,7000,3),[.02]*3,r.uniform(.05,.3,3),r)[:n]*np.exp(-a/SR/.4)
        coup(f'choc{i+1}',reverb(np.tanh((th+cr+me*.55)*1.2)+e*.8,.7,.18,rng=r)[:int(1.7*SR)])
    for i in range(2): r=rng_(f'pt{i}'); t=T(.45); coup(f'heurt{i+1}',np.sin(PI2*(95+30*i)*t)*np.exp(-t/.045)+.7*b_(len(t),lambda f:bp(f,480+200*i,.8),r)*np.exp(-t/.030)+.25*modes(.45,(620,1130,1840),(.06,.05,.03),(.6,.5,.4),r),.75)
    r=rng_('verre'); d=1.3; L=int(d*SR); x=b_(L,lambda f:bp(f,5200,.6),r)*np.exp(-T(d)/.05)*.9
    for k in range(70): a=int(r.beta(1.1,4.5)*1.0*SR); m=modes(.22,r.uniform(2600,11000,3),r.uniform(.015,.07,3),r.uniform(.1,.5,3),r); n=min(len(m),L-a); x[a:a+n]+=m[:n]*np.exp(-a/SR/.45)
    coup('verre',x,.7)
    r=rng_('plouf'); d=1.8; t=T(d); L=len(t); x=b_(L,lambda f:bp(f,800,.45),r)*np.minimum(t/.012,1)*np.exp(-t/.28)+.6*b_(L,lambda f:bp(f,3200,.6),r)*np.minimum(t/.05,1)*np.exp(-t/.5)*.7+np.sin(PI2*70*t)*np.exp(-t/.09); 
    for k in range(24): a=int(r.uniform(.15,1.3)*SR); n=int(.05*SR); q=r.uniform(500,1600); u=np.arange(n)/SR; x[a:a+n]+=.25*np.sin(PI2*(q*u+q*5*u*u))*np.exp(-u/.014)
    coup('plouf',x,.85)
def mecanique():
    r=rng_('meca'); t=T(.32); L=len(t); coup('rapport',np.sin(PI2*118*t)*np.exp(-t/.022)+.6*b_(L,lambda f:bp(f,1900,1.1),r)*np.exp(-t/.010)+.4*modes(.32,(740,1320,2450),(.03,.022,.012),(1,.7,.5),r),.6)
    t=T(.55); L=len(t); g=np.exp(-((np.arange(L)/SR%.042)/.016)); coup('decharge',b_(L,lambda f:bp(f,2900,.7),r)*np.minimum(t/.01,1)*np.exp(-t/.13)*(.45+.55*g),.6)
    for i in range(3): r=rng_(f'pet{i}'); t=T(.5); L=len(t); x=np.zeros(L); 
    for i in range(3):
        r=rng_(f'peta{i}'); t=T(.55); L=len(t); x=np.zeros(L)
        for k in range(1+i): a=int(k*r.uniform(.045,.085)*SR); u=t[:L-a]; x[a:]+=(np.tanh(3*b_(L,lambda f:bp(f,520,.6),r)[:L-a])*np.exp(-u/.020)+np.sin(PI2*85*u)*np.exp(-u/.05)*1.1)*r.uniform(.6,1)
        coup(f'petarade{i+1}',reverb(x,.35,.22,rng=r)[:int(.7*SR)],.8)
    r=rng_('dem'); d=1.5; t=T(d); L=len(t); st=np.sign(np.sin(PI2*np.cumsum(11+1.5*np.sin(PI2*11*t))/SR))*.0; ph=np.cumsum(10.5+2.2*np.abs(np.sin(PI2*5.3*t)))/SR; x=(b_(L,lambda f:bp(f,1100,1.3),r)*.5+np.sin(PI2*ph*22)*.35)*(.45+.55*np.sin(PI2*ph)**2)*(t<.62); u=np.clip(t-.60,0,None); f0=np.cumsum(26+70*np.exp(-u/.16)*(1-np.exp(-u/.05)))/SR; x+=np.tanh(2.2*(np.sin(PI2*f0)+.8*np.sin(PI2*f0*2+.5)+.6*np.sin(PI2*f0*4)+.4*np.sin(PI2*f0*8)))*(t>.60)*np.minimum(u/.03,1)*np.exp(-np.clip(u-.35,0,None)/.18)*1.1; coup('demarre',x,.8)
    r=rng_('porte'); t=T(.5); L=len(t); coup('porte',np.sin(PI2*82*t)*np.exp(-t/.05)*1.2+b_(L,lambda f:bp(f,360,.7),r)*np.exp(-t/.035)+.35*np.roll(modes(.5,(1450,2300,3100),(.012,.01,.008),(1,.8,.5),r),int(.018*SR)),.75)
    for n,(a,b_f) in {'klaxon':(415,523),'klaxon2':(349,440),'camion':(155,196),'corne':(98,131)}.items():
        L=int(1.0*SR); t=np.arange(L)/SR; x=sum(np.tanh(2.6*np.sin(PI2*round(q)*t)+.5*np.sin(PI2*round(q)*2*t+1)) for q in (a,b_f)); boucle(n,filt(x,bp(fr(L),1500 if a>300 else 700,.35)+.25)+.02*b_(L,None,rng_(n)),.17)
    r=rng_('photo'); t=T(.22); L=len(t); c=b_(L,lambda f:bp(f,3600,.8),r); coup('photo',c*np.exp(-t/.006)+np.roll(c,int(.075*SR))*np.exp(-np.abs(t-.075)/.008)*.8,.5)
def pas():
    for s,(f1,q,d,gr) in {'dur':(1500,.6,.016,0),'herbe':(2300,.5,.045,900),'sable':(1100,.5,.055,700),'neige':(900,.7,.075,2600),'eau':(1200,.5,.09,200)}.items():
        for i in range(3):
            r=rng_(f'pas{s}{i}'); t=T(.28); L=len(t); x=np.sin(PI2*(88+9*i)*t)*np.exp(-t/.022)*(1.0 if s=='dur' else .5)+b_(L,lambda f:bp(f,f1*(1+.12*(i-1)),q),r)*np.minimum(t/.004,1)*np.exp(-t/d)*.9
            if gr: x+=grains(L,gr*3,lambda f:bp(f,f1*1.7,.8),r)*7*np.minimum(t/.008,1)*np.exp(-t/(d*1.3))
            coup(f'pas_{s}{i+1}',x,.55)
def meteo():
    r=rng_('pluie'); L=6*SR; boucle('pluie',b_(L,lambda f:bp(f,3800,.4)*hp(f,300,1),r)*(1+.08*lent(L,1.5,rng=r))+grains(L,900,lambda f:bp(f,2600,1),r)*3.2+.3*b_(L,lambda f:rose(f)*lp(f,500,1),r),.12)
    x=0
    for q,dq in ((620,1.4),(1250,1.2),(310,1.6)): x=x+grains(L,420,lambda f:bp(f,q,dq),r,.01)*7
    boucle('pluie_toit',x+.4*b_(L,lambda f:bp(f,1500,.5),r),.13)
    for i in range(3):
        r=rng_(f'ton{i}'); d=5.0+i; t=T(d); L=len(t); e=np.zeros(L); 
        for k in range(16+6*i): a=r.uniform(0,2.6); w=r.uniform(.08,.5); e+=np.where(t>a,np.exp(-(t-a)/w),0)*r.uniform(.2,1)*np.exp(-a/1.6)
        x=b_(L,lambda f:rose(f)*lp(f,230-40*i,1)*hp(f,28,1),r)*e; cr=b_(L,lambda f:bp(f,1500,.35),r)*np.exp(-t/.11)*(1.6 if i==0 else .35); coup(f'tonnerre{i+1}',reverb(np.tanh((x+cr)*.8),2.6,.4,lpf=1400,rng=r)[:int((d+.6)*SR)],.95)
def nature():
    r=rng_('oiseaux'); L=14*SR; x=.10*b_(L,lambda f:rose(f)*lp(f,1500,1),r)
    for e in range(9): # espèces : motifs sifflés répétés
        f0=r.uniform(2100,5600); nb=r.integers(2,7); dn=r.uniform(.05,.16); gap=dn*r.uniform(1.2,2.2); kind=r.integers(0,4); amp=r.uniform(.12,.6)
        for rep in range(r.integers(2,6)):
            a=r.uniform(0,14)
            for k in range(nb):
                n=int(dn*SR); u=np.arange(n)/n; g={0:f0*(1+.25*u),1:f0*(1.2-.3*u),2:f0*(1+.10*np.sin(PI2*u*3)),3:f0*(1+.18*np.sin(np.pi*u))}[int(kind)]*(1+.04*k*(1 if kind%2 else -1)); s=np.sin(PI2*np.cumsum(g)/SR)*np.sin(np.pi*u)**1.5*amp; i0=int((a+k*gap)*SR); np.add.at(x,(i0+np.arange(n))%L,s)
    y=reverb(x,.9,.35,rng=r); z=y[:L].copy(); z[:len(y)-L]+=y[L:]; boucle('oiseaux',z,.075)
    r=rng_('grillons'); L=8*SR; x=.12*b_(L,lambda f:rose(f)*lp(f,900,1),r); t=np.arange(L)/SR
    for k in range(7): f0=round(r.uniform(3900,5200)*8)/8; pr=round(r.uniform(1.6,3.2)*8)/8; pu=round(r.uniform(26,38)*8)/8; x=x+np.sin(PI2*f0*t)*np.clip(np.sin(PI2*pu*t),0,1)**2*(np.sin(PI2*pr*t+r.random()*6)>.15)*r.uniform(.08,.35)
    boucle('grillons',x,.06)
    r=rng_('mer'); L=14*SR; t=np.arange(L)/L; x=.35*b_(L,lambda f:rose(f)*lp(f,420,1),r)
    for k in range(4): c=(k+.5+r.uniform(-.15,.15))/4; d=(t-c+.5)%1-.5; e=np.where(d<0,np.exp(d*30),np.exp(-d*11)); x=x+b_(L,lambda f:bp(f,900+260*k,.35)*rose(f)*30,r)*e*1.1*r.uniform(.7,1)+b_(L,lambda f:bp(f,4200,.6),r)*np.where(d<0,0,d*14*np.exp(-d*16))*1.3
    boucle('mer',x,.10)
    r=rng_('ville'); L=12*SR; x=b_(L,lambda f:rose(f)*lp(f,330,1)*hp(f,40,1),r)*(1+.2*lent(L,.4,rng=r))+.22*b_(L,lambda f:bp(f,1000,.6),r)*(1+.5*lent(L,.5,rng=r)); t=np.arange(L)/SR
    for k in range(5): a=r.uniform(0,12); d=((t-a+6)%12)-6; q=r.uniform(260,520); x=x+b_(L,lambda f:bp(f,q*2,.8),r)*np.exp(-(d/1.3)**2)*.55+.05*np.sin(PI2*round(q)*t)*np.exp(-((d-1)/.12)**2)*(k<2)
    boucle('ville',x,.09)
    r=rng_('jungle'); L=14*SR; t=np.arange(L)/SR; x=.18*b_(L,lambda f:rose(f)*lp(f,1200,1),r)+.45*b_(L,lambda f:bp(f,6200,7),r)*(1+.6*np.sin(PI2*round(.5*14)/14*t))
    for e in range(8):
        f0=r.uniform(700,3400); dn=r.uniform(.10,.42); nb=r.integers(1,5); 
        for rep in range(r.integers(2,5)):
            a=r.uniform(0,14)
            for k in range(nb): n=int(dn*SR); u=np.arange(n)/n; g=f0*(1+.35*np.sin(np.pi*u*r.uniform(.8,1.6))); s=(np.sin(PI2*np.cumsum(g)/SR)+.35*np.sin(PI2*2*np.cumsum(g)/SR))*np.sin(np.pi*u)*r.uniform(.12,.42); np.add.at(x,(int((a+k*dn*1.5)*SR)+np.arange(n))%L,s)
    y=reverb(x,1.4,.45,rng=r); z=y[:L].copy(); z[:len(y)-L]+=y[L:]; boucle('jungle',z,.08)
    r=rng_('cascade'); L=6*SR; boucle('cascade',b_(L,lambda f:rose(f)*lp(f,2600,1)*hp(f,70,1),r)*(1+.10*lent(L,3,rng=r))+.35*b_(L,lambda f:bp(f,3400,.5),r),.13)
    r=rng_('lave'); L=8*SR; boucle('lave',b_(L,lambda f:rose(f)*lp(f,130,1),r)*(1+.45*lent(L,1.4,rng=r))+grains(L,9,lambda f:bp(f,160,1.6),r,.05)*70+.12*b_(L,lambda f:bp(f,2300,.6),r)*np.clip(lent(L,3,rng=r),0,3),.13)
def foule():
    r=rng_('foule'); L=8*SR; t=np.arange(L)/SR; x=np.zeros(L); f=fr(L)
    for v in range(26): # voix : source glottique + formants de "o" et "é"
        f0=r.uniform(130,330); j=np.cumsum(f0*(1+.05*lent(L,3,rng=r)))/SR; j*=round(j[-1])/j[-1]; s=((j%1)-.5); F=(r.uniform(420,620),r.uniform(850,1900),r.uniform(2400,2900)); s=filt(s,bp(f,F[0],5)+.7*bp(f,F[1],7)+.35*bp(f,F[2],8)); x+=s*np.clip(.5+.8*lent(L,.7,rng=r),0,2)*r.uniform(.4,1)
    x=x/x.std()+1.1*b_(L,lambda f:bp(f,1300,.5),r)*(1+.25*lent(L,1.5,rng=r)); cl=grains(L,240,lambda f:bp(f,1700,1.1),r,.004)*6; boucle('foule',x+cl,.10); d=4.2; n=int(d*SR); u=np.arange(n)/SR; coup('ovation',(x[:n]/x.std()+cl[:n]*1.6)*np.minimum(u/.5,1)*np.exp(-np.clip(u-1.8,0,None)/.9),.8)
def interface():
    t=T(.09); coup('clic',np.sin(PI2*1650*t)*np.exp(-t/.009)*.7+np.sin(PI2*3300*t)*np.exp(-t/.005)*.25,.34); r=rng_('page'); t=T(.30); L=len(t); coup('page',b_(L,lambda f:bp(f,1500,.6),r)*np.sin(np.pi*np.clip(t/.26,0,1))**2,.22)
    def notes(N,d,dec=.35,br=(1,.35,.14,.05),gain=1.0): # cloches douces
        x=np.zeros(int(d*SR)); 
        for a,f,g in N: i=int(a*SR); u=np.arange(len(x)-i)/SR; x[i:]+=sum(b*np.sin(PI2*f*(k+1)*(1+.0008*k*k)*u)*np.exp(-u/dec*(1+.8*k)) for k,b in enumerate(br))*np.minimum(u/.004,1)*g
        return x*gain
    coup('ok',reverb(notes([(0,784,1),(.075,1175,1)],.8,.22),.8,.18),.42); coup('refus',notes([(0,233,1),(.11,208,1)],.42,.12,(1,.6,.4,.25)),.4); coup('notif',reverb(notes([(0,1047,.8),(.09,1568,.8)],1.0,.28),.9,.22),.36); coup('credit',reverb(notes([(0,1319,.7),(.055,1760,.8),(.11,2093,.8),(.165,2637,.7)],.9,.20),.7,.2),.36)
    t=T(.34); e=np.minimum(t/.004,1)*np.where(t<.22,1,np.exp(-(t-.22)/.03)); coup('bip',(np.sin(PI2*660*t)+.25*np.sin(PI2*1320*t))*e,.5); t=T(.95); e=np.minimum(t/.004,1)*np.where(t<.6,1,np.exp(-(t-.6)/.09)); coup('depart',(np.sin(PI2*1320*t)+.35*np.sin(PI2*1980*t)+.2*np.sin(PI2*2640*t))*e,.55); coup('porte_ok',reverb(notes([(0,988,.8),(.06,1319,.9),(.12,1976,.6)],.9,.26),1.0,.25),.42); t=T(.35); r=rng_('spot'); coup('spot',np.sin(PI2*92*t)*np.exp(-t/.05)+.8*b_(len(t),lambda f:bp(f,1700,.8),r)*np.exp(-t/.012)+.12*np.sin(PI2*100*t)*np.exp(-t/.15),.6)
    N=lambda s: 440*2**((s-69)/12); V=[(0,62,.8),(.14,66,.8),(.28,69,.85),(.42,74,1),(.42,66,.6),(.42,69,.6),(.80,78,.9),(.80,74,.6),(1.05,81,1),(1.05,74,.7),(1.05,69,.7),(1.05,62,.7)]
    br=lambda f,d,g: (lambda u:np.tanh(1.6*sum(np.sin(PI2*f*k*u+.3*np.sin(PI2*5.2*u))/k*np.minimum(u/.05*(1.0/k**.3),1) for k in range(1,9)))*np.minimum(u/.02,1)*np.exp(-np.clip(u-d*.7,0,None)/.18)*g)(T(d))
    def cuivre(V,D):
        x=np.zeros(int(D*SR))
        for a,s,g in V: y=br(N(s),1.4 if a>1 else .34,g*.30); i=int(a*SR); n=min(len(y),len(x)-i); x[i:i+n]+=y[:n]
        return x
    coup('victoire',reverb(filt(cuivre(V,2.8),lp(fr(int(2.8*SR)),3600,1))+notes([(a,N(s+12),g*.25) for a,s,g in V],2.8,.5),1.8,.34),.75); V2=[(0,62,.7),(.20,69,.8),(.40,67,.7),(.40,62,.5),(.80,66,.9),(.80,62,.6),(.80,57,.6)]; coup('fin',reverb(filt(cuivre(V2,2.0),lp(fr(int(2.0*SR)),2600,1)),1.5,.32),.62)
    r=rng_('invoc'); d=2.35; t=T(d); L=len(t); u=t/d; ph=np.cumsum(90*2**(u*3.2))/SR; x=(np.sin(PI2*ph)+.5*np.sin(PI2*ph*1.5)+.4*np.sin(PI2*ph*2.01))*u**2*.5+b_(L,lambda f:bp(f,2600,.5),r)*u**3*.8+notes([(k*.13,N(74+[0,4,7,11,14][k%5]+12*(k//10)),.12+.02*k) for k in range(17)],d,.3)*.8; coup('invocation',x*np.where(u>.985,(1-u)/.015,1),.62)
    d=3.2; t=T(d); L=len(t); x=np.sin(PI2*np.cumsum(38+70*np.exp(-t/.09))/SR)*np.exp(-t/.75)*1.6+b_(L,lambda f:bp(f,700,.35),r)*np.exp(-t/.16)*1.1+b_(L,lambda f:bp(f,5200,.6),r)*np.exp(-t/.55)*.35+notes([(0,N(s),.22) for s in (62,69,74,78,81,86)],d,1.1); coup('impact',reverb(np.tanh(x),2.4,.35,rng=r)[:int(3.8*SR)],.92)
    for k,(S,g) in enumerate((((74,78,81),.5),((74,78,81,85,88),.7),((74,78,81,86,90,93,98),1.0))): coup(f'revele{k+3}',reverb(notes([(.05*i,N(s),.6) for i,s in enumerate(S)]+[(.05*i+.5,N(s+12),.25) for i,s in enumerate(S)],2.2,.7),2.2,.4),.4+.14*k)
def souffles():
    r=rng_('passage'); d=.75; t=T(d); L=len(t); x=0
    for k,(q,g) in enumerate(((1500,1.0),(700,.9),(320,.7))): a=b_(L,lambda f:bp(f,q*1.25,.8),r); b=b_(L,lambda f:bp(f,q*.72,.8),r); w=1/(1+np.exp(-(t-.20)/.03)); x=x+(a*(1-w)+b*w)*g
    coup('passage',x*np.where(t<.20,np.exp((t-.20)/.055),np.exp(-(t-.20)/.15)),.8)
    t=T(.5); coup('etoile',sum(np.sin(PI2*f*t)*np.exp(-t/dd)*g for f,dd,g in ((1568,.12,.7),(2349,.09,.4),(3136,.07,.25),(4699,.04,.12)))+np.sin(PI2*(120*t+1.2*(1-np.exp(-t*60))))*np.exp(-t/.05)*.8,.6)
    r=rng_('comete'); d=2.2; t=T(d); L=len(t); u=t/d; x=b_(L,lambda f:bp(f,900,.5),r)*u**2.2+b_(L,lambda f:bp(f,3600,.6),r)*u**4*1.1+sum(np.sin(PI2*np.cumsum(f*(1+.5*u*u))/SR)*u**2*.12 for f in (880,1318,1760)); coup('comete',reverb(x*np.where(u>.97,(1-u)/.03,1),1.6,.3,rng=r)[:int(3.0*SR)],.7)
def engins(): # python tools/son/effets.py engins : pas du marcheur, allumage des réacteurs, rayon de la soucoupe
    r=rng_('pas_lourd'); d=1.3; t=T(d); L=len(t); x=np.sin(PI2*np.cumsum(34+58*np.exp(-t/.035))/SR)*np.exp(-t/.20)*1.5+b_(L,lambda f:bp(f,240,.5),r)*np.exp(-t/.07)*.8+modes(d,(212,347,561,905,1420),(.22,.18,.13,.09,.06),(.30,.26,.20,.12,.07),r)+grains(L,900,lambda f:bp(f,1300,.6),r)*np.exp(-t/.16)*2.2
    u=np.maximum(t-.30,0); x=x+b_(L,lambda f:bp(f,2600,.7),r)*np.minimum(u/.05,1)*np.exp(-u/.22)*.13; coup('pas_lourd',reverb(np.tanh(x*.9),.7,.16,rng=r)[:int(1.5*SR)],.92)
    r=rng_('allumage'); d=1.5; t=T(d); L=len(t); w=np.minimum(t/.10,1)*np.exp(-np.maximum(t-.10,0)/.42); x=(b_(L,lambda f:bp(f,210,.45),r)*1.1+b_(L,lambda f:bp(f,1100,.5),r)*.6)*w+np.sin(PI2*np.cumsum(60+50*np.exp(-t/.12))/SR)*np.exp(-t/.22)*.9+np.sin(PI2*np.cumsum(500+1700*(1-np.exp(-t/.5)))/SR)*w*.10; coup('allumage',np.tanh(x*.8),.85)
    r=rng_('rayon'); d=1.8; t=T(d); L=len(t); w=np.minimum(t/.25,1)*np.exp(-np.maximum(t-.5,0)/.5); x=sum(a*np.sin(PI2*np.cumsum(f*(1+.5*(1-np.exp(-t/.35)))*(1+.012*np.sin(PI2*7*t+k)))/SR) for k,(f,a) in enumerate(((110,.9),(166,.6),(331,.4),(497,.25),(993,.12))))*w+b_(L,lambda f:bp(f,2400,1.2),r)*w*.10; coup('rayon',reverb(x,1.2,.28,rng=r)[:int(2.2*SR)],.7)
if __name__=='__main__':
    if len(sys.argv)>1: [globals()[k]() for k in sys.argv[1:]]; raise SystemExit
    with ProcessPoolExecutor(8) as p:
        for q in [p.submit(f) for f in (pneus,vents,chocs,mecanique,pas,meteo,nature,foule,interface,souffles,engins)]: q.result()
    import glob; F=[f for f in glob.glob(OUT+'*.wav') if 'mot_' not in f]; print(len(F),'sons',sum(os.path.getsize(f) for f in F)//1024,'Ko bruts')
