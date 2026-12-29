# Murmure d'un marché ou d'une rue animée : des gens qui parlent à voix normale, plus ou moins loin, sans cris ni applaudissements. Boucle parfaite de 12 s.  cd tools/son && python marche.py
from base import *
r=np.random.default_rng(4127); L=12*SR; t=np.arange(L)/SR; f=fr(L); x=np.zeros(L)
VOY=[(300,2200,2900),(480,1900,2600),(700,1250,2500),(560,950,2400),(330,800,2300)] # i, é, a, o, ou
for v in range(17):
    f0=r.uniform(98,150) if v%2 else r.uniform(170,240); loin=r.uniform(.25,1); pas=r.uniform(.17,.26); y=np.zeros(L); a=r.uniform(0,2)
    while a<12: # une phrase : 4 à 12 syllabes, la voix monte puis retombe, puis une pause
        n=int(r.integers(4,13))
        for k in range(n):
            d=pas*r.uniform(.7,1.4); m=int(d*SR); u=np.arange(m)/m; h=f0*(1.10-.22*k/n+.05*r.normal())*(1+.03*np.sin(np.pi*u)); p=np.cumsum(h)/SR; s=2*(p%1)-1; s=np.sign(s)*np.abs(s)**.8; F=VOY[int(r.integers(5))]; q=fr(m); s=np.fft.irfft(np.fft.rfft(s)*(bp(q,F[0],5)+.55*bp(q,F[1],7)+.2*bp(q,F[2],8)),m)
            c=int(.05*SR); s*=np.sin(np.pi*u)**.6*r.uniform(.6,1); s[:c]+=bruit(c,lambda q:bp(q,r.uniform(1800,4200),.8),rng=r)*np.hanning(c)*.05; np.add.at(y,(int(a*SR)+np.arange(m))%L,s); a+=d*.92
        a+=r.uniform(.5,2.6)
    x+=filt(y/(y.std()+1e-9),lp(f,900+3600*loin,1))*loin
fond=bruit(L,lambda q:bp(q,620,.7)*lp(q,2200,1),rng=r)*(1+.22*lent(L,2.2,rng=r)) # la rumeur, plus loin
z=x/x.std()+.75*fond
for k in range(16): # vaisselle, caisses posées
    n=int(.16*SR); i=int(r.uniform(0,12)*SR); u=np.arange(n)/SR; c=r.uniform(1500,3200) if k%3 else r.uniform(180,320); np.add.at(z,(i+np.arange(n))%L,(np.sin(PI2*c*u)+.5*np.sin(PI2*c*2.7*u))*np.exp(-u/(.03 if k%3 else .05))*r.uniform(.15,.5))
y=reverb(z,1.0,.32,rng=r); w=y[:L].copy(); w[:len(y)-L]+=y[L:]
ecrire('marche',niveau(w,.10),True); print('marché : %.1f s, niveau %.3f, crête %.2f'%(L/SR,w.std(),np.abs(w).max()))
