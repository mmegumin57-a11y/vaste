class_name Garage extends Node3D
## Atelier du Garage Hélios : plateau tournant au logo du garage, pont élévateur, porte ouverte sur le monde, invocations en 3D. Le monde est en pause derrière.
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
var mats: Array[ShaderMaterial] = [] # matières de la pièce
var libres: Array[Node3D] = [] # objets écartés pour les très gros véhicules
var disque: MeshInstance3D
var sol_uv := Vector4.ZERO
const SOL_Y := 0.012
const REPOS := Color(1.0, 0.72, 0.36)
const PONT := [Vector3(-7.1, 1.43, -4.05), 0.12] # voiture levée
const PLACE := [Vector3(8.15, 0.0, -1.1), 0.52] # voiture garée
var ouvert := false
var yaw := PI - 0.62
var vyaw := 0.0
var glisse := false
var zoom := 1.0
var el := 0.13
var plan := {}
var vu := {"v": Vector3(0, 0.6, 0), "r": 8.0, "f": 34.0, "x": 0.0, "y": 0.0, "e": 0.13, "a": 0.0}
var jour := 1.0
var tamis := 1.0 # lumière baissée pour juger le néon
var force_b := 1.0 # force du jour qui entre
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
	ciel = ShaderMaterial.new(); ciel.shader = load("res://shaders/atelier_ciel.gdshader"); ciel.set_shader_parameter("reflets", load("res://assets/decor/reflets.png")); var sk := Sky.new(); sk.sky_material = ciel; sk.process_mode = Sky.PROCESS_MODE_REALTIME; sk.radiance_size = Sky.RADIANCE_SIZE_256
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.ambient_light_energy = 1.0; env.tonemap_mode = Environment.TONE_MAPPER_AGX if World.hq else Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.15; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.1; env.adjustment_enabled = World.hq; env.adjustment_contrast = 1.10; env.adjustment_saturation = 1.10
	if World.hq: env.ssao_enabled = true; env.ssao_radius = 0.7; env.ssao_intensity = 2.0
	cam = Camera3D.new(); cam.environment = env; cam.near = 0.08; cam.far = 260.0; cam.cull_mask = 0x7FFFF; add_child(cam)
	plateau = Node3D.new(); add_child(plateau); _hall(); _lumieres(); _effets(); _miroir()
func _mat(g: int, img := "images") -> ShaderMaterial: ## matière de l'atelier : 0 grandes pièces, 1 petites, 2 sol, 3 plateau
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/atelier.gdshader"); m.set_shader_parameter("genre", g); m.set_shader_parameter("lumiere", load("res://assets/decor/lumiere.png")); m.set_shader_parameter("reflets", load("res://assets/decor/reflets.png")); m.set_shader_parameter("images", Donnees.tex("res://assets/decor/%s.png" % img))
	m.set_shader_parameter("sol_uv", sol_uv); mats.append(m); return m
func _lum(c: Color, e: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = Color.BLACK; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; m.roughness = 1.0; return m
func _hall() -> void: ## la pièce vient de tools/blender/atelier_decor.py, lumière comprise
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/decor/atelier.json")); sol_uv = Vector4(J.echelle[0], J.echelle[1], float(J.origine[0]) - float(J.coin[0]) * float(J.echelle[0]), float(J.origine[1]) - float(J.coin[1]) * float(J.echelle[1]))
	var M := {"grand": _mat(0), "petit": _mat(1)}; sols = _mat(2); dalle = _mat(3, "plateau"); var me := Vmsh.load_mesh("atelier", "decor")
	for i in me.get_surface_count():
		var n := MeshInstance3D.new(); var q := ArrayMesh.new(); q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, me.surface_get_arrays(i)); n.mesh = q; var nom := me.surface_get_name(i); n.material_override = sols if nom == "sol" else M[nom.trim_suffix("_libre")]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
		if nom == "sol": n.layers = 1 << 10
		if nom.ends_with("_libre"): libres.append(n)
	disque = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 3.70; cy.bottom_radius = 3.70; cy.height = 0.01; cy.radial_segments = 128; cy.cap_bottom = false; disque.mesh = cy; disque.material_override = dalle; disque.position.y = SOL_Y - 0.007; disque.layers = 1 << 10; disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; plateau.add_child(disque)
	anneau = _lum(REPOS, 1.2); var a := MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = 3.735; to.outer_radius = 3.755; to.rings = 128; to.ring_segments = 6; a.mesh = to; a.material_override = anneau; a.position.y = 0.016; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(a)
	# le dehors, vu par la porte ouverte
	baie = ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, shadows_disabled, cull_disabled; uniform sampler2D img : source_color, filter_linear_mipmap, repeat_disable; uniform float lum = 1.0; uniform float nuitee = 0.0; void fragment() { vec3 c = texture(img, UV).rgb; c = mix(c, c * vec3(0.10, 0.14, 0.26), nuitee); ALBEDO = c * lum; }"; baie.shader = sh
	var v := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(46, 19.2); v.mesh = qm; v.material_override = baie; v.position = Vector3(13.4, 3.2, -30); v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(v)
