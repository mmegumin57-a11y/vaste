extends Node3D
var terrain: Terrain
var atmos: Atmos
var water: Water
var veg: Veg
var bati: Bati
var lampes: Lampes
var vivant: Vivant
var souffle: Souffle # neige soufflée, sable, cheminées
var sol: Sol
var meteo: Meteo
var cam: CamJeu
var jeu: Jeu
var charg: Chargement # écran de chargement, sur PC
var cinema: Cinema
var qualite: Qualite
var fond: Fond
var route_t := 0.0
var route_y := 0.0
var route_k := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--vignettes="): var q := Vignettes.new(); q.dossier = a.substr(12); add_child(q); set_process(false); return
	var banc := false; var titre := "--titre" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shots=") or a.begins_with("--film=") or a.begins_with("--essai=") or a.begins_with("--course=") or a.begins_with("--jeu=") and not titre: banc = true
	if not web and not banc: charg = Chargement.new(); add_child(charg); set_process(false); await get_tree().process_frame; await get_tree().process_frame
	if web: set_process(false); get_tree().paused = true
	await _souffle("monde lu", 0.04)
	terrain = Terrain.new(); add_child(terrain)
	await _souffle("terrain", 0.06)
	atmos = Atmos.new(); add_child(atmos)
	await _souffle("atmos", 0.08)
	water = Water.new(); add_child(water); water.setup_env(atmos.env)
	await _souffle("water", 0.10)
	veg = Veg.new(); add_child(veg)
	await _souffle("veg", 0.12)
	bati = Bati.new(); add_child(bati)
	await _souffle("bati", 0.14)
	lampes = Lampes.new(); add_child(lampes)
	await _souffle("lampes", 0.16)
	vivant = Vivant.new(); add_child(vivant); vivant.setup(bati); vivant.v3.at = atmos; lampes.salles = vivant.J.get("salles", []); souffle = Souffle.new(atmos, vivant.J.get("feux", [])); add_child(souffle)
	await _souffle("vivant", 0.18)
	sol = Sol.new(); add_child(sol); sol.setup(bati, veg); add_child(Piquets.new())
	await _souffle("sol", 0.20)
	fond = Fond.new(); add_child(fond)
	await _souffle("fond", 0.22)
	meteo = Meteo.new(); add_child(meteo); meteo.setup(atmos)
	await _souffle("meteo", 0.24)
	cam = CamJeu.new(); cam.fixe = true; cam.fov = 62.0; add_child(cam); cam.make_current(); cam.position = Vector3(100, 240, 900)
	await _souffle("cam", 0.26)
	if water.vp:
		for q: ShaderMaterial in [bati.mat, terrain.mat]: q.set_shader_parameter("miroir", water.vp.get_texture())
	cam.env_retro = water.mcam.environment if water.mcam else null
	cinema = Cinema.new(); cinema.main = self; add_child(cinema)
	await _souffle("cinema", 0.28)
	qualite = Qualite.new(); qualite.main = self; add_child(qualite)
	await _souffle("qualite", 0.30)
	banc = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots=") or a.begins_with("--film=") or a.begins_with("--essai="): banc = true
	if not banc: jeu = Jeu.new(); jeu.main = self; add_child(jeu)
	await _souffle("jeu", 0.32)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): var s := Shots.new(); s.file = a.substr(8); s.main = self; add_child(s)
		elif a.begins_with("--film="): var s := Film.new(); s.file = a.substr(7); s.main = self; add_child(s)
		elif a.begins_with("--course="): var q := a.substr(9).split(","); _banc(q)
		elif a.begins_with("--jeu="): var s := Scenario.new(); s.file = a.substr(6); s.main = self; s.jeu = jeu; add_child(s)
		elif a.begins_with("--essai="): var s := Essai.new(); s.quoi = a.substr(8); s.main = self; add_child(s)
	if charg: set_process(true)
	if web: set_process(true); await _chauffe(); await _chauffe_garage(); get_tree().paused = false; JavaScriptBridge.eval("window.vasteFini&&vasteFini()")

