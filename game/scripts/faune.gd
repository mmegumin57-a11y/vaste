class_name Faune extends Node3D
## Animaux selon la région et l'heure : troupeaux qui broutent, se déplacent et fuient les véhicules (jamais touchés), cygnes, oiseaux posés qui s'envolent, dauphins.
## Pour chaque espèce : poil (deux teintes), clair, sombre, pas (m/s), course (m/s), longueur de foulée (m), broute, cri, demi-longueur (m)
const E := {
	"cerf": [Color(0.30, 0.17, 0.085), Color(0.22, 0.125, 0.065), Color(0.62, 0.52, 0.38), Color(0.035, 0.028, 0.024), 1.1, 10.5, 1.5, 0.6, "cerf", 1.0],
	"biche": [Color(0.34, 0.20, 0.10), Color(0.26, 0.15, 0.08), Color(0.66, 0.56, 0.42), Color(0.035, 0.028, 0.024), 1.1, 10.5, 1.4, 0.75, "", 0.9],
	"mouton": [Color(0.62, 0.58, 0.49), Color(0.70, 0.67, 0.60), Color(0.68, 0.64, 0.55), Color(0.045, 0.038, 0.034), 0.8, 5.5, 0.9, 0.85, "mouton", 0.7],
	"cheval": [Color(0.22, 0.095, 0.04), Color(0.30, 0.20, 0.12), Color(0.55, 0.50, 0.42), Color(0.025, 0.020, 0.018), 1.4, 11.5, 2.0, 0.75, "cheval", 1.3],
	"dromadaire": [Color(0.52, 0.34, 0.18), Color(0.44, 0.28, 0.15), Color(0.62, 0.46, 0.28), Color(0.16, 0.10, 0.06), 1.2, 7.5, 2.2, 0.35, "dromadaire", 1.5],
	"bouquetin": [Color(0.26, 0.19, 0.13), Color(0.20, 0.145, 0.10), Color(0.56, 0.50, 0.42), Color(0.050, 0.040, 0.034), 0.9, 8.0, 1.0, 0.5, "", 0.7],
	"tapir": [Color(0.050, 0.044, 0.042), Color(0.040, 0.036, 0.036), Color(0.52, 0.50, 0.46), Color(0.024, 0.022, 0.022), 0.8, 6.5, 1.0, 0.6, "", 0.9],
	"cygne": [Color(0.80, 0.80, 0.77), Color(0.80, 0.80, 0.77), Color(0.84, 0.84, 0.81), Color(0.62, 0.20, 0.03), 0.45, 2.4, 1.0, 0.15, "", 0.6],
	"vache": [Color(0.17, 0.075, 0.035), Color(0.035, 0.028, 0.026), Color(0.86, 0.82, 0.74), Color(0.09, 0.055, 0.045), 0.75, 5.5, 1.5, 0.8, "", 1.2],
	"chevre": [Color(0.42, 0.33, 0.24), Color(0.16, 0.11, 0.08), Color(0.78, 0.74, 0.66), Color(0.05, 0.042, 0.038), 0.8, 6.5, 0.9, 0.7, "mouton", 0.6],
	"chien": [Color(0.40, 0.25, 0.12), Color(0.045, 0.038, 0.034), Color(0.80, 0.74, 0.64), Color(0.03, 0.026, 0.024), 1.2, 7.0, 0.72, 0.15, "", 0.5],
	"renard": [Color(0.56, 0.20, 0.055), Color(0.48, 0.19, 0.07), Color(0.86, 0.82, 0.76), Color(0.035, 0.028, 0.026), 1.1, 9.0, 0.7, 0.3, "", 0.5],
	"chat": [Color(0.38, 0.24, 0.13), Color(0.06, 0.055, 0.055), Color(0.82, 0.80, 0.76), Color(0.05, 0.036, 0.034), 0.7, 6.0, 0.34, 0.1, "", 0.3],
	"poule": [Color(0.44, 0.17, 0.06), Color(0.78, 0.74, 0.66), Color(0.72, 0.14, 0.04), Color(0.05, 0.045, 0.05), 0.4, 2.6, 0.22, 0.75, "", 0.25],
	"sanglier": [Color(0.085, 0.062, 0.046), Color(0.13, 0.095, 0.07), Color(0.62, 0.56, 0.46), Color(0.022, 0.018, 0.017), 0.9, 8.5, 0.95, 0.7, "", 0.8],
	"flamant": [Color(0.86, 0.42, 0.36), Color(0.84, 0.52, 0.46), Color(0.82, 0.34, 0.30), Color(0.035, 0.03, 0.032), 0.4, 2.4, 0.8, 0.6, "", 0.5],
	"pigeon": [Color(0.20, 0.215, 0.25), Color(0.30, 0.30, 0.32), Color(0.24, 0.25, 0.28), Color(0.060, 0.060, 0.075), 0.35, 0.0, 0.12, 0.6, "", 0.2],
	"goeland": [Color(0.72, 0.73, 0.73), Color(0.76, 0.76, 0.75), Color(0.80, 0.80, 0.78), Color(0.21, 0.225, 0.25), 0.4, 0.0, 0.16, 0.25, "mouette", 0.3],
	"corbeau": [Color(0.018, 0.018, 0.022), Color(0.022, 0.022, 0.026), Color(0.022, 0.022, 0.027), Color(0.012, 0.012, 0.014), 0.4, 0.0, 0.14, 0.6, "corbeau", 0.25]}
