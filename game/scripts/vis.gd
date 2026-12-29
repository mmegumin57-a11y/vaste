class_name Vis extends Engin
## Engin à vis (la Salamandre) : deux grandes vis à filets opposés, une par côté. Elles se vissent dans le sol mou : avancer, freiner et tourner viennent seulement de leur vitesse de rotation. Sur la route elles ne mordent pas et grattent ; tournées dans le même sens, elles roulent et l'engin part de côté. Il flotte sur l'eau et sur la lave.
enum {LAVE = 6, EAU, TASSEE, BOUE}
const PAS := 1.0; const RAYON := 0.50; const TIRANT := 0.42 # avancée d'un tour, rayon au bout des filets, enfoncement dans un liquide
# poussée (part du poids), tenue de côté, vitesse des vis (m/s), glissement de côté volontaire (m/s)
const SURF := {0: [0.42, 0.50, 7.8, 3.0], 1: [0.80, 0.72, 15.5, 1.5], 2: [0.88, 0.66, 18.5, 1.2], 3: [1.00, 0.74, 22.5, 1.1], 4: [0.66, 0.66, 12.5, 2.2], 5: [0.38, 0.46, 7.0, 3.0], LAVE: [0.95, 0.85, 16.0, 1.4], EAU: [0.42, 0.40, 8.5, 1.0], TASSEE: [0.78, 0.60, 17.0, 2.0], BOUE: [1.00, 0.80, 20.0, 1.1]}
var w: Array[float] = [0.0, 0.0]; var tour: Array[float] = [0.0, 0.0]; var lev: Array[float] = [0.0, 0.0]; var coups: Array[float] = [0.0, 0.0] # par vis : vitesse du filet, angle, levier, chocs reçus
var cote := 0.0; var chaleur := 0.0; var lave := 0.0; var dur := 0.0; var tempo := 0.0; var trc: Array[Vector3] = [Vector3.INF, Vector3.INF]; var gsol := 0.0 # vitesse de côté, vis chaudes (0 à 1), part dans la lave, part sur sol dur
func monter() -> void:
	v.center_of_mass = Vector3(0, 0.80, 0.05); v.det = 0.09; v.deb = 0.14; v.emp = 3.0; v._coque([[2.40, 1.28, 1.40, 0.40], [1.55, 1.06, 1.66, 0.90], [-1.95, 1.06, 1.70, 0.94], [-2.12, 1.16, 1.64, 0.78]]); v._boite(Vector3(1.22, 0.80, 1.45), Vector3(0, 2.02, 0.0)); v._boite(Vector3(1.10, 0.80, 0.55), Vector3(0, 2.0, 1.50)); v._boite(Vector3(0.56, 0.30, 3.4), Vector3(0, 0.94, 0.05))
	for s: float in [-1.0, 1.0]: # chaque vis est un fuseau : elle monte sur les obstacles par sa pointe
		var P := PackedVector3Array(); for q: Vector2 in [Vector2(-2.50, 0.09), Vector2(-1.62, 0.36), Vector2(1.62, 0.36), Vector2(2.52, 0.09)]: for i in 8: P.append(Vector3(s * 0.88 + cos(i * TAU / 8.0) * q.y, 0.52 + sin(i * TAU / 8.0) * q.y, q.x))
		var h := ConvexPolygonShape3D.new(); h.points = P; var n := CollisionShape3D.new(); n.shape = h; v.add_child(n)
	for z: float in [-1.6, 0.0, 1.6]: for x: float in [-0.88, 0.88]: v.flott.append(Vector3(x, 0.06, z))
	v.choc.connect(_touche)
func place() -> void: w = [0.0, 0.0]; cote = 0.0; chaleur = 0.0; trc = [Vector3.INF, Vector3.INF]
func _touche(f: float, p: Vector3) -> void: ## un gros choc de côté fausse la vis touchée : elle tourne mal, l'engin tire
	var l := v.global_transform.affine_inverse() * p; if f > 4.0 and l.y < 1.35: coups[1 if l.x > 0.0 else 0] += f
