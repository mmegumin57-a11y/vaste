class_name Marcheur extends Engin
## Marcheur à quatre pattes : chaque pied se pose vraiment sur le sol, reste planté, puis repart. Le corps est porté par les pieds posés. Il enjambe les voitures, marche au fond du lac et s'accroupit pour laisser descendre Rato.
const BAS := 2.05; const HAUT := 6.45; const DEBOUT := 5.3 # hauteur des hanches au-dessus des pieds
const DEC := [0.0, 0.5, 0.75, 0.25] # ordre des pas à la marche lente ; au trot les pattes avancent en diagonale
var pied: Array[Vector3] = []; var pr: Array[Vector3] = []; var nr: Array[Vector3] = []; var de: Array[Vector3] = []; var cib: Array[Vector3] = []; var ncib: Array[Vector3] = []; var lev: Array[float] = []; var pas: Array[float] = []; var sur: Array[Variant] = [] # pied, position d'avant, normale, départ du pas, arrivée, hauteur du pas, avancée du pas (-1 : planté), voiture sous le pied
var ph := 0.0; var h := BAS; var voulu := DEBOUT; var vide := true; var bloque := 0.0; var accroupi := false; var tang := 0.0; var gite := 0.0; var trot := 0.0; var prof := 0.0; var chute := 0.0
func monter() -> void:
	v.center_of_mass = Vector3(0, 5.2, 0); v._boite(Vector3(2.0, 1.75, 3.9), Vector3(0, 5.45, 0)); v._boite(Vector3(2.8, 0.7, 2.6), Vector3(0, 5.3, 0))
	for k in 4: pied.append(Vector3.ZERO); pr.append(Vector3.ZERO); nr.append(Vector3.UP); de.append(Vector3.ZERO); cib.append(Vector3.ZERO); ncib.append(Vector3.UP); lev.append(0.0); pas.append(-1.0); sur.append(null)
func _hanche(k: int) -> Vector3: var a: Array = v.d.hanche; return Vector3(-a[2] if k % 2 == 0 else a[2], a[1], -a[0] if k < 2 else a[0])
func _repos(k: int, b: Basis) -> Vector3: ## point du sol où le pied tombe naturellement, depuis l'axe du corps
	var e := remap(clampf(h, BAS, HAUT), BAS, HAUT, 2.75, 1.75); var q := _hanche(k); return b * Vector3(q.x + signf(q.x) * e * (0.62 if k < 2 else 1.02), 0, q.z + signf(q.z) * e * 1.02) # pattes avant plus serrées que les arrière : deux voies, elles ne peuvent pas se marcher dessus
func place() -> void:
	vide = true; ph = 0.0; chute = 0.0
func _planter() -> void: ## premiers appuis : les quatre pieds au sol
	var g := v.global_position; var b := Basis(Vector3.UP, v.global_rotation.y); h = v.global_position.y + 5.3 - _sol(g, g.y + 4.0)[0]; h = clampf(h, BAS, HAUT)
	for k in 4: var p := g + _repos(k, b); var s := _sol(p, g.y + 4.2); pied[k] = Vector3(p.x, s[0], p.z); pr[k] = pied[k]; nr[k] = s[1]; pas[k] = -1.0; sur[k] = null
	vide = false
func _sol(p: Vector3, y: float) -> Array: ## [hauteur, normale, voiture touchée ou null]
	var a := rayon(Vector3(p.x, y, p.z), Vector3(p.x, y - 16.0, p.z), 3); var w := eau(p.x, p.z); var s := World.height(p.x, p.z); var n := Vector3.UP; var o: Variant = null
	if not a.is_empty(): s = a.position.y; n = a.normal; if a.collider is Vehicule: o = a.collider
	if s < w - 5.75: s = w - 5.75; n = Vector3.UP # trop profond : il nage presque, les pattes à bout de course
	return [s, n, o]
