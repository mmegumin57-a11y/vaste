class_name Meteo extends Node3D
## Temps qu'il fait et ambiance de chaque biome : brume, neige, pluie, braises, lucioles, feuilles, rayons de l'Arbre-Soleil.
const VAL := preload("res://scripts/val.gd")
var at: Atmos
var mb: ShaderMaterial
var quad: MeshInstance3D
var P := {}
var W := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0]) # présence de chaque biome autour de la caméra
var etat := "clair"
var reste := 240.0
var fixe := false # imposé (course, réglages, essais)
var cible := Vector4(0.34, 0, 0, 1)
var lastc := Vector3.ZERO
var vc := Vector3.ZERO
var eclair := 0.0
var tonnerre := Callable()
var rnd := RandomNumberGenerator.new()
var ray: ShaderMaterial
const E := {"clair": Vector4(0.30, 0, 0, 0.8), "nuages": Vector4(0.60, 0, 0, 1.0), "brume": Vector4(0.50, 0, 0, 1.9), "pluie": Vector4(0.86, 0.55, 0.25, 1.25), "orage": Vector4(0.97, 1.0, 1.0, 1.1)}
func setup(a: Atmos) -> void:
	at = a; mb = ShaderMaterial.new(); mb.shader = load("res://shaders/brume.gdshader"); mb.render_priority = 90; var im := Image.create_from_data(768, 768, false, Image.FORMAT_RGBAH, Donnees.lire("res://assets/world/brume.bin")); mb.set_shader_parameter("champ", ImageTexture.create_from_image(im)); if World.hq: mb.set_shader_parameter("bruit3", at.mat.get_shader_parameter("noise3"))
	quad = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; quad.mesh = q; quad.material_override = mb; quad.extra_cull_margin = 16384.0; quad.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000)); quad.layers = 1 << 5; quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(quad)
	var n := 1.0 if World.hq else 0.35; _p("neige", int(5200 * n), 0, Vector3(30, 18, 30), 0.021, 0.0, Color(0.95, 0.97, 1.0, 0.92)); _p("pluie", 5200 if World.hq else 3000, 1, Vector3(24, 14, 24), 0.0045, 0.030, Color(0.75, 0.82, 0.9, 0.34)); _p("luciole", int(380 * n), 2, Vector3(60, 9, 60), 0.022, 0.0, Color(0.75, 1.0, 0.30, 1.0)); _p("braise", int(900 * n), 3, Vector3(60, 26, 60), 0.016, 0.0, Color(1.0, 0.36, 0.07, 1.0)); _p("feuille", int(150 * n), 4, Vector3(44, 12, 44), 0.032, 0.0, Color(0.72, 0.42, 0.06, 1.0)); _p("poussiere", int(700 * n), 5, Vector3(26, 9, 26), 0.008, 0.0, Color(1.0, 0.92, 0.75, 0.30)); _p("sable", int(2600 * n), 5, Vector3(40, 10, 40), 0.010, 0.028, Color(0.85, 0.62, 0.36, 0.40)); _p("plancton", int(900 * n), 6, Vector3(22, 12, 22), 0.008, 0.0, Color(0.55, 0.85, 0.90, 0.55)); _p("bulles", int(170 * n), 6, Vector3(26, 14, 26), 0.020, 0.0, Color(0.75, 0.95, 1.0, 0.50)); _rayons()
func _p(k: String, n: int, mode: int, boite: Vector3, taille: float, tr: float, c: Color) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = n; var b := PackedFloat32Array(); b.resize(n * 16); rnd.seed = 7 + mode
	for i in n: var o := i * 16; b[o] = 1.0; b[o + 5] = 1.0; b[o + 10] = 1.0; for j in 4: b[o + 12 + j] = rnd.randf()
	mm.buffer = b; var m := ShaderMaterial.new(); m.shader = load("res://shaders/precip.gdshader"); m.set_shader_parameter("mode", mode); m.set_shader_parameter("boite", boite); m.set_shader_parameter("taille", taille); m.set_shader_parameter("trait_", tr); m.set_shader_parameter("col", Vector4(c.r, c.g, c.b, c.a)); m.render_priority = 95
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000)); mi.layers = 1 << 5; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); P[k] = {"mi": mi, "m": m, "d": 0.0}
func _rayons() -> void: ## faisceaux tombant de l'Arbre-Soleil
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/monuments.json")); var s := Vector3(J.soleil[0], J.soleil[1], J.soleil[2]); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); rnd.seed = 21
	for i in 11:
		var an := TAU * i / 11.0 + rnd.randf_range(-0.2, 0.2); var r := rnd.randf_range(180.0, 1050.0); var a := s + Vector3(cos(an) * r * 0.32, rnd.randf_range(840.0, 1120.0), sin(an) * r * 0.32); var g := s + Vector3(cos(an) * r, 0, sin(an) * r); g.y = World.height(g.x, g.z) - 20.0; var ax := (g - a).normalized(); var w := rnd.randf_range(34.0, 95.0); var gr := rnd.randf()
		for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_normal(ax); st.set_color(Color(gr, 0, 0)); st.set_uv(Vector2(q[0], q[1])); st.set_uv2(Vector2(w * (0.55 + 0.75 * q[1]), 0)); st.add_vertex(a.lerp(g, q[1]))
	ray = ShaderMaterial.new(); ray.shader = load("res://shaders/rayon.gdshader"); ray.render_priority = 92; var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = ray; mi.extra_cull_margin = 200.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = 1 << 5; add_child(mi)
