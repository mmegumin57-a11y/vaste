class_name GrandPrix extends Node3D
## Ambiance d'un grand prix (Circuit de Nacre) : cinq feux rouges au-dessus de la grille, patrouille aux fumées colorées, soleil qui se couche pendant la course, secteurs chronométrés, damier et feu d'artifice à l'arrivée. Hélicoptère de la télévision, étincelles sous les monoplaces, fumigènes et flashs dans les tribunes, ballet de drones à la nuit.
const FUMEES := [Color(0.10, 0.46, 0.80), Color(0.95, 0.95, 0.96), Color(0.90, 0.62, 0.20), Color(0.95, 0.95, 0.96), Color(0.10, 0.46, 0.80)]
const FIN_JOUR := 20.1 # heure atteinte vers la fin de la course : la nuit tombe, les projecteurs prennent le relais
var co: Courses
var lampes: Array[MeshInstance3D] = []
var eteint: StandardMaterial3D; var rouge: StandardMaterial3D
var jets: Array = [] # [nœud, décalage]
var tj := -1.0 # temps depuis le début du passage de la patrouille
var axe := Vector3.FORWARD; var lat := Vector3.RIGHT; var o := Vector3.ZERO
var damier: MeshInstance3D
var sect := 0; var ts := 0.0; var rec := {} # secteur → meilleur temps du plateau
var pas := {} # pilote → [secteur en cours, instant d'entrée]
var bouquets := 0.0
var fini := false
var heli: Node3D; var pales: MeshInstance3D; var hp := Vector3.INF; var hv := Vector3.FORWARD # hélicoptère de la télévision, derrière la tête de course
var flash: ShaderMaterial; var fl := 0.0 # flashs du public
var ballet: ShaderMaterial; var nb: MultiMeshInstance3D; var tb := -1.0 # drones lumineux
var fumi: Array = []; var tf := 0.0; var te := 0.0; var rng := RandomNumberGenerator.new() # fumigènes des tribunes, étincelles sous les monoplaces
func _init(c: Courses) -> void: co = c; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _ready() -> void:
	o = co.pt(0); axe = co.pt(4) - co.pt(-4); axe.y = 0.0; axe = axe.normalized(); lat = axe.cross(Vector3.UP); var bati: Bati = co.jeu.main.bati
	eteint = _mat(Color(0.06, 0.02, 0.02), 0.0); rouge = _mat(Color(1.0, 0.06, 0.03), 6.0) # rampe de feux : cinq colonnes de deux lampes, face à la grille
	var caisse := _mat(Color(0.03, 0.03, 0.035), 0.0); var p := co.centre(3) + Vector3.UP * 6.2; var B := Basis.looking_at(axe, Vector3.UP)
	for i in 5:
		var c := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.62, 1.35, 0.3); c.mesh = b; c.material_override = caisse; c.transform = Transform3D(B, p + lat * (i - 2) * 0.95); add_child(c)
		for k in 2: var l := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.2; s.height = 0.4; s.radial_segments = 14; s.rings = 7; l.mesh = s; l.material_override = eteint; l.position = p + lat * (i - 2) * 0.95 - axe * 0.12 + Vector3.UP * (0.3 - 0.6 * k); add_child(l); lampes.append(l)
	var m := MeshInstance3D.new(); var t := BoxMesh.new(); t.size = Vector3(26.0, 0.28, 0.28); m.mesh = t; m.material_override = caisse; m.transform = Transform3D(B, p + Vector3.UP * 0.82); add_child(m)
	for i in 5 if World.hq else 3: # patrouille
		var n := MeshInstance3D.new(); n.mesh = Bati.part("jet"); n.material_override = bati.mat; n.visible = false; add_child(n); var f := _trainee(FUMEES[i]); n.add_child(f); var r: int = [0, 1, -1, 2, -2][i]; jets.append([n, Vector3(-9.0 * absi(r), -1.2 * absi(r), 11.0 * r), f])
	damier = MeshInstance3D.new(); damier.mesh = Bati.part("damier"); damier.material_override = bati.mat; damier.transform = Transform3D(Basis.looking_at(-axe, Vector3.UP), co.centre(1) + lat * (float(co.T.W[0]) + 1.4) + Vector3.UP * 0.9); damier.visible = false; add_child(damier)
	_tribunes(); _helico(bati); _drones()
