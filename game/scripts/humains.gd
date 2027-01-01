class_name Humains extends RefCounted
## Réactions humaines des passants et des conducteurs : reculer d'un pas, s'écarter, râler, regarder un accident, appeler les secours, descendre constater les dégâts.
const REAGIT := 20 # état d'un passant pris en charge ici (à la suite des états de foule.gd)
enum { FIXE, RECULE, ECART, TEMOIN, CONDUC }
## Gestes ajoutés à ceux de foule.gd : images, tours, durée d'un tour complet en secondes
const GESTES := {"recule": [20, 1.0, 1.0], "pietine": [16, 1.0, 0.9], "appelle": [40, 2.0, 7.0], "filme": [32, 2.0, 7.0], "croise": [32, 2.0, 7.0], "montre": [24, 1.0, 2.6], "proteste": [32, 2.0, 2.6], "souffle": [24, 1.0, 2.4], "bouche": [32, 2.0, 7.0], "examine": [32, 2.0, 6.0], "salue": [24, 1.0, 1.0], "salueg": [24, 1.0, 1.0],
	"coucou": [24, 1.0, 1.1], "regarde": [32, 2.0, 7.0], "rit": [32, 2.0, 2.4], "adosse": [32, 2.0, 7.0], "jongle": [24, 1.0, 0.66], "assoit": [24, 1.0, 1.0], "banctel": [32, 2.0, 7.0], "bancparle": [40, 2.0, 5.0], "banclas": [32, 2.0, 8.0]}
class Etat:
	var k := 0; var t := 0.0; var w := Vector3.ZERO; var reg := Vector3.ZERO; var an := "attente"; var et := 0; var an0 := ""; var p0 := Vector3.ZERO; var cap0 := 0.0; var t0 := 0.0; var a: Trafic.Auto; var inc: Inc; var ph := 0; var suite := ""; var retard := 0.0; var v := 1.4
class Inc:
	var p := Vector3.ZERO; var t := 0.0; var f := 0.0; var a: Trafic.Auto; var appel := false; var film := 0; var feu := false; var n := 0
var F: Foule
var inc: Array[Inc] = []
func _init(f: Foule) -> void: F = f