const TAILLE := {"pigeon": 0.95, "goeland": 1.65, "corbeau": 1.35}
## Par région : espèce, effectif, chance qu'une case de 192 m en ait, chance la nuit
const LIEU := [
	[["vache", 5, 9, 0.24, 0.16], ["mouton", 7, 12, 0.20, 0.10], ["cheval", 3, 6, 0.13, 0.08], ["biche", 3, 6, 0.10, 0.22], ["cerf", 1, 2, 0.05, 0.12], ["renard", 1, 1, 0.05, 0.16], ["sanglier", 2, 5, 0.0, 0.14], ["corbeau", 5, 10, 0.16, 0.0]],
	[["pigeon", 9, 18, 0.75, 0.0], ["goeland", 4, 7, 0.25, 0.0], ["chat", 1, 2, 0.30, 0.60]],
	[["dromadaire", 3, 7, 0.24, 0.16], ["chevre", 4, 8, 0.20, 0.08], ["renard", 1, 1, 0.05, 0.14], ["flamant", 8, 16, 0.30, 0.25], ["corbeau", 3, 5, 0.08, 0.0]],
	[["bouquetin", 4, 8, 0.34, 0.18], ["renard", 1, 1, 0.08, 0.14], ["corbeau", 2, 4, 0.06, 0.0]],
	[["cygne", 3, 7, 0.55, 0.30], ["biche", 2, 5, 0.18, 0.26], ["vache", 4, 8, 0.18, 0.12], ["chevre", 4, 7, 0.14, 0.05], ["mouton", 6, 10, 0.12, 0.05]],
	[["cerf", 1, 3, 0.20, 0.26], ["biche", 3, 7, 0.24, 0.28], ["sanglier", 3, 7, 0.20, 0.34], ["renard", 1, 1, 0.10, 0.20], ["corbeau", 4, 8, 0.12, 0.0]],
	[["goeland", 6, 12, 0.42, 0.0], ["cheval", 3, 6, 0.16, 0.10], ["chevre", 4, 7, 0.16, 0.06], ["flamant", 7, 14, 0.30, 0.25]],
	[["tapir", 2, 4, 0.34, 0.30], ["flamant", 8, 16, 0.50, 0.40], ["sanglier", 2, 5, 0.18, 0.24]],
	[["bouquetin", 2, 5, 0.16, 0.10], ["corbeau", 3, 6, 0.14, 0.0]]]
const CASE := 192.0
enum { REPOS, VA, FUIT, NAGE }
class Bete:
	var e := ""; var p := Vector3.ZERO; var cap := 0.0; var et := 0; var t := 0.0; var b := Vector3.ZERO; var ph := 0.0; var al := 0.0; var tete := 0.0; var broute := false; var g := 0.0; var s := 1.0; var n := Vector3.UP; var vu := false; var v := 0.0; var bl: Bande
