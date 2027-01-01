class_name CarteVue extends Control
## Carte en relief (mini-carte, agrandie ou plein écran) : une petite scène 3D à part (sol, routes, immeubles, itinéraire), puis les repères et les noms dessinés par-dessus.
const OUV := 0.3443 # tangente du demi-angle de vue (38°)
static var M := {} # formes partagées par toutes les cartes : routes, pistes, immeubles
static var noms_rues: Array = [] # [nom, milieu]
var jeu: Node
var centre := Vector2.ZERO
var ech := 620.0 ## mètres sur la hauteur, au centre
var angle := 0.0
var pente := 0.95 ## inclinaison : 0 = vue de dessus
var ronde := true ## petite carte (posée sur le jeu) ; faux : plein écran
var grande := 0.0 ## 0 petite, 1 agrandie : les noms apparaissent
var vue: SubViewport
var img: TextureRect
var cam: Camera3D
var dessus: Control
var trajet: MeshInstance3D
var immeubles: Node3D
var ombres: Node3D
var env: Environment
var mats: Array[ShaderMaterial] = []
var vus := [0, Vector3.ZERO, Vector3.ZERO] # itinéraire déjà construit
var tf := 0.0
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
func _ready() -> void:
	if M.is_empty(): _formes()
	vue = SubViewport.new(); vue.own_world_3d = true; vue.render_target_update_mode = SubViewport.UPDATE_DISABLED; vue.msaa_3d = Viewport.MSAA_4X; vue.handle_input_locally = false; vue.positional_shadow_atlas_size = 0; add_child(vue)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	cam = Camera3D.new(); cam.fov = rad_to_deg(atan(OUV) * 2.0); cam.environment = env; vue.add_child(cam); cam.current = true
	var sol := PlaneMesh.new(); sol.size = Vector2(90000, 90000); var ms := _mat("carte_sol", 0); ms.set_shader_parameter("lacs", M.lacs); _forme(sol, ms)
	for r: Array in [["pistes", 1, 0.8, 1.0, Color(0.294, 0.290, 0.271), Color(0.078, 0.094, 0.157)], ["pistes", 2, 0.8, 0.0, Color(0.886, 0.753, 0.549), Color(0.66, 0.50, 0.32)], ["routes", 3, 1.1, 1.0, Color(0.294, 0.290, 0.271), Color(0.078, 0.094, 0.157)], ["routes", 4, 1.1, 0.0, Color.WHITE, Color(1.0, 0.808, 0.502)]]:
		var m := _mat("carte_route", r[1]); m.set_shader_parameter("mini", r[2]); m.set_shader_parameter("bord", r[3]); m.set_shader_parameter("jour", Vector3(r[4].r, r[4].g, r[4].b)); m.set_shader_parameter("soir", Vector3(r[5].r, r[5].g, r[5].b)); _forme(M[r[0]], m)
	immeubles = Node3D.new(); ombres = Node3D.new(); vue.add_child(ombres); vue.add_child(immeubles); var mb := _mat("carte_bati", 0); var mo := _mat("carte_ombre", 5)
	for b: Mesh in M.bati: _forme(b, mb, immeubles); _forme(b, mo, ombres)
	var g2 := _mat("carte_gps2", 7); g2.set_shader_parameter("opa", 0.62); var g1 := _mat("carte_gps", 6); g1.next_pass = g2; trajet = _forme(null, g1)
	img = TextureRect.new(); img.texture = vue.get_texture(); img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode = TextureRect.STRETCH_SCALE; img.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(img); add_child(img); var mi := ShaderMaterial.new(); mi.shader = load("res://shaders/carte.gdshader"); mi.set_shader_parameter("plein", 0.0 if ronde else 1.0); img.material = mi
	dessus = Control.new(); dessus.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(dessus); add_child(dessus); dessus.draw.connect(_dessine)