func _spot(p: Vector3, but: Vector3, c: Color, e: float, an: float, ombre := false) -> SpotLight3D:
	var l := SpotLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.spot_angle = an; l.spot_range = 30.0; l.spot_attenuation = 0.8; l.spot_angle_attenuation = 0.7; l.shadow_enabled = ombre; l.shadow_blur = 2.2; l.shadow_bias = 0.03 if World.hq else 0.20; l.shadow_normal_bias = 1.0 if World.hq else 4.5; l.light_size = 0.5 if World.hq else 0.0; l.light_specular = 0.0; add_child(l); l.look_at(O + but, Vector3.UP); l.set_meta("e", e); return l
func _lumieres() -> void:
	cle = _spot(Vector3(1.6, 8.0, 3.2), Vector3(0, 0.3, 0), Color(1.0, 0.975, 0.94), 4.2, 40.0, true); appoint = _spot(Vector3(-5.5, 3.6, 7.0), Vector3(0, 0.6, 0), Color(0.90, 0.94, 1.0), 1.0, 36.0); bord = _spot(Vector3(7.0, 4.4, -9.5), Vector3(0, 0.6, 0), Color(1.0, 0.8, 0.6), 2.6, 34.0, World.hq)
	fond_l = OmniLight3D.new(); fond_l.position = Vector3(-2.0, 4.6, -3.0); fond_l.omni_range = 16.0; fond_l.light_energy = 0.5; fond_l.light_specular = 0.0; fond_l.light_color = Color(1.0, 0.95, 0.88); fond_l.omni_attenuation = 0.7; add_child(fond_l); fond_l.set_meta("e", 0.5)
	for x: float in [-1.0, 1.0]: var l := _spot(Vector3(x * 7.0, 4.0, -7.5), Vector3(0, 0.6, 0), Color.WHITE, 0.0, 40.0); l.spot_range = 22.0; l.light_specular = 0.0; contre.append(l)
func _effets() -> void:
	var f := func(g: int, m: Mesh, p: Vector3) -> MeshInstance3D: var q := ShaderMaterial.new(); q.shader = load("res://shaders/colonne.gdshader"); q.set_shader_parameter("genre", g); var n := MeshInstance3D.new(); n.mesh = m; n.material_override = q; n.position = p; n.visible = false; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
	var c := CylinderMesh.new(); c.top_radius = 2.3; c.bottom_radius = 2.3; c.height = 11.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 48; colonne = f.call(0, c, Vector3(0, 5.5, 0)); var q := QuadMesh.new(); q.size = Vector2(5.6, 46.0); comete = f.call(1, q, Vector3.ZERO); var o := PlaneMesh.new(); o.size = Vector2(26, 26); onde = f.call(2, o, Vector3(0, 0.07, 0))
	pluie = CPUParticles3D.new(); pluie.emitting = false; pluie.one_shot = true; pluie.amount = 140 if World.hq else 60; pluie.lifetime = 2.6; pluie.explosiveness = 0.92; pluie.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; pluie.emission_sphere_radius = 1.6; pluie.direction = Vector3.UP; pluie.spread = 62.0; pluie.initial_velocity_min = 2.5; pluie.initial_velocity_max = 9.5; pluie.gravity = Vector3(0, -3.6, 0); pluie.damping_min = 0.8; pluie.damping_max = 2.0; pluie.scale_amount_min = 0.35; pluie.scale_amount_max = 1.0
	var cu := Curve.new(); cu.add_point(Vector2(0, 1)); cu.add_point(Vector2(0.6, 0.8)); cu.add_point(Vector2(1, 0)); pluie.scale_amount_curve = cu; var qm := QuadMesh.new(); qm.size = Vector2(0.075, 0.075); var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pm.vertex_color_use_as_albedo = true; pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.albedo_texture = _point(); qm.material = pm; pluie.mesh = qm; pluie.position = Vector3(0, 0.8, 0); add_child(pluie)
