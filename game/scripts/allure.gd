class_name Allure
## Démarche de Rato à pied : chaque pied se pose à un endroit précis du sol et y reste jusqu'au pas suivant. Le reste du corps suit : bassin, buste, bras, tête, queue, oreilles.
const PORTEE := 0.796 # hanche à cheville, jambe presque tendue
const CHEV := 0.088 # hauteur de la cheville, semelle à plat
const BOUT := Vector3(0, 0, -0.15); const TALON := Vector3(0, 0, 0.05) # appuis de la semelle, vus de la cheville
class Pied:
	var p := Vector3.ZERO; var n := Vector3.UP; var yaw := 0.0; var a := 0.0 # point du sol sous la cheville, normale, cap, inclinaison (+ : talon levé)
	var appui := true; var s := 1.0; var d0 := Vector3.ZERO; var y0 := 0.0; var a0 := 0.0; var but := Vector3.ZERO; var y1 := 0.0; var mode := 0; var bn := Vector3.UP; var haut := 0.0
var j: Joueur
var p: Perso
var pieds: Array[Pied] = [Pied.new(), Pied.new()]
var etat := "sol" # sol, air, roule, chute, leve, glisse, grimpe, rampe, nage
var ph := 0.0; var bouge := false; var u := 0.0; var amp := 0.0; var tt := 0.0
var va := Vector3.ZERO; var acc := Vector3.ZERO; var tour := 0.0; var capa := 0.0
var ycorps := 0.0; var pbas := 0.0; var bas := 0.0; var res := 0.0; var res_v := 0.0 # hauteur lissée du sol, descente du bassin, ressort des genoux
var pen := Vector2.ZERO; var elan := 0.0; var torse := Vector2.ZERO; var torse_v := Vector2.ZERO; var equi := 0.0; var t_gli := 0.0; var pen_gl := 0.0; var frein := 0.0; var tete := Vector2.ZERO; var souffle := 0.0; var bute := 0.0
var t_air := 0.0; var meneur := 0; var t_rou := 0.0; var t_lev := 0.0; var dos_ := false
var k := 0.0; var kd := 0.15; var Rf: Array[Quaternion] = []; var Tf := Vector3.ZERO # fondu depuis la pose précédente
var tq := PackedVector2Array(); var ore := Vector3.ZERO; var ore_v := Vector3.ZERO; var tic := 0.0
var geste := ""; var tg := 0.0; var tr := 5.0; var rng := RandomNumberGenerator.new()
var culb: Culbute
var glisse_max := 0.0 # essai : plus grand glissement d'un pied posé
func _init(jo: Joueur) -> void: j = jo; p = jo.p; tq.resize(6); rng.seed = 11; Gestes.charger(p.J)
func fondu(d: float) -> void: Rf = p.R.duplicate(); Tf = p.T; k = 1.0; kd = d
var acr := 0.0; var pousse := 1.0; var pr_nage := Vector3.ZERO # accroupi, élan de chaque brasse, [à plat, plongée, crawl]
var mains: Array[Pied] = [Pied.new(), Pied.new()]
func sorti(d: float, court: bool) -> void: ## retour à la marche ; court : il continue sur sa lancée
	_debout(d); bas = 0.0; if court: bouge = true; ph = -0.5
func poser() -> void: ## remet tout à zéro après un déplacement brusque
	Controle.avant = []; Ra = []; var X := p.global_transform; ycorps = X.origin.y; va = Vector3.ZERO; acc = Vector3.ZERO; capa = j.cap; bas = 0.0; pbas = 0.0; res = 0.0; res_v = 0.0; etat = "sol"; k = 0.0; bute = 0.0; geste = ""; elan = 0.0; torse = Vector2.ZERO; torse_v = Vector2.ZERO; equi = 0.0
	for g in 2: var f := pieds[g]; f.appui = true; f.s = 1.0; f.a = 0.0; f.p = X * Vector3((2 * g - 1) * 0.10, 0, 0.02); f.yaw = j.cap; _sol(f.p, f); f.p = f.but; f.n = f.bn
func _sol(q: Vector3, f: Pied) -> void: ## sol sous un point : range la hauteur et la normale dans le pied
	var Q := j.rq; Q.from = q + Vector3.UP * 0.55; Q.to = q + Vector3.DOWN * 0.75; Q.collision_mask = 3; var h := j.get_world_3d().direct_space_state.intersect_ray(Q)
	if h.is_empty(): f.but = Vector3(q.x, j.global_position.y, q.z); f.bn = Vector3.UP
	else: f.but = h.position; f.bn = h.normal if (h.normal as Vector3).y > 0.5 else Vector3.UP
const PAS := ["marche", "presse", "course", "sprint"]; const VPAS := [1.18, 1.94, 3.39, 7.52] # allures relevées et leur vitesse
var vs := 0.0; var cyc := 1.3; var duree := 0.65; var ech := 1.0; var pc := [Vector3.ZERO, Vector3.ZERO]; var recu := 9.0; var recu_f := 0.0; var v_leve := Vector3.ZERO # vitesse lissée, longueur du cycle, part au sol, ampleur, points de pose, réception en cours
var qa := Gestes.vide(); var qb := Gestes.vide(); var qc := Gestes.vide()
func _allure(x: float, Q: Array[Quaternion]) -> Vector3: ## la démarche à cette vitesse : deux allures voisines mélangées, plus la marche accroupie
	var i := 0; while i < 2 and vs > VPAS[i + 1]: i += 1
	var w := clampf((vs - VPAS[i]) / (VPAS[i + 1] - VPAS[i]), 0.0, 1.0); var A: Gestes.Prise = Gestes.P[PAS[i]]; var B: Gestes.Prise = Gestes.P[PAS[i + 1]]; var T := Gestes.lire(PAS[i], x, Q)
	if w > 0.001: T = T.lerp(Gestes.lire(PAS[i + 1], x, qa), w); Gestes.meler(Q, qa, w)
	var c := lerpf(A.av, B.av, w); duree = lerpf((A.app[0][1] + A.app[1][1]) * 0.5, (B.app[0][1] + B.app[1][1]) * 0.5, w); pc[0] = A.pose[0].lerp(B.pose[0], w); pc[1] = A.pose[1].lerp(B.pose[1], w)
	if acr > 0.005:
		A = Gestes.P.accroupi; B = Gestes.P.tapi; var Ta := Gestes.lire("accroupi", x, qa).lerp(Gestes.lire("tapi", x, qb), 0.55); Gestes.meler(qa, qb, 0.55); Gestes.meler(Q, qa, acr); T = T.lerp(Ta, acr); c = lerpf(c, 1.22, acr); duree = lerpf(duree, 0.68, acr); for g in 2: pc[g] = (pc[g] as Vector3).lerp((A.pose[g] as Vector3).lerp(B.pose[g], 0.55), acr)
	ech = clampf(0.45 + 0.55 * vs / 1.1, 0.45, 1.0) if vs < 1.1 else 1.0; cyc = c * ech; return T