# --- gestes ---
static func pose(J: PackedVector3Array, par: PackedInt32Array, a: String, p: float) -> Array: ## comme Pose.calc, avec les gestes d'ici : les mains vont à un endroit précis du corps
	if not GESTES.has(a): return Pose.calc(J, a, p)
	var s := sin(p); var q: Array
	match a:
		"recule": q = Pose.calc(J, "marche", -p); for i in range(Pose.CG, Pose.PD + 1): q[0][i] = Quaternion.IDENTITY.slerp(q[0][i], 0.72)
		"pietine": q = Pose.calc(J, "marche", p); for i in range(Pose.CG, Pose.PD + 1): q[0][i] = Quaternion.IDENTITY.slerp(q[0][i], 0.34); for b: int in [Pose.BG, Pose.BD]: q[0][b] = Quaternion.IDENTITY.slerp(q[0][b], 0.3)
		"salue", "salueg": q = Pose.calc(J, "marche", p)
		"banctel", "bancparle", "banclas": q = Pose.calc(J, "banc", p)
		_: q = Pose.calc(J, "attente", p)
	var R: Array[Quaternion] = q[0]; var T: Vector3 = q[1]; var y := J[Pose.TET].y; var e := J[Pose.BD].y; var x := absf(J[Pose.BD].x); var bas := Vector3(0, -1, 0)
	var main := func(g: int, c: Vector3, pole: Vector3) -> void: Pose.ik(J, par, R, T, Pose.BD if g > 0 else Pose.BG, c + T, pole)
	var cuisse := func(g: int) -> void: main.call(g, Vector3(g * 0.12, J[Pose.CG].y + 0.085, -0.29), Vector3(g * 0.8, -0.6, 0.6)) # main posée sur la cuisse, assis
	match a:
		"recule": R[Pose.DOS] = Pose.e(0.07); R[Pose.TET] = Pose.e(-0.05); for g: int in [-1, 1]: main.call(g, Vector3(g * (x + 0.05), e - 0.20 + 0.02 * s, -0.27), Vector3(g * 0.6, -1, 0.2))
		"appelle": main.call(1, Vector3(0.12, y - 0.02, -0.075), Vector3(0.30, -1, -0.45)); R[Pose.TET] = Pose.e(-0.05 + 0.03 * s, 0.22 * sin(p * 0.5), -0.07)
		"filme": R[Pose.TET] = Pose.e(0.0, 0.05 * s); for g: int in [-1, 1]: main.call(g, Vector3(g * 0.075, e + 0.06 + 0.008 * s, -0.37), Vector3(g * 0.5, -1, 0.1))
		"croise": R[Pose.DOS] = Pose.e(0.03 + 0.01 * s); main.call(1, Vector3(-0.045, e - 0.215, -0.185), Vector3(1, -0.9, 0.0)); main.call(-1, Vector3(0.045, e - 0.255, -0.215), Vector3(-1, -0.9, 0.0)); R[Pose.TET] = Pose.e(-0.02, 0.10 * sin(p * 0.5))
		"montre": main.call(1, Vector3(0.10 + 0.02 * s, e - 0.04 + 0.025 * sin(p * 2.0), -0.47), Vector3(0.6, -1, 0)); R[Pose.TOR] = Pose.e(0, 0.10); R[Pose.TET] = Pose.e(0.0, 0.10 * s)
		"proteste": R[Pose.DOS] = Pose.e(-0.05 - 0.03 * absf(s)); R[Pose.TET] = Pose.e(0.03, 0.13 * sin(p * 2.0)); for g: int in [-1, 1]: main.call(g, Vector3(g * (x + 0.10 + 0.05 * absf(s)), e - 0.25 + 0.13 * absf(s), -0.27), Vector3(g * 0.5, -1, 0.3))
		"souffle": R[Pose.H] = Pose.e(0.0); R[Pose.DOS] = Pose.e(-0.13 + 0.05 * s); R[Pose.TOR] = Pose.e(-0.05 + 0.03 * s); R[Pose.TET] = Pose.e(-0.06); main.call(1, Vector3(0.0, e - 0.14, -0.165), Vector3(1, -0.7, 0.0))
		"bouche": R[Pose.TET] = Pose.e(-0.03, 0.06 * s); main.call(1, Vector3(0.03, y - 0.035, -0.155), Vector3(0.7, -1, 0)); main.call(-1, Vector3(0.08, e - 0.24, -0.19), Vector3(-1, -0.7, 0.1))
		"examine": # penché, une main sur chaque genou
			R[Pose.H] = Pose.e(-0.42); R[Pose.DOS] = Pose.e(-0.22); R[Pose.TOR] = Pose.e(-0.10); R[Pose.COU] = Pose.e(0.20); R[Pose.TET] = Pose.e(0.16, 0.22 * s); T.z = 0.12
			for g in 2: var o := 3 * g; R[Pose.CG + o] = Pose.e(0.70, 0.0, (1 - 2 * g) * -0.06); R[Pose.TG + o] = Pose.e(-0.42); R[Pose.PG + o] = Pose.e(0.14)
			T.y = 0.0; T.y = Pose.sol(J, R); var G := Pose.globales(J, par, R, T); for g: int in [-1, 1]: var c: Vector3 = G[Pose.TD if g > 0 else Pose.TG].origin + Vector3(g * 0.02, 0.10, -0.075); Pose.ik(J, par, R, T, Pose.BD if g > 0 else Pose.BG, c, Vector3(g, 0.3, 0.4))
		"salue", "salueg": # main levée du côté de la voiture, regard vers le conducteur
			var c := 1 if a == "salue" else -1; main.call(c, Vector3(c * (x + 0.12 + 0.05 * sin(p * 2.0)), y - 0.01, -0.20), Vector3(c * 0.35, -1, -0.2)); R[Pose.TET] = Pose.e(0.02, c * -0.6); R[Pose.TOR] = Pose.e(0.0, c * -0.15)
		"coucou": main.call(1, Vector3(x + 0.10 + 0.06 * sin(p * 2.0), y + 0.02, -0.22), Vector3(0.5, -1, -0.1)); R[Pose.TET] = Pose.e(0.03, 0.0, -0.05); R[Pose.TOR] = Pose.e(0.0, 0.0, 0.03)
		"regarde": R[Pose.DOS] = Pose.e(-0.05 + 0.012 * s); R[Pose.COU] = Pose.e(-0.06); R[Pose.TET] = Pose.e(-0.05 + 0.04 * sin(p * 0.5), 0.24 * sin(p * 0.5), 0.04 * s); for g: int in [-1, 1]: main.call(g, Vector3(g * 0.055, e - 0.50, 0.155), Vector3(g * 1.0, -0.2, 0.6)) # mains dans le dos
		"rit": var o := absf(sin(p * 2.0)); R[Pose.DOS] = Pose.e(0.05 - 0.07 * o); R[Pose.COU] = Pose.e(0.05); R[Pose.TET] = Pose.e(0.12 - 0.05 * o, 0.06 * s); main.call(1, Vector3(0.05, e - 0.33 + 0.01 * o, -0.17), Vector3(1, -0.8, 0.1))
		"adosse": # le dos au mur, un pied en appui derrière, le téléphone en main
			T = Vector3(0, -0.02, 0.06); R[Pose.H] = Pose.e(0.09); R[Pose.CG] = Pose.e(0.03, 0.0, -0.03); R[Pose.TG] = Pose.e(-0.06); R[Pose.PG] = Pose.e(-0.05); R[Pose.CD] = Pose.e(0.62, 0.0, 0.05); R[Pose.TD] = Pose.e(-1.22); R[Pose.PD] = Pose.e(0.15); R[Pose.COU] = Pose.e(-0.18); R[Pose.TET] = Pose.e(-0.24 + 0.02 * s, 0.05)
			main.call(1, Vector3(0.05, e - 0.20 + 0.004 * s, -0.27), Vector3(0.7, -1, 0.1)); main.call(-1, Vector3(0.03, e - 0.30, -0.19), Vector3(-0.9, -0.8, 0.1)); T.y += Pose.sol(J, R)
		"jongle": var u := p / TAU; R[Pose.TET] = Pose.e(0.05, 0.05 * sin(p + 0.8)); R[Pose.DOS] = Pose.e(-0.02, 0.03 * s); main.call(1, Rue.main_jongle(1, u) - T, Vector3(0.5, -1, 0.5)); main.call(-1, Rue.main_jongle(-1, u + 0.5) - T, Vector3(-0.5, -1, 0.5))
		"assoit": # p : 0 debout, presque un tour = assis
			var u := clampf(p / TAU / 0.96, 0.0, 1.0); var b := Pose.calc(J, "banc", 0.0); for i in R.size(): R[i] = R[i].slerp(b[0][i], u)
			var pl := sin(PI * minf(u * 1.05, 1.0)); R[Pose.H] = Pose.e(-0.42 * pl) * R[Pose.H]; R[Pose.TET] = Pose.e(0.22 * pl) * R[Pose.TET]; for g in 2: R[Pose.CG + 3 * g] = Pose.e(0.42 * pl) * R[Pose.CG + 3 * g]
			T.y = (0.565 - J[Pose.CG].y) * u
		"banctel": R[Pose.DOS] = Pose.e(-0.10); R[Pose.COU] = Pose.e(-0.20); R[Pose.TET] = Pose.e(-0.26 + 0.02 * s, 0.05); main.call(1, Vector3(0.05, e - 0.24 + 0.004 * s, -0.30), Vector3(0.7, -1, 0.0)); main.call(-1, Vector3(-0.03, e - 0.29, -0.28), Vector3(-0.7, -1, 0.0))
		"bancparle": R[Pose.TOR] = Pose.e(0.0, 0.10 * sin(p * 0.5)); R[Pose.TET] = Pose.e(0.03 * sin(p * 2.0), 0.35 * sin(p * 0.5)); main.call(1, Vector3(0.12 + 0.04 * s, e - 0.27 + 0.05 * sin(p * 2.0), -0.27), Vector3(0.8, -1, 0.2)); cuisse.call(-1)
		"banclas": R[Pose.DOS] = Pose.e(0.07 + 0.012 * s); R[Pose.TET] = Pose.e(0.02, 0.45 * sin(p * 0.5)); R[Pose.TG] = Pose.e(-1.25); R[Pose.CD] = R[Pose.CD] * Pose.e(0.03); cuisse.call(1); cuisse.call(-1)
	return [R, T]

