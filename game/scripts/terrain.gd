class_name Terrain extends Node3D
## Terrain CDLOD : quadtree de tuiles 64 m → 8 km, transitions continues dans le shader.
var grid := 32
var lodk := 3.0
var mat: ShaderMaterial
var mesh: ArrayMesh
var live := {}
var pool: Array[RID] = []
var want := {}
var last := Vector3(1e9, 0, 0)
var cam := Vector3.ZERO
var off := PackedInt32Array()

func _ready() -> void:
	if not World.hq: grid = 16
	var n := 192; var o := 0
	while n >= 3: off.append(o); o += n * n * 2; n >>= 1
	mesh = patch(grid, true)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("grid", float(grid)); mat.set_shader_parameter("lodk", lodk)
	mat.set_shader_parameter("g_alb", Donnees.tex("res://assets/textures/ground_albedo.png")); mat.set_shader_parameter("g_nrm", Donnees.tex("res://assets/textures/ground_normal.png"))
	var rv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/river.json")); var pc: Array = rv.p[int(rv.pool)]; var pl: Array = rv.p[int(rv.lip)]; mat.set_shader_parameter("chute", Vector4((pc[0] + pl[0]) * 0.5, pc[1], (pc[2] * 2.0 + pl[2]) / 3.0, 120.0))
	for k: String in ["splat0", "splat1", "macro"]: mat.set_shader_parameter(k, World.tex[k])
	mesh.surface_set_material(0, mat)
	if not World.hq: # téléphone : tuiles proches (avec ombres) et lointaines, un seul dessin chacune
		mat.render_priority = 2; mtr = mat.duplicate(); var s := Shader.new(); s.code = "#define TROUS\n" + mat.shader.code; mtr.shader = s # seules les tuiles des bouches de tunnel découpent des pixels, ce qui coûte cher
		for i in 3: var l := Vue.lot(self, mesh, mat if i < 2 else mtr); l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if i == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; lots.append(l)
	trous = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/holes.json"))
	for h: Array in trous: bouches.append(Rect2(Vector2(h[0], h[1]), Vector2.ZERO).expand(Vector2(h[0] + h[2] * h[9], h[1] + h[3] * h[9])).grow(h[6] + 3.0 + absf(h[8]) * h[9] * h[9]))
	_percer(Vector3.ZERO)
var trous: Array = [] # bouches de tunnel : x, z, axe, altitude, pente, demi-largeur, hauteur, courbure, longueur
var _pres: Array = [] # numéros des bouches données au shader
func _percer(c: Vector3) -> void: # le shader ne perce que les bouches les plus proches de la caméra
	var o := range(trous.size()); o.sort_custom(func(a: int, b: int) -> bool: return Vector2(trous[a][0] - c.x, trous[a][1] - c.z).length_squared() < Vector2(trous[b][0] - c.x, trous[b][1] - c.z).length_squared()); o.resize(4 if World.hq else 2)
	if o == _pres: return
	_pres = o; var a := []; var y := []; var l := []
	for i in 4: var h: Array = trous[o[mini(i, o.size() - 1)]]; a.append(Vector4(h[0], h[1], h[2], h[3])); y.append(Vector4(h[4], h[5], h[6], h[8])); l.append(Vector2(h[7], h[9]))
	for m: ShaderMaterial in [mat, mtr]: if m: m.set_shader_parameter("holes", a); m.set_shader_parameter("hole_y", y); m.set_shader_parameter("hole_l", l)

static func patch(g: int, jupe := false) -> ArrayMesh: # jupe : bande verticale sous les quatre bords (y = 1), que le shader descend pour fermer les fentes entre tuiles de précisions différentes
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	for j in g + 1: for i in g + 1: v.append(Vector3(float(i) / g, 0, float(j) / g)); nn.append(Vector3.UP)
	for j in g: for i in g:
		var a := j * (g + 1) + i; var b := a + 1; var c := a + g + 1; var d := c + 1
		if (i + j) & 1: ix.append_array([a, b, c, b, d, c])
		else: ix.append_array([a, b, d, a, d, c])
	if jupe:
		for e in 4: for i in g + 1: var t := float(i) / g; v.append([Vector3(1.0 - t, 1, 0), Vector3(t, 1, 1), Vector3(0, 1, t), Vector3(1, 1, 1.0 - t)][e]); nn.append(Vector3.UP)
		for e in 4: for i in g:
			var a: int = [g - i, g * (g + 1) + i, i * (g + 1), (g - i) * (g + 1) + g][e]; var b: int = [g - i - 1, g * (g + 1) + i + 1, (i + 1) * (g + 1), (g - i - 1) * (g + 1) + g][e]; var c := (g + 1) * (g + 1) + e * (g + 1) + i
			ix.append_array([a, b, c + 1, a, c + 1, c])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m

