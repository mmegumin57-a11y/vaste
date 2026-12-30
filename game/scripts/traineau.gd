class_name Traineau extends Engin
## Aérotraîneau : trois skis suspendus et une grande hélice. Rien ne freine vraiment : la glace porte l'élan, seules les carres des skis accrochent, et le gouvernail soufflé par l'hélice fait pivoter la coque même à l'arrêt.
var yk: Array[float] = [0.0, 0.0, 0.0]; var tk: Array[float] = [0.0, 0.0, 0.0]; var ancre := false; var tempo := 0.0
const SURF := [[0.20, 0.62], [0.10, 0.44], [0.13, 0.38], [0.022, 0.50]] # frottement et tenue des carres : route, terre, sable, neige
func monter() -> void:
	var L: float = v.d.l; v.center_of_mass = Vector3(0, 0.72, 0.05); v.det = 0.15; v.deb = 0.22; v._coque([[2.35, 0.75, 1.10, 0.22], [1.2, 0.50, 1.50, 0.66], [-1.2, 0.50, 1.55, 0.70], [-2.0, 0.65, 1.25, 0.45]]); v._boite(Vector3(1.0, 0.55, 1.7), Vector3(0, 1.62, -0.15)); v._boite(Vector3(2.0, 1.9, 0.5), Vector3(0, 1.95, 2.25)); v.emp = L * 0.6
	for z: float in [-1.6, 0.0, 1.5]: for x: float in [-0.55, 0.55]: v.flott.append(Vector3(x, 0.42, z))
