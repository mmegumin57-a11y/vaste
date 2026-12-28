# V3 : emplacements et mesures des nouvelles zones (partagés par le relief et les bâtiments ; build/v3/plan.json en est la copie lue par Node).
ILE = dict(x0=-880, z0=3165, y=4.6, # tracé réel tourné d'un quart de tour : x = nord, z = est
    bassin=[(470, 150), (492, 238), (405, 330), (345, 352), (262, 392), (222, 388), (300, 290), (375, 212), (432, 160)], chenal=[(330, 270), (262, 215), (190, 150), (120, 60)],
    paddock=[(560, 215), (712, 232), (742, 640), (720, 700), (610, 700), (560, 520)], acces=[(1868, 262), (1800, 330), (1790, 420), (1740, 480), (1600, 505), (1450, 520), (1300, 560), (1180, 640), (1060, 712), (930, 742), (820, 735), (735, 690), (680, 640)])
CHATEAU = dict(c=(-2760, -260), r2=168, r1=318, y2=152, y1=96, porte=432, tour1=.60, tour2=.86, pitons=[(-3330, -560, 40, 118), (-3240, 170, 46, 134), (-2700, 370, 38, 104), (-2560, -800, 44, 126)])
CAPITALE = dict(c=(760, -2080), r=424, y=473.6, pente=.0745)
TERRASSES = dict(pyramides=(1600, 2290, 370, 1130), y_pyramides=106.)
SKI = dict(x0=-60, x1=-860, zs=-2590, bas=408., haut=800., village=(-60, 95, -2660, -2300), route=[(60, -1950), (112, -2010), (128, -2100), (120, -2200), (100, -2290), (62, -2350)],
    pistes={'verte': dict(l=44, c='verte', p=[(-430, -2475), (-400, -2380), (-300, -2330), (-205, -2375), (-120, -2420), (-52, -2430)]),
            'bleue': dict(l=46, c='bleue', p=[(-815, -2570), (-770, -2440), (-660, -2330), (-545, -2260), (-420, -2255), (-300, -2275), (-170, -2325), (-60, -2360)]),
            'rouge': dict(l=42, c='rouge', p=[(-822, -2600), (-700, -2590), (-590, -2530), (-480, -2540), (-370, -2585), (-250, -2560), (-140, -2510), (-55, -2490)]),
            'noire': dict(l=38, c='noire', p=[(-815, -2640), (-700, -2690), (-560, -2700), (-420, -2690), (-290, -2650), (-150, -2600), (-55, -2560)]),
            'parc': dict(l=40, c='parc', bosses=3.2, p=[(-600, -2850), (-470, -2830), (-340, -2790), (-220, -2720), (-120, -2660), (-52, -2620)])})
PERCHOIRS = [ # terrasses taillées dans la pente pour les grandes scènes de montagne et du volcan (nature.mjs) : scène, x, z, rayon ; relief.py cherche l'endroit le moins raide autour
    ('chateauFort', -2950, -1250, 50), ('monastere', -1500, -1950, 36), ('monastere', -2100, -1900, 36), ('monastere', -2350, -2400, 36), ('cercle', -2300, -1750, 32), ('templeRuine', -1300, -1700, 30), ('hameau', -1750, -1450, 42), ('chateauFort', -2600, -1700, 50), ('chateauFort', -1250, -2900, 50), ('radio', -2050, -2650, 38), ('observatoire', -1550, -2350, 20), ('tourGuet', -1700, -2700, 12), ('arcade', -1950, -2150, 36), ('abbaye', -2750, -2150, 48), ('colosse', -900, -3050, 20), ('templeRuine', -2900, -2700, 30),
    ('forge', 2650, -2100, 36), ('forge', 3400, -2350, 36), ('forge', 2400, -2900, 36), ('forge', 3350, -3250, 36), ('dragon', 3050, -2050, 36), ('dragon', 2350, -2500, 36), ('dragon', 3700, -2800, 36), ('geothermie', 2900, -1950, 34), ('geothermie', 3600, -2400, 34), ('geothermie', 2500, -3300, 34), ('cercle', 3250, -2050, 32), ('monastere', 2750, -3400, 36), ('colosse', 2500, -2350, 20), ('colosse', 3500, -2950, 20), ('tourGuet', 2250, -2300, 12), ('templeJungle', 2600, -2700, 46)]
SITES = [dict(n='arkaine', x=3130, z=15, r=140, b=40)] # rempli par zone : x, z, r, y éventuel, b = raccord
ROUTES = [
    dict(id='pyramides', nom='Piste des Pyramides', t='road', w=8, de='desert', vers='sables', p=[(1905, 280), (1960, 345), (2010, 440), (2090, 540), (2130, 660), (2170, 790), (2250, 900), (2310, 1000), (2400, 1090)]),
    dict(id='piste_canyon', nom='Piste du Grand Canyon', t='dirt', w=6.5, de='canyon', p=[(2478, -250), (2560, -262), (2660, -300), (2760, -300), (2880, -275), (3000, -320), (3085, -395)], pente=.13),
    dict(id='arkaine', nom='Voie d’Arkaïne', t='dirt', w=8, de='piste_desert', p=[(3000, 160), (3035, 130), (3080, 108), (3130, 100)])]
