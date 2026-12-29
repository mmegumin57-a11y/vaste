class_name Pilote extends Node
## Conducteur automatique : suit une trajectoire en adaptant sa vitesse aux virages. Sert aux adversaires et aux essais.
var v: Vehicule
var P: PackedVector3Array
var prof: PackedFloat32Array
var vir: PackedFloat32Array # vitesse limite du virage seul
var boucle := false
var i := 0
var tour := 0
var niveau := 0.9 # part de l'adhérence utilisée
var vmax := 999.0
var ecart := 0.0 # décalage latéral voulu
var ecart_c := 0.0
var actif := true
var bloque := 0.0
var recule := 0.0
var fini := false
var autres: Array = []
var W := PackedFloat32Array() # demi-largeur du couloir et décalage de la trajectoire idéale
var E := PackedFloat32Array()
var mult := 1.0 # allure (équilibrage de course)
var rail := false # loin du joueur ou en vol : suit exactement la trajectoire, sans physique
var toujours_rail := false
var u := 0.0
var vr := 0.0
var roulis := 0.0
var sol: Sol
var rattrapages := 0
var elan := 0.0 # temps depuis le départ : chacun garde d'abord son couloir
var fant := 0.0 # fantôme : traverse les autres voitures juste après une remise en piste
static func course(ve: Vehicule, T: Dictionary, niv := 0.9) -> Pilote: ## T : tracé préparé (points tous les 4 m, couloir)
	var p := Pilote.new(); p.v = ve; p.P = T.P; p.W = T.W; p.E = T.E; p.boucle = T.b; p.niveau = niv; p._profil(); ve.add_child(p); return p
static func neuf(ve: Vehicule, pts: PackedVector3Array, b := false, niv := 0.9) -> Pilote:
	var p := Pilote.new(); p.v = ve; p.P = Reseau.lisse(pts, 4.0, b); p.boucle = b; p.niveau = niv; p._profil(); ve.add_child(p); p.i = Reseau.proche(p.P, ve.global_position) if ve.is_inside_tree() else 0; return p
var mu_ := 1.0; var hum_ := 0.0 # humidité du sol pour laquelle l'allure a été calculée
var ray := PackedFloat32Array() # rayon de chaque virage
func _ready() -> void: if v and "--course" in " ".join(OS.get_cmdline_user_args()): v.choc.connect(func(f: float, q: Vector3) -> void: if f > 4.0: var a := P[_k(i)]; var d := (P[_k(i + 1)] - a).normalized(); var g := q - a; journal.append([_k(i), int(v.vit * 3.6), "choc %.0f" % f, v.id, "av%.1f lat%.1f h%.1f auto%.1f" % [g.dot(d), g.dot(d.cross(Vector3.UP).normalized()) + (E[_k(i)] if not E.is_empty() else 0.0), g.y - d.y * g.dot(d), (v.global_position - a).dot(d.cross(Vector3.UP).normalized()) + (E[_k(i)] if not E.is_empty() else 0.0)]]))
func _profil() -> void: ## vitesse possible en chaque point : adhérence en virage, puis freinage à l'avance (ellipse d'adhérence)
	var n := P.size(); prof.resize(n); vir.resize(n); ray.resize(n); hum_ = Sols.hum; var A := PackedFloat32Array(); A.resize(n); var terrestre := v.genre in ["voiture", "quad", "moto"]; var mu: float = v.c.grip * niveau * (0.88 if v.genre == "moto" else 1.0); mu_ = mu; rentre = 0.26 if v.genre == "moto" else clampf((float(v.d.get("la", 1.9)) * 0.5 - 0.85) / 3.4 + 0.05, 0.05, 0.3)
	for k in n:
		var a := P[_k(k - 3)]; var b := P[k]; var c := P[_k(k + 3)]; var u := Vector2(b.x - a.x, b.z - a.z); var w := Vector2(c.x - b.x, c.z - b.z); var an := absf(u.angle_to(w)); var r := u.length() / maxf(an, 0.0004); A[k] = mu; ray[k] = r
		if terrestre and not Sols._p.is_empty(): Sols.lire(b, b.y > World.height(b.x, b.z) + 1.2, v.c.off); A[k] = mu * Sols.mu * (1.0 - 0.18 * Sols.flaque) * (1.0 - 0.20 * Sols.mou) # sol mou : la voiture élargit, il faut de la marge
		vir[k] = sqrt(A[k] * 9.81 * r); prof[k] = minf(vir[k], v.vtop * 1.2)
	for tours in 2:
		for k in range(n - 1, -1, -1):
			var s := prof[_k(k + 1)] if k + 1 < n or boucle else (999.0 if not boucle else 0.0); var q := minf(s / vir[k], 1.0); prof[k] = minf(prof[k], sqrt(s * s + 2.0 * maxf(A[k] * 7.4 - 9.81 * clampf((P[k].y - P[_k(k + 1)].y) * 0.25, 0.0, 0.3) * clampf((mu - A[k]) / mu * 3.0, 0.0, 1.0), 1.2) * 4.0 * sqrt(maxf(1.0 - q * q * q * q, 0.05))))
