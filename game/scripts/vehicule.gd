class_name Vehicule extends RigidBody3D
## Véhicule physique : suspension par rayons (route), flottaison (eau), portance (air). Commandes de -1 à 1, remplies par le joueur ou par une IA.
signal choc(force: float, point: Vector3)
signal atterri(force: float)
var R: Conduite = Conduite.NEUTRE # caractère : celui du véhicule pour le joueur, neutre pour les autres
var derape := 0.0; var cap_v := Vector3.ZERO; var tourne := 0.0; var chute := 0.0 # dérapage tenu (0 à 1), direction précédente, vitesse de rotation de la trajectoire
const PK := 0.15
var sol := 0; var sol_essai := -1; var humide := 0.0; var smu: Array[float] = []; var gras: Array[float] = []; var sre: Array[float] = []; var smo: Array[float] = []; var sfl: Array[float] = []; var sbo: Array[float] = []; var sne: Array[float] = []; var sty: Array[int] = [] # nature du sol sous la voiture, puis sous chaque roue : adhérence, résistance, mollesse, flaque, boue (sols.gd)
var id := ""; var c: Dictionary; var d: Dictionary; var m: Modele; var genre := ""
var gaz := 0.0; var frein := 0.0; var dir := 0.0; var main := 0.0; var turbo := false; var tang := 0.0; var roul := 0.0; var lacet := 0.0; var monte := 0.0
var joueur := false:
	set(o): joueur = o; R = Conduite.pour(self) if o else Conduite.NEUTRE; derape = 0.0
var aide := 1.0; var vit := 0.0; var braq := 0.0; var derive := 0.0; var regime := 0.0; var rapport := 1; var coupe := 0.0; var au_sol := 0; var glisse := 0.0; var air := 0.0
var nitro := 1.0; var pousse := false; var en_vol := false; var moteur_on := true; var degats := 0.0; var surface := 0; var mouille := 0.0; var retourne := 0.0; var facteur := 1.0; var figer := false
var wp: Array[Vector3] = []; var wr: Array[float] = []; var wd: Array[bool] = []; var comp: Array[float] = []; var rot: Array[float] = []; var pat: Array[float] = []; var hit: Array[Vector3] = []; var hn: Array[Vector3] = []
var emp := 2.6; var det := 0.12; var deb := 0.30; var vtop := 60.0; var ratios: Array[float] = []; var cx := 0.4; var appui := 0.0; var inert := Vector3.ONE; var q := PhysicsRayQueryParameters3D.new(); var bosse := 0; var spool := 0.0; var flott: Array[Vector3] = []; var immerge := 0.0; var pente := Vector3.UP; var spin := 0.0; var cap_h := 0.0; var penche := 0.0; var amax := 8.0; var dur := false; var dernier_choc := 0.0; var kfrein := 1.0; var kturbo := 1.0
var eng: Engin = null; var vise := 0.0 # engin à mécanique propre (engin.gd) ; cap du regard, pour la soucoupe
var a_nitro := false; var sonne := 0.0; var sonne_t := 1.0; var tire := 0.0 # nitro installée ; temps restant après un gros choc (moteur coupé, pneus qui glissent) ; direction faussée

static func neuf(vid: String, lod := 0) -> Vehicule:
	var v := Vehicule.new(); v.id = vid; v.c = Catalogue.fiche(vid); v.d = Modele.data()[vid]; v.genre = v.c.genre; v._monter(lod); return v

func _monter(lod: int) -> void:
	m = Modele.neuf(id, lod); add_child(m); m.teinte(Color(c.c1), Color(c.c2), c.metal); m.arrache.connect(_arrache)
	mass = c.kg; collision_layer = 2; collision_mask = 1 | 2 | 4 | Piquets.LAMPADAIRE; continuous_cd = true; can_sleep = false; linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; linear_damp = 0.0; angular_damp = 0.05
	contact_monitor = true; max_contacts_reported = 4; var pm := PhysicsMaterial.new(); pm.friction = 0.25; pm.bounce = 0.12; physics_material_override = pm
	var L: float = d.l; var W: float = d.la; var H: float = d.h; vtop = c.vmax / 3.6; a_nitro = Catalogue.nitro(id) == 2
	for w: Dictionary in d.get("roues", []): wp.append(Vector3(w.p[0], w.p[1], w.p[2])); wr.append(w.r); wd.append(w.dir > 0)
	for a: Array in d.get("appuis", []): if genre in ["avion", "helico", "traineau", "vis"]: wp.append(Vector3(a[0], a[1], a[2])); wr.append(a[3]); wd.append(false)
	for i in wp.size(): comp.append(0.0); rot.append(0.0); pat.append(0.0); hit.append(Vector3.ZERO); hn.append(Vector3.UP); smu.append(1.0); gras.append(0.0); sre.append(0.01); smo.append(0.0); sfl.append(0.0); sbo.append(0.0); sne.append(0.0); sty.append(0); voile.append(0.0); sans.append(false); creve.append(false); coups_r.append(0.0)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	match genre if not genre in Engin.GENRES else "engin":
		"engin": pass
		"voiture", "quad":
			var zf := -1e9; var zr := 1e9; var zm := 0.0
			for p in wp: zf = maxf(zf, -p.z); zr = minf(zr, -p.z); zm += p.z / wp.size()
			emp = zf - zr; center_of_mass = Vector3(0, minf(0.34 + 0.10 * c.off, H * 0.33), zm + (0.05 if c.trans == 1 else -0.08)); det = lerpf(0.075, 0.24, c.off); deb = lerpf(0.13, 0.30, c.off); var y0 := maxf(0.16, wr[0] * 0.62); _coque([[L * 0.5 - 0.05, y0 + 0.12, H * 0.50, W * 0.40], [L * 0.30, y0, H * 0.60, W * 0.49], [-L * 0.36, y0, H * 0.62, W * 0.49], [-L * 0.5 + 0.05, y0 + 0.15, H * 0.62, W * 0.42]]); _carrosserie(L, W, H)
			appui = {5: 1.15, 4: 0.55, 3: 0.35}[int(c.etoiles)] * (2.6 if c.son == "f1" else (1.7 if id == "tempest" else 1.0)) * (1.0 - 0.7 * c.off)
		"moto":
			emp = absf(wp[0].z - wp[1].z); center_of_mass = Vector3(0, 0.46, 0.0); det = lerpf(0.09, 0.22, c.off); deb = lerpf(0.14, 0.30, c.off); _etrave(L * 0.37)
		"avion": center_of_mass = Vector3(0, (wp[0].y + 0.75) if wp.size() > 0 else 1.1, 0.15); det = 0.16; deb = 0.25; var bq := 0.18 if d.has("assiette") else 0.0; _boite(Vector3(1.1, 1.3 - bq * 2.0, L * 0.86), Vector3(0, H * 0.42 + bq, 0)); _boite(Vector3(W * 0.94, 0.16, 1.3), Vector3(0, H * 0.45, 0.2)); emp = 3.0
		"helico": center_of_mass = Vector3(0, H * 0.42, 0); det = 0.10; deb = 0.2; _boite(Vector3(W * 0.7, H * 0.5, L * 0.42), Vector3(0, H * 0.40, -L * 0.12)); _boite(Vector3(0.4, 0.5, L * 0.5), Vector3(0, H * 0.6, L * 0.32))
		"motovolante": center_of_mass = Vector3(0, 0.5, 0); _boite(Vector3(1.0, 0.55, L * 0.9), Vector3(0, 0.62, 0)); en_vol = true
		_:
			center_of_mass = Vector3(0, 0.12 if genre != "sousmarin" else 0.4, L * 0.04); _coque([[L * 0.5, 0.35, H * 0.40, W * 0.08], [L * 0.22, -0.22, H * 0.42, W * 0.46], [-L * 0.5, -0.30, H * 0.40, W * 0.48]])
			for z: float in [-0.40, 0.0, 0.40]: for x: float in [-0.40, 0.40]: flott.append(Vector3(x * W * (1.0 if z > -0.3 else 0.6), 0.0, z * L))
	if genre == "avion" and d.get("flotteurs", []).size() > 0: for a: Array in d.flotteurs: flott.append(Vector3(a[0], 0.1, a[2] * 1.6))
	var k := mass / 12.0; inert = Vector3(k * (L * L + 1.4), k * (L * L + W * W) * (0.92 if genre == "voiture" else 1.0), k * (W * W + 1.6)); if genre == "moto": inert = Vector3(k * 4.0, k * 3.4, k * 1.4)
	if genre == "marcheur": inert = Vector3(k * 14.0, k * 20.0, k * 12.0)
	elif genre == "attelage": inert = Vector3(k * 7.0, k * 5.2, k * 4.0)
	elif genre == "jetpack": inert = Vector3.ONE * k * 1.2
	inertia = inert; var n := int(c.rap); var g1 := 0.24 if n > 5 else 0.32
	for i in n: ratios.append(vtop * 1.02 * (pow(g1, 1.0 - float(i) / (n - 1)) if n > 1 else 1.0))
	cx = c.kw * Conduite.WATT / pow(vtop, 3.0); q.collision_mask = 1 | 2; q.exclude = [get_rid()]; q.hit_from_inside = false
	eng = Engin.pour(self)
func _etrave(l: float) -> void: ## moto : coque étroite en bas, pour pouvoir se coucher sans toucher le sol
	var P := PackedVector3Array(); for z: float in [-l, l]: for q: Vector2 in [Vector2(0.06, 0.40), Vector2(0.21, 0.66), Vector2(0.16, 0.98)]: P.append(Vector3(q.x, q.y, z * (1.0 if q.y < 0.9 else 0.8))); P.append(Vector3(-q.x, q.y, z * (1.0 if q.y < 0.9 else 0.8)))
	var h := ConvexPolygonShape3D.new(); h.points = P; var n := CollisionShape3D.new(); n.shape = h; add_child(n)
