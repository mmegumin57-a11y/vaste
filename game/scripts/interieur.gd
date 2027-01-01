class_name Interieur extends Node3D
## Intérieurs « à part » : la porte d'un bâtiment mène, par un fondu au noir, dans une salle qui n'existe pas dehors (casino, boutiques, musée…). Le monde est masqué pendant ce temps : tout le budget d'image va à la salle. Salles fabriquées par tools/interieurs.
const D := "res://assets/interieurs/"
const O := Vector3(0.0, 4000.0, 0.0) # très haut : ni sol, ni mer, ni pluie
var jeu: Jeu
var actif := false; var occupe := false
var porte: Array = [] # [x, y, z, cap, salle, titre, variante]
var J := {}
var mat: ShaderMaterial
var corps: StaticBody3D
var env: Environment
var mob: Array = [] # [nœud, axe, vitesse, angle, données]
var pres: Array[OmniLight3D] = []
var va := PackedByteArray(); var vn := Vector3i.ZERO; var b0 := Vector3.ZERO; var b1 := Vector3.ONE
var jeux: Jeux
var tick := 0
var ferme_t := 0.0 # délai avant qu'une porte ne se propose de nouveau
static var cache := {}
func _init(j: Jeu) -> void:
	jeu = j; name = "Interieur"; position = O; visible = false; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
static func portes() -> Array: return Lieux.mon().get("portes", [])
func porte_pres(p: Vector3) -> Array: ## porte à moins de 2,6 m d'un joueur à pied
	if ferme_t > 0.0: return []
	for q: Array in portes(): if absf(p.x - q[0]) < 2.6 and absf(p.z - q[2]) < 2.6 and absf(p.y - q[1]) < 2.0 and Vector2(p.x - q[0], p.z - q[2]).length() < 2.4: return q
	return []
# ---------- entrée et sortie
func entrer(q: Array) -> void:
	if occupe or actif: return
	occupe = true; porte = q; jeu.main_au_joueur(false); Sons.son("porte", 0.8); await jeu.hud.fondu(1.0, 0.3)
	var c := _chargement(q); await _avance(c, 0.25, 0.35); ouvrir(q[4]); await get_tree().process_frame; await _avance(c, 0.8, 0.35); for i in 5: await get_tree().process_frame
	await _avance(c, 1.0, 0.3); occupe = false; jeu.main_au_joueur(true); jeu.hud.fondu(0.0, 0.5); var tw := c.create_tween(); tw.tween_property(c.get_child(0), "modulate:a", 0.0, 0.35); tw.tween_callback(c.queue_free); jeu.hud.annonce(q[5] if q.size() > 5 and q[5] != "" else J.nom, "", "epingle", UI.OR)
const MOTS := {"casino": "Ici on ne joue que les crédits gagnés en conduisant.", "forge": "Le métal n'attend pas : frappe quand il est au rouge.", "glace": "Une pierre de vingt kilos, et tout se joue au balai.", "the": "Une tasse trop pleine n'a plus de place pour l'invité.", "biblio": "Le bibliothécaire ne prête ses livres qu'à ceux qui répondent.", "taverne": "La main va plus vite que l'œil. Presque toujours.", "etoiles": "Les marins de Vaste rentraient en suivant quatre dessins.", "tir": "Le vent ment moins que la main qui tremble.", "cloches": "Neuf notes : personne ne les a jouées du premier coup.",
	"m_musee": "Trois siècles de Vaste sous une seule verrière.", "m_opera": "Le silence tombe toujours avant le rideau."}
