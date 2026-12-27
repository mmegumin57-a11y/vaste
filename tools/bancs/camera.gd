extends SceneTree
# Caméra : la voiture passe à 108 km/h sous une poutre fine, puis s'arrête dos à un mur. Distance caméra-voiture image par image.
const H := 900.0
var m: Node; var V: GDScript
func _initialize() -> void: _run.call_deferred()
func att(s: float) -> void: for i in int(s * 120.0): await physics_frame
func boite(p: Vector3, s: Vector3) -> StaticBody3D: var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var f := BoxShape3D.new(); f.size = s; var c := CollisionShape3D.new(); c.shape = f; b.add_child(c); m.add_child(b); b.global_position = p; return b
func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); V = load("res://scripts/vehicule.gd"); await att(0.5); m.jeu.set_process(false); m.jeu.set_physics_process(false)
	var sol := boite(Vector3(0, H - 5.0, 0), Vector3(6000, 10, 6000)); sol.collision_layer = 1 | 16; await att(0.2)
	var v: RigidBody3D = V.neuf("aurion"); m.add_child(v); v.poser(Vector3(0, H + 0.6, 0), 0.0); await att(0.8); var cam: Camera3D = m.cam; cam.fixe = false; cam.suivre(v); cam.set_process(true); v.linear_velocity = Vector3(0, 0, -30.0); v.gaz = 0.35; await att(1.0)
	for k in 6: boite(v.global_position + Vector3(0, 2.0, -25.0 - 12.0 * k), Vector3(8, 0.15, 0.3))
	var L := []; var n := 0
	for i in 150: await process_frame; L.append(snappedf(cam.global_position.distance_to(v.global_position), 0.01))
	var sauts := 0; var mn := 99.0; for i in range(1, L.size()): mn = minf(mn, L[i]); if absf(L[i] - L[i - 1]) > 0.35: sauts += 1
	print("poutres à 108 km/h : distance de %.2f à %.2f m, %d à-coups de plus de 35 cm en 150 images" % [mn, L.max(), sauts])
	v.gaz = 0.0; v.frein = 1.0; await att(3.0); var d0 := cam.global_position.distance_to(v.global_position); var mur := boite(v.global_position + v.global_basis.z * 4.0 + Vector3.UP * 2.0, Vector3(10, 6, 0.4)); L = []
	for i in 30: await process_frame; L.append(snappedf(cam.global_position.distance_to(v.global_position), 0.01))
	print("mur dans le dos à l'arrêt : %.2f m avant, puis %s" % [d0, str(L.slice(0, 5))]); mur.queue_free(); L = []
	for i in 90: await process_frame; L.append(snappedf(cam.global_position.distance_to(v.global_position), 0.01))
	print("mur retiré : %s" % str([L[0], L[5], L[15], L[30], L[60], L[89]])); quit()
