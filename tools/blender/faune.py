# Animaux du jeu, sculptés par le calcul : volumes fondus les uns dans les autres, puis allégés. Aucun modèle extérieur.
# Usage : blender -b --factory-startup -P tools/blender/faune.py [-- mouton cerf …]
# Sorties : game/assets/models/f_<nom>_0.vmsh (de près), f_<nom>_1.vmsh (de loin) et faune.json (articulations, tailles, couleurs).
# Repère : y vers le haut, regard vers -z, mètres. Couleur de sommet : r patte (0,25 av. g. ; 0,5 av. d. ; 0,75 ar. g. ; 1 ar. d.), g tête et cou, b poil clair, a partie sombre. uv : x ombre douce, y course de la patte.
import bpy, sys, os, json, numpy as np, openvdb
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import meshbin
V = lambda *a: np.array(a, float)
class Bete:
    def __init__(s, pas): s.P = []; s.pas = pas; s.k = pas * 3.2
    def os(s, a, b, ra, rb=None, part='corps', clair=0., sombre=0., plat=1.): s.P.append((V(*a), V(*b), ra, ra if rb is None else rb, part, clair, sombre, plat)); return s
def dist(P, p): # distance à une capsule conique (p : n×3) ; plat < 1 aplatit en largeur
    a, b, ra, rb, *_, plat = P; q = p.copy(); 
    if plat != 1: q[:, 0] = a[0] + (q[:, 0] - a[0]) / plat
    d = b - a; L = max(d @ d, 1e-9); t = np.clip(((q - a) @ d) / L, 0, 1); return (np.linalg.norm(q - a - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)) * min(plat, 1), t
def pattes(B, zf, zb, hy, ec, ra, sab, cl=0., so=0.):
    for i, (x, z) in enumerate(((-ec, zf), (ec, zf), (-ec, zb), (ec, zb))):
        n = 'p%d' % (i + 1); ar = i > 1; so_ = so if so > .9 else 0.; B.os((x * .72, hy * (1.17 if ar else 1.12), z - (.02 if ar else .0)), (x * .98, hy * (.80 if ar else .84), z + (.03 if ar else .01) * hy), ra * (2.0 if ar else 1.65), ra * 1.25, 'corps', cl, so_); g = hy * (.50 if ar else .47); c = .10 * hy if ar else 0.
        B.os((x, hy, z), (x, g, z + c - (.0 if ar else .02)), ra * (1.45 if ar else 1.2), ra * .72, n, cl, so).os((x, g, z + c - (.0 if ar else .02)), (x, .07, z + c * .35), ra * .66, ra * .50, n, cl, so).os((x, .06, z + c * .35), (x, .025, z + c * .35 - ra * .7), ra * .60, ra * .62, n, 0, sab)
def cerf(bois):
    B = Bete(.022); B.os((0, .96, -.40), (0, 1.02, .44), .250, .185).os((0, .87, -.34), (0, .96, .22), .19, .13, clair=.35).os((0, 1.02, -.42), (0, 1.42, -.72), .185, .100, 'cou').os((0, 1.47, -.74), (0, 1.38, -1.02), .092, .050, 'tete').os((0, 1.375, -1.03), (0, 1.37, -1.05), .040, .036, 'tete', 0, 1.)
    for s in (-1, 1):
        B.os((s * .08, 1.53, -.68), (s * .20, 1.60, -.64), .030, .016, 'tete', .4)
        if bois:
            A = [V(s * .05, 1.55, -.72), V(s * .22, 1.80, -.58), V(s * .33, 2.05, -.62), V(s * .30, 2.27, -.80)]
            for k in range(3): B.os(A[k], A[k + 1], .024 - .004 * k, .020 - .004 * k, 'tete', .55, .35)
            B.os(A[0] + (0, .06, 0), A[0] + (s * .08, .13, -.24), .017, .009, 'tete', .55, .35).os(A[1], A[1] + (s * .06, .16, -.22), .016, .009, 'tete', .55, .35).os(A[2], A[2] + (s * .13, .19, -.05), .015, .008, 'tete', .55, .35)
    B.os((0, 1.08, .60), (0, .98, .72), .045, .030, clair=1.); pattes(B, -.40, .44, .86, .125, .072, 1.); return B, dict(hy=.86, zf=-.40, zb=.44, cou=(1.06, -.44), bas=1.15)
