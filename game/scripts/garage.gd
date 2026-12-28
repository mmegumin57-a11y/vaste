class_name Garage extends Node3D
## Hall d'exposition du Garage Hélios : plateau tournant, sol poli, baie vitrée sur le monde, invocations en 3D. Le monde est en pause derrière.
const O := Vector3(0, 3000, 0)
var jeu: Node
var cam: Camera3D
var env: Environment
var eta_ciel := []
var ciel: ShaderMaterial
var plateau: Node3D
var modele: Modele
var id := ""
var rato: Perso
var vp: SubViewport
var mcam: Camera3D
var sols: ShaderMaterial
var dalle: ShaderMaterial
var baie: ShaderMaterial
var anneau: StandardMaterial3D
var cle: SpotLight3D
var bord: SpotLight3D
var appoint: SpotLight3D
var fond_l: OmniLight3D
var contre: Array[SpotLight3D] = [] # contre-jours colorés de l'invocation
var expo: Array = []
var boites: Array = [] # panneaux lumineux du plafond
var ouvert := false
var yaw := PI - 0.62
var vyaw := 0.0
var glisse := false
var zoom := 1.0
var el := 0.13
var plan := {}
var vu := {"v": Vector3(0, 0.6, 0), "r": 8.0, "f": 34.0, "x": 0.0, "y": 0.0, "e": 0.13, "a": 0.0}
var jour := 1.0
var b := Vector3.ONE
var nuitee := 0.0 # baie assombrie pendant l'invocation
var tem := 0.0
var teinte_b := Vector3(0.6, 0.75, 1.0)
var colonne: MeshInstance3D
var comete: MeshInstance3D
var onde: MeshInstance3D
var pluie: CPUParticles3D
var secousse := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; position = O; visible = false
	ciel = ShaderMaterial.new(); ciel.shader = load("res://shaders/hall_ciel.gdshader"); var sk := Sky.new(); sk.sky_material = ciel; sk.process_mode = Sky.PROCESS_MODE_REALTIME; sk.radiance_size = Sky.RADIANCE_SIZE_256
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.ambient_light_energy = 0.30; env.tonemap_mode = Environment.TONE_MAPPER_AGX if World.hq else Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.15; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.1
	if World.hq: env.ssao_enabled = true; env.ssao_radius = 0.7; env.ssao_intensity = 2.0
	cam = Camera3D.new(); cam.environment = env; cam.near = 0.08; cam.far = 260.0; cam.cull_mask = 0x7FFFF; add_child(cam)
	_hall(); _lumieres(); _effets(); _miroir()
	plateau = Node3D.new(); add_child(plateau)
