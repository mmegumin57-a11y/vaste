class_name Entretien extends Node3D
## Usure et entretien : essence ou batterie, saleté de la carrosserie, crevaison, stations Hélios (plein, lavage, réparation) et dépannage. Jamais en course. Stations : assets/decor/stations.json (centre des pompes, sens de la piste).
const AUTONOMIE := 250000.0 # réglé pour environ 200 km de conduite normale avec un plein, ralenti du moteur compris (50 à 130 km/h)
const RESERVE := 0.15
const PRIX_PLEIN := 60; const PRIX_LAVAGE := 25; const PRIX_REPARATION := 80; const PRIX_DEPANNAGE := 40
const PORTIQUE := -18.0 # place du portique de lavage, comptée depuis les pompes
const LARG := 1.95; const HAUT := 3.0; const COURSE := 3.1 # demi-largeur et hauteur du portique, longueur parcourue de chaque côté
const BOUE := Vector3(0.110, 0.070, 0.040); const POUSSIERE := Vector3(0.30, 0.225, 0.145); const SABLE := Vector3(0.46, 0.34, 0.20); const NEIGE := Vector3(0.70, 0.74, 0.80); const SEL := Vector3(0.42, 0.42, 0.41); const CRASSE := Vector3(0.15, 0.135, 0.115)
var jeu: Node; var L: Array[Dictionary] = []; var vues := {}; var t_ := 0.0
var tache := ""; var t := 0.0; var duree := 0.0; var de := 0.0; var a := 0.0; var st: Dictionary = {} # travail en cours : « plein » ou « lavage »
var tuyau: MeshInstance3D; var geste := ""; var alerte := 0; var t_gps := 0.0; var t_note := 0.0; var vu: Vehicule
static func roule(v: Vehicule) -> bool: return is_instance_valid(v) and v.eng == null and v.genre in ["voiture", "moto", "quad"]
static func elec(v: Vehicule) -> bool: return v.c.son == "elec"
static func lire(v: Vehicule) -> void: ## retrouve l'état enregistré d'un véhicule possédé ; les autres ont un réservoir au hasard
	if v.has_meta("ent"): return
	v.set_meta("ent", true)
	if not roule(v): return
	if v.has_meta("auto"): v.ess = randf_range(0.35, 0.95); return
	var p: Dictionary = Sauve.perso(v.id); v.ess = clampf(float(p.get("ess", 1.0)), 0.0, 1.0); v.secours = bool(p.get("roue", true)); v.sale = clampf(float(p.get("sale", 0.0)), 0.0, 1.0)
	var k: Array = p.get("salec", [CRASSE.x, CRASSE.y, CRASSE.z]); v.sale_c = Vector3(k[0], k[1], k[2]); peindre(v)
static func au_garage(id: String) -> void: ## sortie du garage : lavée, roue de secours remise ; l'essence, elle, se fait en station
	if not Sauve.d.poss.has(id): return
	var p: Dictionary = Sauve.d.poss[id]; p["roue"] = true; p["sale"] = 0.0
static func peindre(v: Vehicule) -> void: v.m.regle("sale", v.sale); v.m.regle("sale_c", v.sale_c); v.sale_vu = v.sale; v.sale_cv = v.sale_c
func _garder(v: Vehicule) -> void:
	if v != jeu.mien or not Sauve.d.poss.has(v.id): return
	var p: Dictionary = Sauve.d.poss[v.id]; p["ess"] = snappedf(v.ess, 0.001); p["roue"] = v.secours; p["sale"] = snappedf(v.sale, 0.01); p["salec"] = [snappedf(v.sale_c.x, 0.001), snappedf(v.sale_c.y, 0.001), snappedf(v.sale_c.z, 0.001)]
func _ready() -> void:
	for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/decor/stations.json")):
		var u := Vector3(e.u[0], 0, e.u[1]).normalized(); var p := Vector3(e.p[0], e.p[1], e.p[2]); L.append({n = e.n, p = p, u = u, w = Vector3.UP.cross(u), l = p + u * PORTIQUE + Vector3.UP.cross(u) * float(e.get("z", 0.0)), z = float(e.get("z", 0.0))})
		jeu.reperes.append({"i": "pompe", "p": Vector2(p.x, p.z), "c": UI.ORANGE, "bord": false})