# --- version web : démarrage par étapes ---
var web := OS.has_feature("web")
func _souffle(n: String, k: float) -> void: ## la page respire entre deux étapes et sa jauge avance
	Mes.etape(n)
	if web: JavaScriptBridge.eval("window.vasteProgres&&vasteProgres(%.3f)" % k); await get_tree().process_frame
	elif is_instance_valid(charg): charg.avance(k * 1.9); await get_tree().process_frame
func _chauffe() -> void: ## prépare tous les effets visuels derrière l'écran de chargement, pour qu'aucun ne fasse saccader la partie
	var L: Array[Node3D] = []
	for n: Node in get_children(): if n is Node3D and n != cam and n != atmos and (n as Node3D).visible: L.append(n); (n as Node3D).visible = false
	for i in L.size():
		if is_instance_valid(L[i]): L[i].visible = true
		await _souffle("affiche " + L[i].name, 0.36 + 0.24 * (i + 1) / L.size())
	var vus := {}; var E: Array = [] # un échantillon de chaque matière : [matière, en lot ?, couches]
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D; var M: Array[Material] = []; var lot := n is MultiMeshInstance3D or n is GPUParticles3D; var me: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh else ((n as GPUParticles3D).draw_pass_1 if n is GPUParticles3D else null))
		if g.material_override: M.append(g.material_override)
		elif me: for k in me.get_surface_count(): var a: Material = (n as MeshInstance3D).get_active_material(k) if n is MeshInstance3D else me.surface_get_material(k); if a: M.append(a)
		for m: Material in M.duplicate(): if m.next_pass: M.append(m.next_pass)
		for m: Material in M:
			var c := "%s%s" % [(m as ShaderMaterial).shader.get_rid().get_id() if m is ShaderMaterial and (m as ShaderMaterial).shader else m.get_rid().get_id(), lot]; if not vus.has(c): vus[c] = true; E.append([m, lot, g.layers])
	var tri := QuadMesh.new(); tri.size = Vector2.ONE * 0.01; var sp := SpotLight3D.new(); sp.spot_range = 40.0; sp.light_energy = 0.001; sp.visible = false; add_child(sp); var om := OmniLight3D.new(); om.omni_range = 40.0; om.light_energy = 0.001; om.visible = false; add_child(om)
	var T: Array = [] # toutes les matières sans lumière, puis dans les phares, puis sous les lampadaires
	for e: Array in E: T.append([e, false, false])
	for e: Array in E: if _eclaire(e[0]): T.append([e, true, false])
	for e: Array in E: if _eclaire(e[0]) and (int(e[2]) & (1 << 9)): T.append([e, false, true]); T.append([e, true, true])
	var i := 0
	while i < T.size():
		var D: Array[Node] = []; sp.visible = T[i][1]; om.visible = T[i][2]; var f := -cam.global_basis.z; var o := cam.global_position + f * 2.0; sp.global_transform = cam.global_transform; om.global_position = o; var j := i
		while j < T.size() and j < i + 3 and T[j][1] == T[i][1] and T[j][2] == T[i][2]:
			var e: Array = T[j][0]; var d: GeometryInstance3D
			if e[1]: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = tri; mm.instance_count = 1; var x := MultiMeshInstance3D.new(); x.multimesh = mm; d = x
			else: var x := MeshInstance3D.new(); x.mesh = tri; d = x
			d.material_override = e[0]; d.layers = e[2]; d.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0); add_child(d); d.global_position = o; D.append(d); j += 1
		await _souffle("matières %d/%d" % [j, T.size()], 0.60 + 0.38 * j / T.size()); await get_tree().process_frame
		for d in D: d.queue_free()
		i = j
	sp.queue_free(); om.queue_free(); await _souffle("prêt", 1.0)
