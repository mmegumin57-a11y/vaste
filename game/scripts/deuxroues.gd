class_name DeuxRoues
## Ce qui n'arrive qu'à moto : roue arrière et roue avant dosées, perte d'adhérence, chute avec glissade, figures en l'air.
var v: Vehicule
var leve := 0 # 1 : roue avant levée, -1 : roue arrière levée
var ang := 0.0; var va := 0.0; var ff := 0.0 # angle par rapport au sol (positif : nez en l'air), vitesse, couple qui compense l'appui de l'autre roue
var risque := 0.0 # de 0 à 1 : à 1, les pneus lâchent
var couche := 0.0; var t := 0.0; var debout := false # couchée à droite (1) ou à gauche (-1) ; temps par terre ; en train d'être relevée
var tenu := 0.0; var fait := 0.0 # durée et distance de la roue levée
var salto := 0.0; var pli := 0.0; var plane := 0.0; var plane_t := 0.0 # figures en l'air
var recu := -999 # moment de la dernière bonne réception : la fourche a talonné, ce n'est pas un accident
func seuil(f: float) -> float: return f * 2.2 if Engine.get_physics_frames() - recu < 40 and v.global_basis.y.y > 0.6 else f
var pied := 0.0 # pied posé par terre, de 0 à 1
var guidon: CollisionShape3D
func _init(o: Vehicule) -> void: v = o
func simple() -> bool: return Conduite.pilotage == 0 or Vehicule.solide ## conduite simple ou course : on ne tombe pas tout seul
func libere() -> void: ## plus personne au guidon, ou moto reposée ailleurs
	leve = 0; ang = 0.0; va = 0.0; ff = 0.0; risque = 0.0; salto = 0.0; pli = 0.0; plane = 0.0; plane_t = 0.0; tenu = 0.0; fait = 0.0
func remise() -> void: ## de nouveau sur ses roues
	libere(); couche = 0.0; debout = false; v.physics_material_override.friction = 0.25; if guidon: guidon.disabled = true
# --- roues levées ---
func roule(dt: float, lm: float, demande: float, N: Array[float]) -> void: ## lm : accélération que les pneus supportent ; demande : celle du virage
	if not v.joueur or v.wp.size() < 2: libere(); return
	var droite := absf(v.penche) < 0.30; var B := v.global_basis
	if leve == 0 and droite and v.air <= 0.0:
		if v.tang > 0.35 and v.gaz > 0.5 and v.vit > 1.5 and v.vit < v.vtop * 0.72 and v.main < 0.1: leve = 1; va = 0.9; ang = 0.0; tenu = 0.0; fait = 0.0
		elif v.tang < -0.35 and v.frein > 0.6 and v.vit > 7.0: leve = -1; va = -0.8; ang = 0.0; tenu = 0.0; fait = 0.0
	if leve != 0:
		var a := absf(ang); var s := float(leve); var u := va * s; var ac := 0.0; var aide: float = 1.0 if simple() else (0.28 if Conduite.pilotage == 1 else 0.0)
		if leve > 0: ac = 6.2 * (v.gaz - 0.45) * lerpf(1.0, 0.45, v.vit / v.vtop) + 2.6 * v.tang - 5.0 * (1.0 - a / Conduite.CABRE_EQ) - 17.0 * v.main - 5.0 * v.frein - 4.0 * smoothstep(0.55, 0.95, v.vit / v.vtop)
		else: ac = 8.0 * (v.frein - 0.5) * smoothstep(1.5, 8.0, v.vit) - 3.0 * v.tang - 5.0 * (1.0 - a / 0.85) - 9.0 * float(v.frein < 0.2)
		var haut := 0.70 if leve > 0 else 0.45
		ac -= maxf(a - haut, 0.0) * 40.0 * aide + maxf(u, 0.0) * smoothstep(haut * 0.4, haut, a) * 5.0 * aide # l'aide retient la moto près du point d'équilibre
		u += (ac - u * 1.3) * dt; if simple() and a > haut + 0.12: u = minf(u, 0.0)
		va = u * s; ang += va * dt; tenu += dt; fait += absf(v.vit) * dt
		if ang * s <= 0.0 and va * s <= 0.0: _repose()
		elif absf(ang) > (Conduite.CABRE_MAX if leve > 0 else 1.05): tomber(1.0 if randf() < 0.5 else -1.0, "arriere" if leve > 0 else "avant"); return
	ff = 0.0
	if leve != 0: var com := v.global_transform * v.center_of_mass; for i in 2: if N[i] > 0.0: ff -= (v.hit[i] - com).cross(v.hn[i] * N[i]).dot(B.x) / v.inert.x
	# trop penché pour l'adhérence, ou frein avant serré en plein virage
	if simple() or v.vit < 7.0 or v.air > 0.0: risque = 0.0; return
	var x := absf(demande) / maxf(lm, 0.1); var usage := sqrt(x * x + pow(0.75 * v.frein, 2.0) * smoothstep(0.3, 0.7, x)) + 0.5 * maxf(absf(v.derive) - 0.55, 0.0)
	var limite: float = Conduite.CHUTE_ADHERENCE[clampi(Conduite.pilotage, 0, 2)]
	risque = clampf(risque + ((usage - limite) * 13.0 if usage > limite else -2.2) * dt, 0.0, 1.0); v.glisse = maxf(v.glisse, risque * 0.9)
	if risque >= 1.0: tomber(signf(B.x.y) * -1.0 if absf(B.x.y) > 0.05 else signf(v.dir + 0.001), "glissade")
