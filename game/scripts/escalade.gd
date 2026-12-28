class_name Escalade
## Rato franchit : il enjambe une barrière, se hisse sur un mur, monte et descend aux échelles. Les gestes sont relevés sur de vraies personnes (gestes.gd) ; ici, on les cale sur l'obstacle, et rien n'entre dedans.
const J0 := 0.92 # hauteur des hanches debout
const MAX := 2.72 # plus haut rebord atteint en sautant du sol
var j: Joueur
var genre := "" # monte, passe, echelle, descend
var E := Vector3.ZERO; var f := Vector3.FORWARD; var co := Vector3.RIGHT; var h := 0.0; var ep := 9.0; var yF := 0.0; var bas := false
var t := 0.0; var D := 1.0; var c0 := 0.0; var c1 := 1.0; var u0 := 0.0; var y0 := 0.0; var uf := 0.4; var dec := 0.0; var lat := 0.0; var sel := 0.0; var saute := false; var mir := false # durée, part du geste jouée, départ et arrivée des hanches vus du rebord, écart de côté, sol de départ
var cale := [Vector3.ZERO, Vector3.ZERO]; var ecart := [Vector3.ZERO, Vector3.ZERO]; var pose_ := [false, false]; var qa := Gestes.vide() # pieds posés : endroit tenu, écart avec le geste
var ech: Dictionary; var y := 0.0; var vy := 0.0; var file := false # échelle : hauteur, vitesse, glisse le long des montants
var v0 := 0.0; var ec0 := 0.0; var bruit := 0; var dtp := 1.0 / 60.0
func _init(o: Joueur) -> void: j = o
func actif() -> bool: return genre != ""
# --- ce qu'il y a devant ---
func _ray(a: Vector3, b: Vector3) -> Dictionary: j.rq.collision_mask = 3; j.rq.from = a; j.rq.to = b; return j.get_world_3d().direct_space_state.intersect_ray(j.rq)
func place(q: Vector3, haut: float) -> bool: ## Rato tient-il ici, pieds en q ?
	var c := CapsuleShape3D.new(); c.radius = 0.24; c.height = maxf(haut, 0.5); var s := PhysicsShapeQueryParameters3D.new(); s.shape = c; s.collision_mask = 3; s.exclude = [j.get_rid()]; s.transform.origin = q + Vector3.UP * (0.09 + c.height * 0.5); return j.get_world_3d().direct_space_state.intersect_shape(s, 1).is_empty()
func chercher(d: Vector3, portee: float, hmin: float, hmax: float) -> Dictionary: ## le rebord à franchir devant lui
	var q := j.global_position; var pr := {}; var dm := 9.0
	for a: float in [0.34, 0.55, 0.78, 1.02, 1.3, 1.65, 2.05, 2.45]:
		if a > hmax: break
		var o := q + Vector3.UP * a; var r := _ray(o, o + d * portee); if r.is_empty() or absf(r.normal.y) > 0.55: continue
		var l := o.distance_to(r.position); if l < dm - 0.02: dm = l; pr = r
	if pr.is_empty() or pr.collider is RigidBody3D: return {} # un véhicule : sa coque solide est plus basse que ce qu'on voit
	var fn := -Vector3(pr.normal.x, 0, pr.normal.z).normalized(); if fn.dot(d) < 0.5: return {}
	var W: Vector3 = pr.position; var haut := -1e9; var eh := 0.0
	for e: float in [0.03, 0.10, 0.22]:
		var c := W + fn * e; c.y = q.y + hmax + 0.12; var r := _ray(c, Vector3(c.x, q.y + 0.25, c.z)); if not r.is_empty() and r.normal.y > 0.62 and r.position.y > haut + (0.0 if e < 0.05 else 0.03): haut = r.position.y; eh = e
	var hh := haut - q.y; if hh < hmin or hh > hmax: return {}
	W += fn * maxf(eh - 0.05, 0.0); W.y = haut; var de := W - fn * 0.32
	if not _ray(Vector3(de.x, q.y + 0.9, de.z), Vector3(de.x, haut + 0.55, de.z)).is_empty() or not _ray(de + Vector3.UP * 0.30, W + fn * 0.40 + Vector3.UP * 0.30).is_empty(): return {}
	var R := {E = W, f = fn, h = hh, ep = 9.0, yF = haut, dist = dm}; var e := 0.12
	while e < 1.25: # épaisseur et sol de l'autre côté
		var c := W + fn * e; var r := _ray(c + Vector3.UP * 0.25, c + Vector3.DOWN * 5.0); if r.is_empty() or r.position.y < haut - 0.35: R.ep = e; var c2 := c + fn * 0.45; var r2 := _ray(c2 + Vector3.UP * 0.25, c2 + Vector3.DOWN * 5.0); R.yF = r2.position.y if not r2.is_empty() else -1e9; break
		e += 0.12
	var L := W + fn * minf(0.42, maxf(float(R.ep) * 0.5, 0.05)); var rl := _ray(L + Vector3.UP * 0.3, L + Vector3.DOWN * 0.3); R.pose = Vector3(L.x, rl.position.y if not rl.is_empty() else haut, L.z)
	R.passe = R.ep < 1.2 and hh < 1.32 and R.yF > q.y - 2.4 and place(Vector3(W.x, R.yF, W.z) + fn * (float(R.ep) + 0.50), 1.5)
	R.bas = not place(R.pose, 1.5); R.monte = R.ep > 0.34 and (not R.bas or place(R.pose, 0.55)); return R
