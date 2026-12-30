class_name Sons extends Node
## Mixeur : moteurs en couches, pneus, vent, ambiances, bruitages, circulation. Aucune musique dans le jeu (choix de Livio).
static var I: Sons
static func clic() -> void: if I: I.jouer("clic", 0.5)
static func son(n: String, v := 1.0, h := 1.0) -> void: if I: I.jouer(n, v, Vector3.INF, h) ## raccourci pour l'interface
const D := "res://assets/audio/"
const KLAXONS := [["Origine", ""], ["Route", "klaxon"], ["Sport", "klaxon2"], ["Camion", "camion"], ["Corne de brume", "corne"], ["Ancien", "kl_ancien"], ["Fanfare", "kl_fanfare"], ["Jouet", "kl_jouet"]] # au choix dans l'atelier ; « kl_ » : joués une fois par appui (tools/son/klaxons.py)
const VAR := {"choc": 3, "fort": 2, "heurt": 2, "verre": 3, "tole": 3, "petarade": 3, "amorti": 3, "gravillon": 3, "tonnerre": 3, "pas_dur": 3, "pas_herbe": 3, "pas_sable": 3, "pas_neige": 3, "pas_eau": 3} # plusieurs prises
const BREF := {"klaxon": 0.42, "klaxon2": 0.5, "camion": 0.8, "corne": 1.2} # boucles coupées court
const REPOS := {"clic": 0.03, "plouf": 0.5, "choc": 0.10, "fort": 0.35, "heurt": 0.09, "verre": 0.6, "tole": 0.16, "petarade": 0.10, "passage": 0.22, "porte_ok": 0.1, "rapport": 0.08, "decharge": 0.25, "amorti": 0.13, "gravillon": 0.03, "survol": 0.05} # écart minimal entre deux
const ECRAN := ["clic", "survol", "page", "ok", "refus", "notif", "credit", "bip", "depart", "victoire", "fin", "porte_ok", "photo", "invocation", "impact", "revele3", "revele4", "revele5", "spot", "ovation", "etoile", "comete"]
const FORCE := {"elec": 0.55, "jet": 0.95, "reac": 0.75, "heli": 0.9, "f1": 1.05, "kart": 0.75, "scoot": 0.7, "helice": 0.9, "l4": 0.85, "diesel": 0.85, "ovni": 0.6, "marche": 0.7}
const DEM := {"v8": "demarre_v8", "v12": "demarre_v8", "diesel": "demarre_diesel", "bicyl": "demarre_bicyl", "cross": "demarre_bicyl", "moto": "demarre_bicyl"} # démarreurs enregistrés
## La voix de chaque véhicule : [hauteur, graves en dB, aigus gardés (1 = tout)]. Deux véhicules au même moteur ne sonnent pas pareil.
const TIMBRE := {"brutus": [0.90, 5.0, 1.0], "bucheron": [0.76, 3.0, 0.45], "titan": [0.66, 6.0, 0.55], "celeste": [1.02, 0.0, 0.35], "comete": [1.10, 2.0, 1.0], "selene": [1.30, -1.0, 1.0],
	"aurion": [1.08, 0.0, 1.0], "vulcan": [0.95, 4.0, 1.0], "ambre61": [0.84, 2.0, 0.5], "atlas": [0.84, 2.0, 0.3], "solane": [0.98, 0.0, 0.35], "chronos": [0.92, 3.0, 0.8], "tempest": [1.24, 0.0, 1.0],
	"mistral": [1.06, 0.0, 0.6], "vesta": [0.96, 3.0, 1.0], "scarabee": [0.82, 5.0, 0.9], "kairos": [0.96, 3.0, 1.0], "neon86": [1.12, 1.0, 1.0], "livreur": [1.06, 0.0, 0.45], "nomade": [0.86, 4.0, 0.8], "vagabonde": [0.92, 4.0, 0.8], "quadrige": [1.12, 0.0, 1.0],
	"criquet": [1.12, -1.0, 1.0], "mule": [0.80, 4.0, 0.6], "kryos": [0.90, 3.0, 1.0], "lumen": [1.18, 0.0, 1.0], "spectre": [1.04, 0.0, 0.7], "nautile": [0.62, 3.0, 0.25], "alize": [0.94, 0.0, 0.7], "martinet": [1.14, 1.0, 1.0], "cormoran": [0.84, 4.0, 0.8], "aero": [0.90, 2.0, 0.9], "blizzard": [1.03, 0.0, 1.0], "salamandre": [0.74, 6.0, 0.7], "colibri": [1.18, -2.0, 1.0], "condor": [0.80, 5.0, 0.8], "ecume": [1.10, 0.0, 0.7], "riviera": [0.86, 4.0, 0.7]}
class Voix:
	var p: AudioStreamPlayer3D; var q: Object; var son := ""; var v := 0.0; var reg := 0.3; var d := 0.0; var ap := 0.0; var h := 1.0