func _point() -> GradientTexture2D: var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.25, Color(1, 1, 1, 0.75)); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 32; t.height = 32; return t
func _miroir() -> void:
	vp = SubViewport.new(); vp.use_hdr_2d = true; vp.size = Vector2i(640, 360); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.positional_shadow_atlas_size = 0; vp.mesh_lod_threshold = 3.0; add_child(vp); mcam = Camera3D.new(); mcam.cull_mask = 0x7FFFF & ~(1 << 10); vp.add_child(mcam)
	var n: Environment = env.duplicate(); n.tonemap_mode = Environment.TONE_MAPPER_LINEAR; n.tonemap_exposure = 1.0; n.glow_enabled = false; n.adjustment_enabled = false; n.ssao_enabled = false; mcam.environment = n
	for m: ShaderMaterial in [sols, dalle]: m.set_shader_parameter("miroir", vp.get_texture())

# --- ouverture ---
func ouvrir() -> void:
	if jeu.inter.actif: jeu.inter.fermer()
	ouvert = true; visible = true; var h: float = jeu.main.atmos.tod; var n := "nuit"
	if h > 5.6 and h < 9.5: n = "aube"
	elif h >= 9.5 and h < 17.0: n = "jour"
	elif h >= 17.0 and h < 20.2: n = "soir"
	baie.set_shader_parameter("img", load("res://assets/ui/pan_%s.jpg" % n)); teinte_b = {"aube": Vector3(0.30, 0.27, 0.26), "jour": Vector3(0.36, 0.355, 0.34), "soir": Vector3(0.44, 0.235, 0.11), "nuit": Vector3(0.012, 0.018, 0.035)}[n]; force_b = {"aube": 0.6, "jour": 1.0, "soir": 0.9, "nuit": 0.12}[n]; bord.light_color = Color(teinte_b.x, teinte_b.y, teinte_b.z).lightened(0.55) if n != "nuit" else Color(0.5, 0.65, 1.0); baie.set_shader_parameter("lum", {"aube": 1.05, "jour": 1.05, "soir": 1.35, "nuit": 1.2}[n])
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; cam.make_current(); lumiere(1.0)
	if rato == null: rato = Perso.neuf("rato", 0, 12 if World.hq else 5); add_child(rato); rato.position = Vector3(3.75, 0.002, -0.5); rato.rotation.y = PI + 0.30; rato.anim = "attente"
	jeu.habiller_rato(rato); montrer(String(Sauve.d.actif)); _collection(); cadrer("accueil", true)
func fermer() -> void:
	ouvert = false; visible = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for m: Node in expo: m.queue_free()
	expo.clear()
func _collection() -> void: ## d'autres véhicules possédés : l'un levé sur le pont, l'autre garé près des jantes
	for m: Node in expo: m.queue_free()
	expo.clear(); var L: Array = Sauve.d.poss.keys().filter(func(v: String) -> bool: return v != id and v != Sauve.d.actif and Catalogue.fiche(v).genre == "voiture" and float(Modele.data()[v].l) < 5.0 and float(Modele.data()[v].la) < 2.12); L.sort_custom(func(x: String, y: String) -> bool: return Catalogue.fiche(x).etoiles > Catalogue.fiche(y).etoiles)
	for i in mini(L.size(), 2 if World.hq else 1):
		var P: Array = [PONT, PLACE][i]; var m := Modele.neuf(L[i], 1); Sauve.habiller(m, L[i]); add_child(m); m.assiette(); m.position = P[0]; m.rotation.y = P[1] + (PI if i == 1 else 0.0); m.visible = not gros; expo.append(m)
	_sol()
