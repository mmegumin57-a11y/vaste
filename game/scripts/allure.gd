class_name Allure
## Démarche de Rato à pied : chaque pied se pose à un endroit précis du sol et y reste jusqu'au pas suivant. Le reste du corps suit : bassin, buste, bras, tête, queue, oreilles.
const PORTEE := 0.796 # hanche à cheville, jambe presque tendue
const CHEV := 0.088 # hauteur de la cheville, semelle à plat
const BOUT := Vector3(0, 0, -0.15); const TALON := Vector3(0, 0, 0.05) # appuis de la semelle, vus de la cheville
class Pied:
	var p := Vector3.ZERO; var n := Vector3.UP; var yaw := 0.0; var a := 0.0 # point du sol sous la cheville, normale, cap, inclinaison (+ : talon levé)
	var appui := true; var s := 1.0; var d0 := Vector3.ZERO; var y0 := 0.0; var a0 := 0.0; var but := Vector3.ZERO; var bn := Vector3.UP; var haut := 0.0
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
func _init(jo: Joueur) -> void: j = jo; p = jo.p; tq.resize(6); rng.seed = 11
func fondu(d: float) -> void: Rf = p.R.duplicate(); Tf = p.T; k = 1.0; kd = d
var acr := 0.0; var pousse := 1.0; var pr_nage := Vector3.ZERO # accroupi, élan de chaque brasse, [à plat, plongée, crawl]
var mains: Array[Pied] = [Pied.new(), Pied.new()]
func sorti(d: float, court: bool) -> void: ## retour à la marche ; court : il continue sur sa lancée
	_debout(d); bas = 0.0; if court: bouge = true; ph = -0.5
func poser() -> void: ## remet tout à zéro après un déplacement brusque
	var X := p.global_transform; ycorps = X.origin.y; va = Vector3.ZERO; acc = Vector3.ZERO; capa = j.cap; bas = 0.0; pbas = 0.0; res = 0.0; res_v = 0.0; etat = "sol"; k = 0.0; bute = 0.0; geste = ""; elan = 0.0; torse = Vector2.ZERO; torse_v = Vector2.ZERO; equi = 0.0
	for g in 2: var f := pieds[g]; f.appui = true; f.s = 1.0; f.a = 0.0; f.p = X * Vector3((2 * g - 1) * 0.10, 0, 0.02); f.yaw = j.cap; _sol(f.p, f); f.p = f.but; f.n = f.bn
func _sol(q: Vector3, f: Pied) -> void: ## sol sous un point : range la hauteur et la normale dans le pied
	var Q := j.rq; Q.from = q + Vector3.UP * 0.55; Q.to = q + Vector3.DOWN * 0.75; Q.collision_mask = 3; var h := j.get_world_3d().direct_space_state.intersect_ray(Q)
	if h.is_empty(): f.but = Vector3(q.x, j.global_position.y, q.z); f.bn = Vector3.UP
	else: f.but = h.position; f.bn = h.normal if (h.normal as Vector3).y > 0.5 else Vector3.UP
static func cycle(s: float) -> float: ## longueur de deux pas selon la vitesse
	if s < 1.9: return lerpf(0.62, 1.28, clampf(s / 1.9, 0.0, 1.0))
	if s < 4.5: return lerpf(1.28, 2.45, (s - 1.9) / 2.6)
	return lerpf(2.45, 3.70, minf((s - 4.5) / 3.3, 1.0))
static func part_sol(s: float) -> float: ## part du cycle où le pied est posé
	return lerpf(0.62, 0.32, smoothstep(1.6, 4.3, s)) - 0.09 * smoothstep(4.5, 7.8, s)
func maj(dt: float) -> void:
	if dt <= 0.0: return
	tt += dt; var X := p.get_global_transform_interpolated(); var I := X.affine_inverse(); var v := j.velocity; var vh := Vector3(v.x, 0, v.z); var s := vh.length()
	var dv := (vh - va) / maxf(dt, 0.001); acc = acc.lerp(dv.limit_length(30.0), 1.0 - exp(-dt * 9.0)); va = vh; var dc := wrapf(j.cap - capa, -PI, PI) / dt; capa = j.cap; tour = lerpf(tour, clampf(dc, -9.0, 9.0), 1.0 - exp(-dt * 10.0))
	u = lerpf(u, smoothstep(1.7, 4.3, s), 1.0 - exp(-dt * 8.0)); amp = lerpf(amp, clampf(s / 1.5, 0.0, 1.0), 1.0 - exp(-dt * 10.0)); souffle = move_toward(souffle, 1.0 if s > 6.5 else 0.0, dt * (0.10 if s > 6.5 else 0.07)); bute = maxf(bute - dt * 1.7, 0.0)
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
	if etat != "chute": _queue(dt, Q, v, s)
	if k > 0.0:
		k = maxf(k - dt / kd, 0.0); var w := k * k * (3.0 - 2.0 * k); T = T.lerp(Tf, w)
		for i in Q.size(): Q[i] = Q[i].slerp(Rf[i], w)
	if p.os: # mains et visage selon ce qu'il vit
		p.os.prise = {"chute": -0.9, "air": -0.55, "glisse": -0.8, "roule": 0.7, "leve": -0.35, "rampe": -0.45, "nage": -0.25, "grimpe": 0.1}.get(etat, 0.55 * u); p.os.souffle = souffle; p.os.gueule = {"chute": 0.26, "air": 0.10 if t_air > 0.5 else 0.0, "glisse": 0.07}.get(etat, 0.0); p.os.tend = 0.62 if etat == "roule" else (0.0 if etat in ["chute", "air", "glisse"] else NAN); if etat != "grimpe" and j.visible: p.os.ferm[0] = NAN; p.os.ferm[1] = NAN
	_oreilles(dt, X, v); p.poser(Q, T)
