class_name Reglages
## Réglages fins d'une voiture (atelier) : six curseurs de −5 à +5, quatre départs tout prêts, trois réglages gardés par voiture. Gratuits. Zéro partout = la voiture d'origine.
# clé, nom, bout gauche, bout droit, phrase à gauche, phrase au milieu, phrase à droite
const CURSEURS := [
	["susp", "Suspension", "Souple", "Ferme", "Avale les bosses, mais penche plus.", "Équilibre d’origine.", "Répond vite, mais saute sur les bosses."],
	["haut", "Hauteur", "Basse", "Haute", "Collée à la route, mais frotte hors route.", "Hauteur d’origine.", "Passe partout, mais penche plus."],
	["pneus", "Pression des pneus", "Basse", "Haute", "Accroche hors route, moins sur la route.", "Pression d’origine.", "Répond vite, mais accroche moins."],
	["freins", "Répartition des freins", "Arrière", "Avant", "L’arrière part quand tu freines en virage.", "Freinage le plus court.", "Reste droite, mais freine plus long."],
	["boite", "Boîte de vitesses", "Courte", "Longue", "Relance plus fort, mais plafonne plus tôt.", "Étagement d’origine.", "Va plus vite, mais relance moins fort."],
	["diff", "Différentiel", "Libre", "Bloqué", "Reste sage dans les virages.", "Équilibre d’origine.", "Part et tient mieux en glisse."]]
const TOUT_PRETS := [["Route", {}], ["Drift", {"susp": 2, "haut": -2, "pneus": 3, "freins": -4, "boite": -3, "diff": 5}], ["Piste", {"susp": 4, "haut": -4, "diff": -3}], ["Terre", {"susp": -4, "haut": 5, "pneus": -5, "boite": -2, "diff": 1}]]
const DEPART := [0, 1, 3] # ce que contiennent au début les trois réglages gardés
static func val(f: Dictionary, k: String) -> float: return clampf(float(f.get(k, 0)), -5.0, 5.0)
static func garde(p: Dictionary, tt: bool, pose: float) -> float: ## hauteur de caisse finale, en mètres, une fois ajoutée celle de la pièce montée
	var h := val(p.get("fin", {}), "haut"); return pose if h == 0.0 else clampf(pose + h * 0.006, -0.03 if tt else -0.055, 0.10 if tt else 0.05)
static func pret(f: Dictionary) -> int: ## numéro du réglage tout prêt identique, -1 si la personne a changé quelque chose
	for i in TOUT_PRETS.size(): if CURSEURS.all(func(q: Array) -> bool: return val(f, q[0]) == val(TOUT_PRETS[i][1], q[0])): return i
	return -1
static func numero(p: Dictionary) -> int: return clampi(int(p.get("fin_n", 0)), 0, 2)
static func ouvrir(p: Dictionary, n: int) -> void: ## passe à l'un des trois réglages gardés
	p["fin_n"] = n; ecrire(p, (p.get("fins", {}) as Dictionary).get(str(n), TOUT_PRETS[DEPART[n]][1]))
static func ecrire(p: Dictionary, f: Dictionary) -> void: ## applique un réglage et le garde dans le numéro ouvert
	if not p.has("fins"): p["fins"] = {}
	var g := {}; for q: Array in CURSEURS: if val(f, q[0]) != 0.0: g[q[0]] = int(val(f, q[0]))
	p.fins[str(numero(p))] = g; p["fin"] = g.duplicate()
static func notes(n: Array, f: Dictionary) -> Array: ## caractère d'origine [souple, penche, vif, glisse] décalé par les curseurs
	var s := val(f, "susp"); var h := val(f, "haut"); var t := val(f, "pneus"); var b := val(f, "freins"); var d := val(f, "diff")
	return [clampf(n[0] - s * 0.65, 0.0, 10.0), clampf(n[1] - s * 0.35 + h * 0.35, 0.0, maxf(n[1], 8.0)), clampf(n[2] + s * 0.16 - h * 0.08 + t * 0.12 - b * 0.06, 0.5, 10.0), clampf(n[3] + d * (maxf(0.62, (10.0 - n[3]) * 0.1) if d > 0.0 else 0.62) + t * 0.22 - b * 0.24, 0.0, 10.0)]
