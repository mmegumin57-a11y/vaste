class_name Avaries
## Bateaux, avions et hélicoptères : le vent les pousse, chaque famille s'abîme à sa façon, un bateau s'amarre à un quai, un hélicoptère se pose sur un toit.
static var vent := Vector3.ZERO # vent du moment, en m/s, écrit par jeu.gd
var v: Vehicule
var t := 0.0
var moteur := 1.0 # puissance restante : 1 en forme, 0 en panne
var panne := false
var aile := 0.0 # aile abîmée : négatif à gauche, positif à droite
var queue := 0.0 # rotor de queue abîmé, de 0 à 1
var elan := 1.0 # énergie gardée par le rotor quand le moteur s'arrête
var eau := 0.0 # eau dans la coque, de 0 à 1
var quai := 0.0; var bord := Vector3.ZERO; var bord_n := Vector3.ZERO; var tq := 0.0 # amarré, de 0 à 1 ; point et côté du quai
var dit := {}
func _init(o: Vehicule) -> void: v = o
func remise() -> void: moteur = 1.0; panne = false; aile = 0.0; queue = 0.0; elan = 1.0; eau = 0.0; quai = 0.0; dit.clear()
func dire(k: String, a: String, b := "") -> void: ## une seule fois par avarie
	if dit.has(k): return
	dit[k] = true; if v.joueur: v.avarie.emit(a, b)
func touche(p: Vector3, f: float) -> void: ## où l'appareil a été heurté
	if Vehicule.solide: return
	var x := p.x / maxf(float(v.d.la) * 0.5, 0.5); var z := p.z / maxf(float(v.d.l) * 0.5, 0.5)
	if v.genre == "avion" and absf(x) > 0.40:
		aile = clampf(aile + signf(x) * f * 0.035, -0.8, 0.8)
		if absf(aile) > 0.15: dire("aile", "Aile abîmée", "L’avion tire d’un côté")
	elif v.genre == "helico" and z > 0.45:
		queue = minf(queue + f * 0.05, 1.0)
		if queue > 0.15: dire("queue", "Rotor de queue touché", "L’appareil tourne tout seul")
func pas(dt: float) -> void: ## avant la physique de l'appareil
	t += dt; var libre := not Vehicule.solide and v.joueur
	match v.genre:
		"avion", "helico":
			if libre and not panne and v.degats > Conduite.PANNE: panne = true; dire("panne", "Moteur arrêté", "Plane et pose-toi" if v.genre == "avion" else "Descends doucement, puis monte juste avant le sol")
			elif libre and not panne and v.degats > Conduite.TOUSSE and v.moteur_on: dire("tousse", "Le moteur tousse", "Pose-toi vite")
			var but := 1.0
			if panne: but = 0.0
			elif v.degats > Conduite.TOUSSE: but = 1.0 - 0.85 * float(sin(t * 2.3) + sin(t * 5.1 + 1.0) + sin(t * 0.7) > lerpf(1.5, 0.4, clampf((v.degats - Conduite.TOUSSE) / 0.3, 0.0, 1.0))) # il se coupe et repart, sans rythme régulier
			moteur = move_toward(moteur, but, dt * 3.0)
		"bateau":
			var trou := maxf(v.degats - Conduite.VOIE_EAU, 0.0) if not Vehicule.solide else 0.0
			eau = clampf(eau + (trou * 0.10 * v.immerge if trou > 0.0 else -0.03) * dt, 0.0, 1.0); moteur = 1.0 - 0.75 * smoothstep(0.25, 1.0, eau); if eau > 0.05: dire("eau", "Voie d’eau", "Rentre au port ou répare")
			_quai(dt)
func souffle() -> Vector3: ## vent avec ses rafales
	if Vehicule.solide or not v.joueur: return Vector3.ZERO
	return vent * (0.75 + 0.35 * sin(t * 0.9) * sin(t * 0.37 + 1.0) + 0.15 * sin(t * 2.7))