# --- entrer dans une réaction, en sortir ---
func _prend(g: Foule.Gens, k: int, t: float, reg: Vector3) -> Etat:
	var e := Etat.new(); if g.re: e.et = g.re.et; e.an0 = g.re.an0; e.p0 = g.re.p0; e.cap0 = g.re.cap0; e.t0 = g.re.t0
	else: e.et = g.et; e.an0 = g.an; e.p0 = g.p; e.cap0 = g.cap; e.t0 = g.t
	e.k = k; e.t = t; e.reg = reg; e.v = g.v; g.re = e; g.et = REAGIT; g.h = 0.0; return e
func _reprend(g: Foule.Gens) -> void: ## retour à ce qu'il faisait
	var e := g.re; g.re = null; g.et = e.et; g.t = e.t0; g.an = e.an0
	if e.et == Foule.STATIQUE:
		if g.p.distance_to(e.p0) > 0.7: var r := _prend(g, TEMOIN, 0.0, e.p0); r.et = e.et; r.an0 = e.an0; r.p0 = e.p0; r.cap0 = e.cap0; r.w = e.p0; r.suite = "place" # il revient d'abord à sa place
		else: g.cap = e.cap0
	elif e.et == Foule.TRAVERSE: g.t = 9.0
	elif e.et == Foule.FLANE: g.f = g.p; g.t = F.rng.randf_range(0.5, 2.0)
	elif e.et == Foule.COURT or e.et == Foule.SAUTE: g.et = Foule.COURT; g.t = 0.0
