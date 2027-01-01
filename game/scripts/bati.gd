class_name Bati extends Node3D
## Charge et affiche les paquets .vpak (routes, ouvrages, ville, monuments, décors) par cellules, et fournit leurs collisions.
const VIEW := [40000.0, 950.0, 400.0, 0.0]
var E := [] # [couche, x, z, taille, nv, ni, position, bas, haut, fichier]
var raw: Array[PackedByteArray] = []
var comp: Array[bool] = [] # paquet compressé cellule par cellule ?
func _bloc(e: Array, n: int) -> PackedByteArray: ## octets d'une cellule
	var b := raw[e[9]]; var o: int = e[6]; if not comp[e[9]]: return b.slice(o, o + n)
	return b.slice(o + 8, o + 8 + b.decode_u32(o + 4)).decompress(b.decode_u32(o), FileAccess.COMPRESSION_ZSTD)
var live := {}
var queue: Array[int] = []
var mat: ShaderMaterial
var last := Vector3(1e9, 0, 0)
var coll := {} # Vector2i → indices des morceaux de collision
var scale_view := 1.0

func _ready() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/bati.gdshader"); mat.set_shader_parameter("g_alb", Donnees.tex("res://assets/textures/ground_albedo.png")); mat.set_shader_parameter("g_nrm", Donnees.tex("res://assets/textures/ground_normal.png")); mat.set_shader_parameter("signs", Donnees.tex("res://assets/textures/signs.png")); mat.set_shader_parameter("r_alb", Donnees.tex("res://assets/textures/route_a.png")); mat.set_shader_parameter("r_nrm", Donnees.tex("res://assets/textures/route_n.png")); scale_view = 1.0 if World.hq else 0.42
	var ft := "res://assets/m/tel.vpz"
	if not World.hq and FileAccess.file_exists(ft): open(FileAccess.get_file_as_bytes(ft), true); _secteurs(); _mer(); return
	for f: String in ["infra", "voies", "ville", "monuments", "decors", "v3", "v3n", "vie", "vie2", "vie3", "vie4", "voies2", "val", "cendre", "sel", "celadon", "delta", "landes", "cite", "stade", "haltes", "neige", "cimes", "alpes", "volcan", "hanami", "secrets", "grands", "attraits", "bouts"]: var q := Donnees.paquet(f); if FileAccess.file_exists(q): open(FileAccess.get_file_as_bytes(q), q.ends_with(".vpz"))
	_mer()
# --- mer profonde : paquet à part, affiché seulement quand la caméra est dans l’eau ou juste au-dessus ---
var m0 := 0 # premier morceau de ce paquet
var qm: Array[int] = []
var lastm := Vector3(1e9, 0, 0)
func _mer() -> void:
	m0 = E.size(); var q := Donnees.paquet("v3o"); if FileAccess.file_exists(q): open(FileAccess.get_file_as_bytes(q), q.ends_with(".vpz"))
func _maj_mer(c: Vector3) -> void:
	lastm = c; qm.clear(); var D := {}; var pres := c.y < 14.0
	for i in range(m0, E.size()):
		var e: Array = E[i]
		if e[0] == 3: continue
		var d := _d(e, c) if pres else 1e9; var v: float = ([620.0, 330.0, 140.0] if World.hq else [330.0, 170.0, 70.0])[e[0]]
		if live.has(i): if d > v * 1.15: live[i].queue_free(); live.erase(i)
		if d < v and not live.has(i): qm.append(i); D[i] = d
	qm.sort_custom(func(a: int, b: int) -> bool: return D[a] < D[b])
# --- téléphone : secteurs de 1024 m, en version simplifiée au loin et détaillée (cellules de 512 m) de près ---
var sect := {} # secteur → [indice lointain, indices proches, proche demandé, proche affiché]
var grille := {} # case de 256 m → indices des couches fines
func _secteurs() -> void:
	for i in E.size():
		var e: Array = E[i]
		if e[0] == 0 or e[0] == 4:
			var k := Vector2i(floori((e[1] + 6144.5) / 1024.0), floori((e[2] + 6144.5) / 1024.0)); if not sect.has(k): sect[k] = [-1, [], false, false]
			if e[0] == 4: sect[k][0] = i; _build(i)
			else: sect[k][1].append(i)
		elif e[0] != 3:
			var g := Vector2i(floori(e[1] / 256.0), floori(e[2] / 256.0)); if not grille.has(g): grille[g] = []
			(grille[g] as Array).append(i)