func apres(dt: float) -> void: ## après la physique : vent et déséquilibres
	var w := souffle(); var B := v.global_basis; if moteur < 1.0 and v.genre != "bateau": v.regime *= 0.12 + 0.88 * moteur # le bruit et les cadrans suivent
	match v.genre:
		"avion":
			if v.au_sol > 1: return
			var ef := clampf(v.vit / (66.0 if v.d.has("jet") else v.vtop * 0.30), 0.0, 1.0); v.apply_central_force(B.x * w.dot(B.x) * 1.5 * ef * v.mass) # il dérive avec la masse d'air
			if aile != 0.0: v._couple(-B.z, aile * 3.2 * ef)
		"helico":
			if v.spool < 0.8 or v.au_sol > 0: return
			v.apply_central_force(w * v.mass * 0.16); if queue > 0.0: v._couple(B.y, queue * 5.0 * (0.8 + 0.2 * sin(t * 6.0)))
		"bateau":
			if v.immerge <= 0.0: return
			v.apply_central_force(w * v.mass * 0.045 * (1.0 - quai)); if eau > 0.02: v.apply_central_force(Vector3.DOWN * v.mass * 9.81 * 0.62 * eau - Vector3(v.linear_velocity.x, 0, v.linear_velocity.z) * v.mass * 0.5 * eau); v._couple(-B.z, eau * 1.3)
func descente(vy: float, vyr: float, haut: float, dt: float) -> float: ## hélicoptère sans moteur : il tombe en tournant, et l'élan du rotor amortit une seule fois
	if not panne: return vy
	if v.monte > 0.2: elan = maxf(elan - dt * 0.20, 0.0)
	else: elan = minf(elan + dt * 0.10 * float(vyr < -4.0), 1.0)
	return lerpf(-15.0, -1.2, elan) if v.monte > 0.2 else (-11.0 if haut > 0.5 else -2.0)
func sol_sous(p: Vector3) -> float: ## hauteur au-dessus de ce qu'il y a dessous : terrain, eau ou toit
	var bas := maxf(World.height(p.x, p.z), World.water_y(p.x, p.z)); v.q.from = p + Vector3.UP * 0.5; v.q.to = p + Vector3.DOWN * 45.0; var h := v.get_world_3d().direct_space_state.intersect_ray(v.q)
	return p.y - (maxf(bas, h.position.y) if not h.is_empty() else bas)
func _quai(dt: float) -> void: ## arrêté le long d'un ponton : les amarres le tiennent
	var vs := Vector2(v.linear_velocity.x, v.linear_velocity.z).length(); var pret := absf(v.gaz) < 0.05 and v.frein < 0.05 and absf(v.dir) < 0.2 and not Vehicule.solide
	if not pret or vs > 4.0:
		quai = move_toward(quai, 0.0, dt * 2.0)
		if quai == 0.0: dit.erase("quai")
	else:
		tq -= dt
		if quai < 0.05 and tq < 0.0:
			tq = 0.2; bord_n = Vector3.ZERO; var es := v.get_world_3d().direct_space_state; var m := 99.0; var y := World.vague(v.global_position.x, v.global_position.z); var c := v.global_position; c.y = y
			for sg: float in [-1.0, 1.0]:
				for h: float in [0.35, 0.75, 1.15]:
					var o := c + Vector3.UP * h; v.q.from = o; v.q.to = o + v.global_basis.x * sg * (float(v.d.la) * 0.5 + 2.4); var r := es.intersect_ray(v.q); if r.is_empty() or absf(r.normal.y) > 0.5 or not r.collider is StaticBody3D: continue
					var l: float = o.distance_to(r.position); if l < m: m = l; bord = r.position; bord_n = Vector3(r.normal.x, 0, r.normal.z).normalized()
		if bord_n != Vector3.ZERO: quai = move_toward(quai, 1.0, dt * 0.8)
	if quai > 0.0 and bord_n != Vector3.ZERO:
		var e := (v.global_position - bord).dot(bord_n) - float(v.d.la) * 0.5 - 0.35; var vh := Vector3(v.linear_velocity.x, 0, v.linear_velocity.z); v.apply_central_force((bord_n * clampf(-e * 1.4, -1.6, 1.6) - vh * 1.8) * v.mass * quai); v._couple(Vector3.UP, -v.angular_velocity.y * 2.5 * quai)
		if quai >= 1.0: dire("quai", "Amarré", "Accélère pour repartir")
