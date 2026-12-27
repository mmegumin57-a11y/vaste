# Compare les couleurs des captures carte_gl (téléphone) et carte_pc : python tools/cartes_cmp.py [image]
from PIL import Image
import numpy as np, sys
P={'carte .735':(430,338),'carte .46':(505,360),'carte .2':(660,338),'carte .06':(770,338),'dessus .735':(440,294),'dessus .2':(660,294),'dalle loin':(640,240),'dalle ombre':(560,500),'dalle pres':(300,540),'goudron':(1100,420),'rocher':(300,150),'arbre dore':(840,130),'veste':(575,370),'pantalon':(590,480),'ciel':(1000,60)}
for n in ('01_brut','02_brut_sans_soleil','00_cartes'):
    A={d:np.asarray(Image.open(f'build/jeu/{d}/{n}.png').convert('RGB')).astype(float) for d in ('carte_gl','carte_pc')}; print(n)
    for k,(x,y) in P.items(): v=[np.median(A[d][y-4:y+5,x-7:x+8].reshape(-1,3),0) for d in A]; print('   %-12s tel %s   PC %s   ecart %+.0f'%(k,np.round(v[0]).astype(int),np.round(v[1]).astype(int),(v[0]-v[1]).mean()))
I=Image.new('RGB',(1280,1182)); I.paste(Image.open('build/jeu/carte_gl/01_brut.png').convert('RGB'),(0,0)); I.paste(Image.open('build/jeu/carte_pc/01_brut.png').convert('RGB'),(0,591)); I.save('build/z.jpg',quality=88)
