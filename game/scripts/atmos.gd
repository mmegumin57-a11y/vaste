class_name Atmos extends Node3D
## Ciel, soleil, brouillard, météo et cycle jour/nuit.
var tod := 10.5
var speed := 24.0 / 1500.0 # heures de jeu par seconde
var cover := 0.40
var rain := 0.0
var haze := 1.0
var storm := 0.0
var fogk := 1.0
var sun: DirectionalLight3D
var env: Environment
var we: WorldEnvironment
var mat: ShaderMaterial
var sd := Vector3.UP
var hiver := 0.0 # neige d'hiver (meteo.gd) : aurores partout
var nightf := 0.0
var wofs := Vector2(1200, 700)
var time := 0.0
var nuit_mer := Vector3.ZERO
var am_fond := Vector3.ZERO # lueur du grand fond (téléphone)
var large := 0.0 # 1 : eau claire du large (voir Abysse)
var under := 0.0 # 1 : caméra sous la surface (voir Fond)
var niveau := 0.0
var ciel_amb := Vector3.ZERO; var expo := 1.0; var oeil := 1.0; var _cano := PackedByteArray(); var _oeil_p := Vector3.INF
var froid := 0.0
var flash := 0.0
var wdir := Vector2(0.83, 0.55)

func _ready() -> void:
	if World.hq: sol2 = DirectionalLight3D.new(); sol2.shadow_enabled = false; sol2.layers = 1 << 19; sol2.light_angular_distance = 0.0; sol2.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(sol2)
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; if World.hq: sun.layers = 1 << 18
	sun.light_angular_distance = 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if World.hq else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 3200.0 if World.hq else 170.0
	sun.directional_shadow_split_1 = 0.011; sun.directional_shadow_split_2 = 0.045; sun.directional_shadow_split_3 = 0.20
	if not World.hq: sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_blend_splits = true; sun.directional_shadow_fade_start = 0.92; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.4; sun.shadow_blur = 0.9; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/sky.gdshader")
	if true:
		var raw := Donnees.lire("res://assets/world/cloud3d.bin"); var im: Array[Image] = []; var n := 128
		for k in n: im.append(Image.create_from_data(n, n, false, Image.FORMAT_RG8, raw.slice(k * n * n * 2, (k + 1) * n * n * 2)))
		var t3 := ImageTexture3D.new(); t3.create(Image.FORMAT_RG8, n, n, n, false, im); mat.set_shader_parameter("noise3", t3)
	var sky := Sky.new(); sky.sky_material = mat; sky.radiance_size = Sky.RADIANCE_SIZE_256 if World.hq else Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_REALTIME if World.hq else Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if World.hq else Environment.TONE_MAPPER_LINEAR; # téléphone : la courbe est dans la table de couleurs (cinema.gd)
	env.tonemap_agx_contrast = 1.20; env.tonemap_agx_white = 14.0
	env.fog_enabled = true; env.fog_aerial_perspective = 0.0; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.06
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_strength = 1.0; env.glow_bloom = 0.02; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN; env.glow_hdr_threshold = 1.1 if World.hq else 1.1 / PLAGE; env.glow_hdr_scale = 2.0 if World.hq else 2.0 / PLAGE
	if World.hq:
		env.ssao_enabled = true; env.ssao_radius = 1.6; env.ssao_intensity = 2.2; env.ssao_power = 1.6; env.ssao_light_affect = 0.12
		env.ssil_enabled = true; env.ssil_radius = 4.0; env.ssil_intensity = 0.8
		env.volumetric_fog_enabled = true; env.volumetric_fog_length = 260.0; env.volumetric_fog_density = 0.0006; env.volumetric_fog_anisotropy = 0.72; env.volumetric_fog_ambient_inject = 0.0; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_detail_spread = 2.0
	we = WorldEnvironment.new(); we.environment = env; add_child(we); apply(Vector3(0, 100, 0))
	voute = Voute.new(); voute.at = self; add_child(voute)

