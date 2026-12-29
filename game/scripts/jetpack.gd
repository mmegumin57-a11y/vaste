class_name Jetpack extends Engin
## Sac à dos volant : c'est Rato qui vole. La poussée suit l'axe de son corps, il se penche pour avancer et se couche à grande vitesse. Il se pose debout, en courant ou en glissant selon l'élan, et marche avec les réacteurs sur le dos.
const HB := 0.95 # hauteur du bassin, centre de rotation
var au_sol := true; var gaz_ := 0.0; var pen := 0.0; var rou := 0.0; var pas := 0.0; var tour := Vector3.UP; var glis := 0.0; var approche := 0.0; var arrivee := 0.0; var fl: Array[MeshInstance3D] = []; var t_ := 0.0; var temps_sol := 0.0; var vsol := Vector3.ZERO
func monter() -> void:
	v.center_of_mass = Vector3(0, HB, 0); var s := CapsuleShape3D.new(); s.radius = 0.34; s.height = 1.72; var n := CollisionShape3D.new(); n.shape = s; n.position = Vector3(0, 0.90, 0); v.add_child(n); v.axis_lock_angular_x = true; v.axis_lock_angular_z = true; v.cap_h = 0.0
	for i in 2: # jets sous les tuyères
		var f := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.052; c.bottom_radius = 0.018; c.height = 1.0; c.radial_segments = 16; c.rings = 8; c.cap_top = false; c.cap_bottom = false; f.mesh = c; var m := ShaderMaterial.new(); m.shader = load("res://shaders/flamme.gdshader"); f.material_override = m; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.visible = false; (v.m.pieces["tuyere%d" % i] as Node3D).add_child(f); f.position = Vector3(0, -0.62, 0); f.extra_cull_margin = 2.0; fl.append(f)