func _chargement(q: Array) -> CanvasLayer: ## écran de chargement : nom du lieu, une phrase, une barre fine
	var c := CanvasLayer.new(); c.layer = 20; add_child(c); c.reparent(jeu); var R := UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_STOP; c.add_child(R); var f := ColorRect.new(); UI.plein(f); f.color = Color(0.018, 0.02, 0.028); R.add_child(f)
	var n: String = q[5] if q.size() > 5 and q[5] != "" else ""; var L := UI.colonne(14); var t := UI.texte(n, 46, 700); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var m := UI.texte(MOTS.get(q[4], ""), 20, 500, Color(1, 1, 1, 0.66)); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; L.add_child(t); L.add_child(m)
	var rg := 0; var g: String = {"forge": "forge", "glace": "curling", "the": "the", "biblio": "enigme", "taverne": "gobelets", "etoiles": "etoiles", "tir": "tir", "cloches": "cloches"}.get(q[4], ""); if g != "": rg = Epreuves.niveau(g); var r := UI.texte("Ton rang : %s" % Epreuves.RANG[rg] if rg > 0 else "Une épreuve t'attend", 17, 600, Epreuves.COUL[rg]); r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; L.add_child(r)
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.step = 0.0; b.custom_minimum_size = Vector2(340, 5); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.add_theme_stylebox_override("background", UI.boite(Color(1, 1, 1, 0.14), 3.0)); b.add_theme_stylebox_override("fill", UI.boite(UI.OR, 3.0)); L.add_child(UI.vide(0, 12)); L.add_child(b); c.set_meta("b", b)
	L.set_anchors_preset(Control.PRESET_CENTER); L.grow_horizontal = Control.GROW_DIRECTION_BOTH; L.grow_vertical = Control.GROW_DIRECTION_BOTH; R.add_child(L); return c
func _avance(c: CanvasLayer, v: float, dt: float) -> void: var w := c.create_tween(); w.tween_property(c.get_meta("b"), "value", v, dt).set_ease(Tween.EASE_OUT); await w.finished
func sortir() -> void:
	if occupe or not actif: return
	occupe = true; jeu.main_au_joueur(false); Sons.son("porte", 0.8); await jeu.hud.fondu(1.0, 0.3)
	fermer(); for i in 4: await get_tree().process_frame
	occupe = false; jeu.main_au_joueur(true); jeu.hud.fondu(0.0, 0.5)
func ouvrir(n: String) -> void: ## affiche la salle et y place le joueur ; le monde disparaît
	var t0 := Time.get_ticks_msec(); actif = true; visible = true; jeu.main.monde(false); jeu.main.dedans = true; J = JSON.parse_string(FileAccess.get_file_as_string(D + n + ".json")); _batir(n); jeu.joueur.visible = true; jeu.effets.visible = false
	jeu.foule.visible = true; jeu.foule.salle(J.gens, J.get("fl", []), O); jeu.trafic.suspendre(true); jeu.joueur.placer(O + Vector3(0, 0.05, 0), 0.0); if jeu.joueur.basse > 0: jeu.joueur.baisser(0)
	jeu.cam.environment = env; jeu.cam.far = 400.0; jeu.cam.coupe = true; jeu.cam.yaw = 0.0; _lampes(true); if jeu.veh: jeu.veh.freeze = true
	print("INTERIEUR %s %d ms" % [n, Time.get_ticks_msec() - t0])
func fermer() -> void:
	if not actif: return
	if jeux: jeux.finir()
	actif = false; visible = false; ferme_t = 1.5; jeu.main.dedans = false; jeu.main.monde(true); jeu.foule.salle([], [], O); jeu.trafic.suspendre(false); jeu.cam.environment = null; jeu.cam.far = 24000.0
	for c in get_children(): c.queue_free()
	mob.clear(); pres.clear(); corps = null; var p := Vector3(porte[0], porte[1], porte[2]); var y := float(porte[3]); jeu.main.sol.force(p); jeu.joueur.placer(p + Vector3(-sin(y), 0.1, -cos(y)) * 0.6, y); jeu.joueur.visible = true; jeu.effets.visible = true; jeu.cam.coupe = true
# ---------- construction
static func maillage(f: String) -> Array: ## [morceaux dessinés, triangles de collision]
	if cache.has(f): return cache[f]
	var b := Donnees.lire(f); var L: Array[ArrayMesh] = []; var C := PackedVector3Array()
	for i in b.decode_u32(4):
		var q := 8 + i * 36; var nv := b.decode_u32(q + 12); var ni := b.decode_u32(q + 16); var o := b.decode_u32(q + 20); var a := []; a.resize(Mesh.ARRAY_MAX)
		if b.decode_u32(q) == 3: C.append_array(b.slice(o, o + nv * 12).to_vector3_array()); continue
		if ni == 0: continue
		a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; a[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + nv * 4); o += nv * 4; a[Mesh.ARRAY_CUSTOM1] = b.slice(o, o + nv * 4); o += nv * 4; a[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); L.append(m)
	if L.size() < 40: cache[f] = [L, C]
	return [L, C]
