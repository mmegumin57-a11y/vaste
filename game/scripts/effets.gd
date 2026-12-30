class_name Effets extends Node3D
## Effets de conduite : fumée de pneus, poussière, neige, embruns, écume, étincelles, flammes, traces au sol, phares.
var N := 1400
var M := 2200
var mm: MultiMesh
var mt: MultiMesh
var ip := 0
var ec: MultiMesh; var ie := 0; var NE := 420 # éclats posés au sol
var it := 0
var suivis: Array = [] # [véhicule, positions précédentes des roues, chrono]
var ph: SpotLight3D
var jeu: Node
var feu: Feu
var rng := RandomNumberGenerator.new()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; if not World.hq: N = 420; M = 700; NE = 150
	mm = _mm(N, "res://shaders/bouffee.gdshader", QuadMesh.new(), 1 << 5); var p := PlaneMesh.new(); p.size = Vector2.ONE; mt = _mm(M, "res://shaders/trace.gdshader", p, 1)
	((get_child(0) as MultiMeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("feuilles", load("res://assets/textures/flammes.png"))
	ec = _mm(NE, "res://shaders/eclat.gdshader", _tesson(), 1); feu = Feu.new(self); add_child(feu); feu.pret()
	ph = SpotLight3D.new(); ph.spot_range = 130.0; ph.spot_angle = 36.0; ph.spot_angle_attenuation = 0.9; ph.spot_attenuation = 0.42; ph.light_energy = 0.0; ph.light_color = Color(1.0, 0.95, 0.86); ph.shadow_enabled = World.hq; ph.shadow_bias = 0.06; ph.light_specular = 0.6; ph.visible = false; add_child(ph); if World.hq: ph.light_projector = _faisceau()
	if not World.hq: ph.spot_angle = 46.0; ph.spot_angle_attenuation = 5.0; ph.spot_attenuation = 0.30 # pas de projecteur sur téléphone : cône au bord fondu, incliné vers la route
func _mm(n: int, sh: String, me: Mesh, ly: int) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = me; m.instance_count = n; m.custom_aabb = AABB(Vector3(-6700, -300, -6700), Vector3(13400, 3500, 13400)); for i in n: m.set_instance_custom_data(i, Color(-999, 1, 0, 0))
	var i := MultiMeshInstance3D.new(); i.multimesh = m; var s := ShaderMaterial.new(); s.shader = load(sh); s.render_priority = 0 if ly == 1 else 1; i.material_override = s; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.layers = ly; add_child(i); return m
static func _faisceau() -> Texture2D: # deux faisceaux : longue portée au centre, nappe large devant la voiture, léger halo au-dessus de la coupure
	var n := 256; var im := Image.create_empty(n, n, true, Image.FORMAT_RGB8)
	for j in n: for i in n:
		var x := (i - 127.5) / 128.0; var y := (j - 127.5) / 128.0; var th := 0.078 + y * 0.727 # angle sous l'horizon : plus la route est loin, plus il faut de lumière
		var v := pow(0.036 / maxf(th, 0.036), 0.62) * lerpf(0.05, 1.0, smoothstep(-0.035, 0.036, th - 0.012 * clampf(-x * 2.0, 0.0, 1.0))); var l := 0.30 + 0.55 * clampf(th * 2.2, 0.0, 1.0); v *= 0.5 * exp(-pow((x - 0.08) / l, 2.0)) + 0.5 * exp(-pow((x + 0.08) / l, 2.0))
		v = clampf(v, 0.0, 1.0) * smoothstep(1.0, 0.7, Vector2(x, y).length()); im.set_pixel(i, j, Color(v, v, v))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func emettre(t: int, p: Vector3, v: Vector3, s0: float, s1: float, vie: float, c: Color, dv := 0.0, frein := 1.6) -> void: ## s0/s1 : taille au début et à la fin, dv : montée (ou gravité)
	mm.set_instance_transform(ip, Transform3D(Basis(v, Vector3(s0, s1, dv), Vector3(t, rng.randf(), frein)), p)); mm.set_instance_color(ip, c); mm.set_instance_custom_data(ip, Color(jeu.main.atmos.time, vie, 0, 0)); ip = (ip + 1) % N
func _a(k: float) -> Vector3: return Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * k
func trace(a: Vector3, b: Vector3, n: Vector3, larg: float, f: float, meuble: bool) -> void:
	var d := b - a; var l := d.length(); if l < 0.02 or l > 4.0: return
	var z := d / l; var x := z.cross(n).normalized(); mt.set_instance_transform(it, Transform3D(Basis(x * larg, n, z * (l * 1.04)), (a + b) * 0.5 + n * 0.018)); mt.set_instance_custom_data(it, Color(jeu.main.atmos.time, 45.0, f, 1.0 if meuble else 0.0)); it = (it + 1) % M
const TON := [Color(0.86, 0.87, 0.90, 0.5), Color(0.44, 0.36, 0.26, 0.45), Color(0.78, 0.64, 0.44, 0.55), Color(0.95, 0.97, 1.0, 0.7)]
func poussiere(p: Vector3, v: Vector3, n: int) -> void:
	var b := World.biome(p.x, p.z); var k := 2 if b in [2, 6] else (3 if b == 3 and p.y > 300.0 else 1); for i in n: emettre(2 if k == 3 else 1, p + _a(0.15), v + _a(0.8) + Vector3.UP * 0.6, 0.2, 1.1, 0.9, TON[k], 0.25)
func eclabousse(p: Vector3, f: float) -> void:
	if f > 0.7 and Sons.I: Sons.I.jouer("plouf", clampf(f * 0.45, 0.2, 1.0), p, clampf(1.25 - f * 0.12, 0.7, 1.2))
	for i in int(10 * f): emettre(3, p + _a(0.3 * f), _a(1.6 * f) + Vector3.UP * rng.randf_range(2.0, 5.0) * f, 0.15, 0.7 * f, 0.9, Color(0.85, 0.93, 1.0, 0.75), -4.0, 1.0)
	for i in 4: emettre(4, p, Vector3.ZERO, 0.4 * f, 2.6 * f, 2.6, Color(1, 1, 1, 0.8), 0.0, 0.0)
func etincelles(p: Vector3, v: Vector3, f: float) -> void:
	for i in int(clampf(f * 9.0, 4.0, 46.0)): emettre(5, p, v * 0.35 + _a(2.6 + f * 0.5) + Vector3.UP * 1.5, 0.012, 0.0, rng.randf_range(0.25, 0.8), Color(1.0, 0.62, 0.22), -9.0, 0.7)
	if f > 5.0: # morceaux de plastique et de verre projetés
		for i in int(clampf(f * 1.6, 6.0, 34.0) * (1.0 if World.hq else 0.5)): var g := rng.randf(); emettre(7, p + _a(0.2), v * rng.randf_range(0.3, 0.9) + _a(1.4 + f * 0.12) + Vector3.UP * rng.randf_range(0.5, 3.5), rng.randf_range(0.02, 0.065), 0.0, rng.randf_range(0.8, 1.7), Color(0.75, 0.80, 0.84) if g < 0.3 else Color(0.03, 0.03, 0.035) * (0.5 + g), -9.0, 0.35)
	if f > 3.0: for i in int(clampf(f * 0.8, 5.0, 14.0)): emettre(0, p + _a(0.2), v * 0.3 + _a(0.6), 0.3, 1.5, 1.0, Color(0.55, 0.54, 0.52, 0.35), 0.3)
func _tesson() -> ArrayMesh: ## petit morceau plat aux bords irréguliers
	var P := PackedVector3Array([Vector3(-0.9, 0, -0.5), Vector3(0.2, 0.10, -1.0), Vector3(1.0, 0, -0.1), Vector3(0.4, 0.06, 0.9), Vector3(-0.7, 0, 0.7)]); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4]); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func eclats(p: Vector3, v: Vehicule, f: float) -> void: ## verre, plastique et peinture qui restent sur la route une minute et quart
	if f < 5.0 or not v.genre in ["voiture", "quad", "moto"] or v.immerge > 0.0: return
	var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1; var W := get_world_3d().direct_space_state; var vel := v.linear_velocity; var pe := Color(v.c.c1).srgb_to_linear(); if v.m.mat: var c1: Variant = v.m.mat.get_shader_parameter("c1"); if c1 is Color: pe = (c1 as Color).srgb_to_linear()
	for i in int(clampf(f * 2.2, 9.0, 60.0) * (1.0 if World.hq else 0.45)):
		var o := p + _a(0.18); var u := vel * rng.randf() * rng.randf_range(0.05, 0.75) + _a(0.8 + f * 0.05) + Vector3.UP * rng.randf_range(0.6, 3.6); var g := 0 if i % 5 < 3 else (1 if rng.randf() < 0.6 else 2)
		var T := (u.y + sqrt(maxf(u.y * u.y + 19.62 * 0.6, 0.0))) / 9.81; var b := o + Vector3(u.x, 0, u.z) * (T + 0.16); q.from = Vector3(b.x, p.y + 1.6, b.z); q.to = Vector3(b.x, p.y - 7.0, b.z); var h := W.intersect_ray(q); if h.is_empty(): continue
		var so: float = h.position.y; if World.water_y(b.x, b.z) > so: continue
		ec.set_instance_transform(ie, Transform3D(Basis(u, Vector3([rng.randf_range(0.013, 0.034), rng.randf_range(0.03, 0.11), rng.randf_range(0.02, 0.07)][g], rng.randf_range(65.0, 85.0), so), Vector3(g, rng.randf(), rng.randf_range(-0.25, 0.25) * float(g > 0))), Vector3(o.x, maxf(o.y, so + 0.05), o.z)))
		ec.set_instance_color(ie, [Color(0.30, 0.36, 0.36), Color(0.022, 0.022, 0.024) * rng.randf_range(0.7, 2.0), pe][g]); ec.set_instance_custom_data(ie, Color(jeu.main.atmos.time, 1, 0, 0)); ie = (ie + 1) % NE
