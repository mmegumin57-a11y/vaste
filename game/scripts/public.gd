class_name Cartes extends MultiMeshInstance3D
## Public vu de loin : une carte par personne (gens_p, gens_n), animée par la carte graphique. Très léger : 2 triangles par spectateur.
static var _mat: ShaderMaterial
static func matiere() -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/gens.gdshader"); _mat.set_shader_parameter("gp", Donnees.tex("res://assets/models/gens_p.png")); _mat.set_shader_parameter("gn", Donnees.tex("res://assets/models/gens_n.png"))
	return _mat
## T : [Transform3D (regard vers -Z), geste ou -1 pour un tirage]
static func neuf(T: Array, graine := 1, assis := 0.0, portee := 700.0) -> Cartes:
	var r := RandomNumberGenerator.new(); r.seed = graine; var n := Cartes.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2.ONE; m.mesh = q; m.instance_count = T.size()
	for i in T.size():
		var g: int = T[i][1]; if g < 0: g = 3 if r.randf() < assis else [0, 1, 0, 2, 4, 1, 0][r.randi() % 7]
		m.set_instance_transform(i, T[i][0]); m.set_instance_custom_data(i, Color(r.randi() % 10, g, r.randf(), r.randf()))
	n.multimesh = m; n.material_override = matiere(); n.extra_cull_margin = 2.5; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = portee; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return n
