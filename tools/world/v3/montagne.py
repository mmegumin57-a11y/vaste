# V3 : le massif de Cimeblanche. Un cirque glaciaire (crête en fer à cheval jusqu'à 1240 m) autour du replat de la station à 720 m, un versant régulier vers la vallée et une route en lacets.
import numpy as np
from bruit import dedans, dist, fbm, spline, ss
def massif(X, Z, av, loin, S): # loin : distance aux routes existantes, qu'on ne touche pas
    YS, YB = S['y'], S['bas']; C = np.array([(x, y, z) for x, z, y in S['crete']], float); RP = np.array(S['replat'], float); PI = np.array(S['pied'], float); CO = np.array(S['cote'], float)
    n1, n2 = fbm(X / 210, Z / 210, 4, 92), fbm(X / 210, Z / 210, 4, 93); X1, Z1 = X + 34 * n1, Z + 34 * n2; dc, yc, sc = dist(spline(C, 26.), X1, Z1, 1500, True); yc = np.where(dc > 1e8, 0, yc)
    rp = dedans(RP, X, Z); dr = np.where(rp, 0, dist(np.vstack([RP, RP[:1]]), X, Z, 1700)); cir = dedans(np.vstack([C[:, [0, 2]], [[-500, -2880], [-560, -2790], [-590, -2650]]]), X1, Z1) | rp; large = fbm(X / 420, Z / 420, 3, 95)
    # dans le cirque : douce en bas, de plus en plus raide vers la crête, avec combes, ravines et barres rocheuses
    t = dr / np.maximum(dr + dc, 1); rav = np.maximum(0, .15 - np.abs(fbm(X / 190, Z / 190, 4, 94))) / .15; IN = YS + (yc - YS) * (.42 * t + .58 * t ** 2.1) + (30 * large - 26 * rav + 8 * fbm(X / 46, Z / 46, 3, 96)) * ss(.06, .4, t) * ss(1., .84, t)
    IN += 24 * ss(.52, .60, t + .1 * large) * ss(.80, .70, t) * ss(-.02, .14, fbm(X / 260, Z / 90, 3, 97))
    # dehors : au nord et à l'ouest, grandes parois à éperons jusqu'à la mer ; au sud, raccord raide à l'ancienne crête
    XC, ZC = X + 95 * fbm(X / 240, Z / 240, 4, 81) + 34 * fbm(X / 60, Z / 60, 3, 83), Z + 95 * fbm(X / 240, Z / 240, 4, 82) + 34 * fbm(X / 60, Z / 60, 3, 84); dm = dist(CO, XC, ZC, 1600); mer = dedans(np.vstack([CO, [[600, -4300], [-2900, -4300], [-2900, -2700]]]), XC, ZC); eros = lambda f, g, k: np.abs(fbm(sc / f + .35 * n1, dc / g, 3, k)); GR = np.maximum(0, 1 - eros(120, 900, 85) / .30); PE = np.maximum(0, 1 - eros(44, 420, 86) / .30) # grands couloirs et petites ravines, dans le sens de la pente
    u = dc / np.maximum(dc + dm, 1); ep = np.maximum(0, .2 - np.abs(fbm(sc / 150 + 3, u * 2.2, 4, 98))) / .2; ram = ss(30, 200, dc)
    PAR = yc * (.30 * (1 - u) + .70 * (1 - u) ** 1.7) - (70 * ep + 120 * GR ** 1.5 + 42 * PE - 60 - 40 * large) * ram * ss(1.02, .7, u) + 16 * fbm(X / 52, Z / 52, 4, 99) * ss(10, 90, dc) * ss(1, .9, u); PAR = np.where(mer, -dm * .55, PAR)
    SUD = yc - dc * (1.02 + .3 * large) - (78 * GR ** 1.5 + 30 * PE - 30) * ram + 14 * fbm(X / 60, Z / 60, 4, 99) * ss(10, 90, dc); s0 = S['abs_sud']; OUT = SUD + (PAR - SUD) * ss(s0 - 160, s0 + 160, sc); OUT = np.where(sc > sc[dc < 1e8].max() - 420, np.minimum(OUT, yc - .72 * dc + 9 * n1 - (74 * GR ** 1.4 + 40 * PE - 34) * ram + (20 * fbm(X / 64, Z / 64, 4, 104) + 5 * np.sin(dc / 9 + 5 * n2)) * ss(10, 80, dc)), OUT) # couloirs et vires : cette face était une dalle lisse de 400 m
    # versant de la route : pente régulière entre le replat et la vallée
    dp = dist(PI, X, Z, 1700); fl = ss(-700, -600, X) * ss(-10, -70, X - np.interp(Z, PI[::-1, 1], PI[::-1, 0])) * ss(-3120, -2990, Z); EST = YB + (YS - 1.5 - YB) * (1 - dr / np.maximum(dr + dp, 1)) + 6 * fbm(X / 85, Z / 85, 3, 90) * ss(0, 60, np.minimum(dr, dp)); sud = ss(-2520, -2440, Z); VE = np.vstack([PI, [[200, -3300], [-760, -3300], [-760, -2400]]]); dans = dedans(VE, X, Z)
    fl = fl * (1 - sud) + sud * dans * ss(10, 70, dp) * ss(-760, -640, X) # au sud, le pied tourne : la distance au contour remplace l'interpolation, qui y coupait la pente en un mur droit de 350 m
    EST += sud * ss(0, 70, np.minimum(dr, dp)) * (30 * fbm(X / 105, Z / 105, 4, 101) - 26 * PE); EST = np.where((fl > 0) | dans & (Z > -2520) & (X > -640), EST * fl + (1 - fl) * YB, -999)
    EST = np.where(~dans & (Z > -2520), YB - .5 - dp * (.80 + .25 * n1) + 10 * fbm(X / 40, Z / 40, 3, 102) * ss(0, 40, dp), EST); bord = np.hypot(np.maximum(0, X - np.interp(np.minimum(Z, -2690), PI[:4:-1, 1], PI[:4:-1, 0]) + 10), np.maximum(0, -3120 - Z)); EST = np.where((Z <= -2520) & (fl <= 0) & (X > -700), YB - .5 - bord * .8 + 8 * fbm(X / 40, Z / 40, 3, 103) * ss(0, 40, bord), EST) # sous le pied : éboulis jusqu'au terrain naturel
    px, pz, ph, pr = S['pic']; q = np.hypot(X - px, (Z - pz) * .8) + 26 * n1 + 14 * fbm(X / 40, Z / 40, 3, 87); PIC = ph - 1.05 * q - .0042 * np.maximum(0, q - .7 * pr) ** 2 - (60 * GR ** 1.5 + 34 * PE - 34) * ss(20, 130, q); IN, OUT = np.maximum(IN, PIC), np.maximum(OUT, PIC) # le pic, pyramide rocheuse au-dessus de l'arrivée du télésiège
    N = np.where(cir, np.where(rp, YS, IN), np.maximum(np.maximum(av, OUT), EST)); k = np.where(Z > -2600, ss(16, 140, loin), 1) * ss(330, 180, X); return av * (1 - k) + N * k, cir, rp
