class_name Sauve
## Partie enregistrée : véhicules possédés, apparence, monnaies, records, réglages. À côté : vaste.secours.json (la version d'avant) et vaste.abimeeN.json (fichiers illisibles, gardés).
static var F := "user://vaste.json"
static var essai := "--neuf" in OS.get_cmdline_user_args() # les essais automatiques ne lisent ni n'écrivent la partie du joueur
static var d := {}
static var sale := false
static var alerte := [] # [titre, détail] à montrer au joueur si sa partie était illisible
static func _defaut() -> Dictionary:
	return {"v": 1, "credits": 30000, "eclats": 1600, "poss": {"mistral": {}}, "actif": "mistral", "rato": {}, "gacha": {"p5": 0, "p4": 0, "sur": false, "n": 0, "histo": []}, "records": {}, "gagne": {}, "vu": {}, "reglages": {"volume": 0.8, "qualite": -1, "sensi": 1.0, "inverse": false, "unite": "km/h", "aide": 1.0, "trafic": 1.0, "secousses": 1.0}, "heure": 10.4, "pos": [], "stats": {"km": 0.0, "vmax": 0.0, "courses": 0, "victoires": 0, "saut": 0.0, "derapage": 0.0}, "explo": {}, "cadeau": "", "serie": 0, "admin": [], "infini": false, "creations": []}
static func init() -> void:
	if not d.is_empty(): return
	d = _defaut()
	if essai: return
	var j := _lire(F)
	if j.is_empty():
		var sec := _nom("secours"); var trace := FileAccess.file_exists(F) or FileAccess.file_exists(sec); j = _lire(sec)
		if not j.is_empty(): push_warning("Partie illisible ou absente : copie de secours relue"); note(); alerte = ["Partie récupérée", "Copie de secours utilisée"]
		elif trace: push_warning("Partie et copie de secours illisibles : partie neuve"); alerte = ["Sauvegarde illisible", "Nouvelle partie, ancien fichier gardé"]
	_fusion(d, j)
static func _nom(s: String) -> String: return "%s.%s.json" % [F.get_basename(), s]
static func _lire(c: String) -> Dictionary: ## partie lue dans un fichier, ou {} s'il est absent ou abîmé
	if not FileAccess.file_exists(c): return {}
	var js := JSON.new(); if js.parse(FileAccess.get_file_as_string(c)) != OK or not js.data is Dictionary: return {}
	var j: Dictionary = js.data; var m := _defaut(); if not j.has("poss"): return {}
	for k: String in m: if j.has(k) and (m[k] is Dictionary) != (j[k] is Dictionary): return {}
	return j
static func _ranger(c: String) -> bool: ## met de côté un fichier abîmé, sans jamais en écraser un autre
	var n := 1; while FileAccess.file_exists(_nom("abimee%d" % n)): n += 1
	return DirAccess.rename_absolute(c, _nom("abimee%d" % n)) == OK
static func _fusion(a: Dictionary, b: Dictionary) -> void: # garde les nouvelles clés par défaut
	for k: String in b:
		if a.has(k) and a[k] is Dictionary and b[k] is Dictionary and not k in ["poss", "records", "gagne", "vu", "rato"]: _fusion(a[k], b[k])
		else: a[k] = b[k]
static func note() -> void: sale = true
static func ecrire() -> void:
	if essai: return
	if not sale: return
	var tmp := _nom("tmp"); var sec := _nom("secours"); var f := FileAccess.open(tmp, FileAccess.WRITE); if f == null: return
	f.store_string(JSON.stringify(d)); f.close(); if _lire(tmp).is_empty(): push_warning("Sauvegarde incomplète : ancienne partie conservée"); return
	if FileAccess.file_exists(F): # la partie d'avant devient la copie de secours ; un fichier abîmé est mis de côté
		if _lire(F).is_empty():
			if not _ranger(F): return
		else:
			if FileAccess.file_exists(sec) and _lire(sec).is_empty() and not _ranger(sec): return
			if DirAccess.rename_absolute(F, sec) != OK: return
	if DirAccess.rename_absolute(tmp, F) == OK: sale = false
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
static func infini(o: bool) -> void: d.infini = o; sale = true; ecrire() ## monnaies illimitées (partie admin) : rien n'est retiré, le vrai solde revient en coupant
static func montant(k: String) -> String: return "∞" if d.infini else UI.nombre(int(d[k])) ## solde affiché : « credits » ou « eclats »
static func payer(c: int, e := 0) -> bool:
	if d.infini: return true
	if int(d.credits) < c or int(d.eclats) < e: return false
	d.credits = int(d.credits) - c; d.eclats = int(d.eclats) - e; note(); return true
static func podiums() -> int: ## places 1 à 3, une par course et par niveau (« gagne » garde la meilleure place de toute course finie)
	return (d.gagne as Dictionary).values().filter(func(p: Variant) -> bool: return int(p) >= 1 and int(p) <= 3).size()
static func perso(id: String) -> Dictionary: ## personnalisation d'un véhicule : c1, c2, metal, matte, nacre, neon, perf...
	return d.poss.get(id, {})
static func habiller(v: Node, id: String, avec := {}) -> void: ## applique les couleurs et améliorations enregistrées ; v : Vehicule ou Modele ; avec : une autre tenue, pour un essai
	var c := Catalogue.fiche(id); var p := perso(id) if avec.is_empty() else avec; var m: Modele = v.m if v is Vehicule else v
	m.teinte(Color(String(p.get("c1", c.c1))), Color(String(p.get("c2", c.c2))), p.get("metal", c.metal), p.get("matte", 0.0), p.get("nacre", 0.0)); if p.has("neon"): var n := Color(String(p.neon)); m.regle("neon", n)
	m.regle("usure", float(p.get("usure", 0.0))); m.phare = Color(String(p.get("phare", "ffffff"))); m.regle("phare_c", m.phare)
	m.equiper(p)
	if v is Vehicule: v.regler(p)