# --- au sol ---
func _decolle(g: int) -> void:
	var f := pieds[g]; f.appui = false; f.s = 0.0; f.d0 = f.p; f.y0 = f.yaw; f.a0 = f.a; f.haut = f.p.y
func _atterrit(g: int, s: float) -> void:
	var f := pieds[g]; f.appui = true; f.s = 1.0; f.p = f.but; f.n = f.bn; j.pas(f.p, f.n, f.yaw, g, s)
func _marche(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], vh: Vector3, s: float) -> Vector3:
	var plat := j.get_platform_velocity() * dt
	if s > (0.25 if bouge else 0.40):
		if not bouge: # le premier pas part du pied le plus en arrière
			bouge = true; var dv := vh / s; var g0 := 0 if (pieds[0].p - X.origin).dot(dv) < (pieds[1].p - X.origin).dot(dv) else 1
			if not pieds[0].appui: g0 = 0
			elif not pieds[1].appui: g0 = 1
			ph = part_sol(s) - 0.02 - 0.5 * g0
	else: bouge = false
	var cy := cycle(s); var du := part_sol(s); var fr := s / cy; if bouge: ph += dt * fr
	var Bx := X.basis; var lib := [0.0, 0.0]
	for g in 2:
		var f := pieds[g]; f.p += plat; f.d0 += plat; var cote := 2 * g - 1; var fi := fposmod(ph + 0.5 * g, 1.0)
		if bouge:
			if f.appui and fi >= du: _decolle(g)
			elif not f.appui and fi < du * 0.8: _atterrit(g, s)
			if not f.appui: f.s = maxf(f.s, clampf((fi - du) / (1.0 - du), 0.0, 1.0))
		elif not f.appui: f.s = minf(f.s + dt / 0.21, 1.0)
		var large := lerpf(0.105, 0.05, u); var r := X * Vector3(cote * large, 0, 0.02); var reste := (1.0 - f.s) * (1.0 - du) / maxf(fr, 0.2)
		if not f.appui:
			if bouge: r += vh.rotated(Vector3.UP, tour * reste * 0.5) * (reste + du / maxf(fr, 0.2) * lerpf(0.50, 0.46, u)) * clampf(1.0 + acc.dot(vh / maxf(s, 0.1)) / (s + 1.5) * 0.13, 0.30, 1.0)
			_sol(r, f); f.haut = maxf(f.haut, f.but.y)
			var e := f.s * f.s * (3.0 - 2.0 * f.s); f.p = f.d0.lerp(f.but, e); f.p.y = lerpf(f.d0.y, f.but.y, e) + (lerpf(0.055, 0.27, u) * lerpf(0.6, 1.0, amp) + maxf(f.haut - maxf(f.d0.y, f.but.y) * 0.5 - minf(f.d0.y, f.but.y) * 0.5, 0.0) * 0.7) * sin(PI * pow(f.s, 0.72))
			f.p.y = minf(f.p.y, X.origin.y + 0.46) # dans une descente raide, le pied arrière ne monte pas plus haut que le genou
			f.n = f.n.slerp(f.bn, 1.0 - exp(-dt * 10.0)).normalized() if f.n.dot(f.bn) > -0.9 else f.bn; f.yaw = lerp_angle(f.y0, j.cap - cote * 0.12 * (1.0 - u), e)
			var mil := lerpf(0.25, 1.15, u) * amp; var fin := lerpf(-0.34, -0.10, u) * amp if bouge else 0.0; f.a = lerpf(lerpf(f.a0, mil, smoothstep(0.0, 0.4, f.s)), fin, smoothstep(0.42, 0.95, f.s))
			if f.s >= 1.0 and not bouge: _atterrit(g, s)
		else:
			if bouge: var q := fi / du; f.a = lerpf(f.a, 0.0, 1.0 - exp(-dt * 22.0)) if q < 0.5 else smoothstep(0.52, 1.0, q) * lerpf(0.72, 0.95, u) * amp
			else: f.a = lerpf(f.a, 0.0, 1.0 - exp(-dt * 10.0))
			var ec := f.p - r; ec.y = 0.0; lib[g] = ec.length() / 0.10 + absf(wrapf(f.yaw - j.cap, -PI, PI)) / 0.50
			if bouge and (ec.length() > 0.95 or (ec.length() > 0.44 and s < 2.4 and pieds[1 - g].appui)): _decolle(g) # la jambe ne suit plus
	if not bouge and pieds[0].appui and pieds[1].appui and maxf(lib[0], lib[1]) > 1.0: _decolle(0 if lib[0] > lib[1] else 1)
	# hauteur du bassin : suit le sol en douceur, descend si une jambe est trop courte, amortit les réceptions
	ycorps = lerpf(ycorps, X.origin.y, 1.0 - exp(-dt * 15.0)); ycorps = clampf(ycorps, X.origin.y - 0.34, X.origin.y + 0.34); var pb := 9e9
	for g in 2: # le pied en l'air compte de plus en plus : le bassin descend avant qu'il touche
		var f := pieds[g]; var o := pieds[1 - g]; pb = minf(pb, f.p.y if f.appui else lerpf(o.p.y if o.appui else ycorps, f.but.y, smoothstep(0.15, 0.95, f.s)))
	pbas = lerpf(pbas, minf(0.0, (pb - ycorps) * 0.6) if pb < 1e9 else pbas, 1.0 - exp(-dt * 12.0)); var base := ycorps - X.origin.y + pbas # en pente, le changement de pied ne doit pas secouer le bassin
	_ressort(dt); var P := TAU * ph + PI * 0.5; var on := cos(2.0 * TAU * (ph - du * 0.5)); var T := Vector3(0, base + lerpf(-0.012, lerpf(-0.022, -0.055, u), amp) + on * lerpf(0.014, -0.034, u) * amp - res - 0.05 * bute, 0)
	_buste(dt, X, Q, P, s); acr = lerpf(acr, 1.0 if j.basse == 1 else 0.0, 1.0 - exp(-dt * 9.0)); if acr > 0.005: T += _accroupi(Q)
	T.x = -cos(P) * 0.014 * amp + _repos(dt, Q, s); T.z += -pen.x * 0.22; T.x -= pen.y * 0.16
	var bc := lerpf(0.05, 0.0, clampf(amp * 5.0, 0.0, 1.0)) if res < 0.01 else 0.0; for g in 2: if pieds[g].appui: var h := _hanche(Q, T, g); var c := I * _cheville(pieds[g]); var dh := Vector2(h.x - c.x, h.z - c.z).length(); var L := lerpf(0.8015, PORTEE, clampf(amp * 4.0, 0.0, 1.0)); bc = minf(bc, c.y + sqrt(maxf(L * L - dh * dh, 0.10)) - h.y)
	if amp < 0.2 and not (pieds[0].appui and pieds[1].appui): bc = minf(bc, 0.0)
	bas = move_toward(bas, lerpf(bas, maxf(bc, -0.30), 1.0 - exp(-dt * (30.0 if bc < bas else 12.0))), dt * 2.4); T.y += bas; _jambes(I, Q, T); return T
