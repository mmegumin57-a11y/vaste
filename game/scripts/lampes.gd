class_name Lampes extends Node3D
## Points lumineux nocturnes : halos visibles de loin, et vraies lumières proches pour les véhicules et personnages.
var P: PackedFloat32Array
var near: Array[OmniLight3D] = []
var cells := {}
var tick := 0
var halos: Array[MultiMeshInstance3D] = []
var refl: Array[MultiMeshInstance3D] = [] # téléphone : traînées sur sol mouillé

func _ready() -> void:
	P = Donnees.lire("res://assets/world/lamps.bin").to_float32_array(); var n := P.size() / 4; var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/lampe.gdshader"); q.material = m; var by := {}; var mr: ShaderMaterial
	for i in n: var k := Vector2i(int((P[i * 4] + 4096.0) / 1024.0), int((P[i * 4 + 2] + 4096.0) / 1024.0)); by[k] = by.get(k, []) + [i]; var c := Vector2i(int((P[i * 4] + 4096.0) / 64.0), int((P[i * 4 + 2] + 4096.0) / 64.0)); cells[c] = cells.get(c, []) + [i]
	for k: Vector2i in by:
		var L: Array = by[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = L.size(); for j in L.size(): var i: int = L[j]; mm.set_instance_transform(j, Transform3D(Basis(), Vector3(P[i * 4], P[i * 4 + 1], P[i * 4 + 2]))); mm.set_instance_custom_data(j, Color(P[i * 4 + 3], 0, 0, fmod(P[i * 4] * 7.13 + P[i * 4 + 2] * 3.7, 1.0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 40.0; add_child(mi); halos.append(mi)
		if not World.hq: # même liste de lampes, dessinée une deuxième fois au sol
			if mr == null: mr = ShaderMaterial.new(); mr.shader = load("res://shaders/lampe_reflet.gdshader")
			var r := MultiMeshInstance3D.new(); r.multimesh = mm; r.material_override = mr; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.extra_cull_margin = 60.0; r.visibility_range_end = 900.0; r.visible = false; add_child(r); refl.append(r)
	for i in (10 if World.hq else 3): var l := OmniLight3D.new(); l.omni_range = 19.0; l.light_color = Color(1.0, 0.80, 0.56); l.light_energy = 0.0; l.omni_attenuation = 1.3; l.light_cull_mask = 1 << 9; l.shadow_enabled = false; l.visible = false; add_child(l); near.append(l)

func update(c: Vector3, night: float, mouille := 0.0) -> void: ## les lumières réelles suivent la caméra (masque 10 : objets mobiles)
	tick += 1
	if tick % 12 != 0: return
	for r in refl: r.visible = night > 0.05 and mouille > 0.05
	if not World.hq: for h in halos: h.visible = night > 0.004
	if night < 0.03:
		for l in near: l.visible = false
		return
	var L := []; var cx := int((c.x + 4096.0) / 64.0); var cz := int((c.z + 4096.0) / 64.0)
	for j in range(-1, 2): for i in range(-1, 2): for k: int in cells.get(Vector2i(cx + i, cz + j), []): if P[k * 4 + 3] < 2.5: L.append([c.distance_squared_to(Vector3(P[k * 4], P[k * 4 + 1], P[k * 4 + 2])), k])
	L.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in near.size():
		var l := near[i]; l.visible = i < L.size()
		if l.visible: var k: int = L[i][1]; l.position = Vector3(P[k * 4], P[k * 4 + 1], P[k * 4 + 2]); l.light_energy = 2.6 * smoothstep(0.02, 0.34, night)