func occupe() -> bool: return tache != ""

# --- à chaque image ---
func maj(dt: float) -> void:
	t_ -= dt; if t_ <= 0.0: t_ = 0.5; _montrer()
	var v: Vehicule = jeu.veh if is_instance_valid(jeu.veh) else null
	if tache != "" and (v == null or v != vu or jeu.courses.etat != ""): _arreter()
	if not roule(v): return
	if v != vu: vu = v; alerte = 0; t_gps = 0.0
	if tache != "": _travail(v, dt)
	t_gps = maxf(t_gps - dt, 0.0)
	if jeu.courses.etat == "" and not jeu.piste.actif:
		_consommer(v, dt); _salir(v, dt); t_note -= dt
		if t_note <= 0.0: t_note = 1.0; _garder(v)
	else: v.moteur_on = true
	if absf(v.sale - v.sale_vu) > 0.008 or v.sale_c.distance_squared_to(v.sale_cv) > 0.0002: peindre(v)
func _consommer(v: Vehicule, dt: float) -> void:
	if not bool(Sauve.d.reglages.get("essence", true)): v.ess = 1.0; v.moteur_on = true; return
	var avant := v.ess
	if tache != "plein" and v.moteur_on: v.ess = maxf(v.ess - dt * (absf(v.vit) / AUTONOMIE * (0.55 + 0.9 * maxf(v.gaz, 0.0)) + 1.0 / 40000.0 + (1.0 / 400.0 if v.pousse else 0.0)), 0.0)
	v.moteur_on = v.ess > 0.0; if v.ess > RESERVE + 0.02: alerte = 0
	if v.ess <= 0.0 and alerte < 2:
		alerte = 2; if avant > 0.0: Sons.son("refus", 0.5)
		jeu.hud.annonce("Batterie vide" if elec(v) else "Panne sèche", "Arrête-toi, puis appelle le dépannage", "pompe", UI.ROUGE, 5.0)
	elif v.ess < RESERVE and alerte < 1 and tache == "":
		alerte = 1; t_gps = 12.0; var s := pres(v.global_position)
		if v.global_position.distance_to(s.p) > 60.0: jeu.hud.annonce("Batterie faible" if elec(v) else "Réserve", "Station Hélios à %s" % _dist(v.global_position.distance_to(s.p)), "pompe", UI.ORANGE, 5.0)
static func _dist(m: float) -> String: return "%d m" % (int(m / 50.0) * 50) if m < 950.0 else ("%.1f km" % (m / 1000.0)).replace(".", ",")
func pres(p: Vector3) -> Dictionary: ## station la plus proche
	var b: Dictionary = L[0]; for s in L: if p.distance_squared_to(s.p) < p.distance_squared_to(b.p): b = s
	return b
func _salir(v: Vehicule, dt: float) -> void: ## les roues projettent ce qu'il y a au sol ; la pluie et l'eau rincent
	var s := v.linear_velocity.length(); var p := v.global_position; var froid := World.biome(p.x, p.z) == 3
	if v.immerge > 0.2: v.sale = maxf(v.sale - dt / 6.0, minf(v.sale, 0.08))
	if v.mouille > 0.25 and not froid: v.sale = maxf(v.sale - dt * v.mouille / 110.0, minf(v.sale, 0.25))
	if not froid and v.sale_c.z > 0.5: v.sale = maxf(v.sale - dt / 70.0, 0.0) # la neige fond
	if v.au_sol == 0 or s < 1.5: return
	var n := v.wp.size(); var boue := 0.0; for i in n: boue = maxf(boue, v.sbo[i])
	var c := CRASSE; var long := 40000.0; var haut := 0.40 # couleur, mètres pour salir à fond, saleté atteinte
	match v.surface:
		1: c = POUSSIERE; long = 2600.0; haut = 0.75
		2: c = SABLE; long = 2000.0; haut = 0.80
		3: c = NEIGE; long = 1100.0; haut = 0.85
		_: if froid and p.y > 250.0: c = SEL; long = 3000.0; haut = 0.65
	if v.surface == 1 and Sols.hum > 0.45: c = BOUE; long = 900.0; haut = 1.0
	if boue > 0.15: c = BOUE; long = 380.0 / boue; haut = 1.0
	var q := s * dt / long; if v.sale < haut: v.sale = minf(v.sale + q, haut)
	v.sale_c = v.sale_c.lerp(c, clampf(q / maxf(v.sale, 0.05), 0.0, 1.0))