var lots: Array[MultiMeshInstance3D] = []; var mtr: ShaderMaterial; var bouches: Array[Rect2] = [] # emprise au sol des bouches de tunnel
func _lots(c: Vector3) -> void:
	var b := PackedFloat32Array(); var l := PackedFloat32Array(); var tr := PackedFloat32Array()
	for k: int in want:
		var lv := k >> 16; var ix := (k >> 8) & 255; var iz := k & 255; var s := 64.0 * (1 << lv); var o := off[lv] + (iz * (192 >> lv) + ix) * 2; var x := ix * s - 6144.0; var z := iz * s - 6144.0; var lo := World.minmax[o]; var hi := World.minmax[o + 1]; var m := Vector3(x + s * 0.5, (lo + hi) * 0.5, z + s * 0.5)
		if not Vue.voit(m, Vector2(s * 0.71, (hi - lo) * 0.5).length()) and (lv > 1 or Vector2(m.x - c.x, m.z - c.z).length() > 190.0): continue
		var t := PackedFloat32Array([s, 0.0, 0.0, x, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, s, z])
		if lv == 0 and Vector3(maxf(maxf(x - cam.x, cam.x - x - s), 0.0), maxf(maxf(lo - cam.y, cam.y - hi), 0.0), maxf(maxf(z - cam.z, cam.z - z - s), 0.0)).length() < 32.0 * lodk: # à moins de 96 m : quatre tuiles de 32 m, un point tous les 2 m comme sur PC, pour que le sol ne recouvre pas les bords de route
			t.clear(); for i in 4: var x2 := x + 32.0 * (i & 1); var z2 := z + 32.0 * (i >> 1); if Vue.voit(Vector3(x2 + 16.0, (lo + hi) * 0.5, z2 + 16.0), Vector2(22.7, (hi - lo) * 0.5).length()) or Vector2(x2 + 16.0 - c.x, z2 + 16.0 - c.z).length() < 100.0: t.append_array([32.0, 0.0, 0.0, x2, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 32.0, z2])
		var R := Rect2(x, z, s, s)
		if R.intersects(bouches[_pres[0]]) or R.intersects(bouches[_pres[1]]): tr.append_array(t)
		elif lv < 2: b.append_array(t)
		else: l.append_array(t)
	Vue.remplir(lots[2], tr, 12, AABB(Vector3(-6144, -400, -6144), Vector3(12288, 1900, 12288))); Vue.remplir(lots[0], b, 12, AABB(c - Vector3(700, 1600, 700), Vector3(1400, 3200, 1400))); Vue.remplir(lots[1], l, 12, AABB(Vector3(-6144, -400, -6144), Vector3(12288, 1900, 12288)))
func update(c: Vector3, force := false) -> void:
	var bouge := force or c.distance_squared_to(last) >= 36.0
	if bouge: last = c; cam = c; want.clear(); _percer(c); for i in 9: _sel(6, i % 3, i / 3) # neuf grandes tuiles de 4 km
	if not World.hq:
		if bouge or Vue.neuf: _lots(c)
		return
	if not bouge: return
	for k: int in live.keys():
		if not want.has(k): var r: RID = live[k]; RenderingServer.instance_set_visible(r, false); pool.append(r); live.erase(k)
	for k: int in want:
		if live.has(k): continue
		var r: RID
		if pool.is_empty(): r = RenderingServer.instance_create2(mesh.get_rid(), get_world_3d().scenario)
		else: r = pool.pop_back(); RenderingServer.instance_set_visible(r, true)
		var lv := k >> 16; var ix := (k >> 8) & 255; var iz := k & 255; var s := 64.0 * (1 << lv); var o := off[lv] + (iz * (192 >> lv) + ix) * 2
		RenderingServer.instance_set_transform(r, Transform3D(Basis.from_scale(Vector3(s, 1, s)), Vector3(ix * s - 6144.0, 0, iz * s - 6144.0)))
		RenderingServer.instance_set_custom_aabb(r, AABB(Vector3(0, minmax_lo(o), 0), Vector3(1, World.minmax[o + 1] - minmax_lo(o), 1))); live[k] = r

func minmax_lo(o: int) -> float: return World.minmax[o]

func _sel(lv: int, ix: int, iz: int) -> void:
	var s := 64.0 * (1 << lv)
	if lv > 0:
		var x := ix * s - 6144.0; var z := iz * s - 6144.0; var o := off[lv] + (iz * (192 >> lv) + ix) * 2
		var dx := maxf(maxf(x - cam.x, cam.x - x - s), 0.0); var dz := maxf(maxf(z - cam.z, cam.z - z - s), 0.0); var dy := maxf(maxf(World.minmax[o] - cam.y, cam.y - World.minmax[o + 1]), 0.0); var r := s * 0.5 * lodk
		if dx * dx + dy * dy + dz * dz < r * r:
			_sel(lv - 1, ix * 2, iz * 2); _sel(lv - 1, ix * 2 + 1, iz * 2); _sel(lv - 1, ix * 2, iz * 2 + 1); _sel(lv - 1, ix * 2 + 1, iz * 2 + 1); return
	want[(lv << 16) | (ix << 8) | iz] = true

func _exit_tree() -> void:
	for r: RID in live.values() + pool: RenderingServer.free_rid(r)
