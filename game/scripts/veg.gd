class_name Veg extends Node3D
## Végétation : arbres (3 niveaux de détail), rochers et couvert végétal placé par le GPU.
const SP := ["oak", "oakb", "birch", "maple", "mapleb", "kapok", "jungle", "pin", "acacia", "spruce", "spruceb", "palm", "palmb", "cactus", "cactusb", "dead", "rocka", "rockb", "rockc", "galet"]
const VENT := {"oak": Vector2(0.75, 0.9), "oakb": Vector2(0.8, 0.95), "birch": Vector2(1.55, 1.9), "maple": Vector2(1.0, 1.3), "mapleb": Vector2(1.1, 1.35), "kapok": Vector2(0.4, 0.8), "jungle": Vector2(0.8, 1.0), "pin": Vector2(0.9, 0.55), "acacia": Vector2(0.85, 1.2), "spruce": Vector2(0.6, 0.35), "spruceb": Vector2(0.65, 0.35), "palm": Vector2(1.7, 0.8), "palmb": Vector2(1.6, 0.8), "cactus": Vector2.ZERO, "cactusb": Vector2.ZERO, "dead": Vector2(0.5, 0.0)} # vent : [balancement, frémissement]
const TINT := {"oak": [Color(0.60, 0.68, 0.70), Color(0.80, 0.80, 0.68)], "oakb": [Color(0.56, 0.66, 0.68), Color(0.78, 0.82, 0.72)], "birch": [Color(0.72, 0.76, 0.70), Color(0.92, 0.88, 0.62)], "jungle": [Color(0.72, 0.80, 0.80), Color(0.95, 0.95, 0.78)], "kapok": [Color(0.66, 0.76, 0.74), Color(0.86, 0.88, 0.74)], "pin": [Color(0.74, 0.80, 0.78), Color(0.92, 0.94, 0.80)], "palm": [Color(0.72, 0.78, 0.72), Color(0.90, 0.90, 0.72)], "palmb": [Color(0.72, 0.78, 0.72), Color(0.90, 0.90, 0.72)], "acacia": [Color(0.78, 0.82, 0.74), Color(0.95, 0.92, 0.72)], "maple": [Color(0.82, 0.72, 0.66), Color(0.96, 0.92, 0.82)], "mapleb": [Color(0.86, 0.66, 0.56), Color(0.90, 0.96, 0.82)], "spruce": [Color(0.80, 0.90, 0.88), Color(1.0, 1.0, 0.88)], "spruceb": [Color(0.80, 0.90, 0.88), Color(1.0, 1.0, 0.86)]}
const BARK := {"birch": 2, "spruce": 1, "spruceb": 1, "pin": 1, "palm": 3, "palmb": 3}
const LOD := [Vector4(-10, -5, 38, 46), Vector4(38, 46, 118, 134)]
const LOD_TEL := [Vector4(-10, -5, 17, 19), Vector4(17, 19, 86, 89)] # fondus courts : pas de lissage temporel sur téléphone
var off: PackedInt32Array
var rec: PackedByteArray
var meshes := []
var mats := []
var near := {}
var queue: Array[Vector2i] = []
var last := Vector3(1e9, 0, 0)
var cover := []
var dens := 1.0
var kinds: PackedByteArray

func _ready() -> void:
	var b := Donnees.lire("res://assets/world/trees.bin"); off = b.slice(0, 9217 * 4).to_int32_array(); rec = b.slice(9217 * 4); var ga: Texture = Donnees.tex("res://assets/textures/ground_albedo.png"); var gn: Texture = Donnees.tex("res://assets/textures/ground_normal.png")
	for i in SP.size():
		var ms := []; var mt := []
		for l in 2:
			ms.append(Vmsh.load_mesh(SP[i] + "_%d" % l)); var m: ShaderMaterial
			if i < 16: m = tree_mat(SP[i])
			else: m = ShaderMaterial.new(); m.shader = load("res://shaders/rock.gdshader"); m.set_shader_parameter("g_alb", ga); m.set_shader_parameter("g_nrm", gn)
			m.set_shader_parameter("lod", (LOD if World.hq else LOD_TEL)[l] if i < 16 else [Vector4(-10, -5, 26, 32) if World.hq else Vector4(-10, -5, 19, 22), Vector4(26, 32, 230, 260) if World.hq else Vector4(19, 22, 230, 260)][l]); mt.append(m)
		meshes.append(ms); mats.append(mt); om.append(_om(ms[1], mt[1], i))
	kinds = Donnees.lire("res://assets/world/cover.bin"); _far(); _cover(ga)

