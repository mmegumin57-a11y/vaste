# Musiques originales de la radio et des menus, en boucles parfaites. python tools/son/musique.py [noms]
import sys,subprocess; from base import *
SR=44100; hz=lambda s: 440*2**((s-69)/12)
class Piste:
    def __init__(s,bpm,mesures,seed): s.b=60/bpm; s.L=int(round(mesures*4*s.b*SR)); s.bus={}; s.r=np.random.default_rng(seed); s.f=np.fft.rfftfreq(s.L,1/SR)
    def poser(s,bus,t,x,g=1.,pan=0.): # t en temps ; la fin déborde sur le début
        B=s.bus.setdefault(bus,np.zeros((2,s.L))); i=int(round(t*s.b*SR)); k=(i+np.arange(len(x)))%s.L; a=(pan+1)*np.pi/4; np.add.at(B[0],k,x*g*np.cos(a)*1.414); np.add.at(B[1],k,x*g*np.sin(a)*1.414)
    def filtre(s,bus,H): s.bus[bus]=np.stack([np.fft.irfft(np.fft.rfft(c)*H(s.f),s.L) for c in s.bus[bus]])
    def reverb(s,bus,d,mix,lpf=4500,pre=.02):
        o=[]
        for c in s.bus[bus]:
            n=min(int(d*1.3*SR),s.L-1); h=np.zeros(s.L); p=int(pre*SR); h[p:p+n][:s.L-p]=s.r.normal(size=n)*np.exp(-np.arange(n)/SR*6.9/d); H=np.fft.rfft(h)*lp(s.f,lpf,1)*hp(s.f,180,1); h2=np.fft.irfft(H,s.L); H/=np.sqrt((h2**2).sum()); o.append(c*(1-mix*.35)+np.fft.irfft(np.fft.rfft(c)*H,s.L)*mix)
        s.bus[bus]=np.stack(o)
    def echo(s,bus,dt,fb,mix):
        d=int(dt*s.b*SR); X=np.fft.rfft(s.bus[bus]); z=np.exp(-1j*PI2*s.f*d/SR); H=1+mix*z*lp(s.f,3200,1)/(1-fb*z*lp(s.f,3200,1)); s.bus[bus]=np.fft.irfft(X*H,s.L)
    def pompe(s,bus,temps,prof=.7,rel=.30): # compression au rythme de la grosse caisse
        e=np.ones(s.L); n=int(rel*SR); w=1-prof*np.exp(-np.arange(n)/SR/(rel*.35))*np.minimum(1,1); 
        for t in temps: k=(int(round(t*s.b*SR))+np.arange(n))%s.L; e[k]=np.minimum(e[k],w)
        s.bus[bus]=s.bus[bus]*e
    def finir(s,nom,g,rms=.125):
        x=sum(s.bus[b]*g.get(b,1.) for b in s.bus); f=s.f; x=np.stack([np.fft.irfft(np.fft.rfft(c)*hp(f,28,2),s.L) for c in x]); w=np.fft.irfft(np.fft.rfft(x.mean(0))*hp(f,150,1),s.L); x*=rms/w.std(); x=np.tanh(x*1.05)/1.05; x=np.clip(x,-.98,.98); p=f'../../build/son/{nom}.wav'; os.makedirs('../../build/son',exist_ok=True); q=wave.open(p,'wb'); q.setnchannels(2); q.setsampwidth(2); q.setframerate(SR); q.writeframes((x.T*32700).astype('<i2').tobytes()); q.close()
        subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','3.2',OUT+nom+'.ogg'],check=True); open(OUT+nom+'.ogg.import','w',newline='\n').write(f'[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[deps]\n\nsource_file="res://assets/audio/{nom}.ogg"\n\n[params]\n\nloop=true\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n'); print(nom,f'{s.L/SR:.1f} s',os.path.getsize(OUT+nom+'.ogg')//1024,'Ko')
def adsr(n,a,d,su,r): t=np.arange(n)/SR; e=np.minimum(t/a,1)*(su+(1-su)*np.exp(-np.maximum(t-a,0)/d)); k=int(r*SR); e[-k:]*=np.linspace(1,0,k)**1.5; return e
def scie(f,n,ph=0.): # dent de scie sans repliement
    dt=f/SR; p=(ph+np.arange(n)*dt)%1; y=2*p-1; m=p<dt; q=p[m]/dt; y[m]-=q+q-q*q-1; m=p>1-dt; q=(p[m]-1)/dt; y[m]-=q*q+q+q+1; return y
def carre(f,n,ph=0.): return (scie(f,n,ph)-scie(f,n,ph+.5))*.5
def filtre(x,fc,q=.7): X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+1j*f/(fc*q*1.4)-(f/fc)**2),len(x))
def balaye(x,f0,f1,d,q=.9): n=len(x); w=np.exp(-np.arange(n)/SR/d); return filtre(x,f0,q)*w+filtre(x,f1,q)*(1-w) # ouverture puis fermeture
def nappe(notes,d,r,fc=900,voix=5,a=.9,rel=1.4): n=int((d+rel)*SR); return sum(filtre(sum(scie(hz(m)*2**(r.normal()*.07/12),n,r.random()) for _ in range(voix)),fc)*adsr(n,a,3,.8,rel) for m in notes)/voix/len(notes)**.5
def piano(m,d,v,r): n=int(d*SR); t=np.arange(n)/SR; f=hz(m); return sum((1/k**1.35)*np.sin(PI2*f*k*np.sqrt(1+.0004*k*k)*t+r.random())*np.exp(-t*(1.1+.55*k)*(f/260)**.5) for k in range(1,9))*np.minimum(t/.006,1)*v*np.minimum((d-t)/.08,1)+.05*v*r.normal(size=n)*np.exp(-t/.006)
def rhodes(m,d,v,r): n=int(d*SR); t=np.arange(n)/SR; f=hz(m); return (np.sin(PI2*f*t+v*1.5*np.exp(-t/.5)*np.sin(PI2*f*t))+.22*np.sin(PI2*f*14*t)*np.exp(-t/.05)*v)*np.exp(-t/1.5)*np.minimum(t/.004,1)*(1+.14*np.sin(PI2*4.6*t))*np.minimum((d-t)/.1,1)*v
def pince(m,d,v,fc=2600): n=int(d*SR); return balaye(scie(hz(m),n)+scie(hz(m)*1.006,n,.3),fc,320,.07)*adsr(n,.003,.16,.05,.04)*v
def basse(m,d,v,fc=520): n=int(d*SR); f=hz(m); return (np.tanh(1.5*balaye(scie(f,n)+.7*carre(f,n,.2),fc*1.9,fc*.6,.09))+.55*np.sin(PI2*f*np.arange(n)/SR))*adsr(n,.005,.25,.65,.05)*v
def kick(v=1.,f=47,cl=.35): n=int(.42*SR); t=np.arange(n)/SR; return (np.sin(PI2*(f*t+(150/28)*(1-np.exp(-t*28))))*np.exp(-t/.13)+cl*np.exp(-t/.003)*np.sin(PI2*2300*t))*v
def caisse(r,v=1.,d=.16,f=190): n=int(.5*SR); t=np.arange(n)/SR; b=r.normal(size=n); X=np.fft.rfft(b); fq=np.fft.rfftfreq(n,1/SR); b=np.fft.irfft(X*hp(fq,900,1)*lp(fq,9000,1),n); return (b*.55*np.exp(-t/d)+np.sin(PI2*(f*t+2.2*(1-np.exp(-t*50))))*np.exp(-t/.07)*.8)*v
def clap(r,v=1.): n=int(.35*SR); t=np.arange(n)/SR; b=np.fft.irfft(np.fft.rfft(r.normal(size=n))*bp(np.fft.rfftfreq(n,1/SR),1500,.8),n); e=sum(np.where(t>=q,np.exp(-(t-q)/.008),0) for q in (0,.011,.022))+np.where(t>=.03,np.exp(-(t-.03)/.09),0)*.8; return b*e*v*1.6
def charley(r,v=1.,d=.035): n=int((d*6+.02)*SR); t=np.arange(n)/SR; b=np.fft.irfft(np.fft.rfft(r.normal(size=n))*hp(np.fft.rfftfreq(n,1/SR),7500,2),n); return b*np.exp(-t/d)*v
def tambour(r,v=1.,f=58): n=int(1.6*SR); t=np.arange(n)/SR; b=np.fft.irfft(np.fft.rfft(r.normal(size=n))*bp(np.fft.rfftfreq(n,1/SR),420,.6),n); return (np.sin(PI2*(f*t+1.6*(1-np.exp(-t*22))))*np.exp(-t/.34)+b*np.exp(-t/.045)*.8)*v
def cordes(m,d,v,r,court=False):
    n=int((d+(.10 if court else .5))*SR); t=np.arange(n)/SR; x=sum(scie(hz(m)*2**(r.normal()*.10/12),n,r.random()) for _ in range(6))/6*(1+.0*t); X=np.fft.rfft(x); f=np.fft.rfftfreq(n,1/SR); H=lp(f,2600 if court else 2100,1)*(.4+bp(f,460,1.5)+.8*bp(f,1150,1.6)+.5*bp(f,2500,1.8)); return np.fft.irfft(X*H,n)*(adsr(n,.02,.12,.25,.09) if court else adsr(n,.28,2,.85,.45))*v
