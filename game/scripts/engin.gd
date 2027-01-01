class_name Engin extends RefCounted
## Engins qui ne roulent pas comme une voiture : marcheur, sac à dos volant, aérotraîneau, attelage, soucoupe, engin à vis. Chacun a son fichier : ses appuis, sa physique, ses pièces mobiles, la pose de Rato.
const GENRES := ["marcheur", "jetpack", "traineau", "attelage", "soucoupe", "vis"]
const VOLE := ["jetpack", "soucoupe"] # quittent le sol
const MANCHE := ["jetpack", "soucoupe", "marcheur"] # commandes à deux axes, avec monter et baisser
static var jeu: Node = null
var v: Vehicule
var rato: Perso = null
static func pour(o: Vehicule) -> Engin:
	var e: Engin
	match o.genre:
		"marcheur": e = Marcheur.new()
		"jetpack": e = Jetpack.new()
		"traineau": e = Traineau.new()
		"attelage": e = Attelage.new()
		"soucoupe": e = Soucoupe.new()
		"vis": e = Vis.new()
		_: return null
	e.v = o; e.monter(); return e
func monter() -> void: pass ## masse, collisions, appuis
func place() -> void: pass ## le véhicule vient d'être posé quelque part : tout repart de zéro
func phys(_dt: float) -> void: pass
func image(_dt: float) -> void: pass
func asseoir(c: Perso) -> void: ## installe Rato (ou un pilote) ; pose par défaut : assis au volant
	var d := v.d; c.anim = "volant"; c.scale = Vector3.ONE * 0.92; c.position = p3(d.siege) - Vector3(0, c.J[0].y * 0.92 - 0.06, 0); c.rotation = Vector3.ZERO; c.vit = 0.0; c.cibles = {}; tenir(c, 0.0)
func tenir(c: Perso, _dt: float) -> void: ## mains et pieds, à chaque image
	var d := v.d; if d.has("main"): mains(c, p3(d.main), p3(d.pied))
func mains(c: Perso, m: Vector3, p: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var k := "D" if s > 0.0 else "G"; c.cibles["main" + k] = (Vector3(s * m.x, m.y, m.z) - c.position) / c.scale.x; if Modele.prise(v.id).has(k) and c.os: c.tenir("main" + k, Modele.prise(v.id)[k])
		c.cibles["pied" + k] = (Vector3(s * p.x, p.y + 0.07, p.z) - c.position) / c.scale.x
func sortie() -> String: return "" ## "" : Rato peut descendre tout de suite ; "attends" : l'engin se met en place d'abord ; sinon message
func pret() -> bool: return true
func action() -> void: pass ## touche F
func invite() -> String: return "" ## texte de la touche F
# --- outils ---
static func p3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
static func vers(d: Vector3, haut: Vector3) -> Basis: ## l'avant (-Z) suit d, le dessus reste proche de haut
	var z := -d.normalized(); var x := haut.cross(z); if x.length_squared() < 1e-6: x = Vector3.RIGHT.cross(z) if absf(z.x) < 0.9 else Vector3.FORWARD.cross(z)
	x = x.normalized(); return Basis(x, z.cross(x), z)
func rayon(a: Vector3, b: Vector3, masque := 1) -> Dictionary: var q := v.q; q.collision_mask = masque; q.from = a; q.to = b; var h := v.get_world_3d().direct_space_state.intersect_ray(q); q.collision_mask = 3; return h
func eau(x: float, z: float) -> float: var w := World.water_y(x, z); return w if w > World.height(x, z) + 0.05 else -9999.0 ## niveau d'eau, ou très bas s'il n'y en a pas
func sol(p: Vector3, haut := 1.2, bas := 40.0) -> float: ## sol, toit ou pont sous un point
	var h := rayon(p + Vector3.UP * haut, p - Vector3.UP * bas); return h.position.y if not h.is_empty() else World.height(p.x, p.z)
func avant() -> Vector3: var f := -v.global_basis.z; f.y = 0.0; return f.normalized() if f.length_squared() > 1e-4 else Vector3.FORWARD
func effets() -> Effets: return jeu.effets if jeu else null
func son(n: String, vol: float, p: Vector3, h := 1.0) -> void: if Sons.I and jeu: Sons.I.jouer(n, vol, p, h)
