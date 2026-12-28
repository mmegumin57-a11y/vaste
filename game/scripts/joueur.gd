class_name Joueur extends CharacterBody3D
## Rato à pied : marche, course, saut, roulade, chute, nage et plongée. L'animation est dans allure.gd, le corps qui tombe dans culbute.gd.
const T_ROULE := 0.74
const DUR := 18.5 # vitesse de chute qui le fait s'étaler (environ 9 m)
const ROULE := 9.8 # vitesse de chute qui le fait rouler s'il court (environ 2,5 m)
var jeu: Node
var p: Perso
var al: Allure
var cap := 0.0
var nage := false
var t_air := 0.0
var libre := true # faux quand un menu est ouvert
var chute := 0.0
var force_saut := 0.0
var t_appui := 0.0; var t_sol := 0.0 # saut demandé et sol quitté il y a peu : un appui un peu tôt ou un peu tard compte quand même
var t_roule := 0.0; var t_bute := 0.0; var t_rep := 0.0 # roulade en cours, trébuchement, délai avant une nouvelle chute
var vue := 1.62 # hauteur regardée par la caméra
var guide := Vector3.INF; var guide_pres := false; var guide_cap := NAN # point à rejoindre tout seul (embarque.gd)
var rq := PhysicsRayQueryParameters3D.new()
var forme: CollisionShape3D
var der_v := Vector3.ZERO
var t_gl := 0.0; var np := Vector3.UP; var freine := 0.0; var gros := 0.0; var qg := Vector3.ZERO # glissade : durée, pente lissée, freinage, poudre soulevée, dernière trace
func _ready() -> void:
	collision_layer = 4; collision_mask = 1 | 2; floor_max_angle = 0.98; floor_snap_length = 0.42; safe_margin = 0.02; max_slides = 5
	var c := CapsuleShape3D.new(); c.radius = 0.27; c.height = 1.56; forme = CollisionShape3D.new(); forme.shape = c; forme.position.y = 0.80; add_child(forme); rq.exclude = [get_rid()]
	p = Perso.neuf("rato", 0 if World.hq else 1, 14 if World.hq else 0); add_child(p); al = Allure.new(self)
func placer(q: Vector3, yaw: float) -> void: velocity = Vector3.ZERO; cap = yaw; global_position = q; p.rotation.y = yaw; p.position = Vector3.ZERO; reset_physics_interpolation(); p.reset_physics_interpolation(); chute = 0.0; t_air = 0.0; t_roule = 0.0; t_bute = 0.0; freine = 0.0; np = Vector3.UP; nage = false; al.poser()
func occupe() -> bool: return al.etat in ["chute", "leve"] ## il est par terre : pas encore maître de ses gestes
func normale() -> Vector3: return get_floor_normal() if is_on_floor() else Vector3.UP
func pas(q: Vector3, n: Vector3, yaw: float, g: int, s: float) -> void: ## un pied se pose : bruit, trace, poussière
	if not visible: return
	if Sons.I: Sons.I.pas(q, s)
	var b := World.biome(q.x, q.z); var meuble := absf(q.y - World.height(q.x, q.z)) < 0.12 and World.route(q.x, q.z) > 0.8 and (b in [2, 6] or (b == 3 and q.y > 300.0))
	if meuble and World.water_y(q.x, q.z) < q.y: var f := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1); jeu.effets.trace(q - f * 0.05, q + f * 0.17, n, 0.10, 0.9, true)
	if s > 5.5 and World.route(q.x, q.z) > 0.8 and World.water_y(q.x, q.z) < q.y and (meuble or g == 0): jeu.effets.poussiere(q, velocity * 0.12, 1)
func renverser(v: Vector3, source: Perso = null) -> void: ## le corps part avec cette vitesse
	if al.etat == "chute": return
	al.culbute(v, source); t_roule = 0.0; t_bute = 0.0; chute = 0.0; t_air = 0.0; collision_layer = 0; forme.disabled = true; velocity = v