func _mat(g: int, t := Vector3.ONE) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/hall.gdshader"); m.set_shader_parameter("genre", g); m.set_shader_parameter("teinte", t); return m
func _lum(c: Color, e: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = Color.BLACK; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; m.roughness = 1.0; return m
func _bloc(p: Vector3, s: Vector3, m: Material, ombre := true) -> MeshInstance3D: var n := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = s; n.mesh = q; n.material_override = m; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
func _hall() -> void:
	var beton := _mat(0); var metal := _mat(1); var bois := _mat(3); sols = _mat(2); dalle = _mat(4)
	var s := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(56, 44); s.mesh = pm; s.material_override = sols; s.layers = 1 << 10; add_child(s)
	var d := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 4.6; cy.bottom_radius = 4.66; cy.height = 0.05; cy.radial_segments = 96; d.mesh = cy; d.material_override = dalle; d.position.y = 0.022; d.layers = 1 << 10; add_child(d)
	anneau = _lum(Color(0.55, 0.78, 1.0), 3.0); var a := MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = 4.72; to.outer_radius = 4.79; to.rings = 96; to.ring_segments = 6; a.mesh = to; a.material_override = anneau; a.position.y = 0.012; add_child(a)
	# mur du fond et baie vitrée de 27 m
	_bloc(Vector3(-19.5, 5.5, -13.2), Vector3(12, 11, 0.5), beton); _bloc(Vector3(19.5, 5.5, -13.2), Vector3(12, 11, 0.5), beton); _bloc(Vector3(0, 10.2, -13.2), Vector3(27, 1.6, 0.5), beton); _bloc(Vector3(0, 0.14, -13.2), Vector3(27, 0.28, 0.7), metal)
	for i in 6: _bloc(Vector3(-13.5 + i * 5.4, 4.9, -13.1), Vector3(0.13, 9.3, 0.34), metal)
	_bloc(Vector3(0, 6.9, -13.1), Vector3(27, 0.09, 0.28), metal)
	baie = ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, shadows_disabled, cull_disabled; uniform sampler2D img : source_color, filter_linear_mipmap, repeat_disable; uniform float lum = 1.0; uniform float nuitee = 0.0; void fragment() { vec3 c = textureLod(img, UV, 1.2).rgb; c = mix(c, c * vec3(0.10, 0.14, 0.26), nuitee); ALBEDO = c * lum; }"; baie.shader = sh
	var v := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(92, 38.3); v.mesh = qm; v.material_override = baie; v.position = Vector3(0, 3.6, -42); v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(v)
	# côtés : béton à gauche avec enseigne, lames de bois à droite, filets lumineux
	_bloc(Vector3(-25.4, 5.5, 0), Vector3(0.5, 11, 28), beton); _bloc(Vector3(25.4, 5.5, 0), Vector3(0.5, 11, 28), beton); _bloc(Vector3(19.4, 2.6, -12.86), Vector3(9.6, 5.2, 0.12), bois); _bloc(Vector3(-19.4, 2.6, -12.86), Vector3(9.6, 5.2, 0.12), bois)
	var fil := _lum(Color(1.0, 0.86, 0.66), 5.0)
	for x: float in [-1.0, 1.0]:
		_bloc(Vector3(x * 19.4, 5.27, -12.82), Vector3(9.6, 0.05, 0.06), fil, false)
		for i in 5: _bloc(Vector3(x * 25.1, 4.2, -10.5 + i * 4.6), Vector3(0.05, 8.0, 0.05), _lum(Color(0.62, 0.80, 1.0), 3.4), false)
	_bloc(Vector3(0, 11.2, 0), Vector3(56, 0.4, 44), metal)
	for i in 3:
		var m := _lum(Color(1.0, 0.975, 0.94), 5.0); boites.append(m); _bloc(Vector3((i - 1) * 5.6, 10.7, -0.5), Vector3(2.5, 0.1, 13.5), m, false); _bloc(Vector3((i - 1) * 5.6, 10.86, -0.5), Vector3(2.8, 0.3, 13.8), metal)
	for z: float in [-9.5, -4.0, 1.5, 7.0]: _bloc(Vector3(0, 10.95, z), Vector3(50, 0.34, 0.22), metal)
	var e := Label3D.new(); e.text = "HÉLIOS"; e.font = UI.police(800); e.font_size = 190; e.pixel_size = 0.0088; e.position = Vector3(-19.4, 7.4, -12.9); e.shaded = false; e.modulate = Color(1.7, 1.55, 1.36); e.outline_size = 0; add_child(e)
	var e2 := Label3D.new(); e2.text = "GARAGE  ·  PORT-SOLANE"; e2.font = UI.police(600); e2.font_size = 52; e2.pixel_size = 0.0088; e2.position = Vector3(-19.4, 6.15, -12.9); e2.shaded = false; e2.modulate = Color(1.0, 0.95, 0.88); e2.outline_size = 0; add_child(e2)
	# atelier : servantes, piles de pneus, banc
	var rouge := StandardMaterial3D.new(); rouge.albedo_color = Color(0.30, 0.018, 0.016); rouge.roughness = 0.28; rouge.clearcoat_enabled = true; var noir := StandardMaterial3D.new(); noir.albedo_color = Color(0.016, 0.016, 0.017); noir.roughness = 0.85; var alu := StandardMaterial3D.new(); alu.albedo_color = Color(0.52, 0.53, 0.55); alu.metallic = 1.0; alu.roughness = 0.34
	for i in 4:
		var x := 16.0 + i * 1.55; _bloc(Vector3(x, 0.62, -12.2), Vector3(1.42, 1.0, 0.75), rouge); _bloc(Vector3(x, 1.15, -12.2), Vector3(1.46, 0.05, 0.80), alu); for k in 4: _bloc(Vector3(x, 0.28 + k * 0.23, -11.81), Vector3(1.1, 0.025, 0.03), alu, false)
	for i in 3:
		for k in 4 - i % 2:
			var t := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.19; tm.outer_radius = 0.35; tm.rings = 28; tm.ring_segments = 14; t.mesh = tm; t.material_override = noir; t.position = Vector3(-15.6 - i * 0.86, 0.13 + k * 0.245, -12.0 + 0.12 * (i % 2)); t.scale = Vector3(1, 1.55, 1); add_child(t)
	_bloc(Vector3(-21.2, 0.44, -11.9), Vector3(3.4, 0.10, 0.62), bois); for x: float in [-1.4, 1.4]: _bloc(Vector3(-21.2 + x, 0.2, -11.9), Vector3(0.08, 0.4, 0.5), noir)
func _spot(p: Vector3, but: Vector3, c: Color, e: float, an: float, ombre := false) -> SpotLight3D:
	var l := SpotLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.spot_angle = an; l.spot_range = 30.0; l.spot_attenuation = 0.8; l.spot_angle_attenuation = 0.7; l.shadow_enabled = ombre; l.shadow_blur = 2.2; l.shadow_bias = 0.03 if World.hq else 0.20; l.shadow_normal_bias = 1.0 if World.hq else 4.5; l.light_size = 0.5 if World.hq else 0.0; l.light_specular = 0.0; add_child(l); l.look_at(O + but, Vector3.UP); l.set_meta("e", e); return l
func _lumieres() -> void:
	cle = _spot(Vector3(5.2, 9.0, 6.2), Vector3(0, 0.4, 0), Color(1.0, 0.95, 0.88), 6.5, 34.0, true); appoint = _spot(Vector3(-7.5, 6.5, 6.0), Vector3(0, 0.6, 0), Color(0.72, 0.84, 1.0), 2.2, 34.0); bord = _spot(Vector3(-2.0, 7.2, -11.5), Vector3(0, 0.7, 0), Color(1.0, 0.8, 0.6), 7.0, 36.0, World.hq)
	fond_l = OmniLight3D.new(); fond_l.position = Vector3(0, 8.0, -7.5); fond_l.omni_range = 34.0; fond_l.light_energy = 1.1; fond_l.light_specular = 0.0; fond_l.light_color = Color(1.0, 0.94, 0.86); fond_l.omni_attenuation = 0.7; add_child(fond_l); fond_l.set_meta("e", 1.1)
	for x: float in [-1.0, 1.0]: var l := _spot(Vector3(x * 7.0, 4.0, -7.5), Vector3(0, 0.6, 0), Color.WHITE, 0.0, 40.0); l.spot_range = 22.0; l.light_specular = 0.0; contre.append(l)
func _effets() -> void:
	var f := func(g: int, m: Mesh, p: Vector3) -> MeshInstance3D: var q := ShaderMaterial.new(); q.shader = load("res://shaders/colonne.gdshader"); q.set_shader_parameter("genre", g); var n := MeshInstance3D.new(); n.mesh = m; n.material_override = q; n.position = p; n.visible = false; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
	var c := CylinderMesh.new(); c.top_radius = 2.3; c.bottom_radius = 2.3; c.height = 11.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 48; colonne = f.call(0, c, Vector3(0, 5.5, 0)); var q := QuadMesh.new(); q.size = Vector2(5.6, 46.0); comete = f.call(1, q, Vector3.ZERO); var o := PlaneMesh.new(); o.size = Vector2(26, 26); onde = f.call(2, o, Vector3(0, 0.07, 0))
	pluie = CPUParticles3D.new(); pluie.emitting = false; pluie.one_shot = true; pluie.amount = 140 if World.hq else 60; pluie.lifetime = 2.6; pluie.explosiveness = 0.92; pluie.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; pluie.emission_sphere_radius = 1.6; pluie.direction = Vector3.UP; pluie.spread = 62.0; pluie.initial_velocity_min = 2.5; pluie.initial_velocity_max = 9.5; pluie.gravity = Vector3(0, -3.6, 0); pluie.damping_min = 0.8; pluie.damping_max = 2.0; pluie.scale_amount_min = 0.35; pluie.scale_amount_max = 1.0
	var cu := Curve.new(); cu.add_point(Vector2(0, 1)); cu.add_point(Vector2(0.6, 0.8)); cu.add_point(Vector2(1, 0)); pluie.scale_amount_curve = cu; var qm := QuadMesh.new(); qm.size = Vector2(0.075, 0.075); var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pm.vertex_color_use_as_albedo = true; pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.albedo_texture = _point(); qm.material = pm; pluie.mesh = qm; pluie.position = Vector3(0, 0.8, 0); add_child(pluie)
func _point() -> GradientTexture2D: var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.25, Color(1, 1, 1, 0.75)); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 32; t.height = 32; return t
func _miroir() -> void:
	vp = SubViewport.new(); vp.use_hdr_2d = true; vp.size = Vector2i(640, 360); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.positional_shadow_atlas_size = 0; vp.mesh_lod_threshold = 3.0; add_child(vp); mcam = Camera3D.new(); mcam.cull_mask = 0x7FFFF & ~(1 << 10); vp.add_child(mcam)
	var n: Environment = env.duplicate(); n.tonemap_mode = Environment.TONE_MAPPER_LINEAR; n.tonemap_exposure = 1.0; n.glow_enabled = false; n.ssao_enabled = false; mcam.environment = n
	for m: ShaderMaterial in [sols, dalle]: m.set_shader_parameter("miroir", vp.get_texture())