var jeu: Jeu
var hq := World.hq
var S := {}
var REG := {}
var B := {} # boucles : nom → [lecteur, volume, cible, hauteur]
var uno: Array[AudioStreamPlayer] = []
var trois: Array[AudioStreamPlayer3D] = []
var M: Array[AudioStreamPlayer] = [] # 4 couches en charge puis 3 en retenue
var mv: Vehicule; var ms := ""; var rg := 0.0; var ch := 0.0; var pg := 0.0; var rap := 1; var nais := 9.0; var frot := 0.0; var dem := 0.0; var pousse := false
var voix: Array[Voix] = []
var der := {}; var prise := {} # dernier passage et dernière prise de chaque bruit
var soufl := 0.0; var amo: Array = []; var ec := 0.0; var ecn := 0.0 # turbo lancé ; suspensions à l'image d'avant ; écho des façades
var tt := 0.0; var tv := 0.0; var te := 0.0
var mer := 0.0; var tun := 0.0; var tunc := false; var chute := Vector3.INF; var monde := 0.0
var tb: Array = [1.0, 0.0, 1.0]; var grv: AudioEffectLowShelfFilter; var aig: AudioEffectLowPassFilter
var lp: AudioEffectLowPassFilter; var lpm: AudioEffectLowPassFilter; var rv: AudioEffectReverb
func _enter_tree() -> void: I = self
func _ready() -> void:
	(func() -> void: reglages(Sauve.d.reglages)).call_deferred()
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 20; REG = JSON.parse_string(FileAccess.get_file_as_string(D + "moteurs.json"))
	for b: Array in [["Monde", "Master"], ["Interface", "Master"], ["Moteurs", "Monde"], ["Ambiance", "Monde"], ["Effets", "Monde"]] + ([["MonMoteur", "Moteurs"]] if hq else []):
		if AudioServer.get_bus_index(b[0]) >= 0: continue
		AudioServer.add_bus(); var n := AudioServer.bus_count - 1; AudioServer.set_bus_name(n, b[0]); AudioServer.set_bus_send(n, b[1])
	if hq:
		lp = AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20500.0; rv = AudioEffectReverb.new(); rv.room_size = 0.72; rv.damping = 0.35; rv.wet = 0.0; rv.dry = 1.0; rv.hipass = 0.12; var n := AudioServer.get_bus_index("Monde"); AudioServer.add_bus_effect(n, lp); AudioServer.add_bus_effect(n, rv)
		lpm = AudioEffectLowPassFilter.new(); lpm.cutoff_hz = 20500.0; AudioServer.add_bus_effect(AudioServer.get_bus_index("Moteurs"), lpm); grv = AudioEffectLowShelfFilter.new(); grv.cutoff_hz = 190.0; aig = AudioEffectLowPassFilter.new(); aig.cutoff_hz = 20500.0; for ef: AudioEffect in [grv, aig]: AudioServer.add_bus_effect(AudioServer.get_bus_index("MonMoteur"), ef)
		var li := AudioEffectHardLimiter.new(); li.ceiling_db = -0.6; AudioServer.add_bus_effect(0, li)
	for i in 8 if hq else 6: var p := AudioStreamPlayer.new(); add_child(p); uno.append(p)
	for i in 8 if hq else 4: trois.append(_p3("Effets"))
	for i in 7: var p := AudioStreamPlayer.new(); p.bus = "MonMoteur" if hq else "Moteurs"; add_child(p); M.append(p)
	for i in 6 if hq else 3: var x := Voix.new(); x.p = _p3("Moteurs"); voix.append(x)
	for n in ["clic", "survol", "porte", "ouvre", "turbine", "pignons", "disques", "amorti1", "amorti2", "amorti3", "gravillon1", "gravillon2", "gravillon3", "rapport", "decharge", "demarre", "demarre_v8", "demarre_diesel", "demarre_bicyl", "fort1", "fort2", "klaxon", "choc1", "choc2", "choc3", "heurt1", "heurt2", "verre1", "verre2", "verre3", "tole1", "tole2", "tole3", "plouf", "passage", "bip", "depart", "pneu_cri", "pneu_roule", "vent", "nitro"]: flux(n)
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/river.json")); var l: Array = r.p[int(r.lip)]; chute = Vector3(l[0], l[1] - 20.0, l[2])
	jeu.main.meteo.tonnerre = func() -> void: var d := randf_range(0.5, 4.5); await get_tree().create_timer(d).timeout; jouer("tonnerre", clampf(1.15 - d * 0.17, 0.3, 1.0))
static func reglages(r: Dictionary) -> void: ## un curseur général et trois familles ; au carré, l'oreille entend un changement régulier
	for q: Array in [["Master", "volume", 1.0], ["Moteurs", "v_moteurs", 0.8], ["Ambiance", "v_monde", 0.8], ["Effets", "v_monde", 0.8], ["Interface", "v_menus", 0.8]]:
		var i := AudioServer.get_bus_index(q[0]); if i < 0: continue
		var x := clampf(float(r.get(q[1], 0.8)), 0.0, 1.0); AudioServer.set_bus_mute(i, x < 0.005); AudioServer.set_bus_volume_linear(i, maxf(x * x * (1.25 if q[0] == "Master" else 1.5625), 0.0001)) # 0,8 : le dosage prévu