func bousculer(d: Vector3) -> void: ## un choc léger : il perd l'équilibre sans tomber
	if al.etat == "glisse": renverser(d + velocity * 0.4 + Vector3.UP * 1.5); return
	if al.bute > 0.3 or al.etat != "sol": return
	al.bute = 1.0; t_bute = 0.42; velocity.x = d.x; velocity.z = d.z; jeu.cam.secouer(0.22); Sons.son("heurt", 0.35, 1.3)
func _physics_process(dt: float) -> void: Mes.deb(); _m_physics_process(dt); Mes.fin("joueur phys")
func _m_physics_process(dt: float) -> void:
	if not visible: return
	t_rep = maxf(t_rep - dt, 0.0); var B := Basis(Vector3.UP, jeu.cam.yaw)
	if al.etat == "chute": _chute(dt, B); return
	if al.etat == "leve": velocity = Vector3(0, -2.0, 0); floor_snap_length = 0.42; move_and_slide(); vue = lerpf(vue, 1.62, 1.0 - exp(-dt * 3.0)); return
	vue = lerpf(vue, 1.05 if t_roule > 0.0 else 1.62, 1.0 - exp(-dt * 7.0))
	var m := Cmd.mouvement() if libre else Vector2.ZERO; var d := B * Vector3(m.x, 0, -m.y); var q := global_position
	if guide.is_finite(): d = Vector3(guide.x - q.x, 0, guide.z - q.z); var lg := d.length(); m = Vector2(0, clampf(lg * 0.75, 0.22, 0.95) if guide_pres else 0.95); d = d / maxf(lg, 0.01) * m.y
	var we := World.water_y(q.x, q.z); var eau := World.height(q.x, q.z) < we - 0.3; var sf := World.vague(q.x, q.z) if eau else -999.0; var pr := sf - q.y
	var vite: bool = libre and (Input.is_action_pressed("sprint") or Cmd.tact.turbo > 0.5); var av := nage; nage = eau and pr > (1.05 if nage else 1.28) and sf - World.height(q.x, q.z) > 1.15 and (not is_on_floor() or pr > 1.7)
	if nage:
		var vy := (sf - 1.22 - q.y) * 3.0 if pr < 2.2 else 0.0; if libre and (Input.is_action_pressed("descendre") or Cmd.tact.monte < -0.3): vy = -2.6
		elif libre and pr > 1.6 and (Input.is_action_pressed("saut") or Cmd.tact.monte > 0.3): vy = 2.6
		var h := d * (2.6 if not vite else 4.4); if not av and velocity.y < -4.0: jeu.effets.eclabousse(Vector3(q.x, sf, q.z), 1.6)
		velocity = velocity.lerp(Vector3(h.x, vy, h.z), 1.0 - exp(-dt * 4.0)); floor_snap_length = 0.0; move_and_slide(); t_roule = 0.0; chute = 0.0
		if d.length() > 0.08: cap = lerp_angle(cap, atan2(-d.x, -d.z), 1.0 - exp(-dt * 7.0))
	else: _terre(dt, m, d, vite, eau and pr > 0.35, q)
	p.rotation.y = cap; var s := Vector2(velocity.x, velocity.z).length(); p.position.y = lerpf(p.position.y, 1.10 if nage else 0.0, 1.0 - exp(-dt * 9.0)); if not nage and p.position.y < 0.002: p.position.y = 0.0
	if nage: p.vit = 2.0 + s; p.anim = "nage" if s > 0.4 or pr > 1.7 else "saut"; if p.anim == "saut": p.position.y = lerpf(p.position.y, 0.05, 1.0 - exp(-dt * 12.0))
	elif av: al.poser(); al.fondu(0.35)
	_vehicules()