static func _od(d: Vector3) -> Vector3:
	var o := Vector3(0, 6371200.0, 0); var b := o.dot(d); var c := o.length_squared() - 6461e3 * 6461e3; var t := -b + sqrt(maxf(b * b - c, 0.0)); var p := 0.0; var s := Vector3.ZERO
	for i in range(1, 17):
		var e := t * pow(i / 16.0, 2.0); var h := maxf((o + d * (p + e) * 0.5).length() - 6371e3, 0.0); s += Vector3(exp(-h / 8000.0), exp(-h / 1200.0), maxf(0.0, 1.0 - absf(h - 25000.0) / 15000.0)) * (e - p); p = e
	return s
static func _ex3(v: Vector3) -> Vector3: return Vector3(exp(v.x), exp(v.y), exp(v.z))
static func _tr(s: Vector3, hz: float) -> Vector3: return Vector3(exp(-(5.802e-6 * s.x + 4.4e-6 * hz * s.y + 0.65e-6 * s.z)), exp(-(13.558e-6 * s.x + 4.4e-6 * hz * s.y + 1.881e-6 * s.z)), exp(-(33.1e-6 * s.x + 4.4e-6 * hz * s.y + 0.085e-6 * s.z)))
static func _od2(o: Vector3, d: Vector3, n: int) -> Vector3:
	var b := o.dot(d); var t := -b + sqrt(maxf(b * b - o.length_squared() + 6461e3 * 6461e3, 0.0)); var p := 0.0; var s := Vector3.ZERO
	for i in range(1, n + 1):
		var e := t * pow(float(i) / n, 2.0); var h := maxf((o + d * (p + e) * 0.5).length() - 6371e3, 0.0); s += Vector3(exp(-h / 8000.0), exp(-h / 1200.0), maxf(0.0, 1.0 - absf(h - 25000.0) / 15000.0)) * (e - p); p = e
	return s
static func horizon(d: Vector3, s0: Vector3, hz: float, ch: float) -> Vector3: ## même calcul que le ciel, pour un seul regard
	var o := Vector3(0, 6371e3 + maxf(ch, 2.0), 0); var b := o.dot(d); var L := -b + sqrt(maxf(b * b - o.length_squared() + 6461e3 * 6461e3, 0.0)); var p := 0.0; var m := d.dot(s0); var c := Vector3.ZERO; var s := Vector3.ZERO; var sh := smoothstep(-0.16, 0.04, s0.y); var pr := 0.0596831 * (1.0 + m * m)
	var g := func(q: float) -> float: var k := 1.0 + q * q - 2.0 * q * m; return 0.0795775 * (1.0 - q * q) / (k * sqrt(k))
	var pm: float = g.call(0.76) * 0.8 + g.call(-0.1) * 0.2; var BR := Vector3(5.802e-6, 13.558e-6, 33.1e-6)
	for i in range(1, 11):
		var e := L * pow(i / 10.0, 2.0); var P := o + d * (p + e) * 0.5; var dt := e - p; p = e; var h := maxf(P.length() - 6371e3, 0.0); var r := exp(-h / 8000.0) * dt; var mi := exp(-h / 1200.0) * dt; s += Vector3(r, mi, maxf(0.0, 1.0 - absf(h - 25000.0) / 15000.0) * dt); var u := P.dot(s0); var Tv := _tr(s, hz)
		if not (u < 0.0 and (P - u * s0).length() < 6371e3):
			var Ts := _tr(_od2(P, s0, 5), hz); var M := Vector3.ONE * 4.0e-6 * hz * mi; c += Tv * Ts * (BR * r * pr + M * pm); c += Tv * (BR * r + M) * Vector3(sqrt(Ts.x), sqrt(Ts.y), sqrt(Ts.z)) * 0.052 * sh
		else: c += Tv * BR * r * 0.0035 * sh * Vector3(0.5, 0.62, 1.0)
	return c * 3.4 * PI