# --- départs ---
func _debut(g: String) -> void:
	genre = g; t = 0.0; bruit = 0; co = f.cross(Vector3.UP); ec0 = wrapf(atan2(-f.x, -f.z) - j.cap, -PI, PI); v0 = Vector2(j.velocity.x, j.velocity.z).length(); j.al.etat = "grimpe"; j.al.fondu(0.18); j.t_roule = 0.0; j.t_bute = 0.0; j.chute = 0.0; j.t_air = 0.0; j.t_appui = 0.0; dtp = 1.0 / Engine.physics_ticks_per_second; mir = false; saute = false; c0 = 0.0; c1 = 1.0; lat = 0.0
	for i in 2: var p := j.al.pieds[i]; pose_[i] = p.appui; cale[i] = p.p; ecart[i] = Vector3.INF
func _repere(q: Vector3) -> void: u0 = (q - E).dot(f); E += co * (q - E).dot(co); y0 = q.y + J0; sel = q.y
func monter(r: Dictionary) -> void: ## se hisser sur le rebord
	E = r.E; f = r.f; h = r.h; ep = r.ep; yF = E.y; bas = r.bas; _debut("monte" if h > 1.28 else "bloc"); _repere(j.global_position); uf = ((r.pose as Vector3) - E).dot(f); yS = (r.pose as Vector3).y; var hy := y0 - E.y
	if genre == "monte": # saut, suspension, traction, appui sur les bras, genou, debout
		if hy < -0.80 and j.is_on_floor(): saute = true; c0 = 0.0
		else: c0 = _phase(clampf(hy, -0.84, 0.10))
		D = 0.25 + 1.95 * (1.0 - c0) * (0.90 if v0 > 4.0 else 1.0)
	else: c1 = 0.80; D = 0.62 + 0.22 * h - (0.10 if v0 > 4.0 else 0.0); mir = not j.al.pieds[0].appui
	Sons.son("pas_herbe", 0.22, 0.95)
var yS := 0.0
func _phase(y_: float) -> float: ## moment du geste où les hanches sont à cette hauteur, vue du rebord
	var x := 0.24; while x < 0.56 and _mur(x).y < y_: x += 0.01
	return x
func _mur(x: float) -> Vector3: var c: Gestes.Prise = Gestes.P.mur; var a := clampf(x, 0.0, 1.0) * (c.n - 1); var i := mini(int(a), c.n - 2); var T := c.t[i].lerp(c.t[i + 1], a - i); T.y += J0; return T
func passer(r: Dictionary) -> void: ## franchir comme un sauteur de haie ; une main s'appuie quand c'est haut
	E = r.E; f = r.f; h = r.h; ep = r.ep; yF = r.yF; bas = false; _debut("passe"); _repere(j.global_position); uf = ep + 0.62; yS = yF; vit = clampf(v0, 2.6, 6.6); D = maxf((uf - u0) / vit, 0.52); mir = not j.al.pieds[1].appui; c0 = 4.0 / 35.0; c1 = 27.0 / 35.0; Sons.son("pas_herbe", 0.22, 1.05)
var vit := 0.0
func echelle(e: Dictionary, haut: bool) -> void:
	ech = e; f = -e.n; E = Vector3(e.w.x, e.t, e.w.z); vy = 0.0; file = false; var q := j.global_position
	if not haut: y = maxf(q.y, e.b); _debut("echelle"); j.al.fondu(0.35); return
	_debut("demi"); ec0 = 0.0; cap0 = j.cap; q0 = q; D = 0.95; j.al.etat = "sol" # il recule vers le bord, dos au vide, puis descend