# --- ouverture ---
func ouvrir() -> void:
	ouvert = true; visible = true; var h: float = jeu.main.atmos.tod; var n := "nuit"
	if h > 5.6 and h < 9.5: n = "aube"
	elif h >= 9.5 and h < 17.0: n = "jour"
	elif h >= 17.0 and h < 20.2: n = "soir"
	baie.set_shader_parameter("img", load("res://assets/ui/pan_%s.jpg" % n)); teinte_b = {"aube": Vector3(0.75, 0.80, 0.90), "jour": Vector3(0.80, 0.88, 1.0), "soir": Vector3(1.0, 0.52, 0.24), "nuit": Vector3(0.22, 0.34, 0.66)}[n]; bord.light_color = Color(teinte_b.x, teinte_b.y, teinte_b.z).lightened(0.25); baie.set_shader_parameter("lum", {"aube": 1.05, "jour": 1.05, "soir": 1.35, "nuit": 1.2}[n])
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; cam.make_current(); lumiere(1.0); _collection()
	if rato == null: rato = Perso.neuf("rato", 0, 12 if World.hq else 5); add_child(rato); rato.position = Vector3(2.75, 0.045, 1.5); rato.rotation.y = PI + 0.30; rato.anim = "attente"
	jeu.habiller_rato(rato); montrer(String(Sauve.d.actif)); cadrer("accueil", true)