def lacets(H, x0, z0, S, y0): # chaque lacet suit la courbe de niveau qui monte à la pente voulue, puis tourne en épingle
    L = S['lacets']; sec = {}; xs = np.arange(-640, 200, 2.)
    def prof(z):
        j = int((z - z0) / 2)
        if j not in sec: h = H[j - 6:j + 7, int((-640 - x0) / 2):int((200 - x0) / 2)].mean(0); sec[j] = np.maximum.accumulate(np.convolve(np.pad(h, 8, 'edge'), np.ones(17) / 17, 'valid')[::-1])
        return sec[j]
    def ax(y, z): return float(np.interp(y, prof(z), xs[::-1])) # x où le versant passe à l'altitude y
    x, z, y = L['depart']; P = [(x, y, z)]; sens = -1; prev = None; pas = 6.; ep = []; r = L['r']
    for leg in range(14):
        zb = L['zn'] if sens < 0 else L['zs']; cur = [(x, y, z)]; fini = False
        while (z - zb) * sens < 0:
            z += sens * pas; xn = ax(y, z)
            if prev is not None: xn = min(xn, float(np.interp(z, *zip(*sorted((q[2], q[0]) for q in prev)))) - 2 * r)
            xn = x + np.clip(xn - x, -.62 * pas, .62 * pas); y += L['pente'] * float(np.hypot(pas, xn - x)); x = xn; cur.append((x, y, z))
            if y > S['y'] - 8 and sens < 0: fini = True; break
        A = np.array(cur); q = np.pad(A[:, 0], 8, 'reflect', reflect_type='odd'); A[:, 0] = np.convolve(q, np.ones(17) / 17, 'valid'); x = A[-1, 0]; P += [tuple(v) for v in A[1:]]
        if fini: break
        prev = [tuple(v) for v in A]; ep.append((x - r, z, y))
        for a in np.linspace(0, np.pi, 9)[1:]: P.append((x - r + r * np.cos(a), y + .055 * r * a, z + sens * r * np.sin(a)))
        x -= 2 * r; y += .055 * r * np.pi; sens = -sens
    return np.array(P), ep, sens
