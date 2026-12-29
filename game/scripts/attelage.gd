class_name Attelage extends Engin
## Char tiré par deux motos : les motos tournent d'abord, le timon suit, puis le char balance derrière et chasse vers l'extérieur. Accélérer le redresse, freiner en virage le met en portefeuille : il faut anticiper.
var pt := 0.0; var pm := 0.0; var ut := 0.0; var om := 0.0; var pen := 0.0; var yb: Array[float] = [0.0, 0.0]; var vb: Array[float] = [0.0, 0.0]; var tb: Array[float] = [0.0, 0.0]; var nus := true; var roue := 0.0; var bra := 0.0; var cab := 0.0; var tire := 0.0; var bal := Vector2.ZERO; var fb: Array[CollisionShape3D] = [] # cap du timon et des motos, leur vitesse, leur rotation, leur inclinaison, hauteur et assiette de chaque moto
var pp := 0.0; var pmp := 0.0; var ybp: Array[float] = [0.0, 0.0]; var g0 := Vector3.ZERO
const ECART := 0.60; const EMP := 0.72; const MT := 400.0 # demi-écart des motos, demi-empattement, masse des deux motos
static func cap(a: float) -> Vector3: return Vector3(-sin(a), 0, -cos(a))
static func droite(a: float) -> Vector3: return Vector3(cos(a), 0, -sin(a))
func monter() -> void:
	v.center_of_mass = Vector3(0, 0.62, -0.04); v.det = 0.09; v.deb = 0.14; v._boite(Vector3(1.24, 0.62, 1.20), Vector3(0, 0.92, -0.04)); v._boite(Vector3(1.84, 0.30, 0.30), Vector3(0, 0.56, 0.05)); v.emp = 3.0
	for i in 2: var b := CapsuleShape3D.new(); b.radius = 0.27; b.height = 2.0; var n := CollisionShape3D.new(); n.shape = b; v.add_child(n); fb.append(n)
func place() -> void: nus = true
func _debut() -> void:
	nus = false; pt = v.global_rotation.y; pm = pt; pp = pt; pmp = pt; ut = 0.0; om = 0.0; pen = 0.0; var y := yoke()
	for i in 2: var c := y + droite(pm) * (ECART * (-1.0 if i == 0 else 1.0)); yb[i] = sol(c + Vector3.UP * 0.5, 1.5, 12.0); ybp[i] = yb[i]; vb[i] = 0.0; tb[i] = 0.0