func _tourne(g: Foule.Gens, vers: Vector3, dt: float, vif := 4.5) -> bool: ## se tourne vers un point en piétinant ; vrai quand il y est
	var w := vers - g.p; w.y = 0.0; if w.length() < 0.3: return true
	var c := atan2(-w.x, -w.z); var d := absf(angle_difference(g.cap, c)); g.cap = rotate_toward(g.cap, c, vif * dt * clampf(d * 1.6, 0.25, 1.0)); return d < 0.3
func _geste(g: Foule.Gens, a: String, dt: float) -> void: ## joue un geste, depuis son début
	if g.an != a: g.an = a; g.ph = 0.0 if GESTES.has(a) else g.ph
	else: g.ph = fposmod(g.ph + dt / (float(GESTES[a][2]) if GESTES.has(a) else 8.0), 1.0)
func _marche(g: Foule.Gens, vers: Vector3, v: float, dt: float) -> bool: ## va vers un point ; vrai à l'arrivée
	var w := vers - g.p; w.y = 0.0; var l := w.length(); if l < 0.25: return true
	var c := F.voie(g, atan2(-w.x, -w.z), minf(l, 1.7), dt); g.cap = rotate_toward(g.cap, c, 5.0 * dt); v *= clampf(cos(g.cap - c), 0.12, 1.0) * clampf(l / 0.7, 0.45, 1.0) * F.frein(g); g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * minf(v * dt, l); g.an = "course" if v > 2.5 else "marche"; g.ph = fposmod(g.ph + v * dt / (1.45 if v <= 2.5 else 2.7), 1.0); _pied(g, dt); return false
