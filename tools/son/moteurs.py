# Moteurs : chaque explosion est placée au bon angle de vilebrequin, puis passe dans l'échappement. python tools/son/moteurs.py [types]
import sys, zlib; from base import *; from multiprocessing import Pool
CR=[0,1,1,0,1,0,0,1] # V8 à vilebrequin en croix : rangées en ordre irrégulier (grondement)
# type : cylindres, angles (deg) ou None, rangées, régimes des couches, échappement (retour ms, r), coupe, formants, mordant, bruit, autres
M={
 'v8': dict(n=8,b=CR,rpm=(900,2400,4600,7000),t=(6.6,7.5),r=.42,fc=2600,fo=((95,2,2.2),(210,2,1.5),(430,2.5,1.0),(1250,2,.55),(2600,1.6,.25)),sat=2.2,br=.13,g=(1,.72)),
 'v12': dict(n=12,b=[0,1]*6,rpm=(1000,2900,5400,8400),t=(3.9,4.1),r=.46,fc=5200,fo=((180,2,1.0),(420,2.2,1.2),(880,2.4,1.2),(1900,2.2,.95),(3800,2,.5)),sat=2.4,br=.12,g=(1,.9)),
 'v6': dict(n=6,b=[0,1]*3,rpm=(900,2600,4800,7200),t=(5.2,5.6),r=.42,fc=3600,fo=((130,2,1.7),(300,2,1.4),(640,2.2,1.1),(1600,2,.6),(3000,2,.3)),sat=2.0,br=.13,g=(1,.8),tb=.10),
 'f1': dict(n=10,b=[0,1]*5,rpm=(4500,8500,12800,17000),t=(1.4,1.45),r=.42,fc=9500,fo=((420,2,.45),(1000,2.2,.8),(1900,2.2,1.3),(3600,2,1.5),(6200,1.8,1.2)),sat=3.6,br=.15,g=(1,.97)),
 'turbo': dict(n=4,b=[0,1,0,1],rpm=(1000,2700,4700,7200),t=(6.0,9.2),r=.40,fc=3000,fo=((100,2,2.0),(240,2,1.6),(520,2.2,1.1),(1300,2,.6),(2700,2,.3)),sat=2.6,br=.17,g=(1,.66),tb=.22),
 'l4': dict(n=4,b=[0,0,0,0],rpm=(850,2500,4500,6800),t=(5.0,5.0),r=.36,fc=2700,fo=((120,2,1.5),(290,2,1.3),(600,2.2,.9),(1400,2,.5),(2800,2,.25)),sat=1.6,br=.14,g=(1,1)),
 'moto': dict(n=4,b=[0,0,0,0],rpm=(1400,4300,8200,12600),t=(3.1,3.1),r=.46,fc=5600,fo=((190,2,1.1),(480,2.2,1.3),(1050,2.4,1.2),(2300,2.2,.9),(4400,2,.5)),sat=2.8,br=.16,g=(1,1)),
 'cross': dict(n=1,b=[0],rpm=(1700,3800,6200,9200),t=(4.4,4.4),r=.52,fc=3800,fo=((110,1.6,2.0),(260,2,1.6),(620,2.2,1.2),(1500,2,.8),(3100,2,.4)),sat=3.0,br=.20,g=(1,1)),
 'bicyl': dict(n=2,a=(0,315),b=[0,1],rpm=(900,2100,3600,5800),t=(6.8,7.6),r=.44,fc=2500,fo=((80,1.6,2.6),(180,2,1.9),(400,2.2,1.0),(1100,2,.55),(2400,2,.25)),sat=2.6,br=.15,g=(1,.85)),
 'scoot': dict(n=1,deux=1,rpm=(1900,3800,5600,7600),b=[0],t=(3.0,3.0),r=.55,fc=3200,fo=((230,2.5,1.4),(560,3,1.5),(1250,2.5,.9),(2500,2,.4)),sat=2.0,br=.16,g=(1,1)),
 'kart': dict(n=1,deux=1,rpm=(3000,6500,10000,13800),b=[0],t=(2.0,2.0),r=.58,fc=5600,fo=((330,2.5,1.2),(820,3,1.6),(1800,2.6,1.3),(3600,2,.7)),sat=3.2,br=.18,g=(1,1)),
 'diesel': dict(n=4,b=[0,0,0,0],rpm=(780,1600,2600,3900),t=(8.0,8.0),r=.34,fc=1300,fo=((85,1.8,2.2),(190,2,1.5),(420,2,.8),(900,2,.4)),sat=1.8,br=.12,g=(1,1),cog=.42),
 'marche': dict(n=3,b=[0,0,0],rpm=(520,850,1250,1750),t=(9.0,9.0),r=.36,fc=1200,fo=((70,1.8,2.4),(160,2,1.6),(380,2,.9),(850,2,.4)),sat=1.9,br=.13,g=(1,1),cog=.30,tb=.16), # marcheur : gros diesel lent et pompe hydraulique
 'bateau': dict(n=8,b=CR,rpm=(750,1700,3000,4600),t=(9.0,10.0),r=.40,fc=1500,fo=((80,1.8,2.6),(170,2,1.8),(360,2,1.0),(800,2,.4)),sat=2.0,br=.15,g=(1,.7),glou=.38),
 'offshore': dict(n=12,b=[0,1]*6,rpm=(900,2300,4200,6600),t=(5.6,6.0),r=.46,fc=3400,fo=((110,1.8,2.2),(260,2,1.6),(600,2.2,1.2),(1500,2,.7),(2900,2,.35)),sat=2.8,br=.17,g=(1,.8),duo=1),
 'jetski': dict(n=3,b=[0,0,0],rpm=(1500,3300,5500,7900),t=(4.6,4.6),r=.42,fc=2600,fo=((130,2,1.8),(310,2,1.4),(700,2,1.0),(1600,2,.5)),sat=2.2,br=.2,g=(1,1),glou=.30),
 'helice': dict(n=6,b=[0,1]*3,rpm=(850,1500,2200,2900),t=(3.4,3.8),r=.36,fc=2300,fo=((90,1.8,1.6),(230,2,1.5),(520,2,1.1),(1300,2,.6)),sat=2.2,br=.12,g=(1,.8),pale=1.1),
}
def boucle(k,rpm,charge,rng,dk=0):
    c=2 if M[k].get('deux') else 4; m=M[k]; n=m['n']; tc=(60 if c==2 else 120)/rpm; K=max(2,int(round(1.25/tc)))+dk; L=int(round(1.25*SR/2)*2) if dk or m.get('duo') else int(round(K*tc*SR/2)*2); f=fr(L); E=[np.zeros(L),np.zeros(L)]; cog=np.zeros(L); enve=np.zeros(L)
    ang=m.get('a') or [i*720/n for i in range(n)]; cyl=1+rng.normal(size=n)*(.10 if n>2 else .05); col=rng.uniform(-.045,.045,n)*tc/n*(1 if n>2 else 0); jt=.004 if charge else .010; ja=.07 if charge else .20
    for q in range(K):
        for i in range(n):
            t=(q+ang[i]/720+rng.normal()*jt/max(n,2)*2)/K*L+col[i]*SR;  a=cyl[i]*(1+rng.normal()*ja); a=a if charge or rng.random()>.06 else a*2.4; j=int(np.floor(t)); u=t-j; b=E[m['b'][i]]; b[j%L]+=a*(1-u); b[(j+1)%L]+=a*u; enve[j%L]+=1
            if m.get('cog'): cog[j%L]+=1+rng.normal()*.35
    d=(.0010 if charge else .0019)*min(1.0,(2600/rpm)**.45); P=1/((1+1j*PI2*f*d)*(1+1j*PI2*f*(.00009 if charge else .00030)))*(1j*f/(1j*f+35)) # impulsion d'échappement : front raide puis détente
    x=0
    for b in (0,1):
        X=np.fft.rfft(E[b])*P*m['g'][b]; tb=m['t'][b]*1e-3; X=X/(1+m['r']*np.exp(-1j*PI2*f*tb)*lp(f,2400,1)); x=x+np.exp(-1j*PI2*f*b*min(.0011,.06*tc/n))*X
    H=lp(f,m['fc']*(1.0 if charge else .50)*(.75+.5*rpm/m['rpm'][3]),2)*.35
    for fc,q,g in m['fo']: H=H+reso(f,fc,q)*g*lp(f,m['fc']*(1.5 if charge else .8),1)
    x=np.fft.irfft(x*H,L); x/=x.std()+1e-9; s=m['sat']*(1.0 if charge else .45); x=np.tanh((x+.25)*s*.55)/np.tanh(s*.9); x-=x.mean()
    en=np.fft.irfft(np.fft.rfft(enve)*1/(1+1j*PI2*f*.003),L); en=en/(en.max()+1e-9); br=m['br']*(1 if charge else .55); x=x+br*bruit(L,lambda f:bp(f,900+rpm*.18,.6)*lp(f,6000,1),rng=rng)*(.35+.9*en)
    x=x+.035*br/.13*bruit(L,lambda f:bp(f,3800,.8),rng=rng)*(.5+en) # distribution
    nt=int(round(L/SR*rpm/60)); t=np.arange(L)/L; x=x+.018*np.sin(PI2*nt*9*t)*(1+.3*np.sin(PI2*nt*t))+.010*np.sin(PI2*nt*14*t+1)
    if m.get('cog'): kn=np.fft.irfft(np.fft.rfft(cog)*(reso(f,1750,6)+.7*reso(f,2900,7)+.5*reso(f,1050,5)),L); x=x+kn/(kn.std()+1e-9)*m['cog']*(1.0 if charge else .7)
    if m.get('glou'): x=x*(1+m['glou']*np.clip(lent(L,14,rng=rng),-1.6,1.6))+.10*bruit(L,lambda f:bp(f,420,.9),rng=rng)*np.clip(lent(L,20,rng=rng),0,2)
    if m.get('pale'):
        fb=int(round(rpm/60*2*L/SR)); t=np.arange(L)/L; y=sum(np.sin(PI2*fb*h*t+h*.7)/h**.75 for h in range(1,15)); y=y/y.std()*(1+.12*np.sin(PI2*nt*t)); x=x*.62+y*m['pale']*.55+.13*bruit(L,lambda f:bp(f,700,.5),rng=rng)*(.4+.8*np.clip(y/2,0,1))
    if m.get('tb'): w=max(1,int(round(L/SR*(1500+rpm*.62)))); t=np.arange(L)/L; x=x+(m['tb']*.30 if charge else .015)*np.sin(PI2*w*t+.5*np.sin(PI2*3*t))*(1+.2*lent(L,9,rng=rng))
    return x
