class_name Soucoupe extends Engin
## Soucoupe : elle glisse dans toutes les directions sans tourner, monte tout droit, et suit le regard. La touche F allume le rayon, qui soulève la voiture placée dessous.
var haut := 0.0; var pen := Vector2.ZERO; var t_ := 0.0; var pied := 1.0; var tourne := 0.0; var a_l := Vector3.ZERO; var rayon_on := false; var charge: Vehicule = null; var prise := 0.0; var cone: MeshInstance3D; var lum: SpotLight3D; var fr := 0.0; var long := 6.0; var pose := false; var mc := 0.0
func monter() -> void:
	v.center_of_mass = Vector3(0, 1.25, 0); var P := PackedVector3Array(); for i in 16: var a := TAU * i / 16.0; for q: Vector2 in [Vector2(2.62, 1.24), Vector2(1.5, 0.80), Vector2(1.35, 1.66)]: P.append(Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
	var c := ConvexPolygonShape3D.new(); c.points = P; var n := CollisionShape3D.new(); n.shape = c; v.add_child(n); var d := SphereShape3D.new(); d.radius = 0.95; var n2 := CollisionShape3D.new(); n2.shape = d; n2.position = Vector3(0, 1.55, 0); v.add_child(n2); v.axis_lock_angular_x = true; v.axis_lock_angular_z = true
	cone = MeshInstance3D.new(); var me := CylinderMesh.new(); me.top_radius = 0.17; me.bottom_radius = 1.0; me.height = 1.0; me.radial_segments = 40; me.rings = 1; me.cap_top = false; me.cap_bottom = false; cone.mesh = me; var m := ShaderMaterial.new(); m.shader = load("res://shaders/rayon_ovni.gdshader"); m.render_priority = 2; cone.material_override = m; cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cone.visible = false; v.m.corps.add_child(cone)
	lum = SpotLight3D.new(); lum.light_color = Color(0.55, 0.92, 1.0); lum.spot_range = 34.0; lum.spot_angle = 24.0; lum.spot_attenuation = 0.5; lum.light_energy = 0.0; lum.shadow_enabled = false; lum.rotation.x = -PI * 0.5; lum.position = Vector3(0, 0.5, 0); lum.visible = false; v.m.corps.add_child(lum)
func place() -> void: haut = 0.0; _lacher(); pose = false
func phys(dt: float) -> void:
	var g := v.global_position; var vel := v.linear_velocity; var hv := Vector3(vel.x, 0, vel.z); var on := v.joueur and v.moteur_on; var m := v.mass + 0.0; t_ += dt; v.immerge = 0.0; v.derive = 0.0
	var y0 := maxf(sol(g, 2.0, 60.0), World.vague(g.x, g.z) if World.water_y(g.x, g.z) > World.height(g.x, g.z) else -999.0); var ht := g.y - y0; v.au_sol = 0
	if not on:
		_lacher(); rayon_on = false; pied = move_toward(pied, 1.0, dt * 1.2); v.spool = move_toward(v.spool, 0.12 if ht < 0.1 else 0.4, dt); v.regime = v.spool; v.apply_central_force(m * (Vector3.UP * (9.81 + clampf((clampf(-ht * 1.6, -5.0, 6.0) - vel.y) * 7.0, -20.0, 30.0)) - hv * 3.0)); v._couple(Vector3.UP, -v.angular_velocity.y * 6.0); pose = ht < 0.12; v.au_sol = 2 if pose else 0; a_l = a_l.lerp(Vector3.ZERO, 1.0 - exp(-dt * 4.0)); return
	pose = false; var vm := v.vtop * v.facteur; if v.turbo and v.nitro > 0.02: v.pousse = true; v.nitro = maxf(v.nitro - dt * 0.16, 0.0); vm *= 1.5
	var b := Basis(Vector3.UP, v.vise); var c := (b * Vector3(v.dir, 0, v.frein - v.gaz)).limit_length(1.0); var ac := (c * vm - hv) * (1.5 if c.length() > 0.05 else 1.1); ac = ac.limit_length(24.0 if not v.pousse else 48.0) # même poussée dans tous les sens
	var vy := v.monte * (26.0 if not v.pousse else 40.0); var dv := g + hv * 0.7; var ys := maxf(World.height(dv.x, dv.z), World.water_y(dv.x, dv.z)); if v.monte < 0.0: vy = maxf(vy, -(0.6 + maxf(ht - 1.0, 0.0) * 1.6))
	if absf(v.monte) > 0.05 or haut == 0.0: haut = g.y
	elif absf(vel.y) > 3.0: haut = g.y + vel.y * 0.15
	var calme := v.dir == 0.0 and v.gaz < 0.05 and v.frein < 0.05 and v.monte < 0.05 and hv.length() < 2.5 and ht < 1.6 and charge == null and World.water_y(g.x, g.z) < y0 # tout près du sol et sans commande : les pieds sortent et il se pose
	pose = calme and ht < 0.12; v.au_sol = 2 if pose else 0
	if calme: haut = y0; pied = move_toward(pied, 1.0, dt * 1.6)
	var bas := maxf(y0, ys if hv.length() > 5.0 else y0) + (0.0 if calme else 1.0) + (3.6 if charge else 0.0); haut = maxf(haut, bas); if absf(v.monte) < 0.05 or g.y < bas: vy = maxf(vy, clampf((haut + 0.10 * sin(t_ * 1.3) * float(not calme) - g.y) * 3.0, -8.0, 26.0))
	v.apply_central_force(m * (ac + Vector3.UP * (9.81 + clampf((vy - vel.y) * 5.0, -26.0, 38.0)))); v._couple(Vector3.UP, wrapf(v.vise - v.global_rotation.y, -PI, PI) * 60.0 - v.angular_velocity.y * 14.0); a_l = a_l.lerp(v.global_basis.transposed() * (ac + hv * 0.10), 1.0 - exp(-dt * 6.0))
	v.vit = hv.length(); v.spool = clampf(0.35 + ac.length() / 40.0 + absf(vy) / 60.0, 0.0, 1.0); v.regime = lerpf(v.regime, clampf(0.25 + v.vit / v.vtop * 0.5 + ac.length() / 80.0 + absf(vel.y) / 80.0, 0.0, 1.0), 1.0 - exp(-dt * 5.0)); if absf(v.monte) > 0.05 or v.vit > 2.0: pied = move_toward(pied, 0.0, dt * 1.4)
	_rayon(dt, y0)
func action() -> void:
	rayon_on = not rayon_on; if not rayon_on: _lacher()
	son("rayon" if rayon_on else "decharge", 0.7 if rayon_on else 0.4, v.global_position, 1.0 if rayon_on else 0.7)
func invite() -> String: return "Éteindre le rayon" if rayon_on else ("Rayon" if v.global_position.y - World.height(v.global_position.x, v.global_position.z) > 3.5 else "")
func _lacher() -> void:
	if charge and is_instance_valid(charge): charge.set_meta("porte", false); charge.angular_velocity *= 0.3
	charge = null; prise = 0.0
func _rayon(dt: float, y0: float) -> void:
	fr = move_toward(fr, 1.0 if rayon_on else 0.0, dt * 3.0); long = lerpf(long, clampf(v.global_position.y + 0.7 - (y0 if charge == null else minf(y0, charge.global_position.y)), 1.0, 40.0), 1.0 - exp(-dt * 10.0)); if not rayon_on: return
	var g := v.global_position
	if charge == null: # la voiture la plus proche de l'axe
		var L: Array = jeu.trafic.vehicules() if jeu and jeu.trafic else []; if jeu and is_instance_valid(jeu.mien) and jeu.mien != v: L.append(jeu.mien)
		var bd := 1.0; var b: Vehicule = null
		for o: Variant in L:
			if not is_instance_valid(o) or o == v or not (o as Vehicule).genre in ["voiture", "moto", "quad"]: continue
			var e: Vector3 = o.global_position - g; if e.y > -1.0 or e.y < -34.0: continue
			var d := Vector2(e.x, e.z).length() / (2.0 + 0.17 * -e.y); if d < bd: bd = d; b = o
		if b == null: return
		charge = b; prise = 0.0; mc = b.global_rotation.y; b.set_meta("porte", true); if b.has_meta("auto"): var a: Variant = b.get_meta("auto"); if a and not a.phys: jeu.trafic._liberer(a)
		b.freeze = false; son("rayon", 0.5, b.global_position, 0.7)
	if not is_instance_valid(charge): charge = null; return
	var o := charge; if o.has_meta("auto"): var a: Variant = o.get_meta("auto"); if a and a.veh == o: a.acc = 6.0; a.bloc = 0.0
	prise = minf(prise + dt * 0.75, 1.0); var but := g + Vector3.DOWN * (1.5 + float(o.d.h)); var e := but - o.global_position; if e.length() > 46.0: _lacher(); return
	var vd := e * 2.6; vd.y = clampf(vd.y, -20.0, 9.0 + maxf(v.linear_velocity.y, 0.0)); var ac := (v.linear_velocity * Vector3(1, 0.9, 1) + vd - o.linear_velocity) * 5.0; o.apply_central_force(o.mass * (Vector3.UP * 9.81 * minf(prise * 2.0, 1.0) + ac.limit_length(34.0) * smoothstep(0.0, 0.6, prise)))
	var up := o.global_basis.y; var ax := up.cross((Vector3.UP + Vector3(sin(t_ * 1.1), 0, cos(t_ * 0.9)) * 0.10).normalized()); o._couple(ax.normalized() if ax.length() > 1e-3 else Vector3.UP, ax.length() * 9.0 * prise); o._couple(Vector3.UP, (0.55 - o.angular_velocity.y) * 2.0 * prise); o._couple(o.global_basis.x, -o.angular_velocity.dot(o.global_basis.x) * 3.0 * prise); o._couple(o.global_basis.z, -o.angular_velocity.dot(o.global_basis.z) * 3.0 * prise)
	var fx := effets(); if fx and World.hq and randf() < 0.5: fx.emettre(1, Vector3(g.x, y0 + 0.1, g.z) + fx._a(1.2) * Vector3(1, 0, 1), Vector3.UP * 3.0, 0.05, 0.10, 1.6, Color(0.75, 0.92, 1.0, 0.5), 1.2, 0.3)
func image(dt: float) -> void:
	var m := v.m; var k := 1.0 - exp(-dt * 7.0); pen = pen.lerp(Vector2(clampf(a_l.z * 0.016, -0.42, 0.42), clampf(-a_l.x * 0.016, -0.42, 0.42)) + Vector2(sin(t_ * 1.7), cos(t_ * 1.3)) * 0.012 * (1.0 - pied), k); var P := Vector3(0, 1.2, 0); var B := Basis(Vector3.RIGHT, pen.x) * Basis(Vector3.BACK, pen.y); m.corps.transform = Transform3D(B, P - B * P)
	tourne = fmod(tourne + dt * (0.15 + 2.6 * v.regime) * float(v.moteur_on and v.joueur), TAU); (m.pieces.anneau as Node3D).rotation.y = tourne
	for i in 3: var q: Node3D = m.pieces["patte%d" % i]; q.scale.y = lerpf(0.10, 1.0, pied); q.visible = pied > 0.02
	cone.visible = fr > 0.01; lum.visible = fr > 0.01
	if cone.visible: var I := B.inverse(); var R := 0.7 + long * 0.17; cone.transform = Transform3D(I * Basis.from_scale(Vector3(R, long, R)), I * Vector3(0, -long * 0.5, 0) + Vector3(0, 0.82, 0)); (cone.material_override as ShaderMaterial).set_shader_parameter("force", fr); (cone.material_override as ShaderMaterial).set_shader_parameter("haut", long); lum.light_energy = fr * (26.0 if World.hq else 5.0); lum.transform = Transform3D(I * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.55, 0))
func asseoir(c: Perso) -> void: super(c)
func sortie() -> String: return "" if pret() else ("Trop haut : pose-toi pour descendre" if v.global_position.y - sol(v.global_position, 2.0) > 4.5 else ("" if v.linear_velocity.length() < 3.0 else "attends"))
func pret() -> bool: return pose