func hitch() -> Vector3: return v.global_transform * p3(v.d.attache)
func yoke() -> Vector3: return hitch() + cap(pt) * float(v.d.timon)
func phys(dt: float) -> void:
	if nus: _debut()
	pp = pt; pmp = pm; var B := v.global_basis; var up := B.y; var f := -B.z; var fh := avant(); var vel := v.linear_velocity; var w := v.angular_velocity; var g := 9.81; var m := v.mass; var gp := v.global_position; var com := v.global_transform * v.center_of_mass; var on := float(v.joueur and v.moteur_on)
	var kk := m * g / (2.0 * v.det); var zz := 1.0 * sqrt(kk * m / 2.0); v.au_sol = 0; var N: Array[float] = [v._susp(dt, 0, kk, zz), v._susp(dt, 1, kk, zz)]
	var rd := World.route(gp.x, gp.z); var bio := World.biome(gp.x, gp.z); v.surface = 0 if rd < 0.3 or v.dur else (2 if bio in [2, 6] else (3 if bio == 3 and gp.y > 300.0 else 1)); var mu: float = [0.80 - 0.14 * v.mouille, 0.58, 0.47, 0.34][v.surface] * v.c.grip; var mt: float = [1.05 - 0.15 * v.mouille, 0.88, 0.74, 0.55][v.surface] * v.c.grip; var res: float = [0.012, 0.030, 0.050, 0.045][v.surface]
	# motos
	var P := cap(pt); var pg := -droite(pt); var H := hitch(); var vh := vel + w.cross(H - com); var dp := wrapf(pm - pt, -PI, PI); var av := absf(ut); var pw: float = v.c.kw * 1000.0 * v.facteur; if v.turbo and v.nitro > 0.02 and v.gaz > 0.2: v.pousse = true
	var F := v.gaz * on * minf(pw / maxf(av, 5.0), mt * MT * g * 0.62) - signf(ut) * v.frein * float(ut > 0.6) * mt * MT * g * 0.85 - ut * av * pw / pow(v.vtop, 3.0) - signf(ut) * minf(res * (MT + m) * g, av * MT / dt * 0.3)
	if v.frein > 0.1 and ut < 0.8: F -= v.frein * on * (MT + m) * 3.2 * clampf(1.0 + ut / 2.8, 0.0, 1.0)
	if v.gaz < 0.05 and v.frein < 0.05 and av > 0.5: F -= signf(ut) * MT * 0.5
	if v.gaz < 0.05 and v.frein < 0.05 and av < 0.7 or on < 0.5: F -= ut * MT * 5.0
	if ut > v.vtop: F = minf(F, 0.0)
	var ry := 1.2 if av < 9.0 else mt * g * 0.70 / maxf(av, 1.0); var but := -v.dir * minf(minf(av / 2.7, 1.45), ry) * signf(ut + 0.01) * on; om = lerpf(om, but, 1.0 - exp(-dt * 5.0)); pm += om * dt; if v.frein > 0.1 and ut < 0.8 and on > 0.5: var gr := wrapf(pt - v.global_rotation.y, -PI, PI) - v.dir * 0.5; pt -= clampf(gr, -0.6, 0.6) * 0.9 * dt; pm += clampf(clampf(gr * 1.2, -0.6, 0.6) - wrapf(pm - pt, -PI, PI), -0.5, 0.5) * 1.6 * dt # en reculant, les motos redressent le timon
	# les motos braquent, avec un petit temps de réaction
	var me := m * MT / (m + MT); var T := clampf((ut * cos(dp) - vh.dot(P)) * me * 0.34 / dt, -m * 14.0, m * 14.0); ut += (F - T * cos(dp)) / MT * dt; tire = lerpf(tire, T, 1.0 - exp(-dt * 8.0))
	pt += (ut * sin(dp) - vh.dot(pg)) / float(v.d.timon) * dt; var ga := wrapf(pt - v.global_rotation.y, -PI, PI); dp = wrapf(pm - pt, -PI, PI); if absf(dp) > 0.72: pm = pt + signf(dp) * 0.72
	if N[0] + N[1] > 0.0 or au_moins(): v.apply_force(P * T, H - gp)
	if absf(ga) > 1.05: var x := ga - signf(ga) * 1.05; v._couple(Vector3.UP, x * 60.0); pt = v.global_rotation.y + signf(ga) * (1.05 + minf(absf(x), 0.12)) # le timon bute contre le char
	# roues du char : elles roulent librement et lâchent en glissant
	v.pente = Vector3.ZERO; v.glisse = 0.0; var hl := up * 0.52; var tenu := on < 0.5 or absf(v.vit) < 0.5 and v.gaz < 0.05 and v.frein < 0.05
	for i in 2:
		if N[i] <= 0.0: v.rot[i] += v.vit / v.wr[i] * dt; continue
		var n := v.hn[i]; v.pente += n; var d := (f - n * f.dot(n)).normalized(); var r := d.cross(n); var pv := vel + w.cross(v.hit[i] - com); var a := pv.dot(d); var b := pv.dot(r); var mw := N[i] / g; var s := atan2(absf(b), absf(a) + 1.2) / 0.17; var cv := sin(minf(s, 1.0) * PI * 0.5) if s < 1.0 else lerpf(1.0, 0.74, 1.0 - exp(-(s - 1.0) * 0.6))
		var fx := -signf(a) * minf((res + v.frein * 0.22 + (0.6 if tenu else 0.0)) * N[i], absf(a) * mw / dt * 0.4); if tenu: fx += clampf(d.y * m * g / 2.0, -0.6 * N[i], 0.6 * N[i])
		var fy := -signf(b) * minf(mu * N[i] * cv, absf(b) * mw / dt * 0.40); if s > 1.0 and absf(b) > 1.0: v.glisse = maxf(v.glisse, minf((s - 1.0) * 0.6, 1.0) * minf(absf(b) / 4.0, 1.0))
		v.apply_force(n * N[i], v.hit[i] - gp); v.apply_force(d * fx + r * fy, v.hit[i] + hl - gp); v.rot[i] += a / v.wr[i] * dt
	# le timon porte l'avant du char : il reste dans l'alignement des motos
	var J := yoke(); var ym := (yb[0] + yb[1]) * 0.5; var pas := (v.wp[0] + v.wp[1]) * 0.5; var W := v.global_transform * pas; var yr := W.y - v.wr[0]; var tg := atan2(ym - yr, maxf(Vector2(J.x - W.x, J.z - W.z).length(), 1.0)); var r2 := fh.cross(Vector3.UP); var ti := asin(clampf(f.y, -1.0, 1.0)); v._couple(r2, clampf((tg - ti) * 90.0, -50.0, 50.0) - w.dot(r2) * 15.0); v._couple(fh, -w.dot(fh) * 4.0); var rec_ := smoothstep(1.5, -0.5, ut); v._couple(Vector3.UP, ga * lerpf(5.0 + 5.0 * float(v.frein > 0.1), 16.0, rec_) - (w.y - (pt - pp) / dt) * lerpf(3.2, 7.0, rec_) * float(v.au_sol > 0)) # raideur de l'attelage : elle ramène le char derrière les motos
	if v.au_sol > 0: v.air = 0.0
	else: v.air += dt; var ax := up.cross(Vector3.UP); v._couple(ax.normalized() if ax.length() > 1e-3 else up, ax.length() * 8.0)
	v.derive = atan2(vel.dot(B.x), maxf(absf(v.vit), 3.0)) if vel.length() > 3.0 else 0.0; pen = lerpf(pen, clampf(atan(ut * -om / g), -0.85, 0.85), 1.0 - exp(-dt * 9.0)); bra = lerpf(bra, clampf(-om * EMP * 2.0 / maxf(av, 2.0), -0.5, 0.5), 1.0 - exp(-dt * 12.0)); v.braq = bra; cab = lerpf(cab, clampf((F / MT) * 0.010, -0.03, 0.07), 1.0 - exp(-dt * 5.0))
	v.regime = clampf(av / v.vtop * 0.85 + 0.12 + 0.12 * v.gaz * on, 0.0, 1.0); roue += ut / 0.33 * dt
	for i in 2: # chaque moto suit son propre sol
		ybp[i] = yb[i]; var c := J + droite(pm) * (ECART * (-1.0 if i == 0 else 1.0)); var fr := cap(pm) * EMP; var y0 := _sol(c + fr, yb[i]); var y1 := _sol(c - fr, yb[i]); var y := (y0 + y1) * 0.5; vb[i] -= 9.81 * dt; yb[i] += vb[i] * dt
		if yb[i] < y: vb[i] = maxf(vb[i], (y - yb[i]) * 9.0) if y - yb[i] > 0.04 else maxf(vb[i], 0.0); yb[i] = lerpf(yb[i], y, 1.0 - exp(-dt * 26.0)); tb[i] = lerpf(tb[i], atan2(y0 - y1, EMP * 2.0), 1.0 - exp(-dt * 14.0))
		elif yb[i] - y < 0.10: yb[i] = lerpf(yb[i], y, 1.0 - exp(-dt * 12.0)); vb[i] = 0.0; tb[i] = lerpf(tb[i], atan2(y0 - y1, EMP * 2.0), 1.0 - exp(-dt * 14.0))
		yb[i] = clampf(yb[i], H.y - 2.6, H.y + 1.7); fb[i].transform = v.global_transform.affine_inverse() * Transform3D(vers(cap(pm).rotated(droite(pm), tb[i]), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, yb[i] + 0.66, c.z))
	var e := effets(); if e and Engine.get_physics_frames() % 2 == 0 and av > 3.0 and v.surface > 0: # poussière derrière les roues arrière des motos et du char
		var i := randi() % 4; var q := J + droite(pm) * (ECART * (-1.0 if i % 2 == 0 else 1.0)) - cap(pm) * EMP; if i < 2: q.y = yb[i % 2] + 0.05
		else: q = v.hit[i % 2]
		var c: Color = Effets.TON[v.surface]; e.emettre(2 if v.surface == 3 else 1, q, vel * 0.3 + e._a(0.6) + Vector3.UP * (0.7 + v.glisse), 0.2, 0.9 + 1.0 * v.glisse + av * 0.02, 1.3, Color(c, c.a * clampf(av / 14.0, 0.2, 1.0)), 0.25)
	elif e and v.surface == 0 and v.glisse > 0.4 and Engine.get_physics_frames() % 2 == 0: e.emettre(0, v.hit[randi() % 2] + Vector3.UP * 0.1, vel * 0.2 + e._a(0.5), 0.3, 1.8, 1.4, Color(0.86, 0.87, 0.90, 0.30 * v.glisse), 0.4)
