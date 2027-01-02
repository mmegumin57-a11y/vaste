class_name Sols
## Nature du sol sous un point : route, pavés, piste, herbe, sable, neige, avec la pluie, les flaques, la neige tassée et le verglas. Une seule description pour le joueur, les adversaires et la circulation.
enum {ROUTE, HERBE, SABLE, NEIGE, PISTE, PAVES}
const FAMILLE := [0, 1, 2, 3, 1, 0] # famille de sons et de poussières : 0 dur, 1 terre, 2 sable, 3 neige
# adhérence, puis résistance au roulement : véhicule de route → tout-terrain ; mou : 0 = lâche d'un coup, 1 = glisse en douceur ; bosses (m), leur longueur (m) ; enfoncement des roues (m)
const T := [
	[1.00, 1.00, 0.010, 0.010, 0.00, 0.000, 3.0, 0.000], # route
	[0.66, 0.94, 0.085, 0.022, 0.50, 0.020, 2.4, 0.012], # herbe
	[0.52, 0.88, 0.160, 0.034, 0.90, 0.026, 6.5, 0.035], # sable
	[0.46, 0.78, 0.100, 0.032, 0.80, 0.014, 5.0, 0.045], # neige
	[0.80, 0.97, 0.024, 0.014, 0.55, 0.013, 1.7, 0.006], # piste
	[0.95, 0.97, 0.012, 0.012, 0.05, 0.005, 0.9, 0.000], # pavés
]
const DEMI := 6144.0; const COTE := 3072; const NB := 768 # carte de 12 km : demi-côté (m), carrés de 4 m, carrés de 16 m de bio.bin
static var RIZ := PackedVector2Array([Vector2(3120, 1900), Vector2(3480, 1700), Vector2(3900, 1640), Vector2(4260, 1480), Vector2(4700, 1700), Vector2(5020, 1880), Vector2(5260, 2320), Vector2(5000, 2640), Vector2(4860, 2960), Vector2(4420, 2900), Vector2(4180, 3060), Vector2(3900, 2780), Vector2(3720, 2500), Vector2(3260, 2320)]) # Rizières de Céladon : vertes, donc de l'herbe (tools/world/v3/terres.json)
const PLUIE_ROUTE := 0.12 # adhérence perdue sur route mouillée (0,24 rendait la pluie pénible)
const GLACE := 0.40 # adhérence perdue sur une plaque de verglas
const TASSEE := [0.60, 0.84] # adhérence de la neige tassée des routes de montagne : véhicule de route, tout-terrain
static var hum := 0.0 # humidité du sol, la même que celle qui fait briller la route
static var type := 0; static var mu := 1.0; static var res := 0.01; static var mou := 0.0; static var flaque := 0.0; static var neige := 0.0; static var boue := 0.0 # réponse de lire()
static var taches: Array[Dictionary] = [] # huile au sol : p place, r rayon ; posées par feu.gd
static func huile(p: Vector3) -> float: ## 0 à 1 : roue dans une flaque d'huile (les gouttes ne comptent pas)
	var k := 0.0; for t in taches: if t.has("r") and float(t.r) > 0.4: var e: Vector3 = p - t.p; if absf(e.y) < 1.5 and absf(e.x) < 1.6 and absf(e.z) < 1.6: k = maxf(k, smoothstep(float(t.r), float(t.r) * 0.75, Vector2(e.x, e.z).length()))
	return k
static var _p := PackedByteArray() # pistes et pavés, par carrés de 4 m
static var _bio: PackedByteArray; static var _br: PackedByteArray; static var _nb := 512
static func init() -> void:
	if not _p.is_empty(): return
	_p.resize(COTE * COTE); _bio = Donnees.lire("res://assets/world/bio.bin")
	var im: Image = (World.tex.noise as Texture2D).get_image(); if im.is_compressed(): im.decompress()
	im.clear_mipmaps(); im.convert(Image.FORMAT_RGBA8); _nb = im.get_width(); _br = im.get_data()
	for id: String in Reseau.R:
		var r: Dictionary = Reseau.R[id]; if not r.t in ["dirt", "pave"]: continue
		var P: PackedVector3Array = r.p; var o: PackedByteArray = r.o; var k := PISTE if r.t == "dirt" else PAVES; var ray: float = r.w * 0.5 + 1.0
		for i in P.size(): if o[i] == 0: _tampon(P[i], ray, k); if i + 1 < P.size() and P[i].distance_to(P[i + 1]) > 3.0: _tampon((P[i] + P[i + 1]) * 0.5, ray, k)
	for id: String in Reseau.R: # une route goudronnée qui croise une piste garde son goudron
		var r: Dictionary = Reseau.R[id]; if r.t in ["dirt", "pave"]: continue
		for q: Vector3 in r.p: if _p[_case(q.x, q.z)] != 0: _tampon(q, r.w * 0.5, ROUTE)