func _p3(b: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = b; p.unit_size = 9.0; p.max_distance = 260.0; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.attenuation_filter_cutoff_hz = 6000.0; p.attenuation_filter_db = -18.0; p.panning_strength = 0.8; p.max_db = 3.0; p.top_level = true; add_child(p); return p
func flux(n: String) -> AudioStream:
	if not S.has(n):
		var f := D + n + (".ogg" if n.begins_with("mus_") else ".wav"); S[n] = load(f) if ResourceLoader.exists(f) else null
		if S[n] == null: push_warning("son absent : " + n)
	return S[n]
func jouer(n: String, v := 1.0, p := Vector3.INF, h := 1.0) -> void: ## bruitage unique, placé dans le monde si p est donné
	if tt - float(der.get(n, -9.0)) < float(REPOS.get(n, 0.02)): return
	der[n] = tt; var nf := n
	if VAR.has(n): var k := (int(prise.get(n, 0)) + randi_range(1, VAR[n] - 1)) % int(VAR[n]); prise[n] = k; nf = n + str(k + 1) # jamais deux fois la même prise
	var f := flux(nf)
	if f == null: return
	if p == Vector3.INF or n in ECRAN and not jeu.main.dedans:
		var q := uno[0]
		for x in uno:
			if not x.playing: q = x; break
		q.stream = f; q.bus = "Interface" if n in ECRAN else "Effets"; q.volume_linear = v; q.pitch_scale = h; q.play()
		if BREF.has(n): _coupe(q, BREF[n])
	else:
		var c: Vector3 = jeu.cam.global_position
		if c.distance_to(p) > 260.0: return
		var q := trois[0]
		for x in trois:
			if not x.playing: q = x; break
		q.stream = f; q.global_position = p; q.volume_linear = v; q.pitch_scale = h; q.play()
		if BREF.has(n): _coupe(q, BREF[n])
func _coupe(q: Node, d: float) -> void: var f: AudioStream = q.stream; var w := create_tween(); w.tween_property(q, "volume_linear", 0.0, 0.05).set_delay(d); w.tween_callback(func() -> void: if q.stream == f: q.stop())
func choc(f: float, p: Vector3, v: Vehicule) -> void: ## appelé par la physique à chaque heurt
	if v == mv: frot = minf(frot + 0.35, 1.0) if v.linear_velocity.length() > 5.0 else frot
	if f > 14.0: jouer("fort", clampf(0.30 + f * 0.024, 0.0, 1.0), p, randf_range(0.92, 1.06) - minf(f * 0.004, 0.12)) # trois forces : heurt, choc, grave
	if f > 3.2:
		jouer("choc", clampf(0.45 + f * 0.05, 0.0, 1.0), p, randf_range(0.92, 1.08) - minf(f * 0.008, 0.12))
		if f > 6.5 and v.genre in ["voiture", "avion", "helico"]: jouer("verre", 0.6, p, randf_range(0.9, 1.1))
		if f > 11.0 and v.genre != "marche": jouer("tole", clampf(0.2 + f * 0.018, 0.0, 0.85), p, randf_range(0.85, 1.05)) # la tôle qui plie et les pièces qui lâchent
	elif f > 1.0: jouer("heurt", clampf(0.25 + f * 0.18, 0.0, 0.9), p, randf_range(0.9, 1.12))
func _b(n: String, v: float, h := 1.0) -> void: ## volume voulu d'une boucle pour cette image
	if not B.has(n):
		if v < 0.01: return
		var p := AudioStreamPlayer.new(); p.stream = flux(n); p.bus = "Ambiance" if n in ["oiseaux", "grillons", "mer", "ville", "jungle", "cascade", "lave", "foule", "pluie", "vent_froid", "cigales", "grenouilles", "marche"] else ("Moteurs" if n in ["turbine", "pignons"] else "Effets"); add_child(p); B[n] = [p, 0.0, 0.0, h]
	B[n][2] = maxf(B[n][2], v); B[n][3] = h
func _process(dt: float) -> void: Mes.deb(); _m_process(dt); Mes.fin("sons")
func _m_process(dt: float) -> void:
	if jeu == null or jeu.cam == null: return
	tt += dt; tv -= dt; te -= dt; var m := jeu.menu; var muet: bool = m.dans or get_tree().paused; monde = move_toward(monde, 0.0 if muet else (0.75 if m.page == "titre" else 1.0), dt * (4.0 if muet else 1.6)); AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Monde"), maxf(monde * monde * 0.84, 0.0001))
	for n: String in B: B[n][2] = 0.0
	if Feu.I and Feu.I.pres > 0.02: _b("brasier", clampf(Feu.I.pres * 0.85, 0.0, 0.8))
	if te < 0.0 and not jeu.main.dedans: te = 0.35; _lieu()
	if jeu.ent and jeu.ent.tache == "lavage": _b("pluie_toit", 0.55, 1.15); _b("frotte", 0.10, 0.55)
	elif jeu.ent and jeu.ent.tache == "plein": _b("cascade", 0.10, 2.2)
	elif is_instance_valid(jeu.veh) and jeu.veh.creve.has(true) and jeu.veh.au_sol > 0: _b("pneu_terre", clampf(absf(jeu.veh.vit) * 0.05, 0.0, 0.6), 0.55)
	var v: Vehicule = jeu.veh if is_instance_valid(jeu.veh) else null
	if jeu.inter and jeu.inter.actif: _moteur(null, dt); _salle()
	else: _moteur(v, dt); _route(v, dt); _nature(v)
	var kl: String = KLAXONS[clampi(int(v.m.perso.get("klaxon", 0)), 0, KLAXONS.size() - 1)][1] if v else ""
	if kl.begins_with("kl_"):
		if jeu.libre and Input.is_action_just_pressed("klaxon"): jouer(kl, 0.8)
	elif v and jeu.libre and Input.is_action_pressed("klaxon"): _b(kl if kl != "" else ("corne" if v.genre in ["bateau", "sousmarin"] else ("camion" if v.id in ["bucheron", "atlas", "livreur", "bus", "camion"] else ("klaxon2" if v.c.etoiles >= 4 else "klaxon"))), 0.55)
	if v == null and jeu.joueur.visible and jeu.joueur.al.etat == "glisse": var vg: float = jeu.joueur.velocity.length(); _b("pneu_neige", clampf(vg * 0.055 + jeu.joueur.freine * 0.25, 0.0, 0.7), 0.85 + vg * 0.03)
	for n: String in B:
		var b: Array = B[n]; var p: AudioStreamPlayer = b[0]; b[1] = lerpf(b[1], b[2], 1.0 - exp(-dt * (22.0 if n in ["pneu_cri", "vibreur", "klaxon", "klaxon2", "camion", "corne"] else 7.0)))
		if b[1] < 0.006:
			if p.playing: p.stop()
		else:
			p.volume_linear = b[1]; p.pitch_scale = clampf(b[3], 0.3, 3.0); if not p.playing and not muet: p.play(randf() * p.stream.get_length() * 0.9)
	_voix(dt)
	if hq:
		var sous: float = jeu.main.atmos.under; tun = lerpf(tun, 1.0 if tunc else 0.0, 1.0 - exp(-dt * 5.0)); ec = lerpf(ec, ecn, 1.0 - exp(-dt * 3.0)); rv.wet = tun * 0.42 + (1.0 - tun) * minf(0.03 * jeu.main.meteo.W[1] + 0.17 * ec, 0.13); rv.room_size = lerpf(0.42, 0.72, tun); lp.cutoff_hz = lerpf(lp.cutoff_hz, 480.0 if sous > 0.5 else 20500.0, 1.0 - exp(-dt * 9.0)); var ferme: bool = v != null and jeu.cam.mode == 2 and v.genre in ["voiture", "avion", "helico", "sousmarin"] and v.id != "monoplace"; lpm.cutoff_hz = lerpf(lpm.cutoff_hz, 2600.0 if ferme else 20500.0, 1.0 - exp(-dt * 8.0))
var gens := {} # personnes prévues par case de 32 m : [au jour, la nuit, altitude]
var rum := 0.0
var rst := 0.0 # clameur du stade
func _rumeur(c: Vector3) -> void: ## murmure des marchés et des rues animées, selon le nombre de passants autour
	if gens.is_empty():
		var J: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/gens.json"))
		for q: Array in (J if J is Array else []): var k := Vector2i(floori(q[0] / 32.0), floori(q[2] / 32.0)); var e: Array = gens.get(k, [0.0, 0.0, q[1]]); e[0] += q[4]; e[1] += q[4] * q[5]; gens[k] = e
		if gens.is_empty(): gens[Vector2i.MAX] = [0.0, 0.0, 0.0]
	var a: Atmos = jeu.main.atmos; var h := a.tod; var pl := smoothstep(6.5, 9.0, h) * (1.0 - smoothstep(19.5, 22.5, h)); var o := Vector2i(floori(c.x / 32.0), floori(c.z / 32.0)); var t := 0.0
	for i in 25:
		var k := o + Vector2i(i % 5 - 2, floori(i / 5.0) - 2); if not gens.has(k): continue
		var e: Array = gens[k]; if absf(c.y - e[2]) > 26.0: continue
		var d := Vector2((k.x + 0.5) * 32.0 - c.x, (k.y + 0.5) * 32.0 - c.z).length(); t += lerpf(e[1], e[0], pl) * pow(clampf(1.0 - d / 84.0, 0.0, 1.0), 1.5)
	rum = lerpf(rum, clampf((t - 3.0) / 22.0, 0.0, 1.0) * (1.0 - 0.8 * a.rain), 0.35); rst = jeu.main.vivant.stade.bruit
func _lieu() -> void: ## mer, tunnel : mesurés trois fois par seconde
	var c: Vector3 = jeu.cam.global_position; tunc = jeu.souterrain(c) and World.height(c.x, c.z) > c.y + 1.0; var s := 0.0; var n := 0.0
	for r: float in [25.0, 90.0, 220.0]:
		for a in 6:
			var q := c + Vector3(cos(a * 1.0472 + r), 0, sin(a * 1.0472 + r)) * r; var w := 1.0 / (1.0 + r * 0.02); n += w; var y := World.water_y(q.x, q.z)
			if y < 8.0 and World.height(q.x, q.z) < y - 0.2: s += w
	mer = clampf(s / n * 1.9, 0.0, 1.0) * clampf(1.0 - (c.y - 25.0) / 130.0, 0.0, 1.0); _rumeur(c)
	if hq: # façades proches : les moteurs et les chocs résonnent entre les immeubles
		ecn = 0.0; var es := jeu.cam.get_world_3d().direct_space_state
		for a in 6: var h := es.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP, c + Vector3(cos(a * 1.0472) * 34.0, 5.0, sin(a * 1.0472) * 34.0), 1)); if not h.is_empty() and absf(h.normal.y) < 0.35: ecn += (1.0 - c.distance_to(h.position) / 45.0) / 6.0