func place() -> void: au_sol = false; pen = 0.0; rou = 0.0; Fl = 0.0; pen_v = 0.0; rou_v = 0.0; gaz_ = 0.0; temps_sol = 0.0
func phys(dt: float) -> void:
	var g := v.global_position; var vel := v.linear_velocity; var f := avant(); var r := f.cross(Vector3.UP); var hv := Vector3(vel.x, 0, vel.z); var s := hv.length(); var y0 := sol(g, 1.0, 60.0); var w := eau(g.x, g.z); var surf := maxf(y0, w); var ht := g.y - surf; var mouille := w > y0 + 0.4
	var vf := vel.dot(f); var vl := vel.dot(r); var on := v.joueur and v.moteur_on; var m := v.mass; v.immerge = 0.0
	if au_sol:
		temps_sol += dt
		if ht > 0.45 or mouille: au_sol = false
		else:
			var vd := (v.gaz * lerpf(7.5, 9.5, float(v.turbo)) - v.frein * 2.4) * float(on); var fr := 5.5 if s > 9.5 else (16.0 if absf(vd) < 0.1 else 12.0); glis = move_toward(glis, 1.0 if s > 9.5 else 0.0, dt * 5.0); var but := f * vd; var dv := (but - hv).limit_length(fr * dt) / dt; if not on: dv = -hv * 12.0
			var y := y0 + 0.02; v.apply_central_force(m * (dv + Vector3.UP * (9.81 + clampf((y - g.y) * 90.0 - vel.y * 18.0, -26.0, 60.0)))); v._couple(Vector3.UP, (-v.dir * 2.8 * float(on) - v.angular_velocity.y) * 12.0); v.au_sol = 2; gaz_ = move_toward(gaz_, 0.10 * float(on), dt * 1.5); pas = s; pen = lerpf(pen, clampf(vd * 0.012, -0.05, 0.12), 1.0 - exp(-dt * 8.0)); rou = lerpf(rou, -v.dir * 0.05 * minf(s, 6.0) / 6.0, 1.0 - exp(-dt * 8.0))
			if on and v.monte > 0.1: # décollage : genoux fléchis, poussée, il quitte le sol
				gaz_ = move_toward(gaz_, 1.0, dt * 4.5); if gaz_ > 0.72: au_sol = false; temps_sol = 0.0; v.apply_central_impulse(Vector3.UP * m * 3.4); if effets(): effets().poussiere(g, Vector3.ZERO, 10); son("allumage", 0.5, g, 1.5)
			v.spool = gaz_; v.regime = 0.12 + 0.75 * gaz_; return
	# --- en l'air ---
	v.au_sol = 0; glis = 0.0; temps_sol = 0.0
	if not on:
		v.apply_central_force(Vector3.UP * m * clampf(9.81 + (-3.0 - vel.y) * 3.0, 0.0, 20.0) - hv * m * 1.5)
		if ht < 0.12: au_sol = true
	else:
		if v.turbo and v.nitro > 0.02: v.pousse = true; v.nitro = maxf(v.nitro - dt * 0.13, 0.0)
		var vm := v.vtop * (1.35 if v.pousse else 1.0); var k := clampf(s / vm, 0.0, 1.0); var F := v.gaz - v.frein * 0.75; approche = lerpf(approche, float(v.monte < -0.1 and ht < 9.0 or ht < 2.0 and v.monte <= 0.05), 1.0 - exp(-dt * 4.0))
		var vy := v.monte * (13.0 if v.monte > 0.0 else 12.0); if v.monte < 0.0: vy = maxf(vy, -(1.3 + maxf(ht - 0.4, 0.0) * 1.15)) # il freine tout seul avant de toucher
		if absf(v.monte) < 0.05: vy = clampf(v.cap_h - g.y, -2.0, 3.0) * 1.2 if absf(vel.y) < 2.5 else 0.0 # sur place : il garde sa hauteur, avec un léger flottement
		else: v.cap_h = g.y
		if absf(vel.y) >= 2.5: v.cap_h = g.y
		var dv := g + hv * 0.9; var ys := maxf(World.height(dv.x, dv.z), World.water_y(dv.x, dv.z)); if ys > g.y - 1.0 and s > 6.0: vy = maxf(vy, (ys + 1.5 - g.y) * 2.0) # le terrain monte devant
		if mouille and ht < 1.1: vy = maxf(vy, (1.1 - ht) * 6.0)
		t_ += dt; vy += 0.16 * sin(t_ * 1.7) * (1.0 - k); var af := F * (13.5 if not v.pousse else 24.0) - vf * absf(vf) * 13.5 / (vm * vm) - vf * lerpf(0.42, 0.03, clampf(absf(F) * 2.0, 0.0, 1.0)); var al := -vl * lerpf(1.1, 1.9, k) + v.dir * lerpf(8.0, 5.0, k) * (1.0 - 0.6 * approche); var a := f * af + r * al + Vector3.UP * clampf((vy - vel.y) * 3.0, -9.0, 13.0)
		var but := a + Vector3.UP * 9.81; var mx := 30.0 if v.pousse else 23.0; but = but.limit_length(mx); v.apply_central_force(but * m); gaz_ = lerpf(gaz_, clampf(but.length() / 20.0, 0.12, 1.3), 1.0 - exp(-dt * 9.0))
		v._couple(Vector3.UP, (-(v.dir * v.R.agile * lerpf(2.2, 0.95, k)) - v.angular_velocity.y) * 6.5); var tenu := lerpf(1.0, 0.35, approche * clampf(1.0 - ht / 6.0, 0.0, 1.0))
		Fl = lerpf(Fl, F, 1.0 - exp(-dt * (6.0 if absf(F) > absf(Fl) else 1.6))); var kv := clampf(vf / vm, -0.4, 1.0)
		var pb := clampf(Fl * (0.92 if Fl > 0.0 else 1.05) + 0.70 * kv * (0.45 + 0.55 * clampf(Fl, -1.0, 1.0)) - clampf(vel.y * 0.030, -0.42, 0.30) * clampf(0.3 + k, 0.0, 1.0), -0.95, 1.62) * tenu; var rb := clampf(v.dir * lerpf(0.62, 1.15, k) + vl * 0.015, -1.2, 1.2) * tenu # couché à plat ventre à fond, renversé en arrière au freinage, sur le côté dans le virage, tête en bas en piqué
		pen_v += ((pb - pen) * 46.0 - pen_v * 10.5) * dt; pen += pen_v * dt; rou_v += ((rb - rou) * 46.0 - rou_v * 10.5) * dt; rou += rou_v * dt
		if ht < 0.10 and vel.y < 0.8 and not mouille: _toucher(-vel.y, s, g)
	v.spool = clampf(gaz_, 0.0, 1.0); v.regime = clampf(0.15 + 0.75 * gaz_, 0.0, 1.0)
func _toucher(vy: float, s: float, g: Vector3) -> void:
	au_sol = true; arrivee = clampf(vy / 6.0 + 0.25, 0.2, 1.0); if effets(): effets().poussiere(g + Vector3.UP * 0.05, v.linear_velocity * 0.3, int(clampf(3.0 + s, 3.0, 14.0)))
	son("heurt1", clampf(0.25 + vy * 0.06, 0.2, 0.8), g, 0.8); if vy > 5.0: v.atterri.emit(clampf(vy / 16.0, 0.2, 1.0))
