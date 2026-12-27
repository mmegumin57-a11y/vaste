extends SceneTree
# Inclinaison visible de la caisse : virage à fond à 100 km/h, freinage, accélération
const H := 900.0
var m: Node; var V: GDScript
func _initialize() -> void: _run.call_deferred()
func att(s: float) -> void: for i in int(s * 120.0): await physics_frame
func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); V = load("res://scripts/vehicule.gd"); await att(0.5); if m.jeu: m.jeu.set_process(false); m.jeu.set_physics_process(false)
	var b := StaticBody3D.new(); b.collision_layer = 1 | 16; b.collision_mask = 0; var s := BoxShape3D.new(); s.size = Vector3(6000, 10, 6000); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); m.add_child(b); b.position = Vector3(0, H - 5.0, 0); await att(0.2)
	for id: String in ["mistral", "aurion", "kairos", "titan"]:
		var v: RigidBody3D = V.neuf(id); m.add_child(v); v.poser(Vector3(0, H + 0.6, 0), 0.0); v.joueur = true; await att(0.8); v.linear_velocity = Vector3(0, 0, -100.0 / 3.6); v.dir = 1.0; v.gaz = 0.4; var mr := 0.0; for i in 240: await physics_frame; mr = maxf(mr, absf(rad_to_deg(v.m.corps.rotation.z)))
		var ro := rad_to_deg(v.m.corps.rotation.z); v.dir = 0.0; v.gaz = 0.0; await att(1.0); v.linear_velocity = -v.global_basis.z * 30.0; await att(0.2); v.frein = 1.0; await att(0.5); var ta := rad_to_deg(v.m.corps.rotation.x); v.frein = 0.0; v.gaz = 1.0; await att(0.6); var ac := rad_to_deg(v.m.corps.rotation.x); v.gaz = 0.0; await att(3.0)
		print("%-8s à droite : roulis %.1f° (pointe %.1f°), frein : tangage %.1f°, gaz : %.1f°, au repos %.2f/%.2f°" % [id, ro, mr, ta, ac, rad_to_deg(v.m.corps.rotation.x), rad_to_deg(v.m.corps.rotation.z)]); v.queue_free(); await att(0.1)
	quit()
