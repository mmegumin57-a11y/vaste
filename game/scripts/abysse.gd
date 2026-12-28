extends Node3D ## Mer profonde : chutes sous-marines, fumeurs noirs, neige marine, baleine, serpent géant, bancs de poissons et requins le long du tombant. Rien n'est calculé loin de la fosse.
var mats: Array[ShaderMaterial] = []
var loin: Array[Node3D] = [] # visibles seulement sous l'eau, près de la fosse
var neige: MultiMeshInstance3D
static func _mat(g: int, v := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/abysse.gdshader"); m.render_priority = 101; m.set_shader_parameter("genre", g); m.set_shader_parameter("vitesse", v); return m
func _ajoute(n: GeometryInstance3D, m: Material, b: AABB) -> void:
	n.material_override = m; n.custom_aabb = b; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; n.visible = false; add_child(n); loin.append(n)
	if m is ShaderMaterial and (m as ShaderMaterial).render_priority == 101: mats.append(m)
func setup(J: Dictionary, vi: Vivant, poisson: Mesh, mp: Material) -> void:
	if not J.has("abysse"): return
	var hq := World.hq; var A: Dictionary = J.abysse; var r := RandomNumberGenerator.new(); r.seed = 77; var qm := QuadMesh.new(); qm.size = Vector2.ONE * 2.0
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = qm; mm.instance_count = 900 if hq else 300
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf())); mm.set_instance_color(i, Color.WHITE)
	neige = MultiMeshInstance3D.new(); neige.multimesh = mm; _ajoute(neige, _mat(0), AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0))
	var C: Array = J.chutes; var cx: float = C[0]; var cz: float = C[2]; var bas: float = C[4]
	for f in 3: # trois rideaux l'un devant l'autre
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 72 if hq else 40; var P := []
		for i in n + 1:
			var a := PI + 0.10 + (PI - 0.20) * i / n; var d := Vector3(cos(a), 0, sin(a)); var rl: float = C[3] + 26.0
			while rl > 40.0 and World.height(cx + d.x * rl, cz + d.z * rl) > -62.0: rl -= 1.0
			var L := []; for q: Array in [[16.0, 0.5, -9.0], [6.0, 0.7, -3.0], [1.0, 0.2, 1.0], [-2.0, -4.0, 6.0], [-4.0, -16.0, 18.0], [-5.5, -42.0, 44.0], [-7.0, -90.0, 92.0], [-8.5, -150.0, 152.0], [-11.0, -205.0, 207.0], [-17.0, -246.0, 249.0]]:
				var e: float = rl + q[0] - f * (2.6 + 1.6 * sin(i * 0.7 + f)) * smoothstep(1.0, 20.0, q[2]); var p := Vector3(cx + d.x * e, 0, cz + d.z * e); p.y = (World.height(p.x, p.z) if q[2] < 0.0 else C[1] - 1.4) + q[1]; L.append([p, Vector2(a * C[3] + f * 37.0, q[2])])
			P.append(L)
		for i in n: for k in 9:
			for u: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var v: Array = P[i + u[0]][k + u[1]]; var bo := minf(i + u[0], n - i - u[0]) / float(n); st.set_color(Color(1, 1, 1, smoothstep(0.0, 0.10, bo))); st.set_uv(v[1]); st.add_vertex(v[0])
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); _ajoute(mi, _mat(2, 1.0 + 0.22 * f), AABB(Vector3(cx - 110.0, bas - 5.0, cz - 115.0), Vector3(220, 270, 130)))
	var B := [] # panaches : [position, phase, durée, taille, hauteur, couleur]
	for i in (70 if hq else 26): var a := r.randf_range(PI, TAU); var e := r.randf_range(26.0, 74.0); B.append([Vector3(cx + cos(a) * e, bas + 4.0, cz + sin(a) * e), r.randf(), r.randf_range(9.0, 16.0), r.randf_range(10.0, 19.0), r.randf_range(12.0, 40.0) * 0.001 + 26.0, Color(0.60, 0.66, 0.60, 0.42)])
	_panaches(B, qm, AABB(Vector3(cx - 130.0, bas - 20.0, cz - 120.0), Vector3(260, 110, 260))); B = []; var bo := AABB()
	for q: Array in J.fumeurs:
		var p := Vector3(q[0], q[1], q[2]); bo = AABB(p, Vector3.ZERO) if bo.size == Vector3.ZERO and B.is_empty() else bo.expand(p)
		for i in (30 if hq else 12): B.append([p, (i + r.randf() * 0.6) / (30.0 if hq else 12.0), 11.0, r.randf_range(3.6, 6.4), 52.0, Color(0.10, 0.10, 0.115, 0.80)])
	_panaches(B, qm, bo.grow(70.0))
	var La: Array = J.saumure; var pl := PlaneMesh.new(); pl.size = Vector2.ONE * (float(La[3]) + 8.0) * 2.0; var lac := MeshInstance3D.new(); lac.mesh = pl; lac.position = Vector3(La[0], La[1], La[2]); _ajoute(lac, _mat(3), AABB(Vector3(-60, -2, -60), Vector3(120, 4, 120))) # lac de saumure
	_geant("baleine", Vector4(2700, -86, 3945, 560), Vector2(135, 16), 3.6, 0.0); _geant("serpent", Vector4(2800, -176, 4100, 610), Vector2(195, 20), 7.0, 1.0)
	# poissons : tourbillon au-dessus de la cité, bancs le long du tombant, requins
	var T: Array = [[Vector3(2150, -26, 3650), 420 if hq else 130, 13.0, 0.42, 0.75, Color(0.62, 0.70, 0.78)], [Vector3(1950, -30, 3560), 160 if hq else 60, 9.0, 0.36, 0.6, Color(0.95, 0.72, 0.16)], [Vector3(3246, -104, 3600), 90 if hq else 40, 11.0, 0.3, 0.5, Color(0.30, 0.62, 0.90)], [Vector3(3240, -60, 3500), 200 if hq else 70, 18.0, 0.3, 0.7, Color(0.62, 0.70, 0.78)]]
	for i in 13:
		var x := 1650.0 + i * 180.0; var z := 3700.0
		while z < 4070.0 and World.height(x, z) > -80.0: z += 6.0
		T.append([Vector3(x, r.randf_range(-95.0, -34.0), z + r.randf_range(14.0, 40.0)), 130 if hq else 44, r.randf_range(8.0, 16.0), r.randf_range(0.2, 0.4), r.randf_range(0.5, 1.1), [Color(0.62, 0.70, 0.78), Color(0.20, 0.45, 0.85), Color(0.85, 0.42, 0.22)][i % 3]])
	for p: Vector3 in [Vector3(2060, -34, 3790), Vector3(2460, -52, 3840), Vector3(3240, -44, 3560), Vector3(3000, -120, 3800), Vector3(3600, -90, 3740), Vector3(2440, -240, 3950)]: T.append([p, 4, 34.0, 0.11, r.randf_range(3.6, 5.2), Color(0.15, 0.19, 0.22)])
	for q: Array in T: vi._groupe(poisson, mp, q, r, 230.0)