func _couche(p: AudioStreamPlayer, v: float, h: float) -> void:
	if v < 0.005:
		if p.playing: p.stop()
		return
	p.volume_linear = v; p.pitch_scale = clampf(h, 0.3, 3.2); if not p.playing: p.play(randf() * 0.9)
func _salle() -> void: ## rumeur d'un intérieur ; les tintements de la salle de jeu viennent de tous côtés
	var I2: Interieur = jeu.inter; var s: String = I2.J.get("son", ""); _b("foule", {"casino": 0.34, "stade": 0.9, "marche": 0.30, "calme": 0.05}.get(s, 0.12), 1.0 if s != "calme" else 0.8)
	if s == "casino" and tv < 0.0: tv = randf_range(0.25, 1.1); var a := randf() * TAU; jouer(["credit", "bip", "etoile", "clic"][randi() % 4], randf_range(0.10, 0.30), jeu.cam.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(7.0, 22.0), randf_range(0.8, 1.7))
func _moteur(v: Vehicule, dt: float) -> void:
	if v != mv:
		mv = v; frot = 0.0
		if v == null:
			ms = ""
			for p in M: p.stop()
		else:
			if v.c.son != ms:
				ms = v.c.son
				for i in 7: M[i].stop(); M[i].stream = flux("mot_%s_%s%d" % [ms, "c" if i < 4 else "l", i if i < 4 else i - 3])
			tb = TIMBRE.get(v.id, [1.0, 0.0, 1.0]); if hq: grv.gain = db_to_linear(tb[1]); aig.cutoff_hz = 1500.0 * pow(13.6, tb[2])
			nais = 0.0; rg = REG[ms][0]; ch = 0.0; rap = v.rapport
			if jeu.courses.etat == "" and tt > 2.0 and not ms in ["elec", "jet", "reac", "heli", "ovni", "marche"]: jouer(DEM.get(ms, "demarre"), 0.6, Vector3.INF, clampf(tb[0], 0.85, 1.15)); dem = 0.55
			else: dem = 0.0
	if v == null: return
	nais += dt; var r: Array = REG[ms]; var av := absf(v.vit); var g := maxf(v.gaz, v.frein if v.vit < -0.5 else 0.0); var reg := v.regime; var roule: bool = v.genre in ["voiture", "moto", "quad"] and not v.en_vol
	if roule: # embrayage qui patine au départ, roues motrices qui s'emballent
		var pa := 0.0
		for x in v.pat: pa = maxf(pa, x)
		reg = maxf(reg, g * (0.40 if v.main < 0.5 and not v.figer else 0.86) * (1.0 - smoothstep(3.0, 15.0, av))); reg = maxf(reg, minf(pa, 1.0) * 0.72 * g)
		if v.air > 0.25: reg = maxf(reg, 0.25 + g * 0.7)
	elif v.genre in ["bateau", "aeroglisseur"] and v.air > 0.2: reg = minf(reg + 0.25 * g, 1.05)
	var c := lerpf(r[0], float(r[3]) * 1.03, clampf(reg, 0.0, 1.06)) * (1.0 + (0.012 * sin(tt * 5.1) + 0.009 * sin(tt * 11.7 + 1.3) if reg < 0.12 and not ms in ["elec", "jet", "reac", "ovni"] else 0.0)); # le ralenti respire
	rg = lerpf(rg, c, 1.0 - exp(-dt * (15.0 if c > rg else 8.0))); var chc := 0.0 if v.coupe > 0.0 else clampf(g * 1.25, 0.0, 1.0)
	if ms in ["jet", "reac", "heli", "helice", "ovni", "marche"]: chc = clampf(0.25 + v.regime * 0.9, 0.0, 1.0)
	ch = lerpf(ch, chc, 1.0 - exp(-dt * (30.0 if chc < ch else 18.0)))
	var vol: float = (0.27 + 0.47 * ch + 0.38 * minf(reg, 1.0)) * float(FORCE.get(ms, 1.0)) * smoothstep(0.45 + dem, 0.9 + dem * 1.6, nais + g * dem) * float(v.moteur_on) * (0.85 if jeu.cam.mode == 2 else 1.0)
	if nais > 1.5 and v.regime > 0.985 and g > 0.5 and roule: vol *= 0.72 + 0.28 * signf(sin(tt * 88.0)) # rupteur
	var i := 0; while i < 2 and rg > float(r[i + 1]): i += 1
	var x := clampf(log(rg / float(r[i])) / log(float(r[i + 1]) / float(r[i])), 0.0, 1.0)
	for k in 4:
		var w := cos(x * PI * 0.5) if k == i else (sin(x * PI * 0.5) if k == i + 1 else 0.0); var h: float = rg / float(r[k]) * float(tb[0]); _couche(M[k], w * vol * (sqrt(ch) if k > 0 else 1.0), h)
		if k > 0: _couche(M[k + 3], w * vol * sqrt(1.0 - ch) * 0.85, h)
	if roule:
		if v.rapport != rap: # passage de vitesse
			var monte := v.rapport > rap; rap = v.rapport
			if av > 4.0 and ms != "elec": jouer("rapport", 0.22 if v.c.etoiles < 5 else 0.34, Vector3.INF, randf_range(0.95, 1.05))
			if monte and ms in ["turbo", "v6"]: jouer("decharge", 0.34)
			if monte and v.c.etoiles >= 4 and reg > 0.8 and ms in ["v8", "v12", "v6", "turbo", "f1"]: jouer("petarade", 0.30, Vector3.INF, randf_range(1.05, 1.3))
		if pg > 0.7 and g < 0.25 and reg > 0.5: # lâcher de gaz
			if ms in ["turbo", "v6"]: jouer("decharge", 0.42)
			if v.c.etoiles >= 4 and ms in ["v8", "v12", "v6", "turbo", "f1", "moto", "bicyl"]: jouer("petarade", 0.42, Vector3.INF, randf_range(0.95, 1.25))
	if ms in ["turbo", "v6"]: soufl = lerpf(soufl, clampf(g * reg * 1.35, 0.0, 1.0), 1.0 - exp(-dt * (2.6 if g > 0.2 else 5.5))); _b("turbine", soufl * soufl * 0.15 * vol, 0.55 + 0.95 * soufl) # la turbine se lance, puis chante
	if roule and ms != "elec" and av > 1.0:
		if v.vit < -0.6: _b("pignons", clampf(av / 9.0, 0.1, 1.0) * 0.20, 0.35 + av * 0.085) # la marche arrière chante sur toutes les boîtes
		elif v.c.etoiles >= 4: _b("pignons", clampf(av / 40.0, 0.0, 1.0) * (0.035 + 0.055 * g) * (1.5 if ms == "f1" else 1.0), 0.45 + av * 0.021)
	pg = lerpf(pg, g, 1.0 - exp(-dt * 12.0)) if g < pg else g
	if v.pousse:
		_b("nitro", 0.44, 0.9 + av * 0.004)
		if not pousse: jouer("decharge", 0.7, Vector3.INF, 0.6)
	pousse = v.pousse
