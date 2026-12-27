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
	var n := 128; var o := 0
	while n >= 1: off.append(o); o += n * n * 2; n >>= 1
	mesh = patch(grid)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("grid", float(grid)); mat.set_shader_parameter("lodk", lodk)
	mat.set_shader_parameter("g_alb", Donnees.tex("res://assets/textures/ground_albedo.png")); mat.set_shader_parameter("g_nrm", Donnees.tex("res://assets/textures/ground_normal.png"))
	for k: String in ["splat0", "splat1", "macro"]: mat.set_shader_parameter(k, World.tex[k])
	mesh.surface_set_material(0, mat)
	if not World.hq: # téléphone : tuiles proches (avec ombres) et lointaines, un seul dessin chacune
		for i in 2: var l := Vue.lot(self, mesh, mat); l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lots.append(l)
	var hj: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/holes.json")); mat.set_shader_parameter("holes", [Vector4(hj[0][0], hj[0][1], hj[0][2], hj[0][3]), Vector4(hj[1][0], hj[1][1], hj[1][2], hj[1][3])]); mat.set_shader_parameter("hole_y", Vector4(hj[0][4], hj[1][4], hj[0][5], hj[1][5]))

static func patch(g: int) -> ArrayMesh:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	for j in g + 1: for i in g + 1: v.append(Vector3(float(i) / g, 0, float(j) / g)); nn.append(Vector3.UP)
	for j in g: for i in g:
		var a := j * (g + 1) + i; var b := a + 1; var c := a + g + 1; var d := c + 1
		if (i + j) & 1: ix.append_array([a, b, c, b, d, c])
		else: ix.append_array([a, b, d, a, d, c])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m

var lots: Array[MultiMeshInstance3D] = []
func _lots(c: Vector3) -> void:
	var b := PackedFloat32Array(); var l := PackedFloat32Array()
	for k: int in want:
		var lv := k >> 16; var ix := (k >> 8) & 255; var iz := k & 255; var s := 64.0 * (1 << lv); var o := off[lv] + (iz * (128 >> lv) + ix) * 2; var x := ix * s - 4096.0; var z := iz * s - 4096.0; var lo := World.minmax[o]; var hi := World.minmax[o + 1]; var m := Vector3(x + s * 0.5, (lo + hi) * 0.5, z + s * 0.5)
		if not Vue.voit(m, Vector2(s * 0.71, (hi - lo) * 0.5).length()) and (lv > 1 or Vector2(m.x - c.x, m.z - c.z).length() > 190.0): continue
		var t := PackedFloat32Array([s, 0.0, 0.0, x, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, s, z])
		if lv < 2: b.append_array(t)
		else: l.append_array(t)
	Vue.remplir(lots[0], b, 12, AABB(c - Vector3(700, 1600, 700), Vector3(1400, 3200, 1400))); Vue.remplir(lots[1], l, 12, AABB(Vector3(-4096, -200, -4096), Vector3(8192, 1700, 8192)))
func update(c: Vector3, force := false) -> void:
	var bouge := force or c.distance_squared_to(last) >= 36.0
	if bouge: last = c; cam = c; want.clear(); _sel(7, 0, 0)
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
		var lv := k >> 16; var ix := (k >> 8) & 255; var iz := k & 255; var s := 64.0 * (1 << lv); var o := off[lv] + (iz * (128 >> lv) + ix) * 2
		RenderingServer.instance_set_transform(r, Transform3D(Basis.from_scale(Vector3(s, 1, s)), Vector3(ix * s - 4096.0, 0, iz * s - 4096.0)))
		RenderingServer.instance_set_custom_aabb(r, AABB(Vector3(0, minmax_lo(o), 0), Vector3(1, World.minmax[o + 1] - minmax_lo(o), 1))); live[k] = r

func minmax_lo(o: int) -> float: return World.minmax[o]

func _sel(lv: int, ix: int, iz: int) -> void:
	var s := 64.0 * (1 << lv)
	if lv > 0:
		var x := ix * s - 4096.0; var z := iz * s - 4096.0; var o := off[lv] + (iz * (128 >> lv) + ix) * 2
		var dx := maxf(maxf(x - cam.x, cam.x - x - s), 0.0); var dz := maxf(maxf(z - cam.z, cam.z - z - s), 0.0); var dy := maxf(maxf(World.minmax[o] - cam.y, cam.y - World.minmax[o + 1]), 0.0); var r := s * 0.5 * lodk
		if dx * dx + dy * dy + dz * dz < r * r:
			_sel(lv - 1, ix * 2, iz * 2); _sel(lv - 1, ix * 2 + 1, iz * 2); _sel(lv - 1, ix * 2, iz * 2 + 1); _sel(lv - 1, ix * 2 + 1, iz * 2 + 1); return
	want[(lv << 16) | (ix << 8) | iz] = true

func _exit_tree() -> void:
	for r: RID in live.values() + pool: RenderingServer.free_rid(r)