# --- ce qu'on peut faire ici ---
func _ici(v: Vehicule) -> String: ## « pompes », « portique » ou rien
	st = pres(v.global_position); var d: Vector3 = v.global_position - st.p; if absf(d.y) > 3.0 or d.length() > 40.0: return ""
	var x := d.dot(st.u); var z := d.dot(st.w)
	if absf(x) < 9.5 and absf(z) < 7.5: return "pompes"
	return "portique" if absf(x - PORTIQUE) < 3.5 and absf(z - float(st.z)) < 3.0 else ""
func invite(v: Vehicule) -> String: ## phrase proposée au joueur, et geste prêt pour la touche
	geste = ""; if not roule(v) or jeu.courses.etat != "" or jeu.piste.actif: return ""
	if tache == "plein": geste = "stop"; return "%d %% · Arrêter" % int(v.ess * 100.0)
	if tache != "": return ""
	if v.linear_velocity.length() < 1.2 and v.au_sol > 0:
		var ou := _ici(v); var plat := v.creve.has(true)
		if ou == "pompes":
			if v.ess < 0.97: geste = "plein"; return "%s · %d crédits" % ["Recharger" if elec(v) else "Plein", _prix(v)]
			if plat or v.abime or v.degats > 0.12: geste = "reparer"; return "Réparer · %d crédits" % PRIX_REPARATION
		elif ou == "portique" and v.sale > 0.04: geste = "laver"; return "%s · %d crédits" % ["Lavage" if _passe(v) else "Lavage au jet", PRIX_LAVAGE]
		if plat and v.secours and v.genre == "voiture": geste = "roue"; return "Changer la roue"
		if plat or v.ess <= 0.0: geste = "depanner"; return "Dépannage · %d crédits" % PRIX_DEPANNAGE
	if t_gps > 0.0 and v.ess > 0.0 and v.ess < RESERVE and jeu.but == Vector3.INF: geste = "gps"; return "Aller à la station"
	return ""
func _prix(v: Vehicule) -> int: return maxi(int(ceilf((1.0 - v.ess) * PRIX_PLEIN * (0.5 if elec(v) else 1.0))), 1)
func _passe(v: Vehicule) -> bool: ## assez étroit et bas pour les rouleaux
	return v.genre == "voiture" and float(v.d.la) < 2.45 and float(v.d.h) < 2.6
func agir(v: Vehicule) -> void:
	match geste:
		"stop": _arreter()
		"gps": t_gps = 0.0; jeu.itineraire(pres(v.global_position).p)
		"plein":
			var k := _prix(v); var but := 1.0
			if not Sauve.d.infini and int(Sauve.d.credits) < k: but = v.ess + (1.0 - v.ess) * float(Sauve.d.credits) / k; k = int(Sauve.d.credits)
			if k <= 0 and not Sauve.d.infini: _refus(); return
			Sauve.payer(k); de = v.ess; a = but; _commencer(v, "plein", 1.2 + 4.2 * (a - de)); _tuyau(v)
		"laver":
			if not Sauve.payer(PRIX_LAVAGE): _refus(); return
			de = v.sale; _commencer(v, "lavage", 9.0 if _passe(v) else 6.0)
			if _passe(v): _aligner(v)
		"reparer":
			if Sauve.payer(PRIX_REPARATION): _noir(v, func() -> void: v.reparer(); v.secours = true, "Comme neuve", "Roue de secours remise")
			else: _refus()
		"roue": _noir(v, func() -> void: _regonfler(v); v.secours = false, "Roue changée", "Passe à une station pour en retrouver une")
		"depanner":
			var paye := Sauve.payer(PRIX_DEPANNAGE) # sans argent, le dépannage est offert : on n'est jamais bloqué
			_noir(v, func() -> void: _regonfler(v); v.ess = maxf(v.ess, 0.30), "Dépannage terminé", "Bonne route" if paye else "Offert par Hélios")