func confettis(p: Vector3, n: int) -> void:
	for i in n: emettre(7, p + _a(0.6), _a(3.5) + Vector3.UP * rng.randf_range(4.0, 11.0), rng.randf_range(0.03, 0.06), 0.0, rng.randf_range(2.5, 5.0), Color.from_hsv(rng.randf(), 0.75, 0.95), -2.6, 0.9)
func suivre(v: Vehicule) -> void:
	for q: Array in suivis: if is_instance_valid(q[0]) and q[0] == v: return
	suivis.append([v, [], 0.0]); v.choc.connect(func(f: float, p: Vector3) -> void: etincelles(p, v.linear_velocity, f); eclats(p, v, f); if Sons.I: Sons.I.choc(f, p, v))
func _physics_process(dt: float) -> void: Mes.deb(); _m_physics_process(dt); Mes.fin("effets")
func _m_physics_process(dt: float) -> void:
	for i in range(suivis.size() - 1, -1, -1):
		if is_instance_valid(suivis[i][0]): _vehicule(suivis[i], dt)
		else: suivis.remove_at(i)
func _vehicule(suivi: Array, dt: float) -> void:
	var v: Vehicule = suivi[0]
	if v.freeze: return
	var s := v.linear_velocity.length(); suivi[2] += dt; var tic: bool = suivi[2] > 0.016; if tic: suivi[2] = 0.0
	var B := v.global_basis; var vel := v.linear_velocity
	if v.genre in ["voiture", "quad", "moto"] and not v.en_vol:
		var D: Array = suivi[1]; if D.size() != v.wp.size(): D.resize(v.wp.size()); D.fill(null)
		for i in v.wp.size():
			var au: bool = v.comp[i] > 0.0; var pt := v.hit[i]; if not au: D[i] = null; continue
			var gl := 0.0; if v.glisse > 0.25: gl = v.glisse
			if v.pat[i] > 0.2: gl = maxf(gl, minf(v.pat[i], 1.0))
			if v.frein > 0.85 and s > 9.0: gl = maxf(gl, 0.35)
			var fam: int = Sols.FAMILLE[v.sty[i]]; var bou := v.sbo[i]; if v.sne[i] > 0.5: fam = 3
			var meuble := fam > 0; var fl := gl if not meuble else clampf(s * 0.05, 0.0, 0.5); if v.sans[i]: fl = 0.8
			if v.gras[i] > 0.0 and not meuble: fl = maxf(fl, 0.30 + 0.85 * v.gras[i]) # pneu passé dans l'huile : il l'étale derrière lui
			if fl > 0.24 and s > 0.8 or v.pat[i] > 0.3:
				if D[i] != null and pt.distance_to(D[i]) > 0.24: trace(D[i], pt, v.hn[i], 0.24 if v.genre == "voiture" else 0.13, clampf(fl, 0.0, 1.0) * 0.85, meuble); D[i] = pt
				elif D[i] == null: D[i] = pt
			else: D[i] = null
			if not tic: continue
			if v.sans[i] and s > 2.0 and not meuble: # le moyeu racle la route : étincelles et trait clair
				for j in 2: if rng.randf() < clampf(s * 0.05, 0.15, 0.9): emettre(5, pt + Vector3.UP * 0.03, vel * rng.randf_range(0.35, 0.8) + _a(1.1) + Vector3.UP * rng.randf_range(0.4, 2.0), 0.010, 0.0, rng.randf_range(0.2, 0.55), Color(1.0, 0.62, 0.22), -9.0, 0.7)
				if Sons.I and v == Sons.I.mv: Sons.I.frot = maxf(Sons.I.frot, 0.65)
				continue
			var r := i >= v.wp.size() / 2.0; var gue := World.water_y(pt.x, pt.z) - pt.y
			if gue > 0.04 and s > 1.5: # passage d'un gué : gerbes d'eau et sillage, pas de poussière
				if rng.randf() < clampf(0.25 + s * 0.04, 0.0, 0.95): emettre(3, Vector3(pt.x, pt.y + gue, pt.z) + _a(0.12), vel * 0.45 + B.x * (signf(v.wp[i].x) if absf(v.wp[i].x) > 0.2 else signf(rng.randf() - 0.5)) * rng.randf_range(0.4, 1.6 + s * 0.10) + Vector3.UP * rng.randf_range(1.0, 2.2 + s * 0.12), 0.18, rng.randf_range(0.7, 1.5) * clampf(s / 14.0, 0.7, 1.7), rng.randf_range(0.6, 1.1), Color(0.86, 0.93, 0.98, 0.55), -5.0, 1.2)
				if r and rng.randf() < 0.35: emettre(4, Vector3(pt.x, pt.y + gue + 0.03, pt.z), Vector3.ZERO, 0.4, 2.2, 1.8, Color(1, 1, 1, 0.55), 0.0, 0.0)
				continue
			if bou > 0.3 and s > 2.5: # terre détrempée : mottes et giclées brunes, plus de poussière
				if rng.randf() < clampf(s * 0.03 + v.pat[i] * 0.5, 0.0, 0.85) * (1.0 if r else 0.45): emettre(7, pt + B.z * 0.2 + _a(0.10) + Vector3.UP * 0.12, vel * rng.randf_range(0.25, 0.6) + B.z * v.pat[i] * 5.0 + _a(0.7) + Vector3.UP * rng.randf_range(1.2, 2.6 + s * 0.09), rng.randf_range(0.014, 0.042), 0.0, rng.randf_range(0.5, 1.0), Color(0.058, 0.039, 0.024) * rng.randf_range(0.6, 1.5), -9.0, 0.4)
				if rng.randf() < clampf(s * 0.02, 0.0, 0.5): emettre(3, pt + _a(0.08) + Vector3.UP * 0.1, vel * 0.5 + B.x * signf(v.wp[i].x + 0.01) * rng.randf_range(0.2, 1.4) + Vector3.UP * rng.randf_range(0.6, 1.6 + s * 0.05), 0.14, rng.randf_range(0.4, 0.9), rng.randf_range(0.35, 0.7), Color(0.19, 0.135, 0.09, 0.60 * bou), -3.5, 1.2)
			if v.sty[i] == Sols.PISTE and bou < 0.3 and s > 3.0 and rng.randf() < 0.10 + 0.5 * gl: emettre(7, pt + _a(0.1) + Vector3.UP * 0.05, vel * rng.randf_range(0.3, 0.7) + _a(0.9) + Vector3.UP * rng.randf_range(0.6, 2.2), rng.randf_range(0.008, 0.018), 0.0, rng.randf_range(0.4, 0.8), Color(0.15, 0.12, 0.09) * rng.randf_range(0.6, 1.2), -9.0, 0.4) # gravillons
			if v.sfl[i] > 0.5 and s > 5.0 and rng.randf() < 0.55: # flaque : gerbe sur le côté
				emettre(3, pt + _a(0.1) + Vector3.UP * 0.05, vel * 0.42 + B.x * (signf(v.wp[i].x) if absf(v.wp[i].x) > 0.2 else signf(rng.randf() - 0.5)) * rng.randf_range(0.8, 1.6 + s * 0.13) + Vector3.UP * rng.randf_range(0.8, 1.8 + s * 0.07), 0.10, rng.randf_range(0.35, 0.85) * clampf(s / 18.0, 0.7, 1.6), rng.randf_range(0.35, 0.65), Color(0.62, 0.68, 0.75, 0.15 * v.sfl[i]), -5.0, 1.2)
			if meuble and rng.randf() < clampf(s * 0.022, 0.0, 0.8) * (1.0 + gl) * (1.0 - bou) * (1.0 if v.sne[i] < 0.5 else 0.45): var c: Color = TON[fam]; emettre(2 if fam == 3 else 1, pt + _a(0.08), vel * 0.35 + _a(0.7) + Vector3.UP * 0.8, 0.18, rng.randf_range(0.8, 1.9), rng.randf_range(0.8, 1.7), Color(c, c.a * clampf(s * 0.05, 0.3, 1.0)), 0.25)
			elif not meuble and gl > 0.35 and v.humide < 0.6 and rng.randf() < gl * 0.75: emettre(0, pt + _a(0.08) + Vector3.UP * 0.1, vel * 0.22 + _a(0.6), 0.35, rng.randf_range(1.6, 3.4), rng.randf_range(1.0, 2.3), Color(0.86, 0.87, 0.90, 0.40 * gl * clampf(1.0 - v.humide * 1.5, 0.0, 1.0)), 0.45)
			if maxf(v.mouille, v.humide) > 0.25 and s > 9.0 and rng.randf() < clampf(s * 0.018, 0.0, 0.85) * (1.0 if r else 0.4) and not meuble: emettre(3, pt + B.z * 0.25 + _a(0.08) + Vector3.UP * 0.12, vel * 0.55 + Vector3.UP * rng.randf_range(0.6, 1.8 + s * 0.02) + _a(0.4), 0.12, rng.randf_range(0.7, 1.7) * clampf(s / 30.0, 0.6, 1.4), rng.randf_range(0.4, 0.8), Color(0.66, 0.72, 0.80, 0.095 * maxf(v.mouille, v.humide * 0.8)), -1.2, 1.9)
		if tic and v.racle_t > 0.0 and s > 2.5: # la caisse racle : étincelles sur le dur, terre soulevée ailleurs
			var dur: bool = Sols.FAMILLE[Sols.lire(v.racle, true, 0.0, v.sol_essai)] == 0; var k := clampf(s * 0.06, 0.2, 1.0)
			for j in 3:
				if rng.randf() > k: continue
				if dur: emettre(5, v.racle + _a(0.25) + Vector3.UP * 0.04, vel * rng.randf_range(0.3, 0.8) + _a(1.4) + Vector3.UP * rng.randf_range(0.4, 2.4), 0.010, 0.0, rng.randf_range(0.2, 0.6), Color(1.0, 0.62, 0.22), -9.0, 0.7)
				else: emettre(1, v.racle + _a(0.3), vel * 0.3 + _a(1.0) + Vector3.UP * 1.4, 0.3, rng.randf_range(1.5, 3.2), rng.randf_range(1.0, 2.0), Color(TON[1], 0.6 * k), 0.25)
			if dur and rng.randf() < 0.3 * k: emettre(0, v.racle, vel * 0.2 + _a(0.4), 0.3, 1.8, 1.2, Color(0.6, 0.6, 0.6, 0.25), 0.4)
			if Sons.I and v == Sons.I.mv: Sons.I.frot = maxf(Sons.I.frot, 0.8 * k)
		if tic and v.immerge > 0.05 and v.immerge < 0.95 and s > 1.0: emettre(4, Vector3(v.global_position.x, World.vague(v.global_position.x, v.global_position.z) + 0.05, v.global_position.z), Vector3.ZERO, 0.8, 3.0, 2.0, Color(1, 1, 1, 0.7), 0.0, 0.0)
	elif v.genre in ["bateau", "aeroglisseur"] or (v.genre == "avion" and not v.flott.is_empty()):
		if tic and v.immerge > 0.05 and s > 2.0:
			var L: float = v.d.l; var W: float = v.d.la; var q := v.global_position; var k := clampf(s / 22.0, 0.15, 1.2); var ar := q + B.z * L * 0.46; ar.y = World.vague(ar.x, ar.z) + 0.06; emettre(4, ar + B.x * rng.randf_range(-0.3, 0.3) * W, Vector3.ZERO, 0.5 * W * 0.4, W * (0.9 + k), 3.6, Color(1, 1, 1, 0.85), 0.0, 0.0)
			for sg: float in [-1.0, 1.0]:
				var fl := q - B.z * L * (0.10 if s > 10.0 else 0.30) + B.x * sg * W * 0.42; fl.y = World.vague(fl.x, fl.z) + 0.06; emettre(4, fl, B.x * sg * (1.2 + s * 0.10), 0.35, 1.5 * k + 0.6, 2.6, Color(1, 1, 1, 0.7), 0.0, 0.5)
				if s > 6.0 and rng.randf() < 0.8 * k: emettre(3, fl + Vector3.UP * 0.1, vel * 0.55 + B.x * sg * rng.randf_range(1.5, 4.5) * k + Vector3.UP * rng.randf_range(1.0, 3.2) * k, 0.16, rng.randf_range(0.6, 1.5), rng.randf_range(0.5, 1.0), Color(0.88, 0.95, 1.0, 0.55), -4.5, 0.9)
			if v.c.son in ["jetski", "offshore"] and v.gaz > 0.4: emettre(3, ar + Vector3.UP * 0.2, vel * 0.3 + B.z * 4.0 + Vector3.UP * rng.randf_range(3.0, 6.5), 0.2, 1.3, 1.0, Color(0.9, 0.96, 1.0, 0.6), -5.5, 0.6)
	else:
		if tic and v.genre == "avion" and v.joueur and v.charge_g > 2.5 and s > 35.0: for sg: float in [-1.0, 1.0]: emettre(0, v.global_transform * Vector3(sg * float(v.d.la) * 0.49, float(v.d.h) * 0.45, 0.5), vel * 0.02, 0.10, 0.45, 1.3, Color(0.95, 0.97, 1.0, 0.55 * clampf((v.charge_g - 2.5) * 0.7, 0.0, 1.0)), 0.0, 1.0)
		if tic: # souffle au ras du sol
			var q := v.global_position; var so := maxf(World.height(q.x, q.z), World.water_y(q.x, q.z)); var h := q.y - so; var ea := World.water_y(q.x, q.z) > World.height(q.x, q.z); var toit := false
			if v.genre == "helico" and v.ava and h > 4.0 and v.spool > 0.35: var hs := v.ava.sol_sous(q); if hs < h - 1.5: h = hs; so = q.y - hs; ea = false; toit = true # au-dessus d'un toit
			if h < 16.0 and v.spool > 0.35 and v.genre in ["helico", "motovolante", "voiture", "moto", "jetpack"]:
				var a := rng.randf() * TAU; var dr := Vector3(cos(a), 0, sin(a)); var c: Color = Color(0.86, 0.93, 1.0, 0.45) if ea else Color(0.55, 0.54, 0.52, 0.30) if toit else TON[2 if World.biome(q.x, q.z) in [2, 6] else (3 if World.biome(q.x, q.z) == 3 else 1)]; emettre(3 if ea else 1, Vector3(q.x, so + 0.15, q.z) + dr * rng.randf_range(0.8, 3.5), dr * rng.randf_range(4.0, 9.0) + vel * 0.3, 0.4, 2.2, 1.0, Color(c, c.a * clampf(1.0 - h / 16.0, 0.0, 1.0) * 0.8), 0.2, 1.2)
				if ea and h < 6.0: emettre(4, Vector3(q.x, World.vague(q.x, q.z) + 0.05, q.z) + dr * 1.5, dr * 2.5, 0.6, 2.6, 1.6, Color(1, 1, 1, 0.5), 0.0, 1.0)
	if tic and v.pousse:
		var T: Array = v.d.get("tuyeres", [[-0.35, v.d.h * 0.30, v.d.l * 0.5], [0.35, v.d.h * 0.30, v.d.l * 0.5]]) if v.genre != "bateau" else []
		for a: Array in T: emettre(6, v.global_transform * Vector3(a[0], a[1], a[2]), vel + B.z * 7.0 + _a(0.25), 0.13, 0.30, 0.10, Color(0.35, 0.55, 1.0, 0.9), 0.0, 1.0)
	if tic and (v.degats > 0.35 or v.fuite > 0.0 or v.brule > 0.0) and v.genre == "voiture" and v.eng == null: feu.maj(v, s, vel)
	elif tic and v.degats > 0.55 and v.moteur_on and rng.randf() < v.degats * 0.35: emettre(0, v.global_transform * Vector3(0, v.d.h * 0.7, -v.d.l * 0.36), vel * 0.7 + Vector3.UP * 1.2 + _a(0.3), 0.14, 1.3, 1.5, Color(0.13, 0.13, 0.13, 0.34 * v.degats), 1.3)
	elif feu.suivi.has(v) and float(feu.suivi[v].b) > 0.0: feu.maj(v, s, vel) # réparée : la peinture revient