func _repose() -> void:
	if tenu > 1.4: v.figure.emit("Roue arrière" if leve > 0 else "Roue avant", "%s s · %d m" % [("%.1f" % tenu).replace(".", ","), fait])
	leve = 0; ang = 0.0; va = 0.0; ff = 0.0
# --- en l'air ---
func vole(dt: float, up: Vector3, w: Vector3) -> bool: ## figures ; renvoie vrai si la moto ne doit pas se remettre droite toute seule
	if not v.joueur: return false
	if leve != 0: leve = 0; ang = 0.0; va = 0.0; ff = 0.0
	risque = 0.0; if v.air < 0.12: return false
	var B := v.global_basis; if absf(v.tang) > 0.2: v._couple(B.x, v.tang * Conduite.FIGURE_TANGAGE)
	else: v._couple(B.x, -w.dot(B.x) * 3.2) # guidon relâché : la rotation s'arrête
	if absf(v.dir) > 0.3 and -B.x.y * signf(v.dir) < 0.62: v._couple(-B.z, v.dir * 8.0)
	salto += w.dot(B.x) * dt; pli = maxf(pli, absf(B.x.y)); plane = move_toward(plane, v.main if v.air > 0.2 else 0.0, dt * 4.5); if plane > 0.8: plane_t += dt
	return absf(v.tang) > 0.2 or absf(v.dir) > 0.3 and absf(B.x.y) < 0.70 or up.y < 0.1 and absf(salto) > 1.5
func atterrit(n: Vector3) -> void: ## réception : réussie, ou par terre
	if v.joueur and v.air > 0.35:
		var B := v.global_basis; if n.length() < 0.1: n = Vector3.UP
		var biais := maxf(absf(asin(clampf(-B.z.dot(n), -1.0, 1.0))), absf(angle_difference(atan2(-B.x.dot(n), B.y.dot(n)), v.penche)) * 0.85) if B.y.dot(n) > 0.0 else PI
		if not simple() and (biais > Conduite.RECEPTION or plane > 0.6): tomber(-signf(B.x.y + 0.001), "reception"); return
		var L: PackedStringArray = []
		var tours := int((absf(salto) + 1.1) / TAU); if tours > 0: L.append(("Salto arrière" if salto > 0.0 else "Salto avant") + (" × %d" % tours if tours > 1 else ""))
		if plane_t > 0.25: L.append("Plané")
		if pli > 0.5 and tours == 0 and v.air > 0.9: L.append("Moto couchée")
		if L.size() > 0: v.figure.emit(" + ".join(L), "%s s en l’air" % ("%.1f" % v.air).replace(".", ","))
	if v.air > 0.35: recu = Engine.get_physics_frames()
	salto = 0.0; pli = 0.0; plane_t = 0.0