var _h: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _hi := 0
var _ht := -99.0
var hor := Vector3.ONE
var teinte := Vector3.ONE # couleur de brume du biome
var teintek := 0.0
var val := 0.0 # lumière bleue du Val des Pétales (meteo.gd)
var hum := 0.0 # humidité du sol : monte avec la pluie, sèche lentement
func _horizons(cp: Vector3, hz: float) -> void: # vers le soleil, de côté, à l'opposé
	var a := atan2(sd.z, sd.x); var tout := absf(tod - _ht) > 0.05 or _h[1] == Vector3.ZERO; _hi = (_hi + 1) % 12
	for k in 3:
		if tout or _hi == k * 4: var b := a + [0.0, PI * 0.5, PI][k] as float; _h[k] = horizon(Vector3(cos(b), 0.022, sin(b)).normalized(), sd, hz, cp.y)
	if tout or _hi == 0: _ht = tod
static func sun_vec(h: float) -> Vector3:
	var a := (h - 12.0) / 12.0 * PI; var la := deg_to_rad(38.0); var de := deg_to_rad(9.0); return Vector3(-sin(a) * cos(de), sin(la) * sin(de) + cos(la) * cos(de) * cos(a), cos(de) * sin(la) * cos(a) - sin(de) * cos(la)).normalized()

