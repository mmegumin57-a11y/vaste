# Lieux à découvrir, coffres, longues-vues, départs de balade et passants : rien ne doit être sous l'eau d'un lac ou de la mer. python tools/world/verif_noye.py
import json, os, sys
import numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); sys.stdout.reconfigure(encoding='utf8'); W = 'game/assets/world/'
H = np.fromfile(W + 'height_hi.bin', np.uint16).reshape(6144, 6144); L = np.fromfile(W + 'lake.bin', np.uint8).reshape(768, 768) > 0; J = json.load(open(W + 'monuments.json', encoding='utf8')); G = json.load(open(W + 'gens.json', encoding='utf8'))
VOULU = ('sous-marin', 'Marché flottant', 'La Jonque', 'Port-Épave') # posés sur l'eau exprès
def eau(x, z): return 26. if L[int((z + 6144) / 16), int((x + 6144) / 16)] else 0.
n = 0
def voir(genre, nom, p, marge=.1):
    global n
    x, y, z = p[:3]
    if y < -12: return # ville engloutie et plongeurs : exprès
    if y < eau(x, z) + marge and not any(v in nom for v in VOULU): n += 1; print('NOYÉ', genre, nom, [round(v, 1) for v in p[:3]], 'eau à', eau(x, z))
for l in J.get('explo', []): voir('lieu', l['n'], l['p'])
for c in J.get('coffres', []): voir('coffre', str(c[5]), c)
for v in J.get('vues', []): voir('longue-vue', '', v)
for b in J.get('balades', []): voir('balade', b['n'], b['d'])
for g in (G if isinstance(G, list) else G.get('gens', G.get('g', []))): voir('passants', '', g)
print('posés sous l’eau :', n)