func _tribunes() -> void: ## flashs et fumigènes : pris parmi les vraies places des spectateurs
	var P: Array = co.jeu.main.vivant.J.get("tribunes", []); if P.is_empty(): return
	rng.seed = 11; var n := mini(P.size(), 520 if World.hq else 160); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); m.mesh = q; m.instance_count = n
	for i in n: var e: Array = P[rng.randi() % P.size()]; m.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(e[0], e[1] + 1.5, e[2]))); m.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	flash = ShaderMaterial.new(); flash.shader = load("res://shaders/flash.gdshader"); var N := MultiMeshInstance3D.new(); N.multimesh = m; N.material_override = flash; N.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(N)
	for k in 400: # un fumigène tous les 45 m au moins, dans les hauts des gradins
		var e: Array = P[rng.randi() % P.size()]; var p := Vector3(e[0], e[1] + 1.9, e[2]); if e[1] < o.y + 6.0 or fumi.any(func(z: Array) -> bool: return (z[0] as Vector3).distance_to(p) < 45.0): continue
		fumi.append([p, FUMEES[[0, 2, 0, 1][fumi.size() % 4]]]); if fumi.size() >= (9 if World.hq else 4): break
func _helico(bati: Bati) -> void:
	heli = Node3D.new(); heli.visible = false; add_child(heli); var n := MeshInstance3D.new(); n.mesh = Bati.part("helitv"); n.material_override = bati.mat; heli.add_child(n)
	pales = MeshInstance3D.new(); pales.mesh = Bati.part("palestv"); pales.material_override = bati.mat; pales.position = Vector3(0, 1.62, 0); heli.add_child(pales)
func _drones() -> void: ## trois figures : le nautile de l'île, la coupe, le casque
	var n := 420 if World.hq else 200; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); m.mesh = q; m.instance_count = n; rng.seed = 5
	var L: Array = [[], [], []]
	for i in n: # nautile : spirale et cloisons
		var u := float(i) / n; if u < 0.62: var a := pow(u / 0.62, 0.62) * TAU * 2.25; var r := 3.2 * exp(a * 0.165); L[0].append(Vector3(cos(a) * r, sin(a) * r, 0))
		else: var j := i - int(0.62 * n); var c := j % 11; var a := TAU * 1.25 + (c + 0.5) * TAU / 11.0; var r0 := 3.2 * exp((a - TAU) * 0.165); var r1 := 3.2 * exp(a * 0.165); var k := (float(j / 11) + 0.5) / (0.38 * n / 11.0); a -= 0.30 * sin(k * PI); L[0].append(Vector3(cos(a), sin(a), 0) * lerpf(r0, r1, k))
	var prof := [[0.0, -30.0], [13.0, -30.0], [13.0, -26.0], [3.2, -23.0], [2.4, -10.0], [10.0, -4.0], [16.0, 6.0], [18.0, 20.0], [18.6, 28.0]]; var lg := [0.0]; for i in prof.size() - 1: lg.append(lg[i] + Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1]).length() * (4.0 + prof[i][0] + prof[i + 1][0]))
	for i in n: # coupe : volume de révolution et deux anses
		if i % 7 == 0: var a := rng.randf() * PI - PI * 0.5; var s := 1.0 if i % 2 else -1.0; L[1].append(Vector3(s * (16.5 + 10.0 * cos(a)), 13.0 + 10.0 * sin(a), 0)); continue
		var d: float = (i + 0.5) / n * float(lg[-1]); var j := 0
		while j < prof.size() - 2 and d > lg[j + 1]: j += 1
		var k: float = (d - lg[j]) / (lg[j + 1] - lg[j]); var r := lerpf(prof[j][0], prof[j + 1][0], k); var an := i * 2.39996; L[1].append(Vector3(cos(an) * r, lerpf(prof[j][1], prof[j + 1][1], k), sin(an) * r))
	for i in n: # casque : coque ouverte devant, visière soulignée
		var y := 1.0 - 1.72 * (i + 0.5) / n; var an := i * 2.39996; var r := sqrt(maxf(1.0 - y * y, 0.0)); var p := Vector3(cos(an) * r * 1.12, y, sin(an) * r * 0.9); if p.x > 0.55 and y > -0.22 and y < 0.34: y = 0.34 if i % 2 else -0.22; r = sqrt(1.0 - y * y); an = lerpf(-0.95, 0.95, fmod(i * 0.618, 1.0)); p = Vector3(cos(an) * r * 1.12, y, sin(an) * r * 0.9)
		L[2].append(p * 27.0)
	for i in n: m.set_instance_transform(i, Transform3D(Basis(L[0][i] * 2.3, L[1][i] * 2.3, L[2][i] * 2.1), Vector3.ZERO)); m.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	ballet = ShaderMaterial.new(); ballet.shader = load("res://shaders/drones.gdshader"); ballet.set_shader_parameter("base", o + axe * 560.0 + lat * -190.0 + Vector3.UP * 175.0); ballet.set_shader_parameter("droite", lat)
	nb = MultiMeshInstance3D.new(); nb.multimesh = m; nb.material_override = ballet; nb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; nb.custom_aabb = AABB(Vector3(-6700, -50, -6700), Vector3(13400, 900, 13400)); nb.visible = false; add_child(nb)