func _process(_dt: float) -> void: if not ronde: rafraichir() # plein écran : en continu, un dessin demandé une seule fois après une pause peut être sauté
func _mat(n: String, p: int) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); m.render_priority = p; mats.append(m); return m
func _forme(m: Mesh, mat: Material, ou: Node = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.extra_cull_margin = 60.0; (ou if ou else vue).add_child(i); return i
# --- formes, construites une seule fois
static func _formes() -> void:
	var D := [_ruban(), _ruban()]
	for id: String in Reseau.R:
		var r: Dictionary = Reseau.R[id]; var L := PackedVector2Array(); var p: PackedVector3Array = r.p; var dern := Vector2.ZERO
		for i in p.size(): # un point de temps en temps en ligne droite, tous dans les virages
			var q := Vector2(p[i].x, p[i].z)
			if i > 0 and i < p.size() - 1: var d := q - L[-1]; var s := Vector2(p[i + 1].x, p[i + 1].z) - q; if d.length() < 3.0 or (d.length() < 90.0 and absf(dern.angle_to(s)) < 0.05): continue
			if i < p.size() - 1: dern = Vector2(p[i + 1].x, p[i + 1].z) - q
			L.append(q)
		_tracer(D[0 if r.t == "dirt" else 1], L, float(r.w) * 0.5)
	var vus_n := {}
	for e: Array in Reseau.V.edges:
		var a := Reseau.N[int(e[0])]; var b := Reseau.N[int(e[1])]; var p := Vector2(a.x, a.z); var q := Vector2(b.x, b.z); var d := (q - p).normalized() * float(e[2]) * 0.4; _tracer(D[1], PackedVector2Array([p - d, q + d]), float(e[2]) * 0.42)
		if e.size() > 3 and str(e[3]) != "": vus_n.get_or_add(str(e[3]), []).append((p + q) * 0.5)
	for n: String in vus_n: for i in range(0, (vus_n[n] as Array).size(), 2): noms_rues.append([n, vus_n[n][i]])
	M = {"pistes": _maille(D[0]), "routes": _maille(D[1]), "bati": []}; var C := {}; var B := PackedByteArray(); B.resize(768 * 768)
	for i in B.size(): if World.lake[i] > 0: B[i] = 255
	M.lacs = ImageTexture.create_from_image(Image.create_from_data(768, 768, false, Image.FORMAT_R8, B))
	for b: Array in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/plan.json")):
		var P := PackedVector2Array(); for i in range(2, b.size(), 2): P.append(Vector2(b[i], b[i + 1]))
		var T := Geometry2D.triangulate_polygon(P); if T.is_empty(): continue
		var c := Vector2i(floori(P[0].x / 900.0), floori(P[0].y / 900.0)); if not C.has(c): C[c] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
		var q: Array = C[c]; var y0 := float(b[0]); var y1 := float(b[1]); var n := P.size(); var h := Vector2(y1, fposmod(P[0].x * 0.37 + P[0].y * 0.11, 1.0)); var k: int = q[0].size(); var s := 1.0 if not Geometry2D.is_polygon_clockwise(P) else -1.0
		for i in n: q[0].append(Vector3(P[i].x, y1, P[i].y)); q[1].append(Vector3.UP); q[2].append(Vector2(-1, y1)); q[3].append(h)
		for i in T: q[4].append(k + i)
		var l := 0.0
		for i in n:
			var a := P[i]; var e := P[(i + 1) % n]; var t := e - a; var no := Vector3(t.y, 0, -t.x).normalized() * s; k = q[0].size()
			for z: Array in [[a, y0, l], [e, y0, l + t.length()], [e, y1, l + t.length()], [a, y1, l]]: q[0].append(Vector3(z[0].x, z[1], z[0].y)); q[1].append(no); q[2].append(Vector2(z[2], z[1])); q[3].append(h)
			q[4].append_array([k, k + 1, k + 2, k, k + 2, k + 3]); l += t.length()
	for c: Vector2i in C: var q: Array = C[c]; var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = q[0]; A[Mesh.ARRAY_NORMAL] = q[1]; A[Mesh.ARRAY_TEX_UV] = q[2]; A[Mesh.ARRAY_TEX_UV2] = q[3]; A[Mesh.ARRAY_INDEX] = q[4]; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); M.bati.append(m)
