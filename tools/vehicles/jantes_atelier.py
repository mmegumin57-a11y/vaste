# Jantes au choix dans l'atelier : j_<nom>.vmsh (et _1, légère), à une taille type ; le jeu les met à l'échelle de chaque voiture.
# Lancer : blender -b --python tools/vehicles/jantes_atelier.py [-- noms]
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
T2 = 2 * PI
def etoile(M, f, rim): # cinq branches larges, nervurées
    for i in range(5): a = i * T2 / 5; branche(M, f, rim, a, (.062, .046, .058), (.034, .022), GLOSS, .34, filet=CHROME); [branche(M, f, rim, a + s * .20, (.012, .010, .012), (.016, .012), METAL, .20, tw=-s * .02) for s in (-1, 1)]
def forgee(M, f, rim): # dix branches fines, très creusées
    for i in range(10): branche(M, f, rim, i * T2 / 10, (.026, .017, .024), (.030, .016), CHROME, .22, n=9, e=2.4)
def treillis(M, f, rim): # croisillons et rebord profond
    for i in range(8):
        a = i * T2 / 8
        for s in (-1, 1): branche(M, f * .74, rim, a, (.020, .014, .015), (.022, .013), METAL, .45, tw=s * .39, n=9, e=1.2)
    M.lathe([(f * .70, rim - .040), (f * .76, rim - .034), (f * .76, rim - .020), (f * .97, rim - .006)], (0, 0, 0), (0, 0, 1), 56 if M.fin else 20, CHROME, sharp=(1, 2))
    if M.fin: [boulon(M, (np.cos(a) * (rim - .027), np.sin(a) * (rim - .027), f * .765), (0, 0, 1), .0055, CHROME) for a in np.arange(24) * T2 / 24]
def turbine(M, f, rim): # douze pales inclinées
    for i in range(12): branche(M, f, rim, i * T2 / 12, (.030, .040, .058), (.012, .010), GLOSS, .55, tw=.42, n=9, e=1.4, filet=CHROME if i % 3 == 0 else None)
def monobloc(M, f, rim): # six doubles branches
    for i in range(6): a = i * T2 / 6; [branche(M, f, rim, a + s * .085, (.022, .017, .020), (.030, .020), GLOSS, .30, tw=s * .085, n=9, filet=ACCENT) for s in (-1, 1)]
def acier(M, f, rim): # tôle percée, tout-terrain
    M.lathe([(f * .55, .055), (f * .60, .120), (f * .42, rim - .060), (f * .66, rim - .012)], (0, 0, 0), (0, 0, 1), 48 if M.fin else 16, METAL)
    for i in range(8): a = i * T2 / 8 + .2; M.lathe([(f * .50, .026), (f * .56, .026), (f * .56, .020), (f * .50, .0005)], (np.cos(a) * (rim * .66), np.sin(a) * (rim * .66), 0), (0, 0, 1), 16 if M.fin else 6, RUBBER, sharp=(1, 2))
def cercle(M, f, rim): # cerclage boulonné, tout-terrain
    for i in range(6): branche(M, f * .86, rim, i * T2 / 6, (.060, .038, .064), (.036, .026), GLOSS, .40, n=8)
    M.lathe([(f * .84, rim - .036), (f * 1.03, rim - .030), (f * 1.05, rim - .004), (f * 1.00, rim + .008)], (0, 0, 0), (0, 0, 1), 56 if M.fin else 20, METAL, sharp=(1, 2))
    if M.fin: [boulon(M, (np.cos(a) * (rim - .017), np.sin(a) * (rim - .017), f * 1.045), (0, 0, 1), .009, ACCENT) for a in np.arange(18) * T2 / 18]
J = {'etoile': (etoile, {}), 'forgee': (forgee, {}), 'treillis': (treillis, dict(rim=.252)), 'turbine': (turbine, {}), 'monobloc': (monobloc, dict(rim=.268)), 'acier': (acier, dict(r=.43, w=.29, rim=.235, relief=.022)), 'cercle': (cercle, dict(r=.43, w=.29, rim=.245, relief=.022, ecrou=0))}
if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for n in a or J: f, k = J[n]; jante('j_' + n, f, **{**dict(r=.345, w=.27, rim=.262, k=56), **k})