def mouton():
    B = Bete(.020); B.os((0, .60, -.26), (0, .60, .30), .235, .245, clair=1.).os((0, .66, -.10), (0, .66, .20), .22, .22, clair=1.).os((0, .68, -.32), (0, .80, -.50), .135, .10, 'cou', 1.).os((0, .84, -.53), (0, .74, -.72), .078, .050, 'tete', 0, .85).os((0, .90, -.50), (0, .90, -.46), .075, .075, 'tete', 1.)
    for s in (-1, 1): B.os((s * .07, .85, -.53), (s * .17, .82, -.52), .026, .016, 'tete', 0, .85)
    B.os((0, .66, .52), (0, .52, .57), .045, .035, clair=1.); pattes(B, -.24, .27, .46, .115, .046, .9, 0, .75); return B, dict(hy=.46, zf=-.24, zb=.27, cou=(.70, -.34), bas=.95)
def cheval():
    B = Bete(.028); B.os((0, 1.22, -.50), (0, 1.28, .54), .325, .290).os((0, 1.10, -.36), (0, 1.17, .24), .275, .22).os((0, 1.36, -.56), (0, 1.86, -.98), .225, .125, 'cou', plat=.72).os((0, 1.95, -1.00), (0, 1.66, -1.38), .125, .075, 'tete', plat=.86).os((0, 1.65, -1.39), (0, 1.62, -1.42), .070, .062, 'tete', 0, .6)
    for s in (-1, 1): B.os((s * .055, 2.04, -.97), (s * .07, 2.15, -.98), .028, .012, 'tete')
    B.os((0, 1.56, -.52), (0, 2.02, -.86), .060, .055, 'cou', 0, 1., .6).os((0, 2.04, -.92), (0, 1.90, -1.14), .045, .030, 'tete', 0, 1., .7).os((0, 1.42, .84), (0, .98, .98), .055, .085, 'queue', 0, 1.).os((0, .98, .98), (0, .62, .98), .085, .030, 'queue', 0, 1.)
    pattes(B, -.50, .56, 1.08, .165, .098, 1.); return B, dict(hy=1.08, zf=-.50, zb=.56, cou=(1.38, -.56), bas=1.05)
def dromadaire():
    B = Bete(.032); B.os((0, 1.46, -.54), (0, 1.52, .55), .35, .25).os((0, 1.34, -.46), (0, 1.44, .10), .30, .24).os((0, 1.62, .0), (0, 1.92, .06), .36, .15, clair=.0, sombre=.20).os((0, 1.42, -.74), (0, 1.36, -1.12), .17, .12, 'cou').os((0, 1.36, -1.12), (0, 1.66, -1.40), .12, .100, 'cou').os((0, 1.66, -1.40), (0, 2.06, -1.46), .100, .090, 'cou').os((0, 2.12, -1.46), (0, 2.02, -1.84), .100, .070, 'tete').os((0, 2.01, -1.85), (0, 1.99, -1.88), .060, .055, 'tete', 0, .45)
    for s in (-1, 1): B.os((s * .08, 2.20, -1.42), (s * .13, 2.25, -1.38), .026, .016, 'tete')
    B.os((0, 1.50, .84), (0, .95, .92), .036, .040, 'queue', 0, .35); pattes(B, -.50, .55, 1.28, .17, .092, .55); return B, dict(hy=1.28, zf=-.50, zb=.55, cou=(1.44, -.76), bas=.55)
def bouquetin():
    B = Bete(.020); B.os((0, .66, -.30), (0, .69, .34), .220, .185).os((0, .58, -.22), (0, .63, .20), .17, .13, clair=.8).os((0, .74, -.36), (0, .96, -.54), .125, .088, 'cou').os((0, 1.00, -.56), (0, .90, -.78), .080, .045, 'tete').os((0, .85, -.76), (0, .74, -.74), .025, .012, 'tete', 0, .8)
    for s in (-1, 1):
        A = [V(s * .035, 1.05, -.57), V(s * .08, 1.27, -.50), V(s * .13, 1.38, -.28), V(s * .16, 1.34, -.06)]
        for k in range(3): B.os(A[k], A[k + 1], .034 - .007 * k, .027 - .007 * k, 'tete', 0, .75)
        B.os((s * .06, 1.01, -.55), (s * .15, 1.03, -.52), .022, .012, 'tete')
    B.os((0, .80, .52), (0, .84, .60), .032, .018, sombre=.8); pattes(B, -.28, .32, .56, .105, .055, 1., 0, .35); return B, dict(hy=.56, zf=-.28, zb=.32, cou=(.76, -.38), bas=1.0)