func maj(dt: float) -> void:
	if dt <= 0.0: return
	tt += dt; var X := p.get_global_transform_interpolated(); var I := X.affine_inverse(); var v := j.velocity; var vh := Vector3(v.x, 0, v.z); var s := vh.length()
	var dv := (vh - va) / maxf(dt, 0.001); acc = acc.lerp(dv.limit_length(30.0), 1.0 - exp(-dt * 9.0)); va = vh; var dc := wrapf(j.cap - capa, -PI, PI) / dt; capa = j.cap; tour = lerpf(tour, clampf(dc, -9.0, 9.0), 1.0 - exp(-dt * 10.0))
	u = lerpf(u, smoothstep(1.7, 4.3, s), 1.0 - exp(-dt * 8.0)); amp = lerpf(amp, clampf(s / 0.9, 0.0, 1.0), 1.0 - exp(-dt * 10.0)); souffle = move_toward(souffle, 1.0 if s > 6.5 else 0.0, dt * (0.10 if s > 6.5 else 0.07)); bute = maxf(bute - dt * 1.7, 0.0)
	var Q: Array[Quaternion] = []; Q.resize(p.J.size()); Q.fill(Quaternion.IDENTITY); var T := Vector3.ZERO
	match etat:
		"chute": T = culb.pose(p, I, Q)
		"leve": T = _leve(dt, Q)
		"roule": T = _roule(dt, Q)
		"air": T = _air(dt, X, I, Q)
		"glisse": T = _glisse(dt, X, I, Q, s)
		"grimpe": T = j.esc.pose(dt, X, I, Q)
		"rampe": T = _rampe(dt, X, I, Q, vh, s)
		"nage": T = _nage(dt, X, Q, v, s)
		_: T = _marche(dt, X, I, Q, vh, s)
	if etat in ["sol", "air", "leve"]: _recule(dt, X, Q, T); T += I.basis * rec
	if etat != "chute": _queue(dt, Q, v, s)
	if k > 0.0:
		k = maxf(k - dt / kd, 0.0); var w := k * k * (3.0 - 2.0 * k); T = T.lerp(Tf, w)
		for i in Q.size(): Q[i] = Q[i].slerp(Rf[i], w)
	if p.os: # mains et visage selon ce qu'il vit
		p.os.prise = {"chute": -0.9, "air": -0.55, "glisse": -0.8, "roule": 0.7, "leve": -0.35, "rampe": -0.45, "nage": -0.25, "grimpe": 0.1}.get(etat, 0.55 * u); p.os.souffle = souffle; p.os.gueule = {"chute": 0.26, "air": 0.10 if t_air > 0.5 else 0.0, "glisse": 0.07}.get(etat, 0.0); p.os.tend = 0.62 if etat == "roule" else (0.0 if etat in ["chute", "air", "glisse"] else NAN); if etat != "grimpe" and j.visible: p.os.ferm[0] = NAN; p.os.ferm[1] = NAN
	if Ra.size() == Q.size(): # aucun membre ne bouge plus vite qu'un vrai : un changement brusque s'étale sur quelques images
		var vm := 23.0 * dt; for i in range(1, 17): var an := Ra[i].angle_to(Q[i]); if an > vm: Q[i] = Ra[i].slerp(Q[i], vm / an)
	if etat != "nage" and (etat != "grimpe" or j.esc.genre in ["monte", "bloc", "passe"]): _degage(Q, T)
	Ra = Q.duplicate()
	if Controle.actif: Controle.voir(self, Q, T, dt)
	_oreilles(dt, X, v); p.poser(Q, T)
var rec := Vector3.ZERO; var Ra: Array[Quaternion] = [] # recul devant un mur ; pose de l'image précédente
func _recule(dt: float, X: Transform3D, Q: Array[Quaternion], T: Vector3) -> void: ## collé à un mur, la tête et les mains restent du bon côté : le corps se tient un peu en arrière
	var r := Q[0]; var O := p.J[0] + T; for i in 4: O += r * (p.J[i + 1] - p.J[i]); r = r * Q[i + 1]
	var nez := X * (O + r * Vector3(0, 0.06, -0.21)); var c := X * Vector3(0, 0, 0); c.y = nez.y; var but := Vector3.ZERO; var d := nez - c; var L := d.length()
	if L > 0.05: j.rq.collision_mask = 3; j.rq.from = c; j.rq.to = c + d / L * (L + 0.06); var h := j.get_world_3d().direct_space_state.intersect_ray(j.rq); if not h.is_empty() and absf(h.normal.y) < 0.6: but = -d / L * minf(L + 0.06 - c.distance_to(h.position), 0.45)
	rec = rec.lerp(but, 1.0 - exp(-dt * (22.0 if but.length() > rec.length() else 7.0)))
# --- au sol ---
func _decolle(g: int) -> void:
	var f := pieds[g]; f.appui = false; f.s = 0.0; f.d0 = f.p; f.y0 = f.yaw; f.a0 = f.a; f.haut = f.p.y; f.y1 = f.p.y; f.mode = 0
func _atterrit(g: int, s: float) -> void:
	var f := pieds[g]; f.appui = true; f.s = 1.0; f.p = f.but; f.n = f.bn; j.pas(f.p, f.n, f.yaw, g, s)
func _libre(o: Vector3, r: Vector3, vh: Vector3) -> Vector3: ## un pied ne se pose pas dans un mur
	var d := Vector3(r.x - o.x, 0, r.z - o.z); if d.dot(vh) <= 0.0: return r
	var L := d.length(); d /= maxf(L, 0.01); var h := o + Vector3.UP * 0.52; j.rq.collision_mask = 3; j.rq.from = h; j.rq.to = h + d * (L + 0.19); var k := j.get_world_3d().direct_space_state.intersect_ray(j.rq)
	if k.is_empty() or absf(k.normal.y) > 0.5: return r
	var m := maxf(h.distance_to(k.position) - 0.19, 0.0); return Vector3(o.x + d.x * m, r.y, o.z + d.z * m)
func _degage(Q: Array[Quaternion], T: Vector3) -> void: ## dernière vérification : un pied ou une main entré dans le décor en ressort
	var X := p.get_global_transform_interpolated(); var I := X.affine_inverse(); var W := j.get_world_3d().direct_space_state; j.rq.collision_mask = 3
	for o: int in ([11, 14] if etat == "grimpe" else [11, 14, 5, 8]):
		for pt: Vector3 in ([Vector3(0, -0.06, -0.17), Vector3(0, -0.075, 0.03)] if o > 10 else [Vector3(0, -0.10, 0)]):
			var B := Gestes.bout(p.J, p.par, Q, T, o); var fin: Vector3 = X * ((B[2] as Vector3) + (B[3] as Quaternion) * pt)
			j.rq.from = X * (B[1] as Vector3); j.rq.to = fin; var h := W.intersect_ray(j.rq); if h.is_empty(): continue
			var nn: Vector3 = h.normal; var pr := (h.position as Vector3 - fin).dot(nn); if pr < 0.02: continue
			Gestes.tend(p.J, p.par, Q, T, o, I * (X * (B[2] as Vector3) + nn * minf(pr - 0.01, 0.30)), B[3])