func _refus() -> void: Sons.son("refus", 0.5); jeu.hud.annonce("Pas assez de crédits", "", "credit", UI.ROUGE, 2.5)
static func _regonfler(v: Vehicule) -> void: v.creve.fill(false); v.recontroler()
func _noir(v: Vehicule, f: Callable, titre: String, detail: String) -> void:
	if tache != "": return
	_commencer(v, "noir", 99.0); await jeu.hud.fondu(1.0, 0.3)
	if is_instance_valid(v): f.call(); alerte = 0; _garder(v); Sons.son("tole1", 0.35)
	await get_tree().create_timer(0.7).timeout; tache = ""; jeu.hud.fondu(0.0, 0.4); jeu.hud.annonce(titre, detail, "coche", UI.VERT, 3.0)
func depanne(v: Vehicule) -> void: ## touche R : toujours gratuit, juste de quoi repartir
	if roule(v): v.ess = maxf(v.ess, 0.12); v.moteur_on = true; alerte = mini(alerte, 1)

# --- plein et lavage ---
func _commencer(v: Vehicule, q: String, d_: float) -> void: tache = q; t = 0.0; duree = d_; vu = v; v.gaz = 0.0; v.frein = 0.0; v.dir = 0.0; v.main = 1.0; v.turbo = false
func _arreter() -> void:
	if tache == "noir": return
	if tache == "plein" and is_instance_valid(vu) and vu.ess < a - 0.01 and not Sauve.d.infini: Sauve.gagner(int((a - vu.ess) * PRIX_PLEIN * (0.5 if elec(vu) else 1.0))) # le reste est rendu
	if is_instance_valid(tuyau): tuyau.queue_free()
	if tache == "lavage": for i: int in vues: _porter(vues[i], COURSE, 1.0); vues[i].solide.collision_layer = 1
	if is_instance_valid(vu): _garder(vu)
	tache = ""; Sauve.note()
func _travail(v: Vehicule, dt: float) -> void:
	t += dt; v.gaz = 0.0; v.frein = 0.0; v.main = 1.0; v.dir = 0.0; var k := clampf(t / duree, 0.0, 1.0)
	if tache == "plein":
		v.ess = maxf(v.ess, lerpf(de, a, clampf((t - 0.6) / (duree - 1.0), 0.0, 1.0)))
		if k >= 1.0:
			v.ess = a; _arreter(); Sons.son("ok", 0.4)
			if a > 0.99: jeu.hud.annonce("Batterie pleine" if elec(v) else "Réservoir plein", "", "pompe", UI.VERT, 2.2)
			else: _refus()
	elif tache == "lavage":
		v.sale = minf(v.sale, de * (1.0 - smoothstep(0.12, 0.92, k))); _eau(v, k)
		if k >= 1.0: v.sale = 0.0; peindre(v); jeu.hud.annonce("Toute propre", "", "eclat", UI.VERT, 2.2); Sons.son("ok", 0.4); _arreter()
func _aligner(v: Vehicule) -> void: ## la voiture est amenée au milieu de la piste, comme sur un tapis
	var f := -v.global_basis.z; var u: Vector3 = st.u if f.dot(st.u) > 0.0 else -st.u; var p: Vector3 = st.l; p.y = maxf(p.y, v.global_position.y) + 0.04; v.poser(p, atan2(-u.x, -u.z)); jeu.cam.coupe = true