class Bande:
	var e := ""; var c := Vector3.ZERO; var B: Array[Bete] = []; var teste := false; var cri := 0.0; var vol := false; var enc := 0.0 # rayon de l'enclos, 0 : en liberté
class Envol:
	var p := Vector3.ZERO; var v := Vector3.ZERO; var t := 0.0; var g := 0.0; var s := 1.0; var e := ""
var jeu: Node
var J: Dictionary
var L := {} # espèce → [proche, loin, ombre]
var enclos := {} # case → [[x, y, z, rayon, espèce]] : bêtes gardées dans une clôture (monuments.json)
var A := {} # espèce → oiseaux en vol
var C := {} # case → [Bande]
var partis := {} # cases dont les oiseaux se sont envolés → heure de retour
var env: Array[Envol] = []
var rayon := 330.0; var max_b := 110; var dn := 32.0; var tn := 0.0; var nuit := false; var rng := RandomNumberGenerator.new(); var der := Vector3.INF
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 23; J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/faune.json")); if not World.hq: rayon = 170.0; max_b = 36; dn = 14.0
	for q: Array in Lieux.mon().get("enclos", []): var k := Vector2i(floori(float(q[0]) / CASE), floori(float(q[2]) / CASE)); enclos[k] = enclos.get(k, []) + [q]
	_compagnie()
	for e: String in E:
		var m := _mat(e); var f := "oiseau" if TAILLE.has(e) else e; L[e] = [_lot(Vmsh.load_mesh("f_%s_0" % f), m, 24), _lot(Vmsh.load_mesh("f_%s_1" % f), m, 72)]
		if World.hq: var o := _lot(Vmsh.load_mesh("f_%s_1" % f), m, 40); (o.get_meta("n") as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; L[e].append(o)
		if TAILLE.has(e): var mv := _mat(e); mv.set_shader_parameter("vol", 1.0); A[e] = _lot(_ailes(), mv, 40)
func _compagnie() -> void: ## vaches au pré ; poules, chats, chiens et chèvres là où vivent des gens
	var B: Array = []; if FileAccess.file_exists("res://assets/world/betes.json"): B = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/betes.json"))
	var r := RandomNumberGenerator.new(); r.seed = 61
	for z: Array in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/gens.json")):
		var x := r.randf(); var an := r.randf() * TAU; var ra := minf(float(z[3]), 9.0) + r.randf_range(1.0, 5.0); if x > 0.33 or World.biome(z[0], z[2]) == 1: continue
		var e: String = "poule" if x < 0.10 else "chat" if x < 0.19 else "chien" if x < 0.28 else "chevre"; var p := Vector3(z[0] + cos(an) * ra, 0, z[2] + sin(an) * ra); p.y = World.height(p.x, p.z)
		if absf(p.y - float(z[1])) < 1.2 and p.y > World.water_y(p.x, p.z) + 0.4: B.append([p.x, p.y, p.z, {"poule": 3.2, "chat": 2.4, "chien": 2.6, "chevre": 5.0}[e], e])
	for q: Array in B:
		var d := World.route(q[0], q[2]) - 2.5; q[3] = minf(q[3], d); if d < 2.0 or World.normal(q[0], q[2], 3.0).y < 0.93 or World.height(q[0], q[2]) < World.water_y(q[0], q[2]) + 0.4: continue
		var k := Vector2i(floori(float(q[0]) / CASE), floori(float(q[2]) / CASE)); enclos[k] = enclos.get(k, []) + [q]
func _mat(e: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/faune.gdshader"); var d: Dictionary = J["oiseau" if TAILLE.has(e) else e]; m.set_shader_parameter("pivots", Vector3(d.hy, d.zf, d.zb)); m.set_shader_parameter("cou", Vector2(d.cou[0], d.cou[1])); m.set_shader_parameter("bas", d.bas)
	var q: Array = E[e]; var k := 0.85 if TAILLE.has(e) or e == "cygne" else 0.58 # pelages mats
	for i in 4: var c: Color = q[i] * k; m.set_shader_parameter(["poil_a", "poil_b", "clair", "sombre"][i], Vector3(c.r, c.g, c.b))
	return m
func _lot(mesh: Mesh, m: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = false; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n; mm.visible_instance_count = 0; mm.custom_aabb = AABB(Vector3(-6700, -200, -6700), Vector3(13400, 1500, 13400)); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visible = false; add_child(i); mm.set_meta("n", i); return mm
static func _ailes() -> ArrayMesh: ## oiseau en vol, vu des deux côtés
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_color(Color(0, 0, 1, 0)); var T := [[Vector3(0, 0, -0.55), Vector3(0.10, 0.02, 0), Vector3(-0.10, 0.02, 0)], [Vector3(0.10, 0.02, 0), Vector3(0, 0, 0.62), Vector3(-0.10, 0.02, 0)]]
	for s: float in [-1.0, 1.0]: T.append_array([[Vector3(s * 0.05, 0.03, -0.20), Vector3(s * 0.62, 0.03, -0.14), Vector3(s * 0.05, 0.03, 0.18)], [Vector3(s * 0.62, 0.03, -0.14), Vector3(s * 0.55, 0.03, 0.15), Vector3(s * 0.05, 0.03, 0.18)], [Vector3(s * 0.62, 0.03, -0.14), Vector3(s * 1.15, 0.03, 0.12), Vector3(s * 0.55, 0.03, 0.15)]])
	for t: Array in T: for o: Array in [[0, 1, 2], [0, 2, 1]]: for k: int in o: st.set_uv(Vector2(1, 0)); st.set_normal(Vector3.UP); st.add_vertex(t[k])
	return st.commit()

# --- peuplement ---
func _sol_ok(e: String, p: Vector3) -> bool:
	if absf(p.x) > 6050.0 or absf(p.z) > 6050.0: return false
	if e == "goeland" and (p.y > 5.0 or World.in_lake(p.x, p.z)): return false # sur le sable, au bord de la mer
	if e == "cygne": return World.in_lake(p.x, p.z) and World.height(p.x, p.z) < World.LAKE_Y - 0.7
	if e == "flamant": var f := World.water_y(p.x, p.z) - p.y; return f > 0.02 and f < 0.55 # les pieds dans l'eau
	return p.y > World.water_y(p.x, p.z) + 0.6 and World.route(p.x, p.z) > (1.6 if e == "pigeon" else 9.0) and World.normal(p.x, p.z, 3.0).y > (0.80 if e == "bouquetin" else 0.93)
func _parquer(q: Array, r: RandomNumberGenerator) -> Bande: ## quelques bêtes dans leur enclos
	var b := Bande.new(); b.e = q[4]; b.c = Vector3(q[0], q[1], q[2]); b.enc = q[3]; b.cri = r.randf_range(2.0, 14.0); var ec: float = E[b.e][9]; var n := clampi(int(b.enc * b.enc / (ec * ec * 9.0)), 2, 9 if World.hq else 5); if b.e == "chat" or b.e == "chien": n = 1 + r.randi() % 2
	for i in n * 3:
		if b.B.size() >= n: break
		var an := r.randf() * TAU; var p := b.c + Vector3(cos(an), 0, sin(an)) * b.enc * sqrt(r.randf()); p.y = World.height(p.x, p.z); var trop := false
		for o in b.B: if o.p.distance_squared_to(p) < ec * ec * 3.0: trop = true
		if trop: continue
		var a := Bete.new(); a.e = b.e; a.bl = b; a.p = p; a.b = p; a.cap = r.randf() * TAU; a.g = r.randf(); a.ph = r.randf(); a.s = r.randf_range(0.88, 1.06); a.t = r.randf_range(0.5, 9.0); a.broute = r.randf() < float(E[b.e][7]); a.tete = 1.0 if a.broute else 0.0; a.n = _pente(a); b.B.append(a)
	return b
func _peupler(k: Vector2i) -> Array:
	var O: Array = []; var r := RandomNumberGenerator.new(); r.seed = hash(k) + 77; var x0 := k.x * CASE; var z0 := k.y * CASE
	if enclos.has(k): for q: Array in enclos[k]: O.append(_parquer(q, r))
	for essai in 3:
		var c := Vector3(x0 + r.randf() * CASE, 0, z0 + r.randf() * CASE); if absf(c.x) > 6050.0 or absf(c.z) > 6050.0: continue
		var x := r.randf(); var u := r.randf()
		for l: Array in LIEU[World.biome(c.x, c.z)]:
			var ch: float = l[4] if nuit else l[3]; x -= ch / 1.8; if x > 0.0: continue
			c.y = World.height(c.x, c.z); if not _sol_ok(l[0], c): break
			if TAILLE.has(l[0]) and partis.get(k, -1.0) > _h(): break
			var b := Bande.new(); b.e = l[0]; b.c = c; b.cri = r.randf_range(2.0, 14.0); var n: int = l[1] + int(u * (l[2] - l[1] + 1)); if not World.hq: n = maxi(1, n / 2)
			var ec: float = E[l[0]][9]; var R := sqrt(float(n)) * ec * (2.6 if not TAILLE.has(l[0]) else 3.0) + 1.0
			for i in n:
				var an := r.randf() * TAU; var q := c + Vector3(cos(an), 0, sin(an)) * R * sqrt(r.randf()); q.y = World.height(q.x, q.z); if not _sol_ok(l[0], q): continue
				var trop := false; for o in b.B: if o.p.distance_squared_to(q) < ec * ec * 2.2: trop = true
				if trop: continue
				var a := Bete.new(); a.e = l[0]; a.bl = b; a.p = q; a.cap = r.randf() * TAU; a.g = r.randf(); a.ph = r.randf(); a.s = float(TAILLE.get(l[0], 1.0)) * r.randf_range(0.90, 1.08) * (0.72 if i > 2 and r.randf() < 0.2 else 1.0); a.t = r.randf_range(0.5, 9.0); a.broute = r.randf() < float(E[l[0]][7]); a.tete = 1.0 if a.broute else 0.0; a.et = NAGE if l[0] == "cygne" else REPOS; a.b = q
				if a.et == NAGE: a.p.y = World.LAKE_Y
				a.n = _pente(a); b.B.append(a)
			if not b.B.is_empty(): O.append(b)
			break
	return O
func _h() -> float: return jeu.main.atmos.time
func _pente(a: Bete) -> Vector3: return Vector3.UP if a.et == NAGE or TAILLE.has(a.e) else World.normal(a.p.x, a.p.z, 1.2).lerp(Vector3.UP, 0.35).normalized()
var laisse: Array = [] # chiens des promeneurs (foule.gd) : [bête, maître, cap du maître, vitesse]
static func chiot(p: Vector3, g: float) -> Bete: var a := Bete.new(); a.e = "chien"; a.p = p; a.g = g; a.s = lerpf(0.72, 1.12, fposmod(g * 13.0, 1.0)); a.ph = g; return a
func _promene(q: Array, dt: float) -> void: ## trotte à côté de son maître, s'arrête pour renifler, le rattrape
	var a: Bete = q[0]; var av := Vector3(-sin(q[2]), 0, -cos(q[2])); var b: Vector3 = q[1] + av.cross(Vector3.UP) * (0.75 if a.g > 0.5 else -0.75) + av * (0.9 + 1.4 * sin(_h() * 0.31 + a.g * 40.0)); var w := b - a.p; w.y = 0.0; var l := w.length(); a.t -= dt
	if a.t < 0.0: a.broute = not a.broute and randf() < 0.5; a.t = randf_range(1.2, 2.6) if a.broute else randf_range(5.0, 12.0)
	if l > 5.0: a.broute = false
	var vv := 0.0 if a.broute or l < 0.25 else clampf(float(q[3]) + (l - 0.4) * 1.1, 0.0, 6.0); a.v = move_toward(a.v, vv, dt * 5.0); a.tete = move_toward(a.tete, 0.85 if a.broute else 0.0, dt * 2.5)
	if a.v > 0.03: a.cap = lerp_angle(a.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 5.0)); a.p += Vector3(-sin(a.cap), 0, -cos(a.cap)) * a.v * dt; a.ph = fposmod(a.ph + a.v * dt / (0.72 * a.s * (1.0 if a.v < 2.2 else 1.9)), 1.0)
	a.p.y = lerpf(a.p.y, q[1].y if l < 4.0 else World.height(a.p.x, a.p.z), 1.0 - exp(-dt * 9.0)); a.al = move_toward(a.al, 0.0 if a.v < 0.05 else (1.0 if a.v > 2.4 else 0.5), dt * 3.0)
func _tester(b: Bande) -> void: ## une fois les murs chargés : aucun animal dans une maison, sur un toit ou contre un arbre
	b.teste = true; var w := get_world_3d().direct_space_state; var i := b.B.size() - 1
	while i >= 0:
		var a := b.B[i]; var h := w.intersect_ray(PhysicsRayQueryParameters3D.create(a.p + Vector3.UP * 26.0, a.p + Vector3.DOWN * 2.0, 1))
		if not h.is_empty() and h.position.y > a.p.y + 0.35:
			if b.e == "pigeon" and h.position.y < a.p.y + 1.2: a.p.y = h.position.y
			else: b.B.remove_at(i) # voulu : suite du second if
		i -= 1

# --- vie ---
var img := 0; var cumul := 0.0; var agite := false
func maj(dt: float) -> void:
	if not env.is_empty(): _vols(minf(dt, 0.1))
	img += 1; cumul += dt; if not agite and img % (2 if World.hq else 3) != 0: return # troupeaux calmes : pas besoin de chaque image
	dt = minf(cumul, 0.1); cumul = 0.0; agite = false; var p: Vector3 = jeu.pos(); var cp: Vector3 = jeu.cam.global_position; tn -= dt; var n0: float = jeu.main.atmos.nightf; var nu := n0 > (0.35 if nuit else 0.65)
	if nu != nuit: nuit = nu; for k: Vector2i in C.keys(): if (Vector2(k) * CASE + Vector2(96, 96)).distance_to(Vector2(p.x, p.z)) > 210.0: C.erase(k)
	if tn < 0.0 or der.distance_to(cp) > 120.0: tn = 0.4; der = cp; _cases(cp)
	var D: Array = []; if jeu.veh: var v: Vehicule = jeu.veh; D.append([v.global_position, v.linear_velocity])
	elif jeu.joueur.visible: D.append([p, Vector3.ZERO])
	if jeu.trafic: for a: Trafic.Auto in jeu.trafic.pres_: if a.v > 3.0: D.append([a.pos, a.dir * a.v])
	if jeu.courses.etat != "": for q in jeu.courses.pilotes: if not q.joueur and is_instance_valid(q.v): D.append([q.v.global_position, q.v.linear_velocity])
	var N := {}
	for k: Vector2i in C:
		for b: Bande in C[k]:
			var d := b.c.distance_to(cp); if not b.teste and d < 150.0: _tester(b)
			var oi := TAILLE.has(b.e); var al := false
			for q: Array in D:
				var r: Vector3 = b.c - q[0]; var sp: float = q[1].length(); var R := 13.0 + minf(sp, 60.0) * 0.55 + (0.0 if oi else 6.0); if r.length_squared() > (R + 14.0) * (R + 14.0): continue
				for a in b.B: if a.et != FUIT and a.p.distance_to(q[0]) < (R if sp > 3.0 else 5.0): al = true; _peur(a, q)
			if al and oi: _envole(b); partis[k] = _h() + 150.0
			b.cri -= dt
			if b.cri < 0.0:
				b.cri = randf_range(9.0, 26.0); var s: String = E[b.e][8]; if s != "" and d < 170.0 and not b.B.is_empty() and Sons.I and (not nuit or s == "cerf"): Sons.I.jouer(s, 0.8, b.B[randi() % b.B.size()].p + Vector3.UP, randf_range(0.88, 1.12))
			for a in b.B: _vit(a, dt, D); _dessine(a, cp, N); if a.v > 2.0: agite = true
	for q: Array in laisse: _promene(q, dt); _dessine(q[0], cp, N); agite = true
	for e: String in L:
		var n: Array = N.get(e, [0, 0, 0])
		for i: int in L[e].size(): var m: MultiMesh = L[e][i]; m.visible_instance_count = n[i]; (m.get_meta("n") as Node3D).visible = n[i] > 0
func _cases(p: Vector3) -> void:
	var R := ceili(rayon / CASE); var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE)); var n := 0
	for k: Vector2i in C.keys(): if maxi(absi(k.x - c.x), absi(k.y - c.y)) > R: C.erase(k)
	for k: Vector2i in C: for b: Bande in C[k]: n += b.B.size()
	var K: Array = []; for j in range(-R, R + 1): for i in range(-R, R + 1): K.append(Vector2i(i, j))
	K.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared()); var faits := 0
	for q: Vector2i in K:
		var k := c + q; if C.has(k): continue
		if n > max_b or faits > 5: break
		C[k] = _peupler(k); faits += 1; for b: Bande in C[k]: n += b.B.size()