var cap0 := 0.0; var q0 := Vector3.ZERO
func _descendre() -> void: _debut("enjambe"); _repere(j.global_position); D = 2.2; c0 = 1.0; c1 = 0.0; ec0 = 0.0 ## le même geste à l'envers
func _tourne(c: float) -> float: return 1.15 * smoothstep(0.08, 0.40, c) * (smoothstep(1.0, 0.60, c) if c1 > c0 else 1.0) ## à califourchon sur le muret, il est tourné de côté
# --- déroulement ---
func hanches(x: float) -> Vector3: ## place des hanches dans le monde
	var c := lerpf(c0, c1, x); var u: float; var yy: float; var l := 0.0
	if genre == "bloc":
		var Tc := _clip("bloc", c); u = -Tc.z - 0.70; yy = Tc.y + 1.05 + sel + (h - 0.97) * smoothstep(0.08, 0.50, x); u += (u0 + 0.70) * (1.0 - smoothstep(0.0, 0.45, x)) + (uf - 0.53) * smoothstep(0.45, 1.0, x); yy = lerpf(y0, yy, smoothstep(0.0, 0.22, x)); yy = lerpf(yy, yS + J0 - 0.04, smoothstep(0.80, 1.0, x)); l = Tc.x
		return E + f * u + co * l + Vector3.UP * (yy - (0.34 * smoothstep(0.55, 1.0, x) if bas else 0.0) - E.y)
	if genre == "passe":
		var Tc := _clip("haie", c); var pv := vit * D; u = _herm(u0, uf, maxf(v0, 1.6) * D, minf(vit, 5.4) * D, x); var so := lerpf(sel, yF, smoothstep(0.52, 0.95, x)); yy = so + Tc.y + J0 + maxf(E.y - sel - 0.62, 0.0) * smoothstep(0.02, 0.42, x) * smoothstep(1.0, 0.60, x); yy = lerpf(y0, yy, smoothstep(0.0, 0.18, x)); l = Tc.x; return E + f * u + co * l + Vector3.UP * (yy - E.y)
	if genre == "enjambe":
		var la: float = ech.la; var K := [[0.0, Vector3(-RECUL_, -1.20 + J0 + _bas_ech(), 0)], [0.24, Vector3(-0.35, 0.34, 0)], [0.38, Vector3(-0.16, 0.36, 0)], [0.50, Vector3(la * 0.5, 0.19, 0)], [0.58, Vector3(la * 0.5 + 0.02, 0.19, 0)], [0.74, Vector3(la * 0.5 + 0.26, 0.17, 0)], [1.0, Vector3(la * 0.5 + 0.50, float(ech.toit) - E.y + J0 - 0.03, 0)]]; var v := _trajet(K, c); return E + f * v.x + Vector3.UP * v.y
	var T := _mur(c); var v := smoothstep(-0.12, 0.30, T.y); u = minf(-T.z, lerpf(-0.37, 9.0, v)); u += (uf + 0.51) * smoothstep(0.60, 0.96, c); yy = E.y + T.y; if genre == "monte": yy += (yS - E.y) * smoothstep(0.62, 0.90, c)
	if bas: yy -= 0.38 * smoothstep(0.80, 1.0, c)
	if saute: # il fléchit, pousse, et attrape le bord
		var S: Array = Gestes.P.mur.x.sol; var i := clampf(c * 60.0, 0.0, 9.0); var cr := lerpf(J0, lerpf(S[int(i)], S[mini(int(i) + 1, 9)], i - int(i)), smoothstep(0.0, 0.05, c)); var w1 := smoothstep(0.13, 0.27, c); var m := 1.0 - pow(1.0 - clampf((c - 0.13) / 0.15, 0.0, 1.0), 1.7); return E + f * lerpf(u0, u, w1) + co * T.x * w1 + Vector3.UP * (lerpf(sel + cr, yy, m) - E.y)
	var w := smoothstep(0.0, 0.26, x); return E + f * lerpf(u0, u, w) + co * T.x * w + Vector3.UP * (lerpf(y0, yy, w) - E.y)
static func _herm(a: float, b: float, m0: float, m1: float, x: float) -> float: var x2 := x * x; var x3 := x2 * x; return a * (2.0 * x3 - 3.0 * x2 + 1.0) + m0 * (x3 - 2.0 * x2 + x) + b * (3.0 * x2 - 2.0 * x3) + m1 * (x3 - x2)
func _clip(k: String, x: float) -> Vector3: var c: Gestes.Prise = Gestes.P[k]; var a := clampf(x, 0.0, 1.0) * (c.n - 1); var i := mini(int(a), c.n - 2); var T := c.t[i].lerp(c.t[i + 1], a - i); return Vector3(-T.x, T.y, T.z) if mir else T
func pas(dt: float, m: Vector2, d: Vector3) -> void: ## une image de physique
	if genre == "echelle": _pas_echelle(dt, m, d); return
	t += dt; var x := minf(t / D, 1.0); var a := j.global_position
	if genre == "demi": # il se retourne à petits pas
		var but := E + f * (float(ech.la) * 0.5 + 0.50) + Vector3.UP * (float(ech.toit) - E.y + 0.02); j.global_position = q0.lerp(but, smoothstep(0.0, 1.0, x)); j.velocity = Vector3.ZERO; j.cap = lerp_angle(cap0, atan2(-f.x, -f.z) + 1.15, smoothstep(0.0, 0.85, x)); if x >= 1.0: _descendre()
		return
	j.global_position = hanches(x) - Vector3.UP * J0; j.velocity = (j.global_position - a) / dt; j.cap = wrapf(atan2(-f.x, -f.z) - ec0 * (1.0 - smoothstep(0.0, 0.28, x)) + (_tourne(lerpf(c0, c1, x)) if genre == "enjambe" else 0.0), -PI, PI)
	var c := lerpf(c0, c1, x); if bruit == 0 and (c > 0.27 if genre == "monte" else x > 0.24): bruit = 1; Sons.son("heurt", 0.13, 1.5)
	if bruit == 1 and x > 0.84: bruit = 2; j.pas(j.global_position, Vector3.UP, j.cap, 1, 4.0)
	if x >= 1.0: _fin()