static func _ruban() -> Array: return [PackedVector3Array(), PackedFloat32Array(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
static func _tracer(R: Array, L: PackedVector2Array, w: float) -> void: ## ruban d'un tracé : deux points par sommet, écartés par la matière
	var n := L.size(); if n < 2: return
	var k: int = R[0].size(); var reste := 0.0; for i in n - 1: reste += L[i].distance_to(L[i + 1])
	for i in n:
		var a := (L[i] - L[maxi(i - 1, 0)]).normalized(); var b := (L[mini(i + 1, n - 1)] - L[i]).normalized(); if i == 0: a = b
		if i == n - 1: b = a
		var t := (a + b).normalized() if (a + b).length() > 0.2 else a; var o := Vector2(-t.y, t.x) * minf(1.0 / maxf(absf(t.dot(b)), 0.1), 1.6)
		for s: float in [-1.0, 1.0]: R[0].append(Vector3(L[i].x, 0, L[i].y)); R[1].append_array([o.x * s, 0.0, o.y * s, 0.0]); R[2].append(Vector2(w, reste)); R[3].append(Vector2(s, 0))
		if i < n - 1: var j := k + i * 2; R[4].append_array([j, j + 1, j + 2, j + 1, j + 3, j + 2]); reste -= L[i].distance_to(L[i + 1])
static func _maille(R: Array) -> ArrayMesh: ## le travers passe par CUSTOM0 : une normale serait ramenée à une longueur de 1
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = R[0]; A[Mesh.ARRAY_CUSTOM0] = R[1]; A[Mesh.ARRAY_TEX_UV] = R[2]; A[Mesh.ARRAY_TEX_UV2] = R[3]; A[Mesh.ARRAY_INDEX] = R[4]; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
# --- projection : la même pour l'image 3D et pour les dessins du dessus
func _recul() -> float: return ech * 0.5 / OUV
func ecran(p: Vector2, h := 0.0) -> Vector2: ## point du monde → point de la carte ; très loin si le point est derrière
	var q := (p - centre).rotated(-angle); var D := _recul(); var z := D - q.y * sin(pente) - h * cos(pente); if z < D * 0.08: return Vector2(-1e5, 1e5)
	var k := size.y / ech * D / z; return size * 0.5 + Vector2(q.x * k, (q.y * cos(pente) - h * sin(pente)) * k)
func monde(e: Vector2) -> Vector2:
	var D := _recul(); var k := size.y / ech; var y := -(e.y - size.y * 0.5) / k; var v := clampf(y * D / maxf(D * cos(pente) - y * sin(pente), D * 0.05), -4.0 * ech, 4.0 * ech); return centre + Vector2((e.x - size.x * 0.5) / k * (D + v * sin(pente)) / D, -v).rotated(angle)
func rafraichir() -> void:
	if size.y < 8.0 or not is_inside_tree(): return
	var D := _recul(); var av := Vector2(0, -1).rotated(angle); var f := Vector3(av.x, 0, av.y); var c := Vector3(centre.x, 0, centre.y); cam.near = D * 0.05; cam.far = D * 40.0
	cam.transform = Transform3D(Basis.looking_at(f * sin(pente) - Vector3.UP * cos(pente), f * cos(pente) + Vector3.UP * sin(pente)), c - (f * sin(pente) - Vector3.UP * cos(pente)) * D)
	var pt := get_viewport().get_final_transform().get_scale().y if get_viewport() is Window else 1.0; var t := Vector2i((size * pt).clamp(Vector2(16, 16), Vector2(2560, 1600))); if vue.size != t: vue.size = t
	var nu := smoothstep(0.12, 0.62, float(jeu.main.atmos.nightf)) if jeu else 0.0; env.background_color = Color(0.81, 0.89, 0.93).lerp(Color(0.135, 0.170, 0.310), nu); var pres := ech < 3000.0; immeubles.visible = pres; ombres.visible = pres and pente > 0.1; tf = fmod(Time.get_ticks_msec() * 0.00045, 1.0)
	for m in mats: m.set_shader_parameter("nuit", nu); m.set_shader_parameter("recul", D); m.set_shader_parameter("brume", smoothstep(0.3, 0.8, pente))
	var hb := 0.34 * smoothstep(3000.0, 2300.0, ech); for i: int in [5, 6]: mats[i].set_shader_parameter("haut", hb)
	mats[6].set_shader_parameter("force", 0.36 if nu < 0.5 else 0.25)
	for i: int in [7, 8]: mats[i].set_shader_parameter("mini", (3.6 if ronde else 4.2) * pt); mats[i].set_shader_parameter("pas", ech * 0.075); mats[i].set_shader_parameter("temps", tf)
	for i: int in [1, 2, 3, 4]: mats[i].set_shader_parameter("mini", (0.55 if i < 3 else 0.85) * pt * clampf(1900.0 / ech, 0.55, 1.0)); mats[i].set_shader_parameter("bord", 0.9 * pt if i % 2 else 0.0)
	(img.material as ShaderMaterial).set_shader_parameter("taille", size); _suivre(); vue.render_target_update_mode = SubViewport.UPDATE_ONCE; dessus.queue_redraw()
func _suivre() -> void: ## itinéraire refait seulement quand il change
	if jeu == null: return
	var G: PackedVector3Array = jeu.gps; var s := [G.size(), G[0] if G.size() else Vector3.ZERO, G[-1] if G.size() else Vector3.ZERO]; if s == vus: return
	vus = s; if G.size() < 2: trajet.mesh = null; return
	var L := PackedVector2Array(); for q in G: var e := Vector2(q.x, q.z); if L.is_empty() or L[-1].distance_to(e) > 2.0: L.append(e)
	if L.size() < 2: trajet.mesh = null; return
	var R := _ruban(); _tracer(R, L, 6.0); trajet.mesh = _maille(R)
# --- repères
func _cadre() -> Rect2: return Rect2(Vector2.ZERO, size).grow_individual(-size.x * 0.09, -size.y * 0.16, -size.x * 0.09, -size.y * 0.12)
func _au_bord(e: Vector2, p: Vector2) -> Vector2: ## ramène un repère sur le bord de la petite carte
	var K := _cadre(); if K.has_point(e): return e
	var q := (p - centre).rotated(-angle); if e.y > 9e4 or e.y < K.position.y: e = Vector2(K.get_center().x + q.x / maxf(q.length(), 1.0) * K.size.x * 0.5, K.position.y if q.y < 0.0 else K.end.y)
	return e.clamp(K.position, K.end)
func _pion(n: String, p: Vector2, c: Color, t: float, bord := true) -> void:
	var e := ecran(p)
	if ronde: if bord: e = _au_bord(e, p)
	if not (_cadre().grow(4.0) if ronde else Rect2(-40, -40, size.x + 80, size.y + 80)).has_point(e): return
	dessus.draw_circle(e, t * 0.62, Color(0, 0, 0, 0.35), true, -1.0, true); dessus.draw_circle(e, t * 0.56, c, true, -1.0, true); dessus.draw_texture_rect(UI.region(n), Rect2(e - Vector2.ONE * t * 0.36, Vector2.ONE * t * 0.72), false)
func _dessine() -> void:
	if jeu == null: return
	var t := (lerpf(22.0, 27.0, grande) if World.hq else 19.0) if ronde else 34.0 * clampf(6500.0 / ech, 0.66, 1.0); var vers: bool = jeu.but != Vector3.INF
	if not ronde or grande > 0.5: _noms()
	var course: bool = ronde and jeu.hud.t_course
	if not course: for r: Dictionary in jeu.reperes:
		if r.has("petit"): _pion(r.i, r.p, r.c, t * (0.8 if ronde else clampf(3400.0 / ech, 0.42, 0.8)), false); continue
		_pion(r.i, r.p, r.c, t, r.get("bord", false) and not vers and not jeu.occupe) # avec un objectif, plus rien d'autre au bord ; en course, seulement les adversaires
	if ronde: _nord()
	if is_instance_valid(jeu.mien) and jeu.mien != jeu.veh: _pion("voiture", Vector2(jeu.mien.global_position.x, jeu.mien.global_position.z), UI.ACCENT, t)
	if vers: _pion("epingle", Vector2(jeu.but.x, jeu.but.z), Color(0.69, 0.294, 1.0), t * 1.3)
	for o: Node3D in jeu.rivaux: if is_instance_valid(o): _rival(ecran(Vector2(o.global_position.x, o.global_position.z)), t * 0.72)
	var p: Vector3 = jeu.pos(); var e := ecran(Vector2(p.x, p.z)); if ronde: t *= 1.25 if not course else 1.05
	if not Rect2(Vector2.ZERO, size).has_point(e): return
	var a: float = jeu.cap() + angle; var ap := lerpf(1.0, 0.72, clampf(pente, 0.0, 1.0)); var F := func(q: Vector2, k: float) -> Vector2: return e + (q * k).rotated(-a) * Vector2(1.0, ap)
	for i in (4 if not course else 0): dessus.draw_set_transform(e, 0.0, Vector2(1.0, ap)); dessus.draw_circle(Vector2.ZERO, t * (0.55 + 0.17 * i), Color(0.69, 0.294, 1.0, 0.13), true, -1.0, true)
	dessus.draw_set_transform(Vector2.ZERO)
	for z: Array in [[1.35, Color(0, 0, 0, 0.35)], [1.20, Color.WHITE], [0.84, UI.BLEU]]: var k: float = t * 0.46 * z[0]; dessus.draw_colored_polygon(PackedVector2Array([F.call(Vector2(0, -1.15), k), F.call(Vector2(0.80, 0.85), k), F.call(Vector2(0, 0.45), k), F.call(Vector2(-0.80, 0.85), k)]), z[1])
func _rival(e: Vector2, t: float) -> void:
	if ronde and not _cadre().grow(6.0).has_point(e): return
	dessus.draw_circle(e, t * 0.32, Color(1, 1, 1, 0.95), true, -1.0, true); dessus.draw_circle(e, t * 0.23, UI.ROUGE, true, -1.0, true)
func _nord() -> void: ## petit N au bord, du côté du nord
	var K := _cadre().grow(3.0); var d := Vector2(0, -1).rotated(-angle); var u := K.size * 0.5; var e := K.get_center() + d * minf(u.x / maxf(absf(d.x), 0.001), u.y / maxf(absf(d.y), 0.001)); var f := UI.police(700); dessus.draw_circle(e, 9.5, Color(0.04, 0.05, 0.07, 0.85), true, -1.0, true); dessus.draw_string(f, e + Vector2(-9.5, 4.6), "N", HORIZONTAL_ALIGNMENT_CENTER, 19, 13, Color(1, 1, 1, 0.92))
func _noms() -> void: ## noms des lieux, puis des rues quand on est assez près ; jamais deux l'un sur l'autre
	var K := _cadre() if ronde else Rect2(Vector2(20, 90), size - Vector2(40, 180)); var pris: Array[Rect2] = []; var tp := 14 if ronde else 19; var L: Array = []; var ta := 27.0 if ronde else 36.0 * clampf(6500.0 / ech, 0.66, 1.0)
	for r: Dictionary in jeu.reperes: var e := ecran(r.p); if K.has_point(e): pris.append(Rect2(e - Vector2.ONE * ta * 0.5, Vector2.ONE * ta))
	if jeu.but != Vector3.INF: pris.append(Rect2(ecran(Vector2(jeu.but.x, jeu.but.z)) - Vector2.ONE * ta * 0.6, Vector2.ONE * ta * 1.2))
	var pj: Vector3 = jeu.pos(); pris.append(Rect2(ecran(Vector2(pj.x, pj.z)) - Vector2.ONE * ta * 0.6, Vector2.ONE * ta * 1.2))
	for q: Array in Lieux.TERRES: if ech > 2600.0: L.append([q[0], Vector2(q[1], q[2]), tp + 4, 1.0])
	for q: Array in Lieux.Q: if ech < float(q[3]) * (22.0 if ronde else 30.0): L.append([q[0], Vector2(q[1], q[2]), tp + (1 if float(q[3]) > 400.0 else 0), 1.0])
	if ech < (1700.0 if ronde else 2300.0): for q: Array in noms_rues: L.append([q[0], q[1], tp - 1, 0.86])
	var f := UI.police(700); var deja := {}
	for q: Array in L:
		if deja.has(q[0]): continue
		var e := ecran(q[1]); if not K.has_point(e): continue
		var l := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2]); var B := Rect2(e - Vector2(l.x * 0.5, l.y * 0.5), l)
		if B.position.x < K.position.x - 6.0 or B.end.x > K.end.x + 6.0: continue
		if pris.any(func(o: Rect2) -> bool: return o.intersects(B)): # essai juste au-dessous du repère
			B.position.y += ta * 0.95; if q[3] < 1.0 or not K.encloses(B) or pris.any(func(o: Rect2) -> bool: return o.intersects(B)): continue
		deja[q[0]] = true; pris.append(B.grow(5.0)); var o := B.position + Vector2(0, f.get_ascent(q[2])); dessus.draw_string_outline(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], 6, Color(0.03, 0.04, 0.07, 0.85)); dessus.draw_string(f, o, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], Color(1, 1, 1, q[3]))