func apply(cp: Vector3) -> void:
	sd = sun_vec(tod); var md := (-sd + Vector3(0.25, 0.30, 0.15)).normalized(); nightf = smoothstep(0.02, -0.16, sd.y); var hz := haze + rain * 3.0
	var s := _od(Vector3(sd.x, maxf(sd.y, -0.012), sd.z).normalized()); var tr := Vector3(exp(-(5.802e-6 * s.x + 4.4e-6 * hz * s.y + 0.65e-6 * s.z)), exp(-(13.558e-6 * s.x + 4.4e-6 * hz * s.y + 1.881e-6 * s.z)), exp(-(33.1e-6 * s.x + 4.4e-6 * hz * s.y + 0.085e-6 * s.z)))
	var day := smoothstep(-0.02, 0.035, sd.y); var ov := smoothstep(0.62, 0.95, cover); var e := 3.4 * (1.0 - 0.93 * ov); var lc := tr * e * day; var moon := nightf * (1.0 - 0.8 * ov)
	var use_sun := sd.y > -0.03; var ld := sd if use_sun else md; var col := lc if use_sun else Vector3(0.52, 0.68, 1.0) * 0.17 * moon * smoothstep(-0.03, -0.12, sd.y)
	if val > 0.0: var lv := col.dot(Vector3(0.25, 0.60, 0.15)); col = col.lerp(Vector3(0.74, 0.94, 1.16) * lv * lerpf(0.42, 1.0, nightf), val); lc = lc.lerp(Vector3(0.74, 0.94, 1.16) * lc.dot(Vector3(0.25, 0.60, 0.15)) * 0.42, val)
	var m := maxf(maxf(col.x, col.y), maxf(col.z, 1e-5)); sun.light_color = Color(col.x / m, col.y / m, col.z / m).linear_to_srgb(); sun.light_energy = m; sun.visible = m > 0.002
	if absf(ld.y) < 0.999: sun.look_at_from_position(Vector3.ZERO, -ld, Vector3.UP)
	if sol2: sol2.light_color = sun.light_color; sol2.light_energy = sun.light_energy * 0.72; sol2.visible = sun.visible; sol2.basis = sun.basis
	var amb := Vector3(0.30, 0.42, 0.66).lerp(Vector3(0.44, 0.50, 0.58), ov) * (0.10 + 0.72 * smoothstep(-0.10, 0.45, sd.y)) * smoothstep(-0.2, 0.05, sd.y) * 1.55 + Vector3(0.06, 0.064, 0.088) * exp(-pow((sd.y + 0.03) / 0.08, 2.0)) + Vector3(0.022, 0.032, 0.054) * nightf + Vector3(0.55, 0.62, 0.8) * flash
	if val > 0.0: amb = amb.lerp(Vector3(0.50, 1.04, 1.62) * amb.dot(Vector3(0.25, 0.60, 0.15)) * lerpf(1.85, 1.22, nightf), val)
	var reb := col * maxf(ld.y, 0.0) * 0.115 + Vector3(0.004, 0.004, 0.005) * nightf + Vector3(0.245, 0.240, 0.290) * exp(-pow((sd.y - 0.045) / 0.095, 2.0)) * (1.0 - 0.5 * ov) + Vector3(0.105, 0.112, 0.138) * smoothstep(0.05, 0.20, sd.y) * smoothstep(0.75, 0.30, sd.y) * (1.0 - 0.6 * ov); env.ambient_light_color = Color(minf(reb.x * 1.04, 1.0), minf(reb.y, 1.0), minf(reb.z * 0.92, 1.0)).linear_to_srgb(); env.ambient_light_energy = 2.0; env.ambient_light_sky_contribution = 0.5 # ciel + soleil renvoyé par le sol et les façades
	_ciel("sd", sd); _ciel("md", md); _ciel("light_c", lc if use_sun else col * 1.15); _ciel("amb_c", amb); _ciel("nightf", nightf); _ciel("cam_h", clampf(cp.y, 2.0, 1400.0)); _ciel("haze", hz); _ciel("dark", storm); _ciel("t", time)
	_ciel("aurora", nightf * maxf(maxf(smoothstep(-1200.0, -2400.0, cp.z) * smoothstep(1500.0, -300.0, cp.x), smoothstep(-3000.0, -3500.0, cp.x) * smoothstep(1100.0, 600.0, cp.z)), hiver) * (1.0 - ov))
	env.fog_density = (0.000032 + 0.000038 * haze + rain * 0.00075) * fogk * lerpf(1.0, 0.72, smoothstep(60.0, 500.0, cp.y)); env.fog_height = 60.0; env.fog_height_density = 0.0
	env.tonemap_exposure = lerpf(lerpf(1.0, 1.70, smoothstep(0.30, 0.0, sd.y)), 4.6, smoothstep(0.02, -0.11, sd.y)) * lerpf(1.0, 1.35, ov) * expo * oeil
	if under > 0.5: var pf := maxf(niveau - cp.y, 0.0) + 2.5; sun.light_color = Color(sun.light_color.r * exp(-pf * lerpf(0.11, 0.060, large)), sun.light_color.g * exp(-pf * lerpf(0.022, 0.0125, large)), sun.light_color.b * exp(-pf * lerpf(0.014, 0.0078, large))); env.ambient_light_energy *= exp(-maxf(pf - 20.0, 0.0) * 0.0085); env.ambient_light_color = Color(env.ambient_light_color.r * 0.45, env.ambient_light_color.g, minf(env.ambient_light_color.b * 1.15, 1.0)); env.tonemap_exposure = lerpf(env.tonemap_exposure * 1.45, 4.2, large * smoothstep(45.0, 150.0, pf)); env.fog_density = 0.0; var kf := large * smoothstep(60.0, 180.0, pf); am_fond = Vector3(0.016, 0.040, 0.058) * kf; env.ambient_light_color = env.ambient_light_color.lerp(Color(0.52, 0.68, 0.78), kf); env.ambient_light_sky_contribution = lerpf(0.5, 0.0, kf); env.background_energy_multiplier = lerpf(1.0, 0.06, kf); nuit_mer = Vector3(0.71, 1.0, 1.57) * maxf(1.35 - col.y * maxf(ld.y, 0.0) * 0.36 - amb.y, 0.0) * kf # jour ou nuit, le grand fond a la même lumière ; au fond, l’œil s’habitue au noir
	else: am_fond = Vector3.ZERO; nuit_mer = Vector3.ZERO; env.background_energy_multiplier = 1.0
	if not World.hq: env.tonemap_exposure /= PLAGE; _ciel("expo", env.tonemap_exposure); RenderingServer.global_shader_parameter_set("expo_ecran", env.tonemap_exposure); var ac := env.ambient_light_color.srgb_to_linear(); RenderingServer.global_shader_parameter_set("amb_tel", Vector3(ac.r, ac.g, ac.b) + am_fond + amb * Vector3(0.30, 0.25, 0.175)) # éclairement ambiant mesuré sur une carte grise (tools/jeux/amb.json)
	if World.hq: env.volumetric_fog_density = 0.0005 + 0.0006 * smoothstep(0.35, 0.0, absf(sd.y)) + rain * 0.004; sun.light_volumetric_fog_energy = lerpf(1.0, 0.22, smoothstep(0.50, 0.15, absf(sd.y))) # soleil bas : la brume proche s'allumait comme un écran et cachait le paysage
	_horizons(cp, hz); var hz_c := (_h[1] * 0.6 + _h[2] * 0.4 + Vector3(0.0085, 0.013, 0.026) * nightf).lerp(amb * 0.80, ov * 0.9) * (1.0 - storm * 0.35); var lum := hz_c.dot(Vector3(0.25, 0.60, 0.15)); hz_c = hz_c.lerp(teinte * lum, teintek) * lerpf(1.0, 0.62, val); hor = hz_c; _ciel("val", val); _ciel("val_h", hz_c)
	var hm := maxf(maxf(hz_c.x, hz_c.y), maxf(hz_c.z, 1e-5)); env.fog_light_color = Color(hz_c.x / hm, hz_c.y / hm, hz_c.z / hm).linear_to_srgb(); env.fog_light_energy = hm; env.fog_sun_scatter = clampf((_h[0] - _h[1]).dot(Vector3(0.25, 0.60, 0.15)) / maxf(col.dot(Vector3(0.25, 0.60, 0.15)), 0.01), 0.0, 0.17) * (1.0 - ov) * (1.0 - teintek) if use_sun else 0.02
	RenderingServer.global_shader_parameter_set("sky_h", Vector4(hz_c.x, hz_c.y, hz_c.z, 0)); RenderingServer.global_shader_parameter_set("sky_z", Vector4(amb.x * 0.55, amb.y * 0.62, amb.z * 0.8, 0))
	var g := RenderingServer; g.global_shader_parameter_set("sun_dir", ld); g.global_shader_parameter_set("soleil_h", tod if use_sun else -1.0); g.global_shader_parameter_set("heure", tod); g.global_shader_parameter_set("sun_col", col); g.global_shader_parameter_set("sky_amb", amb + nuit_mer); ciel_amb = amb; g.global_shader_parameter_set("night", nightf); hum = maxf(hum, clampf(rain * 1.2, 0.0, 1.0)); g.global_shader_parameter_set("wet", hum); nuage = Vector4(wofs.x, wofs.y, cover, 0.78 * day * (1.0 - ov)); g.global_shader_parameter_set("cloud", nuage)