func _fin() -> void:
	var g := genre
	if g == "enjambe" and c0 > c1: y = float(ech.t) - 1.20; genre = "echelle"; vy = 0.0; j.al.fondu(0.35); return
	genre = ""; var file_ := g == "passe" and v0 > 2.5; j.velocity = f * (minf(v0, 5.5) if file_ else (minf(v0, 3.0) if g == "bloc" and v0 > 3.0 and not bas else 0.0)); j.al.sorti(0.22, file_ or j.velocity.length() > 1.0)
	if g in ["monte", "bloc"] and bas: j.baisser(2 if not place(j.global_position, 1.0) else 1)
const MONTEE := 0.78; const VITE := 1.20 # m/s à l'échelle
func _pas_echelle(dt: float, m: Vector2, d: Vector3) -> void:
	var b: float = ech.b; var tt: float = ech.t; file = j.libre and (Input.is_action_pressed("descendre") or Cmd.tact.monte < -0.3); var vite: bool = Input.is_action_pressed("sprint") or Cmd.tact.turbo > 0.5
	var s := fposmod((y - b) / 0.6, 0.5) * 2.0; var v := -6.5 if file else clampf(m.y * 1.2, -1.0, 1.0) * (VITE if vite else MONTEE) * (0.72 + 0.56 * sin(PI * s)); vy = move_toward(vy, v, dt * (14.0 if file else 6.0)); y += vy * dt # chaque traction accélère, chaque prise ralentit
	var but := Vector3(E.x, y, E.z) - f * RECUL_; var a := j.global_position; j.global_position = Vector3(lerpf(a.x, but.x, 1.0 - exp(-dt * 9.0)), y, lerpf(a.z, but.z, 1.0 - exp(-dt * 9.0))); j.velocity = Vector3(0, vy, 0); j.cap = lerp_angle(j.cap, atan2(-f.x, -f.z), 1.0 - exp(-dt * 9.0)); j.chute = 0.0
	var k := int(floorf(y / Echelles.PAS)); if k != bruit: bruit = k; if not file: Sons.son("heurt", 0.05, 2.0)
	if y <= b and vy <= 0.0: y = b; genre = ""; j.t_bas = 99.0 if file else j.t_bas; j.global_position.y = b + 0.02; if vy < -4.0: j.al.sorti(0.15, false); j.al.touche(4.0)
	if genre == "": j.velocity = Vector3.ZERO; if j.al.etat == "grimpe": j.al.sorti(0.30, false)
	if genre == "": return
	if y >= tt - 1.20 and vy > 0.0: # le bord du toit : il se hisse
		_debut("enjambe"); _repere(j.global_position); D = 2.0; return
	if j.libre and Input.is_action_just_pressed("saut"): lacher()
const RECUL_ := 0.49
func lacher() -> void: ## il saute en arrière
	genre = ""; j.velocity = -f * 2.6 + Vector3.UP * 2.4; j.al.saute(); j.t_air = 0.2; j.t_rep_g = 0.5
func rompre() -> void: genre = ""; if j.al.etat == "grimpe": j.al.etat = "sol"
# --- image ---
func pose(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion]) -> Vector3:
	if genre == "echelle" or genre == "": return _pose_echelle(dt, I, Q)
	var x := clampf((t - (1.0 - Engine.get_physics_interpolation_fraction()) * dtp) / D, 0.0, 1.0); var c := lerpf(c0, c1, x); var T := I * hanches(x) - Vector3.UP * J0; Gestes.lire({"monte": "mur", "bloc": "bloc", "passe": "haie", "enjambe": "attente"}[genre], c, Q, mir)
	if genre == "enjambe": _pose_enjambe(I, Q, T, c); return T
	if bas: Gestes.lire("tapi_fixe", 0.0, qa); Gestes.meler(Q, qa, smoothstep(0.72, 1.0, x))
	elif genre == "bloc": Gestes.lire("attente", 0.0, qa); Gestes.meler(Q, qa, smoothstep(0.74, 1.0, x) * 0.8)
	for g in 2: _pied(dt, X, I, Q, T, g, c, x)
	for g in 2: _main(I, Q, T, g, c, x)
	return T