func _terre(dt: float, m: Vector2, d: Vector3, vite: bool, mouille: bool, q: Vector3) -> void:
	floor_snap_length = 0.42; var sol := is_on_floor(); var g := m.length(); var h := Vector3(velocity.x, 0, velocity.z); var s := h.length(); t_bute = maxf(t_bute - dt, 0.0); if t_bute > 0.0: g = 0.0
	var vm := 0.0 if g < 0.08 else (7.8 if vite else (lerpf(0.9, 2.2, g / 0.55) if g < 0.55 else lerpf(2.2, 4.5, minf((g - 0.55) / 0.35, 1.0)))); if mouille: vm *= 0.6
	var neige := World.biome(q.x, q.z) == 3 and q.y > 300.0 and World.route(q.x, q.z) > 0.8; np = np.lerp(get_floor_normal() if sol else Vector3.UP, 1.0 - exp(-dt * 7.0)).normalized(); if neige: vm *= 0.88
	var ec := wrapf(atan2(-d.x, -d.z) - cap, -PI, PI) if vm > 0.0 else 0.0; var f := Vector3(-sin(cap), 0, -cos(cap))
	if al.etat == "glisse" and sol: h = _glisse(dt, d, g, h, neige, q)
	elif t_roule > 0.0: t_roule -= dt; h = h.move_toward(f * 5.0, dt * 9.0)
	elif sol:
		if neige and al.etat == "sol" and t_bute <= 0.0 and t_rep <= 0.0: # la neige en pente ne retient pas celui qui y court
			var pt := Vector2(np.x, np.z).length() / maxf(np.y, 0.3); var bs := Vector3(np.x, 0, np.z).normalized(); if pt > 0.27 and h.dot(bs) > (2.7 if pt < 0.70 else 1.0): t_gl = 0.0; qg = q; al.glisse()
		var n := get_floor_normal(); if vm > 0.0: vm *= 1.0 - clampf(-n.dot(f) - 0.28, 0.0, 0.5) * 0.95 # la montée raide ralentit
		var demi := absf(ec) > 2.0 and s > 2.6 # demi-tour en pleine course : il freine d'abord, puis repart
		if vm > 0.0: cap += clampf(ec * 11.0, -1.0, 1.0) * minf(absf(ec) / dt, 2.2 if demi else lerpf(12.5, 5.2, clampf(s / 7.8, 0.0, 1.0))) * dt
		cap = wrapf(cap, -PI, PI); f = Vector3(-sin(cap), 0, -cos(cap)); var c := f * (0.0 if demi else vm * smoothstep(-0.2, 0.85, cos(ec)))
		var a := 21.0 if demi else (17.0 if c.length() < s - 0.1 else (17.0 if s < 4.3 else 7.5)); if neige: a *= 0.62
		if t_bute > 0.0: a = 5.0
		var lat := h - f * h.dot(f); h = (h - lat * (1.0 - exp(-dt * (9.0 if neige else 16.0)))).move_toward(c, a * dt)
	else: h = h.move_toward(d.limit_length(1.0) * maxf(vm, minf(s, 7.8)) if g > 0.08 else h, 5.5 * dt); if vm > 0.0: cap = lerp_angle(cap, atan2(-d.x, -d.z), 1.0 - exp(-dt * 3.0))
	velocity.x = h.x; velocity.z = h.z; t_appui = 0.12 if libre and Input.is_action_just_pressed("saut") else maxf(t_appui - dt, 0.0); t_sol = 0.12 if sol else maxf(t_sol - dt, 0.0)
	if sol:
		if al.etat == "air" and velocity.y <= 0.1: _reception(q, s, f)
		if al.etat == "chute": return
		chute = 0.0; t_air = 0.0
	else: velocity.y = maxf(velocity.y - 19.0 * dt, -55.0); t_air += dt; chute = maxf(chute, -velocity.y)
	if not sol and t_air > 0.13 and al.etat in ["sol", "glisse"]: al.tombe()
	if t_appui > 0.0 and t_sol > 0.0 and t_roule <= 0.0 and t_bute <= 0.0: velocity.y = 6.4; floor_snap_length = 0.0; t_air = 0.2; t_appui = 0.0; t_sol = 0.0; chute = 0.0; al.saute(); Sons.son("pas_herbe", 0.25, 0.85)
	var av := Vector3(velocity.x, 0, velocity.z); move_and_slide(); var hs := World.height(global_position.x, global_position.z)
	if global_position.y < hs - 2.5 and not jeu.souterrain(global_position): global_position.y = hs + 0.1; velocity.y = 0.0
	if av.length() > (4.5 if al.etat == "glisse" else 6.4) and t_roule <= 0.0: # course en plein dans un mur
		for i in get_slide_collision_count(): var n := get_slide_collision(i).get_normal(); if absf(n.y) < 0.35 and n.dot(av.normalized()) < (-0.55 if al.etat == "glisse" else -0.80): bousculer(n * 2.2); break