func _peur(a: Bete, q: Array) -> void: ## court à l'opposé, sans traverser la route
	if TAILLE.has(a.e): return
	if a.bl.enc > 0.0: # ne peut pas sortir : s'écarte vers le fond de l'enclos, sans panique
		var f: Vector3 = a.bl.c - q[0]; f.y = 0.0; var c := a.bl.c + f.normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9)) * a.bl.enc * randf_range(0.5, 0.95); c.y = World.height(c.x, c.z)
		if a.et != VA: a.b = c; a.et = VA; a.broute = false
		return
	var d: Vector3 = a.p - q[0]; d.y = 0.0; d = d.normalized() if d.length() > 0.1 else Vector3.RIGHT; var v: Vector3 = q[1]; v.y = 0.0
	if v.length() > 4.0: var w := v.normalized(); var lat := d - w * d.dot(w); if lat.length() > 0.05: d = (lat.normalized() * 1.6 + d).normalized()
	for i in 8:
		var e := d.rotated(Vector3.UP, [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 3.1][i] + randf_range(-0.2, 0.2)); var c := a.p + e * 26.0; c.y = World.height(c.x, c.z)
		if _sol_ok(a.e, c) and World.route(a.p.x + e.x * 10.0, a.p.z + e.z * 10.0) > 3.0: a.b = c; break
	a.et = FUIT; a.t = randf_range(2.6, 4.5); a.broute = false