def couche(a):
    k,i,charge=a; rng=np.random.default_rng(zlib.crc32(f'{k}{i}'.encode())%9999+int(charge)); rpm=M[k]['rpm'][i]; x=boucle(k,rpm,charge,rng)
    if M[k].get('duo'): x=x+.9*boucle(k,rpm,charge,rng,1)
    ecrire(f'mot_{k}_{"c" if charge else "l"}{i}',niveau(x,.17 if charge else .13),True)
def elec():
    for i,fb in enumerate((38,95,190,330)):
        L=int(1.25*SR); t=np.arange(L)/L; x=np.zeros(L); rng=np.random.default_rng(5+i)
        for h,a in ((1,.55),(2,.35),(4,.30),(6,.5),(8,.32),(12,.42),(16,.14),(24,.22),(36,.10)): f0=int(round(fb*h*1.25)); x+=a*np.sin(PI2*f0*t+rng.random()*6.28+.25*np.sin(PI2*(2+h%3)*t))/(1+(fb*h/3800)**2)
        x+=.10*bruit(L,lambda f:bp(f,fb*12,2.5),rng=rng)+.05*bruit(L,lambda f:bp(f,5200,1.2),rng=rng); ecrire(f'mot_elec_c{i}',niveau(x,.13),True); f=fr(L); ecrire(f'mot_elec_l{i}',niveau(filt(x,lp(f,900+fb*4,1)),.10),True)