static func _case(x: float, z: float) -> int: return clampi(int((z + DEMI) * 0.25), 0, COTE - 1) * COTE + clampi(int((x + DEMI) * 0.25), 0, COTE - 1)
static func _tampon(c: Vector3, r: float, k: int) -> void:
	for j in range(floori((c.z - r + DEMI) * 0.25), floori((c.z + r + DEMI) * 0.25) + 1): for i in range(floori((c.x - r + DEMI) * 0.25), floori((c.x + r + DEMI) * 0.25) + 1):
		if i >= 0 and j >= 0 and i < COTE and j < COTE and Vector2(i * 4.0 - (DEMI - 2.0) - c.x, j * 4.0 - (DEMI - 2.0) - c.z).length() < r + 1.0: _p[j * COTE + i] = k
static func _bruit(x: float, z: float, e: float, c: int) -> float: # même image de bruit que les routes : les flaques de la conduite sont celles que l'on voit
	var fx := fposmod(x / e, 1.0) * _nb - 0.5; var fz := fposmod(z / e, 1.0) * _nb - 0.5; var ix := floori(fx); var iz := floori(fz); fx -= ix; fz -= iz; var x0 := posmod(ix, _nb); var x1 := posmod(ix + 1, _nb); var a := posmod(iz, _nb) * _nb; var b := posmod(iz + 1, _nb) * _nb
	return lerpf(lerpf(_br[(a + x0) * 4 + c], _br[(a + x1) * 4 + c], fx), lerpf(_br[(b + x0) * 4 + c], _br[(b + x1) * 4 + c], fx), fz) / 255.0
static func nature(p: Vector3, dur := false) -> int:
	var k := _p[_case(p.x, p.z)] if not _p.is_empty() else 0
	if k != 0: return k
	if dur or World.route(p.x, p.z) < 0.3: return ROUTE
	var b := World.biome(p.x, p.z); if b == 6 and p.x > 3100.0 and p.y > 2.5 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), RIZ): return HERBE
	return SABLE if b == 2 or b == 6 else NEIGE if b == 3 and p.y > 300.0 else HERBE
static func lire(p: Vector3, dur: bool, off: float, force := -1) -> int: ## remplit type, mu, res, mou, flaque, neige, boue ; renvoie la nature du sol
	type = force if force >= 0 else nature(p, dur); var t: Array = T[type]; mu = lerpf(t[0], t[1], off); res = lerpf(t[2], t[3], off); mou = t[4]; flaque = 0.0; neige = 0.0; boue = 0.0
	if type == ROUTE or type == PAVES or type == PISTE:
		if p.y > 250.0 and not _bio.is_empty() and force < 0: # neige tassée
			neige = smoothstep(0.35, 0.85, _bio[(clampi(int((p.z + DEMI) / 16.0), 0, NB - 1) * NB + clampi(int((p.x + DEMI) / 16.0), 0, NB - 1)) * 4] / 255.0)
			if neige > 0.0 and World.en_tunnel(p): neige = 0.0
			if neige > 0.0: neige *= lerpf(0.42, 1.0, smoothstep(-3.6, -0.6, World.route(p.x, p.z))) if type != PISTE else 1.0 # les roues dégagent le milieu, la neige reste sur les bords
			if neige > 0.0: mu = lerpf(mu, lerpf(TASSEE[0], TASSEE[1], off), neige); mou = lerpf(mou, 0.6, neige); res += 0.012 * neige; mu *= 1.0 - GLACE * World.verglas(p)
	if hum > 0.02:
		var h := hum * (1.0 - neige)
		match type:
			ROUTE, PAVES:
				mu *= 1.0 - PLUIE_ROUTE * h * (1.0 if type == ROUTE else 1.35)
				if h > 0.15: flaque = smoothstep(0.52, 0.60, _bruit(p.x + 13.3, p.z + 13.3, 19.0, 1) * 0.62 + _bruit(p.x, p.z, 5.0, 0) * 0.26 + 0.15 * h - 0.06) * h; res += 0.030 * flaque
			PISTE: boue = h; mu = lerpf(mu, lerpf(0.54, 0.84, off), h); res = lerpf(res, lerpf(0.075, 0.034, off), h); mou = lerpf(mou, 0.8, h)
			HERBE: boue = h * 0.6; mu *= 1.0 - lerpf(0.22, 0.12, off) * h; res *= 1.0 + 0.35 * h; mou = lerpf(mou, 0.75, h)
			SABLE: mu *= 1.0 + 0.06 * h; res *= 1.0 - 0.25 * h # mouillé, le sable se tasse
	return type
static func relief(p: Vector3) -> float: ## petites bosses du dernier sol lu, en mètres, moins l'enfoncement des roues
	var t: Array = T[type]; var a: float = t[5] * (1.0 - 0.7 * neige); if a == 0.0: return 0.0
	var k: float = TAU / t[6]; return a * 0.5 * (sin(p.x * k + 1.7 * sin(p.z * k * 0.37)) + sin(p.z * k * 0.87 + 1.3 * sin(p.x * k * 0.41) + 2.0)) - t[7] * (1.0 + 2.0 * boue)