func _pied(g: Foule.Gens, dt: float) -> void: ## garde les pieds sur le sol réel
	g.vis -= dt; if g.vis < 0.0: g.vis = 0.12; var s := F._sol(g.p); g.sy = s.y if s != Vector3.INF and absf(s.y - g.p.y) < 0.8 else g.p.y
	g.p.y = lerpf(g.p.y, g.sy, 1.0 - exp(-dt * 14.0))
func entre(a: Vector3, b: Vector3) -> bool: return F.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP, b + Vector3.UP, 1)).is_empty() # rien entre eux
func _libre(p: Vector3, d: Vector3, l: float) -> bool: return F.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.UP + d * l, 1)).is_empty()

# --- une voiture arrive ---
func danger(g: Foule.Gens, q: Array, tc: float, mi: Vector3, sp: float) -> bool: ## passage le plus proche dans tc secondes, à mi de lui ; vrai s'il faut plonger
	var hw: float = q[4] + 0.36; var d := mi.length(); var n: Vector3 = mi / d if d > 0.15 else (q[2] as Basis).x; n.y = 0.0; n = n.normalized(); var manque := hw + 0.35 - d
	if manque < 0.0: return false
	if g.re and (g.re.k == ECART or (g.re.k == RECULE and tc > 0.6)): return false
	if not _libre(g.p, n, manque + 0.5): n = -n; manque = hw + 0.35 + d
	if tc < 0.42 and manque > 0.55 and sp > 7.0: g.cap = atan2(-n.x, -n.z); return true # trop tard pour marcher : il se jette
	var e := _prend(g, RECULE if manque < 0.95 and tc > 0.45 or sp < 6.0 else ECART, 0.0, q[0]); e.w = n; e.t = clampf(manque / (1.5 if e.k == RECULE else 3.8), 0.35, 1.1); e.a = null; return false
func apres(g: Foule.Gens, reg: Vector3) -> void: ## la voiture est passée : il se retourne vers elle, et le dit
	var x := F.rng.randf(); var e := _prend(g, FIXE, F.rng.randf_range(1.6, 3.4), reg); e.an = "proteste" if x < 0.45 else ("souffle" if x < 0.75 else "montre")

# --- accident ---
func accident(p: Vector3, f: float, a: Trafic.Auto) -> void:
	for i in inc: if i.p.distance_to(p) < 16.0 and i.t < 50.0: i.f = maxf(i.f, f); i.a = i.a if i.a else a; if i.a == a: _descend(i); return
	var i := Inc.new(); i.p = p; i.f = f; i.a = a; inc.append(i); if inc.size() > 3: inc.pop_front()
	for g in F.gens:
		var d := g.p.distance_to(p); if d > 42.0 or g.et in [Foule.SAUTE, Foule.TRAVERSE] or (g.acte and g.acte.k in [Rue.BANC, Rue.JONGLE]) or (g.re and g.re.k != FIXE) or F.rng.randf() > (1.0 if d < 14.0 else 0.8 if d < 26.0 else 0.4): continue
		var reste := d < 30.0 and i.n < (9 if World.hq else 4) and F.rng.randf() < 0.7 and f > 4.0; var e := _prend(g, TEMOIN if reste else FIXE, F.rng.randf_range(16.0, 38.0) if reste else F.rng.randf_range(2.0, 5.5), p); e.inc = i; e.retard = F.rng.randf_range(0.15, 0.9) + d * 0.012; e.an = "bouche" if F.rng.randf() < 0.3 and f > 6.0 else "attente"
		if reste:
			e.ph = -1; i.n += 1; e.v = g.v * F.rng.randf_range(0.95, 1.35)
	_descend(i)