func _route(v: Vehicule, dt: float) -> void: ## contact avec le sol, l'eau et l'air
	if v == null: return
	var s := v.linear_velocity.length(); var dedans := 0.55 if jeu.cam.mode == 2 and v.genre == "voiture" and v.id != "monoplace" else 1.0; var ouvert: bool = v.genre in ["moto", "quad", "motovolante", "bateau", "jetpack", "attelage"] or v.id in ["monoplace", "puce"]
	_b("vent", clampf(pow(s / 78.0, 1.7), 0.0, 1.0) * (0.95 if ouvert else 0.70) * dedans, 0.72 + s * 0.0062); frot = maxf(frot - dt * 2.6, 0.0)
	if frot > 0.05 and s > 3.0: _b("frotte", minf(frot, 1.0) * clampf(s / 18.0, 0.2, 0.9), 0.85 + s * 0.005)
	if v.genre == "vis": # les filets : ils grattent la route, brassent la terre et la neige, remuent la lave
		var ev: Vis = v.eng; var tr := clampf((maxf(absf(ev.w[0]), absf(ev.w[1])) + absf(ev.cote)) / 14.0, 0.0, 1.0); var ec := 0.6 if jeu.cam.mode == 2 else 1.0
		if ev.lave > 0.0: _b("brasier", (0.30 + 0.45 * tr) * ec, 0.62 + 0.2 * tr); _b("coque", 0.40 * tr * ec, 0.45)
		elif v.au_sol > 0 and tr > 0.03:
			if ev.dur > 0.4: _b("frotte", (0.10 + 0.34 * tr) * ec, 0.62 + 0.45 * tr)
			_b(["pneu_terre", "pneu_terre", "pneu_sable", "pneu_neige"][clampi(v.surface, 0, 3)], (0.20 + 0.60 * tr) * ec, 0.55 + 0.35 * tr)
	if v.genre in ["voiture", "moto", "quad"] and not v.en_vol:
		if v.au_sol == 0: return
		if amo.size() != v.comp.size(): amo = v.comp.duplicate()
		var cg := 0.0
		for i in amo.size(): cg = maxf(cg, absf(v.comp[i] - amo[i])); amo[i] = v.comp[i]
		cg = cg / maxf(dt, 0.004)
		if cg > 0.9 and s > 2.0: jouer("amorti", clampf((cg - 0.6) * 0.20, 0.06, 0.62) * (1.15 if jeu.cam.mode == 2 else 0.8), Vector3.INF, randf_range(0.9, 1.12)) # les roues tapent dans les bosses
		if v.surface == 1 and s > 7.0 and randf() < dt * s * 0.42: jouer("gravillon", randf_range(0.05, 0.22) * dedans, Vector3.INF, randf_range(0.75, 1.3)) # cailloux sous la caisse
		if v.frein > 0.25 and v.vit > 0.8 and s < 22.0 and v.surface == 0 and v.genre == "voiture": _b("disques", v.frein * (0.03 + 0.10 * smoothstep(7.0, 1.5, s)) * dedans, 0.82 + 0.02 * s)
		var k := clampf(s / 34.0, 0.0, 1.0); var pa := 0.0
		for x in v.pat: pa = maxf(pa, x)
		var eau := maxf(v.mouille, v.humide); var fl := 0.0; for x in v.sfl: fl = maxf(fl, x)
		if v.surface == 0:
			if not v.sne.is_empty() and v.sne[0] > 0.2: _b("pneu_neige", clampf(k * 0.6 + v.glisse * 0.3, 0.0, 0.7) * v.sne[0] * dedans, 0.80 + s * 0.007)
			var gl := maxf(smoothstep(0.24, 0.85, v.glisse) * clampf(s / 6.0, 0.0, 1.0), smoothstep(0.25, 0.9, pa) * 0.8)
			if v.frein > 0.9 and s > 12.0 and v.aide < 0.4: gl = maxf(gl, 0.4)
			_b("pneu_roule", pow(k, 0.8) * 0.46 * (0.75 if jeu.cam.mode == 2 else 1.0), 0.74 + s * 0.0095); _b("pneu_cri", gl * 0.62 * (1.0 - 0.75 * eau) * (1.0 - 0.9 * (v.sne[0] if not v.sne.is_empty() else 0.0)) * dedans, 0.86 + 0.16 * v.glisse + 0.0016 * s + 0.03 * sin(tt * 5.3)); _b("pneu_eau", clampf(eau * 1.5, 0.0, 1.0) * maxf(k * 0.6, gl * 0.6) * dedans * (1.0 + 0.9 * fl), 0.85 + s * 0.004 - 0.12 * fl)
			if s > 9.0 and jeu.courses.etat != "": var g := v.global_position; var rd := World.route(g.x, g.z); if rd > -0.75 and rd < 0.9: _b("vibreur", 0.42, clampf(s / 34.0, 0.45, 1.9))
		else: _b(["pneu_roule", "pneu_terre", "pneu_sable", "pneu_neige"][v.surface], clampf(k * 0.75 + v.glisse * 0.3 + pa * 0.3, 0.0, 0.85) * dedans, 0.78 + s * 0.007)
	elif v.immerge > 0.02 and s > 1.5: _b("coque", clampf(s / 22.0, 0.0, 1.0) * 0.72, 0.75 + s * 0.008)