func _boite(s: Vector3, p: Vector3) -> void: var b := BoxShape3D.new(); b.size = s; b.margin = 0.03; var n := CollisionShape3D.new(); n.shape = b; n.position = p; add_child(n)
static var prof := {}
func _carrosserie(L: float, W: float, H: float) -> void: ## capot, toit et coffre suivent la vraie forme (hauteurs mesurées sur le modèle, tools/jeux/profils.json) : ni bord traversable, ni bosse invisible
	if prof.is_empty(): prof = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/profils.json"))
	if not prof.has(id): _boite(Vector3(W * 0.72, H * 0.42, L * 0.42), Vector3(0, H * 0.77, L * 0.04)); return
	var R: Array = prof[id]
	for m: Vector2i in [Vector2i(0, 5), Vector2i(5, 9), Vector2i(9, 14), Vector2i(14, 19)]:
		var P := PackedVector3Array()
		for i in range(m.x, m.y + 1):
			var z := (float(i) + 0.5) / 20.0 * L - L * 0.5; var y := float(R[i]) - 0.02; var w := W * lerpf(0.47, 0.36, smoothstep(H * 0.60, H * 0.95, y)) * (0.86 if i == 0 or i == 19 else 1.0); var b := minf(H * 0.42, y - 0.08); var c := minf(H * 0.60, y - 0.03)
			for sg: float in [-1.0, 1.0]: P.append(Vector3(sg * w, y, z)); P.append(Vector3(sg * W * (0.42 if i == 0 or i == 19 else 0.48), c, z)); P.append(Vector3(sg * W * 0.44, b, z))
		var h := ConvexPolygonShape3D.new(); h.points = P; var n := CollisionShape3D.new(); n.shape = h; add_child(n)
func _coque(S: Array) -> void: # sections [x avant, bas, haut, demi-largeur]
	var P := PackedVector3Array()
	for s: Array in S: for y: int in [1, 2]: for sg: float in [-1.0, 1.0]: P.append(Vector3(sg * s[3] * (0.94 if y == 1 else 1.0), s[y], -s[0]))
	var h := ConvexPolygonShape3D.new(); h.points = P; var n := CollisionShape3D.new(); n.shape = h; add_child(n)

func poser(p: Vector3, yaw: float) -> void:
	linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; global_transform = Transform3D(Basis(Vector3.UP, yaw), p); reset_physics_interpolation(); rapport = 1; braq = 0.0; for i in comp.size(): comp[i] = det
	if dr: dr.remise()
	if eng: eng.place()
func _physics_process(dt: float) -> void: Mes.deb(); _m_physics_process(dt); Mes.fin("vehic phys")
func _m_physics_process(dt: float) -> void:
	if figer or freeze: return
	var B := global_basis; vit = linear_velocity.dot(-B.z); var gl0 := glisse * float(joueur); glisse = 0.0; nitro = minf(nitro + dt * Conduite.NITRO_RECHARGE * kturbo + dt * 0.06 * gl0 * float(vit > 8.0), 1.0) if not pousse else nitro; pousse = false; coupe = maxf(coupe - dt, 0.0); sonne = maxf(sonne - dt, 0.0); if sonne <= 0.0: tire = move_toward(tire, 0.0, dt * 0.02) # après un choc, la direction tire un instant puis revient droite
	if genre == "voiture" and eng == null and (fuite > 0.0 or degats > Conduite.FEU_DEGATS or chauffe > 0.0 or feu > 0.0): _suites(dt)
	if ava == null and eng == null and genre in ["avion", "helico", "bateau"]: ava = Avaries.new(self)
	if ava: ava.pas(dt)
	match genre if eng == null else "engin":
		"engin": eng.phys(dt)
		"voiture", "quad", "moto":
			if en_vol: _vol(dt)
			else: _route(dt)
		"avion": _avion(dt)
		"helico": _helico(dt)
		"motovolante": _vol(dt)
		_: _eau(dt)
	if ava: ava.apres(dt)
	if joueur and eng == null and genre in ["voiture", "moto", "quad"]: Lave.bruler(self, dt)
	if genre in ["voiture", "quad", "moto", "attelage"]:
		var we := World.water_y(global_position.x, global_position.z); if not en_vol and global_position.y < we - 0.3 and _sous_eau(we): apply_central_force(Vector3.UP * mass * 9.81 * clampf((we - global_position.y) / 1.2, 0.0, 0.92) - linear_velocity * mass * 1.4); apply_torque(-angular_velocity * inert * 2.0); immerge += dt
		else: immerge = 0.0
func _sous_eau(we: float) -> bool: return World.height(global_position.x, global_position.z) < we - 0.4
func _couple(axe: Vector3, a: float) -> void: ## accélération angulaire autour d'un axe du monde
	var l := global_basis.transposed() * axe; apply_torque(global_basis * (l * inert) * a)

# --- route ---
func _susp(dt: float, i: int, k: float, z: float) -> float:
	var B := global_basis; var top := global_transform * (wp[i] + Vector3(0, deb + 0.5, 0)); var de := det * R.det; var L := deb + 0.5 + wr[i] * (0.52 if sans[i] else (0.84 if creve[i] else 1.0)) + de; q.from = top; q.to = top - B.y * L; var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty(): comp[i] = move_toward(comp[i], 0.0, dt * 2.0); return 0.0
	var x := clampf(L - top.distance_to(h.position), 0.0, L); hit[i] = h.position; hn[i] = h.normal; au_sol += 1; dur = h.collider is StaticBody3D and h.collider.collision_layer & 16 != 0
	if joueur or i == 0: # le joueur sent le sol roue par roue
		sty[i] = Sols.lire(hit[i], dur, c.off, sol_essai); smu[i] = Sols.mu; sre[i] = Sols.res; smo[i] = Sols.mou; sfl[i] = Sols.flaque; sbo[i] = Sols.boue; sne[i] = Sols.neige
		if joueur and Conduite.pilotage == 0 and smu[i] < 1.0: smu[i] = lerpf(smu[i], 1.0, Conduite.SIMPLE_SOL)
		if joueur: x = clampf(x + Sols.relief(hit[i]), 0.0, L)
		if not Sols.taches.is_empty(): var hu := Sols.huile(hit[i]); smu[i] *= 1.0 - Conduite.HUILE * hu; gras[i] = maxf(gras[i], minf(hu * 1.6, 1.0))
		if gras[i] > 0.0: gras[i] = maxf(gras[i] - linear_velocity.length() * dt / 16.0, 0.0) # l'huile s'use en une quinzaine de mètres
	else: sty[i] = sty[0]; smu[i] = smu[0]; sre[i] = sre[0]; smo[i] = smo[0]; sfl[i] = sfl[0]; sbo[i] = sbo[0]; sne[i] = sne[0]
	var vx := clampf((x - comp[i]) / dt, -9.0, 9.0); comp[i] = x
	var N := k * x + z * vx * (1.0 if vx > 0.0 else R.detente); var but := de + deb * 0.62; if x > but: N += k * 7.0 * (x - but)
	return clampf(N, 0.0, mass * 9.81 * 2.8) * (maxf(0.0, h.normal.dot(B.y)) if genre != "moto" else 1.0)