func _accroupi(Q: Array[Quaternion]) -> Vector3: ## genoux pliés, buste penché, tête levée, mains prêtes
	var a := acr; Q[0] = Q[0] * Pose.e(-0.34 * a); Q[1] = Q[1] * Pose.e(-0.26 * a); Q[2] = Q[2] * Pose.e(-0.16 * a); Q[3] = Q[3] * Pose.e(0.24 * a); Q[4] = Q[4] * Pose.e(0.34 * a)
	for g in 2: Q[5 + 3 * g] = Q[5 + 3 * g] * Pose.e(0.62 * a, 0.0, (2 * g - 1) * 0.10 * a); Q[6 + 3 * g] = Q[6 + 3 * g] * Pose.e(0.62 * a)
	return Vector3(0, -0.42 * a, 0.14 * a)
# --- à quatre pattes ---
func rampe() -> void:
	fondu(0.34); etat = "rampe"; var X := p.global_transform; ph = 0.0; bouge = false; ycorps = X.origin.y
	for i in 4: var f := mains[i] if i < 2 else pieds[i - 2]; f.appui = true; f.s = 1.0; f.a = 0.0; _sol(X * _coin(i), f); f.p = f.but; f.n = f.bn
func _coin(i: int) -> Vector3: var c := 2 * (i & 1) - 1; return Vector3(c * 0.19, 0, -0.46) if i < 2 else Vector3(c * 0.12, 0, 0.36) # poignets, puis chevilles
func _rampe(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], vh: Vector3, s: float) -> Vector3: ## mains et genoux au sol, en diagonale
	bouge = s > 0.12 or absf(tour) > 0.5; var fr := maxf(s / 0.62, minf(absf(tour) * 0.6, 1.4)); if bouge: ph += dt * fr
	ycorps = lerpf(ycorps, X.origin.y, 1.0 - exp(-dt * 12.0)); var P := TAU * ph; var A := clampf(s / 0.8, 0.0, 1.0); amp = 0.0; var pn := j.normale(); var pe := clampf(atan2(-pn.dot(-X.basis.z), pn.y), -0.7, 0.7)
	for i in 4:
		var f := mains[i] if i < 2 else pieds[i - 2]; var fi := fposmod(ph + (0.0 if i in [0, 3] else 0.5) + (0.06 if i > 1 else 0.0), 1.0)
		if f.appui and bouge and fi >= 0.60: f.appui = false; f.s = 0.0; f.d0 = f.p
		elif not f.appui and bouge and fi < 0.45: f.appui = true; f.s = 1.0; f.p = f.but; f.n = f.bn; if i < 2: j.pas(f.p, f.n, j.cap, i, 0.5)
		if not f.appui:
			f.s = maxf(f.s, clampf((fi - 0.60) / 0.40, 0.0, 1.0)) if bouge else minf(f.s + dt * 5.0, 1.0); var re := (1.0 - f.s) * 0.40 / maxf(fr, 0.3); var b := X * _coin(i) + (vh * (re + 0.30 / maxf(fr, 0.3)) if bouge else Vector3.ZERO); _sol(b, f)
			var e := f.s * f.s * (3.0 - 2.0 * f.s); f.p = f.d0.lerp(f.but, e) + Vector3.UP * (0.075 if i < 2 else 0.030) * sin(PI * f.s); if f.s >= 1.0 and not bouge: f.appui = true; f.p = f.but; f.n = f.bn
		elif f.p.distance_to(X * _coin(i)) > 0.55: f.appui = false; f.s = 0.0; f.d0 = f.p
	var hy := ycorps - X.origin.y + 0.455 - 0.055 * j.plaf + 0.012 * cos(2.0 * P) * A; var T := Vector3(sin(P) * 0.022 * A, hy - p.J[0].y, 0.02)
	Q[0] = Pose.e(-1.30 - 0.20 * j.plaf + pe, sin(P) * 0.10 * A, 0.0) * Pose.e(0, cos(P) * 0.10 * A, 0); Q[1] = Pose.e(-0.06, 0.0, -sin(P) * 0.12 * A); Q[2] = Pose.e(0.02 + 0.015 * sin(tt * 1.6), 0.0, -sin(P) * 0.10 * A)
	var rg := clampf(wrapf(j.jeu.cam.yaw - j.cap, -PI, PI), -0.8, 0.8) if absf(wrapf(j.jeu.cam.yaw - j.cap, -PI, PI)) < 2.0 else 0.0; tete = tete.lerp(Vector2(rg, 0.0), 1.0 - exp(-dt * 5.0)); Q[3] = Pose.e(lerpf(0.50, 0.10, j.plaf), 0.0, -tete.x * 0.35); Q[4] = Pose.e(lerpf(0.62, 0.36, j.plaf) + 0.04 * sin(2.0 * P) * A, 0.0, -tete.x * 0.5) * Pose.e(0.0, 0.0, 0.0)
	for g in 2:
		var c := float(2 * g - 1); var h := I * mains[g].p + Vector3(0, 0.050, 0.055); var mq := Quaternion(Vector3.BACK, c * 1.45) * Quaternion(Vector3.RIGHT, 1.45); Q[5 + 3 * g] = Pose.e(1.3); Pose.ik(p.J, p.par, Q, T, 5 + 3 * g, h, Vector3(c * 0.75, 0.05, 0.60), mq)
		var k := I * pieds[g].p + Vector3(0, 0.085, 0); Pose.ik(p.J, p.par, Q, T, 11 + 3 * g, k, Vector3(c * 0.10, -0.85, -0.50)); Q[13 + 3 * g] = Pose.e(-0.95)
	return T