func _far() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/textures/impostor.json")); var m := ShaderMaterial.new(); m.shader = load("res://shaders/impostor.gdshader");
	if not World.hq: m.set_shader_parameter("lod", Vector4(86, 89, 5200, 5600))
	m.set_shader_parameter("imp_a", Donnees.tex("res://assets/textures/impostor_a.png")); m.set_shader_parameter("imp_n", Donnees.tex("res://assets/textures/impostor_n.png")); var iv := []; var ta := []; var tb := []
	for i in 16: iv.append(Vector4(info[SP[i]][0], info[SP[i]][1], 0, 0)); ta.append(mats[i][0].get_shader_parameter("tint_a")); tb.append(mats[i][0].get_shader_parameter("tint_b"))
	m.set_shader_parameter("info", iv); m.set_shader_parameter("tint_a", ta); m.set_shader_parameter("tint_b", tb); var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = m
	if not World.hq and _far_tel(q): return
	var b := Donnees.lire("res://assets/world/veg_far.bin"); var o := 0
	for c in 576:
		var n := b.decode_u32(o); o += 4
		if n == 0: continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = n; mm.buffer = b.slice(o, o + n * 64).to_float32_array(); o += n * 64; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var x := (c % 24) * 512.0 - 6144.0; var z := (c / 24) * 512.0 - 6144.0; var k := 0; for l in 3: k += (192 >> l) * (192 >> l) * 2
		k += c * 2; mi.custom_aabb = AABB(Vector3(x - 15, World.minmax[k] - 5, z - 15), Vector3(542, World.minmax[k + 1] - World.minmax[k] + 60, 542)); add_child(mi); loin.append([mi, x + 256.0, z + 256.0, 256.0])
var loin: Array = [] # forêts lointaines : [nœud, centre x, centre z, demi-côté]
func _far_tel(q: Mesh) -> bool: ## téléphone : forêts lointaines par secteurs de 1024 m, arbres mélangés et rangés (tools/alleger.py)
	var b := Donnees.lire("res://assets/m/veg_loin.bin"); var o := 0
	if b.is_empty(): return false
	for g in 144:
		var n := b.decode_u32(o); var lo := b.decode_float(o + 4); var hi := b.decode_float(o + 8); o += 12
		if n == 0: continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = n; mm.buffer = b.slice(o, o + n * 64).to_float32_array(); o += n * 64; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var x := (g % 12) * 1024.0 - 6144.0; var z := (g / 12) * 1024.0 - 6144.0
		mi.custom_aabb = AABB(Vector3(x - 15, lo - 5, z - 15), Vector3(1054, hi - lo + 60, 1054)); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(mi); loin.append([mi, x + 512.0, z + 512.0, 512.0])
	return true
func couvert(niv: int) -> void: ## téléphone, réglage Fluide : fleurs et fougères retirées, herbe plus courte de portée
	for L: Dictionary in cover: L.far = L.far0 * (0.62 if niv == 0 else 1.0); (L.mat as ShaderMaterial).set_shader_parameter("range", Vector4(L.r.x, L.r.y, L.r.z * L.far / L.far0, L.far)); L.coupe = niv == 0 and L.bit in [1, 3]
	last = Vector3(1e9, 0, 0)
func _garde(c: Vector3) -> void: ## téléphone : nombre d'arbres dessinés par secteur selon la distance (même courbe que impostor.gdshader)
	for q: Array in loin: var d := Vector2(maxf(absf(c.x - q[1]) - q[3], 0.0), maxf(absf(c.z - q[2]) - q[3], 0.0)).length(); var mm: MultiMesh = (q[0] as MultiMeshInstance3D).multimesh; mm.visible_instance_count = ceili(mm.instance_count * lerpf(1.0, 0.35, smoothstep(600.0, 3000.0, d)))
