class_name Debris extends Node3D
## Morceau de voiture arraché (capot, pare-chocs, aileron) : il vole, rebondit, glisse, puis disparaît quand on est loin.
const MAX := 8
static var tous: Array[Debris] = []
var v := Vector3.ZERO; var w := Vector3.ZERO; var age := 0.0; var repos := false; var ep := 0.1; var q := PhysicsRayQueryParameters3D.new(); var axe := 1 # axe le plus mince : la pièce finit posée à plat
static func jeter(monde: Node, piece: Node3D, centre: Vector3, taille: Vector3, vit: Vector3, tourne: Vector3) -> void: ## centre : milieu de la pièce, dans le repère de la voiture
	var X := piece.global_transform; var corps: Node3D = piece.get_parent(); var D := Debris.new(); monde.add_child(D); D.global_transform = Transform3D((piece if taille.x < minf(taille.y, taille.z) else corps).global_basis.orthonormalized(), corps.global_transform * centre); D.reset_physics_interpolation()
	piece.get_parent().remove_child(piece); D.add_child(piece); piece.global_transform = X; D.v = vit; D.w = tourne; D.axe = 0 if taille.x < minf(taille.y, taille.z) else (1 if taille.y <= taille.z else 2); D.ep = maxf(taille[D.axe] * 0.5, 0.05); D.q.collision_mask = 1; tous.append(D)
	tous = tous.filter(func(o: Variant) -> bool: return is_instance_valid(o)); while tous.size() > MAX: tous.pop_front().queue_free()
func _physics_process(dt: float) -> void:
	age += dt; if age > 25.0: var c := get_viewport().get_camera_3d(); if c == null or c.global_position.distance_to(global_position) > 45.0 or age > 90.0: queue_free(); return
	if repos: return
	v.y -= 9.81 * dt; v *= 1.0 - 0.25 * dt; var p := global_position; q.from = p + Vector3.UP * 0.6; q.to = p + v * dt - Vector3.UP * (ep + 0.05); var h := get_world_3d().direct_space_state.intersect_ray(q); p += v * dt; var sol: float = h.position.y if not h.is_empty() else World.height(p.x, p.z) if World.height(p.x, p.z) > p.y - ep else -1e9
	if p.y - ep <= sol: # rebond, puis glissade à plat
		var n: Vector3 = h.normal if not h.is_empty() else Vector3.UP; p.y = sol + ep; var vn := v.dot(n)
		if vn < -1.2 and Sons.I: Sons.I.jouer("tole", clampf(-vn * 0.11, 0.12, 0.7), p, randf_range(1.0, 1.25))
		if vn < 0.0: v -= n * vn * (1.28 if vn < -1.2 else 1.0)
		v = v.move_toward(Vector3.ZERO, 6.5 * dt); w *= 1.0 - minf(3.5 * dt, 1.0); var u := global_basis[axe]; if u.y < 0.0: u = -u
		w += u.cross(n) * 26.0 * dt; if v.length() < 0.25 and w.length() < 0.35 and u.dot(n) > 0.985: repos = true
	global_position = p; if w.length() > 0.001: global_basis = (Basis(w.normalized(), w.length() * dt) * global_basis).orthonormalized()
class Roue extends RigidBody3D: ## roue arrachée : elle roule, rebondit, puis se couche
	var age := 0.0; var ra := 0.33
	func _physics_process(dt: float) -> void:
		age += dt; var p := global_position; if age > 25.0: var c := get_viewport().get_camera_3d(); if c == null or c.global_position.distance_to(p) > 45.0 or age > 90.0: queue_free(); return
		if p.y < World.height(p.x, p.z) - 1.0 and not World.en_tunnel(p): p.y = World.height(p.x, p.z) + ra; global_position = p; linear_velocity.y = maxf(linear_velocity.y, 0.0) # relief pas encore chargé sous la roue
static var roues: Array[Roue] = []
static func rouler(monde: Node, n: Node3D, p: Vector3, b: Basis, r: float, vit: Vector3) -> void:
	var R := Roue.new(); R.ra = r; R.mass = 22.0; R.collision_layer = 0; R.collision_mask = 1; R.continuous_cd = true; R.angular_damp = 0.35; R.linear_damp = 0.05; var m := PhysicsMaterial.new(); m.bounce = 0.42; m.friction = 0.8; R.physics_material_override = m
	var f := CylinderShape3D.new(); f.radius = r; f.height = 0.22; var c := CollisionShape3D.new(); c.shape = f; c.rotation.z = PI * 0.5; R.add_child(c); R.add_child(n); monde.add_child(R); R.global_transform = Transform3D(b.orthonormalized(), p); R.reset_physics_interpolation()
	R.linear_velocity = vit; R.angular_velocity = -b.x.normalized() * vit.dot(-b.z) / r + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.8; roues.append(R)
	roues = roues.filter(func(o: Variant) -> bool: return is_instance_valid(o)); while roues.size() > 6: roues.pop_front().queue_free()
