class_name Joueur extends CharacterBody3D
## Rato à pied : marche, course, saut, nage et plongée.
var jeu: Node
var p: Perso
var cap := 0.0
var nage := false
var t_air := 0.0
var libre := true # faux quand un menu est ouvert
var chute := 0.0
var force_saut := 0.0
var t_appui := 0.0; var t_sol := 0.0 # saut demandé et sol quitté il y a peu : un appui un peu tôt ou un peu tard compte quand même
func _ready() -> void:
	collision_layer = 4; collision_mask = 1 | 2; floor_max_angle = 0.98; floor_snap_length = 0.42; safe_margin = 0.02; max_slides = 5
	var c := CapsuleShape3D.new(); c.radius = 0.27; c.height = 1.56; var n := CollisionShape3D.new(); n.shape = c; n.position.y = 0.80; add_child(n)
	p = Perso.neuf("rato", 0 if World.hq else 1, 14 if World.hq else 0); add_child(p)
func placer(q: Vector3, yaw: float) -> void: velocity = Vector3.ZERO; cap = yaw; global_position = q; p.rotation.y = yaw; reset_physics_interpolation(); chute = 0.0
func _physics_process(dt: float) -> void: Mes.deb(); _m_physics_process(dt); Mes.fin("joueur phys")
func _m_physics_process(dt: float) -> void:
	if not visible: return
	var m := Cmd.mouvement() if libre else Vector2.ZERO; var B := Basis(Vector3.UP, jeu.cam.yaw); var d := B * Vector3(m.x, 0, -m.y); var q := global_position; var we := World.water_y(q.x, q.z); var eau := World.height(q.x, q.z) < we - 0.3; var sf := World.vague(q.x, q.z) if eau else -999.0; var pr := sf - q.y
	var vite: bool = libre and (Input.is_action_pressed("sprint") or Cmd.tact.turbo > 0.5); var av := nage; nage = eau and pr > (1.05 if nage else 1.28) and sf - World.height(q.x, q.z) > 1.15 and (not is_on_floor() or pr > 1.7)
	if nage:
		var vy := (sf - 1.22 - q.y) * 3.0 if pr < 2.2 else 0.0; if libre and (Input.is_action_pressed("descendre") or Cmd.tact.monte < -0.3): vy = -2.6
		elif libre and pr > 1.6 and (Input.is_action_pressed("saut") or Cmd.tact.monte > 0.3): vy = 2.6
		var h := d * (2.6 if not vite else 4.4); velocity = velocity.lerp(Vector3(h.x, vy, h.z), 1.0 - exp(-dt * 4.0)); if not av and velocity.y < -4.0: jeu.effets.eclabousse(Vector3(q.x, sf, q.z), 1.6)
		floor_snap_length = 0.0; move_and_slide()
	else:
		floor_snap_length = 0.42; var sol := is_on_floor(); var vm := 7.8 if vite else (4.5 if m.length() > 0.55 else 1.9); if eau and pr > 0.35: vm *= 0.6
		var c := d * vm; var k := (13.0 if m.length() > 0.05 else 11.0) if sol else 2.2; var h := Vector3(velocity.x, 0, velocity.z).lerp(Vector3(c.x, 0, c.z), 1.0 - exp(-dt * k)); velocity.x = h.x; velocity.z = h.z
		t_appui = 0.12 if libre and Input.is_action_just_pressed("saut") else maxf(t_appui - dt, 0.0); t_sol = 0.12 if sol else maxf(t_sol - dt, 0.0)
		if sol:
			if chute > 9.0: jeu.cam.secouer(minf(chute * 0.03, 0.5)); jeu.effets.poussiere(q, Vector3.ZERO, 6)
			chute = 0.0; t_air = 0.0; force_saut = maxf(force_saut - dt, 0.0)
		else: velocity.y = maxf(velocity.y - 19.0 * dt, -55.0); t_air += dt; chute = maxf(chute, -velocity.y)
		if t_appui > 0.0 and t_sol > 0.0: velocity.y = 6.4; floor_snap_length = 0.0; t_air = 0.2; t_appui = 0.0; t_sol = 0.0; chute = 0.0
		move_and_slide(); var hs := World.height(global_position.x, global_position.z); if global_position.y < hs - 2.5 and not jeu.souterrain(global_position): global_position.y = hs + 0.1; velocity.y = 0.0
	if d.length() > 0.08: cap = lerp_angle(cap, atan2(-d.x, -d.z), 1.0 - exp(-dt * 11.0))
	p.rotation.y = cap; var s := Vector2(velocity.x, velocity.z).length(); p.vit = s if not nage else 2.0 + s; p.position.y = lerpf(p.position.y, 1.10 if nage else 0.0, 1.0 - exp(-dt * 9.0)); p.anim = "nage" if nage and (s > 0.4 or pr > 1.7) else ("saut" if t_air > 0.16 or nage else ("attente" if s < 0.35 else ("marche" if s < 2.7 else "course"))); if nage and p.anim == "saut": p.position.y = lerpf(p.position.y, 0.05, 1.0 - exp(-dt * 12.0))
func _process(dt: float) -> void: Mes.deb(); _m_process(dt); Mes.fin("joueur image")
func _m_process(dt: float) -> void:
	if visible: p.maj(dt); p.regard = lerpf(p.regard, clampf(wrapf(jeu.cam.yaw - cap, -PI, PI), -0.8, 0.8) if p.anim == "attente" else 0.0, 1.0 - exp(-dt * 4.0)); p.couches_visibles(jeu.cam.global_position.distance_to(global_position) < 14.0 and jeu.cam.mode != 2); p.visible = jeu.cam.mode != 2
