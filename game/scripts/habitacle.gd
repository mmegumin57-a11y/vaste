class_name Habitacle extends Node3D
## Vue conducteur : habitacle détaillé, volant, vraies mains de Rato, vitres vues de l'intérieur, rétroviseurs vivants.
const W := Vector3(0.047, -0.030, 0.083)
var v: Vehicule
var d: Dictionary
var mat: ShaderMaterial
var vi: ShaderMaterial
var ecr: ShaderMaterial
var vol: Node3D
var mains: Array[Node3D] = [null, null]
var av: Array[MeshInstance3D] = []
var ht: Array[MeshInstance3D] = []
var oeil := Vector3.ZERO
var ang := 0.0
var vp: SubViewport
var rc: Camera3D
var fr := 0
var tch := 0.0; var chif := 0.0
var guidon := false # vue plongeante et plus large : on voit ses mains et le tableau de bord
var vrai := false # les vraies mains de Rato remplacent les gants
static var heure := 12.0 # affichée au tableau de bord
var extra: Array[Node3D] = []
static func neuf(veh: Vehicule) -> Habitacle: var h := Habitacle.new(); h.v = veh; h.d = veh.d; h.vrai = veh.d.has("volant") or veh.d.has("main") or veh.eng != null; h._bati(); return h
func _m(n: String, p: Node3D, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = Vmsh.load_mesh(n); i.material_override = m; i.layers = 1 | (1 << 9); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(i)
	if World.hq and _ecrans(n): var e := MeshInstance3D.new(); e.mesh = _ecrans(n); e.material_override = ecr; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.add_child(e)
	return i
static var ecr_ := {}
static func _ecrans(n: String) -> ArrayMesh: ## les seules faces « écran » (matière 26) d'un maillage
	if ecr_.has(n): return ecr_[n]
	var m := Vmsh.load_mesh(n); var r: ArrayMesh = null
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var q := PackedInt32Array()
		for t in range(0, ix.size(), 3): if int(c[ix[t]].a * 255.0 / 8.0 + 0.01) == 26: q.append_array([ix[t], ix[t + 1], ix[t + 2]])
		if q.is_empty(): continue
		a[Mesh.ARRAY_INDEX] = q; if r == null: r = ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ecr_[n] = r; return r
func _bati() -> void:
	mat = v.m.mat.duplicate(); mat.set_shader_parameter("nbosses", 0); mat.set_shader_parameter("ouvert", 0); mat.set_shader_parameter("dedans", 1.0); mat.set_shader_parameter("fp", 0.0); mat.set_shader_parameter("car_", load("res://assets/ui/car.png")); var g: String = v.genre
	ecr = ShaderMaterial.new(); ecr.shader = load("res://shaders/ecran.gdshader"); ecr.set_shader_parameter("car_", load("res://assets/ui/car.png")); var ne: Variant = mat.get_shader_parameter("neon"); if ne != null: ecr.set_shader_parameter("neon", ne)
	if d.has("volant"):
		_m("k_" + v.id, self, mat)
		if FileAccess.file_exists("res://assets/models/u_%s.vmsh" % v.id): _m("u_" + v.id, self, mat)
		if d.volant.m in ["kv_super", "kv_proto", "kv_retro"]: mat.set_shader_parameter("ciel", Color(0.27, 0.27, 0.28))
		v.m.mat.set_shader_parameter("cab", Vector4(d.cab[0], d.cab[1], d.cab[2], d.cab[3])); vol = Node3D.new(); add_child(vol); vol.position = _v(d.volant.p); _m(d.volant.m, vol, mat); oeil = _v(d.oeil)
	elif d.has("k"): # avions et hélicoptères : cabine détaillée
		_m("k_" + v.id, self, mat); oeil = _v(d.oeil); if d.has("cab"): v.m.mat.set_shader_parameter("cab", Vector4(d.cab[0], d.cab[1], d.cab[2], d.cab[3]))
	else:
		var s := _v(d.siege); oeil = Vector3(0, float(d.main[1]) + 0.47, float(d.main[2]) + 0.52) if d.has("main") and (g in ["moto", "quad", "motovolante"] or v.c.son == "jetski") else s + Vector3(0, 0.66, -0.10)
	var guid: bool = g in ["moto", "quad", "motovolante"] or v.c.son == "jetski"
	if v.eng and d.has("oeil"): oeil = _v(d.oeil)
	if guid and d.has("main"):
		var f: Node3D = v.m.pieces.get("fourche", null); var t := _m("k_moto", f if f else self, mat); t.position = Vector3(0, d.main[1], d.main[2]) - (f.position if f else Vector3.ZERO); extra.append(t)
	for k in 2 if not vrai else 0:
		var n := Node3D.new(); mains[k] = n; var s := 1.0 if k == 0 else -1.0
		if vol: # sur le volant
			var a := deg_to_rad(d.volant.a); var r: float = d.volant.r; vol.add_child(n); n.transform = Transform3D(Basis(Vector3(s * cos(a), sin(a), 0), Vector3(-s * sin(a), cos(a), 0), Vector3.BACK), Vector3(s * cos(a) * r, sin(a) * r, 0))
		elif d.has("main") and not g in ["jetpack", "attelage"]:
			var p := _v(d.main); p.x = _v(d.siege).x + s * p.x if not guid else s * p.x; var par: Node3D = v.m.pieces.get("fourche", null) if guid else null; var B := Basis(Vector3(0, 1, 0), Vector3(-s, 0, 0), Vector3.BACK) if guid else Basis(Vector3(s, 0, 0), Vector3(0, 1, 0), Vector3.BACK)
			if guid: B = Basis(Vector3.RIGHT, 0.30) * B
			if par: par.add_child(n); n.transform = Transform3D(B, p - par.position)
			else: add_child(n); n.transform = Transform3D(B, p)
		else: n.free(); mains[k] = null; continue
		_m("gant", n, mat); av.append(_m("manche_a", self, mat)); ht.append(_m("manche_b", self, mat))
	vi = ShaderMaterial.new(); vi.shader = load("res://shaders/verre_int.gdshader"); if d.has("vit"): vi.set_shader_parameter("pb", Vector4(d.vit[0], d.vit[1], d.vit[2], d.vit[3])); vi.set_shader_parameter("larg", d.vit[4])
	else: vi.set_shader_parameter("pb", Vector4(-99, 0, -98, 1))
	vi.render_priority = 100
	for n in v.m.corps.get_children():
		if n is MeshInstance3D and n.mesh is ArrayMesh: _glace(n)
	if World.hq and vol:
		vp = SubViewport.new(); vp.size = Vector2i(768, 176); vp.use_hdr_2d = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.positional_shadow_atlas_size = 0; vp.mesh_lod_threshold = 3.0; add_child(vp); rc = Camera3D.new(); rc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rc.fov = 17.0; rc.near = 0.2; rc.far = 2500.0; rc.cull_mask = 1 | 2; vp.add_child(rc); mat.set_shader_parameter("retro", vp.get_texture()); mat.set_shader_parameter("retro_on", 1.0)
func _glace(n: MeshInstance3D) -> void:
	var m: ArrayMesh = n.mesh
	for q in m.get_surface_count():
		if m.surface_get_name(q) != "verre": continue
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(q)); var i := MeshInstance3D.new(); i.mesh = am; i.material_override = vi; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.position = n.position; add_child(i)
static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _ready() -> void: v.m.mat.set_shader_parameter("fp", 1.0)
func _exit_tree() -> void:
	if is_instance_valid(v) and v.m: v.m.mat.set_shader_parameter("fp", 0.0)
	for n in extra: if is_instance_valid(n) and n.get_parent() != self: n.queue_free()
	for n in mains: if is_instance_valid(n) and n.get_parent() != vol and n.get_parent() != self: n.queue_free()