func _nature(v: Vehicule) -> void:
	var a: Atmos = jeu.main.atmos; var W: PackedFloat32Array = jeu.main.meteo.W; var c: Vector3 = jeu.cam.global_position; var s := v.linear_velocity.length() if v else 0.0
	if a.under > 0.5: _b("sousleau", 0.85); return
	var h := maxf(c.y - maxf(World.height(c.x, c.z), 0.0), 0.0); var pr := clampf(1.0 - (h - 25.0) / 160.0, 0.0, 1.0) * (1.0 - tun) * (1.0 - 0.62 * clampf(s / 30.0, 0.0, 1.0)) * (0.6 if v and jeu.cam.mode == 2 and v.genre == "voiture" else 1.0); var jour := (1.0 - a.nightf) * (1.0 - a.rain * 0.8); var nuit := a.nightf * (1.0 - a.rain * 0.8)
	_b("oiseaux", (W[0] + W[4] * 0.9 + W[5] * 0.8 + W[1] * 0.18 + W[6] * 0.25) * jour * pr * 0.40); _b("grillons", (W[0] + W[4] + W[5] + W[2] * 0.6 + W[7] * 0.5) * nuit * pr * 0.42); _b("ville", W[1] * pr * (0.46 - 0.14 * a.nightf)); _b("marche", rum * pr * 0.42); _b("cigales", (W[6] + W[0] * 0.35 + W[2] * 0.30) * jour * smoothstep(0.25, 0.6, a.sd.y) * pr * 0.34); _b("grenouilles", (W[4] + W[7] * 0.5 + W[0] * 0.15) * nuit * pr * 0.40); _heures(a, c, W, nuit); _b("jungle", W[7] * pr * (1.0 - 0.4 * a.nightf) * 0.62); _b("mer", mer * pr * 0.62); _b("lave", W[8] * pr * 0.6)
	_b("vent_froid", clampf(W[3] * (0.55 + 0.45 * a.rain) + float(h > 90.0) * 0.2 + smoothstep(320.0, 620.0, c.y) * 0.4, 0.0, 1.0) * (1.0 - tun) * 0.6); _b("vent", (W[2] * 0.30 + W[5] * 0.12 + W[8] * 0.2 + a.storm * 0.35 + 0.05) * pr); var dc := c.distance_to(chute); _b("cascade", pow(clampf(1.0 - dc / 420.0, 0.0, 1.0), 2.2) * 0.95 * (1.0 - tun))
	var toit: bool = v != null and jeu.cam.mode == 2 and v.genre in ["voiture", "avion", "helico"] and v.id != "monoplace"; var pl := a.rain * (1.0 - tun) * clampf(1.0 - (h - 60.0) / 400.0, 0.2, 1.0); _b("pluie", pl * (0.20 if toit else 0.46))
	if toit: _b("pluie_toit", pl * 0.5)
	if rst > 0.01: _b("foule", rst * 0.8 * (1.0 - tun))
	if jeu.courses.etat != "" and jeu.courses.T.has("P") and jeu.courses.T.g == "route":
		var dp := c.distance_to(jeu.courses.pt(0)); _b("foule", pow(clampf(1.0 - dp / 210.0, 0.0, 1.0), 1.5) * 0.7 * (1.0 - tun))