func _poste(g: Foule.Gens, p: Vector3, n: int) -> Vector3: ## où se mettre pour regarder : au bord du trottoir, sans descendre sur la route
	var ec := (float(n / 2 + 1) * 1.15 + F.rng.randf_range(-0.25, 0.25)) * (1.0 if n % 2 else -1.0); var b := Vector3.INF; var bd := 1e9
	if g.z < 0:
		var A := F.C[g.a]; var B := F.C[g.b]; var u := (B - A).normalized(); var m := (Geometry3D.get_closest_point_to_segment(p, A, B) - A).dot(u) + ec # sur son trottoir à lui, sans couper par la chaussée
		b = A + u * clampf(m, 0.5, maxf(A.distance_to(B) - 0.5, 0.5)); bd = Geometry3D.get_closest_point_to_segment(g.p, A, B).distance_to(g.p)
	if b != Vector3.INF and bd < 6.0:
		var c := p - b; c.y = 0.0; b += c.normalized() * F.rng.randf_range(-0.7, 0.5)
		if b.distance_to(p) < 4.2: b = p + (b - p).normalized() * 4.2
	elif g.z < 0: b = g.p
	else: var r := g.p - p; r.y = 0.0; b = p + r.normalized().rotated(Vector3.UP, ec * 0.12) * F.rng.randf_range(6.5, 9.0)
	b.y = g.p.y; return b if b.distance_to(g.p) < 34.0 else g.p
func _descend(i: Inc) -> void: ## après un gros choc, le conducteur percuté descend voir
	var a := i.a; if a == null or a.gare or a.cond != null or i.f < 4.0 or a.veh == null or a.id in ["bus", "camion"] and i.f < 9.0: return
	var g := F._neuf(a.pos); g.et = REAGIT; g.re = Etat.new(); g.re.k = CONDUC; g.re.a = a; g.re.inc = i; g.re.ph = -1; g.re.t = F.rng.randf_range(1.0, 2.2); g.re.v = 1.35; g.h = -900.0; a.cond = g; a.acc = 9.0
	if a.veh.has_meta("pilote"): g.m = (a.veh.get_meta("pilote") as Node3D).get_meta("m", g.m)
func maj(dt: float) -> void:
	for k in range(inc.size() - 1, -1, -1):
		var i := inc[k]; i.t += dt; if i.a and i.a.veh: i.p = i.a.pos; i.feu = i.a.veh.feu > 0.3
		if i.t > 90.0 or i.p.distance_to(F.jeu.pos()) > 140.0: inc.remove_at(k)
func pres(p: Vector3, r: float) -> bool: ## un accident récent ici ?
	for i in inc: if i.p.distance_to(p) < r: return true
	return false

# --- à chaque image ---
func pas(g: Foule.Gens, dt: float) -> void:
	var e := g.re
	if e.retard > 0.0: e.retard -= dt; _geste(g, g.an if not g.an in ["marche", "course"] else "attente", dt); return
	match e.k:
		RECULE: # face à la voiture, un ou deux pas en arrière, les mains devant
			e.t -= dt; var w := e.reg - g.p; w.y = 0.0; var dos := Vector3(-e.w.x, 0, -e.w.z); var c := atan2(-dos.x, -dos.z) if w.length() < 0.5 or w.normalized().dot(dos) < -0.2 else lerp_angle(atan2(-dos.x, -dos.z), atan2(-w.x, -w.z), 0.35)
			g.cap = rotate_toward(g.cap, c, 9.0 * dt); g.p += e.w * 1.5 * dt; if g.an != "recule": g.an = "recule"; g.ph = 0.0
			g.ph = fposmod(g.ph + 1.5 * dt / 1.05, 1.0); _pied(g, dt); if e.t <= 0.0: apres(g, F.jeu.pos()) if F.rng.randf() < 0.55 else _reprend(g)
		ECART: # quelques foulées de côté, puis il s'arrête
			e.t -= dt; g.cap = rotate_toward(g.cap, atan2(-e.w.x, -e.w.z), 11.0 * dt); g.an = "course"; g.p += e.w * 3.8 * dt; g.ph = fposmod(g.ph + 3.8 * dt / 2.7, 1.0); _pied(g, dt); if e.t <= 0.0: apres(g, F.jeu.pos())
		FIXE: # regarde, réagit, puis reprend sa route
			e.t -= dt; if _tourne(g, e.inc.p if e.inc else (F.jeu.pos() if g.p.distance_to(F.jeu.pos()) < 45.0 else e.reg), dt): _geste(g, e.an, dt)
			else: _geste(g, "pietine", dt)
			if e.t <= 0.0: _reprend(g)
		TEMOIN: _temoin(g, e, dt)
		CONDUC: _conducteur(g, e, dt)