# --- dans l'eau ---
func nager() -> void: fondu(0.35); etat = "nage"; pr_nage = Vector3.ZERO; ph = 0.0; bute = 0.0; amp = 0.0; acr = 0.0
func _nage(dt: float, X: Transform3D, Q: Array[Quaternion], v: Vector3, s: float) -> Vector3: ## debout il bat des pieds ; il avance en brasse, sprinte en crawl, et sous l'eau tout le corps suit la direction
	var pr := j.surf - X.origin.y; var sous := smoothstep(1.55, 2.1, pr); var av := maxf(smoothstep(0.35, 1.1, s), smoothstep(0.5, 1.4, v.length()) * sous); var N := pr_nage; N.x = lerpf(N.x, av, 1.0 - exp(-dt * 5.0)); N.y = lerpf(N.y, atan2(v.y, maxf(s, 0.35)) * sous * smoothstep(0.5, 1.4, v.length()), 1.0 - exp(-dt * 4.5)); N.z = lerpf(N.z, smoothstep(2.3, 3.2, s) * (1.0 - sous), 1.0 - exp(-dt * 5.0)); pr_nage = N
	var pl := N.x; var cr := N.z; ph += dt * lerpf(lerpf(0.55, 0.62, pl), 0.98, cr); var c := fposmod(ph, 1.0); var P := TAU * c; var tb := tt * 5.2
	# brasse : traction, retour, coup de pieds, glisse
	var tr := smoothstep(0.02, 0.26, c) * smoothstep(0.52, 0.34, c); var ra := smoothstep(0.26, 0.42, c) * smoothstep(0.66, 0.50, c); var ge := smoothstep(0.24, 0.46, c) * smoothstep(0.64, 0.54, c); var ec := smoothstep(0.44, 0.56, c) * smoothstep(0.74, 0.60, c)
	pousse = lerpf(1.0, lerpf(0.72 + 0.62 * (smoothstep(0.05, 0.25, c) * smoothstep(0.42, 0.28, c) * 0.7 + smoothstep(0.52, 0.64, c) * smoothstep(1.0, 0.68, c)), 1.0 + 0.06 * sin(2.0 * P), cr), pl)
	var roule := sin(P) * 0.42 * cr; var tan_ := lerpf(-1.34 + 0.30 * tr * (1.0 - sous * 0.6), -1.42, cr) + N.y; var b0 := lerpf(-0.10 + 0.03 * sin(tt * 1.7), tan_, pl); Q[0] = Pose.e(b0, 0.0, clampf(tour * 0.06, -0.3, 0.3) * pl) * Pose.e(0.0, roule, 0.0)
	var on := sin(P + 0.6) * 0.07 * pl * (1.0 - cr); Q[1] = Pose.e(0.06 * pl + on + 0.10 * tr * pl, roule * 0.25, 0.0); Q[2] = Pose.e(0.05 * pl + on * 0.6 + 0.08 * tr * pl, roule * 0.35, 0.0)
	var so := smoothstep(0.80, 1.0, sin(P * 1.0 + 0.4)) * float(int(floorf(ph)) % 3 == 0) * cr; Q[3] = Pose.e(lerpf(0.05, 0.46 - 0.22 * cr, pl) + 0.10 * tr * pl, so * 0.45 - roule * 0.4, 0.0); Q[4] = Pose.e(lerpf(0.06, 0.52 - 0.30 * cr, pl) + 0.05 * sin(tt * 1.3) * (1.0 - pl), so * 0.75 - roule * 0.5 + clampf(tour * 0.08, -0.4, 0.4), 0.0)
	for g in 2:
		var k := float(1 - 2 * g); var w := tb + PI * g
		var sur := Pose.e(0.80 + 0.18 * sin(tb + g * 0.6), 0.0, k * -(0.75 + 0.40 * sin(tb * 0.8 + 0.5))); var sc := Pose.e(0.55 + 0.20 * cos(tb * 0.8)); var jh := Pose.e(0.62 + 0.26 * sin(w), 0.0, k * -(0.30 + 0.16 * cos(w))); var jg := Pose.e(-0.95 - 0.42 * cos(w)) # sur place
		var br := Pose.e(2.62 - 0.75 * tr - 1.45 * ra, 0.0, k * -(0.06 + 1.15 * tr * (1.0 - ra) + 0.10 * ra)); var bc := Pose.e(0.10 + 0.75 * tr + 1.75 * ra); var bh := Pose.e(0.02 + 0.95 * ge, 0.0, k * -(0.05 + 0.50 * ge + 0.42 * ec)); var bg := Pose.e(-0.10 - 1.95 * ge - 0.25 * ec) # brasse
		var q := fposmod(c + 0.5 * g, 1.0); var tir := q < 0.56; var an := 2.80 - 2.80 * (q / 0.56) if tir else -3.48 * ((q - 0.56) / 0.44); var hr := 0.0 if tir else sin(PI * (q - 0.56) / 0.44); var cb := Quaternion(Vector3.BACK, k * -(0.10 + 0.42 * hr)) * Quaternion(Vector3.RIGHT, an); var cc := Pose.e(0.12 + (0.85 * sin(PI * q / 0.56) if tir else 1.35 * hr)); var bt := sin(P * 3.0 + PI * g); var ch := Pose.e(0.04 + 0.22 * bt, 0.0, k * -0.03); var cg := Pose.e(-0.18 - 0.20 * sin(P * 3.0 + PI * g - 0.9)) # crawl
		Q[5 + 3 * g] = sur.slerp(br.slerp(cb, cr), pl) if cr < 0.02 or pl < 0.98 else br.slerp(cb, cr); Q[6 + 3 * g] = sc.slerp(bc.slerp(cc, cr), pl); Q[7 + 3 * g] = Pose.e(0.12 * tr * pl, 0.0, 0.0); Q[11 + 3 * g] = jh.slerp(bh.slerp(ch, cr), pl); Q[12 + 3 * g] = jg.slerp(bg.slerp(cg, cr), pl); Q[13 + 3 * g] = Pose.e(-0.35).slerp(Pose.e(-0.95 + 1.10 * ge * (1.0 - cr)), pl)
	var surf := lerpf(1.15 - p.J[0].y + 0.02 * sin(tt * 2.2) - 0.05, pr - 0.17 - 0.02 * cr + 0.05 * tr * (1.0 - cr) - p.J[0].y, pl); return Vector3(0.0, lerpf(surf, 0.05, sous), 0.0)
