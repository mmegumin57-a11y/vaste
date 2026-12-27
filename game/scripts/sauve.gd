class_name Sauve
## Partie enregistrée : véhicules possédés, apparence, monnaies, records, réglages.
static var F := "user://vaste.json"
static var essai := "--neuf" in OS.get_cmdline_user_args() # les essais automatiques ne lisent ni n'écrivent la partie du joueur
static var d := {}
static var sale := false
static func _defaut() -> Dictionary:
	return {"v": 1, "credits": 30000, "eclats": 1600, "poss": {"mistral": {}}, "actif": "mistral", "rato": {}, "gacha": {"p5": 0, "p4": 0, "sur": false, "n": 0, "histo": []}, "records": {}, "gagne": {}, "vu": {}, "reglages": {"volume": 0.8, "musique": 0.5, "qualite": -1, "sensi": 1.0, "inverse": false, "unite": "km/h", "aide": 1.0, "trafic": 1.0, "secousses": 1.0}, "heure": 10.4, "pos": [], "stats": {"km": 0.0, "vmax": 0.0, "courses": 0, "victoires": 0, "saut": 0.0, "derapage": 0.0}, "cadeau": "", "admin": []}
static func init() -> void:
	if not d.is_empty(): return
	d = _defaut()
	if not essai and FileAccess.file_exists(F):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(F))
		if j is Dictionary: _fusion(d, j)
static func _fusion(a: Dictionary, b: Dictionary) -> void: # garde les nouvelles clés par défaut
	for k: String in b:
		if a.has(k) and a[k] is Dictionary and b[k] is Dictionary and not k in ["poss", "records", "gagne", "vu", "rato"]: _fusion(a[k], b[k])
		else: a[k] = b[k]
static func note() -> void: sale = true
static func ecrire() -> void:
	if essai: return
	if not sale: return
	sale = false; var f := FileAccess.open(F, FileAccess.WRITE); if f: f.store_string(JSON.stringify(d)); f.close()
static func remise_a_zero() -> void: d = _defaut(); sale = true; ecrire()
static func admin(o: bool) -> void: ## mode admin : prête tous les véhicules ; en le coupant, on ne reprend que ceux qui étaient prêtés
	if o:
		for v: String in Catalogue.V: if not d.poss.has(v): d.poss[v] = {}; d.admin.append(v)
	else:
		for v: String in d.admin: d.poss.erase(v)
		if d.actif in d.admin: d.actif = "mistral"
		d.admin = []
	sale = true; ecrire()
static func gagner(c: int, e := 0) -> void: d.credits = int(d.credits) + c; d.eclats = int(d.eclats) + e; note()
static func payer(c: int, e := 0) -> bool:
	if int(d.credits) < c or int(d.eclats) < e: return false
	d.credits = int(d.credits) - c; d.eclats = int(d.eclats) - e; note(); return true
static func perso(id: String) -> Dictionary: ## personnalisation d'un véhicule : c1, c2, metal, matte, nacre, neon, perf...
	return d.poss.get(id, {})
static func habiller(v: Node, id: String) -> void: ## applique les couleurs et améliorations enregistrées ; v : Vehicule ou Modele
	var c := Catalogue.fiche(id); var p := perso(id); var m: Modele = v.m if v is Vehicule else v
	m.teinte(Color(String(p.get("c1", c.c1))), Color(String(p.get("c2", c.c2))), p.get("metal", c.metal), p.get("matte", 0.0), p.get("nacre", 0.0)); if p.has("neon"): var n := Color(String(p.neon)); m.mat.set_shader_parameter("neon", n)
	if v is Vehicule: v.regler(p)