func _sous(t: int) -> void: sol = t; surface = Sols.FAMILLE[t]; humide = Sols.hum
var diag: PackedStringArray = []
var dr: DeuxRoues = null # moto : roues levées, chute, figures
var ava: Avaries = null # avions, hélicoptères, bateaux : vent, pannes, amarres
signal avarie(titre: String, detail: String)
signal chute_moto(sorte: String)
signal figure(nom: String, detail: String)
func _route(dt: float) -> void:
	var B := global_basis; var up := B.y; var fwd := -B.z; var com := global_transform * center_of_mass; var v := linear_velocity; var w := angular_velocity; var vs := v.length(); var n := wp.size(); var bike := genre == "moto"; var g := 9.81
	if bike and dr == null: dr = DeuxRoues.new(self)
	if bike and dr.couche != 0.0: dr.par_terre(dt); return
	derive = atan2(v.dot(B.x), maxf(absf(vit), 3.0)) if vs > 3.0 else 0.0
	var so := clampf(sonne / sonne_t * 1.6, 0.0, 1.0); var glis := joueur and not bike and main > 0.1 and absf(dir) > 0.1 and vit > 6.0
	var smax := minf(0.62, atan(emp * c.grip * g * 1.1 / maxf(vit * vit, 1.0)) + 0.125); var cible := dir * smax + (tire + fausse) * minf(vs / 15.0, 1.0)
	if bike: var tr := atan(emp * -w.y / maxf(vit, 3.0) / maxf(up.y, 0.4)); cible = lerpf(dir * 0.5, clampf(tr, -0.5, 0.5), smoothstep(3.0, 9.0, vit)) # la roue avant suit le virage : c'est l'inclinaison qui fait tourner
	elif au_sol > 0 and vs > 7.0 and vit > 0.0: cible += clampf(derive * 0.72 * aide * lerpf(minf(Conduite.CAP_DOUX / vit, 1.0), 1.0, smoothstep(0.07, 0.20, absf(derive))), -0.55, 0.55) # petit angle à grande vitesse : l'aide corrige moins, sinon la voiture zigzague après chaque coup de volant
	braq = lerpf(braq, clampf(cible, -0.7, 0.7), 1.0 - exp(-dt * (30.0 if bike else (R.volant if absf(dir) > 0.05 else R.volant + 3.0))))
	var kk := mass * g / (n * det * R.det); var zz := 2.0 * R.amorti * sqrt(kk * mass / n); au_sol = 0; var N: Array[float] = []; for i in n: N.append(_susp(dt, i, kk, zz))
	if not bike: for i in range(0, n - 1, 2): var a := (comp[i] - comp[i + 1]) * kk * R.barre; if N[i] > 0.0: N[i] = maxf(N[i] + a, 0.0); if N[i + 1] > 0.0: N[i + 1] = maxf(N[i + 1] - a, 0.0)
	if abime: _roues_abimees()
	# surface
	if pn != 0.0: for i in n: smu[i] *= lerpf(1.0 - pn * pn * 0.0016 - pn * 0.002, 1.0 - pn * 0.028, minf(smo[i], 1.0)); sre[i] *= 1.0 + pn * lerpf(-0.05, 0.06, minf(smo[i], 1.0)) # sur la route, la bonne pression est au milieu ; en terrain mou, un pneu dégonflé s'étale
	if frotte > 0.0: for i in n: sre[i] += frotte * minf(smo[i], 1.0) # voiture trop basse : le ventre frotte
	var gp := global_position; var sg := 0.0; var pk := 0.0; var ns := 0
	for i in n: if N[i] > 0.0: sg += smu[i]; pk += smo[i]; ns += 1
	if ns > 0: sg /= ns; pk = PK * (1.0 + 0.9 * pk / ns); _sous(sty[0] if N[0] > 0.0 else sty[n - 1])
	else: sg = 0.8; pk = PK
	var lac := 0.0 # moto : vitesse de lacet voulue
	if bike:
		var lm: float = c.grip * sg * g; amax = minf(lm * 0.98, vit * vit * 0.55 / emp); penche = lerpf(penche, (clampf(atan(dir * amax / g), -R.incl, R.incl) * (1.0 - 0.7 * minf(absf(dr.ang) * 3.0, 1.0)) if vit > 0.0 else 0.0), 1.0 - exp(-dt * R.couche)); var ad := g * tan(penche); lac = ad * R.vire / maxf(vit, 1.5) if vit > 0.5 else vit * tan(dir * 0.5) / emp
		if vit > 4.0: lac += (pk * 0.6366 * asin(clampf(ad / (lm * 1.03), -0.96, 0.96)) + derive) * 3.6 * smoothstep(4.0, 12.0, vit) * (1.0 - 0.75 * main)
	if bike and OS.has_environment("DIAG") and Engine.get_physics_frames() % 24 == 0 and vit > 22.0 and diag.size() < 40: diag.append("dir%.2f am%.1f pen%.2f roul%.2f lac%.2f w%.2f der%.3f braq%.3f v%.0f N%.0f/%.0f" % [dir, amax, penche, atan2(-B.x.y, up.y), lac, -w.y, derive, braq, vit, N[0], N[1]]); if diag.size() == 40: print("\n".join(diag))
	if bike:
		dr.pied = move_toward(dr.pied, float(joueur and vs < 1.4 and gaz < 0.15 and au_sol > 0), dt * 4.0); if au_sol > 0: dr.roule(dt, c.grip * sg * g, g * tan(atan2(-B.x.y, maxf(up.y, 0.2))), N); if dr.couche != 0.0: return
	if R.tenue > 0.0 and not bike: _transfert(dt, vs)
	# moteur
	var reverse := false; var gz := gaz * facteur; var fr := frein
	if vit < 1.0 and fr > 0.1 and gz < 0.1: gz = -fr * 0.55; fr = 0.0; reverse = true
	elif vit < -1.0 and gz > 0.1: fr = 1.0; gz = 0.0
	var tenu := joueur and absf(gaz) < 0.05 and frein < 0.05 and main < 0.1 and absf(vit) < Conduite.FREIN_COTE
	if vs < 0.6 and absf(gaz) < 0.05 and frein < 0.05 or tenu: fr = 1.0
	if not moteur_on or feu > 0.5 or brule > 0.4: gz = 0.0 # moteur en feu ou brûlé
	if not reverse or so > 0.6: gz *= 1.0 - so
	var av := absf(vit); regime = clampf(av / ratios[rapport - 1], 0.0, 1.05)
	if ratios.size() > 1 and coupe <= 0.0 and not reverse:
		if regime > 0.965 and rapport < ratios.size() and gz > 0.1: rapport += 1; coupe = 0.10 if c.etoiles >= 5 else 0.17
		elif rapport > 1 and av < ratios[rapport - 2] * (0.72 if gz > 0.6 else 0.56): rapport -= 1; coupe = 0.05
	if not moteur_on: turbo = false
	if turbo and nitro > 0.02 and gaz > 0.2 and au_sol > 0 or turbo and c.fusee > 0 and nitro > 0.02: pousse = true; nitro = maxf(nitro - dt * (0.16 if c.fusee > 0 else 0.24), 0.0)
	var tq := (0.80 + 0.48 * regime - 0.28 * regime * regime) if ratios.size() > 1 else 1.0; var pw: float = c.kw * Conduite.WATT * facteur * (1.0 - 0.45 * smoothstep(0.25, 1.0, degats)); var F := signf(gz) * absf(gz) * minf(pw * tq * (1.0 - kb * 0.024 * (1.0 - smoothstep(0.35, 0.85, av / vtop))) / maxf(av, 5.5), mass * g * (float(Conduite.DEPART[clampi(int(c.etoiles) - 3, 0, 2)]) if not bike else 1.15)); if coupe > 0.0: F *= 0.15
	if reverse: F *= clampf(1.0 - av / 13.0, 0.0, 1.0)
	elif av > vtop * (1.0 if not pousse else 1.10): F *= 0.0
	if pousse: F += mass * 10.0 if c.fusee > 0 else minf(pw * Conduite.NITRO_PUISSANCE / maxf(av, 8.0), mass * Conduite.NITRO_MAX)
	if absf(gz) < 0.05 and au_sol > 0 and av > 1.0: F -= signf(vit) * mass * 0.55
	var pil := Conduite.pilotage if joueur and not bike else 1; var tr: float = c.trans; var share := 1.0 / n if tr == 2 else 2.0 / n; if bike: share = 1.0
	pente = Vector3.ZERO; var hl := B.y * (center_of_mass.y * (R.bras_t if not bike else 1.0)); var ht := B.y * (center_of_mass.y * (R.bras_r if not bike else 1.0)); var ab := 1.05
	for i in n:
		if N[i] <= 0.0: rot[i] += (vit / wr[i] + (F * 0.004 if not wd[i] else 0.0)) * dt; pat[i] = 0.0; continue
		pente += hn[i]; var av_ := wd[i] if not bike else i == 0; var f := fwd.rotated(up, -braq) if av_ else fwd; f = (f - hn[i] * f.dot(hn[i])).normalized(); var r := f.cross(hn[i]); var pv := v + (w.cross(hit[i] - com) if not bike else (Vector3.UP * w.y).cross(fwd * (hit[i] - com).dot(fwd))); var vl := pv.dot(f); var vt := pv.dot(r)
		var mu: float = c.grip * smu[i] * (1.0 - (0.18 + 0.42 * smoothstep(17.0, 36.0, vs)) * sfl[i]) * (R.arriere * (1.0 - Conduite.DERAPE_ALLEGE * allege) if not av_ else 1.0); var mw := N[i] / g; var s := atan2(absf(vt), absf(vl) + 1.2) / (PK * (1.0 + 0.9 * smo[i])); var cv := sin(minf(s, 1.0) * PI * 0.5) if s < 1.0 else lerpf(1.0, lerpf(0.80, 0.97, smo[i]), 1.0 - exp(-(s - 1.0) * 0.45)); var mot: bool = (tr == 2 or (tr == 1 and not av_) or (tr == 0 and av_)) and not sans[i]; var fx := F * share if mot else 0.0
		if fr > 0.0: fx -= signf(vl) * minf(fr * mu * N[i] * ab * kfrein * (fr_av if av_ else fr_ar), absf(vl) * mw / dt * 0.45)
		var lat := 1.0
		if main > 0.1 and not av_ and not bike: fx = -signf(vl) * minf(mu * N[i] * 0.42 * (1.0 - 0.55 * gaz * float(joueur)), absf(vl) * mw / dt * 0.4); lat = 0.56
		elif main > 0.1 and bike and not av_: fx = -signf(vl) * minf(mu * N[i] * 0.6, absf(vl) * mw / dt * 0.4); lat = 0.75
		fx -= signf(vl) * minf((sre[i] + 0.10 * sfl[i] * smoothstep(8.0, 30.0, vs)) * N[i], absf(vl) * mw / dt * 0.4); var mx := mu * N[i]
		if pil == 0 and main < 0.1 and derape < 0.05: var cap := mx * (0.80 if absf(dir) > 0.15 else 0.96) * (kfrein if fr > 0.0 else 1.0); fx = clampf(fx, -cap, cap) # conduite simple : ni roues bloquées, ni patinage
		elif pil == 2 and fr > 0.92 and main < 0.1 and vs > 4.0: lat *= 0.45; fx *= 0.86 # conduite réaliste : frein à fond, les roues se bloquent et la voiture file tout droit
		var ux := absf(fx) / maxf(mx * (kfrein if fr > 0.0 else 1.0 if main > 0.1 else (1.30 if tr == 2 else 1.55) * R.motrice), 1.0); pat[i] = 0.0
		if ux > 1.0: pat[i] = minf(ux - 1.0, 2.0); fx = fx / ux * 0.96; ux = 0.94; if pil == 2 and mot and fr <= 0.0: lat *= 1.0 - 0.30 * minf(pat[i], 1.0)
		lat *= sqrt(maxf(1.0 - ux * ux * 0.80, 0.12)) * lerpf(1.0, Conduite.DERAPE_FREIN, derape) * (1.0 - 0.45 * so); var fy := -signf(vt) * minf(mx * cv * lat * (R.vire if bike else 1.0), absf(vt) * mw / dt * 0.42); if s > 1.1 and absf(vt) > 1.6: glisse = maxf(glisse, minf((s - 1.0) * 0.5, 1.0) * minf(absf(vt) / 5.0, 1.0))
		if pat[i] > 0.15 and vs > 0.5: glisse = maxf(glisse, minf(pat[i], 1.0) * 0.8)
		if main > 0.1 and not av_ and av > 4.0: glisse = maxf(glisse, 0.7 if joueur else 0.4)
		var pa := hit[i] - gp
		if bike: var rh := fwd.cross(Vector3.UP).normalized(); pa -= rh * (pa - (com - gp)).dot(rh) # la poussée du sol passe par le centre de gravité : l'équilibre est géré plus bas
		apply_force(hn[i] * N[i], pa); if bike: apply_force(f * fx + r * fy, com - gp)
		else:
			if tenu: fx += clampf(f.y * mass * g / n, -mx, mx) # retenue en côte
			apply_force(f * fx, hit[i] + hl - gp); apply_force(r * fy, hit[i] + ht - gp)
		rot[i] += (vl / wr[i] * (0.0 if main > 0.1 and not av_ and av > 3.0 else 1.0) + (pat[i] * signf(F) * 42.0 if mot else 0.0)) * dt
	# air et assistances
	var kt := float(au_sol) / n; apply_central_force(-v * vs * (cx + (0.35 if fr > 0.5 and c.etoiles >= 5 else 0.0)) - up * appui * mass * g * minf(vs * vs / 4900.0, 1.6) * kt)
	if kt > 0.0:
		pente = pente.normalized(); if bike and air > 0.0: dr.atterrit(pente); if dr.couche != 0.0: return
		air = 0.0; var yr := vit * tan(braq) / emp; var lim: float = c.grip * sg * g * 1.12 / maxf(vs, 4.0); yr = clampf(yr, -lim, lim) if not bike else clampf(lac, -2.6, 2.6); var er := -yr - w.dot(up); if not bike: _couple(up, er * R.lacet * float(Conduite.AIDE_LACET[pil]) * (1.0 - 0.8 * allege) * kt * (1.0 - 0.72 * minf(glisse + main, 1.0)) * (1.0 - derape) * (1.0 - 0.85 * so) * (0.0 if glis else 1.0))
		if not bike and up.y > 0.7: apply_central_force(-B.x * clampf(pente.dot(B.x), -0.09, 0.09) * mass * g * kt * (1.0 - derape) * (1.0 - so) * (1.0 - minf(main, 1.0))) # route penchée sur le côté : les pneus retiennent la voiture, elle ne glisse pas vers le bas
		if R.tenue > 0.0 and not bike: _derape(dt, up, kt * (1.0 - so), vs, c.grip * sg * g * Conduite.DERAPE_VIRE, glis)
		if chute > 0.0: atterri.emit(chute); chute = 0.0
		if main > 0.1 and vs > 5.0 and not glis: _couple(up, -dir * 1.5 * kt * clampf(1.0 - absf(derive) * 1.1, 0.0, 1.0))
		var ld := 0.62 if main > 0.1 else (0.50 if gaz > 0.5 else 0.30); if bike: ld = 0.16 if main < 0.1 else 0.42
		if derape > 0.0: ld = lerpf(ld, R.angle + 0.18, derape)
		if so > 0.0: ld = lerpf(ld, 3.2, so) # sonnée : plus rien ne redresse la voiture, elle peut partir en toupie
		if absf(derive) > ld and vit > 2.0: _couple(up, -(derive - signf(derive) * ld) * (16.0 if pil < 2 else 10.0) * kt - w.dot(up) * 2.2 * kt)
		if bike: # équilibre : la moto se couche dans le virage
			var la := penche - 0.075 * dr.pied; var tu := (pente.lerp(Vector3.UP, 0.75).normalized()).rotated(fwd, la); var ax := up.cross(tu); var ew := Vector3.UP * -yr - w; _couple(fwd, ax.dot(fwd) * 150.0 + ew.dot(fwd) * 20.0); var pi := B.x.dot(up.cross(pente.rotated(B.x.normalized(), dr.ang) if dr.leve != 0 else pente)); _couple(B.x, clampf(pi, -0.5, 0.5) * 60.0 + (ew.dot(B.x) + dr.va) * 9.0 + dr.ff); _couple(up, ew.dot(up) * 7.0)
		elif tonneau <= 0.0: _tremplin(up, w.dot(fwd), kt, vs); _couple(fwd, -w.dot(fwd) * 2.2); _couple(B.x, -w.dot(B.x) * 1.6)
	else:
		derape = 0.0; if joueur and air > 0.3: chute = clampf(-v.y / 14.0, 0.12, 1.0)
		air += dt; if not bike and tonneau <= 0.0 and air < 0.1: _tremplin(up, w.dot(fwd), 0.0, vs)
		if tonneau <= 0.0: _couple(B.x, (gaz - frein) * -1.6 * (1.0 if joueur else 0.0) - w.dot(B.x) * 1.4); _couple(fwd, dir * 2.4 * (1.0 if joueur else 0.0) - w.dot(fwd) * 1.4); _couple(up, -w.dot(up) * 0.8)
		var fig := bike and dr.vole(dt, up, w)
		if air > 0.25 and tonneau <= 0.0 and not fig: var nn := World.normal(gp.x + v.x * 0.4, gp.z + v.z * 0.4, 4.0); var a2 := up.cross(nn.lerp(Vector3.UP, 0.4)); _couple(a2.normalized(), a2.length() * (3.2 if not bike else 9.0))
	if tonneau > 0.0: _roule(dt, w.dot(fwd), vs)
	elif not bike and genre == "voiture" and kt > 0.4 and vs > 17.0 and absf(derive) > 1.15 and absf(v.dot(B.x)) > Conduite.TONNEAU * 1.3 and surface > 0 and smo[0] > 0.0: _faucher(signf(v.dot(B.x)), v) # en travers dans la terre : les roues s'enfoncent
	if releve > 0.0: _relever(dt, up)
	elif up.y < 0.25 and vs < 4.0: retourne += dt
	else: retourne = 0.0
	if retourne > (1.6 if bike or solide else 2.4):
		if bike or solide: redresser()
		else: retourne = 0.0; releve = 2.2