func _bas_ech() -> float: var s := (float(ech.t) - 1.20 - float(ech.b)) / (2.0 * Echelles.PAS); return Gestes.lire("echelle", s, qa).y ## hanches à l'échelle, plus basses que debout
func _trajet(K: Array, c: float) -> Vector3: ## passe par des points datés
	var i := 0; while i < K.size() - 2 and c > float(K[i + 1][0]): i += 1
	var a: Vector3 = K[i][1]; var b: Vector3 = K[i + 1][1]; var l := float(K[i + 1][0]) - float(K[i][0]); return _courbe(a, b, _elan(K, i) * l, _elan(K, i + 1) * l, clampf((c - float(K[i][0])) / l, 0.0, 1.0))
static func _elan(K: Array, i: int) -> Vector3: ## vitesse au passage d'un point ; nulle là où le pied s'arrête
	if i == 0 or i == K.size() - 1 or (K[i][1] as Vector3).is_equal_approx(K[i - 1][1]) or (K[i][1] as Vector3).is_equal_approx(K[i + 1][1]): return Vector3.ZERO
	return ((K[i + 1][1] as Vector3) - (K[i - 1][1] as Vector3)) / (float(K[i + 1][0]) - float(K[i - 1][0]))
static func _courbe(a: Vector3, b: Vector3, m0: Vector3, m1: Vector3, x: float) -> Vector3: return Vector3(_herm(a.x, b.x, m0.x, m1.x, x), _herm(a.y, b.y, m0.y, m1.y, x), _herm(a.z, b.z, m0.z, m1.z, x))
func _pose_enjambe(I: Transform3D, Q: Array[Quaternion], T: Vector3, c: float) -> void: ## une jambe par-dessus le muret, assis dessus un instant, puis l'autre ; les mains sur les rampes
	var la: float = ech.la; var ty: float = float(ech.toit) - E.y; var s := (float(ech.t) - 1.20 - float(ech.b)) / (2.0 * Echelles.PAS); var we := smoothstep(0.22, 0.0, c); Gestes.lire("echelle", s, qa); Gestes.meler(Q, qa, we); var mi := smoothstep(0.10, 0.40, c) * smoothstep(1.0, 0.62, c)
	Q[0] = Pose.e(-0.10 * mi, 0.0, 0.16 * sin(TAU * c) * mi) * Q[0]; Q[1] = Q[1] * Pose.e(-0.16 * mi); Q[2] = Q[2] * Pose.e(-0.10 * mi, 0.12 * mi); Q[4] = Q[4] * Pose.e(-0.18 * mi, -0.45 * mi * smoothstep(0.7, 0.3, c))
	var X := I.affine_inverse(); var os := j.p.os; var haut := roundf((E.y - 0.38 - float(ech.b)) / Echelles.PAS) * Echelles.PAS + float(ech.b) - E.y + 0.10
	for g in 2:
		var e := float(2 * g - 1); var p0 := _pt(-Echelles.RECUL - 0.03, e * 0.12, maxf(float(_tenu(2 + g, s)[0]), float(ech.b)) + 0.10); var R := Vector3(E.x, E.y, E.z); var r_ := R + f * (-Echelles.RECUL - 0.02) - co * 0.10 + Vector3.UP * haut; var K: Array
		if g == 1: K = [[0.0, p0], [0.12, p0], [0.27, R - f * 0.24 + co * 0.08 + Vector3.UP * 0.12], [0.38, R + f * (la + 0.14) + co * 0.04 + Vector3.UP * 0.16], [0.53, R + f * (la + 0.36) + Vector3.UP * (ty + 0.088)], [1.0, R + f * (la + 0.36) + Vector3.UP * (ty + 0.088)]]
		else: K = [[0.0, p0], [0.03, p0], [0.15, r_], [0.57, r_], [0.69, R - f * 0.24 - co * 0.12 + Vector3.UP * 0.12], [0.80, R + f * (la + 0.16) - co * 0.13 + Vector3.UP * 0.15], [0.94, R + f * (la + 0.42) - co * 0.17 + Vector3.UP * (ty + 0.088)], [1.0, R + f * (la + 0.42) - co * 0.17 + Vector3.UP * (ty + 0.088)]]
		var n := _trajet(K, c); var air := smoothstep(E.y - 0.45, E.y, n.y); var F := Quaternion(Vector3.UP, e * -0.15) * Quaternion(Vector3.RIGHT, 0.12 * we - 0.30 * air); Gestes.tend(j.p.J, j.p.par, Q, T, 11 + 3 * g, I * n, F); Gestes.coude(j.p.J, j.p.par, Q, T, 11 + 3 * g, Vector3(e * lerpf(0.25, 0.7, air), 0.35 + 0.5 * air, -1.0), 0.8)
		var m := _tenu(g, s); var h0 := _pt(-Echelles.RECUL - 0.045, e * 0.17, float(m[0]) - 0.055); var h1 := R + (f * -0.19 - co * 0.23 if g == 0 else f * (la + 0.02) - co * 0.21) + Vector3.UP * (0.46 if g == 0 else 0.52); var a := smoothstep(0.08, 0.24, c) if g == 0 else smoothstep(0.14, 0.34, c); var fin := smoothstep(0.96, 0.80, c) if g == 0 else smoothstep(0.90, 0.74, c); var S := Q.duplicate() as Array[Quaternion]
		var b := h0.lerp(h1, a) - f * 0.10 * sin(PI * a); if a < 0.5: saisir(S, T, g, I * b, false, 1.0)
		else: Gestes.tend(j.p.J, j.p.par, S, T, 5 + 3 * g, I * b, Quaternion(Vector3.UP, e * 0.25) * Quaternion(Vector3.RIGHT, 1.45))
		Gestes.coude(j.p.J, j.p.par, S, T, 5 + 3 * g, Vector3(e * 0.7, -0.8, 0.35), 0.85); for i in 3: Q[5 + 3 * g + i] = Q[5 + 3 * g + i].slerp(S[5 + 3 * g + i], fin)
		if os: os.ferm[g] = 0.85 * fin * (1.0 - 0.7 * sin(PI * a))
