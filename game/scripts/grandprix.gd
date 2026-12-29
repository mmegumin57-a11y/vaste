class_name GrandPrix extends Node3D
## Ambiance d'un grand prix (Circuit de Nacre) : cinq feux rouges au-dessus de la grille, patrouille aux fumées colorées, soleil qui se couche pendant la course, secteurs chronométrés, damier et feu d'artifice à l'arrivée.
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