func _marche(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], vh: Vector3, s: float) -> Vector3:
	var plat := j.get_platform_velocity() * dt; vs = lerpf(vs, s, 1.0 - exp(-dt * 14.0)); acr = lerpf(acr, 1.0 if j.basse == 1 else 0.0, 1.0 - exp(-dt * 7.0)); recu += dt
	if s > (0.25 if bouge else 0.40):
		if not bouge: # le premier pas part du pied le plus en arrière
			bouge = true; var dv := vh / s; var g0 := 0 if (pieds[0].p - X.origin).dot(dv) < (pieds[1].p - X.origin).dot(dv) else 1; vs = s
			if not pieds[0].appui: g0 = 0
			elif not pieds[1].appui: g0 = 1
			ph = duree - 0.02 - 0.5 * g0
	else: bouge = false
	var fr := s / cyc; if bouge: ph += dt * fr
	var T := _allure(ph, Q); var du := duree; var C := [Gestes.contact(p.J, Q, T, 0), Gestes.contact(p.J, Q, T, 1)]; var Tr := Gestes.lire("attente", tt / 2.27, qb)
	if acr > 0.005: Tr = Tr.lerp(Gestes.lire("tapi_fixe", tt / 2.7, qa), acr); Gestes.meler(qb, qa, acr)
	if recu < 1.2 and amp < 0.9: var wr := recu_f * smoothstep(1.2, 0.75, recu) * (1.0 - amp); Tr = Tr.lerp(Gestes.lire("recoit", 0.10 + recu * 0.80, qa), wr); Gestes.meler(qb, qa, wr) # il amortit sa réception
	var R := [Gestes.contact(p.J, qb, Tr, 0), Gestes.contact(p.J, qb, Tr, 1)]; var wa := smoothstep(0.0, 1.0, amp); T = Tr.lerp(T, wa); Gestes.meler(qb, Q, wa); for i in 17: Q[i] = qb[i]
	var lib := [0.0, 0.0]
	for g in 2:
		var f := pieds[g]; f.p += plat; f.d0 += plat; var fi := fposmod(ph + 0.5 * g, 1.0); var cp: Vector3 = C[g][0]; var mi: Vector3 = pc[g]; cp.z *= ech; cp.x = lerpf(R[g][0].x, cp.x, ech); cp.y *= ech; var rp: Vector3 = R[g][0]
		if bouge:
			if f.appui and fi >= du: _decolle(g)
			elif not f.appui and fi < du * 0.8: _atterrit(g, s)
			if not f.appui: f.s = maxf(f.s, clampf((fi - du) / (1.0 - du), 0.0, 1.0))
		elif not f.appui: f.s = minf(f.s + dt / clampf(0.13 + 0.32 * Vector2(f.d0.x, f.d0.z).length() if f.mode == 2 else 0.24, 0.15, 0.30), 1.0)
		if not f.appui: # le pied suit le vrai geste ; l'écart avec l'appui quitté se rattrape en route
			var e := f.s * f.s * (3.0 - 2.0 * f.s); var reste := (1.0 - f.s) * (1.0 - du) / maxf(fr, 0.2)
			if bouge:
				if f.mode != 1: f.mode = 1; f.d0 = f.p - X * Vector3(cp.x, 0, cp.z); f.y1 = f.p.y - maxf(cp.y, 0.0); f.y0 = f.yaw
				var r := X * Vector3(cp.x, 0, cp.z) + Vector3(f.d0.x, 0, f.d0.z) * (1.0 - e); _sol(X * Vector3(mi.x, 0, mi.z * ech) + vh.rotated(Vector3.UP, tour * reste * 0.5) * reste, f); f.haut = maxf(f.haut, f.but.y); var ys := lerpf(f.y1, f.but.y, smoothstep(0.0, 0.75, f.s)); var by := f.but.y; var nb := f.bn; if by < f.y1 - 0.12: _sol(r, f); ys = maxf(ys, f.but.y); f.but.y = by; f.bn = nb # au bord d'une marche, il ne descend qu'une fois dehors
				r = _libre(X.origin, r, vh)
				f.p = Vector3(r.x, ys + maxf(cp.y, 0.0) * smoothstep(1.0, 0.80, f.s) + maxf(f.haut - maxf(ys, 0.0) if ys > 0.0 else f.haut - ys, 0.0) * 0.6 * sin(PI * f.s) + 0.012 * sin(PI * f.s), r.z)
				f.a = lerpf(f.a, C[g][2] * lerpf(0.6, 1.0, ech), 1.0 - exp(-dt * 40.0)); f.yaw = lerp_angle(f.y0, j.cap + C[g][1], e); f.but = Vector3(r.x, f.but.y, r.z)
			else:
				if f.mode != 2: f.s = 0.0; e = 0.0; f.d0 = f.p - X.origin; f.mode = 2; f.y0 = f.yaw; f.a0 = f.a; f.y1 = f.p.y
				_sol(X * Vector3(rp.x, 0, rp.z), f); f.p = (X.origin + f.d0).lerp(f.but, e); f.p.y = lerpf(f.y1, f.but.y, e) + (0.045 + maxf(f.but.y - f.y1, 0.0) * 0.4) * sin(PI * f.s); f.a = lerpf(f.a0, 0.0, e) + 0.28 * sin(PI * minf(f.s * 1.6, 1.0)); f.yaw = lerp_angle(f.y0, j.cap + R[g][1], e)
				if f.s >= 1.0: _atterrit(g, s)
			f.n = f.n.slerp(f.bn, 1.0 - exp(-dt * 10.0)).normalized() if f.n.dot(f.bn) > -0.9 else f.bn
		else:
			f.a = lerpf(f.a, (C[g][2] * ech if bouge else 0.0), 1.0 - exp(-dt * (34.0 if bouge else 10.0)))
			var but := X * (Vector3(cp.x, 0, cp.z) if bouge else Vector3(rp.x, 0, rp.z)); var ec := f.p - but; ec.y = 0.0; lib[g] = ec.length() / 0.13 + absf(wrapf(f.yaw - j.cap - R[g][1], -PI, PI)) / 0.50
			if bouge and ec.length() > 0.42 and pieds[1 - g].appui: _decolle(g) # la jambe ne suit plus
	if not bouge: # à l'arrêt, une jambe restée loin derrière revient sans attendre l'autre
		for g in 2: if pieds[g].appui and not pieds[1 - g].appui and pieds[1 - g].s > 0.25 and lib[g] > 2.6: _decolle(g)
	if not bouge and pieds[0].appui and pieds[1].appui and maxf(lib[0], lib[1]) > 1.0: _decolle(0 if lib[0] > lib[1] else 1)
	# hauteur du bassin : suit le sol en douceur, descend si une jambe est trop courte, amortit les réceptions
	ycorps = lerpf(ycorps, X.origin.y, 1.0 - exp(-dt * 15.0)); ycorps = clampf(ycorps, X.origin.y - 0.34, X.origin.y + 0.34); var pb := 9e9
	for g in 2: # le pied en l'air compte de plus en plus : le bassin descend avant qu'il touche
		var f := pieds[g]; var o := pieds[1 - g]; pb = minf(pb, f.p.y if f.appui else lerpf(o.p.y if o.appui else ycorps, f.but.y, smoothstep(0.15, 0.95, f.s)))
	pbas = lerpf(pbas, minf(0.0, (pb - ycorps) * 0.6) if pb < 1e9 else pbas, 1.0 - exp(-dt * 12.0)); var base := ycorps - X.origin.y + pbas # en pente, le changement de pied ne doit pas secouer le bassin
	_ressort(dt); T.y += base - res * 0.7 - 0.05 * bute; _buste(dt, X, Q, s); T.x += _repos(dt, Q, s) - pen.y * 0.16; T.z -= pen.x * 0.22
	var bc := 0.0
	for g in 2:
		if pieds[g].appui: var h := _hanche(Q, T, g); var c := I * _cheville(pieds[g]); var dh := Vector2(h.x - c.x, h.z - c.z).length(); bc = minf(bc, c.y + sqrt(maxf(0.6424 - dh * dh, 0.10)) - h.y)
	bas = move_toward(bas, lerpf(bas, maxf(bc, -0.30), 1.0 - exp(-dt * (30.0 if bc < bas else 12.0))), dt * 2.4); T.y += bas; _jambes(I, Q, T); return T