func _viser(k: int, reste: float, appui: float, om: float) -> void: ## choisit où poser le pied : là où le corps sera au milieu de l'appui, en évitant voitures, murs et trous
	var g := v.global_position; var vh := Vector3(v.linear_velocity.x, 0, v.linear_velocity.z); var t := reste + appui * 0.5; var b := Basis(Vector3.UP, v.global_rotation.y + om * t); var c := g + vh * t + _repos(k, b); var ys := g.y + 5.3 - h; var f := avant(); var r := f.cross(Vector3.UP); var hz := g + b * Vector3(_hanche(k).x, 0, _hanche(k).z)
	var ok := false
	for q: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.1), Vector2(0, -1.1), Vector2(2.6, 0), Vector2(-2.6, 0)]:
		var p := c + f * q.x + r * q.y; var s := _sol(p, ys + 4.4); if s[2] != null or s[0] > ys + 3.2 or s[0] < ys - 2.9 or (s[1] as Vector3).y < 0.35 or _pris(k, p): continue
		cib[k] = Vector3(p.x, s[0], p.z); ncib[k] = s[1]; sur[k] = null; ok = true; break
	if not ok:
		var p := hz.lerp(c, 0.35); var s := _sol(p, ys + 4.4); bloque = 0.35 if s[2] == null else bloque
		if absf(s[0] - ys) > 3.2: cib[k] = Vector3(de[k].x, de[k].y, de[k].z); ncib[k] = nr[k]
		else: cib[k] = Vector3(p.x, s[0], p.z); ncib[k] = s[1]; sur[k] = s[2]
	var m := (de[k] + cib[k]) * 0.5; var hm := rayon(Vector3(m.x, ys + 4.4, m.z), Vector3(m.x, ys - 3.0, m.z), 3); var ob: float = (hm.position.y if not hm.is_empty() else ys) - minf(de[k].y, cib[k].y) - 0.2; lev[k] = clampf(maxf(0.55 + 0.035 * vh.length(), ob + 0.55), 0.5, 3.6)
func _pris(k: int, p: Vector3) -> bool: ## un autre pied est déjà là, ou va s'y poser
	for j in 4: if j != k and pas[j] < 0.0 and Vector2(pied[j].x - p.x, pied[j].z - p.z).length() < 1.35: return true
	return false