func _batir(n: String) -> void:
	_lumiere(n); var R := maillage(D + n + ".vpak")
	for m: ArrayMesh in R[0]: _piece(m, self)
	corps = StaticBody3D.new(); corps.collision_layer = 1; corps.collision_mask = 0; var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(R[1]); var cs := CollisionShape3D.new(); cs.shape = s; corps.add_child(cs); add_child(corps)
	for q: Dictionary in J.mobiles:
		var x := Node3D.new(); add_child(x); x.position = Jeu.v3(q.p); x.rotation.y = q.get("cap", 0.0); var y := Node3D.new(); x.add_child(y); for m: ArrayMesh in maillage(D + q.piece + ".vpak")[0]: _piece(m, y)
		if q.get("voiture", false): var v := Modele.neuf(vedette(int(q.get("rang", 0))), 1); y.add_child(v); v.position.y = 0.31; for g: Node in v.find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers |= 1 << 9
		mob.append([y, int(q.axe), float(q.v), 0.0, q])
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.01, 0.008, 0.01); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1.0, 0.85, 0.7); env.ambient_light_energy = 0.4; env.tonemap_mode = Environment.TONE_MAPPER_AGX if World.hq else Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.25 if World.hq else 1.0; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.2; env.glow_hdr_luminance_cap = 9.0
	if World.hq: env.ssao_enabled = true; env.ssao_radius = 0.9; env.ssao_intensity = 2.2; env.ssr_enabled = true; env.ssr_max_steps = 48; env.ssr_fade_in = 0.12; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = 0.3; env.adjustment_enabled = true; env.adjustment_saturation = 1.14; env.adjustment_contrast = 1.05
	for i in (8 if World.hq else 3): var l := OmniLight3D.new(); l.omni_attenuation = 2.0; l.light_cull_mask = 1 << 9; l.shadow_enabled = false; l.light_specular = 0.6; add_child(l); pres.append(l)
	if jeux == null: jeux = Epreuves.new(); jeux.jeu = jeu; jeux.inter = self; jeu.add_child(jeux)
func _piece(m: ArrayMesh, n: Node3D) -> void: var x := MeshInstance3D.new(); x.mesh = m; x.material_override = mat; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; n.add_child(x)
func _lumiere(n: String) -> void: ## les deux grilles de lumière deviennent des images à trois dimensions
	var b := Donnees.lire(D + n + ".lum"); vn = Vector3i(b.decode_u32(0), b.decode_u32(4), b.decode_u32(8)); var t := vn.x * vn.y * 4; va = b.slice(12, 12 + t * vn.z); var T: Array[ImageTexture3D] = []
	for k in 2:
		var L: Array[Image] = []; for z in vn.z: var o := 12 + (k * vn.z + z) * t; L.append(Image.create_from_data(vn.x, vn.y, false, Image.FORMAT_RGBA8, b.slice(o, o + t)))
		var x := ImageTexture3D.new(); x.create(Image.FORMAT_RGBA8, vn.x, vn.y, vn.z, false, L); T.append(x)
	b0 = Vector3(J.boite[0], J.boite[1], J.boite[2]); b1 = Vector3(J.boite[3], J.boite[4], J.boite[5]); var e := (b1 - b0) / Vector3(vn - Vector3i.ONE) * 0.5
	if mat == null:
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/interieur.gdshader"); mat.set_shader_parameter("origine", O); mat.set_shader_parameter("images", load(Donnees.chemin("res://assets/interieurs/salles.png"))); mat.set_shader_parameter("signs", Donnees.tex("res://assets/textures/signs.png"))
		var R: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(D + "reperes.json")); mat.set_shader_parameter("r_sym", Vector4(R.sym[0], R.sym[1], R.sym[2], R.sym[3])); var P: Array[Vector4] = []; for q: Array in R.photos: P.append(Vector4(q[0], q[1], q[2], q[3]))
		mat.set_shader_parameter("r_photo", P)
	mat.set_shader_parameter("lum_a", T[0]); mat.set_shader_parameter("lum_b", T[1]); mat.set_shader_parameter("b0", b0 - e); mat.set_shader_parameter("b1", b1 + e); mat.set_shader_parameter("lmax", float(J.max)); mat.set_shader_parameter("joue_p", Vector4.ZERO)