func _eau(v: Vehicule, k: float) -> void:
	var e: Effets = jeu.effets; var i := L.find(st); var g: Dictionary = vues.get(i, {}); var x := COURSE * cos(k * TAU * 2.0); var rouleaux := _passe(v)
	if rouleaux and not g.is_empty(): g.solide.collision_layer = 0; _porter(g, x, 1.0 - smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.92, 1.0, k)), v)
	for n in 5 if World.hq else 3:
		var cote := signf(randf() - 0.5); var o: Vector3
		if rouleaux: o = st.l + st.u * x + st.w * (cote * (LARG - 0.25)) + Vector3.UP * randf_range(0.4, 2.4)
		else: o = v.global_transform * Vector3(cote * (float(v.d.la) * 0.5 + 1.3), randf_range(0.8, 2.0), lerpf(-0.5, 0.5, fposmod(k * 3.0, 1.0)) * float(v.d.l))
		var vers := (v.global_position + Vector3.UP * randf_range(0.3, float(v.d.h)) + v.global_basis.z * v.global_basis.z.dot(o - v.global_position) - o).normalized()
		e.emettre(3, o, vers * (5.0 if rouleaux else 9.0) + Vector3(randf() - 0.5, randf(), randf() - 0.5) * (1.0 if rouleaux else 0.5), 0.05, 0.45 if rouleaux else 0.22, 0.55 if rouleaux else 0.35, Color(0.88, 0.94, 1.0, 0.55 if rouleaux else 0.40), -4.0, 1.4)
		if n < 2: e.emettre(0, v.global_position + v.global_basis * Vector3(cote * float(v.d.la) * 0.5, randf_range(0.2, float(v.d.h)), randf_range(-0.5, 0.5) * float(v.d.l)), Vector3.UP * 0.2, 0.2, 0.9, 0.9, Color(0.95, 0.97, 1.0, 0.16), 0.1)
func _tuyau(v: Vehicule) -> void: ## du pistolet accroché à la pompe la plus proche jusqu'à la trappe
	var b := Vector3.INF
	for x: float in [-6.0, 6.0]:
		for z: float in [-1.4, 1.4]: var p: Vector3 = st.p + st.u * x + st.w * z + Vector3.UP * 1.25; if v.global_position.distance_to(p) < v.global_position.distance_to(b): b = p
	var c := signf((v.global_transform.affine_inverse() * b).x); var f := v.global_transform * Vector3(c * float(v.d.la) * (0.47 if v.genre == "voiture" else 0.2), float(v.d.h) * 0.55, float(v.d.l) * (0.30 if v.genre == "voiture" else 0.02)); var sort := v.global_basis.x * c
	b += (Vector3(f.x, b.y, f.z) - b).normalized() * 0.30; if b.distance_to(f) > 9.0: return
	var o := SurfaceTool.new(); o.begin(Mesh.PRIMITIVE_TRIANGLES); var P: Array[Vector3] = []; var bas := minf(b.y, f.y) - 0.75; var m := (b + f) * 0.5; m.y = bas
	for i in 21: var q := i / 20.0; P.append(b.bezier_interpolate(b.lerp(m, 0.9) + Vector3.DOWN * 0.3, f + sort * 0.75 + Vector3.DOWN * 0.55, f + sort * 0.12, q))
	for i in 20: _tube(o, P[i], P[i + 1], 0.024, 7, Color(0.03, 0.03, 0.035))
	_tube(o, f + sort * 0.30 + Vector3.DOWN * 0.10, f + sort * 0.10, 0.045, 8, Color(0.85, 0.28, 0.06)); _tube(o, f + sort * 0.12, f - sort * 0.10, 0.016, 6, Color(0.5, 0.5, 0.52))
	tuyau = MeshInstance3D.new(); tuyau.mesh = o.commit(); tuyau.material_override = _mat(0.5); add_child(tuyau); Sons.son("porte_ok", 0.4)

# --- portique de lavage ---
static func _mat(r: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = false; m.roughness = r; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
static func _tri(o: SurfaceTool, P: Array, n: Vector3, c: Color) -> void: for p: Vector3 in P: o.set_normal(n); o.set_color(c); o.add_vertex(p)
static func _tube(o: SurfaceTool, p: Vector3, q: Vector3, r: float, n: int, c: Color) -> void:
	var d := (q - p).normalized(); var u := (Vector3.RIGHT if absf(d.x) < 0.7 else Vector3.UP).cross(d).normalized(); var w := d.cross(u)
	for i in n:
		var A := u * cos(TAU * i / n) + w * sin(TAU * i / n); var B := u * cos(TAU * (i + 1) / n) + w * sin(TAU * (i + 1) / n); _tri(o, [p + A * r, q + B * r, p + B * r, p + A * r, q + A * r, q + B * r], (A + B).normalized(), c)
static func _boite(o: SurfaceTool, p: Vector3, s: Vector3, c: Color) -> void:
	for x: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.RIGHT, Vector3.UP]]:
		for g: float in [-1.0, 1.0]: var n: Vector3 = x[0] * g; var h := s * 0.5; var f := p + n * h; var i: Vector3 = x[1] * h; var j: Vector3 = x[2] * h; _tri(o, [f - i - j, f + i - j, f + i + j, f - i - j, f + i + j, f - i + j], n, c)