func _vit(a: Bete, dt: float, D: Array) -> void:
	var q: Array = E[a.e]; a.t -= dt; var vv := 0.0; var w := a.b - a.p; w.y = 0.0; var l := w.length(); var nage := a.e == "cygne"
	match a.et:
		REPOS, NAGE:
			if a.t < 0.0:
				a.t = randf_range(3.0, 11.0); a.broute = randf() < float(q[7]) and not (nuit and nage)
				if randf() < (0.8 if nage else 0.45):
					var an := randf() * TAU; var c := a.bl.c + Vector3(cos(an), 0, sin(an)) * (2.0 + 1.6 * sqrt(a.bl.B.size()) * float(q[9])) * randf_range(0.3, 1.5); if a.bl.enc > 0.0: c = a.bl.c + (c - a.bl.c).limit_length(a.bl.enc)
					c.y = World.height(c.x, c.z); if a.bl.enc > 0.0 or _sol_ok(a.e, c): a.b = c; a.et = VA; a.broute = false
		VA:
			vv = q[4]; if l < 0.4: a.et = NAGE if nage else REPOS; a.t = randf_range(3.0, 11.0); a.broute = randf() < float(q[7])
		FUIT:
			vv = q[5]; if a.t < 0.0 or l < 1.0: a.et = VA; a.b = a.p + w.normalized() * 2.5; a.b.y = a.p.y; a.bl.c = a.bl.c.lerp(a.p, 1.0 / maxf(a.bl.B.size(), 1.0)); a.t = 4.0
	a.v = move_toward(a.v, vv, dt * (14.0 if a.et == FUIT else 2.5)); a.tete = move_toward(a.tete, 1.0 if a.broute and a.v < 0.1 else 0.0, dt * 1.1)
	if a.v > 0.02:
		if l > 0.05: a.cap = lerp_angle(a.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * (7.0 if a.et == FUIT else 1.8)))
		a.p += Vector3(-sin(a.cap), 0, -cos(a.cap)) * a.v * dt; a.ph = fposmod(a.ph + a.v * dt / (float(q[6]) * a.s * (1.0 if a.v < float(q[4]) * 1.5 else 1.9)), 1.0)
		if not nage and a.e != "pigeon": a.p.y = World.height(a.p.x, a.p.z)
		a.n = a.n.lerp(_pente(a), 1.0 - exp(-dt * 6.0)).normalized()
	a.al = move_toward(a.al, 0.0 if a.v < 0.05 or nage else (1.0 if a.v > float(q[4]) * 2.0 else 0.5), dt * 3.0); if nage: a.p.y = World.LAKE_Y - 0.02 + 0.03 * sin(_h() * 1.3 + a.g * 30.0)
	if a.et == FUIT: # jamais touché : repoussé hors du passage
		for o: Array in D:
			var r: Vector3 = a.p - o[0]; r.y = 0.0; var v: Vector3 = o[1]; var sp := v.length(); if sp < 3.0 or r.length() > 9.0 + sp * 0.12: continue
			var u := v / sp; var lat := r - u * r.dot(u); lat.y = 0.0; var x := lat.length(); if x < 2.6 + float(q[9]) * 0.6: a.p += (lat / x if x > 0.05 else u.cross(Vector3.UP)) * minf(dt * 16.0, 2.6 + float(q[9]) * 0.6 - x); if not nage: a.p.y = World.height(a.p.x, a.p.z)