func _k(k: int) -> int: return posmod(k, P.size()) if boucle else clampi(k, 0, P.size() - 1)
func pt(k: int, e := 0.0) -> Vector3:
	var a := P[_k(k)]; if e == 0.0: return a
	var d := (P[_k(k + 1)] - P[_k(k - 1)]); d.y = 0.0; if not W.is_empty(): var q := _k(k); e = clampf(e, -W[q] - E[q], W[q] - E[q])
	return a + d.normalized().cross(Vector3.UP) * e
func _physics_process(dt: float) -> void:
	if not actif or not is_instance_valid(v): return
	if absf(Sols.hum - hum_) > 0.34: _profil() # la pluie arrive ou la route sèche : l'allure est recalculée
	if rail: _sur_rail(dt); return
	var p := v.global_position; var n := P.size()
	for z in 12: # avance sur la trajectoire
		var a := P[_k(i)]; var b := P[_k(i + 1)]; if (p - b).dot(b - a) > 0.0: i += 1; if boucle and i >= n: i -= n; tour += 1
		else: break
	if not boucle and i >= n - 3: fini = true
	elan += dt; ecart_c = move_toward(ecart_c, ecart, dt * lerpf(0.5, 2.2, smoothstep(3.0, 8.0, elan)))
	if fant > 0.0: _fantome(dt)
	var mo := v.genre == "moto"; var rm := 99.0; for j in 5: rm = minf(rm, ray[_k(i + j)])
	rm = maxf(rm, 1.0); var a0 := P[_k(i)]; var a1 := P[_k(i + 1)]; var t0 := clampf((p - a0).dot(a1 - a0) / maxf((a1 - a0).length_squared(), 0.01), 0.0, 1.0); var dl := minf(maxf(5.0 + absf(v.vit) * (0.42 if not mo else 0.78), 8.0), sqrt(3.4 * rm) + 1.7) # visée raccourcie dans les épingles pour ne pas couper le virage
	var fi := i + t0 + clampf(dl / 4.0, 1.2, 22.0); var c := ptm(int(fi)).lerp(ptm(int(fi) + 1), fi - floorf(fi)); var l := v.global_transform.affine_inverse() * c; var an := atan2(l.x, -l.z)
	if not mo: an = lerpf(atan(2.0 * v.emp * sin(an) / dl) * 1.3 / 1.9, an, smoothstep(16.0, 42.0, rm))
	var smax := minf(0.62, atan(v.emp * v.c.grip * 10.8 / maxf(v.vit * v.vit, 1.0)) + 0.125); v.dir = clampf(an * 1.9 / smax, -1.0, 1.0)
	if mo and v.vit > 3.0: _moto()
	var vt := minf(prof[_k(i + 1 + int(v.vit * 0.02))] * mult, vmax); var f := 0.0
	vt = minf(vt, _voie(dt, i + t0))
	if fini: v.gaz = 0.0; v.frein = 1.0 if v.vit > 0.5 else 0.0; v.main = 0.0; return
	if recule > 0.0: recule -= dt; v.gaz = 0.0; v.frein = 1.0; v.dir = -v.dir; v.main = 0.0; return
	f = vt - v.vit; v.gaz = clampf(f * 0.5, 0.0, 1.0) * (1.0 if not mo else 1.0 - 0.7 * pow(minf(v.vit / vir[_k(i + 1)], 1.0), 4.0)); v.frein = clampf(-f * 0.22 - 0.05, 0.0, 1.0); v.main = 0.0
	if v.vit < 1.2 and vt > 2.9: bloque += dt
	else: bloque = maxf(bloque - dt * 2.0, 0.0)
	if bloque > 1.8: recule = 1.3; bloque = -1.0; set_meta("rec", get_meta("rec", 0) + 1); if get_meta("rec") > 2: set_meta("rec", 0); remettre("bloqué")
	if p.distance_to(P[_k(i)]) > 40.0: remettre()