func _eclaire(m: Material) -> bool: ## matière sensible aux lumières ?
	if m is ShaderMaterial: return not "unshaded" in (m as ShaderMaterial).shader.code.get_slice("\n", 1)
	return (m as BaseMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED if m is BaseMaterial3D else false

func _chauffe_garage() -> void: ## le garage s'ouvre juste après l'écran-titre : ses effets se préparent derrière l'écran de chargement, sinon le premier passage fige l'image plusieurs secondes
	if jeu == null: return
	var c := get_viewport().get_camera_3d(); monde(false); var g: Garage = jeu.hall(); g.ouvrir()
	for k in 4: await _souffle("garage %d" % k, 0.985)
	g.fermer(); monde(true); if c: c.make_current()
var dedans := false # dans un intérieur « à part » : rien du monde ne se met à jour
func monde(o: bool) -> void: ## affiche ou masque le monde (garage, intérieurs)
	for n: Node3D in [terrain, water, veg, bati, lampes, vivant, souffle, meteo, atmos, fond]: n.visible = o
	if water.vp and not o: water.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for n: Node in get_children(): if n is Vehicule or n is Joueur or n is Trafic or n is Foule or n is Courses or n is Effets: (n as Node3D).visible = o
	cinema.visible = o
func _process(dt: float) -> void:
	var vw := get_viewport(); RenderingServer.global_shader_parameter_set("jit", float(Engine.get_frames_drawn() % 8) * 5.588 if vw.use_taa or vw.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 else 0.0)
	var c := get_viewport().get_camera_3d()
	if c: RenderingServer.global_shader_parameter_set("cam_pos", c.global_position); World.sous = move_toward(World.sous, 1.0 if World.en_tunnel(c.global_position) or lampes.dedans > 0.5 else 0.0, dt * 3.0); _monde_maj(c, dt)
func _monde_maj(c: Camera3D, dt: float) -> void:
	if dedans: Mes.image(dt); return
	if not World.hq: Vue.maj(c)
	var p := c.global_position; Mes.image(dt); Mes.deb(); terrain.update(p); Mes.fin("terrain"); water.update(p, atmos.time, c); Mes.fin("eau"); veg.update(p); Mes.fin("vegetation"); bati.update(p); Mes.fin("batiments"); lampes.update(p, maxf(atmos.nightf, atmos.val * 0.3), atmos.hum); vivant.update(atmos.time, atmos.nightf); Mes.fin("vivant"); souffle.maj(dt, p); Mes.fin("souffle"); fond.maj(p, atmos); Mes.fin("fond"); meteo.update(p, dt); Mes.fin("meteo"); cinema.maj(dt); _route(c, dt); Mes.fin("route")

func _route(c: Camera3D, dt: float) -> void: ## plan du miroir pour la route mouillée la plus proche
	if water.mcam == null: return
	route_t -= dt
	if route_t < 0.0:
		route_t = 0.25; route_k = 0.0
		if atmos.hum > 0.12:
			var p := c.global_position - c.global_basis.z * 9.0
			if p.x > -420.0 and p.x < 1330.0 and p.z > 1700.0 and p.z < 3260.0 and c.global_position.y < 30.0: route_y = Reseau.V.y + 0.02; route_k = 1.0
			else: var r := Reseau.pres(p); if r.has("p") and r.d < 26.0 and c.global_position.y - r.p.y < 24.0 and c.global_position.y > r.p.y: route_y = r.p.y + 0.02; route_k = 1.0
	water.route = route_k; water.route_y = route_y; bati.mat.set_shader_parameter("miroir_on", route_k * smoothstep(0.1, 0.5, atmos.hum)); terrain.mat.set_shader_parameter("miroir_on", route_k * smoothstep(0.1, 0.5, atmos.hum))

func on_shot(s: Dictionary) -> void:
	if s.has("saison"): meteo.saison = int(s.saison)
	if s.has("meteo"): meteo.imposer(s.meteo); meteo.brusque()
	else: meteo.fixe = true; meteo.cible = Vector4(atmos.cover, atmos.rain, atmos.storm, 1.0)
	meteo.update(cam.global_position, 0.1, true)
	bati.update(cam.global_position, true); veg.update(cam.global_position, true); veg.update(cam.global_position, true)

func _banc(q: PackedStringArray) -> void: ## --course=cala,1,4 : course complète en pilotage automatique, puis fin
	await get_tree().create_timer(0.4).timeout; jeu.courses.saute = true; jeu.courses.seul = "seul" in q; if q.size() > 5: jeu.courses.veh_banc = q[5]
	await jeu.courses.banc(q[0], int(q[1]) if q.size() > 1 else 1, float(q[2]) if q.size() > 2 else 4.0, int(q[3]) if q.size() > 3 else 0); get_tree().quit()