def souffle(): # réacteurs, hélicoptères
    rng=np.random.default_rng(3)
    for i,(fc,w,g) in enumerate(((420,1500,.30),(650,2300,.25),(900,3100,.18),(1050,3700,.12))):
        L=2*SR; t=np.arange(L)/L; b=bruit(L,lambda f:rose(f)*lp(f,fc*2.4,1)*hp(f,45,1),rng=rng)*(1+.16*lent(L,24,rng=rng)); s=sum(a*np.sin(PI2*int(w*2*m)*t+.8*np.sin(PI2*(3+m)*t)) for m,a in ((1,1),(1.333,.5),(2.02,.45),(3.1,.2))); r=bruit(L,lambda f:bp(f,85,.7),rng=rng)*(1+.35*lent(L,30,rng=rng)); x=b*.8+g*s*.6+r*(.25+.28*i); ecrire(f'mot_jet_c{i}',niveau(x,.17),True); ecrire(f'mot_jet_l{i}',niveau(b*.4+g*s*.8,.10),True)
        # turbine de moto volante : bourdonnement porté, sifflement, souffle
        fb=(62,92,130,175)[i]; h=sum(np.sin(PI2*int(fb*2*k)*t+k*k*.4+.5*np.sin(PI2*(1+k%3)*t))/k**.85 for k in range(1,14)); s2=sum(a*np.sin(PI2*int(fb*2*q)*t) for q,a in ((9.02,.6),(12.03,.5),(18.1,.35),(27.2,.18))); x=h*.38+s2*.42+b*.42; ecrire(f'mot_reac_c{i}',niveau(x,.15),True); ecrire(f'mot_reac_l{i}',niveau(h*.4+s2*.3+b*.15,.10),True)
    for i,fb in enumerate((9,12,15,17)): # pales
        L=2*SR; t=np.arange(L)/L; f=fr(L); e=np.zeros(L); P=fb*2
        for k in range(P): e[int((k+rng.normal()*.004)*L/P)%L]+=1+rng.normal()*.06
        E=np.fft.rfft(e); w=np.fft.irfft(E/(1+1j*PI2*f*.004)**2*(1j*f/(1j*f+22)),L); w/=w.std(); ev=np.fft.irfft(E/(1+1j*PI2*f*.016),L); ev/=ev.max(); so=bruit(L,lambda f:bp(f,340,.6)*lp(f,1800,1),rng=rng)*ev; tu=sum(a*np.sin(PI2*int(q*2*(.7+.1*i))*t) for q,a in ((2150,.5),(3270,.4),(4310,.25))); x=np.tanh(w*.9)+so*.75+tu*.10+.10*bruit(L,lambda f:bp(f,2600,.5),rng=rng); ecrire(f'mot_heli_c{i}',niveau(x,.17),True); ecrire(f'mot_heli_l{i}',niveau(w*.4+so*.6+tu*.12,.12),True)