var gros := false # véhicule trop long pour laisser le pont et les objets autour
func _sol() -> void: ## ombre des voitures et néon sur le sol
	if id == "" or modele == null: return
	var s := taille(); var g: String = Catalogue.fiche(id).genre; gros = maxf(s.x, s.z) > 9.0 or g == "marcheur"; for n in libres: n.visible = not gros
	for m: Node3D in expo: m.visible = not gros
	var pr: Vector2 = {"voiture": Vector2(0.47, 0.47), "moto": Vector2(0.22, 0.42), "quad": Vector2(0.40, 0.44), "avion": Vector2(0.10, 0.42), "helico": Vector2(0.36, 0.30)}.get(g, Vector2(0.42, 0.44)); var y := 0.15 if g != "avion" else 0.8
	var ne := String(Sauve.perso(id).get("neon", "")); var cn := Color(ne) if ne != "" else Color.BLACK; cn = cn.srgb_to_linear()
	for m in [sols, dalle]: m.set_shader_parameter("caisse", Vector4(s.x * pr.x, s.z * pr.y, y + _garde(id), plateau.rotation.y)); m.set_shader_parameter("haut_c", s.y * 0.8 + _garde(id)); m.set_shader_parameter("neon", Vector3(cn.r, cn.g, cn.b) * (2.2 if plan.get("n", "") == "neon" else 0.5)); m.set_shader_parameter("voisin", Vector4(PLACE[0].x, PLACE[0].z, PLACE[1], 1.0 if expo.size() > 1 and not gros else 0.0))
func montrer(v: String, silhouette := false) -> void:
	if modele and id == v and not silhouette: Sauve.habiller(modele, v); _poser(); _sol(); _cabine(); return
	if modele: modele.queue_free()
	if not silhouette and id != "": yaw = PI - 0.62
	id = v; k_capot = 0.0; modele = Modele.neuf(v); plateau.add_child(modele); modele.repos(1.0); modele.assiette(); Sauve.habiller(modele, v); _poser(); modele.feu = 1.0; modele.mat.set_shader_parameter("phares", 0.55); if not silhouette: modele.scale = Vector3.ONE * 0.985; var t := modele.create_tween(); t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(modele, "scale", Vector3.ONE, 0.35)
	_sol(); if not plan.is_empty(): cadrer(plan.n)
func _poser() -> void: modele.position = Vector3(0, SOL_Y + _garde(id) + Modele.hauteur(id, modele.perso), 1.75 if Catalogue.fiche(id).genre == "attelage" else 0.0) # l'attelage est centré entre le char et les motos
func essayer(p: Dictionary) -> void: modele.equiper(p); _poser(); _cabine() ## pièce essayée avant l'achat
var lampe: OmniLight3D # baladeuse au-dessus du moteur
func _baladeuse() -> void: lampe = OmniLight3D.new(); lampe.omni_range = 2.6; lampe.light_color = Color(1.0, 0.96, 0.90); lampe.light_specular = 0.12; lampe.omni_attenuation = 1.2; add_child(lampe)
var k_capot := 0.0; var but_capot := 0.0; var but_yaw := NAN
func _garde(v: String) -> float: ## hauteur de pose : les bateaux et engins volants reposent sur le plateau
	var g: String = Catalogue.fiche(v).genre; return 0.55 if g in ["bateau", "sousmarin"] else (0.25 if g == "motovolante" else (-3.2 if g == "marcheur" else 0.0))