const CLOCHES := [Vector3(-365, 76, 504), Vector3(775, 436, -1271), Vector3(-2703, 130, -236), Vector3(760, 510, -2012)] # Val-Clair, Haut-Blé, l'académie, la citadelle
var hc := -1; var nc := 0; var tcl := 0.0; var thb := 8.0
func _heures(a: Atmos, c: Vector3, W: PackedFloat32Array, nuit: float) -> void: ## les cloches sonnent l'heure ; une chouette appelle dans les bois
	var h := int(a.tod); if hc < 0: hc = h
	if h != hc: hc = h; nc = clampi((h + 11) % 12 + 1, 1, 6) if h >= 7 and h <= 22 else 0; tcl = tt
	if nc > 0 and tt >= tcl:
		nc -= 1; tcl = tt + 2.1; for p: Vector3 in CLOCHES: var d := p.distance_to(c); if d < 620.0: jouer("cloche", 0.55 * pow(1.0 - d / 620.0, 1.5) * (1.0 - tun)); break
	if tt > thb: thb = tt + randf_range(14.0, 40.0); if nuit * (W[0] + W[5] + W[4] * 0.6) > 0.5: var an := randf() * TAU; jouer("hibou", 0.7, c + Vector3(cos(an) * 45.0, 8.0, sin(an) * 45.0), randf_range(0.93, 1.06))