def ovni(): # soucoupe : accord grave qui ondule, chant métallique qui tourne avec la couronne
    for i,fb in enumerate((49,65,87,116)):
        L=2*SR; t=np.arange(L)/L; rng=np.random.default_rng(40+i); x=0; tr=5+2*i
        for h,a in ((1,1.0),(1.5,.55),(2,.6),(3,.34),(4.02,.22),(6.03,.16),(9.05,.07)): q=int(round(fb*h*2)); x=x+a*(np.sin(PI2*q*t+.35*np.sin(PI2*3*t+h))+.7*np.sin(PI2*(q+2)*t+h))
        c=sum(a*np.sin(PI2*int(fb*2*m)*t+1.6*np.sin(PI2*tr*t+m)) for m,a in ((11.1,.30),(14.7,.20),(19.3,.12))); x=np.tanh(x*.45)*(1+.16*np.sin(PI2*tr*t))+c*.35*(1+.6*np.sin(PI2*tr*t+1))+.10*bruit(L,lambda f:bp(f,fb*22,1.6),rng=rng); f=fr(L); ecrire(f'mot_ovni_c{i}',niveau(x,.13),True)
        if i: ecrire(f'mot_ovni_l{i}',niveau(filt(x,lp(f,700+fb*4,1)),.10),True)
if __name__=='__main__':
    ids=sys.argv[1:] or list(M); 
    with Pool(8) as p: p.map(couche,[(k,i,c) for k in ids if k in M for i in range(4) for c in (True,False) if c or i>0])
    if len(sys.argv)<2: elec(); souffle()
    if len(sys.argv)<2 or 'ovni' in ids: ovni()
    import json; json.dump({**{k:list(m['rpm']) for k,m in M.items()},'elec':[38,95,190,330],'jet':[1,1.45,2.0,2.6],'reac':[62,92,130,175],'heli':[9,12,15,17],'ovni':[49,65,87,116]},open(OUT+'moteurs.json','w'))
    import glob; F=glob.glob(OUT+'mot_*.wav'); print(len(F),'boucles',sum(os.path.getsize(f) for f in F)//1024,'Ko bruts')