func _ressort(dt: float) -> void: # genoux : ressort amorti, lancé par la force de la réception
	var n := maxi(1, ceili(dt / 0.012)); var h := dt / n; for i in n: res_v += (-res * 190.0 - res_v * 21.0) * h; res = clampf(res + res_v * h, -0.05, 0.40)
func _cheville(f: Pied) -> Vector3:
	var B := Basis(_incl(f.n)) * Basis(Vector3.UP, f.yaw); var c := BOUT if f.a > 0.0 else TALON; return f.p + B * (c + Basis(Vector3.RIGHT, -f.a) * (Vector3(0, CHEV, 0) - c))
func _incl(n: Vector3) -> Quaternion: return Quaternion(Vector3.UP, n) if n.y < 0.9999 else Quaternion.IDENTITY
func _hanche(Q: Array[Quaternion], T: Vector3, g: int) -> Vector3: return p.J[0] + T + Q[0] * (p.J[11 + 3 * g] - p.J[0])
func _jambes(I: Transform3D, Q: Array[Quaternion], T: Vector3) -> void:
	for g in 2:
		var f := pieds[g]; var F := (I.basis * Basis(_incl(f.n)) * Basis(Vector3.UP, f.yaw)).orthonormalized().get_rotation_quaternion(); var c := I * _cheville(f)
		Pose.ik(p.J, p.par, Q, T, 11 + 3 * g, c, (F * Vector3((2 * g - 1) * 0.10, 0.0, -1.0) + Vector3(0, 0.25, -0.5)).normalized(), F * Quaternion(Vector3.RIGHT, -f.a))