const ROUES_ := ["roues", "jante", "cjante", "pneus", "etrier", "freins"] # vues de près d’une roue
const DEDANS := ["interieur", "siege", "volant", "cpt", "arceau", "sellerie"] # vues prises depuis l'intérieur de la voiture
func _cabine() -> void: if modele: modele.cabine(plan.get("n", "") in DEDANS)
func taille() -> Vector3: var d: Dictionary = Modele.data()[id]; return Vector3(d.get("la", 1.9), d.get("h", 1.3), d.get("l", 4.5))
func cadrer(n: String, net := false) -> void: ## cadrages : accueil, liste, rato, invoc… et une vue par pièce dans l'atelier
	var s := taille() if id != "" else Vector3(1.9, 1.3, 4.5); var L := maxf(s.z, s.x * 1.02); var y0 := modele.position.y if modele else 0.0; plan = {"n": n, "v": Vector3(0, s.y * 0.46 + y0, 0), "r": L * 1.18 + 2.6, "f": 34.0, "x": 0.0, "y": -0.02, "e": 0.115, "a": 0.0}
	if id != "" and Catalogue.fiche(id).genre == "marcheur": plan.v.y = 1.95; plan.r = 11.2
	but_capot = 0.0; but_yaw = NAN; local = Vector3.INF; var A := Modele.atelier(id)
	match n:
		"liste": plan.y = -0.09; plan.r *= 1.08; plan.x = 0.07
		"boutique": plan.y = -0.09; plan.r *= 1.12; plan.x = -0.06
		"rato": plan.v = Vector3(3.75, 0.92, -0.5); plan.r = 4.2; plan.f = 30.0; plan.x = 0.15; plan.e = 0.05; plan.a = -0.25
		"invoc": plan.e = 0.055; plan.f = 40.0; plan.r = maxf(plan.r * 0.92, 6.4)
		"banniere": plan.x = -0.15; plan.y = 0.0; plan.e = 0.09
		_: if n != "accueil": _vue_piece(n, s, L, A)
	if rato: rato.visible = n == "rato" or n == "accueil" and (id == "" or Catalogue.fiche(id).genre != "marcheur")
	if modele: modele.demonter(n in ["freins", "etrier"])
	if net: vu = plan.duplicate()
	_cabine()