def tapir():
    B = Bete(.024); B.os((0, .66, -.42), (0, .70, .10), .255, .30, sombre=1.).os((0, .70, .10), (0, .68, .46), .30, .27, clair=1.).os((0, .74, -.50), (0, .82, -.74), .19, .145, 'cou', 0, 1.).os((0, .84, -.76), (0, .74, -1.02), .130, .070, 'tete', 0, 1.).os((0, .73, -1.03), (0, .62, -1.10), .055, .034, 'tete', 0, 1.)
    for s in (-1, 1): B.os((s * .10, .94, -.68), (s * .14, 1.00, -.66), .036, .030, 'tete', .3, .8)
    pattes(B, -.38, .44, .56, .145, .085, 1., 0, 1.); return B, dict(hy=.56, zf=-.38, zb=.44, cou=(.74, -.48), bas=.75)
def cygne():
    B = Bete(.018); B.os((0, .13, -.24), (0, .16, .26), .17, .20, clair=1.).os((0, .24, .16), (0, .34, .52), .15, .035, clair=1.).os((0, .20, -.36), (0, .46, -.50), .075, .046, 'cou', 1.).os((0, .46, -.50), (0, .72, -.42), .046, .040, 'cou', 1.).os((0, .72, -.42), (0, .80, -.50), .042, .048, 'tete', 1.).os((0, .79, -.55), (0, .75, -.68), .028, .013, 'tete', 0, 1.)
    for s in (-1, 1): B.os((s * .14, .24, -.12), (s * .10, .33, .40), .085, .045, clair=1.)
    return B, dict(hy=.1, zf=0, zb=0, cou=(.30, -.40), bas=.35)
def oiseau():
    B = Bete(.0085); B.os((0, .185, -.045), (0, .170, .075), .062, .050, clair=1.).os((0, .180, .08), (0, .160, .235), .036, .012, sombre=.7, plat=1.2).os((0, .225, -.075), (0, .275, -.095), .042, .036, 'tete', 1.).os((0, .272, -.125), (0, .262, -.178), .013, .006, 'tete', 0, 1.)
    for s in (-1, 1): B.os((s * .045, .195, -.03), (s * .025, .175, .19), .034, .014, sombre=.35).os((s * .025, .13, .02), (s * .025, .012, .01), .0085, .0085, sombre=.9)
    return B, dict(hy=.1, zf=0, zb=0, cou=(.21, -.06), bas=1.3)
def dauphin():
    B = Bete(.030); B.os((0, 0, -.72), (0, 0, .10), .19, .23).os((0, 0, .10), (0, -.01, .98), .23, .065).os((0, -.08, -.55), (0, -.09, .30), .17, .15, clair=1.).os((0, -.03, -.84), (0, -.06, -1.10), .10, .038, 'tete', .3).os((0, .20, .02), (0, .42, .22), .060, .014, plat=.5)
    for s in (-1, 1): B.os((s * .16, -.10, -.36), (s * .42, -.24, -.12), .055, .016).os((0, 0, 1.00), (s * .28, .0, 1.20), .050, .016)
    return B, dict(hy=.1, zf=0, zb=0, cou=(0, -.6), bas=0)
def masses(B, zf, zb, hy, ec, r, cl=0., so=0.): # épaules et cuisses : le muscle descend du dos vers la patte
    for x in (-1, 1): B.os((x * ec * .62, hy * 1.42, zf + .02), (x * ec * .95, hy * 1.02, zf - .03 * hy), r * .95, r * .62, 'corps', cl, so).os((x * ec * .60, hy * 1.44, zb - .06 * hy), (x * ec * .95, hy * 1.00, zb + .05 * hy), r * 1.15, r * .66, 'corps', cl, so)
def yeux(B, x, y, z, r):
    for s in (-1, 1): B.os((s * x, y, z), (s * x, y, z - r * .3), r, r, 'tete', 0, 1.)
