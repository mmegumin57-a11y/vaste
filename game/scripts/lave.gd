class_name Lave
## La lave du volcan : où elle est, à quelle hauteur, et ce qu'elle fait aux véhicules qui y tombent. Contours relevés sur la carte par tools/lave/lave.py.
const ZONE := Rect2(2055, -4644, 2665, 2204)
const VIDE := -9999.0
static var _c := {} # case de 32 m → tronçons [x, y, z, demi-largeur, x, y, z, demi-largeur]
static var _l := {} # lacs plats, case de 4 m → hauteur
static var _d: Array = [] # lac et bouches : [x, y, z, rayon]
static func _lire() -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/decor/lave.json")); _d = o.d
	for l: Array in o.get("l", []): for i in range(0, l[1].size(), 2): _l[Vector2i(l[1][i], l[1][i + 1])] = float(l[0])
	for l: Array in o.c: for i in l.size() - 1:
		var a: Array = l[i]; var b: Array = l[i + 1]; var s := PackedFloat32Array([a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3]]); var r: float = maxf(a[3], b[3]) + 1.0
		for x in range(floori((minf(a[0], b[0]) - r) / 32.0), floori((maxf(a[0], b[0]) + r) / 32.0) + 1): for z in range(floori((minf(a[2], b[2]) - r) / 32.0), floori((maxf(a[2], b[2]) + r) / 32.0) + 1):
			var k := Vector2i(x, z); if not _c.has(k): _c[k] = []
			_c[k].append(s)
static func niveau(x: float, z: float) -> float: ## hauteur de la lave en ce point, VIDE s'il n'y en a pas
	if not ZONE.has_point(Vector2(x, z)): return VIDE
	if _d.is_empty(): _lire()
	for d: Array in _d: if Vector2(x - d[0], z - d[2]).length_squared() < d[3] * d[3]: return d[1]
	var lac: float = _l.get(Vector2i(floori(x / 4.0), floori(z / 4.0)), VIDE); if lac > VIDE: return lac
	var y := VIDE; var bu := 0.92 # au-delà, la croûte du bord porte
	for s: PackedFloat32Array in _c.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		var a := Vector2(s[0], s[2]); var e := Vector2(s[4], s[6]) - a; var p := Vector2(x, z) - a; var k := clampf(p.dot(e) / e.length_squared(), 0.0, 1.0); var u := (p - e * k).length() / lerpf(s[3], s[7], k)
		if u < bu: bu = u; y = lerpf(s[1], s[5], k) - 1.45 * u * u * u * u
	return y
static func normale(x: float, z: float) -> Vector3:
	var h := niveau(x, z); var g := func(dx: float, dz: float) -> float: var a := niveau(x + dx, z + dz); var b := niveau(x - dx, z - dz); return ((a if a > VIDE else h) - (b if b > VIDE else h))
	return Vector3(-g.call(1.5, 0.0), 3.0, -g.call(0.0, 1.5)).normalized()
static var _t := 0.0
static func bruler(v: Vehicule, dt: float) -> void: ## voiture, moto ou quad du joueur : la lave colle, crève les pneus, met le feu, puis avale
	if _t < 0.0: _t = minf(_t + dt, 0.0); return # il vient d'être remis sur la route
	var g := v.global_position; if not ZONE.has_point(Vector2(g.x, g.z)): _t = 0.0; return
	var p := niveau(g.x, g.z) - g.y; if p < 0.12: _t = maxf(_t - dt, 0.0); return
	if _t == 0.0 and Engin.jeu: Engin.jeu.hud.annonce("Lave", "Sors vite, elle va avaler ton véhicule", "info", UI.ORANGE, 3.0)
	_t += dt; var m := v.mass; v.apply_central_force(-v.linear_velocity * m * (0.9 + 1.4 * minf(p, 1.5)))
	if p < 2.0: v.apply_central_force(Vector3.UP * m * clampf(9.81 * float(v.au_sol == 0) + (-0.22 - v.linear_velocity.y) * 7.0, 0.0, 30.0)); v.apply_torque(-v.angular_velocity * v.inert * 3.0) # épaisse : il s'enfonce lentement au lieu de tomber au fond
	v.degats = minf(v.degats + dt * 0.10, 1.0); if v.genre == "voiture" and not Vehicule.solide: v.chauffe = minf(v.chauffe + dt * 0.45, 0.94)
	var e: Effets = Engin.jeu.effets if Engin.jeu else null
	if e and randf() < dt * 40.0: var q := g + v.global_basis * Vector3(randf_range(-1, 1), 0, randf_range(-2.0, 2.0)); q.y = g.y + p; gicle(e, q, v.linear_velocity * 0.3, 1.0); if _t > 1.0: e.emettre(6, q, Vector3(0, 0.8, 0), 0.25, 0.9, 0.6, Color(0.30, 0.27, 0.25, 0.7), 1.2, 1.0)
	if _t > (0.35 if p > 2.0 else (4.0 if p > 0.7 else 7.0)) and Engin.jeu: _t = -2.5; Engin.jeu.hud.annonce("Avalé par la lave", "Il faut un engin fait pour ça", "info", UI.ORANGE, 4.0); Engin.jeu.replacer()
static func gicle(e: Effets, p: Vector3, v: Vector3, k: float) -> void: ## éclat de lave : gouttes brillantes, fumée lourde
	for i in 2: e.emettre(5, p, v + Vector3(randf_range(-1.6, 1.6), randf_range(1.6, 4.2), randf_range(-1.6, 1.6)) * k, randf_range(0.03, 0.07), 0.02, randf_range(0.5, 1.1), Color(1.0, randf_range(0.30, 0.55), 0.06, 1.0), -9.8, 0.3)
	if randf() < 0.45: e.emettre(9, p, v * 0.5 + Vector3(0, 0.9, 0), 0.35, 1.9 * k, 1.8, Color(0.13, 0.11, 0.10, 0.30), 0.5, 1.2)
