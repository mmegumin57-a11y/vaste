class_name Gacha
## Invocations, uniquement avec la monnaie gagnée en jouant. 5★ : 1 %, hausse dès 60, garanti au 80e ; 4★ : 8 %, garanti tous les 10 ; vedette une fois sur deux, puis garantie.
const PRIX := 160
const BAN := [
	{"nom": "Ascension nocturne", "v5": ["selene", "monoplace", "kryos", "aurion", "tempest", "vulcan", "neon86", "comete"], "v4": ["celeste", "brutus", "kairos", "ambre61", "titan", "scarabee"]},
	{"nom": "Horizon sans limite", "v5": ["zephyr", "chronos", "foudre", "lumen", "condor", "lame", "nautile", "echassier", "reacteur", "orbe"], "v4": ["salamandre", "blizzard", "quadrige", "faucon", "spectre", "martinet", "colibri", "riviera", "aero"]},
]
static func semaine() -> int: return int(Time.get_unix_time_from_system() / 604800.0)
static func vedette(b: int) -> String: var L: Array = BAN[b].v5; return L[(semaine() + b) % L.size()]
static func vedettes4(b: int) -> Array: var L: Array = BAN[b].v4; var s := semaine(); return [L[s % L.size()], L[(s + 2) % L.size()]]
static func taux(p5: int) -> float: ## chance de 5★ au prochain tirage
	if p5 >= 79: return 1.0
	return 0.01 if p5 < 60 else 0.01 + 0.0495 * float(p5 - 59)
static func reste() -> int: return 80 - int(Sauve.d.gacha.p5)
static func premier() -> bool: return int(Sauve.d.gacha.n) == 0
static func tirer(n: int, b: int) -> Array: ## [{id, e, neuf, rang, bonus, cr, ec}] ; cr, ec : crédits et éclats rendus par un doublon
	var g: Dictionary = Sauve.d.gacha; var r: Array = []; var accueil := premier() and n >= 10
	for i in n:
		g.p5 = int(g.p5) + 1; g.p4 = int(g.p4) + 1; g.n = int(g.n) + 1; var x := randf(); var t := taux(int(g.p5) - 1); var e := 3
		if x < t or (accueil and i == n - 1 and not r.any(func(q: Dictionary) -> bool: return q.e == 5)): e = 5
		elif x < t + 0.08 or int(g.p4) >= 10: e = 4
		var id := ""
		if e == 5:
			g.p5 = 0
			if g.sur or randf() < 0.5: id = vedette(b); g.sur = false
			else: var L: Array = Catalogue.par_etoiles(5).filter(func(q: String) -> bool: return q != vedette(b)); id = L.pick_random(); g.sur = true
		elif e == 4: g.p4 = 0; id = vedettes4(b).pick_random() if randf() < 0.5 else Catalogue.par_etoiles(4).pick_random()
		else: id = Catalogue.par_etoiles(3).pick_random()
		r.append(donner(id))
		(g.histo as Array).push_front([id, int(Time.get_unix_time_from_system())])
	if g.histo.size() > 60: g.histo = g.histo.slice(0, 60)
	Sauve.note(); Sauve.ecrire(); return r
static func donner(id: String) -> Dictionary: ## ajoute un véhicule ; en double : éclats et rang +1 (5 au maximum), puis éclats et crédits
	var e: int = Catalogue.fiche(id).etoiles; var P: Dictionary = Sauve.d.poss
	if id in Sauve.d.admin: Sauve.d.admin.erase(id); P[id]["rang"] = 0; Sauve.note(); return {"id": id, "e": e, "neuf": true, "rang": 0, "bonus": "", "cr": 0, "ec": 0} # prêté par le mode admin : cette fois il est gagné
	if not P.has(id): P[id] = {"rang": 0}; Sauve.note(); return {"id": id, "e": e, "neuf": true, "rang": 0, "bonus": "", "cr": 0, "ec": 0}
	var ec: int = {3: 8, 4: 40, 5: 200}[e]; var rg := int(P[id].get("rang", 0))
	if rg < 5: P[id]["rang"] = rg + 1; Sauve.gagner(0, ec); return {"id": id, "e": e, "neuf": false, "rang": rg + 1, "bonus": "+%d éclats" % ec, "cr": 0, "ec": ec}
	var cr: int = {3: 4000, 4: 15000, 5: 60000}[e]; Sauve.gagner(cr, ec); return {"id": id, "e": e, "neuf": false, "rang": 5, "bonus": "+%s crédits · +%d éclats" % [UI.nombre(cr), ec], "cr": cr, "ec": ec}
