class_name Garderobe
## Garde-robe de Rato : chaque vêtement est une fiche (forme, tissus, couleurs, prix). Pour en ajouter un sans nouvelle forme, une ligne dans A suffit. Formes : tools/persos/robe.py.
const COTON := 0; const DENIM := 1; const CUIR := 2; const NYLON := 3; const LAINE := 4; const COTE := 5; const METAL := 6; const GOMME := 7; const MOUTON := 8; const TOILE := 9; const PISTE := 10 # tissus de perso.gdshaderinc
const RAYONS := [["haut", "Hauts"], ["bas", "Bas"], ["pieds", "Pieds"], ["gants", "Gants"]]
const BASE := {"haut": "sweat", "bas": "jean", "pieds": "baskets", "gants": ""}
# motifs du haut : 1 manches, 2 bandes sur les bras, 4 bande de poitrine, 8 épaules, 16 fermeture, 32 pressions, 64 matelassage, 128 bandes sur les jambes, 256 rayures, 512 poches ; du bas : 1 bandes, 2 poches, 4 genoux, 8 rabats
# r rayon, f fichier, prix en crédits (0 : à Rato depuis le début), gain condition de course, m {matière : [couleur, tissu]}, mo motif, ch couleurs que le joueur choisit, tout : haut et bas d'un seul tenant, peau visible, coupe : le pantalon rentre dans la botte à cette hauteur
const A := {
	"sweat": {"nom": "Sweat à capuche", "r": "haut", "f": "sweat", "prix": 0, "ch": [[1, "Tissu"], [10, "Bords"]]},
	"tshirt": {"nom": "T-shirt", "r": "haut", "f": "tshirt", "prix": 400, "m": {16: ["d9d6cc", COTON], 17: ["d9d6cc", COTE]}, "ch": [[16, "Tissu"], [17, "Col"]], "peau": "peau_bras"},
	"mariniere": {"nom": "T-shirt rayé", "r": "haut", "f": "tshirt", "prix": 600, "m": {16: ["dedbd0", COTON], 17: ["1c2a44", COTON]}, "mo": 256, "ch": [[16, "Fond"], [17, "Rayures"]], "peau": "peau_bras"},
	"maillot": {"nom": "Maillot d'écurie", "r": "haut", "f": "tshirt", "prix": 900, "m": {16: ["8c1a1c", COTON], 17: ["e4e0d4", COTON]}, "mo": 4 + 2, "ch": [[16, "Tissu"], [17, "Bandes"]], "peau": "peau_bras"},
	"teddy": {"nom": "Teddy", "r": "haut", "f": "teddy", "prix": 2200, "m": {16: ["1b2f4a", LAINE], 17: ["d8cfb8", CUIR], 18: ["1b2f4a", COTE], 19: ["c9c6bd", METAL]}, "mo": 1 + 32 + 512, "ch": [[16, "Corps"], [17, "Manches"], [18, "Bords"]]},
	"coupevent": {"nom": "Coupe-vent", "r": "haut", "f": "teddy", "prix": 1600, "m": {16: ["23272b", NYLON], 17: ["c24a14", NYLON], 18: ["17191b", COTE], 19: ["8f9296", METAL]}, "mo": 8 + 16 + 512, "ch": [[16, "Bas"], [17, "Épaules"], [18, "Bords"]]},
	"cuir": {"nom": "Blouson de motard", "r": "haut", "f": "cuir", "prix": 4500, "m": {16: ["17140f", CUIR], 17: ["17140f", CUIR], 19: ["b5b2aa", METAL]}, "mo": 16 + 64 + 512, "ch": [[16, "Cuir"]]},
	"cuir_bande": {"nom": "Blouson de piste", "r": "haut", "f": "cuir", "prix": 5200, "m": {16: ["1a1a1c", CUIR], 17: ["b3261c", CUIR], 19: ["b5b2aa", METAL]}, "mo": 2 + 4 + 16, "ch": [[16, "Cuir"], [17, "Bandes"]]},
	"daim": {"nom": "Blouson en daim", "r": "haut", "f": "cuir", "prix": 3600, "m": {16: ["7a5230", TOILE], 17: ["5a3a20", TOILE], 19: ["6b4a22", METAL]}, "mo": 8 + 32 + 512, "ch": [[16, "Daim"], [17, "Épaules"]]},
	"doudoune": {"nom": "Doudoune", "r": "haut", "f": "doudoune", "prix": 3800, "m": {16: ["b8481a", NYLON], 17: ["1c1e21", NYLON], 19: ["2a2c2f", METAL]}, "mo": 16, "ch": [[16, "Tissu"]]},
	"doudoune_duo": {"nom": "Doudoune des cimes", "r": "haut", "f": "doudoune", "prix": 4400, "m": {16: ["1f4a5c", NYLON], 17: ["d6b23a", NYLON], 19: ["2a2c2f", METAL]}, "mo": 8 + 16, "ch": [[16, "Bas"], [17, "Épaules"]]},
	"salopette": {"nom": "Salopette de garage", "r": "haut", "f": "salopette", "prix": 2600, "m": {16: ["c9c4b6", COTON], 17: ["2b4668", DENIM], 18: ["2b4668", DENIM], 19: ["b89a56", METAL]}, "ch": [[17, "Salopette"], [18, "Bretelles"], [16, "T-shirt"]], "tout": true, "peau": "peau_bras"},
	"bleu": {"nom": "Bleu de mécano", "r": "haut", "f": "combi", "prix": 2400, "m": {16: ["2c4a78", TOILE], 17: ["23395c", TOILE], 19: ["b5b2aa", METAL]}, "mo": 16 + 512, "ch": [[16, "Toile"], [17, "Col et ceinture"]], "tout": true},
	"combi": {"nom": "Combinaison de pilote", "r": "haut", "f": "combi", "prix": 0, "gain": ["podiums", 3], "m": {16: ["a3181a", PISTE], 17: ["e6e2d8", PISTE], 19: ["c4c2bb", METAL]}, "mo": 2 + 16 + 128, "ch": [[16, "Combinaison"], [17, "Bandes"]], "tout": true},
	"combi_championne": {"nom": "Combinaison de champion", "r": "haut", "f": "combi", "prix": 0, "gain": ["victoires", 10], "m": {16: ["121214", PISTE], 17: ["c79a34", PISTE], 19: ["c79a34", METAL]}, "mo": 2 + 4 + 16 + 64 + 128, "ch": [[16, "Combinaison"], [17, "Bandes"]], "tout": true},
	"jean": {"nom": "Jean", "r": "bas", "f": "jean", "prix": 0, "ch": [[2, "Toile"]]},
	"jogging": {"nom": "Jogging", "r": "bas", "f": "jogging", "prix": 600, "m": {20: ["3a3d42", COTON], 21: ["3a3d42", COTE]}, "ch": [[20, "Tissu"], [21, "Chevilles"]]},
	"jogging_bande": {"nom": "Jogging à bandes", "r": "bas", "f": "jogging", "prix": 800, "m": {20: ["16191d", COTON], 21: ["dcd8cc", COTON]}, "mo": 1, "ch": [[20, "Tissu"], [21, "Bandes"]]},
	"short": {"nom": "Short", "r": "bas", "f": "short", "prix": 500, "m": {20: ["8a7a5c", TOILE], 21: ["8a7a5c", TOILE], 23: ["dedbd2", COTE]}, "mo": 2, "ch": [[20, "Toile"], [23, "Chaussettes"]], "peau": "peau_jambes"},
	"short_sport": {"nom": "Short de sport", "r": "bas", "f": "short", "prix": 600, "m": {20: ["1d3f2c", NYLON], 21: ["e2ded2", NYLON], 23: ["e2ded2", COTE]}, "mo": 1, "ch": [[20, "Tissu"], [21, "Bandes"], [23, "Chaussettes"]], "peau": "peau_jambes"},
	"cargo": {"nom": "Pantalon à poches", "r": "bas", "f": "chaud", "prix": 1200, "m": {20: ["4c4a34", TOILE], 21: ["3c3a29", TOILE]}, "mo": 2 + 8, "ch": [[20, "Toile"]]},
	"ski": {"nom": "Pantalon de neige", "r": "bas", "f": "chaud", "prix": 1800, "m": {20: ["1c1e22", NYLON], 21: ["b8481a", NYLON]}, "mo": 1 + 4 + 8, "ch": [[20, "Tissu"], [21, "Bandes"]]},
	"baskets": {"nom": "Baskets", "r": "pieds", "f": "baskets", "prix": 0, "ch": [[3, "Toile"]]},
	"montantes": {"nom": "Baskets montantes", "r": "pieds", "f": "montantes", "prix": 900, "m": {24: ["7d1719", TOILE], 25: ["e2ded2", GOMME], 26: ["e2ded2", COTON]}, "ch": [[24, "Toile"], [25, "Semelle"], [26, "Lacets"]]},
	"montantes_cuir": {"nom": "Montantes en cuir", "r": "pieds", "f": "montantes", "prix": 1300, "m": {24: ["dcd8cd", CUIR], 25: ["dcd8cd", GOMME], 26: ["26282b", COTON]}, "ch": [[24, "Cuir"], [25, "Semelle"], [26, "Lacets"]]},
	"bottes_moto": {"nom": "Bottes de moto", "r": "pieds", "f": "moto", "prix": 1900, "m": {24: ["15120e", CUIR], 25: ["0e0e0f", GOMME], 26: ["1d1914", CUIR], 27: ["b9b6ad", METAL]}, "ch": [[24, "Cuir"]]},
	"bottes_neige": {"nom": "Bottes de neige", "r": "pieds", "f": "neige", "prix": 1500, "m": {24: ["33373d", NYLON], 25: ["101113", GOMME], 26: ["c9bda6", MOUTON]}, "ch": [[24, "Tissu"], [26, "Fourrure"]], "coupe": 0.236},
	"bottines": {"nom": "Bottines de pilote", "r": "pieds", "f": "bottines", "prix": 0, "gain": ["podiums", 1], "m": {24: ["a3181a", TOILE], 25: ["161618", GOMME], 26: ["e6e2d8", CUIR], 27: ["e6e2d8", COTON]}, "ch": [[24, "Bottine"], [26, "Brides"]]},
	"gants_moto": {"nom": "Gants de moto", "r": "gants", "f": "gants", "prix": 900, "m": {28: ["17140f", CUIR], 29: ["1b1b1d", GOMME]}, "ch": [[28, "Cuir"], [29, "Coques"]]},
	"mitaines": {"nom": "Mitaines", "r": "gants", "f": "mitaines", "prix": 500, "m": {28: ["4a3018", CUIR]}, "ch": [[28, "Cuir"]]},
	"gants_laine": {"nom": "Gants en laine", "r": "gants", "f": "laine", "prix": 350, "m": {28: ["7a1f22", LAINE]}, "ch": [[28, "Laine"]]},
	"gants_pilote": {"nom": "Gants de pilote", "r": "gants", "f": "gants", "prix": 0, "gain": ["podiums", 1], "m": {28: ["a3181a", PISTE], 29: ["e6e2d8", CUIR]}, "ch": [[28, "Gant"], [29, "Coques"]]},
}
const TENUES := [ # looks complets, portés d'un coup s'ils sont à toi
	["Tous les jours", ["sweat", "jean", "baskets", ""]], ["Pilote", ["combi", "", "bottines", "gants_pilote"]], ["Rue", ["teddy", "jogging_bande", "montantes", ""]], ["Été", ["mariniere", "short", "montantes_cuir", ""]],
	["Montagne", ["doudoune", "ski", "bottes_neige", "gants_laine"]], ["Motard", ["cuir", "jean", "bottes_moto", "gants_moto"]], ["Mécano", ["salopette", "", "bottes_moto", "mitaines"]]]