func _temoin(g: Foule.Gens, e: Etat, dt: float) -> void:
	if e.suite == "place": if _marche(g, e.w, e.v, dt): _reprend(g)
	if g.re != e or e.suite == "place": return
	e.t -= dt; if e.t <= 0.0 or e.inc == null or not e.inc in inc: _reprend(g); return
	var r := g.p - e.inc.p; r.y = 0.0
	if e.inc.feu and r.length() < 13.0: _marche(g, g.p + r.normalized() * 3.0, 2.2, dt); e.w = g.p; return # ça brûle : il prend ses distances
	if e.ph == -1: # il suit la voiture des yeux jusqu'à ce qu'elle s'arrête, puis s'approche
		if _tourne(g, e.inc.p, dt): _geste(g, e.an, dt)
		else: _geste(g, "pietine", dt)
		if e.inc.t < 1.2 or (e.inc.a and e.inc.a.veh and e.inc.a.veh.linear_velocity.length() > 1.0 and e.inc.t < 6.0): return
		e.w = _poste(g, e.inc.p, F.rng.randi() % 9); e.ph = 0
		if e.w.distance_to(e.inc.p) > 26.0: e.k = FIXE; e.t = F.rng.randf_range(1.0, 4.0); e.inc.n -= 1 # trop loin pour s'attarder : un coup d'œil suffit
		return
	if e.ph == 0:
		if _marche(g, e.w, e.v, dt): e.ph = 1; e.t0 = 0.0
		return
	if not _tourne(g, e.inc.p, dt): _geste(g, "pietine", dt); return
	e.w.y -= dt # sert de minuterie du geste
	if e.suite == "" or e.w.y < 0.0:
		var x := F.rng.randf(); e.w.y = F.rng.randf_range(5.0, 11.0)
		if not e.inc.appel and e.inc.f > 5.0: e.inc.appel = true; e.suite = "appelle"; e.w.y = 14.0
		elif e.inc.film < 2 and x < 0.4 and e.suite != "filme": e.inc.film += 1; e.suite = "filme"
		else: e.suite = "croise" if x < 0.35 else ("montre" if x < 0.5 else ("bouche" if x < 0.62 else ("parle" if x < 0.8 else "attente")))
	_geste(g, e.suite, dt); if e.suite == "montre" and e.w.y < 3.0: e.suite = "attente"