func au_moins() -> bool: return absf(vb[0]) < 2.0
func _sol(p: Vector3, y: float) -> float: var h := rayon(Vector3(p.x, y + 0.9, p.z), Vector3(p.x, y - 9.0, p.z)); return h.position.y if not h.is_empty() else World.height(p.x, p.z)
func image(dt: float) -> void:
	for i in 2: var w: Node3D = v.m.roues[i]; w.position.y = lerpf(w.position.y, v.wp[i].y + clampf(v.comp[i] - v.det, -v.det, v.deb), 1.0 - exp(-dt * 40.0)); (w.get_child(0) as Node3D).rotation.x = fmod(-v.rot[i], TAU)
	if nus: Attelage.debout(v.m, v.d); return
	var X := v.get_global_transform_interpolated(); var I := X.affine_inverse(); var a := Engine.get_physics_interpolation_fraction(); var t := lerp_angle(pp, pt, a); var c := lerp_angle(pmp, pm, a); var H := X * p3(v.d.attache); var J := H + cap(t) * float(v.d.timon); var y := [lerpf(ybp[0], yb[0], a), lerpf(ybp[1], yb[1], a)]; var S := J; J.y = (y[0] + y[1]) * 0.5 + float(v.d.joug) * cos(pen); J += droite(c) * float(v.d.joug) * sin(pen) # le joug suit les motos qui se penchent
	var q := v.m.pieces; var haut := Vector3.UP.rotated(cap(c), atan2(y[0] - y[1], ECART * 2.0)); (q.timon as Node3D).transform = I * Transform3D(vers(J - H, Vector3.UP), H); (q.joug as Node3D).transform = I * Transform3D(vers(cap(c), haut), J)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var C := S + droite(c) * (s * ECART); C.y = y[i]; var B := vers(cap(c).rotated(droite(c), tb[i] + cab), Vector3.UP) * Basis(Vector3.BACK, -pen); (q["moto%d" % i] as Node3D).transform = I * Transform3D(B, C + Vector3.UP * 0.012 * sin(roue * 0.5 + i) * minf(ut * 0.1, 1.0) * float(v.surface > 0))
		_pieces_moto(q, i, bra, roue); _rene(q, i, v.d, rato)