def vache():
    B = Bete(.026); B.os((0, .98, -.50), (0, 1.00, -.05), .335, .365).os((0, .93, -.05), (0, .96, .42), .385, .345).os((0, 1.05, .40), (0, 1.10, .74), .315, .235).os((0, 1.24, -.62), (0, 1.27, .10), .125, .115).os((0, 1.27, .10), (0, 1.33, .72), .115, .105).os((0, .78, -.46), (0, .72, -.72), .16, .11)
    for s in (-1, 1): B.os((s * .19, 1.28, .52), (s * .20, 1.27, .60), .085, .075)
    B.os((0, 1.10, -.74), (0, 1.27, -1.03), .225, .155, 'cou', plat=.78).os((0, .90, -.78), (0, 1.02, -1.02), .115, .07, 'cou', plat=.5)
    B.os((.17, 1.10, -.44), (.18, .98, -.26), .17, .19, clair=1.).os((-.20, 1.08, .02), (-.20, .94, .26), .185, .20, clair=1.).os((.16, 1.18, .42), (.17, 1.06, .62), .16, .17, clair=1.).os((-.10, 1.24, -.52), (-.14, 1.10, -.46), .13, .15, clair=1.).os((0, .62, .34), (0, .60, .44), .15, .135, clair=.8)
    B.os((0, 1.37, -1.08), (0, 1.24, -1.28), .142, .115, 'tete', plat=.92).os((0, 1.22, -1.28), (0, 1.09, -1.46), .110, .098, 'tete', plat=.92).os((0, 1.42, -1.17), (0, 1.22, -1.43), .060, .058, 'tete', 1.).os((0, 1.08, -1.47), (0, 1.055, -1.52), .100, .092, 'tete', .9).os((0, 1.06, -1.60), (0, 1.05, -1.61), .040, .036, 'tete', 0, .8); yeux(B, .108, 1.355, -1.20, .026)
    for s in (-1, 1): B.os((s * .09, 1.49, -1.05), (s * .20, 1.54, -1.07), .032, .025, 'tete', 1.).os((s * .20, 1.54, -1.07), (s * .235, 1.66, -1.11), .024, .011, 'tete', .8, .4).os((s * .13, 1.42, -1.02), (s * .30, 1.37, -.97), .046, .026, 'tete')
    B.os((0, 1.30, .88), (0, .76, 1.00), .030, .024, 'queue').os((0, .76, 1.00), (0, .54, 1.00), .050, .022, 'queue', 0, .9); masses(B, -.52, .60, .82, .20, .150); pattes(B, -.52, .60, .82, .185, .078, 1., .7); return B, dict(hy=.82, zf=-.52, zb=.60, cou=(1.14, -.78), bas=.95)
def chevre():
    B = Bete(.0165); B.os((0, .585, -.24), (0, .57, .06), .165, .172).os((0, .57, .06), (0, .62, .29), .172, .135).os((0, .68, -.26), (0, .70, .28), .075, .070).os((0, .50, -.10), (0, .50, .14), .135, .13, clair=.6).os((0, .68, -.32), (0, .87, -.47), .105, .070, 'cou').os((0, .91, -.49), (0, .85, -.61), .070, .052, 'tete').os((0, .85, -.61), (0, .81, -.70), .050, .038, 'tete', .7).os((0, .77, -.68), (0, .65, -.66), .024, .010, 'tete', .8); yeux(B, .054, .925, -.545, .015)
    for s in (-1, 1): B.os((s * .035, .97, -.49), (s * .06, 1.09, -.42), .023, .017, 'tete', 0, .8).os((s * .06, 1.09, -.42), (s * .09, 1.13, -.31), .017, .008, 'tete', 0, .8).os((s * .06, .92, -.47), (s * .17, .85, -.45), .025, .015, 'tete')
    B.os((0, .74, .42), (0, .83, .49), .030, .016, clair=.7); masses(B, -.25, .29, .49, .10, .078); pattes(B, -.25, .29, .49, .092, .040, .6, .8); return B, dict(hy=.49, zf=-.25, zb=.29, cou=(.70, -.35), bas=1.0)