func _ambiance(dt: float) -> void:
	var nuit: float = co.jeu.main.atmos.nightf; var fete := fini or co.etat in ["intro", "feux"] or co.etat == "course" and (co.t < 14.0 or co.moi and co.moi.tour >= co.tours - 1 and co.moi.k > int(co.T.n) * 0.9)
	fl = move_toward(fl, (1.0 if fete else 0.28) * clampf(0.12 + nuit, 0.0, 1.0), dt * 0.6); if flash: flash.set_shader_parameter("force", fl)
	if nuit > 0.45 and tb < 0.0: tb = 0.0
	if tb >= 0.0: tb += dt; nb.visible = true; ballet.set_shader_parameter("t", tb)
	var ef: Effets = co.jeu.effets; var cam: Vector3 = co.jeu.main.cam.global_position; tf -= dt
	if fete and tf < 0.0: # fumigènes : seulement ceux que l'on peut voir
		tf = 0.22; for q: Array in fumi: if cam.distance_squared_to(q[0]) < 160000.0: ef.emettre(0, q[0], Vector3(rng.randf_range(-0.5, 0.5), 1.7, rng.randf_range(-0.5, 0.5)), 0.7, rng.randf_range(5.0, 8.0), 5.5, Color(q[1], 0.5), 0.35, 0.5)
	te -= dt
	if te < 0.0 and co.etat in ["course", "arrivee"]: # le fond plat frotte sur la piste à pleine vitesse
		te = 0.035
		for P: Courses.Pil in co.pilotes:
			if not is_instance_valid(P.v) or P.v.au_sol < 3 or P.v.vit < 48.0 or P.v.global_position.distance_squared_to(cam) > 90000.0: continue
			if sin(co.t * 1.7 + P.place * 2.3) + sin(co.t * 4.1 + P.place) < 0.75: continue
			var B: Basis = P.v.global_basis; for i in 3 if World.hq else 1: ef.emettre(5, P.v.global_position + B.z * 1.7 + B.x * rng.randf_range(-0.45, 0.45) - B.y * 0.28, P.v.linear_velocity * rng.randf_range(0.45, 0.8) + B.x * rng.randf_range(-2.2, 2.2) + Vector3.UP * rng.randf_range(0.6, 3.4), 0.013, 0.0, rng.randf_range(0.22, 0.6), Color(1.0, 0.58, 0.20), -9.0, 0.8)
	var L: Courses.Pil = null; for P: Courses.Pil in co.pilotes: if is_instance_valid(P.v) and (L == null or P.place < L.place): L = P
	heli.visible = L != null and co.etat in ["feux", "course", "arrivee"]; if not heli.visible: return
	var v := L.v.linear_velocity; v.y = 0.0; var d := (v.normalized() if v.length() > 6.0 else axe); hv = hv.lerp(d, minf(dt * 0.5, 1.0)).normalized(); var but := L.v.global_position - hv * 34.0 + hv.cross(Vector3.UP) * 46.0 + Vector3.UP * 58.0; if hp == Vector3.INF: hp = but
	var av := hp; hp = hp.lerp(but, 1.0 - exp(-dt * 0.9)); var u := (hp - av) / maxf(dt, 0.001); var r := (L.v.global_position - hp); r.y = 0.0; var f := (u * Vector3(1, 0, 1) * 0.02 + r.normalized() * 0.6).normalized(); var cote := f.cross(Vector3.UP); var w := Basis(f, Vector3.UP, cote)
	w = w.rotated(cote, -clampf(u.dot(f) * 0.0045, -0.2, 0.28)).rotated(f, clampf(u.dot(cote) * 0.0045, -0.3, 0.3)); heli.global_transform = Transform3D(heli.global_basis.orthonormalized().slerp(w.orthonormalized(), minf(dt * 1.6, 1.0)), hp); pales.rotate_y(dt * 26.0)