func clarte(p: Vector3) -> Color: ## lumière moyenne en un point (repère de la salle)
	var u := (p - b0) / (b1 - b0) * Vector3(vn - Vector3i.ONE); var i := Vector3i(clampi(roundi(u.x), 0, vn.x - 1), clampi(roundi(u.y), 0, vn.y - 1), clampi(roundi(u.z), 0, vn.z - 1)); var k := ((i.z * vn.y + i.y) * vn.x + i.x) * 4; var m := float(J.max)
	return Color(pow(va[k] / 255.0, 2.0) * m, pow(va[k + 1] / 255.0, 2.0) * m, pow(va[k + 2] / 255.0, 2.0) * m)
static func vedette(k := 0) -> String: ## voiture du plateau tournant : elle change chaque semaine
	var L := Catalogue.par_etoiles(5).filter(func(v: String) -> bool: return Catalogue.fiche(v).genre == "voiture"); return L[(int(Time.get_unix_time_from_system() / 604800.0) + k * 5) % L.size()]
# ---------- vie de la salle
func maj(dt: float) -> void:
	ferme_t = maxf(ferme_t - dt, 0.0)
	if not actif: return
	tick += 1; var p := jeu.joueur.global_position - O
	for m: Array in mob: if m[2] != 0.0: m[3] = fposmod(float(m[3]) + float(m[2]) * TAU * dt, TAU); (m[0] as Node3D).rotation[m[1]] = m[3]
	if tick % 4 == 0: _lampes(false)
	_ombres(p); if p.y < -12.0: jeu.joueur.placer(O + Vector3(0, 0.05, 0), 0.0)
	if jeux: jeux.maj(dt)
func _lampes(net: bool) -> void: ## la lumière des personnages : lampes les plus proches du joueur, et clarté du lieu
	var c := jeu.cam.global_position - O; var p := jeu.joueur.global_position - O + Vector3.UP * 1.3; var L: Array = []; var e := float(J.cles)
	for l: Array in J.lums: var v := Vector3(l[0], l[1], l[2]); var d := v.distance_squared_to(p) + 0.5 * v.distance_squared_to(c) * 0.2; if d < 500.0: L.append([float(l[6]) / (d + 1.0), l])
	L.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in pres.size():
		var o := pres[i]; o.visible = i < L.size(); if not o.visible: continue
		var l: Array = L[i][1]; o.position = Vector3(l[0], l[1], l[2]); o.light_color = Color(l[3], l[4], l[5]); o.omni_range = float(l[7]) * 1.4; o.light_energy = float(l[6]) * 0.25 * e * 0.55
	var a := clarte(p); var m := maxf(a.get_luminance(), 0.02); env.ambient_light_color = Color(a.r, a.g, a.b) / maxf(maxf(a.r, a.g), maxf(a.b, 0.001)); env.ambient_light_energy = lerpf(env.ambient_light_energy, clampf(maxf(maxf(a.r, a.g), a.b) * 1.25, 0.16, 2.4), 1.0 if net else 0.2); if m < 0.0: pass
func _ombres(p: Vector3) -> void: ## l'ombre au sol des quinze personnages les plus proches et du joueur
	var A: Array[Vector4] = [Vector4(p.x, p.y, p.z, 1.0)]; for q: Vector3 in jeu.foule.proches(jeu.cam.global_position - jeu.cam.global_basis.z * 5.0, 15): var v := q - O; A.append(Vector4(v.x, v.y, v.z, 1.0))
	while A.size() < 16: A.append(Vector4.ZERO)
	mat.set_shader_parameter("corps", A)
func invite() -> Array: ## [touche, texte, action] : sortie ou jeu à portée
	var p := jeu.joueur.global_position - O
	for s: Array in J.sorties: if Vector2(p.x - s[0], p.z - s[1]).length() < float(s[2]): return ["E", "Sortir", {"genre": "sortie"}]
	var m := {}; var md := 1e9; for a: Dictionary in J.actes: var d := Vector2(p.x - a.p[0], p.z - a.p[2]).length(); if d < float(a.r) + 0.5 and d < md: md = d; m = a
	return ["E", m.texte, m] if not m.is_empty() else []
func agir(a: Dictionary) -> void:
	if a.genre == "sortie": sortir()
	else: jeux.commencer(a)