func asseoir(c: Perso) -> void: c.scale = Vector3.ONE; c.position = Vector3.ZERO; c.rotation = Vector3.ZERO; c.anim = "attente"; c.vit = 0.0; c.cibles = {}; c.queue = "basse"
func tenir(c: Perso, dt: float) -> void:
	arrivee = move_toward(arrivee, 0.0, dt * 2.6)
	if au_sol: c.anim = "vol" if glis > 0.5 else ("course" if pas > 4.2 else ("marche" if pas > 0.35 else "attente")); c.vit = pas; c.param = {"couche": 0.0, "sol": 1.0, "fl": arrivee}
	else: c.anim = "vol"; c.vit = 0.0; c.param = {"couche": clampf(pen / 1.35, -0.6, 1.0), "sol": approche, "fl": 0.0, "dir": rou}
	c.position.y = -0.16 * sin(PI * minf(arrivee, 1.0)) * float(au_sol)
	var D: Dictionary = v.d; for s: float in [-1.0, 1.0]:
		var q := dos * p3([s * float(D.main[0]), D.main[1], D.main[2]]); c.cibles["mainD" if s > 0.0 else "mainG"] = (q - c.position) / c.scale.x; var pr: Array = Modele.prise(v.id).get("D" if s > 0.0 else "G", []); if c.os and pr.size() > 0: c.tenir("mainD" if s > 0.0 else "mainG", [q.x, q.y, q.z] + pr.slice(3), Basis.IDENTITY); c.prises["mainD" if s > 0.0 else "mainG"][0] = dos.basis.orthonormalized() * Vector3(pr[3], pr[4], pr[5])
	if au_sol and arrivee > 0.02 and pas < 0.4: for s: float in [-1.0, 1.0]: c.cibles["piedD" if s > 0.0 else "piedG"] = Vector3(s * 0.12, 0.09 - c.position.y, 0.0)
	else: c.cibles.erase("piedD"); c.cibles.erase("piedG")
var dos := Transform3D.IDENTITY # place du sac dans le repère du corps
func image(dt: float) -> void:
	var m := v.m; var porte: bool = v.joueur or rato != null and is_instance_valid(rato) and rato.get_parent() == m.corps; var P := Vector3(0, HB, 0); var B := Basis(Vector3.RIGHT, -pen) * Basis(Vector3.BACK, -rou) if porte else Basis.IDENTITY; m.corps.transform = Transform3D(B, P - B * P)
	dos = Transform3D.IDENTITY
	if porte and rato and is_instance_valid(rato): # le sac suit le buste
		var o := p3(v.d.dos); var T := rato.sk.get_bone_global_pose(2); var J := rato.J[2]; dos = rato.transform * T * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.122) - o)
	(m.corps.get_child(0) as Node3D).transform = dos
	for q: Dictionary in v.d.pieces: (m.pieces[q.n] as Node3D).transform = dos * Transform3D(Basis.IDENTITY, p3(q.p))
	if m.pieces.has("harnais"): (m.pieces.harnais as Node3D).visible = porte
	for i in 2:
		var t: Node3D = m.pieces["tuyere%d" % i]; var sg := -1.0 if i == 0 else 1.0; bra[i] = lerpf(bra[i], -0.24 - 0.08 * clampf(v.gaz - v.frein, -1.0, 1.0) + sg * v.dir * 0.07, 1.0 - exp(-dt * 9.0)) if v.joueur else 0.0; t.basis = dos.basis * Basis(Vector3.RIGHT, bra[i]) * Basis(Vector3.BACK, sg * 0.15)
		var o := clampf(gaz_ * 1.05 - 0.12, 0.0, 1.4) * float(porte); var f := fl[i]; f.visible = o > 0.03; if f.visible: var l := (0.28 + 0.52 * o) * (1.45 if v.pousse else 1.0) * (1.0 + 0.06 * sin(t_ * 70.0 + i * 2.0)); f.scale = Vector3(1.0 + 0.25 * o, l, 1.0 + 0.25 * o); f.position.y = -0.13 - l * 0.5; (f.material_override as ShaderMaterial).set_shader_parameter("force", o * (1.6 if v.pousse else 1.0))
	if au_sol: t_ += dt
var bra := [0.0, 0.0]; var Fl := 0.0; var pen_v := 0.0; var rou_v := 0.0 # braquage des tuyères ; poussée ressentie, élan du corps qui se penche
func sortie() -> String: return "" if au_sol else ("Trop haut : pose-toi pour enlever les réacteurs" if v.global_position.y - sol(v.global_position) > 0.6 else "attends")
func pret() -> bool: return au_sol and pas < 5.0