func _mat(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.5; if e > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	if e > 0.0 and not World.hq: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func _trainee(c: Color) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = 230 if World.hq else 90; g.lifetime = 9.0; g.local_coords = false; g.emitting = false; g.position = Vector3(-6.0, 0, 0); g.visibility_aabb = AABB(Vector3(-1600, -200, -1600), Vector3(3200, 400, 3200)); g.fixed_fps = 0; g.interpolate = false; var pm := ParticleProcessMaterial.new(); pm.gravity = Vector3(1.6, -0.25, 0.7); pm.initial_velocity_min = 0.3; pm.initial_velocity_max = 1.4; pm.spread = 180.0; pm.angle_min = -180.0; pm.angle_max = 180.0; pm.scale_min = 0.8; pm.scale_max = 1.25
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.16)); cv.add_point(Vector2(0.25, 0.5)); cv.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = cv; pm.scale_curve = ct; var gr := Gradient.new(); gr.set_color(0, Color(c, 0.75)); gr.set_color(1, Color(c, 0.0)); gr.add_point(0.55, Color(c, 0.45)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2.ONE * 20.0; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if World.hq else BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = Vivant._bouffee(); m.disable_receive_shadows = true; q.material = m; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return g
func feux(n: int) -> void: ## n colonnes allumées ; 0 : tout s'éteint, c'est le départ
	for i in lampes.size(): lampes[i].material_override = rouge if i / 2 < n else eteint
func patrouille() -> void: tj = 7.6 # au départ de la course, ils arrivent juste au-dessus des monoplaces
func maj(dt: float) -> void:
	if tj >= 0.0: # passage au-dessus de la ligne droite, 3 km à 420 km/h
		tj += dt; var d := -1350.0 + tj * 118.0; var on := d < 2100.0
		for q: Array in jets: var n: Node3D = q[0]; n.visible = on; n.global_transform = Transform3D(Basis(axe, Vector3.UP, axe.cross(Vector3.UP)), o + axe * (d + q[1].x) + Vector3.UP * (92.0 + q[1].y + maxf(d - 300.0, 0.0) ** 1.5 * 0.0032) + lat * q[1].z); (q[2] as GPUParticles3D).emitting = on and d > -1150.0 and d < 1500.0
		if tj > 45.0: tj = -1.0
	if co.etat == "course" or co.etat == "arrivee": # le jour baisse au fil des tours, quelle que soit l'allure du joueur
		var a: Atmos = co.jeu.main.atmos; var c: Dictionary = Courses.C[co.id]; if float(c.h) < FIN_JOUR and co.moi: var k := clampf(co.moi.s / maxf(float(co.tours) * float(co.T.n), 1.0), 0.0, 1.0); a.tod = move_toward(a.tod, lerpf(float(c.h), FIN_JOUR, k), dt * 0.03)
		_secteurs()
	if co.etat == "course" and co.moi and co.moi.tour >= co.tours - 1: damier.visible = true
	if bouquets > 0.0: bouquets -= dt
	_ambiance(dt)
func _secteurs() -> void:
	var n: int = co.T.n
	for P: Courses.Pil in co.pilotes:
		if P.tour < 0: continue
		var s := clampi(P.k * 3 / n, 0, 2); if not pas.has(P): pas[P] = [s, co.t, P.tour]; continue
		var q: Array = pas[P]; if s == q[0] or (s + 3 - int(q[0])) % 3 == 2: continue
		var e: float = co.t - q[1]; var f: int = q[0]; var av: float = rec.get(f, INF); var perso: float = q[3 + f] if q.size() > 5 else INF
		if q.size() < 6: q.resize(6); for i in 3: q[3 + i] = INF if q[3 + i] == null else q[3 + i]
		if e < av: rec[f] = e
		if P.joueur and P.fin < 0.0 and e > 3.0: var mieux := e < float(q[3 + f]); co.hud.eclat("Secteur %d   %.3f%s" % [f + 1, e, "" if av == INF else "   %+.3f" % (e - av)], Color(0.78, 0.42, 1.0) if e < av else (Color(0.35, 0.92, 0.45) if mieux and perso != INF else Color(1.0, 0.86, 0.3)))
		q[3 + f] = minf(float(q[3 + f]), e); q[0] = s; q[1] = co.t; q[2] = P.tour
func arrivee() -> void: ## le joueur passe sous le damier
	if fini: return
	fini = true; damier.visible = true; var ev: Evenements = co.jeu.evenements; if ev: ev.salve(o + axe * 260.0 + lat * 150.0, 22.0)
	for i in 6: get_tree().create_timer(0.35 * i).timeout.connect(func() -> void: if is_inside_tree(): co.jeu.effets.confettis(o + axe * (14.0 + 9.0 * i) + lat * (9.0 if i % 2 else -9.0) + Vector3.UP * 7.0, 70))