func _transfert(dt: float, vs: float) -> void: ## l'arrière s'allège quand le poids part vers l'avant ou d'un côté à l'autre : freiner en tournant, lever le pied, ou donner un coup de volant à l'opposé puis dans le virage
	gaz_f = lerpf(gaz_f, gaz, 1.0 - exp(-dt * 2.2)); dir_f = lerpf(dir_f, dir, 1.0 - exp(-dt * 1.8)); var ap := maxf(maxf(frein * 0.62, clampf(gaz_f - gaz, 0.0, 1.0) * 0.75), clampf(absf(dir - dir_f) - 0.75, 0.0, 1.0) * 1.3)
	var t := clampf(ap, 0.0, 1.0) * smoothstep(0.35, 0.9, absf(dir)) * smoothstep(9.0, 16.0, vs) * R.tenue * fr_al * (1.0 if Conduite.pilotage > 0 else 0.35); allege = lerpf(allege, t, 1.0 - exp(-dt * (9.0 if t > allege or absf(dir) < 0.3 or dir * -derive < -0.05 else 2.4)))
var allege := 0.0; var gaz_f := 0.0; var dir_f := 0.0; var cote := 0.0; var but_f := 0.0 # arrière allégé (0 à 1) ; côté du dérapage ; angle visé, lissé : la caisse a du poids
func _derape(dt: float, up: Vector3, kt: float, vs: float, adh: float, glis: bool) -> void: ## Lancer : frein à main, freinage en virage, lever de pied, appel-contre-appel ou gros coup de gaz. Tenir : l'accélérateur ouvre l'angle et élargit, lever un peu resserre. Volant : dans le virage = plus d'angle, contre-braquer = moins, contre-braquer à fond sur les gaz = la voiture bascule de l'autre côté. Finir : lâcher les gaz ou remettre droit
	var vn := linear_velocity.normalized() if vs > 3.0 else Vector3.ZERO; tourne = lerpf(tourne, up.dot(cap_v.cross(vn)) / dt, 1.0 - exp(-dt * 14.0)) if cap_v != Vector3.ZERO and vn != Vector3.ZERO else 0.0; cap_v = vn
	var ad := absf(derive); var sens := signf(derive); if derape < 0.05 or ad > 0.05 and sens != cote and -dir * sens > -0.2: cote = sens
	var vers := -dir * cote; var bascule := vers < -0.75 and gaz > 0.35 and derape > 0.3 # 1 : volant dans le virage, -1 : contre-braquage
	if vit < 7.0 or main < 0.1 and not bascule and (gaz < 0.18 and frein < 0.1 or ad < 0.07 and (vers < 0.3 or gaz < 0.35) or vers < -0.5 and ad < 0.20): derape = move_toward(derape, 0.0, dt * (1.6 if ad > 0.12 else 3.0))
	elif ad > 0.14 and (main > 0.1 or Conduite.pilotage > 0 and ad > lerpf(0.24, 0.12, minf(allege * 1.6, 1.0)) and gaz > 0.35 and vers > -0.2): derape = move_toward(derape, 1.0, dt * 6.0)
	if allege > 0.12 and not glis and main < 0.1 and derape < 0.9: var k := minf(allege * 1.8, 1.0) * (1.0 - derape); var bl := -dir * (0.10 + 0.34 * R.angle); if (bl - derive) * -dir > 0.0: _couple(up, (tourne + (bl - derive) * Conduite.DERAPE_TENUE - angular_velocity.dot(up)) * 9.0 * k * kt) # l'arrière décroche et part vers l'extérieur
	var vire := 0.0 # vitesse de rotation voulue de la trajectoire : les pneus avant continuent de tirer la voiture vers l'intérieur du virage
	if glis:
		var bm := -signf(dir) * lerpf(0.55, 1.0, absf(dir)) * (0.34 + 0.52 * R.angle); but_f = derive; _couple(up, (tourne + (bm - derive) * Conduite.DERAPE_TENUE - angular_velocity.dot(up)) * 10.0 * kt); vire = -dir * smoothstep(0.0, 0.16, ad)
	elif derape > 0.0 and main < 0.1: vire = sens * derape * clampf(0.42 + 0.62 * -dir * sens, 0.0, 1.0) * smoothstep(0.04, 0.17, ad) * (lerpf(1.10, 0.98, gaz) + 0.12 * frein)
	if vire != 0.0 and vn != Vector3.ZERO: var man := (vire * adh / maxf(vs, 7.0) - tourne) * signf(vire); if man > 0.0: apply_central_force(up.cross(vn) * signf(vire) * mass * minf(man * vs * Conduite.DERAPE_MORD, adh * 1.05) * kt)
	if derape > 0.0 and main < 0.1:
		var but := cote * R.angle * R.tenue * (clampf(0.64 + (0.36 if vers > 0.0 else 0.60) * vers, 0.0, 1.0) * lerpf(0.42, 1.0, gaz) * smoothstep(0.02, 0.18, gaz + frein) + 0.12 * frein); if bascule: but = -cote * R.angle * R.tenue * 0.72
		but_f = lerpf(but_f, but, 1.0 - exp(-dt * (4.5 + R.volant * 0.35))); _couple(up, (tourne + (but_f - derive) * Conduite.DERAPE_TENUE * (1.35 if bascule else 1.0) - angular_velocity.dot(up)) * 10.0 * derape * kt); glisse = maxf(glisse, derape * smoothstep(0.10, 0.35, ad) * 0.85)
		var pa := derape * smoothstep(0.12, 0.40, ad) * gaz; regime = minf(regime + 0.30 * pa, 1.04) # les roues motrices patinent : le moteur monte dans les tours et la gomme fume
		for i in wp.size(): if N_sol(i) and (c.trans == 2 or wd[i] == (c.trans == 0)): pat[i] = maxf(pat[i], pa * 0.7); rot[i] += pa * 22.0 * dt
	elif not glis: but_f = derive
func N_sol(i: int) -> bool: return comp[i] > 0.002
# --- tonneaux ---
var tonneau := 0.0; var tours := 0.0; var releve := 0.0; var toit := 0.0; var v_av := Vector3.ZERO # temps restant sans aide à l'équilibre ; tours faits ; temps restant pour se relever ; toit enfoncé, en mètres ; vitesse juste avant le choc
signal culbute
var racle := Vector3.ZERO; var racle_t := 0.0 # endroit où la caisse frotte par terre pendant un tonneau
var elan := Vector3.ZERO; var elan_w := Vector3.ZERO; var elan_t := 0.0 # le temps de passer par-dessus l'obstacle, la caisse garde sa vitesse
func _peut_rouler() -> bool: return genre == "voiture" and eng == null and not en_vol and not solide and tonneau <= 0.0 and releve <= 0.0 and immerge <= 0.0
func _faucher(sg: float, va: Vector3) -> void: ## les roues butent de côté : la caisse passe par-dessus
	if not _peut_rouler(): return
	var r := global_basis.x * sg; var l := va.dot(r); var f := -global_basis.z; tonneau = 5.0; tours = 0.0; retourne = 0.0
	linear_velocity = r * l * 0.66 + f * va.dot(f) * 0.85 + Vector3.UP * clampf(1.6 + l * 0.085, 2.2, 4.6); angular_velocity = f * sg * clampf(l * 0.23, 3.4, 6.8) + f.cross(Vector3.UP) * randf_range(-0.5, 0.5) + Vector3.UP * randf_range(-0.6, 0.6); elan = linear_velocity; elan_w = angular_velocity; elan_t = 0.16; culbute.emit()
