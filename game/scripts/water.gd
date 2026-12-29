class_name Water extends Node3D
## Océan (tuiles CDLOD + houle), lac, rivière, cascade et reflets plans.
const WV := [[0.92, 0.39, 61.0, 0.42], [0.66, 0.75, 37.0, 0.26], [0.98, -0.19, 23.0, 0.16], [0.31, 0.95, 14.6, 0.095], [0.77, -0.64, 9.3, 0.058], [-0.35, 0.94, 6.1, 0.034]]
var ocean: ShaderMaterial
var lakem: ShaderMaterial
var riverm: ShaderMaterial
var fallm: ShaderMaterial
var mesh: ArrayMesh
var live := {}
var pool: Array[RID] = []
var want := {}
var cam := Vector3.ZERO
var last := Vector3(1e9, 0, 0)
var grid := 32
var vp: SubViewport
var mcam: Camera3D
var swell := 1.0
var time := 0.0
var mirror_scale := 0.5
var route := 0.0 # miroir utilisé par la route mouillée plutôt que par l'eau
var route_y := 0.0
var vue_t := 0.0 # dernier instant où de l'eau était visible
var vue_p := 0.0
func _eau_visible(m: Camera3D) -> bool: ## quelques points d'eau devant la caméra, non cachés par un bâtiment proche
	var o := m.global_position; if o.y > 60.0 or World.height(o.x, o.z) < 1.0: return true
	var f := -m.global_basis.z; var a0 := atan2(f.z, f.x); var es := get_world_3d().direct_space_state
	for i in 9:
		var a := a0 + (i - 4) * 0.165; var d := Vector2(cos(a), sin(a))
		for r: float in [14.0, 40.0, 90.0, 180.0, 340.0, 620.0, 1100.0, 1900.0]:
			var x := o.x + d.x * r; var z := o.z + d.y * r; if absf(x) > 4090.0 or absf(z) > 4090.0 or World.height(x, z) < -0.2 or World.in_lake(x, z):
				var y := World.LAKE_Y if World.in_lake(x, z) else 0.0; if o.y < y: return true
				if es.intersect_ray(PhysicsRayQueryParameters3D.create(o, Vector3(x, y + 1.0, z), 1)).is_empty(): return true
				break
	return false