func _dessine(a: Bete, cp: Vector3, N: Dictionary) -> void:
	var d := a.p.distance_to(cp); var pt := TAILLE.has(a.e); if d > (95.0 if pt else rayon) or (not World.hq and not Vue.voit(a.p, 3.0)): return
	if not N.has(a.e): N[a.e] = [0, 0, 0]
	var n: Array = N[a.e]; var l := 0 if d < (dn * 0.45 if pt else dn) and n[0] < 24 else 1; var M: Array = L[a.e]; if l == 1 and n[1] >= 72: return
	var x := Basis(Vector3.UP, a.cap); if a.n.y < 0.999: x = Basis(Quaternion(Vector3.UP, a.n)) * x
	var T := Transform3D(x.scaled(Vector3.ONE * a.s), a.p); var cu := Color(a.ph, a.al, a.tete, a.g); var m: MultiMesh = M[l]; m.set_instance_transform(n[l], T); m.set_instance_custom_data(n[l], cu); n[l] += 1
	if M.size() > 2 and d < (14.0 if pt else 60.0) and n[2] < 40: M[2].set_instance_transform(n[2], T); M[2].set_instance_custom_data(n[2], cu); n[2] += 1

# --- oiseaux ---
func _envole(b: Bande) -> void:
	if b.vol: return
	b.vol = true; var o := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(); if not b.B.is_empty() and Sons.I: Sons.I.jouer("envol", 0.9, b.c + Vector3.UP, rng.randf_range(0.9, 1.1))
	for a in b.B: var v := Envol.new(); v.p = a.p + Vector3.UP * 0.3; v.v = (o + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))) * rng.randf_range(5.0, 8.0) + Vector3.UP * rng.randf_range(3.5, 6.5); v.g = a.g; v.s = a.s; v.e = a.e; v.t = -rng.randf() * 0.35; env.append(v)
	b.B.clear()
func _vols(dt: float) -> void:
	var n := {}; var i := env.size() - 1
	while i >= 0:
		var o := env[i]; o.t += dt; if o.t > 9.0: env.remove_at(i); i -= 1; continue
		if o.t > 0.0: o.v.y = lerpf(o.v.y, 1.4, 1.0 - exp(-dt * 0.6)); var h := o.v.rotated(Vector3.UP, 0.28 * sin(o.t * 0.9 + o.g * 6.0) * dt); o.v = Vector3(h.x, o.v.y, h.z) * (1.0 + 0.10 * dt); o.p += o.v * dt
		var k: int = n.get(o.e, 0); if k < 40: var m: MultiMesh = A[o.e]; m.set_instance_transform(k, Transform3D(Basis.looking_at(o.v.normalized(), Vector3.UP).scaled(Vector3.ONE * o.s * 0.42 * (1.0 - smoothstep(7.5, 9.0, o.t))), o.p)); m.set_instance_custom_data(k, Color(0, 0, 0, o.g)); n[o.e] = k + 1
		i -= 1
	for e: String in A: var c: int = n.get(e, 0); (A[e] as MultiMesh).visible_instance_count = c; ((A[e] as MultiMesh).get_meta("n") as Node3D).visible = c > 0