def canide(renard):
    B = Bete(.0098); B.os((0, .475, -.20), (0, .480, -.02), .122, .108).os((0, .490, -.02), (0, .515, .20), .100, .082).os((0, .545, -.20), (0, .550, .20), .062, .058).os((0, .420, -.20), (0, .445, -.02), .088, .075, clair=.9).os((0, .545, -.26), (0, .665, -.36), .090, .066, 'cou').os((0, .49, -.31), (0, .60, -.40), .062, .047, 'cou', 1.).os((0, .715, -.385), (0, .705, -.455), .074, .060, 'tete').os((0, .690, -.465), (0, .672, -.555), .046, .032, 'tete', .5).os((0, .672, -.555), (0, .667, -.600), .030, .024, 'tete', .7).os((0, .680, -.622), (0, .678, -.627), .016, .014, 'tete', 0, 1.); yeux(B, .038, .728, -.468, .0125)
    for s in (-1, 1):
        if renard: B.os((s * .044, .768, -.375), (s * .060, .862, -.365), .030, .009, 'tete', 0, .7)
        else: B.os((s * .058, .762, -.372), (s * .086, .680, -.378), .028, .019, 'tete', 0, .6)
    if renard: B.os((0, .52, .26), (0, .42, .46), .036, .066, 'queue').os((0, .42, .46), (0, .37, .60), .070, .048, 'queue').os((0, .37, .60), (0, .35, .70), .046, .016, 'queue', 1.)
    else: B.os((0, .565, .26), (0, .665, .38), .030, .024, 'queue').os((0, .665, .38), (0, .765, .40), .024, .013, 'queue', .7)
    masses(B, -.20, .22, .39, .066, .058); pattes(B, -.20, .22, .39, .062, .027, 1. if renard else 0., 0. if renard else .7, 1. if renard else 0.); return B, dict(hy=.39, zf=-.20, zb=.22, cou=(.57, -.28), bas=1.1)
def chat():
    B = Bete(.0052); B.os((0, .205, -.105), (0, .200, .02), .054, .052).os((0, .200, .02), (0, .212, .125), .052, .055).os((0, .235, -.10), (0, .240, .12), .032, .034).os((0, .180, -.08), (0, .178, .09), .044, .046, clair=.8).os((0, .240, -.14), (0, .275, -.180), .044, .040, 'cou').os((0, .300, -.200), (0, .296, -.218), .050, .045, 'tete').os((0, .280, -.242), (0, .278, -.252), .024, .019, 'tete', 1.).os((0, .288, -.270), (0, .288, -.271), .0065, .006, 'tete', 0, .8); yeux(B, .022, .308, -.248, .0075)
    for s in (-1, 1): B.os((s * .028, .336, -.193), (s * .037, .374, -.188), .017, .005, 'tete')
    A = [V(0, .235, .165), V(0, .275, .235), V(0, .345, .265), V(0, .415, .255), V(0, .465, .225)]
    for k in range(4): B.os(A[k], A[k + 1], .0165 - .002 * k, .0145 - .002 * k, 'queue', 0, .2 * k)
    masses(B, -.110, .120, .165, .036, .027); pattes(B, -.110, .120, .165, .034, .0135, .0, .8); return B, dict(hy=.165, zf=-.110, zb=.120, cou=(.235, -.14), bas=1.0)
def poule():
    B = Bete(.0068); B.os((0, .215, -.055), (0, .215, .045), .080, .088).os((0, .235, .05), (0, .275, .115), .076, .048).os((0, .285, .11), (0, .360, .165), .046, .034, sombre=.9, plat=.5).os((0, .355, .165), (0, .395, .150), .030, .014, 'corps', 0, 1., .5).os((0, .265, -.085), (0, .330, -.120), .062, .042, 'cou').os((0, .330, -.120), (0, .395, -.128), .040, .028, 'cou').os((0, .415, -.135), (0, .412, -.145), .031, .028, 'tete')
    for k in range(3): B.os((0, .446, -.160 + .02 * k), (0, .460, -.158 + .022 * k), .010, .007, 'tete', 1., plat=.6)
    B.os((0, .372, -.163), (0, .356, -.162), .012, .010, 'tete', 1.).os((0, .408, -.170), (0, .398, -.196), .0105, .004, 'tete', .8); yeux(B, .025, .420, -.150, .0075)
    for i, s in enumerate((-1, 1)): B.os((s * .068, .245, -.04), (s * .062, .235, .08), .038, .028, sombre=.25).os((s * .038, .175, .012), (s * .040, .120, .014), .030, .015, 'corps').os((s * .040, .130, .015), (s * .042, .012, .012), .0095, .0080, 'p%d' % (i + 1), 1.).os((s * .042, .010, .016), (s * .042, .008, -.036), .008, .006, 'p%d' % (i + 1), 1.)
    return B, dict(hy=.165, zf=.015, zb=.015, cou=(.27, -.08), bas=1.5)