func fausse(i: int) -> float: return clampf((coups[i] - 14.0) / 40.0, 0.0, 0.55)
func _nature(i: int) -> int:
	var t := v.sty[i]; if t == Sols.NEIGE: return 3
	if v.sne[i] > 0.4: return TASSEE
	return BOUE if v.sbo[i] > 0.45 else t
func phys(dt: float) -> void:
	var B := v.global_basis; var up := B.y; var f := -B.z; var vel := v.linear_velocity; var wa := v.angular_velocity; var g := 9.81; var m := v.mass; var gp := v.global_position; var com := v.global_transform * v.center_of_mass; var s := vel.length(); var on := v.moteur_on and v.joueur; var av := absf(v.vit)
	if v.degats <= 0.0 and coups[0] + coups[1] > 0.0: coups = [0.0, 0.0] # réparé
	v.derive = atan2(vel.dot(B.x), maxf(av, 3.0)) if s > 3.0 else 0.0; v.glisse = 0.0
	# appuis : le sol, ou la lave qui porte les vis
	var kk := m * g / (6.0 * v.det); var zz := 1.15 * sqrt(kk * m / 6.0); v.au_sol = 0; var N: Array[float] = []; var nt: Array[int] = []; var nl := 0; lave = 0.0
	for i in 6:
		var n := v._susp(dt, i, kk, zz); var t := _nature(i) if n > 0.0 else 0; var p := v.global_transform * v.wp[i]; var y := Lave.niveau(p.x, p.z)
		if y > Lave.VIDE:
			var h := y - (p.y - RAYON)
			if h > 0.0 and h < 9.0: # la lave est trois fois plus lourde que l'eau : les vis s'y enfoncent à peine
				var pv := vel + wa.cross(p - com); var q := maxf(m * g / 6.0 * clampf(h / TIRANT, 0.0, 3.0) - pv.y * m * 0.9, 0.0); v.hit[i] = Vector3(p.x, y, p.z); v.hn[i] = Lave.normale(p.x, p.z); n = maxf(n, q) if n > 0.0 else q; t = LAVE; lave += 1.0 / 6.0; v.comp[i] = v.det
		N.append(n); nt.append(t); if n > 0.0: nl += 1
	var we := eau(gp.x, gp.z); var nage := v._flotte(2.4, 0.42) if we > gp.y - 0.3 else 0.0; v.immerge = nage
	if v.au_sol > 0: v._sous(v.sty[0])
	# ce que le sol permet, en moyenne sous les deux vis
	var mu := 0.0; var tn := 0.0; var vm := 0.0; var vc := 0.0; var nd := 0.0; dur = 0.0
	for i in 6:
		if N[i] > 0.0: var S: Array = SURF[nt[i]]; mu += S[0]; tn += S[1]; vm += S[2]; vc += S[3]; nd += 1.0; dur += float(nt[i] == 0 or nt[i] == 5)
	if nd > 0.0: mu /= nd; tn /= nd; vm /= nd; vc /= nd; dur /= nd
	if nage > 0.0 and nd < 6.0: var S: Array = SURF[EAU]; var k := 1.0 if nd == 0.0 else 0.6; mu = lerpf(mu, S[0], k); tn = lerpf(tn, S[1], k); vm = lerpf(vm, S[2], k); vc = lerpf(vc, S[3], k)
	elif nd == 0.0: vm = 12.0; mu = 0.0
	gsol = lerpf(gsol, vm, 1.0 - exp(-dt * 3.0)); vm = maxf(gsol, 5.0) * v.facteur * (1.0 - 0.30 * smoothstep(0.35, 1.0, v.degats))
	if v.turbo and v.nitro > 0.02 and v.gaz > 0.2 and v.a_nitro: v.pousse = true; v.nitro = maxf(v.nitro - dt * 0.2, 0.0); vm *= 1.35; mu *= 1.25
	# commandes : une vitesse pour chaque vis
	var gz := v.gaz * float(on); var fr := v.frein * float(on); var crabe := on and v.main > 0.1 and absf(v.dir) > 0.1 and av < 5.0; var cale := not on or v.main > 0.1
	var but := 0.0 if cale else (gz * vm if fr < 0.05 or gz > 0.05 else (0.0 if v.vit > 0.8 else -fr * vm * 0.55)); var ar := -1.0 if but < -0.1 or v.vit < -1.0 and but <= 0.0 else 1.0
	var piv := 0.0 if cale else v.dir * lerpf(3.4, 2.2, clampf(av / 14.0, 0.0, 1.0)) * ar * (0.7 + 0.3 * float(gz > 0.05 or av > 2.0)); v.braq = lerpf(v.braq, v.dir, 1.0 - exp(-dt * 8.0))
	for i in 2: var c := (but + piv * (1.0 if i == 0 else -1.0)) * (1.0 - fausse(i)); w[i] = move_toward(w[i], c, dt * (13.0 if fr > 0.05 or cale else (7.5 if absf(c) > absf(w[i]) else 5.0)))
	cote = lerpf(cote, v.dir * vc if crabe else 0.0, 1.0 - exp(-dt * 4.0)); var tir := (fausse(0) - fausse(1)) * clampf(av / 8.0, 0.0, 1.0) # une vis faussée : il tire de son côté
	v.regime = (0.20 + 0.72 * clampf(maxf(maxf(absf(w[0]), absf(w[1])) / maxf(vm, 1.0), absf(cote) / 3.0), 0.0, 1.0) * (0.55 + 0.45 * maxf(gz, fr))) if on else 0.0
	# poussée des filets et tenue de côté, vis par vis
	var arret := s < 0.6 and absf(but) < 0.05 and absf(piv) < 0.05 and absf(cote) < 0.05; v.pente = Vector3.ZERO; var hl := up * (v.center_of_mass.y * 0.62); var pmax: float = v.c.kw * 1000.0 * 0.8 * v.facteur / 6.0; var pat := 0.0
	for i in 6:
		if N[i] <= 0.0: continue
		var n := v.hn[i]; v.pente += n; var d := (f - n * f.dot(n)).normalized(); var r := d.cross(n); var pv := vel + wa.cross(v.hit[i] - com); var a := pv.dot(d); var b := vel.dot(r); var mw := N[i] / g; var S: Array = SURF[nt[i]]; var gl := w[i % 2] - a; pat = maxf(pat, absf(gl))
		var fx := clampf(gl * mw / dt * 0.10, -minf(float(S[0]) * N[i], pmax / maxf(absf(a), 3.0)), minf(float(S[0]) * N[i], pmax / maxf(absf(a), 3.0))); if arret: fx += clampf(d.y * m * g / 6.0, -0.9 * N[i], 0.9 * N[i]) # à l'arrêt les filets tiennent la pente
		var fy := clampf((cote - b) * mw / dt * 0.16, -float(S[1]) * N[i], float(S[1]) * N[i]); if arret: fy += clampf(r.y * m * g / 6.0, -0.5 * N[i], 0.5 * N[i])
		v.apply_force(n * N[i], v.hit[i] - gp); v.apply_force(d * fx + r * fy, v.hit[i] + hl - gp)
	if nage > 0.0: var fp := f; fp.y = 0.0; var vh := Vector3(vel.x, 0, vel.z); v.apply_central_force(fp * clampf(((w[0] + w[1]) * 0.5 - v.vit) * m * 1.1, -m * 3.6, m * 3.6) * nage - B.x * (vel.dot(B.x) - cote) * m * 1.5 * nage - vh * m * 0.06 * nage)
	if s > 2.0: v.glisse = clampf(absf(vel.dot(B.x) - cote) / 7.0, 0.0, 1.0)
	# cap : la différence entre les deux vis fait pivoter, même sur place
	var kt := maxf(nd / 6.0, nage); var tx := (-(w[0] - w[1]) * 0.5 / 0.88 * lerpf(0.42, 0.20, clampf(av / 16.0, 0.0, 1.0)) * lerpf(1.0, 0.72, dur) + tir * 0.5) * v.R.agile
	var lim := maxf(tn, 0.3) * g * 1.12 / maxf(av, 2.0); tx = clampf(tx, -lim, lim) # pas plus vite que la tenue de côté ne le permet
	if kt > 0.0: v.air = 0.0; v._couple(up, clampf((tx - wa.dot(up)) * 7.0, -5.0, 5.0) * kt); v._couple(f, -wa.dot(f) * 3.2); v._couple(B.x, -wa.dot(B.x) * 3.0)
	else: v.air += dt; var ax := up.cross(Vector3.UP); v._couple(ax.normalized() if ax.length() > 1e-3 else up, ax.length() * 3.5); v._couple(f, -wa.dot(f) * 1.6); v._couple(B.x, -wa.dot(B.x) * 1.6)
	if nage > 0.0 and nd < 3.0 or lave > 0.3: var nn := Lave.normale(gp.x, gp.z) if lave > 0.3 else Vector3.UP; var ax := up.cross(nn); v._couple(ax.normalized() if ax.length() > 1e-3 else up, ax.length() * 13.0)
	if up.y < 0.3 and s < 4.0:
		v.retourne += dt
		if v.retourne > 1.6: v.redresser()
	else: v.retourne = 0.0
	chaleur = clampf(chaleur + dt * (0.22 * lave if lave > 0.0 else (-0.55 if nage > 0.2 else (-0.16 if v.surface == 3 else -0.05))), 0.0, 1.0)
	_projections(dt, N, nt, nage, vel, s, pat)