func _tremplin(up: Vector3, rw: float, kt: float, vs: float) -> void: ## deux roues d'un même côté montées haut et vite : la voiture bascule
	if vs < 17.0 or kt > 0.5 or not _peut_rouler(): return
	var f := -global_basis.z; var p := global_position; var nn := World.normal(p.x, p.z, 4.0) if sol_essai < 0 else Vector3.UP; var pen := up.cross(nn).dot(f) * -1.0 # penchée par rapport au terrain, vers la droite si positif
	if absf(pen) < 0.24 or rw * pen < 0.0 or absf(rw) < 0.7: return
	tonneau = 5.0; tours = 0.0; angular_velocity += f * signf(pen) * 2.4; linear_velocity.y = maxf(linear_velocity.y, 2.6); culbute.emit()
func _roule(dt: float, rw: float, vs: float) -> void: ## pendant le tonneau, rien ne redresse ; la tôle accroche le sol et freine peu à peu
	if elan_t > 0.0: elan_t -= dt; linear_velocity = Vector3(elan.x, elan.y - (0.16 - elan_t) * 9.8, elan.z); angular_velocity = elan_w * smoothstep(0.17, 0.03, elan_t) # elle monte d'abord, sinon le flanc plonge et reste contre la bordure
	linear_velocity.y = minf(linear_velocity.y, 5.2); angular_velocity = angular_velocity.limit_length(9.0) # les ressorts des roues ne catapultent pas la voiture
	tours += rw * dt / TAU; tonneau -= dt; physics_material_override.friction = 0.55 if global_basis.y.y > -0.6 else 0.95; if elan_t <= 0.0 and (vs < 2.0 and absf(rw) < 0.8 or au_sol >= 3 and global_basis.y.y > 0.85 and absf(rw) < 1.6): tonneau = 0.0
	if tonneau <= 0.0: tonneau = 0.0; physics_material_override.friction = 0.25
func _relever(dt: float, up: Vector3) -> void: ## couchée ou sur le toit : elle se remet sur ses roues en roulant, sans saut d'image
	releve -= dt; var a := up.angle_to(Vector3.UP); var f := -global_basis.z; if a < 0.22: releve = 0.0; angular_velocity *= 0.3; return
	if releve <= 0.0: redresser(); return
	if joueur and (gaz > 0.3 or frein > 0.3): releve -= dt
	var ax := up.cross(Vector3.UP); if ax.length() < 0.25: ax = f
	var p := global_position; q.from = p + Vector3.UP * 1.2; q.to = p - Vector3.UP * 4.0; var h := get_world_3d().direct_space_state.intersect_ray(q); var so: float = h.position.y if not h.is_empty() else p.y - 0.5
	angular_velocity = ax.normalized() * clampf(a * 3.2, 0.9, 3.0); linear_velocity = Vector3(linear_velocity.x * 0.9, clampf((so + 0.2 + float(d.la) * 0.5 * sin(minf(a, PI)) + float(d.h) * 0.8 * float(a > PI * 0.5) * -cos(a) - p.y) * 6.0, -3.0, 3.0), linear_velocity.z * 0.9)
func redresser() -> void:
	if dr: dr.remise()
	releve = 0.0; tonneau = 0.0; retourne = 0.0; var f := -global_basis.z; f.y = 0.0; f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD; var p := global_position; p.y = (p.y if World.en_tunnel(p) else maxf(p.y, World.height(p.x, p.z))) + 1.0; linear_velocity *= 0.2; angular_velocity = Vector3.ZERO; global_transform = Transform3D(Basis.looking_at(f), p); reset_physics_interpolation()

# --- eau ---
func _flotte(k_amort: float, prof: float) -> float:
	var s := 0; var gp := global_position; var com := global_transform * center_of_mass
	for p in flott:
		var wpos := global_transform * p; var h := World.vague(wpos.x, wpos.z) - wpos.y
		if h > -0.05: s += 1; var pv := linear_velocity + angular_velocity.cross(wpos - com); apply_force(Vector3.UP * (mass * 9.81 / flott.size() * clampf((h + 0.05) / prof, 0.0, 3.2) - pv.y * mass / flott.size() * k_amort), wpos - gp)
	return float(s) / flott.size()
func _eau(dt: float) -> void:
	var B := global_basis; var up := B.y; var v := linear_velocity; var w := angular_velocity; var vs := v.length(); var gp := global_position; var P: float = c.kw * 900.0 * facteur * (ava.moteur if ava else 1.0); var ti: float = d.get("tirant", 0.3); braq = lerpf(braq, dir, 1.0 - exp(-dt * 7.0 / R.inertie)); au_sol = 0
	if turbo and nitro > 0.02 and gaz > 0.2: pousse = true; nitro = maxf(nitro - dt * 0.2, 0.0)
	var F := gaz - frein * 0.45; regime = clampf(0.25 + 0.75 * absf(F) * clampf(0.4 + vs / vtop, 0.0, 1.0), 0.0, 1.0); derive = atan2(v.dot(B.x), maxf(absf(vit), 3.0)) if vs > 3.0 else 0.0
	if genre == "sousmarin":
		var we := World.water_y(gp.x, gp.z); var pr := we - gp.y; immerge = clampf(pr / 1.2, 0.0, 1.0); var vy := monte * lerpf(5.5, 11.0, smoothstep(12.0, 45.0, pr)); if pr < 0.6 and monte > -0.1: vy = (we - 0.55 + (World.vague(gp.x, gp.z) - we) - gp.y) * 2.0
		if pr > -0.3: apply_central_force(Vector3.UP * mass * (9.81 + clampf(vy - v.y, -4.0, 4.0) * 2.2) + -B.z * F * mass * 5.0 - B.x * v.dot(B.x) * mass * 1.8 - -B.z * vit * absf(vit) * mass * 5.0 / (vtop * vtop)); _couple(up, (-braq * 0.9 - w.dot(up)) * 4.0)
		var tu := Vector3.UP.rotated(B.x, clampf(v.y * 0.06, -0.35, 0.35)); var ax := up.cross(tu); _couple(ax.normalized() if ax.length() > 0.001 else up, ax.length() * 14.0); _couple(B.x, -w.dot(B.x) * 5.0); _couple(B.z, -w.dot(B.z) * 5.0); return
	if genre == "aeroglisseur":
		var we := maxf(World.vague(gp.x, gp.z) if World.water_y(gp.x, gp.z) > World.height(gp.x, gp.z) else -999.0, World.height(gp.x, gp.z)); var ht := gp.y - we; var tch := smoothstep(0.9, 0.2, ht)
		if tch > 0.0: apply_central_force(Vector3.UP * mass * clampf(9.81 + (0.32 - ht) * 34.0 - v.y * 7.0, 0.0, 40.0)); var nn := World.normal(gp.x, gp.z, 3.0) if World.height(gp.x, gp.z) > World.water_y(gp.x, gp.z) else Vector3.UP; var a := up.cross(nn); _couple(a.normalized() if a.length() > 0.001 else up, a.length() * 30.0)
		apply_central_force(-B.z * F * minf(P / maxf(absf(vit), 9.0), mass * 9.0) - B.x * v.dot(B.x) * mass * 0.75 * tch - v * mass * 0.05 * tch - v * vs * P / pow(vtop, 3.0)); _couple(up, (-braq * 1.35 * R.agile - w.dot(up)) * 3.2); _couple(B.x, -w.dot(B.x) * 5.0); _couple(B.z, -w.dot(B.z) * 5.0); immerge = tch; return
	immerge = _flotte(2.6, ti * 1.0); var pl := clampf(absf(vit) / (vtop * 0.45), 0.0, 1.0)
	if immerge > 0.0:
		var fw := -B.z; fw.y *= 0.25; fw = fw.normalized(); var js: bool = genre == "bateau" and c.son == "jetski"; apply_central_force(fw * F * minf(P * 0.82 / maxf(absf(vit), 7.0), mass * 7.5) * minf(immerge * 1.6, 1.0) + (fw * mass * 5.0 if pousse else Vector3.ZERO)); apply_central_force(-B.x * v.dot(B.x) * mass * (1.5 if js else 2.3) / R.inertie * immerge - Vector3(v.x, 0, v.z) * vs * P * 0.82 / pow(vtop, 3.0) * immerge - Vector3(v.x, 0, v.z) * mass * 0.10 * immerge)
		var yr := braq * lerpf(0.55, 1.5 if js else 0.95, pl) * clampf(absf(vit) / 5.0, 0.15 if gaz > 0.1 else 0.0, 1.0) * signf(vit + 0.5) * R.agile; _couple(up, (-yr - w.dot(up)) * 4.5 * immerge); _couple(-B.z, (braq * 0.42 * R.gite * pl - asin(clampf(-B.x.y, -1.0, 1.0))) * 9.0 - w.dot(-B.z) * 3.4); _couple(B.x, (0.085 * pl * (1.0 - pl * 0.55) + 0.02 - asin(clampf(-B.z.y, -1.0, 1.0))) * 6.0 * pl - w.dot(B.x) * 2.4); apply_central_force(Vector3.UP * mass * 1.6 * pl)
	else: _couple(B.x, -w.dot(B.x) * 1.2); _couple(B.z, -w.dot(B.z) * 1.5); _couple(up, -w.dot(up))

# --- air ---
func _train(dt: float, fr: float) -> void:
	au_sol = 0; var n := wp.size(); if n == 0: return
	var kk := mass * 9.81 / (n * det * R.det); var zz := 2.0 * 0.5 * sqrt(kk * mass / n); var com := global_transform * center_of_mass
	for i in n:
		var N := _susp(dt, i, kk, zz); if N <= 0.0: continue
		var pv := linear_velocity + angular_velocity.cross(hit[i] - com); var f := -global_basis.z; f = (f - hn[i] * f.dot(hn[i])).normalized(); var r := f.cross(hn[i]); var mw := N / 9.81; apply_force(hn[i] * N, hit[i] - global_position); apply_central_force(-r * clampf(pv.dot(r) * mw / dt * 0.3, -N * 0.9, N * 0.9) - f * clampf(pv.dot(f) * mw / dt * 0.3, -N * (0.02 + fr * 0.7), N * (0.02 + fr * 0.7)))