static func _brosse(h: float, r: float) -> ArrayMesh: ## rouleau : lanières souples autour d'un axe
	var o := SurfaceTool.new(); o.begin(Mesh.PRIMITIVE_TRIANGLES); _tube(o, Vector3.ZERO, Vector3.UP * h, 0.05, 8, Color(0.3, 0.31, 0.33)); var k := int(h / 0.075); var r_ := RandomNumberGenerator.new(); r_.seed = 5
	for j in k:
		for i in 22:
			var y := (j + r_.randf()) * h / k; var g := TAU * (i + r_.randf()) / 22.0; var d := Vector3(cos(g), 0, sin(g)); var e := Vector3(-d.z, 0, d.x); var q := r * r_.randf_range(0.82, 1.02); var l := r_.randf_range(0.03, 0.05)
			var c := Color(0.015, 0.075, 0.27).lerp(Color(0.55, 0.12, 0.02), smoothstep(0.13, 0.10, absf(y / h - 0.5))) * r_.randf_range(0.55, 1.25); c.a = 1.0; var b := d * 0.05 + Vector3.UP * y; var m := d * q * 0.6 + e * 0.05 + Vector3.UP * (y + 0.01); var f := d * q + e * 0.16 + Vector3.UP * (y - r_.randf_range(0.03, 0.10)); var w := Vector3.UP * l; var nn := (d + Vector3.UP * 0.4).normalized() # lanière courbée par la rotation, bout qui retombe
			_tri(o, [b + w, b - w, m - w, b + w, m - w, m + w, m + w, m - w, f - w * 0.7, m + w, f - w * 0.7, f + w * 0.7], nn, c)
	return o.commit()
var _mp: ArrayMesh; var _mr: ArrayMesh; var _bv: ArrayMesh; var _bh: ArrayMesh; var _m1: StandardMaterial3D; var _m2: StandardMaterial3D
func _formes() -> void:
	if _mp: return
	_m1 = _mat(0.42); _m2 = _mat(0.95); _bv = _brosse(2.25, 0.52); _bh = _brosse(2.5, 0.42); var o := SurfaceTool.new(); o.begin(Mesh.PRIMITIVE_TRIANGLES); var bl := Color(0.82, 0.83, 0.82); var org := Color(0.80, 0.13, 0.015); var gr := Color(0.10, 0.105, 0.115)
	for s: float in [-1.0, 1.0]: # montants, bandeau, buses
		_boite(o, Vector3(s * (LARG + 0.24), HAUT * 0.5 + 0.05, 0), Vector3(0.42, HAUT, 0.95), bl); _boite(o, Vector3(s * (LARG + 0.24), 0.32, 0), Vector3(0.45, 0.42, 1.0), gr); _boite(o, Vector3(s * (LARG + 0.24), 1.9, 0), Vector3(0.44, 0.16, 0.97), org); _tube(o, Vector3(s * (LARG - 0.02), 0.5, 0.40), Vector3(s * (LARG - 0.02), 2.7, 0.40), 0.025, 6, Color(0.5, 0.5, 0.52))
	_boite(o, Vector3(0, HAUT + 0.28, 0), Vector3(2.0 * LARG + 0.95, 0.56, 1.05), org); _boite(o, Vector3(0, HAUT + 0.02, 0), Vector3(2.0 * LARG + 0.90, 0.06, 0.98), bl); _mp = o.commit()
	o = SurfaceTool.new(); o.begin(Mesh.PRIMITIVE_TRIANGLES); for s: float in [-1.0, 1.0]: _boite(o, Vector3(s * (LARG + 0.24), 0.03, 0), Vector3(0.10, 0.06, 2.0 * COURSE + 1.4), Color(0.42, 0.43, 0.45))
	_mr = o.commit()