func _projections(dt: float, N: Array[float], nt: Array[int], nage: float, vel: Vector3, s: float, pat: float) -> void: ## ce que les filets arrachent et rejettent sur les côtés
	tempo += dt; var e := effets(); if e == null or tempo < 0.024: return
	tempo = 0.0; var B := v.global_basis; var hq := World.hq; var tr := maxf(absf(w[0]), absf(w[1])) + absf(cote); if tr < 0.4: trc = [Vector3.INF, Vector3.INF]; return
	var k := clampf(tr / 14.0, 0.12, 1.0); var ch := chaleur
	for i in 2:
		var z := randf_range(-1.7, 1.9); var j := i + 2 * clampi(int((z + 1.7) / 1.2), 0, 2); var sg := -1.0 if i == 0 else 1.0; var q := v.global_transform * Vector3(sg * randf_range(1.02, 1.36), 0.10, z); var dv := vel * 0.35 + B.x * sg * (0.5 + 1.9 * k) + B.z * (0.4 + 1.5 * k)
		if N[j] > 0.0:
			q.y = v.hit[j].y + 0.08
			match nt[j]:
				LAVE: Lave.gicle(e, q, dv, 0.55 + 0.7 * k)
				3, TASSEE: e.emettre(2, q, dv + Vector3.UP * (0.9 + 2.0 * k) + e._a(0.3), 0.20, 1.0 + 1.1 * k, 1.1, Color(0.95, 0.97, 1.0, 0.30 + 0.45 * k), -1.8, 1.4)
				BOUE:
					for _n in 2: e.emettre(1, q, dv + Vector3.UP * (1.2 + 2.0 * k) + e._a(0.5), 0.05, 0.16, 0.7, Color(0.17, 0.12, 0.075, 0.95), -7.0, 0.4)
				0, 5: if randf() < 0.25 + 0.5 * k * float(pat > 0.6 or absf(cote) > 0.5): e.emettre(5, q, vel * 0.5 + B.x * sg * randf_range(0.5, 2.0) + Vector3.UP * randf_range(0.4, 1.7), 0.014, 0.01, randf_range(0.2, 0.5), Color(1.0, 0.72, 0.32, 0.9), -9.0, 0.4)
				_: e.emettre(1, q, dv + Vector3.UP * (0.5 + 1.0 * k) + e._a(0.3), 0.20, 0.9 + 1.1 * k, 1.2, Color(Effets.TON[2 if nt[j] == 2 else 1], 0.16 + 0.30 * k), -0.9, 1.5)
			# deux sillons continus derrière les vis
			var ar := 4 + i; var p := v.hit[ar]
			if N[ar] > 0.0 and nt[ar] != LAVE:
				if trc[i] == Vector3.INF or trc[i].distance_to(p) > 3.5: trc[i] = p
				elif trc[i].distance_to(p) > 0.45: e.trace(trc[i], p, v.hn[ar], 0.62, (0.30 if nt[ar] in [0, 5] else 0.85), not nt[ar] in [0, 5]); trc[i] = p
			else: trc[i] = Vector3.INF
		if nage > 0.1:
			var o := v.global_transform * Vector3(sg * 0.95, 0.3, randf_range(0.2, 2.3)); o.y = World.vague(o.x, o.z) + 0.05; e.emettre(3, o, dv + Vector3.UP * (1.0 + 2.2 * k), 0.12, 0.8, 0.7, Color(0.92, 0.96, 1.0, 0.45 * k + 0.15), -7.0, 0.8); if s > 1.0: e.emettre(4, o, Vector3.ZERO, 0.7, 2.8, 2.4, Color(1, 1, 1, 0.6), 0.0, 0.0)
	if ch > 0.25 and (nage > 0.1 or v.surface == 3 and v.au_sol > 0): # les vis brûlantes font bouillir l'eau et fondre la neige
		if randf() < (0.55 if hq else 0.4): e.emettre(0, v.global_transform * Vector3(randf_range(-1.3, 1.3), 0.4, randf_range(-1.8, 1.9)), vel * 0.4 + Vector3.UP * randf_range(1.0, 2.6), 0.4, 2.6, 1.7, Color(0.95, 0.96, 0.98, 0.20 * ch), 0.7, 1.0)
		if randf() < 0.05: son("decharge", 0.22, v.global_position, 0.6)
