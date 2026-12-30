# Klaxons au choix dans l'atelier, joués une fois par appui. python klaxons.py (dans tools/son)
from effets import *
def cuivre(f,d,v=1.):
    t=T(d); x=sum(np.sin(PI2*f*k*t+.3*k)*(1/k)**.75 for k in range(1,11)); return np.tanh(1.5*x)*np.minimum(t/.012,1)*np.minimum((d-t)/.03,1).clip(0,1)*v
def suite(N,trou=.02): return np.concatenate([np.concatenate([sum(cuivre(f,d) for f in F),np.zeros(int(trou*SR))]) for F,d in N])
def ancien(): # trompe à moteur : la hauteur grimpe puis retombe, avec un grain de crécelle
    t=T(1.15); h=np.interp(t,[0,.22,.55,.72,1.15],[190,520,500,300,170]); p=np.cumsum(h)/SR; s=2*(p%1)-1; x=np.tanh(2.2*s)*(1+.55*np.sin(PI2*np.cumsum(h/9)/SR)); L=len(x); f=fr(L); x=np.fft.irfft(np.fft.rfft(x)*(bp(f,950,.7)+.5*bp(f,2100,1.5)),L); return x*np.minimum(t/.03,1)*np.minimum((1.15-t)/.18,1)
def jouet(): # deux couinements de caoutchouc
    R=[]
    for d,a,b in ((.16,820,1350),(.24,1250,700)):
        t=T(d); h=np.interp(t,[0,d*.45,d],[a,max(a,b)*1.12,b]); p=PI2*np.cumsum(h)/SR; R+= [(np.sin(p)+.45*np.sin(2*p)+.25*np.sin(3*p)+.10*bruit(len(t),lambda f:bp(f,3000,.8),rng=rng_('jouet')))*np.sin(np.pi*t/d)**.6,np.zeros(int(.05*SR))]
    return np.concatenate(R)
if __name__=='__main__':
    coup('kl_ancien',ancien(),.8); coup('kl_fanfare',suite([((392,494),.13),((392,494),.13),((523,659),.22),((494,587),.13),((587,784),.55)]),.7); coup('kl_jouet',jouet(),.7); print('klaxons OK')