func imposer(e: String, dur := 1e9) -> void: etat = e; fixe = dur > 1e8; reste = dur; cible = E[e]
func phare(p: Vector3, d: Vector3, e: float) -> void: ## faisceau du joueur, repris par la pluie et la neige
	for k: String in ["pluie", "neige"]: var m: ShaderMaterial = P[k].m; m.set_shader_parameter("ph_pos", p); m.set_shader_parameter("ph_dir", d); m.set_shader_parameter("ph_e", e)
func brusque() -> void: ## applique tout de suite (captures, début de course)
	at.cover = cible.x; at.rain = cible.y; at.storm = cible.z; at.haze = cible.w; _pl = cible.y # sans _pl, l'ancienne pluie revenait à l'image suivante
func update(c: Vector3, dt: float, coupe := false) -> void:
	var jump := coupe or c.distance_to(lastc) > 60.0; vc = Vector3.ZERO if jump else vc.lerp((c - lastc) / maxf(dt, 0.001), 1.0 - exp(-dt * 8.0)); lastc = c; var va := VAL.air(c); var b := 4 if va > 0.45 else World.biome(c.x, c.z); var k := 1.0 if jump else 1.0 - exp(-dt * 0.55)
	for i in 9: W[i] = lerpf(W[i], 1.0 if i == b else 0.0, k)
	if not fixe:
		reste -= dt
		if reste < 0.0: var r := rnd.randf(); imposer("clair" if r < 0.42 else "nuages" if r < 0.66 else "brume" if r < 0.80 else "pluie" if r < 0.93 else "orage", rnd.randf_range(150.0, 330.0)); fixe = false
		var kk := 1.0 - exp(-dt * 0.12); at.cover = lerpf(at.cover, cible.x, kk); at.haze = lerpf(at.haze, cible.w, kk); at.storm = lerpf(at.storm, cible.z, kk); _pl = lerpf(_pl, cible.y, kk)
	else: _pl = cible.y
	_saisons(dt, jump); var froid := clampf(W[3] * 1.2, 0.0, 1.0); var sec := clampf(W[2] * 1.2, 0.0, 1.0); at.rain = _pl * (1.0 - froid) * (1.0 - sec); var al := clampf((c.y - 300.0) / 300.0, 0.0, 1.0); var sv := vc.limit_length(90.0); var v0 := Vector3(at.wdir.x, 0, at.wdir.y)
	var under := at.under > 0.5; var nuit := at.nightf; var jour := smoothstep(0.02, 0.25, at.sd.y); var hiv := sz.x * (1.0 - clampf(W[2] + W[7] + W[8], 0.0, 1.0)); at.hiver = hiv; at.rain *= 1.0 - hiv; var bliz := maxf(hiv * _pl, froid * clampf(0.30 + _pl * 1.0 + 0.25 * al + float(etat == "brume") * 0.3, 0.0, 1.0))
	_a("neige", bliz, v0 * (2.5 + 9.0 * _pl) + Vector3(0, -1.6 - _pl * 1.5, 0), sv); _a("pluie", at.rain, v0 * (2.0 + 5.0 * at.storm) + Vector3(0, -11.0, 0), sv); _a("luciole", nuit * clampf(W[4] + W[7] + W[0] * 0.6 + W[5] * 0.5, 0.0, 1.0) * (1.0 - at.rain * 1.4), v0 * 0.25, sv); _a("braise", clampf(W[8] * 1.1, 0.0, 1.0), v0 * 1.5 + Vector3(0, 1.1, 0), sv); _a("feuille", clampf((W[5] + W[0] * 0.55 + W[1] * 0.35 + (W[4] + W[6]) * sz.y * 0.8) * (1.0 + sz.y * 1.4) * (1.0 - sz.x), 0.0, 1.0) * (1.0 - at.rain), v0 * 2.2 + Vector3(0, -0.7, 0), sv); _a("poussiere", (W[0] + W[1] + W[5] + W[7]) * jour * (1.0 - at.rain) * 0.8, v0 * 0.35, sv); _a("sable", sec * clampf(0.35 + _pl * 1.4 + float(etat == "nuages") * 0.3, 0.0, 1.0), v0 * (8.0 + 12.0 * _pl) + Vector3(0, -0.25, 0), sv)
	if under or World.sous > 0.5: for q: String in P: P[q].mi.visible = false
	_a("plancton", 1.0 if under else 0.0, Vector3(0.10, -0.04, 0.06), sv); _a("bulles", 0.55 if under else 0.0, Vector3(0.05, 0.75, 0.0), sv)
	var aube := exp(-pow((at.sd.y - 0.06) / 0.16, 2.0)); mb.set_shader_parameter("force", (0.62 + 0.55 * aube + 0.40 * nuit + 0.55 * maxf(at.haze - 1.0, 0.0) + 0.5 * at.rain) * (0.0 if under else 1.0)); quad.visible = not under; mb.set_shader_parameter("derive", Vector2(at.wofs.x, at.wofs.y) * 0.22); ray.set_shader_parameter("force", (0.55 + 1.1 * aube + 0.55 * nuit) * (1.0 - 0.4 * at.rain))
	at.expo = lerpf(1.0, 0.80, froid * jour) * lerpf(1.0, 0.94 + 0.55 * _pl, sec * jour); at.fogk = 1.0 + froid * (2.2 + 120.0 * _pl * _pl + 3.0 * al) + sec * (0.7 + 3.2 * _pl + 42.0 * _pl * _pl) + maxf(at.haze - 1.3, 0.0) * 20.0 * (1.0 - froid) * (1.0 - sec) + W[7] * 1.2 + W[8] * 1.3 + W[4] * 0.8 * (1.0 - _pl); at.froid = froid; var te := Vector3.ZERO; var tk := 0.0 # chaque région colore l'air selon sa présence : le passage est progressif
	for i in 9: var ai: Vector4 = AIR[i]; var f := froid * (0.35 + 0.9 * _pl) if i == 3 else sec * (0.25 + 0.8 * _pl) if i == 2 else W[i] * ai.w; te += Vector3(ai.x, ai.y, ai.z) * f; tk += f
	at.val = va; if va > 0.0: te = te / maxf(tk, 0.001) if tk > 0.001 else Vector3.ONE; te = te.lerp(Vector3(0.40, 1.06, 1.86), va); tk = lerpf(clampf(tk, 0.0, 0.92), 0.94, va); te *= tk; at.fogk = lerpf(at.fogk, 9.0, va); at.expo *= lerpf(1.0, 0.80, va) # lumière bleue du Val des Pétales
	at.teinte = te / tk if tk > 0.001 else Vector3.ONE; at.teintek = clampf(tk, 0.0, 0.92)
	eclair = maxf(eclair - dt * 3.2, 0.0); if at.storm > 0.75 and rnd.randf() < dt * 0.10: eclair = 1.0; if tonnerre.is_valid(): tonnerre.call()
	at.flash = eclair * (0.6 + 0.4 * sin(eclair * 40.0))
