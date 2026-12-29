class_name Feu extends Node3D
## Suites d'un accident grave : huile qui goutte et fait glisser, fumée qui noircit, début de feu, carrosserie brûlée. L'état est dans vehicule.gd (_suites), ici tout ce qui se voit et s'entend.
const NT := 72
const VIE := 100.0 # secondes avant qu'une tache s'efface
var E: Effets; var mh: MultiMesh; var ih := 0; var lum: OmniLight3D; var suivi := {} # véhicule -> {der : dernière goutte, f : flaque en cours, b : noirci affiché}
var pres := 0.0; var vu := 0.0; var tt := 0.0 # force du feu le plus proche, pour le son et la lumière
static var I: Feu
func _init(e: Effets) -> void: E = e
func pret() -> void: ## appelé par Effets une fois ce nœud en place
	I = self; Sols.taches.clear(); var p := PlaneMesh.new(); p.size = Vector2.ONE; mh = E._mm(NT, "res://shaders/huile.gdshader", p, 1)
	lum = OmniLight3D.new(); lum.light_color = Color(1.0, 0.50, 0.18); lum.omni_range = 11.0; lum.light_energy = 0.0; lum.visible = false; lum.shadow_enabled = false; add_child(lum)
func _tache(p: Vector3, n: Vector3, r: float, i := -1) -> int: ## pose une tache, ou agrandit celle qui porte ce numéro
	var neuve := i < 0; if neuve: i = ih; ih = (ih + 1) % NT; while Sols.taches.size() <= i: Sols.taches.append({})
	var t: Dictionary = Sols.taches[i]; if neuve: t.t = E.jeu.main.atmos.time; t.a = E.rng.randf() * TAU; t.p = p; t.n = n
	t.r = r; var x := (t.n as Vector3).cross(Vector3.FORWARD if absf(t.n.z) < 0.9 else Vector3.RIGHT).normalized().rotated(t.n, t.a); var z := x.cross(t.n).normalized()
	mh.set_instance_transform(i, Transform3D(Basis(x * r * 2.5, t.n, z * r * 2.5), t.p + t.n * 0.016)); mh.set_instance_custom_data(i, Color(t.t, VIE, t.a, 0)); return i
func _process(dt: float) -> void:
	tt += dt; if pres < 0.02 and lum.light_energy < 0.02: lum.visible = false
	else: lum.visible = true; lum.light_energy = lerpf(lum.light_energy, pres * 5.0 * (1.0 if World.hq else 0.30) * (0.80 + 0.14 * sin(tt * 13.0) + 0.10 * sin(tt * 23.7 + 1.3 * sin(tt * 7.0))), 1.0 - exp(-dt * 14.0))
	vu -= dt; if vu < 0.0: pres = move_toward(pres, 0.0, dt * 1.5)
	if Engine.get_process_frames() % 60 == 0:
		var now: float = E.jeu.main.atmos.time; for t: Dictionary in Sols.taches: if t.has("r") and now - float(t.t) > VIE * 0.8: t.erase("r")
		for v: Variant in suivi.keys(): if not is_instance_valid(v): suivi.erase(v)
