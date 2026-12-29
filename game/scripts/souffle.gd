class_name Souffle extends Node3D
## Ce que le vent emporte : neige soufflée sur les crêtes, sable au sommet des dunes, fumée des cheminées proches. Quelques émetteurs seulement, déplacés autour de la caméra.
const N_CRETES := 7 ; const N_FEUX := 9 # sur téléphone : 3 et 3
var at: Atmos
var feux: Array = [] # cheminées [x, y, z, force], écrites par tools/world/v3/rues.mjs
var cr: Array = [] # [émetteur, temps restant, région]
var fu: Array = [] # [émetteur, cheminée]
var t0 := 0.0; var tc := 0.0
var rd := RandomNumberGenerator.new()
func _init(a: Atmos, f: Array) -> void: at = a; feux = f; rd.seed = 77; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _ready() -> void:
	for i in N_CRETES if World.hq else 3: cr.append([_nappe(), 0.0, -1])
	if not feux.is_empty(): for i in N_FEUX if World.hq else 3: fu.append([_volute(), -1])
func _base(n: int, vie: float, taille: float) -> Array: # émetteur prêt à régler : [nœud, matière des particules]
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = vie; g.emitting = false; g.local_coords = false; g.fixed_fps = 0; g.interpolate = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); pm.angle_min = -180.0; pm.angle_max = 180.0; pm.angular_velocity_min = -12.0; pm.angular_velocity_max = 12.0; pm.scale_min = 0.7; pm.scale_max = 1.35
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.3)); cv.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = cv; pm.scale_curve = ct; var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(0.18, Color(1, 1, 1, 1)); gr.add_point(0.55, Color(1, 1, 1, 0.55)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2.ONE * taille; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if World.hq else BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = Vivant._bouffee(); m.disable_receive_shadows = true; m.proximity_fade_enabled = World.hq; m.proximity_fade_distance = 2.5; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 2.0; m.distance_fade_max_distance = 9.0; q.material = m; g.draw_pass_1 = q; add_child(g); return [g, pm]
func _nappe() -> GPUParticles3D:
	var b := _base(46 if World.hq else 16, 3.4, 9.0); var pm: ParticleProcessMaterial = b[1]; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(15.0, 0.4, 1.5); pm.spread = 9.0; pm.flatness = 0.7; b[0].visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120)); return b[0]
func _volute() -> GPUParticles3D:
	var b := _base(20 if World.hq else 9, 7.0, 3.6); var pm: ParticleProcessMaterial = b[1]; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.25; pm.direction = Vector3.UP; pm.spread = 8.0; pm.initial_velocity_min = 1.3; pm.initial_velocity_max = 2.0; b[0].visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 30, 40)); return b[0]
func maj(dt: float, c: Vector3) -> void:
	if at.under > 0.5 or World.sous > 0.5: visible = false; return
	visible = true; var w := Vector3(at.wdir.x, 0, at.wdir.y).normalized(); var lum := clampf(0.10 + smoothstep(-0.1, 0.25, at.sd.y), 0.1, 1.0) if not World.hq else 1.0
	t0 -= dt
	for q: Array in cr:
		q[1] -= dt; var g: GPUParticles3D = q[0]
		if q[1] > 0.0 and g.position.distance_squared_to(c) < 360000.0: continue
		g.emitting = false; if t0 > 0.0: continue
		for k in 10: # une crête : le sol monte face au vent puis tombe derrière
			var a := rd.randf() * TAU; var d := 25.0 + 420.0 * rd.randf() ** 1.4; var x := c.x + cos(a) * d; var z := c.z + sin(a) * d; var b := World.biome(x, z); if b != 2 and b != 3: continue
			var h := World.height(x, z); if h < 8.0 or h - World.height(x + w.x * 13.0, z + w.z * 13.0) < 3.2 or h - World.height(x - w.x * 9.0, z - w.z * 9.0) < -0.8: continue
			var pm: ParticleProcessMaterial = g.process_material; var f := 1.0 + at.rain + at.storm; pm.direction = (w + Vector3.UP * 0.12).normalized(); pm.initial_velocity_min = 6.0 * f; pm.initial_velocity_max = 11.0 * f; pm.gravity = w * 1.5 + Vector3.DOWN * 1.1; pm.color = Color(0.96, 0.98, 1.0, 0.30) * Color(lum, lum, lum, 1.0) if b == 3 else Color(0.86, 0.66, 0.44, 0.24) * Color(lum, lum, lum, 1.0)
			g.global_transform = Transform3D(Basis(w.cross(Vector3.UP), Vector3.UP, -w), Vector3(x, h + 0.5, z)); g.restart(); g.emitting = true; q[1] = rd.randf_range(7.0, 16.0); q[2] = b; break
	if t0 <= 0.0: t0 = 0.35
	tc -= dt; if tc > 0.0 or fu.is_empty(): return
	tc = 0.8; var L := [] # les cheminées les plus proches fument
	for i in feux.size(): var p: Array = feux[i]; var d := Vector2(p[0] - c.x, p[2] - c.z).length_squared(); if d < 62500.0: L.append([d, i])
	L.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var garde := {}
	for i in mini(L.size(), fu.size()): garde[L[i][1]] = true
	for q: Array in fu:
		if garde.has(q[1]): garde.erase(q[1])
		else: q[1] = -1
	for q: Array in fu:
		var g: GPUParticles3D = q[0]; if q[1] >= 0: continue
		if garde.is_empty(): g.emitting = false; continue
		var i: int = garde.keys()[0]; garde.erase(i); q[1] = i; var p: Array = feux[i]; var pm: ParticleProcessMaterial = g.process_material; pm.gravity = w * 0.55; pm.color = Color(0.80, 0.81, 0.84, 0.30 * clampf(float(p[3]), 0.4, 1.2)) * Color(lum, lum, lum, 1.0); g.position = Vector3(p[0], p[1], p[2]); g.restart(); g.emitting = true