func fermer() -> void:
	ouvert = false; visible = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for m: Node in expo: m.queue_free()
	expo.clear()
func _collection() -> void: ## quelques véhicules possédés garés au fond
	for m: Node in expo: m.queue_free()
	expo.clear(); var L: Array = Sauve.d.poss.keys().filter(func(v: String) -> bool: return v != Sauve.d.actif and float(Modele.data()[v].l) < 6.2); L.sort_custom(func(x: String, y: String) -> bool: return Catalogue.fiche(x).etoiles > Catalogue.fiche(y).etoiles)
	var P := [[Vector3(11.0, 0, -7.6), -0.55], [Vector3(-11.0, 0, -7.6), 0.55], [Vector3(16.8, 0, -5.2), -0.75], [Vector3(-16.8, 0, -5.2), 0.75]]
	for i in mini(L.size(), 4 if World.hq else 2): var m := Modele.neuf(L[i], 1); Sauve.habiller(m, L[i]); add_child(m); m.position = P[i][0]; m.rotation.y = P[i][1] + PI; expo.append(m)
func montrer(v: String, silhouette := false) -> void:
	if modele and id == v and not silhouette: Sauve.habiller(modele, v); _poser(); return
	if modele: modele.queue_free()
	if not silhouette and id != "": yaw = PI - 0.62
	id = v; k_capot = 0.0; modele = Modele.neuf(v); plateau.add_child(modele); Sauve.habiller(modele, v); _poser(); modele.feu = 1.0; modele.mat.set_shader_parameter("phares", 0.55); if not silhouette: modele.scale = Vector3.ONE * 0.985; var t := modele.create_tween(); t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(modele, "scale", Vector3.ONE, 0.35)
	if not plan.is_empty(): cadrer(plan.n)