var omb := 900.0
var voute: Voute
var nuage := Vector4.ZERO
var ciel := {} # paramètres du ciel, envoyés toutes les 5 images : la lumière ambiante n'est recalculée qu'à ce moment
var presse := true
func _ciel(k: String, v: Variant) -> void: ciel[k] = v
func _envoyer() -> void:
	if not presse and Engine.get_process_frames() % 5 != 0: return
	presse = false; Habitacle.heure = tod
	for k: String in ciel: mat.set_shader_parameter(k, ciel[k])
const PLAGE := 2.5 # téléphone : l'image intermédiaire est coupée à 1 ; on la dessine 2,5 fois plus sombre et la table de couleurs rend la clarté, sans brûler les blancs
var sol2: DirectionalLight3D # même soleil, sans ombres, pour les reflets
func _ombres(c: Vector3, dt: float) -> void: ## portée des ombres : courte en ville, longue en vol
	var al := c.y - World.height(c.x, c.z); var ville := c.x > -420.0 and c.x < 1330.0 and c.z > 1700.0 and c.z < 3260.0
	if not World.hq: # téléphone : deux cascades, portée allongée en ville pour que la lune et le soleil ne traversent pas les immeubles
		var bt := lerpf(430.0 if ville else 210.0, 900.0, smoothstep(45.0, 220.0, al)); omb = lerpf(omb, bt, 1.0 - exp(-dt * 0.9)) if absf(omb - bt) < 500.0 else bt
		if absf(sun.directional_shadow_max_distance - omb) > 5.0: sun.directional_shadow_max_distance = omb; sun.directional_shadow_split_1 = 38.0 / omb
		return
	var but := lerpf(420.0 if ville else 850.0, 2400.0, smoothstep(45.0, 220.0, al)); omb = but if absf(omb - but) > 1200.0 else lerpf(omb, but, 1.0 - exp(-dt * 0.9)); if absf(sun.directional_shadow_max_distance - omb) < 8.0: return
	sun.directional_shadow_max_distance = omb; sun.directional_shadow_split_1 = 26.0 / omb; sun.directional_shadow_split_2 = 88.0 / omb; sun.directional_shadow_split_3 = clampf(290.0 / omb, 0.2, 0.62)