func maj(v: Vehicule, s: float, vel: Vector3) -> void: ## une fois par image environ, pour chaque voiture accidentée
	if not suivi.has(v): suivi[v] = {"der": Vector3.INF, "f": -1, "b": 0.0, "g": 0.0}
	var S: Dictionary = suivi[v]; var o := v.foyer(); var c := v.global_transform * o; var g := E.rng; var de := v.global_basis.z * signf(o.z)
	if v.fuite > 0.0 and v.au_sol > 0:
		var q := v.hit[0 if o.z < 0.0 else v.wp.size() - 1]; var n := v.hn[0 if o.z < 0.0 else v.wp.size() - 1]; var bas := c - n * (c - q).dot(n); var d: float = bas.distance_to(S.der) if S.der != Vector3.INF else 99.0
		if S.f >= 0 and d < 0.7:
			S.g = minf(S.g + 0.0045 * v.fuite, 1.0)
			if Engine.get_physics_frames() % 6 < 2: _tache(bas, n, 0.25 + 1.05 * sqrt(S.g), S.f)
		elif d > (0.7 if s < 3.0 else 1.1 + s * 0.05): S.der = bas; S.g = 0.0; S.f = _tache(bas, n, g.randf_range(0.10, 0.22) * (0.6 + 0.6 * v.fuite))
	var k := v.chauffe; var f := v.feu; var haut := c + Vector3.UP * 0.30
	if f > 0.0:
		var u := vel * 0.82
		for j in 2 if World.hq else 1:
			if g.randf() < 0.35 + 0.65 * f: E.emettre(8, haut + v.global_basis.x * g.randf_range(-0.42, 0.42) * (0.4 + 0.6 * f) + v.global_basis.z * g.randf_range(-0.40, 0.40) * (0.4 + 0.6 * f) - Vector3.UP * 0.10, u + Vector3.UP * g.randf_range(0.7, 1.9) * (0.6 + 0.6 * f) + E._a(0.22), 0.16 + 0.20 * f, 0.26 + 0.36 * f, g.randf_range(0.35, 0.70) * (0.7 + 0.4 * f), Color(g.randf_range(0.75, 1.1), 1, 1, 0.80), 1.0, 0.9)
		if g.randf() < 0.30 + 0.20 * f: E.emettre(0, haut + Vector3.UP * (0.45 + 0.5 * f) + E._a(0.18), vel * 0.55 + Vector3.UP * g.randf_range(1.6, 2.6) + E._a(0.25), 0.35, 1.7 + 1.9 * f, g.randf_range(2.0, 3.2), Color(0.025, 0.024, 0.024, 0.42 + 0.30 * f), 0.9, 0.7)
		if g.randf() < 0.10 * f: E.emettre(5, haut + E._a(0.25), u + Vector3.UP * g.randf_range(1.5, 3.5) + E._a(0.7), 0.007, 0.0, g.randf_range(0.6, 1.3), Color(1.0, 0.55, 0.18), 0.4, 0.8)
		var cam := get_viewport().get_camera_3d(); var p := f * (clampf(1.0 - cam.global_position.distance_to(c) / 55.0, 0.0, 1.0) if cam else 1.0)
		if p >= pres * 0.98 or vu < 0.0: pres = lerpf(pres, p, 0.15); vu = 0.12; lum.global_position = haut + Vector3.UP * 0.55 + de * 0.3
	elif v.brule > 0.05: # braises : filet de fumée après le feu
		if g.randf() < 0.10: E.emettre(0, haut + E._a(0.25), vel * 0.6 + Vector3.UP * 1.1 + E._a(0.15), 0.15, 1.3, 2.2, Color(0.30, 0.30, 0.31, 0.26), 0.6, 0.8)
	elif v.degats > 0.35 and v.degats <= 0.55 and v.moteur_on and k < 0.3: # vapeur du radiateur percé
		if g.randf() < 0.22: E.emettre(0, haut + v.global_basis.x * g.randf_range(-0.3, 0.3), vel * 0.7 + Vector3.UP * 1.0 + E._a(0.2), 0.12, 1.1, 1.1, Color(0.90, 0.92, 0.94, 0.26), 0.7)
	elif v.degats > 0.55 and (v.moteur_on or k > 0.3): # de grise à noire, à mesure que le moteur chauffe
		var t := lerpf(0.24, 0.035, smoothstep(0.05, 0.75, k)); if g.randf() < v.degats * (0.30 + 0.25 * k): E.emettre(0, haut, vel * 0.7 + Vector3.UP * 1.3 + E._a(0.3), 0.25, 1.9 + 0.8 * k, 1.6 + 0.8 * k, Color(t, t, t * 1.02, (0.42 + 0.22 * k) * v.degats), 0.9)
	if absf(v.brule - S.b) > 0.02 or v.brule == 0.0 and S.b > 0.0: S.b = v.brule; v.m.noircir(o, v.brule)