static func _pieces_moto(q: Dictionary, i: int, br: float, ro: float) -> void: (q["fourche%d" % i] as Node3D).basis = Basis(Vector3(0, 0.90, 0.43).normalized(), -br * 1.2); (q["rav%d" % i] as Node3D).rotation.x = fmod(-ro, TAU); (q["rar%d" % i] as Node3D).rotation.x = fmod(-ro, TAU)
static func _rene(q: Dictionary, i: int, d: Dictionary, r: Perso) -> void: ## rêne tendue de la main au guidon
	var n: Node3D = q["rene%d" % i]; var s := -1.0 if i == 0 else 1.0; var a := Vector3(s * float(d.main[0]), d.main[1], d.main[2]); if r and is_instance_valid(r): var k := "mainG" if i == 0 else "mainD"; if r.cibles.has(k): a = r.transform * (r.cibles[k] as Vector3)
	var b: Vector3 = (q["moto%d" % i] as Node3D).transform * p3(d.anneau); var u := b - a; n.transform = Transform3D(vers(u, Vector3.UP) * Basis.from_scale(Vector3(1, 1, u.length())), a)
static func debout(m: Modele, d: Dictionary) -> void: ## attelage droit : garage, menus, photos
	var q := m.pieces; var H := p3(d.attache); var J := Vector3(0, float(d.joug), H.z - float(d.timon)); (q.timon as Node3D).transform = Transform3D(vers(J - H, Vector3.UP), H); (q.joug as Node3D).transform = Transform3D(Basis.IDENTITY, J)
	for i in 2: (q["moto%d" % i] as Node3D).transform = Transform3D(Basis.IDENTITY, Vector3((-ECART if i == 0 else ECART), 0, J.z)); _pieces_moto(q, i, 0.0, 0.0); _rene(q, i, d, null)
func asseoir(c: Perso) -> void: c.anim = "char"; c.scale = Vector3.ONE; c.position = p3(v.d.siege); c.rotation = Vector3.ZERO; c.vit = 0.0; c.cibles = {}; tenir(c, 0.0)
var va := Vector3.ZERO; var ac := Vector3.ZERO
func tenir(c: Perso, dt: float) -> void: ## debout, genoux souples : il se penche dans le virage et tire sur les rênes au freinage
	if dt > 0.0: ac = ac.lerp((v.linear_velocity - va) / maxf(dt, 0.004), 1.0 - exp(-dt * 4.0)); va = v.linear_velocity
	var l := v.global_basis.transposed() * ac if v.is_inside_tree() else Vector3.ZERO; bal = bal.lerp(Vector2(clampf(l.x * 0.032, -0.30, 0.30), clampf(-l.z * 0.030, -0.22, 0.26)), 1.0 - exp(-dt * 6.0)) if dt > 0.0 else Vector2.ZERO
	var s := v.dir * 0.10; c.param = {"lat": bal.x, "av": bal.y, "sec": clampf(absf(v.vit) / 20.0, 0.0, 1.0)}; var o := p3(v.d.main); var ti := 0.10 * v.frein
	c.cibles = {"mainG": Vector3(-o.x + bal.x * 0.35, o.y - s * 0.5, o.z + ti + maxf(-s, 0.0) * 1.6) - c.position, "mainD": Vector3(o.x + bal.x * 0.35, o.y + s * 0.5, o.z + ti + maxf(s, 0.0) * 1.6) - c.position, "piedG": Vector3(-0.17, 0.09, -0.12), "piedD": Vector3(0.17, 0.09, 0.14)}; c.prises = {"mainG": [Vector3(0.12, 0.80, -0.60).normalized(), 0.008, 1.0], "mainD": [Vector3(-0.12, 0.80, -0.60).normalized(), 0.008, 1.0]} # la rêne sort du poing du côté du pouce