func _glisse(dt: float, d: Vector3, g: float, h: Vector3, neige: bool, q: Vector3) -> Vector3: ## la pente l'emporte ; on dirige de côté, on freine en tirant vers l'arrière
	t_gl += dt; var s := h.length(); var f := h / s if s > 0.3 else Vector3(-sin(cap), 0, -cos(cap)); var co := Vector3(-f.z, 0, f.x); var pt := Vector2(np.x, np.z).length() / maxf(np.y, 0.3)
	freine = lerpf(freine, clampf(-d.dot(f), 0.0, 1.0) if g > 0.1 else 0.0, 1.0 - exp(-dt * 6.0)); var lat := d.dot(co) if g > 0.1 else 0.0
	h += Vector3(np.x, 0, np.z) * np.y * 11.0 * dt; h += co * lat * (4.0 + 0.45 * s) * dt; s = h.length()
	if s > 0.01: h = h / s * maxf(s - (1.5 + 0.022 * s * s + 6.5 * freine + (0.0 if neige else 9.0)) * dt, 0.0)
	h = h.limit_length(15.0); s = h.length(); if s > 0.6: cap = lerp_angle(cap, atan2(-h.x, -h.z), 1.0 - exp(-dt * 8.0))
	gros += s * dt * (1.0 + 2.0 * absf(lat) + 3.0 * freine)
	if q.distance_to(qg) > 0.30 and neige: for k in 2: var o := co * (0.13 * (2 * k - 1)); jeu.effets.trace(qg + o, q + o, np, 0.12, 0.95, true)
	if q.distance_to(qg) > 0.30: qg = q
	if gros > 0.9: gros = 0.0; jeu.effets.poussiere(q, h * 0.35 + co * -lat * 2.0, 1 + int(freine > 0.3 or absf(lat) > 0.5))
	if (t_gl > 0.5 and (s < 1.3 or (pt < 0.13 and s < 4.5))) or not neige: al.fin_glisse(s); t_bute = 0.30 if s > 6.0 else 0.0; freine = 0.0
	return h
func _reception(q: Vector3, s: float, f: Vector3) -> void: ## il amortit, roule ou s'étale selon la hauteur de chute
	var c := chute; if c < 1.2: al.touche(c); return
	if c > DUR: jeu.cam.secouer(0.6); jeu.effets.poussiere(q, Vector3.ZERO, 10); renverser(Vector3(velocity.x * 0.8, minf(c * 0.10, 2.4), velocity.z * 0.8)); return
	if c > ROULE and s > 2.8: t_roule = T_ROULE; al.roulade(); jeu.cam.secouer(minf(c * 0.018, 0.3)); jeu.effets.poussiere(q, f * 2.0, 5); Sons.son("heurt", 0.22, 1.25); return
	al.touche(c); var k := clampf(1.0 - (c - 5.0) * 0.07, 0.15, 1.0); velocity.x *= k; velocity.z *= k
	if c > 9.0: jeu.cam.secouer(minf(c * 0.03, 0.5)); jeu.effets.poussiere(q, Vector3.ZERO, 6); t_bute = minf((c - 9.0) * 0.05, 0.45)
