extends SceneTree
# Frein à main puis relâche : la voiture se remet-elle droite ? Virage serré au frein : sous-virage ou tête-à-queue ?
const H := 900.0
var m: Node; var V: GDScript
func _initialize() -> void: _run.call_deferred()
func att(s: float) -> void: for i in int(s * 120.0): await physics_frame
func neuf(id: String, kmh: float) -> RigidBody3D:
	var v: RigidBody3D = V.neuf(id); m.add_child(v); v.poser(Vector3(0, H + 0.6, 0), 0.0); v.joueur = true; await att(0.8); v.linear_velocity = Vector3(0, 0, -kmh / 3.6); return v
func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); V = load("res://scripts/vehicule.gd"); await att(0.5); if m.jeu: m.jeu.set_process(false); m.jeu.set_physics_process(false)
	var b := StaticBody3D.new(); b.collision_layer = 1 | 16; b.collision_mask = 0; var s := BoxShape3D.new(); s.size = Vector3(6000, 10, 6000); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); m.add_child(b); b.position = Vector3(0, H - 5.0, 0); await att(0.2)
	for id: String in OS.get_environment("IDS").split(","):
		var l := []
		for kmh: float in [70.0, 100.0, 130.0]:
			var v := await neuf(id, kmh); var mx := 0.0; v.dir = 1.0; v.main = 1.0; for i in 72: await physics_frame; mx = maxf(mx, absf(rad_to_deg(v.derive)))
			v.main = 0.0; v.dir = 0.0; v.gaz = 0.5; var tr := -1.0
			for i in 360:
				await physics_frame; mx = maxf(mx, absf(rad_to_deg(v.derive)))
				if absf(v.derive) >= 0.052: tr = -1.0
				elif tr < 0.0: tr = i / 120.0
			l.append("%3.0f° droit en %.2f s" % [mx, tr]); v.queue_free(); await att(0.1)
		var d := await neuf(id, 90.0); var tour := 0.0; d.dir = 1.0; d.main = 1.0; for i in 48: await physics_frame
		d.main = 0.0; d.gaz = 1.0; d.dir = 0.35; var som := 0.0; var n := 0
		for i in 480: await physics_frame; tour += absf(d.angular_velocity.y) / 120.0; som += absf(rad_to_deg(d.derive)); n += 1
		l.append("glisse tenue %.0f° en moyenne, %.0f km/h, %.0f° parcourus" % [som / n, d.linear_velocity.length() * 3.6, rad_to_deg(tour)]); d.queue_free(); await att(0.1); print("%-9s 70/100/130 km/h : %s" % [id, " | ".join(l)])
	quit()