func _montrer() -> void:
	var c: Vector3 = jeu.cam.global_position
	for i in L.size():
		var o := (L[i].l as Vector3).distance_to(c) < (260.0 if World.hq else 150.0)
		if o and not vues.has(i): vues[i] = _dessine(L[i])
		elif not o and vues.has(i): vues[i].n.queue_free(); vues.erase(i)
		if vues.has(i) and not vues[i].pose: _caler(L[i], vues[i])
func _caler(s: Dictionary, g: Dictionary) -> void: ## pose le portique sur le vrai sol, dès que celui-ci est chargé : certaines aires sont en pente
	var es := get_world_3d().direct_space_state; var H := []
	for q: Vector2 in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -2.2), Vector2(0, 2.2)]:
		var o: Vector3 = s.l + s.u * q.x + s.w * q.y; var r := PhysicsRayQueryParameters3D.create(o + Vector3.UP * 2.2, o + Vector3.DOWN * 1.5, 17); r.exclude = [g.solide.get_rid()]; var h := es.intersect_ray(r)
		if h.is_empty() or not h.collider is StaticBody3D: return
		H.append(h.position)
	var y := ((H[2] as Vector3) - (H[3] as Vector3)).cross((H[1] as Vector3) - (H[0] as Vector3)).normalized(); if y.y < 0.0: y = -y
	if y.y < 0.97: return
	g.pose = true; s.l.y = (H[0].y + H[1].y + H[2].y + H[3].y) * 0.25; var x: Vector3 = (s.w - y * y.dot(s.w)).normalized(); (g.n as Node3D).global_transform = Transform3D(Basis(x, y, x.cross(y)), s.l)
func _dessine(s: Dictionary) -> Dictionary:
	_formes(); var n := Node3D.new(); add_child(n); n.global_transform = Transform3D(Basis(s.w, Vector3.UP, s.w.cross(Vector3.UP)), s.l); var pt := Node3D.new(); n.add_child(pt); var g := {n = n, pt = pt, b = [], pose = false}
	_piece(n, _mr, _m1); _piece(pt, _mp, _m1); for x: float in [-1.0, 1.0]: g.b.append(_piece(pt, _bv, _m2))
	g.b.append(_piece(pt, _bh, _m2)); var c := StaticBody3D.new(); c.collision_layer = 1; c.collision_mask = 0; pt.add_child(c); g.solide = c
	for x: float in [-1.0, 1.0]: var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.45, HAUT, 1.0); f.shape = b; f.position = Vector3(x * (LARG + 0.24), HAUT * 0.5, 0); c.add_child(f)
	_porter(g, COURSE, 1.0); return g
static func _piece(p: Node3D, m: Mesh, mt: Material) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mt; p.add_child(q); return q
func _porter(g: Dictionary, x: float, leve: float, v: Vehicule = null) -> void: ## place le portique le long des rails ; leve = 1 : rouleaux rangés
	(g.pt as Node3D).position.z = x * (g.n.global_basis.z.dot(st.u) if not st.is_empty() else 1.0); var dl := 0.0; var h := 1.5
	if v: dl = absf(x) - float(v.d.l) * 0.5; h = lerpf(float(v.d.h) * 0.62, float(v.d.h), smoothstep(float(v.d.l) * 0.42, float(v.d.l) * 0.12, absf(x)))
	var cote := lerpf((float(v.d.la) * 0.5 if v else 1.0) + 0.30, LARG - 0.12, leve); if v and dl > 0.0: cote = lerpf(cote, 0.62, smoothstep(0.0, 0.5, dl) * (1.0 - leve)) # il se referme devant et derrière
	var tr := t * 9.0
	for i in 2: var b: MeshInstance3D = g.b[i]; b.transform = Transform3D(Basis(Vector3.UP, tr * (1.0 if i else -1.0)), Vector3((cote if i else -cote), 0.18, 0.0))
	var q: MeshInstance3D = g.b[2]; q.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, tr), Vector3(1.25, lerpf(h + 0.30, HAUT - 0.42, leve), 0.0))