func place() -> void: ancre = false; v.spool = 0.0
func phys(dt: float) -> void:
	var B := v.global_basis; var up := B.y; var f := -B.z; var vel := v.linear_velocity; var w := v.angular_velocity; var g := 9.81; var m := v.mass; var gp := v.global_position; var com := v.global_transform * v.center_of_mass; var s := vel.length(); var on := v.moteur_on and v.joueur; var av := absf(v.vit)
	v.derive = atan2(vel.dot(B.x), maxf(av, 3.0)) if s > 3.0 else 0.0
	var gz := v.gaz * float(on); var fr := v.frein; v.spool = move_toward(v.spool, gz, dt * (0.85 if gz > v.spool else 0.6)); v.regime = 0.22 + 0.78 * maxf(v.spool, fr * 0.45 * float(on)) if v.moteur_on and v.joueur else 0.0 # l'hélice a de l'inertie : la poussée arrive et repart en douceur
	var kk := m * g / (3.0 * v.det); var zz := 1.1 * sqrt(kk * m / 3.0); v.au_sol = 0; var N: Array[float] = []; for i in 3: N.append(v._susp(dt, i, kk, zz))
	# il glisse, il ne vole pas : l'hélice pousse le long du sol, et la neige retient la coque quand elle veut décoller d'une bosse
	var sn := World.normal(gp.x, gp.z, 3.0); var hs := gp.y - World.height(gp.x, gp.z); var pres := hs > -1.5 and hs < 3.0
	var pf := f - Vector3.UP * maxf(f.y, 0.0) if v.au_sol == 0 else f
	if v.au_sol > 0:
		var nm := Vector3.ZERO; for i in 3: if N[i] > 0.0: nm += v.hn[i]
		if nm == Vector3.ZERO: nm = up
		nm = nm.normalized(); pf = (f - nm * f.dot(nm)).normalized()
	if v.immerge < 0.05:
		if v.au_sol == 0: v.apply_central_force(Vector3.DOWN * m * 6.0)
		if pres: var vn := vel.dot(sn); v.apply_central_force(-sn * m * (clampf(vn * 7.0, 0.0, 26.0) + 3.0 * clampf(s / 30.0, 0.0, 1.0)))
	var neige := World.biome(gp.x, gp.z) == 3 and gp.y > 300.0; v._sous(v.sty[0]); var S: Array = SURF[v.surface]; if v.surface == 0 and neige: S = [0.055, 0.46] # route enneigée
	var we := eau(gp.x, gp.z); var nage := 0.0; if we > gp.y - 0.5: nage = v._flotte(2.2, 0.32)
	v.immerge = nage; var P: float = v.c.kw * 1000.0 * 1.10 * v.facteur; var F := v.spool * v.spool * minf(P / maxf(av, 6.0), m * 6.5) * (1.0 if v.au_sol > 0 or nage > 0.0 else 0.35) - fr * float(on) * minf(P * 0.4 / maxf(av, 6.0), m * 2.6) * float(v.vit > -5.0); if v.vit > v.vtop: F = minf(F, 0.0)
	var souffle := v.spool * 0.9 + fr * 0.2 + clampf(av / 22.0, 0.0, 1.0) * 0.8; var cible := v.dir * lerpf(0.62, 0.20, clampf(av / 34.0, 0.0, 1.0)); v.braq = lerpf(v.braq, cible, 1.0 - exp(-dt * 7.0)); v.glisse = 0.0
	v.apply_central_force(pf * F - vel * s * P / pow(v.vtop, 3.0) * 0.8 - Vector3(vel.x, 0, vel.z) * m * 0.30 * nage)
	var arret := not v.joueur or av < 0.8 and gz < 0.05 and fr < 0.05; v.pente = Vector3.ZERO; var hl := up * (v.center_of_mass.y * 0.72)
	for i in 3:
		if N[i] <= 0.0: continue
		var n := v.hn[i]; v.pente += n; var d := f.rotated(up, -v.braq) if i == 0 else f; d = (d - n * d.dot(n)).normalized(); var r := d.cross(n); var pv := vel + w.cross(v.hit[i] - com); var a := pv.dot(d); var b := pv.dot(r); var mw := N[i] / g
		var ang := atan2(absf(b), absf(a) + 0.8); var mord: float = S[1] * lerpf(1.0, 0.66, smoothstep(0.10, 0.38, ang)); if v.main > 0.1 and i > 0: mord *= 0.30 # skis à plat : l'arrière part
		elif i > 0: mord *= 0.92
		var fx := -signf(a) * minf((float(S[0]) + fr * 0.16 + (0.55 if arret else 0.0)) * N[i], absf(a) * mw / dt * 0.4); if arret: fx += clampf(d.y * m * g / 3.0, -0.5 * N[i], 0.5 * N[i])
		var fy := -signf(b) * minf(mord * N[i], absf(b) * mw / dt * 0.35); if absf(b) > 1.2: v.glisse = maxf(v.glisse, clampf(absf(b) / 7.0, 0.0, 1.0))
		v.apply_force(n * N[i], v.hit[i] - gp); v.apply_force(d * fx + r * fy, v.hit[i] + hl - gp)
	var kt := v.au_sol / 3.0; v._couple(up, (-v.dir * souffle * 1.35 * v.R.agile - w.dot(up) * 1.05) * (1.0 if kt > 0.0 or nage > 0.0 else 0.6) + v.derive * -1.1 * clampf(s / 25.0, 0.0, 1.0) * (0.35 if v.main > 0.1 else 1.0)) # gouvernail soufflé, puis la coque se remet dans le vent
	if kt > 0.0 or nage > 0.0:
		v.air = 0.0; v._couple(f, -w.dot(f) * 3.0); v._couple(B.x, -w.dot(B.x) * 2.6); if nage > 0.0: var ax := up.cross(Vector3.UP); v._couple(ax.normalized() if ax.length() > 1e-3 else up, ax.length() * 14.0)
	else:
		v.air += dt; var nn := World.normal(gp.x + vel.x * 0.4, gp.z + vel.z * 0.4, 4.0); var ax := up.cross(nn.lerp(Vector3.UP, 0.4)); v._couple(ax.normalized() if ax.length() > 1e-3 else up, ax.length() * 9.0); v._couple(f, -w.dot(f) * 3.0); v._couple(B.x, -w.dot(B.x) * 3.0)
	if up.y < 0.3 and s < 4.0:
		v.retourne += dt
		if v.retourne > 1.6: v.redresser()
	else: v.retourne = 0.0
	# panache : la neige arrachée par les skis et soufflée par l'hélice
	tempo += dt; var e := effets(); if e == null or tempo < 0.022: return
	tempo = 0.0; var bl := v.surface == 3 or neige; var c: Color = Color(0.95, 0.97, 1.0, 0.85) if bl else Effets.TON[clampi(v.surface, 1, 2)]
	if kt > 0.0 and s > 2.0 and v.surface > 0 or bl and kt > 0.0 and s > 2.0:
		for i in (3 if World.hq else 2): var k := randi() % 3; if N[k] > 0.0: e.emettre(2 if bl else 1, v.hit[k] + B.z * 0.7, vel * 0.30 + B.x * signf(v.derive + randf_range(-0.3, 0.3)) * s * 0.16 + Vector3.UP * (0.7 + s * 0.045 + 2.0 * v.glisse) + e._a(0.35), 0.16, 0.7 + s * 0.022 + 0.9 * v.glisse, 1.0, Color(c, c.a * clampf(s / 14.0, 0.25, 1.0) * lerpf(0.42, 0.75, v.glisse)), -1.4, 1.5)
	if v.spool > 0.25 and gp.y - World.height(gp.x, gp.z) < 2.5 and v.surface > 0: var q := v.global_transform * Vector3(randf_range(-1.0, 1.0), 0.15, 3.0); e.emettre(2 if bl else 1, q, vel * 0.5 + B.z * (5.0 + 9.0 * v.spool) + Vector3.UP * randf_range(0.1, 1.3) + e._a(0.8), 0.3, 1.7, 0.8, Color(c, c.a * 0.26 * v.spool), -0.4, 1.4)
	if nage > 0.0 and s > 2.0: var q := v.global_transform * Vector3(0, 0, 2.0); q.y = World.vague(q.x, q.z) + 0.05; e.emettre(4, q, Vector3.ZERO, 0.8, 3.4, 2.6, Color(1, 1, 1, 0.8), 0.0, 0.0)
func image(dt: float) -> void:
	var q := v.m.pieces; var k := 1.0 - exp(-dt * 30.0)
	for i in 3:
		var y := clampf(v.comp[i] - v.det, -v.det, v.deb); yk[i] = lerpf(yk[i], y, k); var n: Vector3 = v.global_basis.transposed() * v.hn[i] if v.comp[i] > 0.0 else Vector3(0, 1, 0.10); tk[i] = lerpf(tk[i], clampf(-atan2(n.z, n.y) * -1.0, -0.45, 0.45), 1.0 - exp(-dt * 12.0)); var by := -v.braq if i == 0 else 0.0
		(q["jambe%d" % i] as Node3D).position = p3(v.d.pieces[i].p) + Vector3(0, yk[i], 0); (q["jambe%d" % i] as Node3D).rotation.y = by; (q["ski%d" % i] as Node3D).transform = Transform3D(Basis(Vector3.UP, by) * Basis(Vector3.RIGHT, tk[i]), v.wp[i] + Vector3(0, yk[i], 0))
	for i in 2: var a: Node3D = q["gouverne%d" % i]; a.rotation.y = lerpf(a.rotation.y, v.dir * 0.55, 1.0 - exp(-dt * 9.0))