def cor(m,d,v): n=int((d+.4)*SR); t=np.arange(n)/SR; vib=1+.0030*np.sin(PI2*5*t)*np.minimum(t,1); ph=np.cumsum(hz(m)*vib)/SR; br=np.minimum(t/.22,1); x=sum(np.sin(PI2*k*ph)/k**1.15*br**(.4*k) for k in range(1,12)); return x*adsr(n,.10,2,.85,.35)*v
def brume():
    P=Piste(72,16,1); r=P.r; A=[(38,(62,66,69,73,76)),(35,(62,66,69,71,73)),(31,(59,62,66,69,74)),(33,(62,64,69,71,76)),(42,(62,66,69,73,78)),(31,(59,62,66,71,74)),(28,(55,59,62,66,71)),(33,(57,62,64,69,71))]
    for i,(b,c) in enumerate(A):
        t=i*8; P.poser('nappe',t,nappe(c,8*P.b,r,820,5,1.6,2.4),.8); P.poser('nappe',t,nappe([x+12 for x in c[2:]],8*P.b,r,1500,3,2.5,2.4),.22,.3); n=int(8*P.b*SR); P.poser('grave',t,np.sin(PI2*hz(b)*np.arange(n)/SR)*adsr(n,.5,4,.8,.8),.42)
        mo=[0,2,4,3,1,4,2,3,0,3,2,4,1,3,4,2]
        for k in range(16):
            if (i in (0,) and k<8) or r.random()<.14: continue
            P.poser('piano',t+k*.5+r.normal()*.008,piano(c[mo[k]%len(c)]+(12 if k%4==2 else 0),3.2,r.uniform(.35,.62),r),.5,(k%5-2)*.22)
        if i>=4:
            for (dt,m) in ((0,c[-1]+12),(3,c[2]+12),(5,c[3]+12)): P.poser('cloche',t+dt,sum(np.sin(PI2*hz(m)*q*np.arange(int(3*SR))/SR)*np.exp(-np.arange(int(3*SR))/SR/(1.1/q))*g for q,g in ((1,1),(2.76,.22),(5.4,.08))),.10,.4)
    P.reverb('piano',3.6,.75); P.reverb('nappe',4.5,.55); P.reverb('cloche',4.5,.9); P.finir('mus_brume',{},.095)