func pas(g: Vector3, v: float) -> void: ## un pied touche le sol, à la vitesse v
	var b := World.biome(g.x, g.z); var y := World.height(g.x, g.z); var n := "herbe"
	if World.water_y(g.x, g.z) > g.y + 0.08: n = "eau"
	elif g.y > y + 0.5 or World.route(g.x, g.z) < 0.6 or b == 1: n = "dur"
	elif b == 2 or b == 6: n = "sable"
	elif b == 3 and g.y > 300.0: n = "neige"
	jouer("pas_" + n, clampf(0.10 + v * 0.055, 0.12, 0.60), Vector3.INF, randf_range(0.92, 1.08))
func _voix(dt: float) -> void: ## circulation et adversaires les plus proches
	var c: Vector3 = jeu.cam.global_position; var vc: Vector3 = jeu.main.meteo.vc
	if tv < 0.0:
		tv = 0.22; var L: Array = []
		if jeu.courses.etat != "":
			for P in jeu.courses.pilotes:
				if P.joueur or not is_instance_valid(P.v): continue
				var d: float = P.v.global_position.distance_to(c) * 0.6
				if d < 150.0: L.append([d, P.v])
		for a in jeu.trafic.autos:
			if a.gare: continue
			var d := a.pos.distance_to(c)
			if d < 95.0: L.append([d, a])
		L.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); L.resize(mini(L.size(), voix.size())); var N := {}
		for l: Array in L: N[l[1]] = true
		for x in voix:
			if x.q != null and is_instance_valid(x.q) and N.has(x.q): N.erase(x.q)
			else: x.q = null
		for q: Object in N:
			for x in voix:
				if x.q != null or x.v > 0.02: continue
				x.q = q; x.d = 999.0; x.h = TIMBRE.get(q.id, [1.0])[0]; x.reg = 0.3; var s: String = Catalogue.fiche(q.id).son
				if s != x.son: x.son = s; x.p.stop(); x.p.stream = flux("mot_%s_c2" % s)
				break
	for x in voix:
		var ok := x.q != null and is_instance_valid(x.q); x.v = move_toward(x.v, 1.0 if ok else 0.0, dt * 4.0)
		if x.v < 0.02 and not ok:
			if x.p.playing: x.p.stop()
			continue
		if ok:
			var p: Vector3; var u: Vector3; var r := 0.0
			if x.q is Vehicule: p = x.q.global_position; u = x.q.linear_velocity; r = x.q.regime
			else:
				var a: Trafic.Auto = x.q; p = a.pos + Vector3(0, 0.6, 0); u = a.veh.linear_velocity if a.phys and is_instance_valid(a.veh) else a.dir * a.v; var g := u.length() / 8.5; r = 0.10 + 0.55 * g if g < 1.0 else 0.38 + 0.36 * fmod(g, 1.0)
			x.reg = lerpf(x.reg, r, 1.0 - exp(-dt * 7.0)); var e := c - p; var d := maxf(e.length(), 0.5); var vr := (u - vc.limit_length(130.0)).dot(e / d); x.p.global_position = p; x.p.pitch_scale = clampf(lerpf(0.42, 1.55, x.reg) * 343.0 / maxf(343.0 - vr * 1.15, 120.0) * x.h, 0.3, 3.0); x.p.volume_linear = x.v * (0.42 + 0.5 * x.reg) * float(FORCE.get(x.son, 1.0)) * (0.62 if not x.q is Vehicule else 0.85)
			var rel := (u - vc).length()
			if d < 9.0 and x.d >= 9.0 and rel > 15.0 and x.d < 90.0: jouer("passage", clampf(rel / 60.0, 0.25, 0.85), Vector3.INF, clampf(0.75 + rel * 0.006, 0.8, 1.35)) # souffle du croisement
			x.d = d
		else: x.p.volume_linear = x.v * 0.4
		if not x.p.playing and monde > 0.3: x.p.play(randf() * 0.9)
		elif x.p.playing and monde < 0.02: x.p.stop()
