class_name CamJeu extends Camera3D
## Caméra de jeu : poursuite proche et large, première personne (au volant et à pied), secousses et champ selon la vitesse.
var cible: Node3D
var mode := 0 # 0 poursuite, 1 large, 2 première personne
var lac := 0.0; var tan_ := 0.0; var trauma := 0.0; var tt := 0.0; var yaw := 0.0; var pit := 0.0; var repos := 9.0; var pos := Vector3.ZERO; var fovc := 62.0; var dist := 6.0; var vl := Vector3.ZERO; var acc := Vector3.ZERO; var arriere := false; var br := FastNoiseLite.new(); var fixe := false; var coupe := true; var hab: Habitacle; var env_retro: Environment
func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; near = 0.10; far = 24000.0; cull_mask = 0x7FFFF; br.frequency = 1.0; process_priority = 10
var dehors := false # Rato monte ou descend : vue de dehors, même en vue conducteur
var k_f := 0.0; var d_f := 0.5; var X_f := Transform3D.IDENTITY; var fov_f := 60.0 # passage en douceur d'une vue à l'autre
func enchainer(d: float) -> void: k_f = 1.0; d_f = d; X_f = global_transform; fov_f = fov
func suivre(n: Node3D) -> void: cible = n; _hab(false); coupe = true; repos = 9.0; tan_ = 0.0
func _hab(o: bool) -> void:
	if not o: if is_instance_valid(hab): hab.queue_free()
	if not o: hab = null
	elif not is_instance_valid(hab) and cible is Vehicule: hab = Habitacle.neuf(cible); (cible as Vehicule).m.corps.add_child(hab)
var charg := 0.0; var ch_l := 4.0; var ch_h := 1.4; var roc := 0.0 # soucoupe : place laissée à la voiture portée ; avion : roulis de la caméra, en retard sur l'appareil
var k_sec := 1.0 # réglage « tremblements » (à zéro : ni coup de champ, ni horizon penché)
var coup := 0.0; var coup_l := 0.0; var pous := false; var pen := 0.0; var bas := 0.0 # départ du turbo, horizon penché, caméra basse
var part := 1.0; var gene := 0.0 # part de la distance voulue laissée par les obstacles, durée de la gêne
func secouer(f: float) -> void: trauma = minf(trauma + f, 1.0)
func _process(dt: float) -> void:
	if fixe or not is_instance_valid(cible): return
	tt += dt; trauma = maxf(trauma - dt * 1.5, 0.0); var r := Cmd.regard; Cmd.regard = Vector2.ZERO; if not Cmd.tactile: r += Vector2(Cmd.axe("rgauche", "rdroite") * (0.0 if cible is Vehicule and (cible as Vehicule).genre == "avion" else 1.0), Cmd.axe("vhaut", "vbas")) * dt * 2.6
	repos = 0.0 if r.length() > 0.0005 else repos + dt
	if cible is Vehicule: _vehicule(dt, r, cible)
	else: _pied(dt, r)
	if k_f > 0.0: k_f = maxf(k_f - dt / d_f, 0.0); var w := k_f * k_f * (3.0 - 2.0 * k_f); global_transform = global_transform.orthonormalized().interpolate_with(X_f.orthonormalized(), w); fov = lerpf(fov, fov_f, w); near = 0.1 if w > 0.0 and mode != 2 else near
	coupe = false; if (mode != 2 or not cible is Vehicule) and hab: _hab(false)