func _mat(level: float, amp: float, flow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("wtex", Donnees.tex("res://assets/world/water.png")); m.set_shader_parameter("level", level); m.set_shader_parameter("amp", amp); m.set_shader_parameter("flow", flow); m.set_shader_parameter("grid", float(grid))
	if not World.hq: Voute.eaux.append(m)
	return m

func _ready() -> void:
	if not World.hq: grid = 16
	ocean = _mat(0.0, 1.0); mesh = Terrain.patch(grid); mesh.surface_set_material(0, ocean)
	if not World.hq: lot = Vue.lot(self, mesh, ocean); lot.layers = 2; lot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lot.sorting_offset = -4000.0 # dessiné avant les autres transparences
	lakem = _mat(World.LAKE_Y, 0.16); lakem.set_shader_parameter("absorb", Vector3(0.40, 0.15, 0.13)); lakem.set_shader_parameter("scat", Vector3(0.0045, 0.0165, 0.0170)); _lake(); _river()
	if World.hq:
		vp = SubViewport.new(); vp.use_hdr_2d = true; vp.size = Vector2i(640, 360); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.positional_shadow_atlas_size = 0; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.mesh_lod_threshold = 4.0; add_child(vp)
		mcam = Camera3D.new(); mcam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mcam.cull_mask = (1 << 0) | (1 << 19); vp.add_child(mcam)
		for m: ShaderMaterial in [ocean, lakem]: m.set_shader_parameter("mirror", vp.get_texture())

func setup_env(e: Environment) -> void:
	if not mcam: return
	var n: Environment = e.duplicate(); n.tonemap_mode = Environment.TONE_MAPPER_LINEAR; n.tonemap_exposure = 1.0; n.glow_enabled = false; n.ssao_enabled = false; n.ssil_enabled = false; n.volumetric_fog_enabled = false; n.adjustment_enabled = false; mcam.environment = n

var od := PackedVector4Array(); var oi := 0; var ot := -99.0; var on_ := false
func onde(p: Vector3, f: float) -> void: ## un anneau part de ce point (x, z, instant, force) et déforme les reflets
	var n := 24 if World.hq else 10; if od.size() == 0: od.resize(24); for i in 24: od[i] = Vector4(0, 0, -99, 0)
	od[oi] = Vector4(p.x, p.z, time, f); oi = (oi + 1) % n; ot = time; on_ = true
	for m: ShaderMaterial in [ocean, lakem]: m.set_shader_parameter("ondes", od); m.set_shader_parameter("n_ondes", n)
func nageur(p: Vector3, o: bool) -> void: for m: ShaderMaterial in [ocean, lakem]: m.set_shader_parameter("nageur", Vector3(p.x, p.z, float(o)))
func _lake() -> void:
	var v := {} # maillage par blocs de 256 m
	for j in 512: for i in 512:
		if World.lake[j * 512 + i]:
			var k := Vector2i(i >> 4, j >> 4) if World.hq else Vector2i.ZERO
			if not v.has(k): v[k] = []
			v[k].append(Vector2i(i, j))
	for k: Vector2i in v:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c: Vector2i in v[k]:
			var x := c.x * 16.0 - 4096.0; var z := c.y * 16.0 - 4096.0; st.set_normal(Vector3.UP)
			for q: Vector2 in [Vector2(0, 0), Vector2(16, 0), Vector2(16, 16), Vector2(0, 0), Vector2(16, 16), Vector2(0, 16)]: st.add_vertex(Vector3(x + q.x, World.LAKE_Y, z + q.y))
		st.index(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = lakem; mi.layers = 2; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _river() -> void:
	riverm = _mat(0.0, 0.0, 1.0); riverm.set_shader_parameter("absorb", Vector3(0.52, 0.30, 0.34)); riverm.set_shader_parameter("scat", Vector3(0.0085, 0.0150, 0.0095)); fallm = ShaderMaterial.new(); fallm.shader = load("res://shaders/fall.gdshader"); fallm.set_shader_parameter("wtex", Donnees.tex("res://assets/world/water.png"))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/river.json")); var P: Array = d.p; var lip: int = d.lip; var pool0: int = d.pool
	var end := pool0 # au niveau de la mer, l'océan prend le relais
	while end < P.size() - 1 and float(P[end][1]) > 0.35: end += 1
	P = P.slice(0, mini(end + 7, P.size())); for i in range(mini(end, P.size()), P.size()): P[i][1] = 0.3 - 0.35 * (i - end)
	var seg := func(a: int, b: int) -> void:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var u := 0.0
		for i in range(a, b + 1):
			var q: Array = P[i]; var p := Vector3(q[0], q[1], q[2]); var n0: Array = P[maxi(i - 1, 0)]; var n1: Array = P[mini(i + 1, P.size() - 1)]; var t := Vector3(n1[0] - n0[0], 0, n1[2] - n0[2]).normalized(); var s := t.cross(Vector3.UP); var w: float = q[3] + 2.5; var sl := clampf((n0[1] - n1[1]) / maxf(1.0, Vector2(n1[0] - n0[0], n1[2] - n0[2]).length()) * 7.0, 0.0, 1.0)
			for k in 7: var f := k / 6.0 * 2.0 - 1.0; st.set_uv(Vector2(f, sl)); st.set_uv2(Vector2(t.x, t.z) * (0.5 + 1.6 * sl)); st.set_normal(Vector3.UP); st.add_vertex(p + s * f * w)
		for i in b - a: for k in 6: var o := i * 7 + k; for x: int in [o, o + 8, o + 1, o, o + 7, o + 8]: st.add_index(x) # face vers le haut : à l'envers, le jeu la croit vue de dessous et la peint en bleu
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = riverm; mi.layers = 2; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	seg.call(0, lip)
	var i0 := pool0; while i0 < P.size() - 1: var i1 := mini(i0 + (40 if World.hq else 240), P.size() - 1); seg.call(i0, i1); i0 = i1
	# cascade : nappe balistique depuis la lèvre
	var a: Array = P[lip]; var b: Array = P[lip - 1]; var o := Vector3(a[0], a[1], a[2]); var t := Vector3(a[0] - b[0], 0, a[2] - b[2]).normalized(); var s := t.cross(Vector3.UP); var w: float = a[3] + 1.5; var yb: float = P[pool0][1]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 60; var M := 20
	for layer in 2:
		for j in N + 1:
			var f := pow(float(j) / N, 0.75); var drop := (o.y - yb) * f; var fwd := 5.2 * sqrt(2.0 * drop / 9.81) * (0.62 + 0.18 * layer) + layer * 0.6 - 2.0
			for i in M + 1: var e := float(i) / M * 2.0 - 1.0; var la := w * lerpf(1.0, 2.15, smoothstep(0.0, 0.40, f)); st.set_uv(Vector2(e * la + layer * 37.0, drop)); st.set_uv2(Vector2(absf(e), f)); st.set_normal(t); st.add_vertex(o + s * e * la + t * (fwd + 1.6 * sin(e * 5.0 + layer * 2.0) * f) + Vector3(0, 0.35 - drop, 0))
	for layer in 2: for j in N: for i in M: var q := (layer * (N + 1) + j) * (M + 1) + i; for x: int in [q, q + 1, q + M + 2, q, q + M + 2, q + M + 1]: st.add_index(x)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = fallm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var em := MultiMesh.new(); em.transform_format = MultiMesh.TRANSFORM_3D; var qm := QuadMesh.new(); qm.size = Vector2.ONE; em.mesh = qm; var ne := 16 if World.hq else 8; em.instance_count = ne; var rg := RandomNumberGenerator.new(); rg.seed = 4; var pied := Vector3(o.x, yb, o.z) + t * 26.0
	for i in ne: var g := rg.randf_range(46.0, 96.0); em.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * g), pied + s * rg.randf_range(-38.0, 38.0) + t * rg.randf_range(-10.0, 34.0) + Vector3.UP * (g * 0.30 + rg.randf_range(-4.0, 22.0))))
	var ei := MultiMeshInstance3D.new(); ei.multimesh = em; var me := ShaderMaterial.new(); me.shader = load("res://shaders/embruns.gdshader"); me.render_priority = 20; if not World.hq: me.set_shader_parameter("force", 0.6)
	ei.material_override = me; ei.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ei.layers = 1 << 5; ei.custom_aabb = AABB(pied - Vector3(160, 60, 160), Vector3(320, 200, 320)); add_child(ei)