func _poser() -> void: modele.position.y = 0.047 + _garde(id) + Modele.hauteur(id, modele.perso)
func essayer(p: Dictionary) -> void: modele.equiper(p); _poser() ## pièce essayée avant l'achat
var lampe: OmniLight3D # baladeuse au-dessus du moteur
var k_capot := 0.0; var but_capot := 0.0; var but_yaw := NAN
func _garde(v: String) -> float: ## hauteur de pose : les bateaux et engins volants reposent sur le plateau
	var g: String = Catalogue.fiche(v).genre; return 0.55 if g in ["bateau", "sousmarin"] else (0.25 if g == "motovolante" else 0.0)
func taille() -> Vector3: var d: Dictionary = Modele.data()[id]; return Vector3(d.get("la", 1.9), d.get("h", 1.3), d.get("l", 4.5))
func cadrer(n: String, net := false) -> void: ## cadrages : accueil, liste, atelier, rato, invoc
	var s := taille() if id != "" else Vector3(1.9, 1.3, 4.5); var L := maxf(s.z, s.x * 1.02); plan = {"n": n, "v": Vector3(0, s.y * 0.46 + (modele.position.y if modele else 0.0), 0), "r": L * 1.18 + 2.6, "f": 34.0, "x": 0.0, "y": -0.02, "e": 0.115, "a": 0.0}
	but_capot = 0.0; but_yaw = NAN; var A := Modele.atelier(id)
	match n:
		"liste": plan.y = -0.09; plan.r *= 1.08; plan.x = 0.07
		"boutique": plan.y = -0.09; plan.r *= 1.12; plan.x = -0.06
		"atelier": plan.x = 0.15; plan.r *= 1.05; plan.y = -0.03
		"moteur": # capot ouvert, vue plongeante sur le moteur
			plan.x = 0.15; plan.r *= 1.05; plan.y = -0.03
			if not A.is_empty(): var ar: bool = A.mo[6] == 1; but_capot = 1.0; but_yaw = 0.55 if ar else PI - 0.55; plan.v = Basis(Vector3.UP, but_yaw) * Vector3(0, s.y * 0.55, -float(A.mo[1]) * 0.80) + Vector3(0, modele.position.y if modele else 0.0, 0); plan.r = 3.3 + s.z * 0.12; plan.e = 0.56; plan.f = 32.0
		"roues": plan.x = 0.15; plan.r *= 0.80; plan.y = -0.03; plan.e = 0.06; but_yaw = PI - 1.05
		"caisse": plan.x = 0.15; plan.r *= 1.05; plan.y = -0.02; plan.e = 0.15
		"rato": plan.v = Vector3(2.75, 0.95, 1.5); plan.r = 4.2; plan.f = 30.0; plan.x = 0.15; plan.e = 0.05; plan.a = -0.25
		"invoc": plan.e = 0.055; plan.f = 40.0; plan.r = maxf(plan.r * 0.92, 6.4)
		"banniere": plan.x = -0.15; plan.y = 0.0; plan.e = 0.09
	if n in ["atelier", "moteur", "roues", "caisse"]: var et := clampf(1600.0 / maxf(get_viewport().get_visible_rect().size.x, 1.0), 1.0, 1.6); plan.x *= et; plan.r *= 1.0 + (et - 1.0) * 0.7 # petit écran : le panneau prend plus de place, la voiture se décale et recule
	if rato: rato.visible = n in ["accueil", "rato"]
	if net: vu = plan.duplicate()