func _buste(dt: float, X: Transform3D, Q: Array[Quaternion], P: float, s: float) -> void:
	var av := -X.basis.z; var af := acc.dot(av); var pn := (pieds[0].n + pieds[1].n).normalized(); var pe := -pn.dot(av) # > 0 : ça monte
	pen = pen.lerp(Vector2(clampf(-af * 0.020, -0.26, 0.24) - 0.13 * u - 0.24 * smoothstep(4.5, 7.8, s) - clampf(pe, -0.6, 0.6) * (0.55 if pe > 0.0 else 0.38) * amp - res * 0.9, clampf(s * tour * 0.040, -0.34, 0.34)), 1.0 - exp(-dt * 6.5))
	# au départ la tête et les épaules partent d'abord, le bassin suit ; au freinage le haut du corps continue sur sa lancée
	elan = lerpf(elan, clampf(af * 0.040, -0.34, 0.62), 1.0 - exp(-dt * (18.0 if absf(af) > 3.0 else 5.0))); _torse(dt, af, s)
	var desc := smoothstep(0.16, 0.50, -pe) * amp; equi = lerpf(equi, clampf(desc + absf(tour) * 0.05 * u + absf(elan) * 0.25, 0.0, 1.0), 1.0 - exp(-dt * 5.0))
	var sn := sin(P); var co := cos(P); var A := amp; var re := sin(tt * lerpf(1.5, 5.2, souffle)) * lerpf(0.010, 0.030, souffle) * (1.0 - 0.6 * A)
	var ta := sin(2.0 * P + 0.5) * lerpf(0.018, 0.055, u) * A; var va_ := 1.0 + 0.16 * sin(tt * 0.83) + 0.10 * sin(tt * 2.1 + 1.0) # chaque foulée tasse un peu le buste ; aucune n'est identique
	Q[0] = Pose.e(pen.x * 0.50, sn * lerpf(0.12, 0.21, u) * A * va_, co * lerpf(0.060, 0.075, u) * A + pen.y * 0.50)
	Q[1] = Pose.e(pen.x * 0.30 - elan * 0.42 + re + ta * 0.5 + torse.x * 0.4, -sn * lerpf(0.12, 0.23, u) * A * va_, pen.y * 0.28 - co * lerpf(0.055, 0.065, u) * A + torse.y * 0.4)
	Q[2] = Pose.e(pen.x * 0.20 - elan * 0.50 + re + ta - 0.03 * souffle + torse.x * 0.6, -sn * lerpf(0.14, 0.29, u) * A * va_, -co * lerpf(0.040, 0.050, u) * A + torse.y * 0.6)
	for g in 2:
		var q := P + PI * g; var c := 1 - 2 * g; var ar := -sin(q) * lerpf(0.40, 0.86, u) * A; ar *= lerpf(1.0, 0.72, u) if ar > 0.0 else 1.0; var ro := absf(res_v) * 0.10 + res * 1.1; var ec := equi * (0.62 + 0.16 * sin(tt * 4.7 + 2.3 * g)) + maxf(torse.y * c, 0.0) * 1.2; Q[5 + 3 * g] = Pose.e(ar * (1.0 - 0.45 * equi) - 0.04 - pen.x * 0.30 - elan * 0.25 + ro * 0.6, c * maxf(ar, 0.0) * -0.40 * u, c * -(0.09 + 0.07 * u + ro + ec)); Q[6 + 3 * g] = Pose.e(0.23 + lerpf(0.10, 1.16, u) * A + maxf(0.0, ar) * 0.45 + ro * 0.6); Q[7 + 3 * g] = Pose.e(0.05, 0.0, c * 0.04)
		if bute > 0.0: var b := smoothstep(0.0, 0.5, bute); var w := tt * 13.0 + PI * g; Q[5 + 3 * g] = Q[5 + 3 * g].slerp(Pose.e(0.7 + 0.7 * sin(w), 0.0, c * -(0.8 + 0.35 * cos(w))), b); Q[6 + 3 * g] = Q[6 + 3 * g].slerp(Pose.e(0.7), b)
	if bute > 0.0: Q[1] = Q[1] * Pose.e(-0.42 * bute); Q[2] = Q[2] * Pose.e(-0.18 * bute, 0.15 * sin(tt * 11.0) * bute)
	var rg := wrapf(j.jeu.cam.yaw - j.cap, -PI, PI); if absf(rg) > 2.2: rg = 0.0 # il ne se tord pas pour regarder derrière lui
	tete = tete.lerp(Vector2(clampf(rg, -1.05, 1.05) * lerpf(0.85, 0.40, A) + clampf(tour * 0.07, -0.35, 0.35), clampf(j.jeu.cam.pit + 0.12, -0.5, 0.5) * lerpf(0.55, 0.25, A)), 1.0 - exp(-dt * 6.0)); var dr := -(pen.x) * 0.80 + elan * 0.34 - torse.x * 0.6
	Q[3] = Pose.e(dr * 0.20 - elan * 0.22 + tete.y * 0.4, tete.x * 0.42 + sn * 0.14 * A * u + sn * 0.05 * A, -pen.y * 0.40 - torse.y * 0.5); Q[4] = Pose.e(dr * 0.80 + elan * 0.16 + tete.y * 0.6 + sin(2.0 * P + 0.7) * 0.022 * A * u, tete.x * 0.58 + sn * 0.13 * A * u + sn * 0.05 * A, -pen.y * 0.30 - torse.y * 0.3)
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
func _glisse_assis(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], s: float) -> Vector3: ## pente trop raide : il dévale sur les fesses, talons devant, les mains freinent derrière
	t_gli += dt; _ressort(dt); ycorps = X.origin.y; bas = 0.0; pbas = 0.0; bouge = false; var la := acc.dot(X.basis.x); pen = pen.lerp(Vector2(0.0, clampf(-la * 0.05, -0.35, 0.35)), 1.0 - exp(-dt * 7.0)); frein = lerpf(frein, j.freine, 1.0 - exp(-dt * 7.0)); equi = lerpf(equi, 0.4, 0.05)
	_sol(X.origin, pieds[0]); var n := (I.basis * pieds[0].bn).normalized(); n.x *= 0.5; pen_gl = lerpf(pen_gl, clampf(atan2(-n.z, n.y), 0.15, 1.0), 1.0 - exp(-dt * 8.0)) if t_gli > 0.05 else clampf(atan2(-n.z, n.y), 0.15, 1.0); var al_ := pen_gl; var d := Vector3(0, -sin(al_), -cos(al_)); var nn := Vector3(0, cos(al_), -sin(al_)); var c0 := I * Vector3(X.origin.x, pieds[0].but.y, X.origin.z)
	var vib := sin(tt * 27.0) * 0.008 * minf(s / 5.0, 1.0) + sin(tt * 11.0) * 0.010 * minf(s / 8.0, 1.0); var T := c0 + nn * (0.145 + vib) - p.J[0]; var lb := 0.36 - al_ * 0.25 - 0.10 * frein
	Q[0] = Pose.e(lb * 0.55, 0.0, pen.y * 0.35); Q[1] = Pose.e(-0.10 + 0.04 * sin(tt * 5.1), 0.10 * sin(tt * 2.3), -pen.y * 0.3); Q[2] = Pose.e(-0.12 + vib * 4.0, 0.08 * sin(tt * 2.9 + 1.0), -pen.y * 0.3); Q[3] = Pose.e(-0.12, clampf(tour * 0.06, -0.3, 0.3)); Q[4] = Pose.e(-0.10 - 0.10 * frein, clampf(tour * 0.06, -0.3, 0.3), 0.0)
	for g in 2:
		var c := float(2 * g - 1); var sa := sin(tt * 6.3 + g * 2.2) * minf(s / 6.0, 1.0); var pc := c0 + d * (0.60 - 0.10 * g + 0.03 * sa - 0.08 * frein) + nn * (0.085 + 0.03 * maxf(sa, 0.0)) + Vector3(c * (0.13 + 0.05 * frein), 0, 0); var F := Quaternion(Vector3.UP, c * -0.18) * Quaternion(Vector3.RIGHT, -al_ + 0.45 + 0.25 * frein)
		Pose.ik(p.J, p.par, Q, T, 11 + 3 * g, pc, (nn + Vector3(c * 0.25, 0, 0)).normalized(), F); pieds[g].p = X * (pc - nn * 0.088); pieds[g].n = pieds[0].bn; pieds[g].yaw = j.cap; pieds[g].a = 0.0; pieds[g].appui = true; pieds[g].s = 1.0
		var lib := smoothstep(0.1, 0.9, sin(tt * 1.1 + PI * g)) * (1.0 - frein) * minf(s / 4.0, 1.0); var pm := c0 - d * 0.20 + nn * (0.05 + 0.42 * lib) + Vector3(c * (0.36 + 0.16 * lib), 0, 0) - d * 0.0; Pose.ik(p.J, p.par, Q, T, 5 + 3 * g, pm, Vector3(c * 0.8, 0.1, 0.7), Quaternion(Vector3.UP, c * -0.7) * Quaternion(Vector3.BACK, c * 1.35 * (1.0 - lib * 0.6)) * Quaternion(Vector3.RIGHT, 1.3 - al_ * 0.6))
	return T