var local := Vector3.INF # point de la voiture suivi par la caméra, dans le repère de la voiture
func _vue_piece(n: String, s: Vector3, L: float, A: Dictionary) -> void: ## la caméra va voir la pièce : [point visé, distance, hauteur de vue, cap de la voiture]
	plan.r *= 1.02; plan.y = -0.01; zoom = 1.0; var ec := get_viewport().get_visible_rect().size; var pt := ec.y < 700.0; plan.x = -(360.0 if pt else 90.0) * 0.5 / ec.y * 0.986 # centrée dans la place laissée par le menu (et par la fiche, sur grand écran)
	var av := -s.z * 0.5; var ar := s.z * 0.5; var W: Array = Modele.data()[id].get("roues", []); var rav := Vector3(-s.x * 0.5, 0.33, av * 0.62); var rar := Vector3(-s.x * 0.5, 0.33, ar * 0.62)
	for w: Dictionary in W: var p := Vector3(w.p[0], w.p[1], w.p[2]); if p.x <= 0.01 and p.z < 0.0: rav = p
	for w: Dictionary in W: var p := Vector3(w.p[0], w.p[1], w.p[2]); if p.x <= 0.01 and p.z > 0.0: rar = p
	var V: Array = []; var f := PI - 0.62; var d := 0.62
	match n:
		"atelier": but_yaw = f
		"caisse": plan.e = 0.15; but_yaw = f
		"moteur": if not A.is_empty(): var arr: bool = A.mo[6] == 1; but_capot = 1.0; V = [Vector3(0, float(A.mo[2]) + 0.30, -float(A.mo[1])), 2.75, 0.80, 0.50 if arr else PI - 0.50]
		"ail": V = [Vector3(0, s.y * 0.70, ar * 0.80), 4.0, 0.26, d]
		"diff": V = [Vector3(0, 0.36, ar * 0.95), 3.3, 0.035, 0.42]
		"echap": V = [Vector3(-s.x * 0.18, 0.36, ar * 0.96), 2.7, 0.05, 0.50]
		"lame": V = [Vector3(0, 0.38, av * 0.92), 3.7, 0.07, PI - 0.50]
		"prise": V = [Vector3(0, s.y * 0.60, av * 0.55), 3.9, 0.42, PI - 0.42] if A.is_empty() or A.mo[6] != 1 else [Vector3(0, s.y * 0.66, ar * 0.50), 3.9, 0.46, 0.46] # moteur à l’arrière : son capot aussi
		"jupe": V = [Vector3(-s.x * 0.45, 0.38, 0), 4.3, 0.05, PI - 1.05]
		"ailes": V = [rav + Vector3(0, 0.22, 0.1), 3.5, 0.10, PI - 0.78]
		"toit": V = [Vector3(0, s.y * 0.92, -s.z * 0.03), 4.2, 0.17, PI - 0.50]
		"garde": V = [Vector3(0, s.y * 0.40, 0), L * 1.12 + 2.0, 0.03, PI - 1.28]
		"roues", "jante", "cjante": V = [rav, 2.9, 0.035, PI - 1.06]
		"pneus": V = [rav, 2.2, 0.05, PI - 0.95]
		"etrier", "freins": V = [rav + Vector3(0, 0, 0.16), 2.25, 0.10, PI - 1.16]
		"vitres": V = [Vector3(0, s.y * 0.74, 0), 4.7, 0.13, PI - 1.02]
		"face0", "face1": V = [Vector3(0, s.y * 0.46, 0), L * 1.16 + 2.2, 0.06, PI * 0.5 if n == "face0" else -PI * 0.5]
		"face2": V = [Vector3(0, s.y * 0.5, 0), 3.4, 1.45, PI * 0.5, rad_to_deg(2.0 * atan(L * 0.16))]
		"face3": V = [Vector3(0, s.y * 0.46, av * 0.8), 4.4, 0.12, PI]
		"face4": V = [Vector3(0, s.y * 0.5, ar * 0.8), 4.0, 0.12, 0.0]
		"motif": V = [Vector3(0, s.y * 0.5, av * 0.2), L * 0.95 + 2.4, 0.34, PI - 0.45]
		"neon": V = [Vector3(0, s.y * 0.36, 0), L * 1.12 + 2.7, 0.10, PI - 0.80]
		"interieur", "siege", "volant", "cpt", "arceau", "sellerie":
			var D: Dictionary = Modele.data()[id]; var S := Vector3(D.siege[0], D.siege[1], D.siege[2]); var W2 := Vector3(D.volant.p[0], D.volant.p[1], D.volant.p[2]) if D.has("volant") else S
			match n:
				"volant": V = [W2 + Vector3(0.02, 0.0, 0.0), 0.74, 0.30, -0.52, 52.0]
				"cpt": V = [W2 + Vector3(0.16, 0.06, -0.20), 0.92, 0.26, -0.24, 52.0]
				"arceau": V = [Vector3(0, S.y + 0.46, S.z + 0.40), 1.22, 0.10, PI + 0.10, 66.0]
				_: V = [Vector3(0, S.y + 0.27, S.z + 0.08), 1.0, 0.36, PI + 0.16, 60.0]
		"turbo":
			if A.is_empty(): V = [Vector3(0, 0.42, ar * 0.9), 3.9, 0.10, 0.55]
			else: var arr: bool = A.mo[6] == 1; var ab := Vmsh.surface("a_" + id, "nitro3").get_aabb(); but_capot = 1.0; V = [Vector3(ab.end.x - 0.20, ab.end.y - 0.10, ab.get_center().z), 2.0, 0.80, -0.30 if arr else PI + 0.45] # la bouteille est près de l’habitacle, à droite
	if not V.is_empty(): local = V[0]; plan.r = V[1] * (maxf(s.z / 4.4, 1.0) if n not in ["neon", "garde", "motif", "face0", "face1", "face2"] + DEDANS else 1.0); plan.e = V[2]; but_yaw = V[3]; plan.f = V[4] if V.size() > 4 else 32.0; plan.v = Basis(Vector3.UP, but_yaw) * local + Vector3(0, modele.position.y if modele else 0.0, 0)
	var et := clampf(1600.0 / maxf(get_viewport().get_visible_rect().size.x, 1.0), 1.0, 1.6); plan.r *= 1.0 + (et - 1.0) * (0.5 if V.is_empty() else (0.25 if V.size() < 5 else 0.0)) # petit écran : le menu prend plus de place