var decroche := 0.0; var charge_g := 1.0; var buffet := 0.0; var t_air := 0.0; var man_r := 0.0; var man_t := 0.0 # aile décrochée, charge en g, tremblement de la cellule, gouvernes (elles ne braquent pas d'un coup)
func gp_sol() -> float: var p := global_position; return maxf(p.y - maxf(World.height(p.x, p.z), World.water_y(p.x, p.z)), 0.0)
func _avion(dt: float) -> void:
	var B := global_basis; var up := B.y; var fwd := -B.z; var v := linear_velocity; var w := angular_velocity; var vs := v.length(); var jet := d.has("jet"); var vd := 66.0 if jet else vtop * 0.30; var ef := clampf(vit / vd, 0.0, 1.0); spool = move_toward(spool, clampf(spool + (gaz - frein) * dt * 0.75, 0.0, 1.0), dt)
	if turbo and nitro > 0.02: pousse = true; nitro = maxf(nitro - dt * 0.10, 0.0)
	regime = 0.22 + 0.78 * spool; _train(dt, clampf(frein, 0.0, 1.0) * float(spool < 0.05)); var T := spool * minf(c.kw * 1000.0 / maxf(vit, vd * 0.55), mass * (11.0 if jet else (6.4 if flott.is_empty() else 7.6))) * (ava.moteur if ava else 1.0); if pousse: T += mass * 9.0 * (ava.moteur if ava else 1.0)
	apply_central_force(fwd * T - v * vs * c.kw * 1000.0 / pow(vtop, 3.0) - v * mass * 0.004)
	if flott.size() > 0: var s := _flotte(2.4, 0.30); if s > 0.0: apply_central_force(-B.x * v.dot(B.x) * mass * 1.2 * s - v * mass * (0.05 + 0.10 * (1.0 - ef)) * s); _couple(up, (-(dir + lacet) * 0.7 - w.dot(up)) * 3.0 * s)
	var lift := minf(vit * absf(vit) / (vd * vd), 1.0) if vit > 0.0 else 0.0; var hs := gp_sol(); var inc := atan2(-v.dot(up), maxf(vit, 8.0)) if vs > 6.0 else 0.0; decroche = lerpf(decroche, smoothstep(0.24, 0.42, absf(inc)) * float(au_sol == 0), 1.0 - exp(-dt * 6.0)) # incidence de l'aile : trop cabré, l'air décolle, la portance tombe
	var port := 9.81 * lift * (1.0 + 0.14 * exp(-hs / 5.0)) * clampf(1.0 / maxf(up.y, 0.42), 1.0, 2.3) * (1.0 - 0.55 * decroche); var aile := clampf(-v.dot(up) * lerpf(0.05, 2.5, ef) * (1.0 - 0.80 * decroche), -34.0, 78.0 if jet else 46.0); var gl := v.dot(B.x); charge_g = lerpf(charge_g, (port + aile) / 9.81, 1.0 - exp(-dt * 8.0))
	apply_central_force((up * (port + aile) - B.x * gl * lerpf(0.05, 1.5, ef)) * mass); if vs > 5.0: apply_central_force(-v / vs * mass * (clampf((charge_g * charge_g - 1.0) * 0.075, 0.0, 3.2) + absf(gl) * 0.04 + decroche * 1.5)) # tirer sur le manche coûte de la vitesse
	if au_sol == 0 and joueur: # l'air n'est jamais lisse : remous près du relief, tremblement avant le décrochage
		t_air += dt; var rm := ef * (0.35 + 0.65 * exp(-hs / 120.0) + 1.2 * mouille); var a1 := sin(t_air * 1.9) * sin(t_air * 0.73 + 1.0); var a2 := sin(t_air * 2.7 + 2.0) * sin(t_air * 0.51); apply_central_force(Vector3.UP * mass * a1 * 1.5 * rm); _couple(fwd, a2 * 0.55 * rm + decroche * sin(t_air * 17.0) * 2.6); _couple(B.x, a1 * 0.16 * rm)
		buffet = lerpf(buffet, clampf(decroche * 1.2 + smoothstep(3.2, 7.0, charge_g) * 0.6 + rm * 0.10, 0.0, 1.0), 1.0 - exp(-dt * 6.0))
	else: buffet = 0.0; decroche = 0.0
	var ag := (0.72 if jet else (1.0 if id == "martinet" else 0.62)) * R.agile; man_r = lerpf(man_r, dir + roul, 1.0 - exp(-dt * 7.0 / R.inertie)); man_t = lerpf(man_t, tang, 1.0 - exp(-dt * 6.0 / R.inertie)); var rs := man_r; var bank := asin(clampf(B.x.y, -1.0, 1.0)); var pit := asin(clampf(fwd.y, -1.0, 1.0)); var wr_ := clampf(rs, -1.0, 1.0) * 3.4 * ag; var tire_ := man_t * (1.0 - smoothstep(0.09, 0.19, inc) * float(aide > 0.5)) if man_t > 0.0 else man_t; var wp_ := tire_ * lerpf(2.0, 1.45, clampf(vs / vtop, 0.0, 1.0)) * ag; var wy := -lacet * 0.6
	if au_sol > 1: wr_ = 0.0; wy = -(dir + lacet) * clampf(vs / 6.0, 0.0, 1.0) * lerpf(1.0, 0.25, ef); _couple(up, (wy - w.dot(up)) * 5.0 * clampf(vs / 4.0, 0.0, 1.0)); _couple(B.x, (tang * 1.1 * ef - w.dot(B.x)) * 3.0 * ef); return
	var ince := atan2(B.x.y, up.y) # inclinaison complète, même sur le dos
	if absf(rs) < 0.06 and aide > 0.5: wr_ = clampf(ince * 1.5, -2.6, 2.6)
	elif Cmd.tactile and aide > 0.5 and absf(rs) < 0.93 and rs * -ince > 0.0: wr_ *= clampf((1.22 - absf(ince)) * 3.0, 0.0, 1.0) # au doigt, on ne se retourne qu’en poussant à fond
	if absf(tang) < 0.06 and aide > 0.5: wp_ = clampf(-pit * 0.55, -0.4, 0.4) * float(absf(rs) < 0.3) * smoothstep(0.0, 0.4, up.y)
	var om := 9.81 * tan(clampf(bank, -1.12, 1.12)) / maxf(vs, 24.0) * 1.35; wy += om * cos(bank) - wr_ * 0.05; wp_ += absf(om * sin(bank)) * float(up.y > 0.0) - decroche * 0.9 * signf(inc) - 0.05 * absf(bank) * float(absf(tang) < 0.06) # virage coordonné : l'inclinaison fait tourner ; sans tirer, le nez descend un peu
	if ef < 0.75 and au_sol == 0: wp_ -= (0.75 - ef) * 1.6
	_couple(B.x, -inc * 5.0 * clampf(vs / 25.0, 0.0, 1.0) * (0.25 + 0.75 * maxf(decroche, 1.0 - ef)) - w.dot(B.x) * 1.2 * (1.0 - ef)); _couple(up, -atan2(gl, maxf(vit, 8.0)) * 2.0 * clampf(vs / 25.0, 0.0, 1.0)) # empennage : l'appareil se remet face au vent, le nez plonge et la vitesse revient
	_couple(fwd, (wr_ - w.dot(fwd)) * 4.6 / R.inertie * ef * (1.0 - 0.5 * decroche)); _couple(B.x, (wp_ - w.dot(B.x)) * 4.4 / R.inertie * ef); _couple(up, (wy - w.dot(up)) * 3.0 * ef)
func _penche(cx_: float, cz_: float, k: float, z: float) -> void: ## incline l'appareil : cx_ vers l'avant, cz_ vers la droite
	var f := -global_basis.z; f.y = 0.0; f = f.normalized(); var r := f.cross(Vector3.UP); var tu := Vector3.UP.rotated(r, -cx_).rotated(f, cz_); var ax := global_basis.y.cross(tu); var w := angular_velocity; apply_torque(global_basis * ((global_basis.transposed() * (ax * k - (w - Vector3.UP * w.y) * z)) * inert))
func _helico(dt: float) -> void:
	var v := linear_velocity; var h := Vector3(v.x, 0, v.z); spool = move_toward(spool, 1.0 if moteur_on else 0.0, dt * 0.45); regime = 0.3 + 0.7 * spool; _train(dt, 1.0); if spool < 0.8: return
	if turbo and nitro > 0.02: pousse = true; nitro = maxf(nitro - dt * 0.12, 0.0)
	var fx := clampf(gaz - frein + tang * -1.0, -1.0, 1.0); var f := -global_basis.z; f.y = 0.0; f = f.normalized(); var r := f.cross(Vector3.UP); var sol := au_sol > 0 and monte <= 0.05
	if sol: apply_central_force(-h * mass * 0.6); return
	_penche(fx * (0.50 if not pousse else 0.66), R.gite * clampf(dir * 0.42 * clampf(vit / 24.0, 0.0, 1.0) + roul * 0.45, -0.7, 0.7), 16.0 / (R.inertie * R.inertie), 6.5 / R.inertie); var vy := monte * 13.0; var hs := ava.sol_sous(global_position); if vy < 0.0: vy = maxf(vy, -maxf(hs - 0.5, 0.0) * 0.8 - 1.4)
	vy = ava.descente(vy, v.y, hs, dt)
	var acc := clampf((vy - v.y) * 2.4, -8.0, 12.0); var a := mass * 9.81 * 0.72; var vm := vtop * (1.25 if pousse else 1.0)
	apply_central_force(Vector3.UP * mass * (9.81 + acc) + f * tan(asin(clampf(global_basis.z.y, -0.7, 0.7))) * a * 2.4 + r * tan(asin(clampf(-global_basis.x.y, -0.7, 0.7))) * a - h * h.length() * mass * 7.0 / (vm * vm) - h * mass * 0.03 - r * v.dot(r) * mass * 0.35); _couple(global_basis.y, (-(dir * R.agile * lerpf(1.25, 0.8, clampf(vit / vtop, 0.0, 1.0)) + lacet) - angular_velocity.y) * 4.0)