func lumiere(k: float) -> void: jour = k; b = Vector3.ONE * k
func _process(dt: float) -> void:
	if not ouvert: return
	tem += dt; var k := 1.0 - exp(-dt * 5.0); for q: String in ["v", "r", "f", "x", "y", "e", "a"]: vu[q] = lerp(vu[q], plan[q], k)
	if not glisse: vyaw = lerpf(vyaw, 0.10 if is_nan(but_yaw) else 0.0, 1.0 - exp(-dt * 1.6))
	if glisse: but_yaw = NAN if is_nan(but_yaw) else yaw # la personne tourne la voiture : on garde son angle
	elif not is_nan(but_yaw): yaw = lerp_angle(yaw, but_yaw, 1.0 - exp(-dt * 4.0))
	if modele and k_capot != but_capot: k_capot = move_toward(k_capot, but_capot, dt * 1.25); modele.capot(smoothstep(0.0, 1.0, k_capot))
	if k_capot > 0.0 and modele:
		if lampe == null: lampe = OmniLight3D.new(); lampe.omni_range = 2.6; lampe.light_color = Color(1.0, 0.96, 0.90); lampe.light_specular = 0.5; lampe.omni_attenuation = 1.2; add_child(lampe)
		var M: Array = Modele.atelier(id).get("mo", []); if not M.is_empty(): lampe.position = plateau.basis * Vector3(0, taille().y * 0.55 + 0.95, -float(M[1]) * 1.12); lampe.light_energy = 1.3 * k_capot
	if lampe: lampe.visible = k_capot > 0.0 and is_nan(but_yaw) == false
	yaw += vyaw * dt; plateau.rotation.y = yaw; var e: float = clampf(float(vu.e) + el - 0.13, 0.015, 0.75); var r: float = vu.r * zoom; var a: float = vu.a; var v: Vector3 = vu.v
	secousse = maxf(secousse - dt * 1.8, 0.0); var tr := Vector3(sin(tem * 71.0), sin(tem * 63.0 + 1.0), 0) * 0.035 * secousse * secousse
	cam.position = v + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * r + tr; cam.position.y = maxf(cam.position.y, 0.22); cam.position.z = minf(cam.position.z, 20.5); cam.look_at(O + v, Vector3.UP); cam.fov = vu.f; cam.h_offset = float(vu.x) * r * 0.62; cam.v_offset = float(vu.y) * r * 0.62
	if rato and rato.visible: rato.maj(dt); rato.regard = lerpf(rato.regard, clampf(sin(tem * 0.35) * 0.5, -0.4, 0.4), dt)
	var eta := [b, nuitee, jour, teinte_b]
	if eta != eta_ciel: eta_ciel = eta; ciel.set_shader_parameter("boites", b); ciel.set_shader_parameter("fenetre", teinte_b * lerpf(0.9, 0.08, nuitee)); ciel.set_shader_parameter("fond", Vector3(0.020, 0.022, 0.028) * lerpf(0.10, 1.0, jour)); ciel.set_shader_parameter("filet", Vector3(0.35, 0.55, 1.0) * jour) # le ciel de reflets n'est recalculé que s'il change
	baie.set_shader_parameter("nuitee", nuitee)
	for i in 3: (boites[i] as StandardMaterial3D).emission_energy_multiplier = 5.0 * b[i]
	for l: Light3D in [cle, appoint, bord, fond_l]: l.light_energy = float(l.get_meta("e")) * jour * (lerpf(1.0, 0.1, nuitee) if l == bord else 1.0)
	RenderingServer.global_shader_parameter_set("cam_pos", cam.global_position)
	var bs := cam.global_basis; var f := -bs.z; var u := bs.y; f.y = -f.y; u.y = -u.y; mcam.fov = cam.fov; mcam.near = 0.1; mcam.far = cam.far; mcam.h_offset = cam.h_offset; mcam.v_offset = -cam.v_offset; var c := cam.global_position; var c2 := Vector3(c.x, 2.0 * O.y - c.y, c.z); mcam.look_at_from_position(c2, c2 + f, -u); var sz := Vector2i(cam.get_viewport().get_visible_rect().size * (0.55 if World.hq else 0.4)) / 8 * 8; if vp.size != sz: vp.size = sz
func tourner(d: Vector2) -> void: vyaw = d.x * 0.42; yaw += d.x * 0.0055; el = clampf(el + d.y * 0.0022, 0.02, 0.62)