func lumiere(k: float) -> void: jour = k; b = Vector3.ONE * k
func _process(dt: float) -> void:
	if not ouvert: return
	tem += dt; var k := 1.0 - exp(-dt * 5.0); for q: String in ["v", "r", "f", "x", "y", "e", "a"]: vu[q] = lerp(vu[q], plan[q], k)
	if not glisse: vyaw = lerpf(vyaw, 0.10 if is_nan(but_yaw) else 0.0, 1.0 - exp(-dt * 1.6))
	if glisse: but_yaw = NAN if is_nan(but_yaw) else yaw # la personne tourne la voiture : on garde son angle
	elif not is_nan(but_yaw): yaw = lerp_angle(yaw, but_yaw, 1.0 - exp(-dt * 4.0))
	if modele and k_capot != but_capot: k_capot = move_toward(k_capot, but_capot, dt * 1.25); modele.capot(smoothstep(0.0, 1.0, k_capot))
	if k_capot > 0.0 and modele:
		if lampe == null: _baladeuse()
		var M: Array = Modele.atelier(id).get("mo", []); if not M.is_empty(): lampe.position = plateau.basis * Vector3(0.25, float(M[2]) + 1.25, -float(M[1]) * 1.10) + Vector3(0, modele.position.y, 0); lampe.light_energy = 3.0 * k_capot
	if plan.get("n", "") in DEDANS and modele:
		if lampe == null: _baladeuse()
		var se: Array = modele.d.siege; lampe.position = plateau.basis * Vector3(0.0, taille().y - 0.16, float(se[2]) - 0.35) + Vector3(0, modele.position.y, 0); lampe.light_energy = 0.55; lampe.visible = true
	elif modele and plan.get("n", "") in ROUES_ and local != Vector3.INF:
		if lampe == null: _baladeuse()
		lampe.position = plateau.basis * (local + Vector3(-1.05, 0.55, -0.45)) + Vector3(0, modele.position.y, 0); lampe.light_energy = 2.2; lampe.visible = true
	elif lampe: lampe.visible = k_capot > 0.0 and is_nan(but_yaw) == false
	if local != Vector3.INF and modele: plan.v = Basis(Vector3.UP, yaw) * local + Vector3(0, modele.position.y, 0) # la caméra reste sur la pièce, même quand on tourne la voiture
	yaw += vyaw * dt; plateau.rotation.y = yaw; for m in [sols, dalle]: m.set_shader_parameter("caisse", Vector4(m.get_shader_parameter("caisse").x, m.get_shader_parameter("caisse").y, m.get_shader_parameter("caisse").z, yaw))
	tamis = lerpf(tamis, 0.30 if plan.n == "neon" else 1.0, 1.0 - exp(-dt * 3.5)); if absf(tamis - 1.0) < 0.004: tamis = 1.0
	var e: float = clampf(float(vu.e) + el - 0.13, 0.015, 1.05 if plan.get("n", "") != "face2" else 1.45); var r: float = vu.r * zoom; var a: float = vu.a; var v: Vector3 = vu.v
	secousse = maxf(secousse - dt * 1.8, 0.0); var tr := Vector3(sin(tem * 71.0), sin(tem * 63.0 + 1.0), 0) * 0.035 * secousse * secousse
	cam.position = v + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * r + tr; cam.position.y = clampf(cam.position.y, 0.16, 4.15); cam.look_at(O + v, Vector3.UP); cam.fov = vu.f; cam.h_offset = float(vu.x) * r * 0.62; cam.v_offset = float(vu.y) * r * 0.62
	if rato and rato.visible: rato.maj(dt); rato.regard = lerpf(rato.regard, clampf(sin(tem * 0.35) * 0.5, -0.4, 0.4), dt)
	var kt := (b * tamis * 0.90).max(Vector3.ONE * 0.022); var kj := teinte_b * lerpf(1.0, 0.04, nuitee) * lerpf(0.25, 1.0, tamis) * lerpf(0.15, 1.0, jour); var ha := Vector3.ZERO; for l in contre: ha += Vector3(l.light_color.r, l.light_color.g, l.light_color.b) * l.light_energy * 0.012
	var eta := [kt.snappedf(0.004), kj.snappedf(0.004)]
	if eta != eta_ciel: # la pièce et le ciel de reflets ne changent que si la lumière change
		eta_ciel = eta; ciel.set_shader_parameter("tubes", kt); ciel.set_shader_parameter("jour", kj)
		for m in mats: m.set_shader_parameter("tubes", kt); m.set_shader_parameter("jour", kj)
	for m in [sols, dalle]: m.set_shader_parameter("halo", ha)
	baie.set_shader_parameter("nuitee", nuitee)
	for l: Light3D in [cle, appoint, bord, fond_l]: l.light_energy = float(l.get_meta("e")) * jour * (lerpf(1.0, 0.1, nuitee) * force_b if l == bord else tamis)
	RenderingServer.global_shader_parameter_set("cam_pos", cam.global_position)
	var bs := cam.global_basis; var f := -bs.z; var u := bs.y; f.y = -f.y; u.y = -u.y; mcam.fov = cam.fov; mcam.near = 0.1; mcam.far = cam.far; mcam.h_offset = cam.h_offset; mcam.v_offset = -cam.v_offset; var c := cam.global_position; var c2 := Vector3(c.x, 2.0 * O.y - c.y, c.z); mcam.look_at_from_position(c2, c2 + f, -u); var sz := Vector2i(cam.get_viewport().get_visible_rect().size * (0.55 if World.hq else 0.4)) / 8 * 8; if vp.size != sz: vp.size = sz
