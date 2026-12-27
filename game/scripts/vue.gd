class_name Vue
## Téléphone : ce que voit la caméra, pour regrouper les dessins (une espèce d'arbre, toutes les tuiles du sol… en un seul ordre). Recalculé seulement quand la caméra a bougé de 4 m ou tourné de 5 degrés.
static var p := Vector3(1e9, 0, 0)
static var f := Vector3.ZERO
static var fov := 0.0
static var plans: Array[Plane] = []
static var neuf := false
static var gel := false # essais : ne plus rien regrouper
static func maj(c: Camera3D) -> void:
	var q := c.global_position; var g := -c.global_basis.z; neuf = plans.is_empty() or q.distance_squared_to(p) > 16.0 or g.dot(f) < 0.9962 or absf(c.fov - fov) > 4.0
	if gel and not plans.is_empty(): neuf = false
	if neuf: p = q; f = g; fov = c.fov; plans = c.get_frustum()
static func voit(x: Vector3, r: float) -> bool: ## sphère visible, avec de la marge pour les mouvements jusqu'au prochain calcul
	if plans.is_empty(): return true
	var m := r + 6.0 + x.distance_to(p) * 0.10; return plans[2].distance_to(x) < m and plans[4].distance_to(x) < m and plans[3].distance_to(x) < m and plans[5].distance_to(x) < m
static func lot(parent: Node3D, mesh: Mesh, mat: Material, donnees := false) -> MultiMeshInstance3D: ## nœud qui dessine tout un groupe d'un coup
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = donnees; m.use_custom_data = donnees; m.mesh = mesh; var i := MultiMeshInstance3D.new(); i.multimesh = m; i.material_override = mat; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; i.visible = false; parent.add_child(i); return i
static func remplir(i: MultiMeshInstance3D, b: PackedFloat32Array, pas: int, boite: AABB) -> void:
	var m := i.multimesh; var n := b.size() / pas; i.visible = n > 0
	if n == 0: return
	if n > m.instance_count or n * 5 < m.instance_count: m.instance_count = nearest_po2(maxi(n, 4))
	b.resize(m.instance_count * pas); m.buffer = b; m.visible_instance_count = n; i.custom_aabb = boite