func _vol(dt: float) -> void: ## engins à réacteurs : coussin près du sol, vol libre au-dessus
	var v := linear_velocity; var B := global_basis; var gp := global_position; var f := -B.z; var ff := Vector3(f.x, 0, f.z).normalized(); var r := ff.cross(Vector3.UP); var sol := maxf(World.height(gp.x, gp.z), World.vague(gp.x, gp.z) if World.in_lake(gp.x, gp.z) or World.height(gp.x, gp.z) < 0.5 else -999.0); q.from = gp + Vector3.UP; q.to = gp - Vector3.UP * 6.0; var h := get_world_3d().direct_space_state.intersect_ray(q); if not h.is_empty(): sol = maxf(sol, h.position.y)
	var ht := gp.y - sol; au_sol = 0; if turbo and nitro > 0.02: pousse = true; nitro = maxf(nitro - dt * 0.13, 0.0)
	var vm := vtop * (1.3 if pousse else 1.0); var F := gaz - frein * 0.8; spool = lerpf(spool, 0.25 + 0.75 * absf(F), 1.0 - exp(-dt * 4.0)); regime = spool; var hv := Vector3(v.x, 0, v.z); var mt := clampf(monte + tang * 1.0, -1.0, 1.0); var plan := clampf(vit / 30.0, 0.0, 1.0)
	if absf(mt) > 0.05 or cap_h < 0.1: cap_h = maxf(ht, 0.9)
	var vy := mt * lerpf(9.0, 30.0, plan); if absf(mt) < 0.05: vy = clampf((maxf(cap_h, 0.9) - ht) * 3.0, -8.0, 14.0) if ht < 14.0 else 0.0
	if ht < 0.9: vy = maxf(vy, (0.9 - ht) * 9.0)
	apply_central_force(Vector3.UP * mass * clampf(9.81 + (vy - v.y) * 5.0, -14.0, 42.0) + ff * F * mass * (17.0 if not pousse else 30.0) - hv * hv.length() * mass * 17.0 / (vm * vm) - r * v.dot(r) * mass * 2.4 - hv * mass * 0.05)
	_penche(-clampf(v.y * 0.028, -0.6, 0.6) + F * 0.05, dir * lerpf(0.18, 0.85, plan) + roul * 0.6, 34.0, 9.0); _couple(Vector3.UP, (-(dir * R.agile * lerpf(1.9, 1.05, plan) + lacet) - angular_velocity.y) * 6.0); derive = 0.0
func voler(o: bool) -> void: en_vol = o; cap_h = 0.0; m.replier(o)

func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if freeze: return
	var va := v_av; v_av = s.linear_velocity; racle_t -= s.step; if genre in ["voiture", "moto"] and s.get_contact_count() > 0 and (tonneau > 0.0 or s.transform.basis.y.y < 0.4): racle = s.get_contact_local_position(0); racle_t = 0.05
	var som := Vector3.ZERO; var pt := Vector3.ZERO; var pd := 0.0
	for i in s.get_contact_count(): var J := s.get_contact_impulse(i); var j := J.length(); som += J; pt += s.get_contact_local_position(i) * j; pd += j
	var mx := som.length() / mass; if mx < 0.9: return
	pt /= pd; if genre == "voiture" and tonneau <= 0.0: _bute(s, va, som, pt)
	var large := 0.0; for i in s.get_contact_count(): large = maxf(large, s.get_contact_local_position(i).distance_to(pt) * float(s.get_contact_impulse(i).length() > pd * 0.08))
	var now := Engine.get_physics_frames() * s.step; if now - dernier_choc <= 0.12 and mx < dern_f * 1.3: return
	var suite := now - dernier_choc <= 0.12; var plus := mx - (dern_f if suite else 0.0); dernier_choc = now; dern_f = mx; var p := s.transform.affine_inverse() * pt; choc.emit.call_deferred(mx, pt)
	if mx <= 2.2: return
	var e := (s.transform.basis.transposed() * som).normalized(); var dessous := genre in ["voiture", "quad", "moto"] and e.y > 0.6 # retombée sur le ventre : pas un accident
	var dessus := genre == "voiture" and e.y < -0.35 and p.y > float(d.h) * 0.55; var arc: float = [1.0, 0.45, 0.2, 0.2][clampi(int(m.perso.get("arceau", 0)), 0, 3)] if dessus else 1.0 # l'arceau tient le toit
	degats = minf(degats + plus * (0.0025 if dessous else Conduite.CHOC_DEGATS) * lerpf(0.4, 1.0, arc), 1.0); bosse += 1
	if dessus: # le poids de la voiture écrase le toit et fait éclater les vitres
		var fo := minf(mx * 0.030, Conduite.TOIT_MAX - toit / arc) * arc; toit += maxf(fo, 0.0); m.fend = maxf(m.fend, minf(0.45 + mx * 0.05, 0.85))
		if fo > 0.01: m.cabosser(Vector3(p.x * 0.8, float(d.h), clampf(p.z, -float(d.l) * 0.12, float(d.l) * 0.22)), Vector3(e.x * 0.5, -1.0, e.z * 0.15).normalized(), fo, 0.0, 0.8)
		return
	e.y *= 0.35
	m.cabosser(p, e.lerp((center_of_mass - p).normalized(), 0.3).normalized(), minf(mx * Conduite.CHOC_TOLE * (0.4 if dessous else 1.0), Conduite.CHOC_TOLE_MAX), mx if not dessous else 0.0, minf(large, 1.1))
	if ava: ava.touche(p, plus)
	if not dessous: _heurte_roue.call_deferred(p, plus)
	if mx > 3.0 and not dessous:
		var t := minf((mx - 3.0) * Conduite.CHOC_SONNE, 1.9) * (1.0 if joueur or has_meta("auto") else 0.3); if t > sonne: sonne = t; sonne_t = t
		if joueur and mx > 9.0: tire = clampf(tire + signf(p.x + 0.001) * 0.0012 * mx, -0.035, 0.035)
var dern_f := 0.0
func _bute(s: PhysicsDirectBodyState3D, va: Vector3, som: Vector3, pt: Vector3) -> void: ## bordure, glissière ou talus pris de côté : assez bas pour passer par-dessus
	var X := s.transform.basis; var l := va.dot(X.x); if absf(l) < Conduite.TONNEAU * (1.25 if joueur and Conduite.pilotage == 0 else 1.0) or absf(som.dot(X.x)) < som.length() * 0.45 or som.dot(X.x) * l > 0.0 or not _peut_rouler(): return
	var o := s.transform.origin + Vector3.UP * float(d.h) * 0.62; var r := PhysicsRayQueryParameters3D.create(o, o + X.x * signf(l) * (float(d.la) * 0.5 + 1.2), 1 | 2, [get_rid()]); if not s.get_space_state().intersect_ray(r).is_empty(): return # mur ou autre voiture : on ne passe pas dessus
	_faucher.call_deferred(signf(l), va)
# --- roues tordues ou arrachées ---
static var solide := false # pendant une course, les roues se tordent mais ne partent pas : on peut toujours finir
var voile: Array[float] = []; var sans: Array[bool] = []; var coups_r: Array[float] = []; var abime := false; var fausse := 0.0 # par roue : tordue de 0 à 1, partie, force reçue ; direction faussée jusqu'à la réparation
func _heurte_roue(p: Vector3, f: float) -> void: ## un choc près d'une roue la met de travers ; très fort, il l'arrache
	if genre != "voiture" or eng != null or en_vol: return
	var o := foyer(); if f > Conduite.FUITE and id != "kryos" and absf(p.z - o.z) < 1.5: fuite = maxf(fuite, clampf((f - Conduite.FUITE) / 16.0 + 0.35, 0.0, 1.0)) # l'électrique n'a pas d'huile
	if f > 24.0 and degats > 0.85 and not solide: chauffe = maxf(chauffe, 0.75)
	for i in wp.size():
		if sans[i]: continue
		var nez := maxf(float(d.l) * 0.5 - absf(wp[i].z) - 0.95, 0.0) * float(absf(p.z) > absf(wp[i].z)) # long porte-à-faux : le choc passe quand même à l'essieu
		var r := f * smoothstep(1.7, 0.4, Vector2(p.x - wp[i].x, maxf(absf(p.z - wp[i].z) - nez, 0.0)).length()) * (1.7 if absf(p.x) > absf(wp[i].x) * 0.9 and absf(p.z - wp[i].z) < 0.45 else 1.0); if r < 3.0: continue
		coups_r[i] += r; if joueur and r > Conduite.CREVE: crever(i)
		if coups_r[i] <= Conduite.CHOC_ROUE: continue
		abime = true; voile[i] = clampf((coups_r[i] - Conduite.CHOC_ROUE) / (Conduite.CHOC_ROUE_PART - Conduite.CHOC_ROUE), 0.0, 0.5 if solide else 0.85)
		if not solide and coups_r[i] > Conduite.CHOC_ROUE_PART and r > Conduite.CHOC_ROUE_COUP: perdre_roue(i)
	_fausse()
# --- huile, surchauffe, feu ---
var fuite := 0.0; var bidon := 1.0; var chauffe := 0.0; var feu := 0.0; var brule := 0.0; var feu_t := 0.0 # force de la fuite, huile restante, chaleur, flammes et noirci, de 0 à 1
signal en_feu
func foyer() -> Vector3: ## centre du moteur, dans le repère de la voiture
	var A := Modele.atelier(id); return Vector3(0, float(d.h) * 0.42, -float(A.mo[1])) if not A.is_empty() else Vector3(0, float(d.h) * 0.45, -float(d.l) * 0.36)
func _suites(dt: float) -> void: ## l'huile se vide, le moteur abîmé chauffe, puis brûle ; l'eau éteint tout
	if fuite > 0.0: bidon = maxf(bidon - fuite * dt * 0.022, 0.0); if bidon <= 0.0: fuite = 0.0
	var noye := immerge > 0.1 or mouille > 0.6 and feu < 0.35
	if feu <= 0.0:
		var h := maxf(degats - Conduite.FEU_DEGATS, 0.0) * (0.20 + 0.35 * maxf(gaz, 0.0)) * float(moteur_on) + (0.03 * maxf(gaz, 0.0) if bidon <= 0.0 and degats > 0.5 else 0.0)
		if brule > 0.3 or solide: h = 0.0
		chauffe = clampf(chauffe + (h if h > 0.0 and not noye else (0.05 if chauffe >= 0.75 and not noye and not solide and brule < 0.3 else -0.04)) * dt, 0.0, 1.0)
		if chauffe >= 1.0: feu = 0.04; feu_t = 0.0; if joueur: en_feu.emit()
	else:
		feu_t += dt; brule = minf(brule + feu * dt * 0.040, 1.0); degats = maxf(degats, minf(0.7 + brule * 0.4, 1.0)); fuite = 0.0
		var but := 0.0 if noye or feu_t > 42.0 else 1.0; feu = move_toward(feu, but, dt * (0.085 if but > 0.0 else (0.9 if immerge > 0.1 else 0.11)))
		if feu <= 0.0: chauffe = 0.0
