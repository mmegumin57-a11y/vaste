# Piège de GDScript : « if a: x; if b: y » sur une ligne, suivi de « elif » ou « else » : la suite se rattache au second if. python tools/verif_sinon.py
import glob, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); n = 0
def nu(l): # sans textes ni commentaires
    l = re.sub(r'"(\\.|[^"\\])*"', '""', l); return l.split('#')[0].rstrip()
for f in sorted(glob.glob('game/scripts/*.gd')):
    B = open(f, encoding='utf8').read().split('\n'); L = [nu(l) for l in B]
    for i, l in enumerate(L): # une boucle for ou while n'a jamais de else en GDScript : seul un if compte
        s = l.lstrip('\t'); m = re.match(r'(if|elif) ', s)
        if not m or s.endswith(':'): continue
        j = i + 1
        while j < len(L) and not L[j].strip(): j += 1
        if j >= len(L): continue
        t = L[j].lstrip('\t')
        if '# voulu' in B[j]: continue
        if len(L[j]) - len(t) != len(l) - len(s) or not re.match(r'(elif |else:)', t): continue
        if re.search(r'(;|:) *if [^;]*:(?=\s)', s[s.find(':') + 0:]): n += 1; print('  %s:%d  %s' % (f, i + 1, s[:170]))
print('sinon mal rattachés possibles : %d' % n); sys.exit(1 if n else 0)