func phys(dt: float) -> void:
	if vide: _planter()
	var g := v.global_position; var vel := v.linear_velocity; var f := avant(); var r := f.cross(Vector3.UP); var w := v.angular_velocity; var vf := vel.dot(f); var vl := vel.dot(r); var s := Vector2(vel.x, vel.z).length(); var occupe := v.joueur
	if absf(v.monte) > 0.1 and occupe: voulu = clampf(voulu + v.monte * dt * 2.4, 2.9, HAUT); accroupi = false
	if occupe and v.gaz > 0.2: accroupi = false
	var fond := g + f * signf(vf + 0.1) * (3.5 + absf(vf) * 0.5); var we := eau(g.x, g.z); var wa := eau(fond.x, fond.z); prof = 0.0; for k in 4: prof = maxf(prof, eau(pied[k].x, pied[k].z) - pied[k].y)
	var but := voulu if occupe and not accroupi else BAS + 0.05; but = clampf(maxf(but, prof + 1.35), BAS, HAUT); h = move_toward(h, but, dt * (2.6 if but > h else 2.0))
	# vitesse voulue : elle s'annule devant l'eau trop profonde ou un vide
	var vm := v.vtop * v.facteur * clampf((h - 1.6) / 2.4, 0.25, 1.0) * (1.0 - 0.35 * clampf(prof / 5.0, 0.0, 1.0)); var vd := v.gaz * vm - v.frein * vm * 0.45; bloque = maxf(bloque - dt, 0.0); if wa > -999.0 and wa - World.height(fond.x, fond.z) > 5.5 and absf(vd) > 0.0 or bloque > 0.0: vd = clampf(vd, -1.2, 1.2) if signf(vd) == signf(vf + 0.01 * vd) else vd
	if accroupi or not occupe or not v.moteur_on: vd = 0.0
	var ang := -v.dir * lerpf(0.95, 0.55, clampf(s / v.vtop, 0.0, 1.0)) * float(occupe and not accroupi); var om := w.y
	# pattes
	var vt := s + absf(om) * 3.2; trot = lerpf(trot, smoothstep(3.0, 8.0, s), 1.0 - exp(-dt * 3.0)); var app := lerpf(0.76, 0.55, trot); var L := clampf(1.7 + vt * 0.22, 1.7, 4.2); var T := clampf(L / (app * maxf(vt, 0.1)), 0.50, 2.2); var err := 0.0; var pose := 0; var Y := 0.0; var b := Basis(Vector3.UP, v.global_rotation.y)
	for k in 4:
		var q := g + _repos(k, b); var e := Vector2(pied[k].x - q.x, pied[k].z - q.z).length(); err = maxf(err, e * float(pas[k] < 0.0)); if sur[k] != null: err = 9.0
	var bouge := vt > 0.35 or err > 0.55; if bouge or pas.max() >= 0.0: ph = fposmod(ph + dt / T, 1.0)
	for k in 4:
		pr[k] = pied[k]; var o: float = DEC[k] - (0.25 * trot if k > 1 else 0.0); var a := fposmod(ph + o, 1.0)
		if pas[k] < 0.0:
			var q := g + _repos(k, b); var e := Vector2(pied[k].x - q.x, pied[k].z - q.z).length()
			if a > app and a < app + 0.12 and (vt > 0.35 or e > 0.22 or sur[k] != null) or e > 4.3: pas[k] = 0.0; de[k] = pied[k]; _viser(k, (1.0 - app) * T, app * T, om)
			elif sur[k] == null and Engine.get_physics_frames() % 4 == k: # le sol a pu changer sous le pied (pont chargé, objet retiré)
				var s2 := _sol(pied[k], pied[k].y + 1.0); pied[k].y = move_toward(pied[k].y, s2[0], dt * 12.0)
		if pas[k] >= 0.0:
			pas[k] = minf(pas[k] + dt / ((1.0 - app) * T), 1.0); if pas[k] < 0.7: _viser(k, (1.0 - pas[k]) * (1.0 - app) * T, app * T, om)
			var u := smoothstep(0.0, 1.0, pas[k]); var x := sin(PI * pow(pas[k], 0.85)); pied[k] = de[k].lerp(cib[k], u) + Vector3.UP * x * lev[k]; nr[k] = nr[k].slerp((ncib[k] + f * 0.35 * cos(PI * pas[k]) * float(pas[k] < 0.92)).normalized(), 1.0 - exp(-dt * 14.0))
			if pas[k] >= 1.0: pas[k] = -1.0; pied[k] = cib[k]; nr[k] = ncib[k]; _pose_pied(k, s)
		if pas[k] < 0.0: pose += 1
		Y += (pied[k].y if pas[k] < 0.0 else lerpf(de[k].y, cib[k].y, smoothstep(0.0, 1.0, pas[k]))) * 0.25
	v.au_sol = pose; v.regime = clampf(0.18 + 0.65 * vt / v.vtop + 0.30 * absf(but - h), 0.0, 1.0); v.braq = lerpf(v.braq, v.dir * 0.4, 1.0 - exp(-dt * 6.0)); v.immerge = 0.0
	# corps : ressort vertical, balancement à chaque pas, assiette donnée par les pieds
	var bal := sin(ph * TAU) * clampf(vt / 4.0, 0.0, 1.0); var y := Y + h - 5.3 + 0.045 * cos(ph * TAU * 2.0) * clampf(vt / 5.0, 0.0, 1.0); var haut := g.y - y
	if haut > 1.6:
		chute += dt; v.apply_central_force(-Vector3(vel.x, 0, vel.z) * v.mass * 0.1)
		for k in 4: pas[k] = 0.5; de[k] = g + _repos(k, b) + Vector3.UP * 0.4; cib[k] = de[k]; pied[k] = de[k]
		if g.y - _sol(g, g.y + 3.0)[0] < h - 5.3 + 1.5: vide = true
	else:
		chute = 0.0; var ay := clampf((y - g.y) * 46.0 - vel.y * 12.0, -16.0, 34.0); var af := clampf((vd - vf) * 1.8, -5.5, 3.2) * clampf(pose / 2.0, 0.0, 1.0); v.apply_central_force(v.mass * (Vector3.UP * (9.81 + ay) + f * af - r * vl * 5.0)); v._couple(Vector3.UP, (ang - w.y) * 5.0)
		var av := (pied[0] + pied[1]) * 0.5; var ar := (pied[2] + pied[3]) * 0.5; var ga := (pied[0] + pied[2]) * 0.5; var dr := (pied[1] + pied[3]) * 0.5; var pl := clampf(atan2(av.y - ar.y, maxf(Vector2(av.x - ar.x, av.z - ar.z).length(), 1.0)), -0.5, 0.5) * 0.55; var gi := clampf(atan2(ga.y - dr.y, maxf(Vector2(ga.x - dr.x, ga.z - dr.z).length(), 1.0)), -0.5, 0.5) * 0.45
		tang = lerpf(tang, pl * float(pas[0] < 0.0 or pas[1] < 0.0) + tang * float(pas[0] >= 0.0 and pas[1] >= 0.0) - clampf(af * 0.012, -0.06, 0.06), 1.0 - exp(-dt * 3.0)); gite = lerpf(gite, gi, 1.0 - exp(-dt * 3.0)); var tu := Vector3.UP.rotated(r, tang).rotated(f, gite + bal * 0.022 - om * vf * 0.006); var ax := v.global_basis.y.cross(tu); v._couple(ax.normalized() if ax.length() > 1e-4 else Vector3.UP, ax.length() * 60.0); v._couple(r, -w.dot(r) * 13.0); v._couple(f, -w.dot(f) * 13.0)
	if we > -999.0 and g.y + 4.6 < we: v.apply_central_force(Vector3.UP * v.mass * 14.0)
