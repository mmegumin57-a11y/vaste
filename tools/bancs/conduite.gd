extends SceneTree
# Banc de tenue de route sur une dalle plate de 6 km : réponse du volant, dosage au clavier, équilibre, évitement, prise de roulis
const H := 900.0
var m: Node; var V: GDScript
func _initialize() -> void: _run.call_deferred()
func att(s: float) -> void: for i in int(s * 120.0): await physics_frame
func neuf(id: String, kmh: float) -> RigidBody3D:
	var v: RigidBody3D = V.neuf(id); m.add_child(v); v.poser(Vector3(0, H + 0.6, 0), 0.0); v.joueur = true; await att(0.8); v.linear_velocity = Vector3(0, 0, -kmh / 3.6); for i in v.rot.size(): v.rot[i] = 0.0
	return v
func tenir(v: RigidBody3D, kmh: float) -> void: var e: float = kmh / 3.6 - v.vit; v.gaz = clampf(e * 0.8, 0.0, 1.0); v.frein = clampf(-e * 0.3 - 0.1, 0.0, 1.0)
func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); V = load("res://scripts/vehicule.gd"); await att(0.5); if m.jeu: m.jeu.set_process(false); m.jeu.set_physics_process(false)
	var b := StaticBody3D.new(); b.collision_layer = 1 | 16; b.collision_mask = 0; var s := BoxShape3D.new(); s.size = Vector3(6000, 10, 6000); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); m.add_child(b); b.position = Vector3(0, H - 5.0, 0); await att(0.2)
	var ids := OS.get_environment("IDS").split(",") if OS.has_environment("IDS") else PackedStringArray(["mistral", "kairos", "brutus", "aurion", "selene", "monoplace", "titan"])
	print("%-10s | %-22s | %-24s | %-16s | %-18s | %s" % ["voiture", "touche tenue 120/150/200", "volant 40% a 100 km/h", "limite a 100", "evitement 150 km/h", "roulis tangage"])
	for id: String in ids:
		var o := []
		for kmh: float in [120.0, 150.0, 200.0]: # vitesse de lacet touche enfoncée
			var v := await neuf(id, kmh); if v.vtop * 3.6 < kmh: o.append(NAN); v.queue_free(); await att(0.1); continue
			v.dir = 1.0; var a := 0.0; var n := 0
			for i in 180: tenir(v, kmh); await physics_frame; if i > 90: a += absf(v.angular_velocity.y); n += 1
			o.append(rad_to_deg(a / n)); v.queue_free(); await att(0.1)
		var w := await neuf(id, 100.0); w.dir = 0.0; for i in 30: tenir(w, 100.0); await physics_frame
		var Y := PackedFloat32Array(); w.dir = 0.4; for i in 300: tenir(w, 100.0); await physics_frame; Y.append(absf(w.angular_velocity.y))
		var fin := 0.0; for i in range(240, 300): fin += Y[i] / 60.0
		var t90 := 0; while t90 < 299 and Y[t90] < fin * 0.9: t90 += 1
		var mx := 0.0; for y in Y: mx = maxf(mx, y)
		w.dir = 1.0; var g := 0.0; var de := 0.0; var ro := 0.0; for i in 360: tenir(w, 100.0); await physics_frame; if i > 240: g += absf(w.angular_velocity.y) * w.linear_velocity.length() / 9.81 / 119.0; de += rad_to_deg(w.derive) / 119.0; ro += rad_to_deg(asin(w.global_basis.x.y)) / 119.0
		w.dir = 0.0; w.gaz = 0.0; await att(0.5); w.frein = 1.0; await att(0.6); var ta := rad_to_deg(asin(clampf(-w.global_basis.z.y, -1, 1))); w.queue_free(); await att(0.1)
		var x := await neuf(id, 150.0); var dm := 0.0; var rm := 0.0
		for i in 420: tenir(x, 150.0); x.dir = 0.7 if i < 48 else (-0.7 if i < 120 else (0.35 if i < 150 else 0.0)); await physics_frame; dm = maxf(dm, absf(rad_to_deg(x.derive))); rm = maxf(rm, absf(rad_to_deg(asin(clampf(x.global_basis.x.y, -1, 1)))))
		var ok: bool = absf(rad_to_deg(x.derive)) < 3.0; x.queue_free(); await att(0.1)
		print("%-10s | %5.0f %5.0f %5.0f deg/s   | t90 %3.0f ms  depass. %3.0f %%   | %.2f g glisse %4.1f | derive max %4.1f %s | roulis %.1f (evit. %.1f) tangage frein %.1f" % [id, o[0], o[1], o[2], t90 / 0.12, (mx / fin - 1.0) * 100.0, g, de, dm, "ok " if ok else "NON", ro, rm, ta])
	quit()