func _maj_tel(c: Vector3, all: bool) -> void:
	if c.distance_squared_to(last) > 400.0 or all:
		last = c; queue.clear(); var D := {}
		for k: Vector2i in sect:
			var q: Array = sect[k]; var x := k.x * 1024.0 - 6144.0; var z := k.y * 1024.0 - 6144.0; var d := Vector2(maxf(maxf(x - c.x, c.x - x - 1024.0), 0.0), maxf(maxf(z - c.z, c.z - z - 1024.0), 0.0)).length()
			if d < 620.0: q[2] = true
			elif d > 720.0 and q[2]:
				q[2] = false; q[3] = false; if q[0] >= 0: live[q[0]].visible = true
				for i: int in q[1]: if live.has(i): live[i].queue_free(); live.erase(i)
			if q[2]: for i: int in q[1]:
				var dp := _d(E[i], c)
				if live.has(i): live[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if dp < 190.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				else: queue.append(i); D[i] = dp
		for i: int in live.keys(): if (E[i][0] == 1 or E[i][0] == 2) and _d(E[i], c) > VIEW[E[i][0]] * scale_view * 1.15: live[i].queue_free(); live.erase(i)
		var ci := floori(c.x / 256.0); var cj := floori(c.z / 256.0)
		for j in range(cj - 2, cj + 3): for a in range(ci - 2, ci + 3): for i: int in grille.get(Vector2i(a, j), []):
			if not live.has(i): var d := _d(E[i], c); if d < VIEW[E[i][0]] * scale_view: queue.append(i); D[i] = d
		queue.sort_custom(func(a: int, b: int) -> bool: return D[a] < D[b])
	var t := Time.get_ticks_usec(); var fait := false
	while not queue.is_empty() and (all or not fait or Time.get_ticks_usec() - t < 2000): _build(queue.pop_front()); fait = true
	if fait or all: # la version détaillée ne remplace l'autre qu'une fois complète
		for k: Vector2i in sect:
			var q: Array = sect[k]; if not q[2] or q[3] or not (q[1] as Array).all(func(i: int) -> bool: return live.has(i)): continue
			q[3] = true; for i: int in q[1]: live[i].visible = true
			if q[0] >= 0: live[q[0]].visible = false
func open(b: PackedByteArray, z := false) -> void:
	var k := raw.size(); raw.append(b); comp.append(z)
	for i in b.decode_u32(4):
		var o := 8 + i * 36; var sz := float(b.decode_u32(o + 32)); var id := b.decode_u32(o); var cx := b.decode_s32(o + 4); var cz := b.decode_s32(o + 8); if id == 3: var key := Vector2i(cx, cz); coll[key] = coll.get(key, []) + [E.size()]
		E.append([id, cx * sz - 6144.0, cz * sz - 6144.0, sz, b.decode_u32(o + 12), b.decode_u32(o + 16), b.decode_u32(o + 20), b.decode_float(o + 24), b.decode_float(o + 28), k])
func faces(key: Vector2i) -> PackedVector3Array: ## triangles de collision d'une cellule de 128 m
	var r := PackedVector3Array()
	for i: int in coll.get(key, []): var e: Array = E[i]; r.append_array(_bloc(e, e[4] * 12).to_vector3_array())
	return r
func _build(i: int) -> void:
	var e: Array = E[i]; var nv: int = e[4]; var b := _bloc(e, nv * 40 + int(e[5]) * 4); var o := 0; var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; a[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + nv * 4); o += nv * 4; a[Mesh.ARRAY_CUSTOM1] = b.slice(o, o + nv * 4); o += nv * 4; a[Mesh.ARRAY_INDEX] = b.slice(o, o + e[5] * 4).to_int32_array()
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; if e[0] == 1 or e[0] == 2: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if World.hq and _d(e, last) < (110.0 if e[0] == 2 else 380.0) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not sect.is_empty() and i < m0 and (e[0] == 0 or e[0] == 4): mi.visible = e[0] == 4; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[0] == 0 and _d(e, last) < 190.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); live[i] = mi
static var parts := {}
static func part(n: String) -> ArrayMesh: ## pièce isolée centrée sur l'origine (rotor, nacelle, ballon…)
	if parts.has(n): return parts[n]
	var b := Donnees.lire("res://assets/world/%s.vpak" % n); var m := ArrayMesh.new()
	for i in b.decode_u32(4):
		var q := 8 + i * 36; var nv := b.decode_u32(q + 12); var ni := b.decode_u32(q + 16); var o := b.decode_u32(q + 20); var a := []; a.resize(Mesh.ARRAY_MAX)
		if b.decode_u32(q) == 3 or ni == 0: continue
		a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; a[Mesh.ARRAY_CUSTOM0] = b.slice(o, o + nv * 4); o += nv * 4; a[Mesh.ARRAY_CUSTOM1] = b.slice(o, o + nv * 4); o += nv * 4; a[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	parts[n] = m; return m
func _d(e: Array, c: Vector3) -> float: return Vector3(maxf(maxf(e[1] - c.x, c.x - e[1] - e[3]), 0.0), maxf(maxf(e[7] - c.y, c.y - e[8]), 0.0), maxf(maxf(e[2] - c.z, c.z - e[2] - e[3]), 0.0)).length()
func update(c: Vector3, all := false) -> void:
	if c.distance_squared_to(lastm) > 100.0 or all: _maj_mer(c)
	var tm := Time.get_ticks_usec()
	while not qm.is_empty() and (all or Time.get_ticks_usec() - tm < 1500): _build(qm.pop_front())
	if not sect.is_empty(): _maj_tel(c, all); return
	if c.distance_squared_to(last) > 400.0 or all:
		last = c; queue.clear(); var D := {}
		for i in m0:
			var e: Array = E[i]
			if e[0] == 3: continue
			var d := _d(e, c); var v: float = VIEW[e[0]] * (scale_view if e[0] > 0 else 1.0)
			if live.has(i): if d > v * 1.15: live[i].queue_free(); live.erase(i)
			if live.has(i) and e[0] > 0 and World.hq: live[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < (110.0 if e[0] == 2 else 380.0) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if d < v and not live.has(i): queue.append(i); D[i] = d
		queue.sort_custom(func(a: int, b: int) -> bool: return D[a] < D[b])
	var t := Time.get_ticks_usec()
	while not queue.is_empty() and (all or Time.get_ticks_usec() - t < 2500): _build(queue.pop_front())
