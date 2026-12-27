from vlib import *
# Roues : axe z, face visible vers +z. style : '5', '5d' (doubles), '10', 'mesh', 'acier', 'tt' (tout-terrain), 'aero', 'moto', 'cross', 'f1', 'retro'
def wheel(name, r, w, rim, style, mat=CHROME, q=1.):
    M = Mesh(); k = int(56 * q); h = w / 2; tr = r - rim; off = style in ('tt', 'cross'); sh = min(.04, tr * .45)
    p = [(-h * .80, rim - .004), (-h * .97, rim + tr * .16), (-h, rim + tr * .45), (-h * .96, r - sh), (-h * .86, r - sh * .30), (-h * .66, r - .004), (-h * .3, r), (0, r + .001), (h * .3, r), (h * .66, r - .004), (h * .86, r - sh * .30), (h * .96, r - sh), (h, rim + tr * .45), (h * .97, rim + tr * .16), (h * .80, rim - .004)]
    if style in ('moto', 'cross'): p = [(np.sin(a) * h, rim + (r - rim) * (.10 + .90 * np.cos(a) ** .62)) for a in np.linspace(-1.42, 1.42, 13)]
    M.lathe(p, (0, 0, 0), (0, 0, 1), k, TYRE)
    if off: # crampons
        n = int(2 * PI * r / .085); Z = np.array([-.72, -.25, .25, .72]) if style == 'tt' else np.array([-.55, 0, .55])
        for i in range(n):
            for j, z in enumerate(Z): a = (i + (j % 2) * .5) / n * 2 * PI; R = rot((0, 0, 1), a); rr = r + .004 - (abs(z) ** 2.2) * (.02 if style == 'tt' else .10 * w / .1 * .35); M.box(R @ A(rr, 0, 0) + A(0, 0, z * h), (.034, .044, w * (.20 if style == "tt" else .24)), TYRE, R)
    # jante : tonneau, lèvre
    f = h * .74; M.lathe([(-f, rim), (-f * .9, rim - .014), (-f * .4, rim - .040), (f * .45, rim - .036), (f * .86, rim - .016)], (0, 0, 0), (0, 0, 1), k, METAL if style != 'acier' else mat, ao=.55); M.lathe([(f * .84, rim - .020), (f * .98, rim - .014), (f * 1.04, rim - .003), (f * .98, rim + .006), (f * .86, rim + .002)], (0, 0, 0), (0, 0, 1), k, mat)
    F0 = M.F[-2]; # l'intérieur du tonneau est vu de dessous : deux faces
    M.F.append(F0[:, ::-1].copy()) ; hub = .052 if rim > .15 else .03; zf = f * .78; ri = rim - .010
    def spoke(a, w0, w1, z0=zf * .62, z1=zf * .92, t=.020, bow=0., m=mat, r0=hub * .7, tw=0.): s = np.linspace(0, 1, 7); rr = r0 + (ri - r0) * s; P = np.stack([rr * np.cos(a + tw * s ** 2), rr * np.sin(a + tw * s ** 2), z0 + (z1 - z0) * s ** 1.6 + bow * np.sin(PI * s)], 1); M.bar(P, mix(w0, w1, np.abs(s * 2 - .9) ** 1.5), t * (1.25 - .4 * s), m, (0, 0, 1), .4, False)
    if style == '5': [spoke(i * 2 * PI / 5, .058, .092, t=.034, bow=.010) for i in range(5)]
    elif style == '5d': [spoke(i * 2 * PI / 5 + s * .16, .030, .044, t=.030, tw=s * .12, bow=.006) for i in range(5) for s in (-1, 1)]
    elif style == '10': [spoke(i * 2 * PI / 10, .026, .038, z0=zf * .42, z1=zf * .98, t=.026) for i in range(10)]
    elif style == 'mesh': [spoke(i * 2 * PI / 10 + s * .02, .017, .022, z0=zf * .50, z1=zf * .96, t=.020, tw=s * .33) for i in range(10) for s in (-1, 1)]
    elif style == 'moto': [spoke(i * 2 * PI / 5 + s * .10, .015, .017, z0=.018, z1=.012, t=.020, tw=s * .12) for i in range(5) for s in (-1, 1)]
    elif style in ('cross', 'retro'):
        for i in range(36): a = i / 36 * 2 * PI; b = a + (.42 if i % 2 else -.42); z = (1 if i % 4 < 2 else -1) * hub * .9; M.tube([(hub * .9 * np.cos(b), hub * .9 * np.sin(b), z), (ri * np.cos(a), ri * np.sin(a), 0)], .0022, 4, CHROME, False)
        M.lathe([(-hub * 1.1, hub * .6), (-hub, hub), (hub, hub), (hub * 1.1, hub * .6)], (0, 0, 0), (0, 0, 1), 18, METAL)
    elif style == 'acier': M.lathe([(zf * .35, ri), (zf * .55, ri * .80), (zf * .30, ri * .62), (zf * .72, ri * .40), (zf * .78, .02), (zf * .78, .0005)], (0, 0, 0), (0, 0, 1), k, mat); [M.ball((ri * .72 * np.cos(a), ri * .72 * np.sin(a), zf * .44), (.018, .018, .006), RUBBER, 8) for a in np.arange(12) * PI / 6]
    elif style == 'tt': [spoke(i * 2 * PI / 6, .060, .070, z0=zf * .30, z1=zf * .72, t=.030, m=mat) for i in range(6)]; [M.tube([((rim - .012) * np.cos(a), (rim - .012) * np.sin(a), f * .96), ((rim - .012) * np.cos(a), (rim - .012) * np.sin(a), f * 1.12)], .007, 6, CHROME) for a in np.arange(18) * PI / 9]
    elif style == 'aero': M.lathe([(zf * .82, ri), (zf * .95, ri * .7), (zf * .92, ri * .3), (zf * .9, .0005)], (0, 0, 0), (0, 0, 1), k, GLOSS); [M.bar(np.stack([np.linspace(.05, ri * .97, 6) * np.cos(i * 2 * PI / 7 + np.linspace(0, .35, 6)), np.linspace(.05, ri * .97, 6) * np.sin(i * 2 * PI / 7 + np.linspace(0, .35, 6)), np.full(6, zf * .97)], 1), np.linspace(.05, .022, 6), .010, mat, (0, 0, 1), .4, False) for i in range(7)]
    elif style == 'f1': [M.lathe([(s * h * .985, rim + tr * .50), (s * h * 1.004, rim + tr * .56), (s * h * .985, rim + tr * .62)], (0, 0, 0), (0, 0, 1), k, ACCENT) for s in (-1, 1)]; M.lathe([(zf * .80, ri), (zf * .92, ri * .72), (zf * .84, ri * .25), (zf * .84, .0005)], (0, 0, 0), (0, 0, 1), k, METAL); [spoke(i * 2 * PI / 12, .012, .012, z0=zf * .86, z1=zf * .86, t=.012) for i in range(12)]
    if style not in ('cross', 'retro', 'moto'):
        M.lathe([(zf * .30, hub), (zf * .70, hub), (zf * .84, hub * .86), (zf * .86, .0005)], (0, 0, 0), (0, 0, 1), 20, mat, sharp=(1,)); M.lathe([(zf * .862, hub * .55), (zf * .90, hub * .45), (zf * .90, .0005)], (0, 0, 0), (0, 0, 1), 14, GLOSS); [M.ball((hub * .72 * np.cos(a), hub * .72 * np.sin(a), zf * .84), .0075, METAL, 6) for a in np.arange(5) * 2 * PI / 5]
        M.lathe([(-.012, rim * .74), (.012, rim * .74), (.012, rim * .42), (.012, rim * .34)], (0, 0, -h * .02), (0, 0, 1), k, DISC, sharp=(1,), ao=.55); M.lathe([(.012, rim * .345), (.030, rim * .33), (.030, .001)], (0, 0, -h * .02), (0, 0, 1), 20, RUBBER, sharp=(1,), ao=.5); M.lathe([(-h * .30, ri), (-h * .30, .001)], (0, 0, 0), (0, 0, 1), 24, RUBBER, ao=.25)
    else: [M.lathe([(-.003, rim * .52), (.003, rim * .52), (.003, rim * .30), (-.003, rim * .30), (-.003, rim * .52)], (0, 0, s * (h * .52 + .01)), (0, 0, 1), k, DISC, sharp=(1, 2, 3)) for s in ((-1, 1) if style == 'moto' else (1,))]; M.lathe([(-h * .62, .012), (-h * .62, hub * .95), (h * .62, hub * .95), (h * .62, .012)], (0, 0, 0), (0, 0, 1), 16, METAL, sharp=(1, 2))
    return save(name, M)