def sanglier():
    B = Bete(.0195); B.os((0, .56, -.26), (0, .52, .05), .215, .205).os((0, .52, .05), (0, .53, .30), .200, .160).os((0, .72, -.30), (0, .66, .02), .125, .095, sombre=.7).os((0, .66, .02), (0, .62, .30), .09, .07, sombre=.5).os((0, .60, -.44), (0, .575, -.58), .190, .150, 'cou').os((0, .57, -.62), (0, .48, -.78), .132, .085, 'tete').os((0, .48, -.78), (0, .425, -.92), .080, .056, 'tete').os((0, .42, -.94), (0, .415, -.965), .054, .050, 'tete', 0, .9); yeux(B, .082, .590, -.735, .017)
    for s in (-1, 1): B.os((s * .08, .71, -.58), (s * .115, .825, -.555), .038, .014, 'tete', 0, .6).os((s * .052, .42, -.85), (s * .078, .495, -.87), .013, .006, 'tete', 1.)
    B.os((0, .58, .46), (0, .42, .52), .018, .014, 'queue', 0, .8); masses(B, -.26, .29, .40, .10, .085); pattes(B, -.26, .29, .40, .098, .038, 1., 0., 1.); return B, dict(hy=.40, zf=-.26, zb=.29, cou=(.58, -.42), bas=.55)
def flamant():
    B = Bete(.0118); B.os((0, 1.00, -.10), (0, 1.02, .08), .105, .108).os((0, 1.04, .08), (0, 1.01, .24), .092, .055).os((0, 1.00, .22), (0, .95, .34), .052, .020, sombre=.5, plat=.8); A = [V(0, 1.05, -.17), V(0, 1.10, -.27), V(0, 1.20, -.335), V(0, 1.31, -.33), V(0, 1.41, -.285), V(0, 1.50, -.260), V(0, 1.555, -.285)]
    for k in range(6): B.os(A[k], A[k + 1], (.054, .038, .032, .030, .029, .029)[k], (.040, .033, .030, .029, .029, .031)[k], 'cou')
    B.os((0, 1.565, -.295), (0, 1.558, -.325), .042, .036, 'tete').os((0, 1.548, -.36), (0, 1.52, -.405), .027, .023, 'tete', .8).os((0, 1.518, -.408), (0, 1.465, -.415), .021, .012, 'tete', 0, 1.); yeux(B, .033, 1.575, -.325, .0125)
    for i, s in enumerate((-1, 1)): B.os((s * .045, .95, .02), (s * .045, .80, .03), .040, .018, 'p%d' % (i + 1), .4).os((s * .045, .80, .03), (s * .045, .50, .045), .0145, .0125, 'p%d' % (i + 1), .6).os((s * .045, .50, .045), (s * .045, .02, .01), .0140, .0115, 'p%d' % (i + 1), .6).os((s * .045, .018, .012), (s * .045, .014, -.07), .013, .010, 'p%d' % (i + 1), .6)
    return B, dict(hy=.95, zf=.02, zb=.02, cou=(1.06, -.16), bas=2.1)