func tourner(d: Vector2) -> void: vyaw = d.x * 0.42; yaw += d.x * 0.0055; el = clampf(el + d.y * 0.0022, 0.02, 0.62)

# --- invocation ---
func eteindre() -> void: ## le hall s'assombrit, la baie passe à la nuit
	if rato: rato.visible = false
	var t := create_tween().set_parallel(); t.tween_method(lumiere, jour, 0.0, 0.55); t.tween_property(self, "nuitee", 1.0, 0.55); t.tween_property(anneau, "emission_energy_multiplier", 0.4, 0.5); await t.finished
func arrivee_comete(c: Color) -> void: ## une étoile filante entre par la porte ouverte et tombe sur le plateau
	if modele: modele.visible = false
	cadrer("invoc"); plan.v = Vector3(0.8, 1.7, 0); plan.r = 10.0; plan.f = 46.0; plan.e = 0.03; var m: ShaderMaterial = comete.material_override; m.set_shader_parameter("teinte", c); m.set_shader_parameter("force", 7.0); comete.visible = true; Sons.son("comete", 0.75, 1.55); var a := Vector3(20.4, 6.6, -28); var z := Vector3(0, 0.6, 0); var t := 0.0
	while t < 1.0:
		t = minf(t + get_process_delta_time() / 1.35, 1.0); var x := pow(t, 1.7); var p := a.lerp(z, x) + Vector3(0, sin(x * PI) * 0.8, 0); var d := (z - a).normalized(); comete.position = p; var vz := (cam.position - p).normalized(); var vy := -d; var vx := vy.cross(vz).normalized(); vz = vx.cross(vy).normalized(); comete.basis = Basis(vx, vy, vz) * Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.42, x)); comete.position -= d * 20.3 * lerpf(1.0, 0.42, x); await get_tree().process_frame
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
	anneau.emission = REPOS
	var t := create_tween().set_parallel(); t.tween_method(lumiere, jour, 1.0, 0.6); t.tween_property(self, "nuitee", 0.0, 0.8); t.tween_property(anneau, "emission_energy_multiplier", 1.2, 0.6)