func _coin(a: Trafic.Auto, x: float, z: float) -> Vector3: return a.X * Vector3(x, 0, z) ## point autour de la voiture : x à droite, z vers l'arrière
func _porte(a: Trafic.Auto, k: float) -> void: if World.hq and a.veh and a.veh.degats < 0.6 and not Modele.portes(a.id).is_empty(): a.veh.m.porte(-1, k)
func _conducteur(g: Foule.Gens, e: Etat, dt: float) -> void: ## descend, regarde les dégâts, s'explique, téléphone, remonte
	var a := e.a; if a.veh == null or a.cond != g: _lache(g, a); return
	a.acc = maxf(a.acc, 1.5); var l := a.veh.d.la * 0.5 as float; var L2 := a.L * 0.5; var J := F.jeu.pos() as Vector3; e.t -= dt; var porte := _coin(a, -l - 0.62, -0.05 * a.L)
	if a.veh.feu > 0.3 and e.ph >= 0 and e.ph < 8: e.ph = 8
	match e.ph:
		-1: # encore assis, sonné
			if e.t < 0.0 and a.veh.linear_velocity.length() < 0.6:
				if a.X.basis.y.y < 0.75: a.cond = null; g.p.y = -900.0; return # la voiture est couchée : personne ne sort
				e.ph = 0; e.t = 0.9; _porte(a, 0.0)
		0: # la portière s'ouvre et il sort
			var k := 1.0 - clampf(e.t / 0.9, 0.0, 1.0); _porte(a, smoothstep(0.0, 0.45, k)); if k < 0.4: return
			if g.h < -100.0: g.h = 0.0; g.p = _coin(a, -l * 0.55, -0.05 * a.L); g.sy = g.p.y; g.cap = atan2(a.X.basis.x.x, a.X.basis.x.z); if a.veh.has_meta("pilote"): (a.veh.get_meta("pilote") as Node3D).visible = false
			_marche(g, porte, 1.0, dt); if e.t < -0.9: e.ph = 1; e.p0 = a.veh.to_local(e.inc.p); e.et = 1 if a.veh.to_local(J).z > 0.0 else -1
		1: # il longe la voiture jusqu'au côté touché
			_porte(a, clampf(1.0 + e.t + 0.9, 0.0, 1.0)); if _marche(g, _coin(a, -l - 0.55, e.et * (L2 + 0.35)), 1.25, dt): e.ph = 2; e.t = F.rng.randf_range(2.6, 4.2); _porte(a, 0.0)
		2:
			if _tourne(g, _coin(a, 0.0, e.et * L2 * 0.8), dt): _geste(g, "examine" if e.t > 0.9 else "attente", dt)
		3:
			if _tourne(g, J, dt): _geste(g, "proteste" if e.t > 1.2 else "montre", dt)
			else: _geste(g, "pietine", dt)
		4:
			if _tourne(g, J + a.X.basis.x * -9.0, dt, 2.5): _geste(g, "appelle", dt)
			else: _geste(g, "pietine", dt)
		5: # il revient, si la voiture roule encore
			if a.veh.degats > 0.7: _geste(g, "croise", dt); return
			if _marche(g, porte, 1.35, dt): e.ph = 6; e.t = 0.9
		6:
			_porte(a, smoothstep(0.0, 0.35, 1.0 - e.t / 0.9)); _tourne(g, _coin(a, 0.0, -0.05 * a.L), dt, 6.0); if e.t < 0.35: g.p = g.p.move_toward(_coin(a, -l * 0.5, -0.05 * a.L), 1.2 * dt); g.an = "marche"
			if e.t < 0.0: g.p.y = -900.0; g.re = null; g.et = Foule.STATIQUE; g.cle = Vector2i(-99999, 0); a.cond = null; a.acc = 1.6; _porte(a, 0.0); if a.veh.has_meta("pilote"): (a.veh.get_meta("pilote") as Node3D).visible = true
			return
		8: # feu : il s'éloigne sur le côté et appelle
			var r := g.p - a.pos; r.y = 0.0; if r.length() < 11.0: _marche(g, g.p - a.X.basis.x * 3.0 + r.normalized() * 2.0, 3.0, dt)
			elif _tourne(g, a.pos, dt): _geste(g, "appelle", dt)
			return
	if e.ph in [2, 3, 4] and e.t < 0.0: e.ph += 1; e.t = {3: F.rng.randf_range(3.6, 5.4) if g.p.distance_to(J) < 32.0 else 0.0, 4: F.rng.randf_range(5.0, 8.0) if e.inc.f > 7.0 else 0.0, 5: 0.0}[e.ph]
func _lache(g: Foule.Gens, a: Trafic.Auto) -> void: ## sa voiture n'est plus là (volée ou trop loin)
	if a.cond == g: a.cond = null
	g.re = null; if g.h < -100.0: g.p.y = -900.0; g.et = Foule.COURT; return
	g.et = Foule.COURT; g.t = 0.0; apres(g, F.jeu.pos()); g.re.t = 5.0; g.re.an = "proteste"