var vu_b := -1
static func toit(m: Modele, q: ShaderMaterial, vu: int) -> int: ## le plafond et les montants suivent le toit écrasé ; la planche de bord n'est pas touchée. Renvoie le numéro de la dernière bosse vue
	var n := m.nb * 100 + m.B.size(); if n == vu: return vu
	var b: Array[Vector4] = []; var c: Array[Vector4] = []; for i in m.B.size(): if m.C[i].y < -0.6: b.append(m.B[i]); c.append(m.C[i])
	q.set_shader_parameter("nbosses", b.size()); b.resize(Modele.NB); c.resize(Modele.NB); q.set_shader_parameter("bosses", b); q.set_shader_parameter("creux", c); return n
func maj(dt: float, env: Environment) -> void:
	vu_b = toit(v.m, mat, vu_b)
	var k := clampf(absf(v.vit) / 60.0, 0.0, 1.0); var c := clampf(-v.braq * lerpf(3.0, 7.0, k), -1.75, 1.75)
	if vol: ang = lerpf(ang, c, 1.0 - exp(-dt * 14.0)); vol.basis = Basis(Vector3.RIGHT, -float(d.volant.t)) * Basis(Vector3.BACK, ang * (0.8 if d.volant.y else 1.0))
	for q: String in ["phares", "feux", "frein"]: mat.set_shader_parameter(q, v.m.mat.get_shader_parameter(q))
	var ca: Vector4 = v.m.mat.get_shader_parameter("cadran"); tch -= dt; if tch < 0.0: tch = 0.14; chif = ca.x # les chiffres changent 7 fois par seconde, comme un vrai compteur : nets
	for q: ShaderMaterial in [mat, ecr]: q.set_shader_parameter("cadran", Vector4(chif, ca.y, ca.z, ca.w)); q.set_shader_parameter("bord", Vector4(0.03 + 0.94 * v.ess, 0.42 + 0.5 * v.chauffe, v.feux_.x + v.feux_.y * 2.0, heure))
	if v.genre in ["avion", "helico"]: # altitude, montée, roulis, tangage, cap
		var B := v.global_basis; var gl := Vector4(v.global_position.y, v.linear_velocity.y, atan2(-B.x.y, B.y.y), asin(clampf(-B.z.y, -1.0, 1.0))); var g2 := Vector4(atan2(-B.z.x, B.z.z), 2.0 if v.vtop > 66.0 else 1.0, 1.0 if v.ava and v.ava.moteur < 0.5 else 0.0, 0.0)
		for q: ShaderMaterial in [mat, ecr]: q.set_shader_parameter("air", gl); q.set_shader_parameter("air2", g2)
	if vol == null: v.m.mat.set_shader_parameter("bord", Vector4(0.03 + 0.94 * v.ess, 0.42 + 0.5 * v.chauffe, 0.0, heure))
	ecr.set_shader_parameter("phares", v.m.mat.get_shader_parameter("phares"))
	vi.set_shader_parameter("vit", absf(v.vit)); vi.set_shader_parameter("sous", World.sous); var inv := global_transform.affine_inverse(); var j := 0
	for i in 2:
		var n := mains[i]; if n == null: continue
		var s := 1.0 if i == 0 else -1.0; var H := inv * n.global_transform; var w := H * W; var S := oeil + Vector3(s * 0.185, -0.25, 0.14 if vol else 0.20); var L1 := 0.30; var L2 := 0.285; var e := S - w; var l := e.length(); if l > L1 + L2 - 0.012: S = w + e / l * (L1 + L2 - 0.012); e = S - w; l = e.length()
		var u := e / l; var a := (L2 * L2 - L1 * L1 + l * l) / (2.0 * l); var h := sqrt(maxf(L2 * L2 - a * a, 0.0)); var pole := Vector3(s * 0.55, -1.0, 0.15); pole = (pole - u * pole.dot(u)).normalized(); var E := w + u * a + pole * h; av[j].transform = Transform3D(_vers(E - w), w + (E - w).normalized() * 0.022); ht[j].transform = Transform3D(_vers(S - E), E - (S - E).normalized() * 0.035); j += 1
	if vp:
		fr += 1; if rc.environment == null and env: rc.environment = env
		var X := v.get_global_transform_interpolated(); rc.global_transform = Transform3D(X.basis.orthonormalized() * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.035), X * Vector3(0, v.d.h * 0.80, v.d.l * 0.5 + 0.05)); if fr % 2 == 0: vp.render_target_update_mode = SubViewport.UPDATE_ONCE
static func _vers(z: Vector3) -> Basis: var q := z.normalized(); var x := Vector3.UP.cross(q).normalized() if absf(q.y) < 0.98 else Vector3.RIGHT; return Basis(x, q.cross(x), q)