# --- à quatre pattes ---
func rampe() -> void:
	fondu(0.34); etat = "rampe"; var X := p.global_transform; ph = 0.0; bouge = false; ycorps = X.origin.y
	for i in 4: var f := mains[i] if i < 2 else pieds[i - 2]; f.appui = true; f.s = 1.0; f.a = 0.0; _sol(X * _coin(i), f); f.p = f.but; f.n = f.bn
func _coin(i: int) -> Vector3: var c := 2 * (i & 1) - 1; return Vector3(c * 0.19, 0, -0.46) if i < 2 else Vector3(c * 0.12, 0, 0.36) # poignets, puis chevilles
func _rampe(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], vh: Vector3, s: float) -> Vector3: ## mains et genoux au sol ; les mains restent posées, le reste suit le vrai geste
	bouge = s > 0.12 or absf(tour) > 0.5; var fr := maxf(s / 0.70, minf(absf(tour) * 0.5, 1.2)); if bouge: ph += dt * fr
	ycorps = lerpf(ycorps, X.origin.y, 1.0 - exp(-dt * 12.0)); amp = 0.0; var pn := j.normale(); var pe := clampf(atan2(-pn.dot(-X.basis.z), pn.y), -0.7, 0.7); var T := Gestes.lire("rampe", ph, Q); T.y += ycorps - X.origin.y - 0.05 * j.plaf
	Q[0] = Pose.e(pe - 0.10 * j.plaf) * Q[0]; Q[2] = Q[2] * Pose.e(0.012 * sin(tt * 1.6)); var rg := clampf(wrapf(j.jeu.cam.yaw - j.cap, -PI, PI), -0.8, 0.8) if absf(wrapf(j.jeu.cam.yaw - j.cap, -PI, PI)) < 2.0 else 0.0; tete = tete.lerp(Vector2(rg, 0.0), 1.0 - exp(-dt * 5.0)); Q[3] = Q[3] * Pose.e(-0.22 * j.plaf, 0.0, -tete.x * 0.35); Q[4] = Q[4] * Pose.e(-0.18 * j.plaf, 0.0, -tete.x * 0.5)
	for g in 2:
		var B := Gestes.bout(p.J, p.par, Q, T, 5 + 3 * g); var h: Vector3 = B[2]; var m := mains[g]; var x := fposmod(ph - 0.5 * g, 1.0); var pose_ := x < 0.70; var w := X * Vector3(h.x, 0, h.z)
		if pose_ and not m.appui: m.appui = true; m.p = w; if bouge: j.pas(w, Vector3.UP, j.cap, g, 0.5)
		if pose_ and Vector2(m.p.x - w.x, m.p.z - w.z).length() > 0.30: m.p = w
		if not pose_: m.appui = false; m.d0 = m.d0 * exp(-dt * 9.0)
		else: m.d0 = m.p - w
		_sol(w + m.d0, m); var leve_ := maxf(h.y - (ycorps - X.origin.y) - 0.10, 0.0) if not pose_ else 0.0; var ci := I * Vector3(w.x + m.d0.x, m.but.y + 0.062 + leve_, w.z + m.d0.z); var co := float(2 * g - 1); Gestes.tend(p.J, p.par, Q, T, 5 + 3 * g, ci, Quaternion(Vector3.BACK, co * 1.45) * Quaternion(Vector3.RIGHT, 1.45 - 0.5 * smoothstep(0.0, 0.10, leve_)))
		var G := Gestes.bout(p.J, p.par, Q, T, 11 + 3 * g); var ge: Vector3 = G[1]; var pi_: Vector3 = G[2]; _sol(X * Vector3(pi_.x, 0, pi_.z), pieds[g]); var ys := (I * pieds[g].but).y; if pi_.y < ys + 0.075: Gestes.tend(p.J, p.par, Q, T, 11 + 3 * g, Vector3(pi_.x, ys + 0.075, pi_.z)) # le pied traîne sans entrer dans le sol
		pieds[g].p = pieds[g].but; pieds[g].n = pieds[g].bn; pieds[g].yaw = j.cap; Q[13 + 3 * g] = Q[13 + 3 * g].slerp(Pose.e(-0.95), 0.6); if ge.y < 0.0: T.y -= ge.y * 0.5
	return T