# --- choix du couloir ---
const COULOIRS := [0.0, -1.3, 1.3, -2.6, 2.6, -3.9, 3.9] # décalages essayés, en mètres
var couloir := 0.0 # couloir préféré quand la route est libre (duel : chacun le sien)
var t_voie := randf() * 0.12
var v_voie := 999.0
func _voie(dt: float, ici: float) -> float: ## huit fois par seconde : prend le couloir le moins gêné et renvoie la vitesse à ne pas dépasser derrière quelqu'un
	t_voie -= dt; if t_voie > 0.0: return v_voie
	t_voie = 0.12; v_voie = 999.0; var V: Array[Vector3] = [] # voisins : avance le long du tracé (m), écart latéral (m), vitesse (m/s)
	for o: Vehicule in autres:
		if o == v or not is_instance_valid(o) or o.global_position.distance_squared_to(v.global_position) > 6400.0: continue
		var q := o.global_position; var b := i; var bd := 1e9
		for z in range(-4, 21):
			var e := P[_k(i + z)].distance_squared_to(q)
			if e < bd: bd = e; b = i + z
		var t := P[_k(b + 1)] - P[_k(b - 1)]; t.y = 0.0; t = t.normalized(); var r := q - P[_k(b)]; V.append(Vector3((b - ici) * 4.0 + r.dot(t), r.dot(t.cross(Vector3.UP)), o.vit))
	if V.is_empty(): ecart = couloir; return v_voie
	var L: float = v.d.l; var large: float = float(v.d.la) * 0.5 + 1.25; var k := _k(i + 2); var g := -4.0; var dr := 4.0; var mieux := couloir; var cm := 1e9
	if not W.is_empty(): g = -W[k] - E[k]; dr = W[k] - E[k]
	for c: float in COULOIRS + [ecart_c, couloir]:
		if c < g or c > dr: continue
		var cout := 0.55 * absf(c - couloir) + 0.75 * absf(c - ecart_c)
		for n in V:
			var lat := absf(c - n.y); var dv := maxf(v.vit - n.z, 0.0)
			if lat < large and absf(n.x) < L + 0.8: cout += 40.0 * (1.0 - lat / large) + 8.0 # côte à côte : ne pas se rabattre
			elif lat < large and n.x > 0.0 and n.x < L + dv * 2.6 + 9.0: cout += 26.0 * (1.0 - lat / (large + 0.6)) / clampf((n.x - L) / maxf(dv, 1.0), 0.35, 3.0) # plus lent devant
		if cout < cm: cm = cout; mieux = c
	ecart = mieux
	for n in V: # pas la place de doubler : rester derrière sans toucher
		if n.x > L * 0.7 and n.x < 34.0 and absf(ecart_c - n.y) < large - 0.35: v_voie = minf(v_voie, maxf(n.z + (n.x - L - 1.2 - v.vit * 0.05) * 1.6, 3.0))
	return v_voie
var ie := 0.0 # correction intégrale de l'écart latéral (moto)
func ptm(k: int) -> Vector3: return pt(k, ecart_c - (E[_k(k)] * rentre if not E.is_empty() else 0.0)) # la moto penchée et les véhicules larges gardent de la marge à la corde
var rentre := 0.05
func _moto() -> void: ## suit la trajectoire en commandant l'accélération latérale (l'inclinaison)
	var s := maxf(v.vit, 6.0); var a := ptm(i); var b := ptm(i + 1); var t := b - a; t.y = 0.0; t = t.normalized(); var r := t.cross(Vector3.UP); var ey := (v.global_position - a).dot(r); var lv := v.linear_velocity; var tv := atan2(lv.dot(r), maxf(lv.dot(t), 2.0))
	var av := clampi(int(s * 0.38 / 4.0) + 1, 1, 9); var c0 := ptm(i + av - 2); var c1 := ptm(i + av); var c2 := ptm(i + av + 2); var u1 := Vector2(c1.x - c0.x, c1.z - c0.z); var u2 := Vector2(c2.x - c1.x, c2.z - c1.z); var k := u1.angle_to(u2) / maxf(u1.length(), 1.0)
	ie = clampf(ie + ey * get_physics_process_delta_time() * 1.6 / s, -0.15, 0.15) if absf(ey) < 2.5 and v.vit > 6.0 else 0.0; var dv := s * k + 2.1 * (-atan(clampf(ey, -6.0, 6.0) * 0.95 / s) - tv) - ie; v.dir = clampf(dv * s / maxf(v.amax, 0.5), -1.0, 1.0)