func fin_glisse(s: float) -> void: ## il se redresse et repart en marchant, emporté par ce qui lui reste d'élan
	etat = "sol"; fondu(0.28); ycorps = p.global_position.y; bas = -0.10; if s > 4.0: bute = clampf(s * 0.07, 0.3, 0.8)
	ph = -0.5; bouge = s > 0.4
# --- en l'air ---
func saute() -> void: etat = "air"; t_air = 0.0; fondu(0.12); meneur = 0 if not pieds[0].appui else 1; if amp < 0.3: meneur = 1
func tombe() -> void: etat = "air"; t_air = 0.25; fondu(0.22)
func touche(f: float) -> void: ## réception : f, vitesse de chute
	etat = "sol"; fondu(0.10); var X := p.global_transform; res_v = clampf(f * 0.66, 0.0, 11.0); bas = 0.0; ycorps = X.origin.y
	for g in 2: var d := pieds[g]; d.appui = true; d.s = 1.0; d.yaw = j.cap; d.a = 0.0; _sol(d.p, d); d.p = d.but; d.n = d.bn; j.pas(d.p, d.n, d.yaw, g, 5.0 + f)
	ph = -0.5 * meneur; bouge = Vector2(j.velocity.x, j.velocity.z).length() > 0.4
func _air(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion]) -> Vector3:
	t_air += dt; var vy := j.velocity.y; var m := smoothstep(2.0, -4.5, vy); var lg := smoothstep(0.75, 1.4, t_air); var s := va.length(); var el := smoothstep(1.0, 5.0, s)
	_ressort(dt); ycorps = X.origin.y; bas = lerpf(bas, 0.0, 1.0 - exp(-dt * 10.0)); pen = pen.lerp(Vector2(lerpf(-0.16, -0.05, m) * el - 0.10 * m, 0), 1.0 - exp(-dt * 8.0))
	Q[0] = Pose.e(pen.x * 0.5); Q[1] = Pose.e(pen.x * 0.5 - 0.10 * m); Q[2] = Pose.e(-0.05); Q[3] = Pose.e(0.05 - 0.10 * m); Q[4] = Pose.e(0.10 - 0.16 * m, clampf(tour * 0.05, -0.3, 0.3))
	for g in 2:
		var c := 1 - 2 * g; var me := g == meneur; var w := tt * 11.0 + PI * g; var mo := Pose.e((-0.75 if me else 1.25) * lerpf(0.5, 1.0, el) + 0.25, 0, c * -0.35); var de := Pose.e(0.55, 0, c * -(0.95 + 0.10 * sin(tt * 9.0))); var mv := Pose.e(1.1 + 0.9 * sin(w), 0, c * -(1.0 + 0.4 * cos(w)))
		Q[5 + 3 * g] = mo.slerp(de, m).slerp(mv, lg); Q[6 + 3 * g] = Pose.e(lerpf(1.15, 0.65, m)); Q[7 + 3 * g] = Pose.e(0.1)
		var mt := Vector3(-c * 0.09, 0.36 if me else 0.13, -0.26 if me else 0.34) if el > 0.3 else Vector3(-c * 0.10, 0.17, -0.02 if me else 0.10); var ds := Vector3(-c * 0.13, 0.02, (-0.20 if me else 0.08) * lerpf(0.4, 1.0, el)); var bt := Vector3(0, 0.10 + 0.10 * sin(w * 0.8), 0.16 * cos(w * 0.8)) * lg
		var f := pieds[g]; f.appui = false; f.p = X * (mt.lerp(ds, m) + bt); f.n = Vector3.UP; f.yaw = j.cap; f.a = lerpf(-0.15 if me else 0.95, 0.30, m)
	var T := Vector3(0, -res, 0); _jambes(I, Q, T); return T