static func rayon(r: String) -> Array: return A.keys().filter(func(k: String) -> bool: return A[k].r == r)
static func porte(r: Dictionary, k: String) -> String: var i := String(r.get(k, BASE[k])); return i if A.has(i) or k == "gants" and i == "" else String(BASE[k]) ## article porté dans ce rayon
static func entier(r: Dictionary) -> bool: return A[porte(r, "haut")].get("tout", false) ## la tenue du haut couvre aussi les jambes
static func compte(g: Array) -> int: return Sauve.podiums() if g[0] == "podiums" else int(Sauve.d.stats.get("victoires", 0))
static func a_moi(id: String) -> bool:
	if id == "": return true
	var q: Dictionary = A[id]; if q.has("gain"): return compte(q.gain) >= int(q.gain[1]) or (Sauve.d.rato.get("garde", {}) as Dictionary).has(id)
	return q.prix == 0 or (Sauve.d.rato.get("garde", {}) as Dictionary).has(id)
static func condition(id: String) -> String: ## ce qu'il faut faire pour le gagner
	var g: Array = A[id].gain; var n := int(g[1]); var c := mini(compte(g), n); return ("%d podium%s en course" if g[0] == "podiums" else "%d victoire%s en course") % [n, "s" if n > 1 else ""] + ("  ·  %d sur %d" % [c, n] if n > 1 else "")