def anneau(name, r=.40, w=.20): # roue sans moyeu
    M = Mesh(); h = w / 2; a = np.linspace(-1.45, 1.45, 13); M.lathe([(np.sin(q) * h, .335 + (r - .335) * np.cos(q) ** .7) for q in a], (0, 0, 0), (0, 0, 1), 72, TYRE); M.lathe([(-h * .97, .337), (-h * .8, .318), (h * .8, .318), (h * .97, .337)], (0, 0, 0), (0, 0, 1), 72, GLOSS); M.F.append(M.F[-1][:, ::-1]); [M.rbox(rot((0, 0, 1), t) @ A(.327, 0, 0), (.012, .05, w * .7), .004, METAL, rot((0, 0, 1), t)) for t in np.arange(24) * PI / 12]; return save(name, M)
if __name__ == '__main__':
    anneau('r_lumen')
    for a in (('r_ville', .305, .185, .200, 'acier', METAL), ('r_berline', .335, .225, .225, '10'), ('r_sport', .340, .270, .245, '5d'), ('r_gt', .350, .300, .255, 'mesh', METAL), ('r_super', .355, .320, .262, '5', GLOSS), ('r_muscle', .345, .265, .200, '5'), ('r_tt', .415, .290, .220, 'tt', METAL), ('r_suv', .385, .270, .255, '10', GLOSS), ('r_aero', .350, .245, .250, 'aero'), ('r_f1a', .335, .300, .232, 'f1'), ('r_f1r', .345, .390, .232, 'f1'), ('r_retro', .300, .150, .185, 'acier', CHROME), ('r_camion', .500, .300, .290, 'acier', METAL), ('r_mav', .300, .120, .215, 'moto'), ('r_mar', .315, .185, .215, 'moto'), ('r_cav', .345, .085, .265, 'cross'), ('r_car', .335, .120, .235, 'cross'), ('r_scoot', .235, .105, .145, 'moto'), ('r_retromav', .325, .105, .235, 'retro'), ('r_retromar', .325, .140, .230, 'retro'), ('r_quad', .290, .220, .150, 'tt', METAL), ('r_kart', .140, .130, .070, 'acier', METAL), ('r_fils', .325, .175, .195, 'retro', CHROME), ('r_tt_r', .325, .245, .205, 'mesh', PAINT2), ('r_neon', .335, .330, .235, 'mesh', PAINT2), ('r_titan', .46, .34, .235, 'tt', GLOSS)): print(a[0], wheel(*a), end=' ')