# --- roulade ---
func roulade() -> void: etat = "roule"; t_rou = 0.0; fondu(0.13)
func _roule(dt: float, Q: Array[Quaternion]) -> Vector3:
	t_rou += dt; var x := clampf(t_rou / Joueur.T_ROULE, 0.0, 1.0); var th := TAU * (x * x * (3.0 - 2.0 * x) * 0.55 + x * 0.45); var ra := smoothstep(0.0, 0.16, x) * smoothstep(1.0, 0.80, x); ra = maxf(ra, 0.35)
	Q[0] = Pose.e(-th); Q[1] = Pose.e(-0.62 * ra); Q[2] = Pose.e(-0.42 * ra); Q[3] = Pose.e(-0.45 * ra); Q[4] = Pose.e(-0.50 * ra)
	for g in 2: var c := 1 - 2 * g; Q[11 + 3 * g] = Pose.e(2.05 * ra, 0, c * -0.10); Q[12 + 3 * g] = Pose.e(-2.25 * ra); Q[13 + 3 * g] = Pose.e(0.2 - 0.5 * ra); Q[5 + 3 * g] = Pose.e(1.25 * ra, 0, c * -0.30); Q[6 + 3 * g] = Pose.e(1.45 * ra)
	var T := Vector3(0, 0, 0); T.y = _touche(Q, T); if x >= 1.0: _debout(0.20)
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
const LEVE := {
	true: [[0.50, {0: [0.34], 1: [-0.30], 2: [-0.15], 3: [-0.10], 4: [-0.05], 11: [1.55, -0.08], 12: [-1.05], 13: [0.25], 14: [1.25, 0.08], 15: [-1.35], 16: [0.2], 5: [-0.75, -0.30], 6: [0.25], 8: [-0.75, 0.30], 9: [0.25]}], [0.98, {0: [-0.72], 1: [-0.35], 2: [-0.15], 3: [0.35], 4: [0.40], 11: [2.25, -0.10], 12: [-2.15], 13: [0.45], 14: [2.05, 0.10], 15: [-2.20], 16: [0.65], 5: [1.10, -0.20], 6: [0.35], 8: [0.9, 0.25], 9: [0.45]}]],
	false: [[0.50, {0: [-1.18], 1: [-0.05], 2: [0.05], 3: [0.35], 4: [0.35], 11: [1.45, -0.08], 12: [-1.85], 13: [-0.9], 14: [1.05, 0.08], 15: [-1.60], 16: [-0.9], 5: [1.38, -0.12], 6: [0.12], 8: [1.38, 0.12], 9: [0.12]}], [1.00, {0: [-0.46], 1: [-0.30], 2: [-0.10], 3: [0.30], 4: [0.25], 11: [1.95, -0.06], 12: [-1.80], 13: [0.30], 14: [0.45, 0.06], 15: [-1.90], 16: [-0.45], 5: [1.05, -0.12], 6: [0.65], 8: [0.35, 0.20], 9: [0.5]}]]}
func _cle(d: Dictionary) -> Array[Quaternion]:
	var Q: Array[Quaternion] = []; Q.resize(p.J.size()); Q.fill(Quaternion.IDENTITY); for i: int in d: var a: Array = d[i]; Q[i] = Pose.e(a[0], 0.0, a[1] if a.size() > 1 else 0.0)
	return Q
func _leve(dt: float, Q: Array[Quaternion]) -> Vector3:
	t_lev += dt; var K: Array = LEVE[dos_]; var a := _cle(K[0][1]); var b := _cle(K[1][1]); var t0: float = K[0][0]; var t1: float = K[1][0]; var fin := t1 + 0.42; var c := Pose.calc(p.J, "attente", 0.0)[0] as Array[Quaternion]
	var w := smoothstep(t0, t1, t_lev); var z := smoothstep(t1, fin, t_lev); for i in 17: Q[i] = a[i].slerp(b[i], w).slerp(c[i], z)
	var T := Vector3.ZERO; T.y = _touche(Q, T); if t_lev >= fin: _debout(0.25)
	return T
# --- queue et oreilles ---
func _queue(dt: float, Q: Array[Quaternion], v: Vector3, s: float) -> void: # chaque segment suit le précédent avec un peu de retard
	if Q.size() < 23: return
	var bx := clampf(v.y * 0.035, -0.42, 0.25) - 0.030 * minf(s, 8.0); var by := -clampf(tour * 0.075, -0.45, 0.45) + 0.12 * sin(TAU * ph + 1.0) * amp + 0.13 * sin(tt * 1.1) * (1.0 - amp)
	if etat == "glisse": bx = 0.30 - 0.03 * minf(s, 12.0); by = clampf(-pen.y * 0.9, -0.5, 0.5) + 0.16 * sin(tt * 3.3) # la queue sert de balancier
	if etat == "nage": bx = 0.12 * sin(tt * 4.6) * pr_nage.x + lerpf(-0.10, 0.62, pr_nage.x); by = 0.55 * sin(tt * lerpf(2.4, 5.4, pr_nage.x)) * lerpf(0.5, 1.0, pr_nage.x) # elle godille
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