func _bruit(k: float) -> Vector3: return Vector3(br.get_noise_2d(tt * k, 0.0), br.get_noise_2d(tt * k, 50.0), br.get_noise_2d(tt * k, 99.0))
func _vehicule(dt: float, r: Vector2, v: Vehicule) -> void:
	var X := v.get_global_transform_interpolated(); var f := -X.basis.z; var vel := v.linear_velocity; var s := vel.length(); acc = acc.lerp((vel - vl) / maxf(dt, 0.001), 1.0 - exp(-dt * 6.0)); vl = vel; var L: float = v.d.l; var H: float = v.d.h; var fl := v.genre in ["avion", "helico", "motovolante", "jetpack", "soucoupe"] or v.en_vol
	var sou := v.genre == "soucoupe"
	if sou: # la soucoupe suit le regard : la caméra tourne librement, et vire doucement du côté où l'on glisse
		if coupe: lac = v.global_rotation.y
		lac = wrapf(lac - r.x - v.dir * dt * 0.75 * smoothstep(0.6, 1.6, repos), -PI, PI); v.vise = lac; r.x = 0.0; yaw = 0.0
	yaw = wrapf(yaw - r.x, -PI, PI); pit = clampf(pit - r.y, -1.1, 0.9); if repos > 1.4 and s > 2.0 or arriere: yaw = lerp_angle(yaw, 0.0, 1.0 - exp(-dt * 3.0)); pit = lerpf(pit, 0.0, 1.0 - exp(-dt * 3.0))
	var ref := 95.0 if v.genre != "avion" else v.vtop * 0.9; var k := clampf(s / ref, 0.0, 1.25); var sh: float = trauma * trauma * 0.35 + pow(k, 1.7) * Conduite.CAM_TREMBLE + Conduite.CAM_SOL * float(Sols.T[v.sol][5]) * 50.0 * float(v.au_sol > 0) * minf(s / 15.0, 1.0) + v.buffet * 0.05; sh *= k_sec
	if mode == 2:
		_hab(true); hab.maj(dt, env_retro); var e := hab.oeil; var B := X.basis; var la := B.transposed() * acc; e += Vector3(clampf(-la.x * 0.0022, -0.05, 0.05), clampf(-la.y * 0.0012, -0.03, 0.03), clampf(-la.z * 0.0022, -0.05, 0.05))
		if v.genre == "moto" or v.genre == "motovolante": B = B.orthonormalized().slerp(Basis.looking_at(f, Vector3.UP), 0.60)
		var ly := yaw - clampf(v.braq * 0.35, -0.2, 0.2) * float(not fl); if arriere: ly = PI
		global_transform = Transform3D(B * Basis(Vector3.UP, ly) * Basis(Vector3.RIGHT, pit - (0.075 if hab.vol else (0.28 if hab.guidon else 0.16))), X * e); global_basis = global_basis * Basis.from_euler(_bruit(9.0) * sh * 0.55); fovc = lerpf(fovc, 62.0 + (11.0 if hab.guidon else 0.0) + 17.0 * pow(k, 0.8) + (7.0 if v.pousse else 0.0), 1.0 - exp(-dt * 4.0)); fov = fovc; near = 0.03; return
	if v.pousse and not pous and s > 4.0 and coup < 0.08: coup = 1.0
	pous = v.pousse; coup *= exp(-dt * 1.7); coup_l = lerpf(coup_l, coup, 1.0 - exp(-dt * 16.0)); var ks := minf(k_sec, 1.0); var sol_: bool = v.genre in ["voiture", "moto", "quad"] and not v.en_vol
	var pv := clampf(-acc.dot(X.basis.x) * Conduite.CAM_PENCHE * (1.0 if v.genre == "voiture" else 2.0), -0.035, 0.035) * smoothstep(8.0, 25.0, s) * float(sol_ and v.au_sol > 0 and absf(yaw) < 0.3 and not arriere) * ks
	pen = 0.0 if coupe else lerpf(pen, pv, 1.0 - exp(-dt * 3.2)); bas = lerpf(bas, smoothstep(0.22, 0.75, k) * float(sol_ and mode == 0), 1.0 if coupe else 1.0 - exp(-dt * 2.0))
	near = 0.12; var vd := vel.normalized() if s > 5.0 else f; var rear := v.vit < -3.0; var dirv := f.lerp(vd, lerpf(0.45, Conduite.CAM_GLISSE, v.derape) if not rear else 0.0); if v.genre == "avion": dirv = f.lerp(vd, 0.3)
	var ty := atan2(-dirv.x, -dirv.z) if not sou else lac; if sou: dirv = Vector3.ZERO
	ty += clampf(v.tourne * Conduite.CAM_VIRAGE, -0.30, 0.30) * v.derape; lac = lerp_angle(lac, ty, 1.0 if coupe else 1.0 - exp(-dt * (lerpf(5.0, 8.5, minf(k, 1.0)) if v.genre != "avion" else 3.4))); var tp := asin(clampf(dirv.y, -0.95, 0.95)) * (0.85 if fl else 0.75); tan_ = lerpf(tan_, tp, 1.0 if coupe else 1.0 - exp(-dt * 4.0))
	var g := clampf(-acc.dot(f) * 0.012, -0.22, 0.34); var dd := (L * 1.05 + 2.1) * (1.0 if mode == 0 else 1.5) * (1.0 + k * 0.10) - g * 1.2; if v.genre == "avion": dd = L * 1.35 + 3.0
	elif v.genre == "helico": dd = L * 1.15 + 3.0
	elif v.eng: dd = float({"marcheur": 12.5, "jetpack": 4.3, "traineau": 9.4, "attelage": 7.6, "soucoupe": 9.8, "vis": 9.6}[v.genre]) * (1.0 if mode == 0 else 1.5) * (1.0 + k * 0.16) - g
	var ch: Vehicule = (v.eng as Soucoupe).charge if sou else null; if not is_instance_valid(ch): ch = null
	charg = lerpf(charg, 1.0 if ch else 0.0, 1.0 if coupe else 1.0 - exp(-dt * 2.2)); if ch: ch_l = float(ch.d.l); ch_h = float(ch.d.h) # la voiture portée doit tenir dans l'image, sous la soucoupe
	dd += charg * (3.2 + ch_l * 0.85 + ch_h * 0.8)
	dd += Conduite.CAM_ECHAPPE * coup_l * ks
	dist = lerpf(dist, dd, 1.0 if coupe else 1.0 - exp(-dt * 5.0)); var by := Basis(Vector3.UP, lac + yaw + (PI if arriere else 0.0)); var bp := Basis(Vector3.RIGHT, tan_ + pit - (0.17 if mode == 0 else 0.22) - charg * 0.10 + bas * Conduite.CAM_BASSE); var piv := X.origin + Vector3.UP * (H * 0.62 + 0.42 + L * 0.03) + (f * 1.3 if v.genre == "attelage" else (Vector3.UP * 0.6 if v.genre == "traineau" else Vector3.DOWN * charg * (0.7 + ch_h * 0.45))); var o := by * bp * Vector3(0, 0, dist); var c := piv + o
	var q := PhysicsRayQueryParameters3D.create(piv, c + o.normalized() * 0.35, 1); var h := v.get_world_3d().direct_space_state.intersect_ray(q) if not Engine.is_in_physics_frame() or true else {}
	var pl := 1.0 if h.is_empty() else clampf((h.position.distance_to(piv) - 0.35) / maxf(dist, 0.1), 0.1, 1.0); gene = gene + dt if pl < 1.0 else 0.0 # un poteau ou une branche qui passe à toute vitesse ne compte pas
	if coupe or pl < part and (s < 8.0 or v.genre in Engin.VOLE): part = pl
	elif pl < part: part = lerpf(part, pl, 1.0 - exp(-dt * 25.0)) if gene > 0.07 else part
	else: part = lerpf(part, pl, 1.0 - exp(-dt * 3.5)) # l'obstacle passé, la caméra recule en douceur
	c = piv + o * part
	if not World.en_tunnel(c): c.y = maxf(c.y, World.height(c.x, c.z) + 0.35)
	var we := World.water_y(c.x, c.z); if v.genre != "sousmarin" and World.height(c.x, c.z) < we: c.y = maxf(c.y, World.vague(c.x, c.z) + 0.45)
	var av := piv + f * (2.0 + s * 0.05) * (0.0 if absf(yaw) > 0.3 or arriere else 1.0); global_position = c; var ro := clampf(X.basis.x.y * (0.30 if fl else 0.10), -0.3, 0.3); if v.genre == "avion": roc = lerpf(roc, X.basis.x.y * 0.46, 1.0 if coupe else 1.0 - exp(-dt * 3.0)); ro = roc
	look_at(av if absf((av - c).normalized().y) < 0.98 else piv, Vector3.UP); global_basis = global_basis * Basis(Vector3.BACK, ro + pen) * Basis.from_euler(_bruit(8.0) * sh); global_position += _bruit(7.0) * sh * 0.5
	fovc = lerpf(fovc, Conduite.CAM_CHAMP + Conduite.CAM_VITESSE * pow(minf(k, 1.1), 0.8) + (Conduite.CAM_TURBO if v.pousse else 0.0), 1.0 if coupe else 1.0 - exp(-dt * 3.5)); fov = fovc + Conduite.CAM_COUP * coup_l * ks