func _pose_pied(k: int, s: float) -> void: ## le pied touche : poids, poussière ou gerbe d'eau
	var p := pied[k]; var f := effets(); if f == null: return
	var w := eau(p.x, p.z); var c: Vector3 = jeu.cam.global_position; var d := c.distance_to(p); if d > 160.0: return
	var F := clampf(0.55 + s * 0.05, 0.5, 1.2)
	if w > p.y + 0.15: pass # l'eau est traitée par _eau_pattes
	else: f.poussiere(p + Vector3.UP * 0.1, Vector3.ZERO, 7 if World.hq else 4)
	son("pas_lourd", 0.75 * F, p, randf_range(0.92, 1.08)); if v.joueur: jeu.cam.secouer(0.05 * F * clampf(1.0 - d / 40.0, 0.0, 1.0))
	if sur[k] is Vehicule and is_instance_valid(sur[k]): # une voiture n'a pas pu être évitée : le toit s'enfonce
		var o: Vehicule = sur[k]; o.apply_impulse(Vector3.DOWN * o.mass * 2.0, p - o.global_position); o.m.cabosser(o.global_transform.affine_inverse() * p, Vector3.DOWN, 0.16, 3.0, 0.4); son("choc2", 0.8, p)
func image(_dt: float) -> void:
	if vide: Marcheur.debout(v.m, v.d); return
	var X := v.get_global_transform_interpolated().affine_inverse(); var a := Engine.get_physics_interpolation_fraction(); var L: Array[Vector3] = []; var N: Array[Vector3] = []
	for k in 4: L.append(X * pr[k].lerp(pied[k], a)); N.append(X.basis * nr[k])
	Marcheur.pattes(v.m, v.d, L, N); _eau_pattes(_dt)
var leau: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]; var t_eau := [0.0, 0.1, 0.2, 0.3]; var t_ec := 0.0
func _eau_pattes(dt: float) -> void: ## chaque patte ouvre l'eau : anneaux, sillage, gerbe quand elle entre ou ressort vite
	if prof < 0.12 or dt <= 0.0: leau.fill(Vector3.INF); return
	var fx := effets(); if fx == null or jeu.cam.global_position.distance_to(v.global_position) > 160.0: return
	t_ec += dt; var tic := t_ec > 0.045; if tic: t_ec = 0.0
	for k in 4:
		var A: Vector3 = (v.m.pieces["pied%d" % k] as Node3D).global_position; var K: Vector3 = (v.m.pieces["tibia%d" % k] as Node3D).global_position; var w := eau(A.x, A.z)
		if w < A.y or w > K.y: # patte hors de l'eau : l'eau qu'elle a emportée retombe
			if leau[k] != Vector3.INF: fx.eclabousse(leau[k], 0.55); jeu.main.water.onde(leau[k], 1.0)
			leau[k] = Vector3.INF; continue
		var q := A.lerp(K, (w - A.y) / maxf(K.y - A.y, 0.1)); q.y = World.vague(q.x, q.z) + 0.05
		if leau[k] == Vector3.INF: leau[k] = q; fx.eclabousse(q, 1.0); jeu.main.water.onde(q, 1.5); continue
		var ve := (q - leau[k]) / dt; ve.y = 0.0; var s := ve.length(); leau[k] = q; t_eau[k] += dt * (0.8 + s * 0.22)
		if s > 40.0: continue
		if t_eau[k] > 0.5: t_eau[k] = 0.0; jeu.main.water.onde(q, clampf(0.35 + s * 0.09, 0.3, 1.5))
		if not tic or s < 0.8: continue
		var u := ve / s; var r := u.cross(Vector3.UP); var f := clampf(s / 12.0, 0.15, 1.0)
		fx.emettre(4, q - u * 0.2, ve * 0.10, 0.25, 0.7 + 0.9 * f, 1.4, Color(1, 1, 1, 0.20 + 0.25 * f), 0.0, 1.0)
		for sg: float in [-1.0, 1.0]:
			if s > 2.5: fx.emettre(4, q + r * sg * 0.25, ve * 0.25 + r * sg * (0.8 + s * 0.16), 0.14, 0.35 + 0.5 * f, 1.3, Color(1, 1, 1, 0.42 * f), 0.0, 0.9)
			if s > 4.0 and randf() < 0.6 * f: fx.emettre(3, q + u * 0.2, ve * 0.45 + r * sg * randf_range(0.6, 2.2) + Vector3.UP * randf_range(1.0, 3.2) * f, 0.10, 0.55 + 0.5 * f, 0.7, Color(0.88, 0.95, 1.0, 0.55), -5.0, 0.9)