var lots: Array = [] # téléphone : pour chaque espèce, un dessin de près, un de loin et un pour les ombres
func _groupes(c: Vector3) -> void:
	if lots.is_empty():
		for sp in SP.size(): for l in 3: var i := Vue.lot(self, meshes[sp][l] if l < 2 else om[sp][0], mats[sp][l] if l < 2 else om[sp][1], sp >= 16); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if l == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lots.append(i)
	var B := {}
	for k: Vector2i in near:
		if _cd(k, c) > 268.0: continue
		for e: Array in near[k]:
			var sp: int = e[0]; var ro := sp >= 16; var d := Vector2(maxf(maxf(e[1] - c.x, c.x - e[1] - 32.0), 0.0), maxf(maxf(e[2] - c.z, c.z - e[2] - 32.0), 0.0)).length(); if d > (266.0 if ro else 92.0): continue
			var h: float = (e[5] - e[4]) * 0.5; var m := Vector3(e[1] + 16.0, e[4] + h + (0.0 if ro else 8.0), e[2] + 16.0)
			if Vue.voit(m, 23.0 + h + (4.0 if ro else 13.0)):
				if d < (24.0 if ro else 21.0): _joint(B, sp * 3, e[3])
				if Vector2(absf(m.x - c.x) + 16.0, absf(m.z - c.z) + 16.0).length() > 14.0: _joint(B, sp * 3 + 1, e[3])
			if d < 42.0: _joint(B, sp * 3 + 2, e[3])
	var bo := AABB(c - Vector3(330, 400, 330), Vector3(660, 800, 660))
	for i in lots.size(): Vue.remplir(lots[i], B.get(i, PackedFloat32Array()), 20 if i / 3 >= 16 else 12, bo)
func _joint(B: Dictionary, k: int, b: PackedFloat32Array) -> void:
	if B.has(k): var a: PackedFloat32Array = B[k]; a.append_array(b); B[k] = a
	else: B[k] = b.duplicate()