def flou(A, s): # flou gaussien simple, bords répétés
    r = int(3 * s + .5); k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum()
    for ax in (0, 1): B = np.pad(A, [(r, r) if a == ax else (0, 0) for a in (0, 1)], mode='edge'); A = sum(w * np.take(B, np.arange(A.shape[ax]) + q, axis=ax) for q, w in enumerate(k))
    return A
def sans_lames(H, X, Z, P, n=2): # au bord de la route, plus de pointe de roche mince laissée entre deux entailles : ce qui fait moins de 26 m de large est raboté. Forme ronde (octogone) et raccord flou : un carré laisse des coupes droites dans la pente
    def f(B, op):
        for a, b in ((1, 0), (0, 1), (1, 1), (1, -1)): B = op.reduce([np.roll(np.roll(B, a * k, 0), b * k, 1) for k in range(-n, n + 1)])
        return B
    H = np.asarray(H, float); O = f(f(H, np.minimum), np.maximum); d = dist(P, X, Z, 110); e = H - O; trop = np.clip((e - 5) / 6, 0, 1) * np.clip((105 - d) / 45, 0, 1)
    w = np.clip(flou(f(trop, np.maximum), 2.5), 0, 1) * np.clip((d - 9) / 8, 0, 1); return H * (1 - w) + flou(np.minimum(H, O + 2), 2.2) * w
def tailler(H, X, Z, P, w): # plate-forme le long de la route, puis talus rocheux : 45° au départ, qui s'ouvre en courbe jusqu'à rejoindre la montagne (pas de coupe nette), avec le grain de la roche d'origine
    d, y, _ = dist(P, X, Z, 100, True); g = np.maximum(0, d - w / 2 - 3.2); k = np.clip((g - 3) / 22, 0, 1); H = np.asarray(H, float)
    grain = np.clip(H - flou(H, 6.), -14, 14) * .55 + 16 * fbm(X / 75, Z / 75, 3, 13) + 17 * (.5 - np.abs(fbm(X / 42, Z / 42, 4, 11))) + 5 * fbm(X / 11, Z / 11, 2, 12); g = np.maximum(0, g + k * (15 * (.5 - 2 * np.abs(fbm(X / 48, Z / 48, 4, 14))) + 4 * fbm(X / 12, Z / 12, 2, 15))); ouv = np.maximum(0, g - 26) ** 2 * .045; bas, haut = y - .08 - g * .95 - ouv + grain * k, y - .08 + g * g / (g + 7) * 1.1 + ouv + grain * k
    R = np.where(d < 98, np.clip(H, bas, haut), H); c = np.clip(np.abs(R - H) / 6, 0, 1) * np.clip((g - 24) / 14, 0, 1) * (d < 98) # paroi : arêtes et vires où la neige tient
    return R + c * 3.7 * np.sin(R * 6.2832 / 25 + 5 * fbm(X / 70, Z / 70, 3, 16))