static func debout(m: Modele, d: Dictionary, bas := 0.0) -> void: ## pose fixe : garage, menus, photos ; bas : 1 accroupi
	var a: Array = d.hanche; var L: Array[Vector3] = []; var N: Array[Vector3] = []; var e := lerpf(1.95, 2.75, bas)
	for k in 4: var x := (-1.0 if k % 2 == 0 else 1.0); var z := (-1.0 if k < 2 else 1.0); L.append(Vector3(x * (a[2] + e * 0.78), lerpf(0.0, 3.2, bas), z * (a[0] + e * (0.62 if k % 3 == 0 else 0.42)))); N.append(Vector3.UP)
	pattes(m, d, L, N)
static func pattes(m: Modele, d: Dictionary, L: Array[Vector3], N: Array[Vector3]) -> void: ## place cuisses, tibias, pieds et vérins d'après les quatre pieds (repère de la caisse)
	var a: Array = d.hanche; var l1: float = d.cotes[0]; var l2: float = d.cotes[1]; var ch: float = d.cotes[2]
	for k in 4:
		var H := Vector3(-a[2] if k % 2 == 0 else a[2], a[1], -a[0] if k < 2 else a[0]); var n := N[k].normalized(); var A := L[k] + n * ch; var dh := A - H; dh.y = 0.0; dh = dh.normalized() if dh.length() > 0.05 else Vector3(signf(H.x), 0, 0); var cx := Engin.vers(dh, Vector3.UP); var P := H + dh * 0.22; var D := A - P; var l := clampf(D.length(), l2 - l1 + 0.06, l1 + l2 - 0.03); var u := D.normalized(); A = P + u * l
		var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); var y := sqrt(maxf(l1 * l1 - x * x, 0.0)); var po := (Vector3.UP + dh * 0.35); po = (po - u * po.dot(u)).normalized(); var K := P + u * x + po * y; var u1 := (K - P).normalized(); var u2 := (A - K).normalized(); var bc := Engin.vers(u1, po); var bt := Engin.vers(u2, (P - K) - u2 * (P - K).dot(u2))
		var q: Dictionary = m.pieces; var s := str(k); (q["hanche" + s] as Node3D).transform = Transform3D(cx, H); (q["cuisse" + s] as Node3D).transform = Transform3D(bc, P); (q["tibia" + s] as Node3D).transform = Transform3D(bt, K); (q["pied" + s] as Node3D).transform = Transform3D(Engin.vers((dh - n * dh.dot(n)).normalized(), n), A - n * ch)
		_verin(q["vh" + s], q["th" + s], H + cx * Vector3(0, -0.58, -0.13), P + bc * Vector3(0, -0.29, -0.45), cx.x); _verin(q["vg" + s], q["tg" + s], P + bc * Vector3(0, -0.29, -0.95), K + bt * Vector3(0, 0.28, -0.60), cx.x)
static func _verin(c: Node3D, t: Node3D, a: Vector3, b: Vector3, axe: Vector3) -> void: var u := (b - a).normalized(); var h := axe.cross(-u); c.transform = Transform3D(Engin.vers(u, h), a); t.transform = Transform3D(Engin.vers(-u, h), b)
func sortie() -> String:
	if prof > 0.9: return "Trop d’eau pour descendre ici"
	accroupi = true; return "" if pret() else "attends"
func pret() -> bool: return h < BAS + 0.35 and Vector2(v.linear_velocity.x, v.linear_velocity.z).length() < 1.0