func en_rail(o: bool) -> void:
	if o == rail or (toujours_rail and not o): return
	rail = o
	if o:
		u = float(i); vr = maxf(v.vit, v.linear_velocity.length() if toujours_rail else 0.0); v.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; v.freeze = true
		if sol: sol.foyers.erase(v)
	else: v.freeze = false; v.linear_velocity = -v.global_basis.z * vr; v.angular_velocity = Vector3.ZERO; v.reset_physics_interpolation(); if sol and not v in sol.foyers: sol.foyers.append(v)
func _sur_rail(dt: float) -> void:
	var n := P.size(); var k := int(u); var vt := minf(prof[_k(k + 2)] * mult, vmax); var ac := minf(v.c.kw * (Conduite.WATT if v.genre in ["voiture", "quad", "moto"] else 900.0) * v.facteur / (maxf(vr, 6.0) * float(v.c.kg)), 9.0) * clampf(1.08 - vr / (v.vtop * 1.02), 0.0, 1.0); vr = move_toward(vr, vt, (ac if vt > vr else 9.5) * dt); ecart_c = move_toward(ecart_c, ecart, dt * 1.6)
	u += vr * dt / 4.0; if boucle and u >= n: u -= n; tour += 1
	if not boucle and u >= n - 3: u = n - 3.0; fini = true
	k = int(u); i = k; var f := u - k; var a := pt(k, ecart_c).lerp(pt(k + 1, ecart_c), f); var b := pt(k + 2, ecart_c).lerp(pt(k + 3, ecart_c), f); var d := b - a; if d.length() < 0.1: d = -v.global_basis.z
	var g := pt(k + 6, ecart_c) - a; var vira := Vector2(d.x, d.z).angle_to(Vector2(g.x, g.z)); var air := toujours_rail; roulis = lerpf(roulis, clampf(-vira * vr * 0.075, -1.25, 1.25) if air else 0.0, 1.0 - exp(-dt * 2.6)); var B := Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.BACK, roulis); if air: B = v.global_basis.orthonormalized().slerp(B, 1.0 - exp(-dt * 5.0))
	v.global_transform = Transform3D(B, a + (Vector3.ZERO if air else Vector3.UP * float(v.d.get("garde", 0.0)))); v.vit = vr; v.gaz = 1.0 if vt >= vr else 0.2; v.regime = lerpf(v.regime, 0.55 + 0.4 * vr / maxf(v.vtop, 1.0), dt * 3.0); v.spool = 0.9; v.braq = clampf(-vira * 0.4, -0.4, 0.4); for w in v.rot.size(): v.rot[w] += vr * dt / v.wr[w]
static var journal: Array = [] # [point, vitesse, raison] : pour régler les tracés
func remettre(r := "loin") -> void: rattrapages += 1; journal.append([_k(i), int(v.vit * 3.6), r, v.id]); _remet()
func _fantome(dt: float) -> void:
	fant -= dt; if fant > 0.0: return
	for o: Vehicule in autres: if o != v and is_instance_valid(o) and o.global_position.distance_to(v.global_position) < 6.0: fant = 0.2; return
	v.collision_layer = 2; v.collision_mask = 1 | 2 | 4
func _remet() -> void: fant = 2.0; v.collision_layer = 0; v.collision_mask = 1; var a := P[_k(i)]; var d := P[_k(i + 2)] - a; v.poser(a + Vector3(0, 0.7, 0), atan2(-d.x, -d.z)); recule = 0.0; bloque = 0.0