func _u(q: Vector3) -> float: return (q - E).dot(f)
func _pied(dt: float, X: Transform3D, I: Transform3D, Q: Array[Quaternion], T: Vector3, g: int, c: float, x: float) -> void: ## le pied suit le geste, tient où il se pose, et contourne l'obstacle
	var o := 11 + 3 * g; var B := Gestes.bout(j.p.J, j.p.par, Q, T, o); var A: Vector3 = X * (B[2] as Vector3); var F: Quaternion = X.basis.orthonormalized().get_rotation_quaternion() * (B[3] as Quaternion); var S := Gestes.sous(A, F); var P: Vector3 = S[0]; var u := _u(P); var dessus := u > -0.06 and u < ep + 0.10
	var ys := E.y if dessus else (yS if u > 0.0 else sel); if genre == "monte" and u > ep: ys = yS
	if ecart[g] == Vector3.INF: ecart[g] = cale[g] - P if pose_[g] else Vector3.ZERO
	var bas_ := P.y < ys + (0.05 if not pose_[g] else 0.09) and P.y > ys - 0.35; if genre == "passe" and dessus: bas_ = false
	if bas_ and x > 0.05 or pose_[g] and x < 0.16:
		if not pose_[g]: pose_[g] = true; cale[g] = P + ecart[g]; cale[g].y = ys
		if genre == "monte" and c > 0.62 and c < 0.86: cale[g] += (P - (cale[g] as Vector3)) * Vector3(1, 0, 1) * (1.0 - exp(-dt * 14.0)) # à genoux, les pointes suivent ; debout, elles tiennent
		ecart[g] = cale[g] - P; if Vector2(ecart[g].x, ecart[g].z).length() > 0.34: pose_[g] = false
	else: pose_[g] = false
	if not pose_[g]: ecart[g] = (ecart[g] as Vector3) * exp(-dt * 9.0)
	var n: Vector3 = A + ecart[g]
	if genre == "monte" and c < 0.60: # la pointe du pied pousse sur le mur, un pied après l'autre
		var d0_ := 0.26 + 0.11 * g; var w := smoothstep(d0_, d0_ + 0.07, c) * smoothstep(d0_ + 0.24, d0_ + 0.17, c) if n.y > sel + 0.10 else 0.0; if w > 0.0: var k := n; k += f * (-0.19 - _u(k)); n = n.lerp(k, w); F = F.slerp(Quaternion(co, 0.55) * Quaternion(Vector3.UP, atan2(-f.x, -f.z)), w * 0.7)
	var se := _sens(c, x); n = _hors(n, F, se.x, se.y); var ec := 0.0; var gn := Gestes.bout(j.p.J, j.p.par, Q, T, o)
	Gestes.tend(j.p.J, j.p.par, Q, T, o, I * n, I.basis.orthonormalized().get_rotation_quaternion() * F)
	gn = Gestes.bout(j.p.J, j.p.par, Q, T, o)
	var F2: Quaternion = X.basis.orthonormalized().get_rotation_quaternion() * (gn[3] as Quaternion); var n2 := _hors(X * (gn[2] as Vector3), F2, se.x, se.y) # la cheville a ses limites : on revérifie avec le pied réel
	if n2.distance_to(X * (gn[2] as Vector3)) > 0.004: n = n2; F = F2; Gestes.tend(j.p.J, j.p.par, Q, T, o, I * n, gn[3]); gn = Gestes.bout(j.p.J, j.p.par, Q, T, o)
	var K: Vector3 = X * (gn[1] as Vector3); var dep := _u(K) + 0.075 # le genou n'entre pas dans le mur : il s'écarte
	var ku := _u(K); var nu := _u(n); if K.y > E.y and ku > 0.02 and nu < -0.02 and n.y < E.y: # tibia par-dessus l'arête : le pied remonte assez pour ne pas la couper
		var fr := -nu / (ku - nu); var yl := lerpf(n.y, K.y, fr); if yl < E.y + 0.07: n.y += (E.y + 0.07 - yl) / maxf(1.0 - fr, 0.3); Gestes.tend(j.p.J, j.p.par, Q, T, o, I * n, I.basis.orthonormalized().get_rotation_quaternion() * F)
	if genre != "passe" and dep > 0.0 and K.y < E.y + 0.05 and _u(K) < ep: ec = clampf(dep * 4.5, 0.0, 1.15) * smoothstep(E.y + 0.05, E.y - 0.06, K.y) * (se.x if genre == "monte" else 1.0); Gestes.tend(j.p.J, j.p.par, Q, T, o, I * n, I.basis.orthonormalized().get_rotation_quaternion() * F, ec * (1.0 if g == 0 else -1.0))