func _panaches(B: Array, qm: Mesh, b: AABB) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = qm; mm.instance_count = B.size()
	for i in B.size(): mm.set_instance_transform(i, Transform3D(Basis(), B[i][0])); mm.set_instance_custom_data(i, Color(B[i][1], B[i][2], B[i][3], B[i][4])); mm.set_instance_color(i, B[i][5])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; _ajoute(mi, _mat(1), b)
func _geant(n: String, zone: Vector4, forme: Vector2, vit: float, s: float) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/bete.gdshader"); m.set_shader_parameter("zone", zone); m.set_shader_parameter("forme", forme); m.set_shader_parameter("vit", vit); m.set_shader_parameter("serpent", s); var mi := MeshInstance3D.new(); mi.mesh = Bati.part(n); _ajoute(mi, m, AABB(Vector3(zone.x - zone.w - 90.0, zone.y - 40.0, zone.z - forme.x - 90.0), Vector3(zone.w * 2.0 + 180.0, 80.0, forme.x * 2.0 + 180.0)))
static func large(p: Vector3) -> float: ## 0 : lagon ou lac, 1 : eau claire du large, où l'on voit loin
	return smoothstep(-13.0, -34.0, World.height(p.x, p.z)) if p.z > 2700.0 and p.x > 1200.0 else 0.0
func update(c: Vector3) -> void:
	var k := large(c); var va := k > 0.02 and c.y < 0.5
	for n in loin: n.visible = va
	if va: for m in mats: m.set_shader_parameter("clarte", lerpf(0.034, 0.0125, k))