static func prendre(id: String) -> void: ## range l'article dans l'armoire
	var r: Dictionary = Sauve.d.rato; if not r.has("garde"): r["garde"] = {}
	r.garde[id] = true; Sauve.note()
static func mettre(r: Dictionary, id: String, k := "") -> void: ## k : rayon, utile pour ne rien mettre
	if id == "": r[k] = ""; return
	r[A[id].r] = id
	if A[id].r == "bas" and entier(r): r["haut"] = BASE.haut # une combinaison ne se porte pas avec un pantalon
static func teinte(r: Dictionary, id: String, m: int) -> String: ## couleur choisie, sinon celle de la fiche
	if m < 16: return String((r.get("c", {}) as Dictionary).get(str(m), ""))
	return String(((r.get("cc", {}) as Dictionary).get(id, {}) as Dictionary).get(str(m), A[id].m[m][0]))
static func teindre(r: Dictionary, id: String, m: int, c: String) -> void:
	if m < 16:
		if not r.has("c"): r["c"] = {}
		r.c[str(m)] = c; return
	if not r.has("cc"): r["cc"] = {}
	if not r.cc.has(id): r.cc[id] = {}
	r.cc[id][str(m)] = c
static func lin(h: String) -> Color: return Color(h).srgb_to_linear()
static func habiller(p: Perso, r: Dictionary) -> void: ## r : Sauve.d.rato ou une tenue essayée
	var h := {"haut": "", "bas": "", "pieds": "", "gants": "", "peau_bras": "", "peau_jambes": ""}; var c := PackedVector3Array(); c.resize(16); var t := PackedFloat32Array(); t.resize(16); var mo := {"haut": 0, "bas": 0}; var coupe := 0.0; var tout := entier(r)
	for k: String in BASE:
		var id := porte(r, k); if id == "" or (k == "bas" and tout): continue
		var q: Dictionary = A[id]; h[k] = "hab_" + String(q.f); mo[k] = q.get("mo", 0); coupe = maxf(coupe, q.get("coupe", 0.0)); if q.has("peau"): h[q.peau] = q.peau
		for m: int in q.get("m", {}): var x := lin(teinte(r, id, m)); c[m - 16] = Vector3(x.r, x.g, x.b); t[m - 16] = q.m[m][1]
	p.habits(h); p.mat.set_shader_parameter("robe_c", c); p.mat.set_shader_parameter("robe_t", t); p.mat.set_shader_parameter("motif_h", float(mo.haut)); p.mat.set_shader_parameter("motif_b", float(mo.bas)); p.coupe(coupe)
	p.mat.set_shader_parameter("ourlet", 9.0 if coupe > 0.0 or h.peau_jambes != "" else 0.128) # sous un pantalon, le haut de la chaussure n'est pas dessiné : rien ne perce le tissu
	var cl := {}; for k: String in r.get("c", {}): if String(r.c[k]) != "": cl[int(k)] = lin(r.c[k])
	p.couleurs(cl); p.accessoire("tete", r.get("tete", "")); p.accessoire("yeux", r.get("yeux", ""))