# --- dans l'eau ---
func nager() -> void: fondu(0.35); etat = "nage"; pr_nage = Vector3.ZERO; ph = 0.0; bute = 0.0; amp = 0.0; acr = 0.0
func _nage(dt: float, X: Transform3D, Q: Array[Quaternion], v: Vector3, s: float) -> Vector3: ## debout il bat des pieds ; il avance en brasse, sprinte en crawl, et sous l'eau tout le corps suit la direction
	var pr := j.surf - X.origin.y; var sous := smoothstep(1.55, 2.1, pr); var av := maxf(smoothstep(0.35, 1.1, s), smoothstep(0.5, 1.4, v.length()) * sous); var N := pr_nage; N.x = lerpf(N.x, av, 1.0 - exp(-dt * 4.0)); N.y = lerpf(N.y, atan2(v.y, maxf(s, 0.35)) * sous * smoothstep(0.5, 1.4, v.length()), 1.0 - exp(-dt * 4.5)); N.z = lerpf(N.z, smoothstep(2.3, 3.2, s) * (1.0 - sous), 1.0 - exp(-dt * 4.0)); pr_nage = N
	var pl := N.x; var cr := N.z; ph += dt * lerpf(0.62, 0.70, cr); var so := sous * (1.0 - cr); var T := Gestes.lire("surplace", tt / 2.6, Q); var Th := Gestes.lire("brasse", ph, qa)
	Q[0] = Pose.e(-0.12) * Q[0]
	for g in 2: qa[12 + 3 * g] = Quaternion.IDENTITY.slerp(qa[12 + 3 * g], 0.80) # talons sous la surface
	qa[0] = Pose.e(0.16) * qa[0]
	if so > 0.005: Th = Th.lerp(Gestes.lire("sousleau", ph * 0.95, qb), so); Gestes.meler(qa, qb, so)
	if cr > 0.005: Th = Th.lerp(Gestes.lire("crawl", ph, qb), cr); Gestes.meler(qa, qb, cr)
	var c := fposmod(ph, 1.0); pousse = lerpf(1.0, 1.0 + 0.30 * sin(TAU * (c - 0.62)) * (1.0 - cr), pl); qa[0] = Quaternion(Vector3.UP, clampf(tour * 0.05, -0.25, 0.25)) * Pose.e(N.y) * qa[0]; T = T.lerp(Th, pl); Gestes.meler(Q, qa, pl)
	Q[4] = Q[4] * Pose.e(0.0, clampf(tour * 0.08, -0.4, 0.4), 0.0); Q[3] = Q[3] * Pose.e(0.16 * pl * (1.0 - cr), 0.0, 0.0)
	var surf := lerpf(1.10 - p.J[0].y + 0.02 * sin(tt * 2.2), pr - lerpf(0.30, 0.15, cr) - p.J[0].y, pl); return T * Vector3(1, 1, 0.5) + Vector3(0.0, lerpf(surf, 0.05, sous), 0.0)
func _ressort(dt: float) -> void: # genoux : ressort amorti, lancé par la force de la réception
	var n := maxi(1, ceili(dt / 0.012)); var h := dt / n; for i in n: res_v += (-res * 190.0 - res_v * 21.0) * h; res = clampf(res + res_v * h, -0.05, 0.40)
func _cheville(f: Pied) -> Vector3:
	var B := Basis(_incl(f.n)) * Basis(Vector3.UP, f.yaw); var c := BOUT if f.a > 0.0 else TALON; return f.p + B * (c + Basis(Vector3.RIGHT, -f.a) * (Vector3(0, CHEV, 0) - c))
func _incl(n: Vector3) -> Quaternion: return Quaternion(Vector3.UP, n) if n.y < 0.9999 else Quaternion.IDENTITY
func _hanche(Q: Array[Quaternion], T: Vector3, g: int) -> Vector3: return p.J[0] + T + Q[0] * (p.J[11 + 3 * g] - p.J[0])
func _jambes(I: Transform3D, Q: Array[Quaternion], T: Vector3) -> void:
	for g in 2: var f := pieds[g]; Gestes.tend(p.J, p.par, Q, T, 11 + 3 * g, I * _cheville(f), (I.basis * Basis(_incl(f.n)) * Basis(Vector3.UP, f.yaw)).orthonormalized().get_rotation_quaternion() * Quaternion(Vector3.RIGHT, -f.a))
func _buste(dt: float, X: Transform3D, Q: Array[Quaternion], s: float) -> void: ## ce que le monde ajoute au geste : élan, freinage, virage, pente, regard, souffle
	var av := -X.basis.z; var af := acc.dot(av); var pn := (pieds[0].n + pieds[1].n).normalized(); var pe := -pn.dot(av) # > 0 : ça monte
	pen = pen.lerp(Vector2(clampf(-af * 0.018, -0.22, 0.22) - clampf(pe, -0.6, 0.6) * (0.50 if pe > 0.0 else 0.34) * amp - res * 0.7, clampf(s * tour * 0.036, -0.30, 0.30)), 1.0 - exp(-dt * 6.5))
	elan = lerpf(elan, clampf(af * 0.036, -0.30, 0.45), 1.0 - exp(-dt * (18.0 if absf(af) > 3.0 else 5.0))); _torse(dt, af, s) # au départ les épaules partent d'abord ; au freinage le haut du corps continue sur sa lancée
	var desc := smoothstep(0.16, 0.50, -pe) * amp; equi = lerpf(equi, clampf(desc + absf(tour) * 0.04 * u + absf(elan) * 0.2, 0.0, 1.0), 1.0 - exp(-dt * 5.0)); var re := sin(tt * lerpf(1.5, 5.2, souffle)) * lerpf(0.006, 0.030, souffle) * (1.0 - 0.6 * amp)
	Q[0] = Pose.e(pen.x * 0.50, 0.0, pen.y * 0.50) * Q[0]; Q[1] = Q[1] * Pose.e(pen.x * 0.30 - elan * 0.40 + re + torse.x * 0.4, 0.0, pen.y * 0.28 + torse.y * 0.4); Q[2] = Q[2] * Pose.e(pen.x * 0.20 - elan * 0.46 + re + torse.x * 0.6, 0.0, torse.y * 0.6)
	for g in 2:
		var c := 1 - 2 * g; var ro := absf(res_v) * 0.06 + res * 0.8; var ec := equi * (0.42 + 0.12 * sin(tt * 4.7 + 2.3 * g)) + maxf(torse.y * c, 0.0) * 1.0; Q[5 + 3 * g] = Pose.e(-pen.x * 0.30 - elan * 0.22 + ro * 0.5, 0.0, c * -(ro + ec)) * Q[5 + 3 * g]; Q[6 + 3 * g] = Q[6 + 3 * g] * Pose.e(ro * 0.5)
		if bute > 0.0: var b := smoothstep(0.0, 0.5, bute); var w := tt * 13.0 + PI * g; Q[5 + 3 * g] = Q[5 + 3 * g].slerp(Pose.e(0.7 + 0.7 * sin(w), 0.0, c * -(0.8 + 0.35 * cos(w))), b); Q[6 + 3 * g] = Q[6 + 3 * g].slerp(Pose.e(0.7), b)
	if bute > 0.0: Q[1] = Q[1] * Pose.e(-0.42 * bute); Q[2] = Q[2] * Pose.e(-0.18 * bute, 0.15 * sin(tt * 11.0) * bute)
	var rg := wrapf(j.jeu.cam.yaw - j.cap, -PI, PI); if absf(rg) > 2.2: rg = 0.0 # il ne se tord pas pour regarder derrière lui
	tete = tete.lerp(Vector2(clampf(rg, -1.05, 1.05) * lerpf(0.85, 0.40, amp) + clampf(tour * 0.07, -0.35, 0.35), clampf(j.jeu.cam.pit + 0.12, -0.5, 0.5) * lerpf(0.55, 0.25, amp)), 1.0 - exp(-dt * 6.0)); var dr := -pen.x * 0.80 + elan * 0.30 - torse.x * 0.6
	Q[3] = Q[3] * Pose.e(dr * 0.20 - elan * 0.2 + tete.y * 0.4, tete.x * 0.42, -pen.y * 0.40 - torse.y * 0.5); Q[4] = Q[4] * Pose.e(dr * 0.80 + elan * 0.16 + tete.y * 0.6, tete.x * 0.58, -pen.y * 0.30 - torse.y * 0.3)
