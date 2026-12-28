class_name Modele extends Node3D
## Apparence d'un véhicule : carrosserie, vitres, roues, pièces mobiles, feux. Aucune physique ici.
static var base := {}
static var mats := {}
var id := ""
var d := {}
var mat: ShaderMaterial
static var plq := false
var vitre: ShaderMaterial
var corps: Node3D
var roues: Array[Node3D] = []
var pieces := {}
var lod := 0

static func data() -> Dictionary:
	if base.is_empty(): base = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/vehicules.json"))
	return base

static func neuf(vid: String, niveau := 0) -> Modele:
	var m := Modele.new(); m.id = vid; m.lod = niveau; m.d = data()[vid]; m._bati(); return m

func _mesh(n: String, p: Node3D) -> MeshInstance3D:
	var k := n; if lod > 0 and FileAccess.file_exists("res://assets/models/%s_1.vmsh" % n): k = n + "_1"
	var i := MeshInstance3D.new(); i.mesh = Vmsh.load_mesh(k); i.layers = 1 | (1 << 9)
	for s in i.mesh.get_surface_count(): i.set_surface_override_material(s, vitre if (i.mesh as ArrayMesh).surface_get_name(s) == "verre" else mat)
	p.add_child(i); i.set_meta("n", n); mailles.append(i); return i

var mailles: Array[MeshInstance3D] = []
func alleger(r := 30.0) -> void: ## rivaux et voitures garées : modèle fin de près seulement, ombre toujours dessinée avec le modèle léger
	if lod > 0: return
	for i in mailles:
		var n := "%s_1" % i.get_meta("n"); if not FileAccess.file_exists("res://assets/models/%s.vmsh" % n): continue
		i.visibility_range_end = r; i.visibility_range_end_margin = 2.0; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 2:
			var j := MeshInstance3D.new(); j.mesh = Vmsh.load_mesh(n); j.layers = i.layers
			for s in j.mesh.get_surface_count(): j.set_surface_override_material(s, vitre if (j.mesh as ArrayMesh).surface_get_name(s) == "verre" else mat)
			if k == 0: j.visibility_range_begin = r; j.visibility_range_begin_margin = 2.0
			else: j.visibility_range_end = r; j.visibility_range_end_margin = 2.0; j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			i.add_child(j)

func _bati() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/vehicule.gdshader"); if not plq: plq = true; mat.shader.set_default_texture_parameter("plaques", load("res://assets/ui/plaques.png")); mat.shader.set_default_texture_parameter("car_", load("res://assets/ui/car.png"))
	mat.set_shader_parameter("plaque", absi(hash(id)) % 16); vitre = ShaderMaterial.new(); vitre.shader = load("res://shaders/verre.gdshader"); if d.get("genre", "") == "sousmarin": vitre.set_shader_parameter("opaque", 0.10)
	if id == "police": mat.set_shader_parameter("neon", Color("2f6bff")) # rampe bleue de la patrouille
	corps = Node3D.new(); add_child(corps); _mesh("v_" + id, corps)
	for w: Dictionary in d.get("roues", []):
		var n := Node3D.new(); n.position = Vector3(w.p[0], w.p[1], w.p[2]); add_child(n); var t := Node3D.new(); n.add_child(t); var r := _mesh(w.m, t)
		if w.p[0] < -0.01: r.rotation.y = PI
		roues.append(n)
	for p: Dictionary in d.get("pieces", []):
		var n := Node3D.new(); n.position = Vector3(p.p[0], p.p[1], p.p[2]); corps.add_child(n); _mesh(p.m, n); pieces[p.n] = n

func teinte(c1: Color, c2 := Color(0.02, 0.02, 0.025), metal := 0.6, matte := 0.0, nacre := 0.0) -> void:
	mat.set_shader_parameter("peinture", c1); mat.set_shader_parameter("peinture2", c2); mat.set_shader_parameter("metal", metal); mat.set_shader_parameter("mat_", matte); mat.set_shader_parameter("nacre", nacre)

var nb := 0
var feu := 0.0
var clign := 0
var plie := 0.0
var plie_v := false
var jets: Array[MeshInstance3D] = []
var phares: Array[SpotLight3D] = []
func cabosser(p: Vector3, dirv: Vector3, f: float, force := 0.0) -> void: ## f : enfoncement en mètres. Un choc au même endroit creuse la bosse, un petit choc n'efface jamais une grosse
	var B: Array = mat.get_shader_parameter("bosses") if mat.get_shader_parameter("bosses") else [Vector4(), Vector4(), Vector4(), Vector4(), Vector4(), Vector4()]; var C: Array = mat.get_shader_parameter("creux") if mat.get_shader_parameter("creux") else [Vector4(), Vector4(), Vector4(), Vector4(), Vector4(), Vector4()]
	var k := -1; var mini_ := 0
	for i in 6:
		if C[i].w > 0.0 and Vector3(B[i].x, B[i].y, B[i].z).distance_to(p) < 0.55: k = i
		if C[i].w < C[mini_].w: mini_ = i
	nb += 1; fend = clampf(fend + force * 0.022, 0.0, 0.85)
	if k >= 0: dirv = (dirv * f + Vector3(C[k].x, C[k].y, C[k].z) * C[k].w).normalized(); f = minf(maxf(C[k].w, f) + minf(C[k].w, f) * 0.35, Conduite.CHOC_TOLE_MAX); p = p.lerp(Vector3(B[k].x, B[k].y, B[k].z), 0.5)
	elif f <= C[mini_].w: return
	else: k = mini_
	B[k] = Vector4(p.x, p.y, p.z, 0.55 + f * 1.5); C[k] = Vector4(dirv.x, dirv.y, dirv.z, f); mat.set_shader_parameter("bosses", B); mat.set_shader_parameter("creux", C); vitre.set_shader_parameter("fissure", fend)
var fend := 0.0
func neuf_etat() -> void: nb = 0; fend = 0.0; var z := [Vector4(), Vector4(), Vector4(), Vector4(), Vector4(), Vector4()]; mat.set_shader_parameter("bosses", z); mat.set_shader_parameter("creux", z.duplicate()); vitre.set_shader_parameter("fissure", 0.0)
func replier(o: bool) -> void: plie_v = o
func maj(v: Vehicule, dt: float) -> void: ## feux, tableau de bord, roues repliées
	mat.set_shader_parameter("cadran", Vector4(absf(v.vit) * 3.6, v.regime, v.rapport, 1.0)); mat.set_shader_parameter("frein", 1.0 if v.frein > 0.1 or v.main > 0.1 else 0.0); mat.set_shader_parameter("phares", feu); mat.set_shader_parameter("feux", maxf(feu, 0.25)); mat.set_shader_parameter("chaud", 1.0 if v.pousse else v.regime * v.gaz * 0.5)
	plie = move_toward(plie, 1.0 if plie_v else 0.0, dt * 1.4)
	if plie > 0.0: for i in roues.size(): var w := roues[i]; w.rotation.z = -signf(v.wp[i].x) * plie * 1.45; w.position.y = v.wp[i].y - plie * 0.10
