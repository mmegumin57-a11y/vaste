import sys,wave,numpy as np
sys.path.insert(0,'tools/son'); from moteurs import M
for k in sys.argv[1:]:
    m=M[k]
    for i in (1,3):
        w=wave.open(f'game/assets/audio/mot_{k}_c{i}.wav'); sr=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768; X=np.abs(np.fft.rfft(x)); f=np.fft.rfftfreq(len(x),1/sr); rpm=m['rpm'][i]; ff=rpm/60*m['n']/(1 if m.get('deux') else 2); lv=lambda q: 20*np.log10(X[np.abs(f-q)<ff*.03+3].max()+1e-9)
        ref=max(lv(ff*h) for h in range(1,9)); print(f"{k}{i} {rpm} tr/min feu {ff:.0f} Hz  harmoniques", [round(lv(ff*h)-ref) for h in range(1,11) if ff*h<sr/2], 'demi-ordres', [round(lv(rpm/60*o)-ref) for o in (.5,1,1.5,2,2.5,3) if abs((rpm/60*o)%ff)>5])