# --- invocation ---
func eteindre() -> void: ## le hall s'assombrit, la baie passe à la nuit
	if rato: rato.visible = false
	var t := create_tween().set_parallel(); t.tween_method(lumiere, jour, 0.0, 0.55); t.tween_property(self, "nuitee", 1.0, 0.55); t.tween_property(anneau, "emission_energy_multiplier", 0.4, 0.5); await t.finished
func arrivee_comete(c: Color) -> void: ## une étoile filante traverse la baie et tombe sur le plateau
	if modele: modele.visible = false
	cadrer("invoc"); plan.v = Vector3(0, 2.6, 0); plan.r = 12.5; plan.f = 50.0; plan.e = 0.03; var m: ShaderMaterial = comete.material_override; m.set_shader_parameter("teinte", c); m.set_shader_parameter("force", 7.0); comete.visible = true; Sons.son("comete", 0.75, 1.55); var a := Vector3(-23, 14.0, -40); var z := Vector3(0, 0.6, 0); var t := 0.0
	while t < 1.0:
		t = minf(t + get_process_delta_time() / 1.35, 1.0); var x := pow(t, 1.7); var p := a.lerp(z, x) + Vector3(0, sin(x * PI) * 2.0, 0); var d := (z - a).normalized(); comete.position = p; var vz := (cam.position - p).normalized(); var vy := -d; var vx := vy.cross(vz).normalized(); vz = vx.cross(vy).normalized(); comete.basis = Basis(vx, vy, vz) * Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.42, x)); comete.position -= d * 20.3 * lerpf(1.0, 0.42, x); await get_tree().process_frame
		if not ouvert: break
	comete.visible = false; impact(c)
func impact(c: Color) -> void:
	Sons.son("impact", 0.85)
	secousse = 1.0; anneau.emission = c; anneau.emission_energy_multiplier = 9.0; pluie.color = Color(c.r * 2.2, c.g * 2.2, c.b * 2.2); pluie.restart(); pluie.emitting = true
	var mc: ShaderMaterial = colonne.material_override; var mo: ShaderMaterial = onde.material_override; mc.set_shader_parameter("teinte", c); mo.set_shader_parameter("teinte", c); colonne.visible = true; onde.visible = true
	for l in contre: l.light_color = c.lightened(0.15)
	var t := create_tween().set_parallel(); t.tween_method(func(x: float) -> void: mo.set_shader_parameter("t", x), 0.0, 1.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_method(func(x: float) -> void: mc.set_shader_parameter("force", x); mc.set_shader_parameter("t", tem), 2.6, 0.0, 1.05).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	for l in contre: t.tween_property(l, "light_energy", 55.0, 0.25)
	t.chain().tween_callback(func() -> void: colonne.visible = false; onde.visible = false)
func reveler(v: String, c: Color, vite := false) -> void: ## silhouette à contre-jour, puis les lumières s'allument une à une
	montrer(v, true); modele.visible = true; modele.mat.set_shader_parameter("phares", 0.0); yaw = PI - 0.95; vyaw = 0.42; cadrer("invoc"); var s := taille(); vu.r = maxf(plan.r * 0.74, 5.2); vu.v = plan.v + Vector3(0, s.y * 0.25, 0)
	anneau.emission = c; for l in contre: l.light_color = c.lightened(0.15); l.light_energy = 34.0
	await get_tree().create_timer(0.45 if vite else 1.25).timeout
	if not ouvert or not is_instance_valid(modele): return
	modele.mat.set_shader_parameter("phares", 0.8)
	for i in 3:
		b[i] = 1.0; jour = (i + 1) / 3.0; secousse = maxf(secousse, 0.22); if Sons.I: Sons.I.jouer("spot", 0.7)
		await get_tree().create_timer(0.07 if vite else 0.13).timeout
	var t := create_tween().set_parallel(); for l in contre: t.tween_property(l, "light_energy", 5.0, 0.8)
func noir() -> void: ## entre deux véhicules
	lumiere(0.0); if modele: modele.visible = false
func rallumer() -> void:
	for l in contre: l.light_energy = 0.0
	anneau.emission = Color(0.55, 0.78, 1.0)
	var t := create_tween().set_parallel(); t.tween_method(lumiere, jour, 1.0, 0.6); t.tween_property(self, "nuitee", 0.0, 0.8); t.tween_property(anneau, "emission_energy_multiplier", 3.0, 0.6)
