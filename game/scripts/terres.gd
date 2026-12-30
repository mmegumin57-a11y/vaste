extends Node3D ## Vie des terres nouvelles : le train à vapeur des Landes d'Argent, qui fait le tour du loch par le viaduc et marque l'arrêt en gare.
const V3 := preload("res://scripts/vivant_v3.gd")
var li: Array = [] # points, longueurs cumulées, boîte
var rame: Array[Node3D] = [] # [locomotive, voitures…]
var gaz: GPUParticles3D
var d := 0.0
var v := 11.0
var arret := 0.0
var gare := -1.0
var tp := 0.0
var JE: Array = []; var jm: MultiMesh; var jn: MultiMeshInstance3D; var jt := -9.0 # jets d'eau des fontaines
func _jets(J: Dictionary) -> void:
	JE = J.get("jets", []); if JE.is_empty(): return
	var V := PackedVector3Array(); var W := PackedVector2Array(); var I := PackedInt32Array(); var n := 16
	for i in n + 1: for s in 2: V.append(Vector3(s, 0, 0)); W.append(Vector2(s, float(i) / n))
	for i in n: var k := i * 2; I.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_TEX_UV] = W; a[Mesh.ARRAY_INDEX] = I; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var m := ShaderMaterial.new(); m.shader = load("res://shaders/jet.gdshader")
	jm = MultiMesh.new(); jm.transform_format = MultiMesh.TRANSFORM_3D; jm.use_custom_data = true; jm.mesh = me; jm.instance_count = 220 if World.hq else 90; jm.visible_instance_count = 0; jn = MultiMeshInstance3D.new(); jn.multimesh = jm; jn.material_override = m; jn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; jn.custom_aabb = AABB(Vector3(-6600, -300, -6600), Vector3(13200, 2000, 13200)); add_child(jn)
func _jets_pres(c: Vector3) -> void:
	var L: Array = []; for q: Array in JE: var d := Vector2(c.x - q[0], c.z - q[2]).length_squared(); if d < 176400.0: L.append([d, q])
	if L.size() > jm.instance_count: L.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var n := mini(L.size(), jm.instance_count); jn.visible = n > 0; jm.visible_instance_count = n
	for i in n: var q: Array = L[i][1]; jm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(q[0], q[1], q[2]))); jm.set_instance_custom_data(i, Color(q[3], q[4], q[5], fposmod(float(q[0]) * 0.37 + float(q[2]) * 0.73, 1.0)))
func setup(J: Dictionary, vi: Vivant) -> void:
	_jets(J)
	if not J.has("convoi"): return
	li = V3._ligne(J.convoi)
	for n: String in ["loco", "voiture", "voiture", "voiture"]: rame.append(vi.v3._part(n, 2600.0))
	var g := GPUParticles3D.new(); g.amount = 60 if World.hq else 22; g.lifetime = 5.0; g.local_coords = false; g.position = Vector3(0, 4.4, -3.7); g.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 50, 120)); var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 9.0; pm.initial_velocity_min = 3.0; pm.initial_velocity_max = 5.2; pm.gravity = Vector3(0.5, 0.35, 0.2); pm.damping_min = 0.5; pm.damping_max = 0.9; pm.scale_min = 1.6; pm.scale_max = 2.8; var sc := Curve.new(); sc.add_point(Vector2(0, 0.25)); sc.add_point(Vector2(1, 1.6)); sc.max_value = 2.0; var ct := CurveTexture.new(); ct.curve = sc; pm.scale_curve = ct
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.0)); gr.add_point(0.06, Color(1, 1, 1, 0.55)); gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0.0)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm; var q := QuadMesh.new(); q.size = Vector2(1.6, 1.6); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.90, 0.91, 0.93); m.albedo_texture = Vivant._bouffee(); m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; q.material = m; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rame[0].add_child(g); gaz = g
	if J.has("gare"): # endroit du quai le plus proche sur la voie
		var o := Vector3(J.gare[0], J.gare[1], J.gare[2]); var b := 1e9
		for i in li[0].size(): var e: float = (li[0][i] as Vector3).distance_to(o); if e < b: b = e; gare = li[1][i]
func update(t: float, c: Vector3) -> void:
	var dt := clampf(t - tp, 0.0, 0.1); tp = t
	if jm and absf(t - jt) > 0.8: jt = t; _jets_pres(c)
	if li.is_empty(): return
	var L: float = li[1][-1]; var but := 11.0
	if gare >= 0.0: # il ralentit, attend dix-huit secondes, puis repart
		var r := fposmod(gare + 14.0 - d, L)
		if arret > 0.0: arret -= dt; but = 0.0
		elif r < 90.0: but = maxf(sqrt(maxf(r - 0.6, 0.0) * 1.1), 0.35); if r < 0.9: arret = 18.0; d += 1.2
	v = move_toward(v, but, dt * (1.6 if but < v else 0.7)); d = fposmod(d + v * dt, L)
	var loin := c.distance_to((li[2] as AABB).get_center()) > 3000.0
	for i in rame.size():
		rame[i].visible = not loin
		if loin: continue
		var o := d - i * 11.3; var a: Vector3 = V3._sur(li[0], li[1], fposmod(o + 3.4, L))[0]; var b: Vector3 = V3._sur(li[0], li[1], fposmod(o - 3.4, L))[0]; rame[i].transform = Transform3D(Basis.looking_at(a - b, Vector3.UP), (a + b) * 0.5 + Vector3(0, 0.13, 0))
	gaz.emitting = not loin; gaz.amount_ratio = 0.35 + 0.65 * clampf(v / 9.0, 0.0, 1.0)
