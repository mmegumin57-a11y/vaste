# python tools/courses_bilan.py cala nuit … : résumé des journaux de courses (/tmp/course_<id>.log)
import sys,re,json,os
from collections import Counter
C=json.load(open('game/assets/world/courses.json'))
for i in sys.argv[2:]:
    f=os.path.join(sys.argv[1],f'course_{i}.log')
    try: s=open(f,encoding='utf8',errors='replace').read()
    except OSError: print(i,'pas de journal'); continue
    m=re.search(r'COURSE .*',s); er=sorted(set(re.findall(r'SCRIPT ERROR.*|ERROR: (?!.*(?:RID|leaked|PagedAlloc|resources still|BUG)).*',s)))[:3]
    j=re.search(r'remises : (\[.*\])',s); P=C[i]['p']; h=Counter(); gr=Counter()
    if j:
        for k,v,r,ve in json.loads(j.group(1)):
            z=k//12*12
            if r.startswith('choc'):
                if float(r.split()[1])>=9: gr[z]+=1
            else: h[z]+=1
    o=lambda k:f'{k}@({P[k*3]//100},{P[k*3+2]//100})' if k*3+2<len(P) else str(k)
    print((m.group(0) if m else f'{i} PAS FINIE '+' '.join(re.findall(r'  t .*',s)[-1:]))[:330]); 
    if h or gr: print('   remis :',' '.join(f'{o(k)}x{n}' for k,n in h.most_common(6)),'| gros chocs :',' '.join(f'{o(k)}x{n}' for k,n in gr.most_common(6)))
    for e in er: print('   ',e[:200])