var pied_y := 0.0; var pied_d := 3.1; var pied_p := 1.0; var bille := PhysicsShapeQueryParameters3D.new(); var sph: SphereShape3D = _sphere() # à pied : hauteur lissée, recul, part laissée par les murs
func _sphere() -> SphereShape3D: var s := SphereShape3D.new(); s.radius = 0.20; return s
func _corps(o: bool) -> void: ## Rato disparaît quand la caméra est collée à lui (dos au mur) ou en vue subjective
	if "p" in cible and cible.p is Node3D and cible.p.visible != o: cible.p.visible = o
func _pied(dt: float, r: Vector2) -> void:
	yaw = wrapf(yaw - r.x, -PI, PI); pit = clampf(pit - r.y, -1.25, 1.1); if coupe: lac = 0.0; yaw = cible.global_rotation.y; pit = -0.12
	var X := cible.get_global_transform_interpolated(); var B := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pit); var t := X.origin + Vector3.UP * (minf((cible as Joueur).vue, 1.62) if mode == 2 and not dehors else 1.62)
	if mode == 2 and not dehors: _corps(false); global_transform = Transform3D(B, t + Basis(Vector3.UP, yaw) * Vector3(0, 0.02, -0.12)); fov = 74.0; near = 0.05; return
	var J := cible as Joueur; t.y += J.vue - 1.62; pied_y = t.y if coupe or absf(t.y - pied_y) > 1.6 else lerpf(pied_y, t.y, 1.0 - exp(-dt * 13.0)); t.y = pied_y; var s := Vector2(J.velocity.x, J.velocity.z).length(); var kv := smoothstep(4.6, 7.8, s) # les trottoirs et les marches ne secouent pas l'image
	pied_d = lerpf(pied_d, (3.1 if mode == 0 else 4.6) + 0.45 * kv, 1.0 if coupe else 1.0 - exp(-dt * 3.0)); near = 0.1; var o := B * Vector3(0.42, 0.08, pied_d); var es := cible.get_world_3d().direct_space_state
	bille.shape = sph; bille.collision_mask = 1; bille.transform.origin = t; bille.motion = o; var h := es.cast_motion(bille); var pl: float = clampf(h[0], 0.0, 1.0) if h.size() > 0 else 1.0; if pl == 0.0: var rr := PhysicsRayQueryParameters3D.create(t, t + o, 1); var hr := es.intersect_ray(rr); pl = 1.0 if hr.is_empty() else clampf((t.distance_to(hr.position) - 0.25) / o.length(), 0.05, 1.0)
	pied_p = pl if coupe or pl < pied_p else lerpf(pied_p, pl, 1.0 - exp(-dt * 4.5)); var c := t + o * pied_p; c.y = maxf(c.y, World.height(c.x, c.z) + 0.25) if not World.en_tunnel(c) else c.y; pos = c; _corps(pos.distance_to(t) > 1.05 or J.occupe()); global_transform = Transform3D(B, pos); fovc = lerpf(fovc, 60.0 + 7.0 * kv, 1.0 - exp(-dt * 4.0)); fov = fovc; global_basis = global_basis * Basis.from_euler(_bruit(8.0) * trauma * trauma * 0.2)