# --- par terre ---
func tomber(c: float, sorte := "glissade") -> void:
	if couche != 0.0: return
	libere(); couche = c; t = 0.0; debout = false; v.physics_material_override.friction = 0.8; v.gaz = 0.0; v.frein = 0.0; v.turbo = false
	if guidon == null: guidon = CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.66, 0.10, 0.12); guidon.shape = b; guidon.position = Vector3(0, float(v.d.main[1]), float(v.d.main[2])); v.add_child(guidon)
	guidon.set_deferred("disabled", false); if sorte == "glissade": v.angular_velocity += Vector3.UP * -c * 0.8
	v.chute_moto.emit(sorte)
func relever() -> void: debout = couche != 0.0; t = 0.0
func par_terre(dt: float) -> void: ## couchée, elle glisse sur le flanc ; relevée, elle remonte sur ses roues
	t += dt; v.au_sol = 0; v.air = 0.0; v.penche = 0.0; v.derive = 0.0; v.regime = move_toward(v.regime, 0.0, dt * 0.8); for i in v.comp.size(): v.comp[i] = move_toward(v.comp[i], v.det * 0.4, dt); v.pat[i] = 0.0; v.rot[i] += v.vit / v.wr[i] * dt * maxf(1.0 - t * 0.4, 0.0)
	var B := v.global_basis; var up := B.y; var w := v.angular_velocity; var f := -B.z; f.y = 0.0; f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	if debout:
		var a := up.angle_to(Vector3.UP); if a < 0.12 or t > 2.5: if a > 0.5: v.redresser()
		if a < 0.12 or t > 2.5: v.angular_velocity = Vector3.ZERO; remise(); return
		var ax := up.cross(Vector3.UP); ax = ax.normalized() if ax.length() > 0.05 else f; var p := v.global_position; v.q.from = p + Vector3.UP * 1.0; v.q.to = p - Vector3.UP * 3.0; var h := v.get_world_3d().direct_space_state.intersect_ray(v.q); var so: float = h.position.y if not h.is_empty() else p.y
		v.angular_velocity = ax * clampf(a * 3.4, 0.7, 2.4); v.linear_velocity = Vector3(0, clampf((so + 0.34 * sin(minf(a, PI * 0.5)) + 0.03 - p.y) * 7.0, -2.5, 2.5), 0); return
	if t < 1.6 or up.y > 0.35 and t < 6.0: var tu := Vector3.UP.rotated(f, couche * 1.5); v._couple(f, up.cross(tu).dot(f) * 24.0 - w.dot(f) * 4.5)
	v._couple(Vector3.UP, -w.y * 0.6)
func repose(p: Vector3, s: float, _k: float) -> Vector3: ## où va le pied : sur le repose-pied, par terre à l'arrêt, ou tendu derrière en plein vol
	if s < 0.0 and pied > 0.01 and v.hit.size() > 1:
		var q := v.global_transform * Vector3(-0.40, 0, p.z - 0.10); var n: Vector3 = v.hn[1]; q.y = v.hit[1].y - (n.x * (q.x - v.hit[1].x) + n.z * (q.z - v.hit[1].z)) / maxf(n.y, 0.4); var l := v.to_local(q); l.x = absf(l.x); p = p.lerp(l + Vector3(0, 0.02, 0), smoothstep(0.0, 1.0, pied))
	return p.lerp(Vector3(0.12, float(v.d.siege[1]) + 0.42, 1.34), smoothstep(0.0, 1.0, plane)) if plane > 0.0 else p