func _ombres_loin(c: Vector3) -> void: ## seules les forêts proches portent une ombre (plus loin quand on vole)
	var lim := lerpf(430.0, 1300.0, smoothstep(40.0, 220.0, c.y - World.height(c.x, c.z))) if World.hq else 330.0
	for q: Array in loin: (q[0] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if maxf(absf(c.x - q[1]), absf(c.z - q[2])) < q[3] + lim * 0.35 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func blades(nb: int, seg: int, rad: float, w: float, seed_: int) -> ArrayMesh: ## touffe d'herbe : brins courbes
	var r := RandomNumberGenerator.new(); r.seed = seed_; var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for i in nb:
		var a := r.randf() * TAU; var d := sqrt(r.randf()) * rad; var p := Vector3(cos(a) * d, 0, sin(a) * d); var f := r.randf() * TAU; var dir := Vector3(cos(f), 0, sin(f)); var side := Vector3(-dir.z, 0, dir.x); var h := r.randf_range(0.28, 0.62); var be := r.randf_range(0.10, 0.62) * h; var hue := r.randf(); var o := v.size()
		for s in seg + 1:
			var t := float(s) / seg; var q := p + Vector3(0, h * (t - 0.12 * t * t), 0) + dir * be * t * t; var n := (dir * -0.35 - dir * t * 0.3 + Vector3(0, 0.55 + t * 0.5, 0)).normalized(); var ww := w * (1.0 - t * t * 0.92) * r.randf_range(0.9, 1.1)
			if s == seg: v.append(q); nn.append(n); c.append(Color(t, 0, hue, 1))
			else: v.append_array([q - side * ww, q + side * ww]); nn.append_array([(n - side * 0.35).normalized(), (n + side * 0.35).normalized()]); c.append_array([Color(t, 0, hue, 1), Color(t, 0, hue, 1)])
		for s in seg:
			var k := o + s * 2
			if s == seg - 1: ix.append_array([k, k + 1, k + 2])
			else: ix.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
static func cross_card(cell: int, w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var q := Vector2(cell % 4, cell / 4) * 0.25
	for k in 2:
		var d := Vector3(1, 0, 0) if k == 0 else Vector3(0, 0, 1)
		for e: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]: st.set_color(Color(lerpf(0.55, 1.0, e.y), 0, 0, 1)); st.set_normal(Vector3(0, 0.9, 0.2).normalized()); st.set_uv(q + Vector2(0.125 + e.x * 0.24, 0.247 - e.y * 0.243)); st.add_vertex(d * e.x * w + Vector3(0, e.y * h, 0))
	return st.commit()

func _cover(ga: Texture) -> void: # genre, maillage, tuile (m), instances, portée, tailles, ombres
	var hq := World.hq; var L := []
	if hq: L = [[0, blades(12, 3, 0.26, 0.0098, 1), 12.0, 1150, Vector4(0, 0, 30, 40), Vector2(0.75, 1.25), true], [0, blades(8, 1, 0.42, 0.030, 2), 24.0, 1500, Vector4(28, 38, 118, 142), Vector2(0.85, 1.35), false], [1, cross_card(11, 0.7, 0.62), 24.0, 420, Vector4(0, 0, 80, 95), Vector2(0.7, 1.15), false], [1, cross_card(12, 0.7, 0.72), 32.0, 420, Vector4(0, 0, 95, 110), Vector2(0.7, 1.15), false], [2, Vmsh.load_mesh("bush_0"), 24.0, 36, Vector4(0, 0, 44, 52), Vector2(0.6, 1.5), true], [2, Vmsh.load_mesh("bush_1"), 48.0, 130, Vector4(42, 52, 200, 230), Vector2(0.6, 1.5), false], [3, Vmsh.load_mesh("fern_0"), 16.0, 140, Vector4(0, 0, 26, 32), Vector2(0.55, 1.25), true], [3, Vmsh.load_mesh("fern_1"), 32.0, 520, Vector4(24, 32, 84, 98), Vector2(0.55, 1.25), false], [4, Vmsh.load_mesh("banana_0"), 48.0, 110, Vector4(0, 0, 150, 175), Vector2(0.6, 1.2), true], [5, Vmsh.load_mesh("dry_0"), 48.0, 170, Vector4(0, 0, 170, 200), Vector2(0.5, 1.35), true], [6, Vmsh.load_mesh("caillou_0"), 24.0, 420, Vector4(0, 0, 60, 75), Vector2(0.03, 0.17), true], [7, cross_card(13, 1.25, 1.05), 32.0, 260, Vector4(0, 0, 120, 140), Vector2(0.7, 1.35), false]]
	else: L = [[0, blades(6, 2, 0.36, 0.024, 2), 32.0, 1150, Vector4(0, 0, 28, 38), Vector2(0.85, 1.35), false], [1, cross_card(11, 0.7, 0.62), 48.0, 440, Vector4(0, 0, 40, 50), Vector2(0.7, 1.15), false], [2, Vmsh.load_mesh("bush_1"), 96.0, 240, Vector4(0, 0, 90, 110), Vector2(0.6, 1.5), false], [3, Vmsh.load_mesh("fern_1"), 48.0, 280, Vector4(0, 0, 36, 46), Vector2(0.55, 1.25), false], [5, Vmsh.load_mesh("dry_1"), 96.0, 240, Vector4(0, 0, 80, 95), Vector2(0.5, 1.35), false], [7, cross_card(13, 1.25, 1.05), 48.0, 260, Vector4(0, 0, 60, 72), Vector2(0.7, 1.35), false]]
	for e: Array in L:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/cover.gdshader"); if not hq: var sv := Shader.new(); sv.code = ("#define GENRE %d\n" % e[0]) + ("#define HERBE\n" if e[0] == 0 else "") + m.shader.code; m.shader = sv
		m.set_shader_parameter("g_alb", ga); m.set_shader_parameter("splat0", World.tex.splat0); m.set_shader_parameter("splat1", World.tex.splat1); m.set_shader_parameter("leaf_a", Donnees.tex("res://assets/textures/foliage_a.png")); m.set_shader_parameter("leaf_n", Donnees.tex("res://assets/textures/foliage_n.png")); m.set_shader_parameter("kind", e[0]); m.set_shader_parameter("range", e[4]); m.set_shader_parameter("size", e[5])
		var n: int = e[3]; var T: float = e[2]; var g := ceili(sqrt(float(n))); n = g * g; m.set_shader_parameter("ecart", T / g * 1.6); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = e[1]; mm.instance_count = n; var r := RandomNumberGenerator.new(); r.seed = 7 + int(e[0]); var buf := PackedFloat32Array(); buf.resize(n * 12); var o := 0
		for j in g: for i in g: buf[o] = 1.0; buf[o + 5] = 1.0; buf[o + 10] = 1.0; buf[o + 3] = (i + r.randf()) * T / g; buf[o + 11] = (j + r.randf()) * T / g; o += 12
		var od := range(n); for i in n: var q := r.randi() % n; var w0: int = od[i]; od[i] = od[q]; od[q] = w0
		var b2 := PackedFloat32Array(); for i in n: b2.append_array(buf.slice(od[i] * 12, od[i] * 12 + 12))
		m.set_shader_parameter("total", float(n)); var va: Array = []; for f: float in [0.0, 0.085, 0.32, 1.0, 0.045, 0.16, 0.5]: var mv := MultiMesh.new(); mv.transform_format = MultiMesh.TRANSFORM_3D; mv.mesh = e[1]; mv.instance_count = maxi(1, ceili(n * f)); mv.buffer = b2.slice(0, mv.instance_count * 12); va.append(mv)
		cover.append({mm = va, mat = m, tile = T, far = e[4].w, far0 = e[4].w, r = e[4], coupe = false, near = e[4].x, live = {}, pool = [], niv = {}, sh = e[6], bit = int(e[0]), shr = 6.0 * 6.0 if e[0] == 0 else 26.0 * 26.0})

func _has(x: float, z: float, T: float, bit: int) -> int: ## densité (0 à 3) de ce type de plante dans la tuile
	var mx := 0
	for j in range(clampi(int((z + 6144.0) / 16.0), 0, 767), clampi(int((z + T + 6143.0) / 16.0), 0, 767) + 1):
		for i in range(clampi(int((x + 6144.0) / 16.0), 0, 767), clampi(int((x + T + 6143.0) / 16.0), 0, 767) + 1):
			mx = maxi(mx, (kinds.decode_u16((j * 768 + i) * 2) >> (bit * 2)) & 3); if mx == 3: return 3
	return mx
func _niv(L: Dictionary, i: int, j: int) -> int:
	var k := Vector2i(i, j); if not L.niv.has(k): L.niv[k] = _has(i * L.tile, j * L.tile, L.tile, L.bit)
	return L.niv[k]
func _update_cover(c: Vector3, quoi := cover) -> void:
	var alt := c.y - World.height(c.x, c.z)
	for L: Dictionary in quoi:
		var T: float = L.tile; var R: float = L.far; var want := {}; var n := ceili(R / T); var ci := floori(c.x / T); var cj := floori(c.z / T)
		if alt >= R or L.coupe: n = -1
		for j in range(cj - n, cj + n + 1): for i in range(ci - n, ci + n + 1):
			var dx := maxf(maxf(i * T - c.x, c.x - (i + 1) * T), 0.0); var dz := maxf(maxf(j * T - c.z, c.z - (j + 1) * T), 0.0); var fx := maxf(absf(i * T - c.x), absf((i + 1) * T - c.x)); var fz := maxf(absf(j * T - c.z), absf((j + 1) * T - c.z))
			if dx * dx + dz * dz < R * R and fx * fx + fz * fz + alt * alt > L.near * L.near and absf(i * T) < 6138.0 and absf(j * T) < 6138.0 and (L.live.has(Vector2i(i, j)) or _niv(L, i, j) > 0): want[Vector2i(i, j)] = dx * dx + dz * dz
		for k: Vector2i in L.live.keys():
			if not want.has(k): var m0: MultiMeshInstance3D = L.live[k]; m0.visible = false; L.pool.append(m0); L.live.erase(k)
		if L.sh: for k: Vector2i in L.live: L.live[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want.get(k, 1e9) < L.shr else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var loin2: float = R * R * 0.52 if R > 60.0 else 1e12
		for k: Vector2i in want:
			if L.live.has(k): L.live[k].multimesh = L.mm[_niv(L, k.x, k.y) + (3 if want[k] > loin2 else 0)]; continue
			var m: MultiMeshInstance3D
			if L.pool.is_empty(): m = MultiMeshInstance3D.new(); m.material_override = L.mat; m.layers = 4; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if L.sh and want[k] < L.shr else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(m)
			else: m = L.pool.pop_back(); m.visible = true
			m.multimesh = L.mm[_niv(L, k.x, k.y) + (3 if want[k] > loin2 else 0)]; m.position = Vector3(k.x * T, 0, k.y * T); m.set_meta("k", k); var a := clampi(int((k.x * T + 6144.0) / 64.0), 0, 191); var b := clampi(int((k.y * T + 6144.0) / 64.0), 0, 191); var lo: float = World.minmax[(b * 192 + a) * 2]; m.custom_aabb = AABB(Vector3(-2, lo - 2, -2), Vector3(T + 4, World.minmax[(b * 192 + a) * 2 + 1] - lo + 6, T + 4)); L.live[k] = m

func _key(cx: int, cz: int) -> int: return ((cz >> 2) * 24 + (cx >> 2)) * 16 + (cz & 3) * 4 + (cx & 3)
static func roche(p: Vector3, s: float, w: float) -> Transform3D: ## pose d'un rocher : couché sur la pente et enfoncé, pour qu'aucun ne flotte (même pose pour l'image et la collision)
	var n := World.normal(p.x, p.z, maxf(2.0, s * 1.2)); var x := Vector3(cos(w), 0, -sin(w)); x = (x - n * x.dot(n)).normalized(); var pente := 1.0 - n.y
	return Transform3D(Basis(x * s, n * s, x.cross(n) * s), Vector3(p.x, minf(p.y, World.height(p.x, p.z)), p.z) - n * s * minf(0.08 + pente * 0.5, 0.34))
var om: Array = [] # version d'ombre de chaque espèce : [maillage, matière]
func _om(m: ArrayMesh, mt: ShaderMaterial, sp: int) -> Array: ## ombres proches : matière réduite à la découpe des feuilles, une feuille sur deux mais plus large
	if sp >= 16: var sm := StandardMaterial3D.new(); sm.cull_mode = BaseMaterial3D.CULL_FRONT; return [m, sm]
	if om_sh == null: om_sh = Shader.new(); om_sh.code = "#define OMBRE\n" + mt.shader.code
	var q := ShaderMaterial.new(); q.shader = om_sh; for p: String in ["leaf_a", "sway"]: q.set_shader_parameter(p, mt.get_shader_parameter(p))
	var a := m.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var J := PackedInt32Array(); var n := 0; var j := 0
	while j < I.size():
		if U[I[j]].y >= 50.0 or j + 6 > I.size(): J.append_array(I.slice(j, j + 3)); j += 3; continue
		var c := {}; for i in 6: c[I[j + i]] = true
		if c.size() != 4 or (j + 6 < I.size() and c.has(I[j + 6])): J.append_array(I.slice(j, j + 3)); j += 3; continue # palmes et branches de sapin : gardées entières
		n += 1; if n & 1:
			var g := Vector3.ZERO; for i: int in c: g += V[i] * 0.25
			for i: int in c: V[i] = g + (V[i] - g) * 1.36
			J.append_array(I.slice(j, j + 6))
		j += 6
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_INDEX] = J; var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return [r, q]
static var om_sh: Shader
var pr := {} # tuile en cours de fabrication : on la finit en plusieurs images pour ne pas saccader
func _chunk(k: Vector2i, tout := true) -> bool:
	var t0 := Time.get_ticks_usec(); if pr.is_empty(): pr = _tri(k)
	var L: Array = pr.L; var by: Dictionary = pr.by; var bx := k.x * 128.0 - 6144.0; var bz := k.y * 128.0 - 6144.0
	while not pr.g.is_empty(): # rochers : couleur blanche, puis couche de sol (roche, grès, lave, galets)
		if not tout and Time.get_ticks_usec() - t0 > 700: return false
		var g: int = pr.g.pop_back()
		var I: Array = by[g]; var sp := g >> 4; var ro := sp >= 16; var st := 20 if ro else 12; var buf := PackedFloat32Array(); buf.resize(I.size() * st); buf.fill(1.0 if ro else 0.0); var o := 0; var lo := 1e9; var hi := -1e9; var x0 := bx + (g & 3) * 32.0; var z0 := bz + ((g >> 2) & 3) * 32.0
		for q: int in I:
			var s := rec[q + 7] / 50.0; var y := rec.decode_u16(q + 2) / 65535.0 * 1600.0 - 310.0; var w := rec[q + 8] / 255.0 * TAU; var c := cos(w) * s; var n := sin(w) * s; buf[o] = c; buf[o + 2] = n; buf[o + 3] = rec.decode_u16(q) * 0.1875 - 6144.0; buf[o + 5] = s; buf[o + 7] = y; buf[o + 8] = -n; buf[o + 10] = c; buf[o + 11] = rec.decode_u16(q + 4) * 0.1875 - 6144.0; if not ro: var hz := rec[q + 8] / 255.0; var pe := fposmod(hz * 13.0, 1.0); var am := (0.17 + 0.10 * fposmod(hz * 29.0, 1.0) if pe > 0.92 else 0.02 + 0.06 * pe) * (1.7 if SP[sp].begins_with("palm") else 1.0); var sens := fposmod(hz * 47.0, 1.0) * TAU; buf[o + 1] = s * am * cos(sens); buf[o + 5] = s * (0.88 + 0.28 * fposmod(hz * 7.0, 1.0)); buf[o + 9] = s * am * sin(sens) # chacun a son port : élancé, trapu, penché
			if ro: var t := roche(Vector3(buf[o + 3], y, buf[o + 11]), s, w); buf[o] = t.basis.x.x; buf[o + 1] = t.basis.y.x; buf[o + 2] = t.basis.z.x; buf[o + 3] = t.origin.x; buf[o + 4] = t.basis.x.y; buf[o + 5] = t.basis.y.y; buf[o + 6] = t.basis.z.y; buf[o + 7] = t.origin.y; buf[o + 8] = t.basis.x.z; buf[o + 9] = t.basis.y.z; buf[o + 10] = t.basis.z.z; buf[o + 11] = t.origin.z; buf[o + 16] = rec[q + 9]
			o += st; lo = minf(lo, y); hi = maxf(hi, y)
		if not World.hq: L.append([sp, x0, z0, buf, lo, hi]); continue
		var mm: Array = []
		for l in 2:
			var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = ro; m.use_custom_data = ro; m.mesh = meshes[sp][l]; m.instance_count = I.size(); m.buffer = buf; var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = mats[sp][l]; mi.custom_aabb = AABB(Vector3(x0 - 13, lo - 3, z0 - 13), Vector3(58, hi - lo + 52, 58)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(mi); L.append([mi, x0, z0, mats[sp][l].get_shader_parameter("lod").w])
			if l == 1: var mo: MultiMeshInstance3D = mi.duplicate(); var m2 := MultiMesh.new(); m2.transform_format = MultiMesh.TRANSFORM_3D; m2.use_colors = ro; m2.use_custom_data = ro; m2.mesh = om[sp][0]; m2.instance_count = I.size(); m2.buffer = buf; mo.multimesh = m2; mo.material_override = om[sp][1]; mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(mo); L.append([mo, x0, z0, 67.0])
	near[k] = L; pr = {}; return true
func _tri(k: Vector2i) -> Dictionary: ## range les plantes d'une tuile par espèce et par carré de 32 m
	var a := off[_key(k.x, k.y)]; var b := off[_key(k.x, k.y) + 1]; var by := {}
	for i in range(a, b):
		var q := i * 12; var sp := int(rec[q + 6]); var sx := (int(rec.decode_u16(q) * 0.1875) >> 5) & 3; var sz := (int(rec.decode_u16(q + 4) * 0.1875) >> 5) & 3; var g := sp * 16 + sz * 4 + sx
		if by.has(g): by[g].append(q)
		else: by[g] = [q]
	return {k = k, by = by, g = by.keys(), L = []}

var cq: Array[int] = [] # couches d'herbe à remettre à jour, une par image
func update(c: Vector3, all := false) -> void:
	if not all and not cq.is_empty(): _update_cover(c, [cover[cq.pop_front()]])
	if c.distance_squared_to(last) > 6.0 or all:
		last = c; _ombres_loin(c); if all: _update_cover(c); cq.clear()
		else: for i in cover.size(): if not cq.has(i): cq.append(i)
		if not World.hq: _garde(c)
		var R := 262.0; var ci := int((c.x + 6144.0) / 128.0); var cj := int((c.z + 6144.0) / 128.0); queue.clear()
		for j in range(maxi(cj - 3, 0), mini(cj + 4, 64)): for i in range(maxi(ci - 3, 0), mini(ci + 4, 64)):
			if _cd(Vector2i(i, j), c) < R and not near.has(Vector2i(i, j)): queue.append(Vector2i(i, j))
		queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _cd(a, c) < _cd(b, c))
		for k: Vector2i in near.keys():
			var d := _cd(k, c)
			if d > R + 90.0:
				if World.hq: for e: Array in near[k]: e[0].queue_free()
				near.erase(k)
			elif World.hq:
				for e: Array in near[k]:
					var dd := Vector2(maxf(maxf(e[1] - c.x, c.x - e[1] - 32.0), 0.0), maxf(maxf(e[2] - c.z, c.z - e[2] - 32.0), 0.0)).length(); e[0].visible = dd < e[3] + 3.0
	var n := 999 if all else 1
	while n > 0 and not (queue.is_empty() and pr.is_empty()):
		var k: Vector2i = pr.k if not pr.is_empty() else queue.pop_front(); n -= 1
		if not near.has(k): if not _chunk(k, all): break
		refaire = true; last.x += 1e6 if queue.is_empty() else 0.0
	if not World.hq and (refaire or Vue.neuf or all): refaire = false; _groupes(c)
var refaire := true
func _cd(k: Vector2i, c: Vector3) -> float:
	var x := k.x * 128.0 - 6144.0; var z := k.y * 128.0 - 6144.0; return Vector2(maxf(maxf(x - c.x, c.x - x - 128.0), 0.0), maxf(maxf(z - c.z, c.z - z - 128.0), 0.0)).length()

static func tree_mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/tree.gdshader"); for k: String in ["leaf_a", "leaf_n"]: m.set_shader_parameter(k, Donnees.tex("res://assets/textures/foliage_%s.png" % k[5]))
	for k: String in ["bark_a", "bark_n"]: m.set_shader_parameter(k, Donnees.tex("res://assets/textures/%s.png" % k))
	m.set_shader_parameter("caduc", 1.0 if n in ["oak", "oakb", "birch", "maple", "mapleb"] else 0.0)
	var t: Array = TINT.get(n, [Color(0.95, 0.97, 0.92), Color(1.08, 1.05, 0.95)]); m.set_shader_parameter("tint_a", Vector3(t[0].r, t[0].g, t[0].b)); m.set_shader_parameter("tint_b", Vector3(t[1].r, t[1].g, t[1].b)); m.set_shader_parameter("bark_id", float(BARK.get(n, 0))); m.set_shader_parameter("snowy", 1.0 if n.begins_with("spruce") else 0.0); m.set_shader_parameter("cerisier", 1.0 if n.begins_with("maple") or n.begins_with("birch") else 0.0); var ve: Vector2 = VENT.get(n, Vector2.ONE); m.set_shader_parameter("sway", ve.x); m.set_shader_parameter("frem", ve.y); return m