def neon():
    P=Piste(100,32,2); r=P.r; A=[(33,(57,60,64,69)),(29,(57,60,65,69)),(36,(55,60,64,67)),(31,(55,59,62,67))]; kt=[]
    for m in range(32):
        b,c=A[m%4]; t=m*4; ok=m>=4; P.poser('nappe',t,nappe([x for x in c],4*P.b,r,1300 if m>=16 else 800,5,.08,.5),.75)
        for k in range(16): n=c[[0,2,1,3][k%4]]+12*(1+(k//8)%2); P.poser('arp',t+k*.25,pince(n,.28,.55+.25*(k%4==0),1700+1500*np.sin(m/32*np.pi)),.5,.45*(-1)**k)
        for k in range(8): P.poser('basse',t+k*.5,basse(b+(12 if k%2 else 0),P.b*.46,.8),.62)
        if ok:
            for k in (0,2) if m<8 else range(4): P.poser('kick',t+k,kick(1.,48)); kt.append(t+k)
            for k in (1,3): P.poser('caisse',t+k,caisse(r,.9,.19,180),.75)
            for k in range(8 if m<16 else 16): P.poser('hat',t+k*(.5 if m<16 else .25),charley(r,.4+.35*(k%2),.03 if k%4!=2 else .09),.30,.2)
        if m>=16:
            for dt,d,s in [((0,1.5,76),(1.5,.5,74),(2,2,72)),((0,1,69),(1,1,72),(2,1.5,77),(3.5,.5,76)),((0,2,79),(2,1,76),(3,1,72)),((0,1.5,74),(1.5,.5,72),(2,2,71))][m%4]: n=int(d*P.b*SR)+4000; u=np.arange(n)/SR; vib=np.cumsum(hz(s)*(1+.006*np.sin(PI2*5.5*u)*np.minimum(u*2,1)))/SR; x=2*(vib%1)-1+2*((vib*1.004+.3)%1)-1; P.poser('lead',t+dt,filtre(x,2600)*adsr(n,.02,.6,.7,.09),.20)
    P.reverb('caisse',.9,.55,6000,0); P.echo('arp',.75,.45,.40); P.reverb('arp',2.2,.3); P.echo('lead',.75,.4,.35); P.reverb('lead',2.4,.45); P.pompe('nappe',kt,.6); P.pompe('basse',kt,.55); P.pompe('arp',kt,.35); P.finir('mus_neon',{'kick':.95},.125)
def horizon():
    P=Piste(122,32,3); r=P.r; A=[(28,(59,62,66,67)),(36,(59,60,64,67)),(31,(59,62,66,69)),(26,(57,62,64,66))]; kt=[]; ry=(0,.75,1.5,2.5,3.25)
    for m in range(32):
        b,c=A[(m//2)%4]; t=m*4; pl=m>=8 and not 20<=m<24
        if m%2==0: P.poser('nappe',t,nappe([x for x in c],8*P.b,r,700+700*(m/32),5,.6,.8),.8)
        for q in ry:
            for x in c: P.poser('stab',t+q,pince(x+12,.34,.5,1300+2200*np.sin(np.pi*m/32)),.34,(x%5-2)*.2)
        for k in range(16):
            if (k*7+m*3)%5<2: P.poser('arp',t+k*.25,pince(c[(k*3+m)%4]+24,.2,.4,3200),.22,.6*(-1)**k)
        if m>=4 and not 20<=m<24:
            for k in range(4): P.poser('kick',t+k,kick(1.,46,.3)); kt.append(t+k)
        if pl:
            for k in range(4): P.poser('basse',t+k+.5,basse(b+12,P.b*.42,.9,420),.75); P.poser('hat',t+k+.5,charley(r,.8,.07),.34)
            P.poser('basse',t+3.75,basse(b+12,P.b*.2,.7,420),.6)
            for k in (1,3): P.poser('clap',t+k,clap(r,.9),.62)
            for k in range(16): P.poser('hat',t+k*.25,charley(r,.3,.018),.24,-.3)
    P.echo('stab',.75,.5,.45); P.reverb('stab',2.6,.4); P.reverb('arp',3,.6); P.echo('arp',.5,.5,.4); P.reverb('clap',1.1,.35); P.reverb('nappe',3.5,.35); P.pompe('nappe',kt,.75); P.pompe('stab',kt,.5); P.pompe('basse',kt,.3); P.finir('mus_horizon',{},.125)
def course():
    P=Piste(174,48,4); r=P.r; A=[(38,(62,65,69)),(34,(58,62,65)),(29,(60,65,69)),(36,(60,64,67))]; kt=[]
    for m in range(48):
        b,c=A[(m//2)%4]; t=m*4; calme=m<8 or 24<=m<28; n=int(4*P.b*SR)
        if m%2==0:
            u=np.arange(2*n)/SR; f=hz(b); x=scie(f*.993,2*n)+scie(f*1.007,2*n,.4)+scie(f*2.003,2*n,.7)*.5; l=.5+.5*np.sin(PI2*u/(P.b*(2 if m%4 else 1))); x=filtre(x,260)*(1-l)+filtre(x,1500 if not calme else 500)*l; P.poser('reese',t,np.tanh(x*.9)*adsr(2*n,.01,3,.9,.03),.52 if not calme else .28); P.poser('sub',t,np.sin(PI2*f*u)*adsr(2*n,.01,3,.9,.03),.5)
            P.poser('nappe',t,nappe([x+12 for x in c],8*P.b,r,1500,4,.05 if not calme else .8,.5),.40)
        if not calme:
            for k in (0,2.5): P.poser('kick',t+k,kick(1.,52,.5)); kt.append(t+k)
            for k in (1,3): P.poser('caisse',t+k,caisse(r,1.,.11,215),.95)
            for k,v in ((1.75,.22),(2.25,.28),(3.75,.25)): P.poser('caisse',t+k,caisse(r,v,.06,230),.8)
            for k in range(8): P.poser('hat',t+k*.5,charley(r,.5+.3*(k%2==0),.025),.36,.15)
        else:
            for k in range(16): P.poser('hat',t+k*.25,charley(r,.2+.4*m%8/8,.02),.22)
        for q in ((0,.75,1.5,2.25,3) if m%4!=3 else (0,.5,1,1.5,2,2.5,3,3.5)):
            for x in c: P.poser('stab',t+q,pince(x+12,.22,.6,3600),.24 if m>=16 else .16,(x%3-1)*.4)
        if m>=32 or 12<=m<24:
            for k in range(8): P.poser('arp',t+k*.5,pince(c[(k*2+m)%3]+24,.25,.6,4200),.26,.5*(-1)**k)
        if m in (7,27): e=int(4*P.b*SR); u=np.arange(e)/e; P.poser('montee',t,np.fft.irfft(np.fft.rfft(r.normal(size=e))*bp(np.fft.rfftfreq(e,1/SR),4200,.5),e)*u**2,.7)
    P.reverb('stab',1.6,.3); P.echo('arp',.75,.45,.4); P.reverb('arp',2.2,.4); P.reverb('caisse',.6,.22,7000,0); P.pompe('reese',kt,.6,.22); P.pompe('nappe',kt,.55,.25); P.pompe('sub',kt,.7,.2); P.finir('mus_course',{},.135)
def couronne():
    P=Piste(84,24,5); r=P.r; A=[(38,(62,65,69)),(34,(62,65,70)),(29,(60,65,69)),(36,(60,64,67)),(31,(58,62,67)),(38,(57,62,65)),(33,(57,61,64)),(33,(57,61,67))]; me=[((0,2,74),(2,1,77),(3,1,76)),((0,3,74),(3,1,70)),((0,2,72),(2,1,77),(3,1,81)),((0,3,79),(3,1,76)),((0,2,79),(2,1,82),(3,1,81)),((0,2,77),(2,2,74)),((0,2,76),(2,1,73),(3,1,76)),((0,4,73),)]
    for m in range(24):
        b,c=A[m%8]; t=m*4; g=[.55,.8,1.][m//8]
        for x in (b,b+12): P.poser('graves',t,cordes(x,4*P.b*.97,.8,r),.42*g)
        for x in c: P.poser('cordes',t,cordes(x,4*P.b*.98,.55,r),.34*g,(x%5-2)*.18)
        for k in range(16): x=(b+24,c[0],c[1],c[2])[(k*3)%4] if k%4 else b+24; P.poser('ostinato',t+k*.25,cordes(x,P.b*.2,.7+.5*(k%4==0),r,True),.40*g,-.35)
        if m>=8:
            for dt,d,s in me[m%8]: P.poser('chant',t+dt,cor(s-12,d*P.b,.16) if m<16 else cor(s-12,d*P.b,.15),.9,.15); (P.poser('cordes',t+dt,cordes(s,d*P.b,.8,r),.55,.3) if m>=16 else None)
        if m>=4:
            for k,v in ((0,1),(1.5,.5),(2.5,.6),(3,.8),(3.5,.45)) if m>=8 else ((0,.8),): P.poser('tambour',t+k,tambour(r,v,54+6*(k%1>0)),.75*g)
    for b,d,x in (('graves',2.6,.3),('cordes',3.0,.5),('ostinato',2.2,.35),('chant',3.2,.6),('tambour',2.4,.35)): P.reverb(b,d,x,5000,.03)
    P.finir('mus_couronne',{},.115)
def lofi():
    P=Piste(82,24,6); r=P.r; A=[(29,(57,60,64,67)),(28,(55,59,62,66)),(38,(53,57,60,64)),(36,(52,55,59,62)),(29,(57,60,64,69)),(33,(55,60,64,67)),(26,(53,57,60,65)),(31,(53,57,59,64))]; sw=lambda k: k*.5+(.09 if k%2 else 0); kt=[]
    for m in range(24):
        b,c=A[m%8]; t=m*4
        for q,d in ((0,1.6),(1.68,1.2),(3.1,.8)):
            for i,x in enumerate(c): P.poser('rhodes',t+q+i*.012+r.normal()*.006,rhodes(x,d*P.b+.5,r.uniform(.5,.75),r),.30,(i-1.5)*.18)
        for q,d,o in ((0,1.4,0),(1.68,.6,7),(2.5,1.2,0)): P.poser('basse',t+q,filtre(basse(b+o,d*P.b,.9,260),500),.70)
        if m%4 in (1,3):
            for q in (0,.59,1.5,2.09,3): 
                if r.random()<.75: P.poser('piano',t+q,piano(c[r.integers(0,4)]+12*(1+(r.random()<.4)),1.8,.6,r),.34,.35)
        if m>=2:
            for q in (0,2.59) if m%2 else (0,.59,2.5): P.poser('kick',t+q,filtre(kick(.95,50,.1),2200)); kt.append(t+q)
            for q in (1,3): P.poser('caisse',t+q+.015,filtre(caisse(r,.8,.10,175),4200),.62)
            for k in range(8): P.poser('hat',t+sw(k),filtre(charley(r,.35+.3*(k%2==0),.03),8500),.34,-.2)
    cr=np.zeros(P.L); k=P.r.integers(0,P.L,1500); cr[k]=P.r.pareto(2.5,1500).clip(0,5)*P.r.choice([-1,1],1500); P.bus['disque']=np.stack([np.fft.irfft(np.fft.rfft(cr)*bp(P.f,2600,.7),P.L)*.10]*2)+.004*P.r.normal(size=(2,P.L)); P.reverb('piano',2.4,.5,3000); P.echo('piano',.75,.4,.35); P.reverb('rhodes',1.8,.28,2600); P.pompe('rhodes',kt,.32); P.filtre('rhodes',lambda f:lp(f,2300,1)); P.finir('mus_lofi',{},.115)
if __name__=='__main__':
    from multiprocessing import Process; F=dict(brume=brume,neon=neon,horizon=horizon,course=course,couronne=couronne,lofi=lofi); L=[Process(target=F[k]) for k in (sys.argv[1:] or F)]; [p.start() for p in L]; [p.join() for p in L]
