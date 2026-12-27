extends SceneTree
# Saut : appui 80 ms après avoir quitté un rebord, puis appui 80 ms avant d'atterrir
const H := 900.0
var m: Node
func _initialize() -> void: _run.call_deferred()
func att(s: float) -> void: for i in int(s * 120.0): await physics_frame
func boite(p: Vector3, s: Vector3) -> void: var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var f := BoxShape3D.new(); f.size = s; var c := CollisionShape3D.new(); c.shape = f; b.add_child(c); m.add_child(b); b.global_position = p
func appui() -> void: Input.action_press("saut"); await physics_frame; await physics_frame; Input.action_release("saut")
func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await att(0.6); var j: CharacterBody3D = m.jeu.joueur; m.cam.yaw = 0.0
	boite(Vector3(0, H - 0.5, 0), Vector3(20, 1, 20)); boite(Vector3(0, H - 4.5, -40), Vector3(60, 1, 60)); j.libre = true; j.placer(Vector3(0, H + 0.1, -9.0), 0.0); await att(0.4); m.cam.yaw = 0.0; Input.action_press("avancer"); var n := 0
	while j.is_on_floor() and n < 400: await physics_frame; n += 1
	await att(0.08); await appui(); var y0 := j.global_position.y; var mx := -9.0; for i in 30: await physics_frame; mx = maxf(mx, j.velocity.y)
	print("appui 80 ms après le rebord : %s (vitesse verticale max %.1f m/s)" % ["saute" if mx > 4.0 else "rien", mx]); n = 0
	while j.global_position.y > H - 4.0 + 0.55 and n < 900: await physics_frame; n += 1
	await appui(); var saute := false; for i in 40: await physics_frame; saute = saute or j.velocity.y > 4.0
	print("appui juste avant d'atterrir (55 cm du sol, chute à %.0f m/s) : %s" % [10.0, "saute" if saute else "rien"]); quit()