FAIRE = dict(vache=vache, chevre=chevre, chien=lambda: canide(0), renard=lambda: canide(1), chat=chat, poule=poule, sanglier=sanglier, flamant=flamant, cerf=lambda: cerf(1), biche=lambda: cerf(0), mouton=mouton, cheval=cheval, dromadaire=dromadaire, bouquetin=bouquetin, tapir=tapir, cygne=cygne, oiseau=oiseau, dauphin=dauphin)
TRI = dict(chat=(1700, 220), poule=(1400, 180), chien=(2200, 300), renard=(2200, 300), flamant=(1600, 220), vache=(2600, 360), chevre=(2000, 300), sanglier=(2000, 300), oiseau=(420, 90), cygne=(700, 140), dauphin=(700, 200))
def maille(B, tris):
    lo = np.min([np.minimum(P[0], P[1]) - max(P[2], P[3]) for P in B.P], 0) - B.pas * 4; hi = np.max([np.maximum(P[0], P[1]) + max(P[2], P[3]) for P in B.P], 0) + B.pas * 4; n = np.ceil((hi - lo) / B.pas).astype(int); ax = [lo[i] + np.arange(n[i]) * B.pas for i in range(3)]; G = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3); e = np.zeros(len(G)); m = np.full(len(G), 1e9)
    for P in B.P: # fondu par exponentielles : jonctions rondes, comme sous un pelage
        d = dist(P, G)[0]; k = min(B.k, .55 * max(min(P[2], P[3]), B.pas * .8)); q = np.clip(.5 + .5 * (m - d) / k, 0, 1); m = m * (1 - q) + d * q - k * q * (1 - q)
    g = openvdb.FloatGrid(); g.background = B.pas * 4; g.copyFromArray(np.clip(m, -B.pas * 4, B.pas * 4).reshape(n)); v, tr, qd = g.convertToPolygons(isovalue=0., adaptivity=0.) if hasattr(g, 'convertToPolygons') else (*g.convertToQuads(isovalue=0.)[:1], np.zeros((0, 3), int), g.convertToQuads(isovalue=0.)[1])
    me = bpy.data.meshes.new('b'); me.from_pydata((v * B.pas + lo).tolist(), [], [list(map(int, f)) for f in tr] + [list(map(int, f)) for f in qd]); o = bpy.data.objects.new('b', me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    s = o.modifiers.new('l', 'SMOOTH'); s.iterations = 2; s.factor = .5; t = o.modifiers.new('t', 'TRIANGULATE'); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, tris / (2. * len(me.polygons))); ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); X = np.array([p.co for p in ev.vertices]); F = np.array([p.vertices for p in ev.polygons if len(p.vertices) == 3]); bpy.data.objects.remove(o); return X, F
def attributs(B, J, X, F):
    D = np.stack([dist(P, X)[0] for P in B.P], 1); w = np.exp(-np.clip(D - D.min(1, keepdims=True), 0, 1) / (B.pas * .55)); w /= w.sum(1, keepdims=True); part = np.array([P[4] for P in B.P]); cl = w @ np.array([P[5] for P in B.P]); so = w @ np.array([P[6] for P in B.P]); best = D.argmin(1)
    leg = np.array([int(part[b][1]) * .25 if part[b][0] == 'p' else 0. for b in best]); ny, nz = J['cou']; tete = np.isin(part[best], ('tete',)).astype(float); cou = np.isin(part[best], ('cou',)); r = np.hypot(X[:, 1] - ny, X[:, 2] - nz); rm = max(r[tete > 0].min() if tete.any() else 1, 1e-3); hd = np.where(tete > 0, 1, np.where(cou, np.clip(r / rm, 0, 1), 0))
    sw = np.where(leg > 0, np.clip((J['hy'] * .97 - X[:, 1]) / J['hy'], 0, 1), 0); n = meshbin.normals(X, F); bas = np.clip((X[:, 1] - X[:, 1].min()) / max(np.ptp(X[:, 1]), .01), 0, 1); ao = np.clip(.62 + .38 * (n[:, 1] * .5 + .5) + .10 * bas, 0, 1); ao = np.where((leg > 0) & (sw < .25), ao * .82, ao)
    return n, np.stack([leg, hd, np.clip(cl, 0, 1), np.clip(so, 0, 1)], 1), np.stack([ao, sw], 1)
F_ = os.path.join(meshbin.OUT, 'faune.json'); J_ = json.load(open(F_)) if os.path.exists(F_) else {}
qui = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else list(FAIRE)
for nom in qui:
    B, J = FAIRE[nom]()
    for l, tris in enumerate(TRI.get(nom, (1500, 300))):
        X, F = maille(B, tris); vol = np.einsum('ij,ij->i', X[F[:, 0]], np.cross(X[F[:, 1]], X[F[:, 2]])).sum(); F = F if vol > 0 else F[:, ::-1]; n, c, uv = attributs(B, J, X, F); t = meshbin.write('f_%s_%d' % (nom, l), [dict(mat='poil', v=X, n=n, uv=uv, c=c, f=F[:, ::-1])]); print('FAUNE', nom, l, t, 'triangles', X.min(0).round(2), X.max(0).round(2))
    J_[nom] = {k: (list(map(float, v)) if isinstance(v, tuple) else float(v)) for k, v in J.items()}
json.dump(J_, open(F_, 'w', newline='\n'), indent=1)