func _hors(n: Vector3, F: Quaternion, wr: float, wh: float) -> Vector3: ## sort la chaussure de l'obstacle : en arrière (wr) tant qu'elle est sous le rebord, vers le haut (wh) pour passer dessus, les deux à la fois en tournant l'arête
	var bt := n + F * Vector3(0, -0.06, -0.17); var ta := n + F * Vector3(0, -0.08, 0.06); var ba := minf(bt.y, ta.y); var av := maxf(_u(bt), _u(ta)); var ar := minf(_u(bt), _u(ta)); var pr := 0.30 if genre == "passe" else 0.16
	if genre == "monte": # le pied monte peu à peu et passe le bord déjà au-dessus
		if ar < ep + 0.03 and ba < E.y + 0.006: n += Vector3.UP * (E.y + 0.006 - ba) * wh - f * maxf(av + 0.03, 0.0) * wr
		return n
	if av < -pr or ar > ep + 0.03 or ba >= E.y + 0.004: return n
	n += Vector3.UP * (E.y + (0.05 if genre == "passe" else 0.006) - ba) * wh * smoothstep(-pr, -0.03, av) # il se lève avant d'arriver au bord
	return n - f * maxf(av + 0.03, 0.0) * wr
func _sens(c: float, x: float) -> Vector2: ## (arrière, haut) selon le moment du geste
	match genre:
		"monte": return Vector2(smoothstep(0.71, 0.68, c), smoothstep(0.585, 0.685, c))
		"bloc": return Vector2(smoothstep(0.34, 0.24, x), smoothstep(0.12, 0.24, x))
	return Vector2(0.0, 1.0)
func _main(I: Transform3D, Q: Array[Quaternion], T: Vector3, g: int, c: float, x: float) -> void:
	var os := j.p.os; if os: os.ferm[g] = NAN
	var w := 0.0; var l := float(2 * g - 1) * 0.22; var up := 0.05
	match genre:
		"monte": w = (smoothstep(0.16, 0.26, c) if saute else smoothstep(0.02, 0.16, x)) * smoothstep(0.80 + 0.04 * g, 0.72 + 0.04 * g, c)
		"bloc": if g == (1 if mir else 0): w = smoothstep(0.08, 0.26, x) * smoothstep(0.72, 0.56, x); l *= 1.1
		"passe": if g == (1 if mir else 0): w = smoothstep(0.10, 0.34, x) * smoothstep(0.70, 0.54, x) * smoothstep(0.70, 0.85, h); l *= 1.15; up = minf(ep * 0.5, 0.12)
	if w > 0.0: var cd: Vector3 = I.affine_inverse() * (Gestes.bout(j.p.J, j.p.par, Q, T, 5 + 3 * g)[1] as Vector3); if genre == "monte": up -= 0.10 * smoothstep(E.y, E.y - 0.22, cd.y) # suspendu : le poignet reste devant l'arête, seuls les doigts passent dessus
	if w > 0.0: saisir(Q, T, g, I * (E + f * up + co * l) + I.basis * (Vector3.UP * 0.045 - f * 0.05), true, w); if os: os.ferm[g] = 0.18 * w
	if w < 0.99 and genre != "passe": # une main libre ne traverse pas la surface
		var X := I.affine_inverse(); var B := Gestes.bout(j.p.J, j.p.par, Q, T, 5 + 3 * g); var m: Vector3 = X * (B[2] as Vector3); var u := _u(m); var bout_ := m + X.basis * ((B[3] as Quaternion) * Vector3(0, -0.13, 0)); var mi := minf(m.y - 0.045, bout_.y - 0.015); var s := E.y if u < ep else yS
		if maxf(u, _u(bout_)) > -0.02 and mi < s and mi > s - 0.5: Gestes.tend(j.p.J, j.p.par, Q, T, 5 + 3 * g, I * (m + Vector3.UP * (s - mi)))