var _pl := 0.0
# --- saisons : 0 printemps, 1 été, 2 automne, 3 hiver. Elles passent en douceur : la neige tient peu à peu, puis fond.
const SAISONS := ["Printemps", "Été", "Automne", "Hiver"]
var saison := 1
var sz := Vector3.ZERO # neige, roux, fleurs
var _env := Vector4(-1, 0, 0, 0)
func _saisons(dt: float, jump: bool) -> void: # ni dans le désert, ni dans la jungle, ni sur les volcans
	var pays := 1.0 - clampf(W[2] + W[7] + W[8], 0.0, 1.0); var v := Vector3(float(saison == 3), float(saison == 2), float(saison == 0)); sz = v if jump else sz.lerp(v, 1.0 - exp(-dt * 0.09)); var e := Vector4(sz.x * pays, sz.y * pays, sz.z * pays, 0.0)
	if e.distance_to(_env) > 0.002: _env = e; RenderingServer.global_shader_parameter_set("saison", e)
# Couleur de l'air de chaque région, et sa force (plaines, ville, désert, neige, lac, plateau doré, côte, jungle, volcan)
const AIR := [Vector4(1.0, 1.0, 1.0, 0.0), Vector4(1.0, 1.0, 1.0, 0.0), Vector4(1.32, 0.98, 0.62, 0.0), Vector4(0.62, 1.02, 1.30, 0.0), Vector4(0.74, 1.03, 1.22, 0.30), Vector4(1.26, 0.99, 0.70, 0.34), Vector4(0.80, 1.04, 1.16, 0.22), Vector4(0.82, 1.10, 0.84, 0.34), Vector4(1.30, 0.94, 0.74, 0.42)]
func _a(k: String, d: float, v: Vector3, sv: Vector3) -> void:
	var q: Dictionary = P[k]; var mi: MultiMeshInstance3D = q.mi; mi.visible = d > 0.02; if not mi.visible: return
	var m: ShaderMaterial = q.m; m.set_shader_parameter("dens", d); m.set_shader_parameter("vit", v); m.set_shader_parameter("vcam", sv)