func _repos(dt: float, Q: Array[Quaternion], s: float) -> float: ## à l'arrêt : il change d'appui, renifle, s'étire, se gratte l'oreille
	var r := 1.0 - amp; if r < 0.02 or s > 0.4: geste = ""; tr = rng.randf_range(3.5, 7.0); return 0.0
	var b := clampf(sin(tt * 0.42) * 2.2, -1.0, 1.0) * r; Q[0] = Q[0] * Pose.e(0, 0, b * 0.045); Q[1] = Q[1] * Pose.e(0, 0, -b * 0.05); Q[4] = Q[4] * Pose.e(0.03 * sin(tt * 0.9), 0.10 * sin(tt * 0.53) * r, b * 0.03)
	if geste == "": tr -= dt; if tr < 0.0: geste = ["renifle", "gratte", "etire", "regarde"][rng.randi() % 4]; tg = 0.0
	if geste != "":
		var d: float = {"renifle": 1.9, "gratte": 2.4, "etire": 3.0, "regarde": 3.4}[geste]; tg += dt; var e := smoothstep(0.0, 0.45, tg) * smoothstep(d, d - 0.5, tg) * r
		match geste:
			"renifle": Q[3] = Q[3] * Pose.e(0.20 * e); Q[4] = Q[4] * Pose.e((0.18 + 0.05 * sin(tg * 26.0)) * e, 0.25 * sin(tg * 2.2) * e)
			"regarde": var y := sin(tg / d * TAU) * e; Q[1] = Q[1] * Pose.e(0, y * 0.16); Q[2] = Q[2] * Pose.e(0, y * 0.22); Q[3] = Q[3] * Pose.e(0, y * 0.35); Q[4] = Q[4] * Pose.e(0, y * 0.45)
			"etire":
				for g in 2: var c := 1 - 2 * g; Q[5 + 3 * g] = Q[5 + 3 * g].slerp(Pose.e(2.85, 0, c * -0.28), e); Q[6 + 3 * g] = Q[6 + 3 * g].slerp(Pose.e(0.35), e)
				Q[1] = Q[1] * Pose.e(0.13 * e); Q[2] = Q[2] * Pose.e(0.13 * e); Q[4] = Q[4] * Pose.e(0.14 * e)
			"gratte":
				Q[4] = Q[4] * Pose.e(-0.06 * e, 0.0, -0.20 * e); var S := Q.duplicate() as Array[Quaternion]; Pose.ik(p.J, p.par, S, Vector3.ZERO, 8, Vector3(0.185, 1.57 + 0.022 * sin(tg * 24.0), 0.035), Vector3(0.9, -0.25, -0.25)); Q[8] = Q[8].slerp(S[8], e); Q[9] = Q[9].slerp(S[9], e)
		if tg >= d: geste = ""; tr = rng.randf_range(4.0, 9.0)
	return b * 0.030
func _torse(dt: float, af: float, s: float) -> void: # le haut du corps a son propre poids : il part en retard et rebondit un peu
	var c := Vector2(clampf(af * 0.010, -0.16, 0.16) - clampf(res_v * 0.02, -0.12, 0.12), clampf(-tour * s * 0.012, -0.16, 0.16)); var n := maxi(1, ceili(dt / 0.012)); var h := dt / n
	for i in n: torse_v += ((c - torse) * 95.0 - torse_v * 9.5) * h; torse = (torse + torse_v * h).limit_length(0.30)
# --- glissade sur la neige ---
func glisse() -> void: etat = "glisse"; t_gli = 0.0; frein = 0.0; pen_gl = 0.0; fondu(0.24); geste = ""; res_v = maxf(res_v, 1.6)
func _glisse(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], s: float) -> Vector3: ## pied gauche devant, genoux pliés, les bras cherchent l'équilibre
	if j.assis: return _glisse_assis(dt, X, I, Q, s)
	t_gli += dt; _ressort(dt); ycorps = X.origin.y; bas = 0.0; pbas = 0.0; bouge = false; var av := -X.basis.z; var af := acc.dot(av); _torse(dt, af, s)
	var su := smoothstep(0.55, 0.0, t_gli); var vt := smoothstep(6.0, 13.0, s); var la := acc.dot(X.basis.x); pen = pen.lerp(Vector2(0.0, clampf(-la * 0.045, -0.42, 0.42)), 1.0 - exp(-dt * 7.0)); frein = lerpf(frein, j.freine, 1.0 - exp(-dt * 7.0))
	equi = lerpf(equi, clampf(0.35 + 0.65 * su + absf(la) * 0.05 + absf(res_v) * 0.10 + 0.25 * vt, 0.0, 1.0), 1.0 - exp(-dt * 6.0))
	var pn := (pieds[0].n + pieds[1].n).normalized(); pen_gl = lerpf(pen_gl, clampf(pn.dot(av), -0.2, 0.7), 1.0 - exp(-dt * 6.0)); var va_ := sin(tt * 3.1) * 0.5 + sin(tt * 5.3 + 1.0) * 0.3 + sin(tt * 1.3) * 0.4
	for g in 2:
		var f := pieds[g]; var c := 1 - 2 * g; f.appui = true; f.s = 1.0; var o := Vector3(-c * (0.11 + 0.03 * vt), 0, (-0.25 if g == 0 else 0.23) - 0.10 * frein + 0.02 * sin(tt * 6.1 + g * 2.0)); _sol(X * o, f); f.p = f.but
		f.n = f.n.slerp(f.bn, 1.0 - exp(-dt * 14.0)).normalized() if f.n.dot(f.bn) > -0.9 else f.bn; f.yaw = j.cap - (0.30 if g == 0 else 0.75) - 0.35 * frein; f.a = lerpf(f.a, -0.30 * frein if g == 0 else 0.10 * vt, 1.0 - exp(-dt * 9.0))
	# le buste : jeté en arrière quand ça part, puis ramené en avant au-dessus des genoux ; assis en arrière quand il freine
	var pb := lerpf(-0.42 - 0.22 * vt, 0.24, maxf(su, frein * 0.8)) - res * 0.8 - 0.35 * pen_gl; var lc := pen.y + va_ * 0.13 * equi
	Q[0] = Pose.e(pb * 0.30, -0.50, lc * 0.55); Q[1] = Pose.e(pb * 0.35 + torse.x * 0.5, 0.06 + va_ * 0.05, -lc * 0.10 + torse.y * 0.4); Q[2] = Pose.e(pb * 0.35 + torse.x * 0.6 + 0.05 * sin(tt * 4.3), 0.10 + va_ * 0.16, -lc * 0.25 + torse.y * 0.6)
	Q[3] = Pose.e(-pb * 0.35, 0.16, -lc * 0.15); Q[4] = Pose.e(-pb * 0.50 + 0.05, 0.18 + clampf(tour * 0.05, -0.3, 0.3), -lc * 0.10)
	for g in 2:
		var c := 1 - 2 * g; var w := tt * 9.5 + PI * g; var tenu := Pose.e((0.55 if g == 0 else -0.35) + 0.16 * sin(tt * 3.7 + g * 1.9) + 0.4 * frein, 0.0, c * -(0.85 + 0.35 * equi + 0.16 * sin(tt * 4.9 + g * 2.6) - c * lc * 0.9)); var mou := Pose.e(1.0 + 0.8 * sin(w), 0.0, c * -(1.15 + 0.4 * cos(w)))
		Q[5 + 3 * g] = tenu.slerp(mou, clampf(su * 1.1 + smoothstep(0.75, 1.0, equi) * 0.35, 0.0, 1.0)); Q[6 + 3 * g] = Pose.e(0.50 + 0.18 * sin(tt * 4.1 + g)); Q[7 + 3 * g] = Pose.e(-0.15, 0.0, c * 0.15)
	var T := Vector3(-lc * 0.10, (pieds[0].p.y + pieds[1].p.y) * 0.5 - X.origin.y - 0.17 - 0.12 * vt - 0.05 * frein + 0.012 * sin(tt * 13.0) * vt - res, 0.04 * frein - 0.02)
	for g in 2: var h := _hanche(Q, T, g); var c := I * _cheville(pieds[g]); var dh := Vector2(h.x - c.x, h.z - c.z).length(); T.y = minf(T.y, T.y + c.y + sqrt(maxf(PORTEE * PORTEE - dh * dh, 0.10)) - h.y)
	_jambes(I, Q, T); return T