func _chute(dt: float, B: Basis) -> void: ## le corps souple mène ; le personnage suit, puis se relève
	var c := al.culb; c.pas(dt); var b := c.bassin(); velocity = c.vitesse(); global_position = Vector3(b.x, b.y - 0.13, b.z); vue = lerpf(vue, 0.70, 1.0 - exp(-dt * 6.0))
	if c.choc > 3.5 and t_rep <= 0.0: t_rep = 0.16; jeu.cam.secouer(minf(c.choc * 0.022, 0.35)); Sons.son("heurt", clampf(c.choc * 0.05, 0.15, 0.7), randf_range(1.05, 1.3)); jeu.effets.poussiere(b, velocity * 0.2, 3)
	var we := World.water_y(b.x, b.z); var eau := World.height(b.x, b.z) < we - 1.3 and b.y < we + 0.1 and c.t > 0.5; var veut: bool = libre and c.t > 1.2 and c.touche and velocity.length() < 1.6 and (Cmd.mouvement().length() > 0.4 or Input.is_action_pressed("saut"))
	if eau: _fin_chute(B, b); p.R = al.p.R; nage = true; al.poser(); return
	if c.calme > 0.30 or veut or c.t > 7.0: _fin_chute(B, b)
func _fin_chute(_B: Basis, b: Vector3) -> void:
	var c := al.culb; var T := c._tronc(); var dos := T.z.y < 0.0; var a := T.y if not dos else -T.y; a.y = 0.0; if a.length() > 0.15: cap = atan2(-a.x, -a.z) # sur le dos, il se redresse vers ses pieds
	rq.collision_mask = 3; rq.from = b + Vector3.UP * 0.5; rq.to = b + Vector3.DOWN * 1.2; var h := get_world_3d().direct_space_state.intersect_ray(rq); global_position = h.position + Vector3.UP * 0.03 if not h.is_empty() else b - Vector3.UP * 0.13
	velocity = Vector3.ZERO; p.position = Vector3.ZERO; p.rotation.y = cap; forme.disabled = false; collision_layer = 4; reset_physics_interpolation(); p.reset_physics_interpolation(); al.releve(dos); t_rep = 1.8
func _vehicules() -> void: ## un véhicule qui le touche le bouscule ou le renverse, sans jamais le blesser
	if t_rep > 0.0 or nage: return
	var L: Array = [[jeu.mien, Vector3.INF]]; for a: Trafic.Auto in jeu.trafic.pres_: if a.veh and a.pos.distance_squared_to(global_position) < 90.0: L.append([a.veh, Vector3.INF if a.phys else a.dir * a.v])
	for x: Array in L:
		if not is_instance_valid(x[0]): continue
		var v: Vehicule = x[0]; if v.global_position.distance_squared_to(global_position) > 150.0: continue
		var vv: Vector3 = v.linear_velocity if x[1] == Vector3.INF else x[1]; var r := vv - velocity; if vv.length() < 1.2: continue
		var o := v.global_transform.affine_inverse() * (global_position + Vector3.UP * 0.7); if absf(o.x) > float(v.d.la) * 0.5 + 0.36 or absf(o.z) > float(v.d.l) * 0.5 + 0.42 or o.y < -0.2 or o.y > float(v.d.h) + 0.6: continue
		var e := global_position - v.global_position; e.y = 0.0; var f := vv.normalized(); if e.dot(f) < 0.0 and absf(o.z) > float(v.d.l) * 0.4: continue
		t_rep = 0.5; var k := r.length()
		if k > 3.2: Sons.son("heurt", clampf(k * 0.05, 0.3, 0.8), 0.95); jeu.cam.secouer(minf(k * 0.03, 0.5)); renverser(vv * 0.85 + e.normalized() * 1.2 + Vector3.UP * minf(1.0 + k * 0.16, 4.0))
		else: bousculer(vv + e.normalized() * 1.5)
		return
func _process(dt: float) -> void: Mes.deb(); _m_process(dt); Mes.fin("joueur image")
func _m_process(dt: float) -> void:
	if not visible: return
	if nage: p.regard = 0.0; p.maj(dt)
	else: al.maj(dt)
	p.couches_visibles(jeu.cam.global_position.distance_to(global_position) < 14.0 and jeu.cam.mode != 2); p.visible = jeu.cam.mode != 2