func _fausse() -> void:
	fausse = 0.0; for i in wp.size(): if wd[i]: fausse += signf(wp[i].x) * (0.045 if sans[i] else 0.030 * voile[i] + 0.022 * float(creve[i]))
func perdre_roue(i: int) -> void:
	if sans[i]: return
	sans[i] = true; creve[i] = false; abime = true; voile[i] = 1.0; degats = maxf(degats, 0.56); _fausse(); var n := m.perdre_roue(i); if n == null or not is_inside_tree() or not visible: return
	var r := global_basis * wp[i]; Debris.rouler(get_parent(), n, global_transform * wp[i], global_basis, wr[i], linear_velocity * 0.85 + global_basis.x * signf(wp[i].x) * randf_range(1.5, 3.5) + Vector3.UP * randf_range(1.5, 3.0) + angular_velocity.cross(r))
	if joueur: roue_perdue.emit()
signal roue_perdue
signal crevaison
# --- essence, saleté, pneus : voir entretien.gd ---
var ess := 1.0; var sale := 0.0; var sale_c := Vector3(0.15, 0.135, 0.115); var sale_vu := 0.0; var sale_cv := Vector3.ZERO; var secours := true; var creve: Array[bool] = [] # réservoir, saleté, sa couleur, roue de secours à bord, pneus à plat
func crever(i: int) -> void:
	if genre != "voiture" or eng != null or solide or i >= creve.size() or creve[i] or sans[i]: return
	creve[i] = true; abime = true; _fausse(); if joueur: crevaison.emit()
func recontroler() -> void: ## après une roue changée : la voiture n'est plus abîmée si rien d'autre ne l'est
	abime = sans.has(true) or creve.has(true) or voile.any(func(x: float) -> bool: return x > 0.0); _fausse()
func _roues_abimees() -> void: ## une roue tordue freine et accroche moins ; sans roue, le moyeu racle le sol de ce côté
	for i in wp.size():
		if sans[i]: smu[i] *= 0.40; sre[i] += 0.30
		elif creve[i]: smu[i] *= 0.60; sre[i] += 0.050
		elif voile[i] > 0.0: smu[i] *= 1.0 - 0.28 * voile[i]; sre[i] += 0.045 * voile[i]
func _arrache(n: Node3D, centre: Vector3, taille: Vector3) -> void: ## pièce arrachée : elle part avec l'élan d'avant le choc
	if not is_inside_tree() or not visible: return
	var r := global_basis * centre; Debris.jeter(get_parent(), n, centre, taille, linear_velocity * 0.75 + r.normalized() * randf_range(1.5, 3.0) + Vector3.UP * randf_range(2.0, 4.0), Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4)))
static func valeurs(vid: String, p: Dictionary) -> Dictionary: ## performances réelles avec les améliorations achetées : moteur, pneus, freins, turbo (0 à 3) et rang de doublons. Sert à la conduite et aux menus
	var b := Catalogue.fiche(vid); var r := float(p.get("rang", 0)); var f := 1.0 + 0.05 * float(p.get("moteur", 0)) + 0.02 * r
	return {"facteur": f, "kw": b.kw * f, "vmax": b.vmax * (1.0 + 0.022 * float(p.get("moteur", 0)) + 0.01 * r), "grip": b.grip * (1.0 + 0.035 * float(p.get("pneus", 0)) + 0.01 * r), "frein": 1.0 + 0.07 * float(p.get("freins", 0)), "turbo": 1.0 + 0.22 * float(p.get("turbo", 0))}
const APPUI := {"ail": [0.0, 0.0, 0.06, 0.11, 0.03, 0.04], "lame": [0.0, 0.04, 0.04, 0.02, 0.03, 0.03], "diff": [0.0, 0.03, 0.03, 0.015]} # par numéro de pièce
static func appui_pieces(p: Dictionary, off: float) -> float: ## appui gagné avec les pièces, sert aussi aux menus
	var s := 0.0; for k: String in APPUI: if k != "lame" or off < 0.5: s += APPUI[k][clampi(int(p.get(k, 0)), 0, APPUI[k].size() - 1)]
	return s
func regler(p: Dictionary) -> void: ## applique les améliorations au véhicule
	var q := valeurs(id, p); facteur = q.facteur; c = c.duplicate(); c.grip = q.grip; vtop = q.vmax / 3.6; kfrein = q.frein; kturbo = q.turbo; a_nitro = Catalogue.nitro(id) == 2 or int(p.get("turbo", 0)) > 0
	if genre == "voiture" and not Modele.atelier(id).is_empty(): # châssis et pièces visibles : petits effets, jamais plus forts que les pneus ou le moteur
		if d.has("volant"): d = d.duplicate(); d["volant"] = Modele.volant(id, p)
		haut = Modele.hauteur(id, p); for i in wp.size(): wp[i].y = float(d.roues[i].p[1]) - haut
		if p0_app < 0.0: p0_app = appui
		appui = p0_app + appui_pieces(p, c.off)
		fin = p.get("fin", {}); pn = Reglages.val(fin, "pneus"); kb = Reglages.val(fin, "boite"); var b := Reglages.val(fin, "freins"); fr_av = 1.0 - maxf(-b, 0.0) * 0.05; fr_ar = 0.72 - b * 0.055; fr_al = 1.0 - b * 0.12; frotte = maxf(-Reglages.val(fin, "haut"), 0.0) * 0.008; appui = maxf(appui - Reglages.val(fin, "haut") * 0.012, 0.0) if not fin.is_empty() else appui
		if r_0.is_empty(): r_0 = ratios.duplicate(); cx0 = cx; deb0 = deb
		vtop *= 1.0 + kb * 0.013; cx = cx0 / pow(1.0 + maxf(kb, 0.0) * 0.013, 3.0) * (1.0 - pn * 0.006); deb = deb0 + haut; for i in ratios.size(): ratios[i] = r_0[i] * (1.0 + kb * 0.013) # rapports courts ou longs
		if joueur: R = Conduite.pour(self)
var fin := {}; var pn := 0.0; var kb := 0.0; var fr_av := 1.0; var fr_ar := 0.72; var fr_al := 1.0; var frotte := 0.0; var r_0: Array[float] = []; var cx0 := 0.0; var deb0 := 0.0 # réglages fins : pression, boîte, freins avant et arrière, délestage ; valeurs d'origine
var haut := 0.0; var p0_app := -1.0 # caisse levée (+) ou baissée (-), appui d'origine
func reparer() -> void:
	if ava: ava.remise()
	fuite = 0.0; bidon = 1.0; chauffe = 0.0; feu = 0.0; brule = 0.0; toit = 0.0; abime = false; fausse = 0.0; voile.fill(0.0); sans.fill(false); creve.fill(false); coups_r.fill(0.0); degats = 0.0; sonne = 0.0; tire = 0.0; m.neuf_etat()

func _process(dt: float) -> void: Mes.deb(); _m_process(dt); Mes.fin("vehic image")
func _m_process(dt: float) -> void:
	var n := m.roues.size() if eng == null else 0
	if eng: eng.image(dt)
	for i in n: var w := m.roues[i]; var y := comp[i] - det * R.det; w.position.y = lerpf(w.position.y, wp[i].y + clampf(y, -det * R.det, deb), 1.0 - exp(-dt * 40.0)); w.rotation.y = -braq if wd[i] and genre != "moto" else 0.0; w.get_child(0).rotation.x = fmod(-rot[i], TAU); if abime and i < voile.size() and voile[i] > 0.0: w.rotation.z = m.carr[i] + signf(wp[i].x) * 0.17 * voile[i] + 0.055 * voile[i] * sin(rot[i]); w.position.y += 0.012 * voile[i] * cos(rot[i]) # tordue : elle penche et tourne en huit
	if m.pieces.has("fourche"): var f: Node3D = m.pieces.fourche; f.basis = Basis(Vector3(0, 0.92, 0.40).normalized(), -braq * 1.1); if n > 0: var pv: Array = d.pivot; var o := Vector3(pv[0], pv[1], pv[2]); m.roues[0].position = o + f.basis * (wp[0] - o) + Vector3(0, comp[0] - det * R.det, 0); m.roues[0].basis = f.basis
	if m.pieces.has("rotor"): spin = fmod(spin + dt * spool * 34.0, TAU); m.pieces.rotor.rotation.y = spin; m.pieces.rotorq.rotation.z = spin * 5.0
	if m.pieces.has("helice"): spin = fmod(spin + dt * (6.0 + 70.0 * regime) * float(moteur_on), TAU); m.pieces.helice.rotation.z = spin
	if d.has("train"): _rentre(dt)
	_signaux(dt)
	m.maj(self, dt)
var tr_k := 0.0; var tr_but := 0.0 # train : 0 sorti, 1 rentré
func _rentre(dt: float) -> void: ## le train rentre après le décollage et ressort de lui-même à l'approche du sol
	var hs := gp_sol()
	if au_sol > 0 or hs < 5.0 or hs < 90.0 and vit < 92.0 and linear_velocity.y < 1.0: tr_but = 0.0
	elif hs > 9.0 and (linear_velocity.y > 1.0 or vit > 100.0): tr_but = 1.0
	if tr_k != tr_but: tr_k = move_toward(tr_k, tr_but, dt / 1.9); m.train(tr_k)
var clig := 0.0; var clig_t := 0.0; var clig_a := 0.0; var clig_b := 0.0; var feux_ := Vector3.ZERO # clignotant : côté (-1 gauche, 1 droite), temps restant, attente, battement
func _signaux(dt: float) -> void: ## feux de recul, et clignotants qui se mettent seuls quand le joueur tourne à petite vitesse
	var f := Vector3.ZERO
	if joueur and moteur_on and genre in ["voiture", "quad", "moto"]:
		var s := signf(braq) if absf(dir) > 0.55 and vit > 1.0 and vit < 13.0 and main < 0.1 and derape < 0.1 else 0.0
		clig_a = clig_a + dt if s != 0.0 else 0.0
		if s != 0.0 and (clig_a > 0.28 or s == clig): clig_b = clig_b if clig == s and clig_t > 0.0 else 0.0; clig = s; clig_t = 1.5
		clig_t -= dt; clig_b = fmod(clig_b + dt * 1.45, 1.0); if clig_t <= 0.0: clig = 0.0
		var on := float(clig_b < 0.5); f = Vector3(on * float(clig < 0.0), on * float(clig > 0.0), float(vit < -0.25 and genre != "moto"))
	if f != feux_: feux_ = f; m.regle("cligno", Vector2(f.x, f.y)); m.regle("recul", f.z)