func _glisse_assis(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], s: float) -> Vector3: ## pente trop raide : il dévale sur les fesses, une jambe devant, la main freine derrière
	t_gli += dt; _ressort(dt); ycorps = X.origin.y; bas = 0.0; pbas = 0.0; bouge = false; var la := acc.dot(X.basis.x); pen = pen.lerp(Vector2(0.0, clampf(-la * 0.05, -0.35, 0.35)), 1.0 - exp(-dt * 7.0)); frein = lerpf(frein, j.freine, 1.0 - exp(-dt * 7.0)); equi = lerpf(equi, 0.4, 0.05)
	_sol(X.origin, pieds[0]); var n := (I.basis * pieds[0].bn).normalized(); n.x *= 0.5; pen_gl = lerpf(pen_gl, clampf(atan2(-n.z, n.y), 0.15, 1.0), 1.0 - exp(-dt * 8.0)) if t_gli > 0.05 else clampf(atan2(-n.z, n.y), 0.15, 1.0); var vib := (sin(tt * 27.0) * 0.010 + sin(tt * 11.0) * 0.016) * minf(s / 6.0, 1.0)
	var T := Gestes.lire("assis", tt * 0.5, Q); Q[0] = Pose.e(-pen_gl, 0.0, pen.y * 0.35) * Q[0]; Q[1] = Q[1] * Pose.e(0.10 * frein + vib, 0.0, -pen.y * 0.3); Q[4] = Q[4] * Pose.e(vib * 2.0 + pen_gl * 0.35, clampf(tour * 0.06, -0.3, 0.3))
	for g in 2: Q[11 + 3 * g] = Q[11 + 3 * g] * Pose.e(vib * (3.0 - 5.0 * g)); Q[5 + 3 * g] = Q[5 + 3 * g] * Pose.e(vib * 3.0, 0.0, (1 - 2 * g) * -0.2 * sin(tt * 1.7 + g))
	T = Vector3.ZERO; T.y = _touche(Q, T) + maxf(vib, 0.0); for g in 2: var C := Gestes.contact(p.J, Q, T, g); _sol(X * Vector3(C[0].x, 0, C[0].z), pieds[g]); pieds[g].p = pieds[g].but; pieds[g].n = pieds[g].bn; pieds[g].yaw = j.cap; pieds[g].a = 0.0; pieds[g].appui = true; pieds[g].s = 1.0
	return T
func fin_glisse(s: float) -> void: ## il se redresse et repart en marchant, emporté par ce qui lui reste d'élan
	etat = "sol"; fondu(0.28); ycorps = p.global_position.y; bas = -0.10; if s > 4.0: bute = clampf(s * 0.07, 0.3, 0.8)
	ph = -0.5; bouge = s > 0.4
# --- en l'air ---
func saute() -> void: etat = "air"; t_air = 0.0; fondu(0.18); meneur = 0 if not pieds[0].appui else 1; if amp < 0.3: meneur = 1
func tombe() -> void: etat = "air"; t_air = 0.25; fondu(0.22)
func touche(f: float) -> void: ## réception : f, vitesse de chute
	etat = "sol"; fondu(0.14); var X := p.global_transform; recu = 0.0; recu_f = clampf(f * 0.13, 0.25, 1.0); res_v = clampf(f * 0.40, 0.0, 7.0); bas = 0.0; ycorps = X.origin.y
	for g in 2: var d := pieds[g]; d.appui = true; d.s = 1.0; d.yaw = j.cap; d.a = 0.0; _sol(d.p, d); d.p = d.but; d.n = d.bn; j.pas(d.p, d.n, d.yaw, g, 5.0 + f)
	ph = -0.5 * meneur; bouge = Vector2(j.velocity.x, j.velocity.z).length() > 0.4
func _air(dt: float, X: Transform3D, _I: Transform3D, Q: Array[Quaternion]) -> Vector3: ## l'élan du sauteur de haie s'il court, le saut sur place sinon ; une longue chute le fait mouliner
	t_air += dt; var vy := j.velocity.y; var m := clampf((6.4 - vy) / 12.8, 0.0, 1.0); var lg := smoothstep(0.75, 1.4, t_air); var el := smoothstep(1.2, 4.0, va.length()); _ressort(dt); ycorps = X.origin.y; bas = lerpf(bas, 0.0, 1.0 - exp(-dt * 10.0)); pen = pen.lerp(Vector2.ZERO, 1.0 - exp(-dt * 6.0))
	Gestes.lire("saut", lerpf(0.42, 0.93, m), Q); if el > 0.005: Gestes.lire("haie", lerpf(8.0, 24.0, m) / 35.0, qa, meneur == 1); Gestes.meler(Q, qa, el)
	if lg > 0.005: Gestes.lire("vol", tt / 2.27, qb); Gestes.meler(Q, qb, lg)
	Q[4] = Q[4] * Pose.e(-0.10 * m, clampf(tour * 0.05, -0.3, 0.3))
	for g in 2: var c := 1 - 2 * g; var w := tt * 8.5 + PI * g * 0.8; Q[5 + 3 * g] = Q[5 + 3 * g].slerp(Pose.e(1.0 + 0.8 * sin(w), 0, c * -(0.95 + 0.35 * cos(w))), lg * 0.8); Q[11 + 3 * g] = Q[11 + 3 * g] * Pose.e(0.22 * sin(w * 0.8) * lg)
	var T := Vector3(0, -res * 0.5, 0)
	for g in 2: var f := pieds[g]; var C := Gestes.contact(p.J, Q, T, g); f.appui = false; f.p = X * (C[0] as Vector3); f.n = Vector3.UP; f.yaw = j.cap + C[1]; f.a = C[2]
	return T
