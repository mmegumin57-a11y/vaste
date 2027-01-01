# Moteurs à partir de vrais enregistrements CC0 (BigSoundBank, voir LICENSE_CC0.txt) : le régime est suivi dans l'enregistrement,
# des cycles réels sont découpés puis recollés en boucles à régime fixe. Montées de régime → couches « c » (gaz), descentes → « l » (retenue).
# Là où l'enregistrement ne monte pas assez haut, le moteur calculé (moteurs.py) prend le relais avec le timbre du vrai.
# À lancer APRÈS moteurs.py : python tools/son/reels.py [types]   (demande : pip install soundfile)
import sys, os, urllib.request, zlib; from base import *; from multiprocessing import Pool
ICI=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','build','sons_libres')
# type : ralenti (fichier, début, fin, régime réel) ; sources (fichier, début, fin, fréquence mini, maxi, départ, périodes par cycle de deux tours)
V={
 'v8':     dict(r=('0534',14,22,1080),s=[('0534',1.6,12.5,28,75,None,4)]), # AC Cobra 427
 'v12':    dict(r=None,s=[('0600',.1,3.1,90,300,110,6)]), # Aston Martin
 'bicyl':  dict(r=('0884',8,28,1125),s=[('0884',31.6,37.2,13,40,17,1)]), # Ducati
 'cross':  dict(r=('0712',28.5,32,1560),s=[('0712',2.4,30,12,45,13,1)]), # quad monocylindre
 'scoot':  dict(r=None,s=[('0603',.3,6.3,60,150,None,1)]), # 75 cm3 deux temps
 'diesel': dict(r=('1145',4,32,830),s=[('1146',2,33,24,85,28,4),('1147',1.2,18,24,130,28,4)]), # Iveco 3 litres
 'l4':     dict(r=('0675',41.5,46,1080),s=[('0675',4,44,32,80,36,4)]), # voiture au pot percé
 'marche': dict(r=None,s=[('2147',2,36,26,32,29,2)]), # pelleteuse
 'helice': dict(r=None,s=[('2478',3.5,9.5,60,110,None,4)]), # avion à hélice
 # Sans enregistrement à eux : la matière d'un vrai moteur proche, ramenée à leur nombre d'explosions, avec le timbre calculé (gr = part du timbre d'origine)
 'v6':     dict(r=None,s=[('0600',.1,3.1,90,300,110,6)],gr=.25),
 'f1':     dict(r=None,s=[('0600',.1,3.1,90,300,110,5)],gr=.20),
 'moto':   dict(r=None,s=[('0600',.1,3.1,90,300,110,4)],gr=.20),
 'turbo':  dict(r=None,s=[('0675',4,44,32,80,36,4)],gr=.35),
 'jetski': dict(r=None,s=[('0675',4,44,32,80,36,3)],gr=.25),
 'kart':   dict(r=None,s=[('0603',.3,6.3,60,150,None,1)],gr=.35),
 'bateau': dict(r=None,s=[('0534',1.6,12.5,28,75,None,4)],gr=.35),
 'offshore': dict(r=None,s=[('0534',1.6,12.5,28,75,None,4)],gr=.35),
}
def lire(n):
    import io, soundfile as sf; p=os.path.join(ICI,n+'.ogg')
    if not os.path.exists(p): os.makedirs(ICI,exist_ok=True); q=urllib.request.Request(f'https://bigsoundbank.com/UPLOAD/ogg/{n}.ogg',headers={'User-Agent':'Mozilla/5.0'}); open(p,'wb').write(urllib.request.urlopen(q,timeout=90).read())
    x,sr=sf.read(p); x=x if x.ndim==1 else x.mean(1); X=np.fft.rfft(x); m=int(len(x)*SR/sr); Y=np.zeros(m//2+1,complex); k=min(len(X),len(Y)); Y[:k]=X[:k]; return np.fft.irfft(Y,m)*m/len(x)
def suivre(x,lo,hi,dep,win=6144,hop=320,nh=8): # crête harmonique la plus continue
    N=32768; n=(len(x)-win)//hop; w=np.hanning(win); c=np.arange(np.log2(lo),np.log2(hi),1/96); f=2**c; b=N/SR; E=np.zeros((n,len(c)))
    for t in range(n):
        S=np.log(np.abs(np.fft.rfft(x[t*hop:t*hop+win]*w,N))+1e-2); E[t]=sum((S[(f*h*b).astype(int)]-.5*S[(f*(h-.5)*b).astype(int)]-.5*S[(f*(h+.5)*b).astype(int)])/h**.35 for h in range(1,nh+1))
    D=E[0]-(80*np.abs(c-np.log2(dep)) if dep else 0); B=np.zeros(E.shape,int); J=5; pen=.18*np.abs(np.arange(-J,J+1))**1.4
    for t in range(1,n): P=np.pad(D,J,constant_values=-1e9); M=np.stack([P[j:j+len(c)]-pen[j] for j in range(2*J+1)]); a=M.argmax(0); B[t]=np.arange(len(c))+a-J; D=M.max(0)+E[t]
    p=np.zeros(n,int); p[-1]=D.argmax()
    for t in range(n-1,0,-1): p[t-1]=np.clip(B[t][p[t]],0,len(c)-1)
    g=np.exp(-.5*(np.arange(-8,9)/3.5)**2); g/=g.sum(); return (np.arange(n)*hop+win/2),2**np.convolve(np.pad(c[p],8,mode='edge'),g,'valid')
def source(s,tours): # enregistrement déroulé : position (échantillons) pour chaque cycle
    n,a,b,lo,hi,dep,ppc=s; x=lire(n)[int(a*SR):int(b*SR)]; t,f=suivre(x,lo,hi,dep); i=np.arange(len(x)); F=np.interp(i,t,f)/ppc; ph=np.cumsum(F)/SR; r=F*60*tours; pe=np.gradient(np.convolve(np.pad(np.log(r),1600,mode='edge'),np.ones(3201)/3201,'valid'))*SR
    X=np.fft.rfft(x); y=np.fft.irfft(np.concatenate([X,np.zeros(len(x)-len(X)+1)]),2*len(x))*2; return dict(x=y,h=filt(y,hp(fr(len(y),2*SR),700,3)),ph=ph,r=r,pe=pe,n=len(x))
def env3(x,larg=.17): # enveloppe du timbre, tiers d'octave
    P=np.abs(np.fft.rfft(x))**2; f=fr(len(x)); g=np.geomspace(35,15000,90); return g,np.array([np.log(P[(f>c*(1-larg))&(f<c*(1+larg))].mean()+1e-9)/2 for c in g])
def teinte(x,g,e): return filt(x,np.exp(np.interp(fr(len(x)),g,np.clip(e,-3.2,2.6)))) # retouche le timbre
def boucle_reelle(S,rpm,charge,tours,L,K,rng):
    G=L//9; R=int(.07*SR); y=np.zeros(L+R); pris=[]; hd=None
    def grain(s,p0,m,k='x'): q=np.interp(p0+np.arange(m)*K/L,s['ph'],np.arange(s['n'])); return np.interp(q*2,np.arange(2*s['n']),s[k])
    def egal(s,p0,m): # même brillance d'un morceau à l'autre, suivie toutes les 60 ms
        h=grain(s,p0,m,'h'); b=grain(s,p0,m)-h; w=np.hanning(int(.06*SR)); w/=w.sum(); n=len(w)//2; e=lambda v:np.sqrt(np.convolve(np.pad(v*v,n,mode='reflect'),w,'same')[n:n+m])+1e-9; eb=e(b); eh=e(h); return b*(b.std()/eb)**.5+h*np.clip(cible*b.std()/eh,.25,4)**.85
    C=[]
    for u,s in enumerate(S):
        for i in range(int(.05*SR),s['n']-int(.05*SR),400):
            fin=s['ph'][i]+(G+R+9)*K/L+1.2
            if fin<s['ph'][-1]: j=min(i+int(.15*SR),s['n']-1); p=s['pe'][j]; C.append((abs(np.log(s['r'][j]/rpm))*5+(0 if (p>.15 if charge else p<-.10) else (.5 if abs(p)<.15 else 1.3)),u,i))
    C.sort(); C=C[:max(60,len(C)//12)]; z=[]
    for co,u,i in C[::max(1,len(C)//40)]: h=grain(S[u],S[u]['ph'][i],G,'h'); z.append(h.std()/((grain(S[u],S[u]['ph'][i],G)-h).std()+1e-9))
    cible=float(np.percentile(z,60))
    for j in range(9):
        o=j*G; H=G if j<8 else L-o; best=None; ess=[C[k] for k in rng.choice(len(C),min(26,len(C)),replace=False)]
        for co,u,i in ess:
            s=S[u]; co+=sum(.9 for a,b in pris if a==u and abs(b-i)<.2*SR); m=H+R
            if j==0: sc=-co; de=0
            else:
                w=grain(s,s['ph'][i],R+int(L/K)); te=y[o:o+R]; X=np.fft.rfft(w,2*len(w)); Y=np.fft.rfft(te,2*len(w)); cc=np.fft.irfft(X*np.conj(Y),2*len(w))[:len(w)-R+1]; en=np.sqrt(np.maximum(np.cumsum(np.pad(w**2,(1,0)))[R:]-np.cumsum(np.pad(w**2,(1,0)))[:len(w)-R+1],1e-9)); cc=cc/en/np.sqrt((te**2).sum()+1e-9); de=int(cc.argmax()); sc=cc[de]*2-co
            if j==8: v=grain(s,s['ph'][i]+de*K/L,m)[-R:]; sc+=2*(v*hd).sum()/np.sqrt((v**2).sum()*(hd**2).sum()+1e-9)
            if best is None or sc>best[0]: best=(sc,u,i,de)
        _,u,i,de=best; pris.append((u,i)); g=egal(S[u],S[u]['ph'][i]+de*K/L,H+R); g=g/(g.std()+1e-9)
        if j==0: hd=g[:R].copy(); y[:H+R]=g
        else:
            a=np.sin(np.linspace(0,np.pi/2,R))**2; c=np.corrcoef(y[o:o+R],g[:R])[0,1]; n=np.sqrt(np.maximum(a*a+(1-a)**2+2*max(c,0)*a*(1-a),.3)); y[o:o+R]=(y[o:o+R]*(1-a)+g[:R]*a)/n; y[o+R:o+H+R]=g[R:]
    a=np.sin(np.linspace(0,np.pi/2,R))**2; y[:R]=y[L:L+R]*(1-a)+y[:R]*a; return y[:L]
def ralenti(d,rpm,L): # ralenti pris tel quel, refermé en fondu là où il se ressemble le plus
    n,a,b,r0=d; x=lire(n)[int(a*SR):int(b*SR)]; x=np.interp(np.arange(0,len(x)-1,rpm/r0),np.arange(len(x)),x); R=int(.12*SR); m=len(x)-L-R; e=[]
    for i in range(0,m,160): u=x[i:i+R]; v=x[i+L:i+L+R]; e.append((u*v).sum()/np.sqrt((u*u).sum()*(v*v).sum()+1e-9)-.6*abs(np.log((x[i:i+L//2].std()+1e-9)/(x[i+L//2:i+L].std()+1e-9))))
    i=int(np.argmax(e))*160; y=x[i:i+L].copy(); w=np.linspace(0,1,R); y[:R]=x[i+L:i+L+R]*(1-w)+y[:R]*w; return y
def couche(a):
    import moteurs as mo; k,i,charge=a; m=mo.M[k]; d=V[k]; rng=np.random.default_rng(zlib.crc32(f'{k}{i}{charge}'.encode())); rpm=m['rpm'][i]; tours=1 if m.get('deux') else 2; tc=60*tours/rpm
    s=mo.boucle(k,rpm,charge,rng); K=max(2,int(round(1.25/tc))); L=len(s); rep=max(1,int(round(2.0*SR/L))); s=np.tile(s,rep); K*=rep; L*=rep; s/=s.std(); part=1.0; ec=1.0
    if i==0 and d['r']: y=ralenti(d['r'],rpm,L)
    else: S=[source(q,tours) for q in d['s']]; y=boucle_reelle(S,rpm,charge,tours,L,K,rng); haut=max(np.percentile(q['r'],97) for q in S); ec=max(rpm/haut,1.0); part=float(np.clip(1.0-(ec-1.25)/2.2,.55,1.0)) # au-delà du régime enregistré : la matière reste vraie, le timbre vient du calcul
    y=filt(y,hp(fr(L),28,2)); y/=y.std(); g,er=env3(y); _,es=env3(s); er-=er.mean(); es-=es.mean(); gr=d.get('gr',.62)*(1.0 if i==0 and d['r'] else float(np.clip(1.5-.5*ec,.35,1.0))); vis=er*gr+es*(1-gr)
    y=teinte(y,g,vis-er); s=teinte(s,g,(vis-es)*.8); y/=y.std(); s/=s.std(); z=y*np.sqrt(part)+s*np.sqrt(1-part)*.9+s*.16
    ecrire(f'mot_{k}_{"c" if charge else "l"}{i}',niveau(z,.17 if charge else .13),True); return f'{k} {"c" if charge else "l"}{i} {rpm} tr/min : {part*100:.0f} % enregistré, joint {abs(z[0]-z[-1])/z.std():.2f}'
if __name__=='__main__':
    ids=sys.argv[1:] or list(V)
    for k in ids: [lire(q[0]) for q in V[k]['s']+([V[k]['r']] if V[k]['r'] else [])]
    with Pool(6) as p:
        for l in p.imap(couche,[(k,i,c) for k in ids for i in range(4) for c in (True,False) if c or i>0]): print(l)