func _process(dt: float) -> void: Mes.deb(); _m_process(dt); Mes.fin("atmos")
func _m_process(dt: float) -> void:
	if voute: _voute_maj.call_deferred(dt)
	_suite(dt)
func _voute_maj(dt: float) -> void: voute.maj(dt); _envoyer()
func _suite(dt: float) -> void:
	time = fmod(time + dt, 3600.0); tod = fposmod(tod + dt * speed, 24.0); hum = maxf(hum - dt * 0.009, 0.0); wofs += Vector2(9.0, 4.0) * dt * (1.0 + storm * 2.0)
	RenderingServer.global_shader_parameter_set("wtime", time)
	var c := get_viewport().get_camera_3d(); if c: _ombres(c.global_position, dt)
	if c: _adapte(c.global_position, -c.global_transform.basis.z, dt)
	apply(c.global_position if c else Vector3(0, 100, 0))
func _couvert(p: Vector3) -> float: ## densité du couvert végétal (0 à 1)
	var x := clampf((p.x + 6144.0) / 16.0 - 0.5, 0.0, 766.0); var z := clampf((p.z + 6144.0) / 16.0 - 0.5, 0.0, 766.0); var i := int(x); var j := int(z); var a := lerpf(_cano[j * 768 + i], _cano[j * 768 + i + 1], x - i); var b := lerpf(_cano[j * 768 + 768 + i], _cano[j * 768 + 769 + i], x - i); return lerpf(a, b, z - j) / 255.0
func _adapte(p: Vector3, f: Vector3, dt: float) -> void: ## l’œil s’habitue à la pénombre des sous-bois, moins quand la vue est dégagée devant
	if _cano.is_empty(): _cano = Donnees.lire("res://assets/world/canopee.bin"); if _cano.is_empty(): return
	var k := smoothstep(0.42, 0.90, _couvert(p)) * lerpf(0.28, 1.0, smoothstep(0.25, 0.65, minf(_couvert(p + f * 45.0), _couvert(p + f * 90.0)))) * (1.0 - smoothstep(7.0, 18.0, p.y - World.height(p.x, p.z))) * smoothstep(0.0, 0.25, sd.y); var but := 1.0 + 1.05 * k
	oeil = but if p.distance_squared_to(_oeil_p) > 1600.0 else lerpf(oeil, but, 1.0 - exp(-dt * 1.3)); _oeil_p = p