func _exit_tree() -> void:
	for r: RID in live.values() + pool: RenderingServer.free_rid(r)

func wave(x: float, z: float) -> float: ## hauteur de l'eau en un point (océan ou lac)
	if World.in_lake(x, z): return World.LAKE_Y
	var dph := -World.height(x, z); var a := swell * lerpf(0.10, 1.0, smoothstep(0.5, 11.0, dph)); var y := 0.0
	for w: Array in WV: var k: float = TAU / w[2]; y += cos(k * (w[0] * x + w[1] * z) - sqrt(9.81 * k) * time) * w[3] * a
	return y

func update(c: Vector3, t: float, main: Camera3D) -> void:
	time = t; swell = World.swell
	if on_ and t - ot > 4.0: on_ = false; ocean.set_shader_parameter("n_ondes", 0); lakem.set_shader_parameter("n_ondes", 0)
	World.wt = t; RenderingServer.global_shader_parameter_set("swell", swell)
	if mcam:
		var lk := Vector2(c.x + 2700, c.z + 330).length() < 1900.0 and c.y > World.LAKE_Y - 0.2; var py := World.LAKE_Y if lk else 0.0; var rt := route > 0.5; if rt: py = route_y
		vue_p -= get_process_delta_time(); if vue_p < 0.0: vue_p = 0.15; if _eau_visible(main): vue_t = 0.8
		vue_t -= get_process_delta_time(); var on := c.y > py + 0.05 and c.y < py + 700.0 and (rt or vue_t > 0.0)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED; ocean.set_shader_parameter("use_mirror", 1.0 if on and not lk and not rt else 0.0); lakem.set_shader_parameter("use_mirror", 1.0 if on and lk and not rt else 0.0)
		if on:
			var b := main.global_basis; var f := -b.z; var u := b.y; f.y = -f.y; u.y = -u.y; mcam.fov = main.fov; mcam.near = 0.3; mcam.far = main.far; mcam.keep_aspect = main.keep_aspect; mcam.look_at_from_position(Vector3(c.x, 2.0 * py - c.y, c.z), Vector3(c.x, 2.0 * py - c.y, c.z) + f, -u); var sz := Vector2i(Vector2(main.get_viewport().get_visible_rect().size) * mirror_scale); sz = (sz / 8) * 8; if vp.size != sz: vp.size = sz
			RenderingServer.global_shader_parameter_set("refl_y", py)
	var bouge := c.distance_squared_to(last) >= 36.0
	if bouge: last = c; cam = c; want.clear(); _sel(9, 0, 0)
	if not World.hq:
		if bouge or Vue.neuf: _lots(c)
		return
	if not bouge: return
	for k: int in live.keys():
		if not want.has(k): var r: RID = live[k]; RenderingServer.instance_set_visible(r, false); pool.append(r); live.erase(k)
	for k: int in want:
		if live.has(k): continue
		var r: RID
		if pool.is_empty(): r = RenderingServer.instance_create2(mesh.get_rid(), get_world_3d().scenario); RenderingServer.instance_set_layer_mask(r, 2); RenderingServer.instance_geometry_set_cast_shadows_setting(r, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		else: r = pool.pop_back(); RenderingServer.instance_set_visible(r, true)
		var s := 64.0 * (1 << (k >> 20)); RenderingServer.instance_set_transform(r, Transform3D(Basis.from_scale(Vector3(s, 1, s)), Vector3(((k >> 10) & 1023) * s - 16384.0, 0, (k & 1023) * s - 16384.0))); RenderingServer.instance_set_custom_aabb(r, AABB(Vector3(0, -4, 0), Vector3(1, 8, 1))); live[k] = r

var lot: MultiMeshInstance3D # téléphone : toutes les tuiles de l'océan en un seul dessin
func _lots(c: Vector3) -> void:
	var b := PackedFloat32Array()
	for k: int in want:
		var s := 64.0 * (1 << (k >> 20)); var x := ((k >> 10) & 1023) * s - 16384.0; var z := (k & 1023) * s - 16384.0
		if Vue.voit(Vector3(x + s * 0.5, 0.0, z + s * 0.5), s * 0.71): b.append_array(PackedFloat32Array([s, 0.0, 0.0, x, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, s, z]))
	Vue.remplir(lot, b, 12, AABB(Vector3(-16384, -4, -16384), Vector3(32768, 8, 32768)))
func _sel(lv: int, ix: int, iz: int) -> void:
	var s := 64.0 * (1 << lv); var x := ix * s - 16384.0; var z := iz * s - 16384.0
	if lv <= 6 and x >= -4096.0 and x < 4096.0 and z >= -4096.0 and z < 4096.0:
		var n := 128 >> lv; var o := 0; for l in lv: o += (128 >> l) * (128 >> l) * 2
		if World.minmax[o + (int((z + 4096.0) / s) * n + int((x + 4096.0) / s)) * 2] > 1.2: return
	if lv > 0:
		var dx := maxf(maxf(x - cam.x, cam.x - x - s), 0.0); var dz := maxf(maxf(z - cam.z, cam.z - z - s), 0.0); var r := s * 0.5 * 3.0
		if dx * dx + cam.y * cam.y + dz * dz < r * r:
			for q in 4: _sel(lv - 1, ix * 2 + (q & 1), iz * 2 + (q >> 1)); 
			return
	want[(lv << 20) | (ix << 10) | iz] = true