func saisir(Q: Array[Quaternion], T: Vector3, g: int, c: Vector3, plat: bool, w: float) -> void: ## la main g vers le poignet c ; à plat sur le rebord ou fermée sur un barreau
	var s := float(2 * g - 1); var S := Q.duplicate() as Array[Quaternion]; var mq := Quaternion(Vector3.BACK, s * 1.35) * Quaternion(Vector3.RIGHT, 1.40) if plat else Quaternion(Vector3.UP, s * -1.35) * Quaternion(Vector3.RIGHT, 2.55); var o := 5 + 3 * g
	Gestes.tend(j.p.J, j.p.par, S, T, o, c, mq); for i in 3: Q[o + i] = Q[o + i].slerp(S[o + i], w)
# --- à l'échelle : le corps vient du relevé, mains et pieds tiennent leurs barreaux ---
const APPUI := [[0.905, 1.54, 4], [0.463, 1.06, 5], [0.0, 0.45, 0], [0.45, 0.96, 1]] # main gauche, main droite, pied gauche, pied droit : prise, lâcher (en cycles de deux barreaux), barreau
func _tenu(i: int, s: float) -> Array: ## [hauteur du barreau, éloignement 0 à 1]
	var a: float = APPUI[i][0]; var b: float = APPUI[i][1]; var n := floorf(s - a); var v := s - a - n; var u := clampf((v - (b - a)) / (1.0 - (b - a)), 0.0, 1.0); var e := u * u * (3.0 - 2.0 * u); return [float(ech.b) + ((n + e) * 2.0 + float(APPUI[i][2])) * Echelles.PAS, sin(PI * pow(u, 0.8))]
func _pt(u: float, l: float, yy: float) -> Vector3: return Vector3(E.x, yy, E.z) + f * u + co * l
var gl := 0.0; var gliss := false; var sg := 0.0 # glisse le long des montants, geste gardé pendant ce temps
func _pose_echelle(dt: float, I: Transform3D, Q: Array[Quaternion]) -> Vector3:
	var yy := j.p.get_global_transform_interpolated().origin.y; var s := (yy - float(ech.b)) / (2.0 * Echelles.PAS); if file: s = sg; gliss = true
	else:
		sg = s
		if gliss: gliss = false; j.al.fondu(0.28)
	gl = move_toward(gl, 1.0 if file else 0.0, dt * 4.0); var os := j.p.os; var T := Gestes.lire("echelle", s, Q); T.z = T.z * 0.8 + 0.02 * gl
	var re := clampf(vy * 0.30, -0.45, 0.30); Q[3] = Q[3] * Pose.e(re * 0.4, 0.35 * gl); Q[4] = Q[4] * Pose.e(re * 0.6, 0.30 * gl)
	for g in 2:
		var c := float(2 * g - 1); var m := _tenu(g, s); var pm := _pt(-Echelles.RECUL - 0.045 - 0.12 * float(m[1]), c * (0.17 + 0.03 * float(m[1])), clampf(m[0], float(ech.b) + 0.6, float(ech.t)) - 0.055)
		saisir(Q, T, g, I * pm.lerp(_pt(-Echelles.RECUL - 0.05, c * 0.30, yy + 1.34), gl), false, 1.0); Gestes.coude(j.p.J, j.p.par, Q, T, 5 + 3 * g, Vector3(c * 0.75, -0.55, 0.45), 0.85); if os: os.ferm[g] = lerpf(0.95 - 0.7 * float(m[1]), 0.7, gl)
		var q := _tenu(2 + g, s); var hp := maxf(float(q[0]), float(ech.b)) + 0.10; var pp := _pt(-Echelles.RECUL - 0.03 - 0.13 * float(q[1]), c * 0.12, hp).lerp(_pt(-Echelles.RECUL - 0.08, c * 0.31, yy + 0.24 + 0.10 * g), gl); var F := (I.basis * Basis(Vector3.UP, atan2(-f.x, -f.z))).orthonormalized().get_rotation_quaternion() * Quaternion(Vector3.UP, c * -0.12) * Quaternion(Vector3.RIGHT, lerpf(0.06 - 0.45 * float(q[1]), 0.2, gl))
		Gestes.tend(j.p.J, j.p.par, Q, T, 11 + 3 * g, I * pp, F)
		var K: Vector3 = I.affine_inverse() * (Gestes.bout(j.p.J, j.p.par, Q, T, 11 + 3 * g)[1] as Vector3); var dep := _u(K) + Echelles.RECUL + 0.05; if dep > 0.0: Gestes.tend(j.p.J, j.p.par, Q, T, 11 + 3 * g, I * pp, F, clampf(dep * 5.0, 0.0, 0.8) * -c) # genou vers l'extérieur, jamais entre les barreaux
	return T