func torche(q: Vector3, vise: Vector3, on: bool, dt: float) -> void: ## lampe du plongeur, dans le sens du regard
	ph.light_energy = lerpf(ph.light_energy, 46.0 * (1.0 if World.hq else 0.14) if on else 0.0, 1.0 - exp(-dt * 8.0)); ph.visible = ph.light_energy > 0.05
	if ph.visible: ph.global_transform = Transform3D(Basis.looking_at(vise, Vector3.UP if absf(vise.y) < 0.95 else Vector3.RIGHT), q)
func _gens(p: Vector3, d: Vector3, e: float) -> void: ## les passants tout près des phares ne deviennent pas des silhouettes blanches
	if jeu.foule: for m: ShaderMaterial in jeu.foule.mats: m.set_shader_parameter("ph_pos", p); m.set_shader_parameter("ph_dir", d); m.set_shader_parameter("ph_e", e)
func phares(v: Vehicule, nuit: float, dt: float) -> void: ## éclaire devant le véhicule du joueur
	var on: bool = is_instance_valid(v) and v.moteur_on and v.m.feu > 0.1; ph.light_energy = lerpf(ph.light_energy, (14.0 + 96.0 * nuit) * (1.0 if World.hq else 0.14) * (1.0 - 0.46 * (v.m.casse.x + v.m.casse.y)) if on else 0.0, 1.0 - exp(-dt * 10.0)); ph.visible = ph.light_energy > 0.05 and is_instance_valid(v); if not ph.visible: jeu.main.meteo.phare(Vector3.ZERO, Vector3.FORWARD, 0.0); _gens(Vector3.ZERO, Vector3.FORWARD, 0.0); return
	ph.light_color = Color(1.0, 0.95, 0.86) * v.m.phare
	ph.light_volumetric_fog_energy = lerpf(1.0, 0.16, clampf(jeu.main.atmos.rain * 2.0, 0.0, 1.0)) # sous la pluie, le faisceau blanchissait tout le paysage
	var X := v.get_global_transform_interpolated(); ph.global_transform = Transform3D(X.basis.orthonormalized() * Basis(Vector3.RIGHT, -0.078 if World.hq else -0.200), X * Vector3(0, maxf(v.d.h * 0.55, 0.62) + (1.25 if World.hq else 0.75), -v.d.l * 0.5 - 0.15 if v.genre != "avion" else -v.d.l * 0.45)); jeu.main.meteo.phare(ph.global_position, -X.basis.z.normalized(), 6.0 * ph.light_energy / (110.0 if World.hq else 15.4)); _gens(ph.global_position, -X.basis.z.normalized(), ph.light_energy / (110.0 if World.hq else 15.4))