func image(dt: float) -> void:
	var q := v.m.pieces; if not q.has("vis0"): return
	for i in 2:
		var h := -1.0 if i == 0 else 1.0; var a := (-h * w[i] * TAU / PAS - cote / RAYON) * dt; a = clampf(a, -1.0, 1.0); tour[i] = fposmod(tour[i] + a, TAU) # au-delà, l'œil verrait les filets tourner à l'envers
		var fa := fausse(i); var n: Node3D = q["vis%d" % i]; n.position = p3(v.d.pieces[i].p); n.basis = Basis(Vector3.UP, 0.035 * fa * sin(tour[i])) * Basis(Vector3.RIGHT, 0.035 * fa * cos(tour[i])) * Basis(Vector3.BACK, tour[i])
		lev[i] = lerpf(lev[i], clampf(w[i] / 14.0, -0.8, 1.0) * 0.36 if v.joueur else 0.0, 1.0 - exp(-dt * 10.0)); (q["levier%d" % i] as Node3D).basis = Basis(Vector3.RIGHT, -lev[i])
	v.m.mat.set_shader_parameter("rouge", chaleur)
func tenir(c: Perso, dt: float) -> void: ## une main sur chaque levier, qui suivent leur vis
	super(c, dt)
	for i in 2:
		var k := "G" if i == 0 else "D"; var P: Dictionary = Modele.prise(v.id); if P.has(k) and c.os: c.tenir("main" + k, P[k], Basis(Vector3.RIGHT, -lev[i]), p3(v.d.pieces[2 + i].p))
func sortie() -> String:
	return "Pas ici : c’est de la lave" if lave > 0.0 else ""