# --- roulade ---
var rou0 := 0.10
func roulade() -> void: rou0 = 0.36 if etat == "air" else 0.10; etat = "roule"; t_rou = 0.0; fondu(0.13)
func _roule(dt: float, Q: Array[Quaternion]) -> Vector3: ## plongeon, épaules, dos, et il se relève sur sa lancée
	t_rou += dt; var x := clampf(t_rou / Joueur.T_ROULE, 0.0, 1.0); var T := Gestes.lire("roule", lerpf(rou0, 0.80, x), Q); T.x = 0.0; T.z = 0.0; T.y *= lerpf(0.85, 1.0, x); T.y += maxf(_touche(Q, T), 0.0); if x >= 1.0: _debout(0.22); bouge = true; ph = -0.5
	return T
func _debout(d: float) -> void: # retour à la marche, pieds sous le corps
	var X := p.global_transform; etat = "sol"; fondu(d); ycorps = X.origin.y; bas = -0.12; for g in 2: var f := pieds[g]; f.appui = true; f.s = 1.0; f.a = 0.0; f.yaw = j.cap; _sol(X * Vector3((2 * g - 1) * 0.10, 0, 0.02 - 0.14 * (1 - 2 * g)), f); f.p = f.but; f.n = f.bn
	bouge = false
func _touche(Q: Array[Quaternion], T: Vector3) -> float: ## hauteur qui pose le point le plus bas du corps sur le sol
	var G := Pose.globales(p.J, p.par, Q, T); var n := (p.global_basis.inverse() * j.normale()); var m := 9.0; var L: Array = [[0, Vector3.ZERO, 0.12], [1, Vector3(0, 0, 0.03), 0.12], [2, Vector3(0, 0, 0.03), 0.13], [4, Vector3(0, 0.09, 0.0), 0.125], [4, Vector3(0, 0.05, -0.20), 0.04]]
	for g in 2: L.append_array([[5 + 3 * g, Vector3.ZERO, 0.075], [6 + 3 * g, Vector3.ZERO, 0.055], [7 + 3 * g, Vector3(0, -0.05, 0), 0.045], [12 + 3 * g, Vector3.ZERO, 0.065], [13 + 3 * g, Vector3(0, -CHEV, 0.05), 0.0], [13 + 3 * g, Vector3(0, -CHEV, -0.15), 0.0]])
	for l: Array in L: var q: Vector3 = G[l[0]] * (l[1] as Vector3); m = minf(m, q.y + (n.x * q.x + n.z * q.z) / maxf(n.y, 0.4) - float(l[2]))
	return -m
# --- chute et relevé ---
func culbute(v: Vector3, source: Perso = null) -> void: culb = Culbute.new(j, source if source else p, v); etat = "chute"; k = 0.0
func releve(dos: bool) -> void: ## le corps ne bouge plus : on part de sa position exacte
	var Q: Array[Quaternion] = []; Q.resize(p.J.size()); Q.fill(Quaternion.IDENTITY); var T := culb.pose(p, p.global_transform.affine_inverse(), Q); p.R = Q; p.T = T; fondu(0.45); etat = "leve"; dos_ = dos; t_lev = 0.0
func _leve(dt: float, Q: Array[Quaternion]) -> Vector3: ## il se relève comme on se relève : sur les mains et les genoux, ou en s'asseyant d'abord
	t_lev += dt; var k_ := "leve_dos" if dos_ else "leve_ventre"; var c: Gestes.Prise = Gestes.P[k_]; var D := c.d / 1.75; var x := clampf(t_lev / D, 0.0, 1.0); var T := Gestes.lire(k_, x, Q); var x2 := minf(x + 0.02, 1.0); var i := c.t[int(x * (c.n - 1))]; var i2 := c.t[int(x2 * (c.n - 1))]; v_leve = p.global_basis * Vector3(i2.x - i.x, 0, i2.z - i.z) / (0.02 * D) if x < 0.98 else Vector3.ZERO
	T.x = 0.0; T.z = 0.0; var to := _touche(Q, T); T.y += maxf(to, 0.0) if x > 0.7 else to; if x >= 1.0: _debout(0.30)
	return T
# --- queue et oreilles ---
func _queue(dt: float, Q: Array[Quaternion], v: Vector3, s: float) -> void: # chaque segment suit le précédent avec un peu de retard
	if Q.size() < 23: return
	var bx := clampf(v.y * 0.035, -0.42, 0.25) - 0.030 * minf(s, 8.0); var by := -clampf(tour * 0.075, -0.45, 0.45) + 0.12 * sin(TAU * ph + 1.0) * amp + 0.13 * sin(tt * 1.1) * (1.0 - amp)
	if etat == "glisse": bx = 0.30 - 0.03 * minf(s, 12.0); by = clampf(-pen.y * 0.9, -0.5, 0.5) + 0.16 * sin(tt * 3.3) # la queue sert de balancier
	if etat == "nage": bx = 0.12 * sin(tt * 4.6) * pr_nage.x + lerpf(-0.10, 0.62 + 0.45 * pr_nage.z, pr_nage.x); by = 0.55 * sin(tt * lerpf(2.4, 5.4, pr_nage.x)) * lerpf(0.5, 1.0, pr_nage.x) # elle godille
	if etat == "rampe": bx = 0.62 + 0.05 * sin(tt * 1.5); by = 0.22 * sin(TAU * ph) + 0.10 * sin(tt * 1.2)
	if etat == "grimpe": bx = 0.10; by = 0.16 * sin(tt * 2.3)
	if etat == "glisse" and j.assis: bx = -0.42 + 0.06 * sin(tt * 7.0); by = 0.35 * sin(tt * 2.6)
	if etat == "leve": bx += 0.95 * smoothstep(1.3, 0.2, t_lev)
	for i in 6:
		var c := Vector2(bx * (0.75 if i < 2 else -0.10) + 0.07 * sin(tt * 1.6 - i * 0.7) * (1.0 - 0.5 * amp), by) if i == 0 else Vector2(tq[i - 1].x * (0.55 if i < 2 else 0.25), tq[i - 1].y * 0.92); tq[i] = tq[i].lerp(c, 1.0 - exp(-dt * lerpf(11.0, 7.0, i / 5.0))); Q[17 + i] = Pose.e(tq[i].x, tq[i].y)
func _oreilles(dt: float, X: Transform3D, v: Vector3) -> void: # elles se couchent avec la vitesse et rebondissent à chaque pas
	var vl := X.basis.inverse() * v; tic -= dt; if tic < -rng.randf_range(2.0, 6.0): tic = 0.16
	var b := Vector3(0.0, clampf(-vl.y * 0.004, -0.02, 0.03) + 0.006 * sin(2.0 * TAU * ph) * amp * u - res_v * 0.004, clampf(-vl.z, 0.0, 9.0) * 0.0032); if tic > 0.0: b.x += 0.010 * sin(tic * 78.0)
	ore_v += ((b - ore) * 420.0 - ore_v * 19.0) * minf(dt, 0.03); ore = (ore + ore_v * minf(dt, 0.03)).limit_length(0.05); p.oreilles(ore)
