class_name Reseau
## Réseau routier : tracés, graphe pour le GPS et la circulation.
static var R := {}
static var V := {}
static var N: PackedVector3Array
static var A := {} # nœud → [[voisin, longueur, route, i0, i1]]
static var gr := {}
static var ponts: Array = [] # [tracé vu de dessus, largeur, piste ?, centre, rayon] : ponts, digues et tunnels, absents de l’image des routes
static var interdit := {} # sens uniques : (de, vers) refusés
static var isoles := {} # circuits fermés, sans liaison avec le reste du réseau : le guidage vise la route voisine
static func _ouvrages(p: PackedVector3Array, ou: PackedByteArray, w: float, terre: bool) -> void: ## découpe chaque ouvrage en bouts d’environ 80 m, pour la carte
	var i := 0
	while i < p.size():
		if ou[i] == 0: i += 1; continue
		var L := PackedVector2Array(); var a := maxi(i - 2, 0)
		while i < p.size() and ou[i] == 1: i += 1
		var b := mini(i + 1, p.size() - 1); var k := a
		while true:
			L.append(Vector2(p[k].x, p[k].z))
			if L.size() == 5 or k == b: if L.size() > 1: ponts.append([L, w, terre, (L[0] + L[L.size() - 1]) * 0.5, L[0].distance_to(L[L.size() - 1]) * 0.5 + 12.0]); L = PackedVector2Array([L[L.size() - 1]])
			if k == b: break
			k = mini(k + 4, b)
static var LR := {} # route → [[nœud de départ, lien]]
static var deg := {} # nombre de branches de chaque nœud, sens interdits compris
static var _g := {} # cellule de 96 m → [numéro de route, indice, …]
static var _ids: Array[String] = []
static func init() -> void: ## le graphe est calculé d'avance par tools/world/graphe.py
	if not R.is_empty(): return
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/roads.json")):
		var p := PackedVector3Array(); var ou := PackedByteArray(); for q: Array in r.p: p.append(Vector3(q[0], q[1], q[2])); ou.append(1 if q.size() > 3 and q[3] else 0)
		R[r.id] = {"nom": r.name, "t": r.t, "w": r.w, "p": p, "o": ou, "dc": r.has("dc"), "tour": r.has("dc") or r.has("rond"), "rond": r.has("rond"), "br": r.has("br"), "sent": r.has("sent")}; _ouvrages(p, ou, r.w, r.t == "dirt"); LR[r.id] = []; var n := _ids.size(); _ids.append(r.id)
		for i in p.size():
			var c := Vector2i(floori(p[i].x / 96.0), floori(p[i].z / 96.0)); if not _g.has(c): _g[c] = []
			_g[c].append_array([n, i])
	V = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/ville.json"))
	for n: Array in V.nodes: N.append(Vector3(n[0], V.y, n[1]))
	for e: Array in V.edges:
		var a := int(e[0]); var b := int(e[1]); var l := N[a].distance_to(N[b]); _lien(a, b, "", 0, 0, l, l); _lien(b, a, "", 0, 0, l, l)
		if e.size() > 4: interdit[Vector2i(b, a)] = true
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/reseau.json"))
	for n: Array in J.noeuds: N.append(Vector3(n[0], n[1], n[2]))
	for l: Array in J.liens: _lien(int(l[0]), int(l[1]), l[2], int(l[3]), int(l[4]), l[5], l[6]); LR[l[2]].append([int(l[0]), A[int(l[0])][-1]])
	var vu := {}
	for n: int in A: for l: Array in A[n]: var k := [mini(n, l[0]), maxi(n, l[0]), l[2], mini(l[3], l[4])]; if not vu.has(k): vu[k] = true; deg[n] = deg.get(n, 0) + 1; deg[l[0]] = deg.get(l[0], 0) + 1
	var vois := {}; for n: int in A: for l: Array in A[n]: vois.get_or_add(n, []).append(l[0]); vois.get_or_add(l[0], []).append(n)
	var relie := {0: true}; var F := [0]
	while not F.is_empty(): for x: int in vois.get(F.pop_back(), []): if not relie.has(x): relie[x] = true; F.append(x)
	for id: String in LR: if not (LR[id] as Array).any(func(e: Array) -> bool: return relie.has(e[0])): isoles[id] = true
static func _lien(a: int, b: int, id: String, i: int, j: int, l: float, cout: float) -> void: ## se parcourt de a vers b seulement
	if not A.has(a): A[a] = []
	A[a].append([b, l, id, i, j, cout])
static func sens(l: Array) -> int: ## sens de parcours du tracé ; sur la boucle, une chaussée fait le tour complet dans chaque sens
	return (1 if l[4] > l[3] else -1) if not R[l[2]].tour else l[6] if l.size() > 6 else _sens_boucle(l)
static func _sens_boucle(l: Array) -> int: # le lien qui referme la boucle a des indices inversés : la longueur tranche
	var p: PackedVector3Array = R[l[2]].p; var direct := longueur(p, l[3], l[4]); var s := 1 if l[4] > l[3] else -1; if absf(longueur(p, 0, p.size() - 1) - direct - l[1]) < absf(direct - l[1]): s = -s
	l.append(s); return s
static func indices(id: String, i: int, j: int, s: int) -> PackedInt32Array: ## suite des points de i à j ; la boucle se referme sur elle-même
	var o := PackedInt32Array([i]); var n: int = R[id].p.size(); var k := i
	while k != j and o.size() <= n:
		k += s; if k < 0: k = n - 2
		elif k >= n: k = 1
		o.append(k)
	return o
static func trace(l: Array, i := -1, j := -1) -> PackedVector3Array: ## points d'un lien, de l'indice i à l'indice j ; sur l'autoroute, au milieu de la bonne chaussée
	var r: Dictionary = R[l[2]]; var s := sens(l); var o := PackedVector3Array(); var p: PackedVector3Array = r.p; var n := p.size()
	for k in indices(l[2], l[3] if i < 0 else i, l[4] if j < 0 else j, s):
		if r.dc: var d := (p[mini(k + 1, n - 1)] - p[maxi(k - 1, 0)]) * s; d.y = 0.0; o.append(p[k] + d.normalized().cross(Vector3.UP) * 4.85)
		else: o.append(p[k])
	return o
static func proche(p: PackedVector3Array, q: Vector3) -> int:
	var b := 0; var d := 1e18
	for i in p.size(): var e := p[i].distance_squared_to(q); if e < d: d = e; b = i
	return b
static func longueur(p: PackedVector3Array, i: int, j: int) -> float:
	var s := 0.0; for k in range(mini(i, j), maxi(i, j)): s += p[k].distance_to(p[k + 1])
	return s
static func pres(q: Vector3, types := ["hwy", "road", "track", "pave", "dirt"], reliees := false) -> Dictionary: ## route la plus proche : {id, i, p, d, dir} ; reliees : seulement celles que le guidage peut rejoindre
	var b := {"d": 1e9}; var bd := 1e18; var bn := -1; var bk := 0; var c0 := Vector2i(floori(q.x / 96.0), floori(q.z / 96.0)); var ok := {}
	for r in 60: # cercles de cellules de plus en plus larges
		if bn >= 0 and bd < pow((r - 1) * 96.0, 2.0): break
		for j in range(-r, r + 1):
			for i in (range(-r, r + 1) if absi(j) == r else [-r, r]):
				var L: Variant = _g.get(c0 + Vector2i(i, j)); if L == null: continue
				for m in range(0, L.size(), 2):
					var n: int = L[m]; if not ok.has(n): ok[n] = R[_ids[n]].t in types and not (reliees and isoles.has(_ids[n]))
					if not ok[n]: continue
					var e := (R[_ids[n]].p as PackedVector3Array)[L[m + 1]].distance_squared_to(q); if e < bd: bd = e; bn = n; bk = L[m + 1]
	if bn >= 0: var p: PackedVector3Array = R[_ids[bn]].p; b = {"d": sqrt(bd), "id": _ids[bn], "i": bk, "p": p[bk], "dir": (p[mini(bk + 1, p.size() - 1)] - p[maxi(bk - 1, 0)]).normalized()}
	var hv := Vector2(maxf(absf(q.x - 470.0) - 960.0, 0.0), maxf(absf(q.z - 2430.0) - 960.0, 0.0)).length(); if hv > b.d: return b # la ville est plus loin
	for i in mini(N.size(), V.nodes.size()):
		for l: Array in A.get(i, []):
			if l[2] != "" or l[0] < i: continue
			var c := Geometry3D.get_closest_point_to_segment(q, N[i], N[l[0]]); var e := c.distance_to(q); if e < b.d: b = {"d": e, "id": "", "i": i, "j": l[0], "p": c, "dir": (N[l[0]] - N[i]).normalized()}
	return b
static func _ancre(q: Vector3, arrivee: bool) -> Array: ## accroche un point au réseau : [[nœud, coût, tracé, lien, indice]]
	var r := pres(q, ["hwy", "road", "track", "pave", "dirt"], true); var o := []; if not r.has("id"): return o
	if r.id == "":
		for n: int in [r.i, r.j]: var a: int = r.j if n == r.i else r.i; if not interdit.has(Vector2i(n, a) if arrivee else Vector2i(a, n)): o.append([n, N[n].distance_to(r.p), PackedVector3Array([N[n], r.p] if arrivee else [r.p, N[n]]), null, 0])
		return o
	var k: int = r.i; if R[r.id].tour: k = k % (R[r.id].p.size() - 1) # boucle fermée : le dernier point est aussi le premier
	var cote := signf((q - r.p).dot((r.dir as Vector3).cross(Vector3.UP)))
	for e: Array in LR[r.id]:
		var l: Array = e[1]; var s := sens(l); if R[r.id].dc and cote * s < 0.0: continue
		var I := indices(l[2], l[3], l[4], s); if not k in I: continue
		var T := trace(l, l[3], k) if arrivee else trace(l, k, l[4]); o.append([e[0] if arrivee else l[0], longueur(T, 0, T.size() - 1) * l[5] / l[1], T, l, k])
	return o
static func chemin(a: Vector3, b: Vector3) -> PackedVector3Array: ## itinéraire GPS le long des routes, dans le bon sens
	var da := _ancre(a, false); var fi := _ancre(b, true); if da.is_empty() or fi.is_empty(): return PackedVector3Array()
	var D := {}; var P := {}; var Q: Array = []; var vu := {}; var mieux := 1e18; var bout: Array = []; var direct := PackedVector3Array()
	for x: Array in da: # départ et arrivée sur le même tronçon
		for y: Array in fi:
			if x[3] == null or not is_same(x[3], y[3]): continue
			var l: Array = x[3]; var I := indices(l[2], l[3], l[4], sens(l)); if I.find(x[4]) <= I.find(y[4]): direct = trace(l, x[4], y[4]); mieux = longueur(direct, 0, direct.size() - 1) * l[5] / l[1]
	for x: Array in da: if x[1] < D.get(x[0], 1e18): D[x[0]] = x[1]; P[x[0]] = [-1, x[2]]; Q.append([x[1], x[0]])
	var cmp := func(u: Array, v: Array) -> bool: return u[0] > v[0]
	Q.sort_custom(cmp)
	while not Q.is_empty():
		var c: Array = Q.pop_back(); if c[0] >= mieux: break
		if vu.has(c[1]): continue
		vu[c[1]] = true
		for y: Array in fi: if y[0] == c[1] and c[0] + y[1] < mieux: mieux = c[0] + y[1]; bout = y
		for l: Array in A.get(c[1], []):
			var d: float = c[0] + l[5]; if d < D.get(l[0], 1e18) and not (l[2] == "" and interdit.has(Vector2i(c[1], l[0]))): D[l[0]] = d; P[l[0]] = [c[1], l]; var e := [d, l[0]]; Q.insert(Q.bsearch_custom(e, cmp), e)
	if bout.is_empty(): return direct
	var S: Array[PackedVector3Array] = [bout[2]]; var n: int = bout[0]
	while n >= 0:
		var x: Array = P[n]; if x[0] < 0: S.push_front(x[1])
		else: S.push_front(PackedVector3Array([N[x[0]], N[n]]) if x[1][2] == "" else trace(x[1]))
		n = x[0]
	var o := PackedVector3Array(); for s in S: for q in s: if o.is_empty() or o[-1].distance_squared_to(q) > 0.5: o.append(q)
	return o
static func rue(q: Vector3) -> String: ## nom de la rue ou de la route la plus proche
	var b := 22.0; var n := ""
	if q.y < 60.0 and q.x > -500.0 and q.x < 1400.0 and q.z > 1500.0:
		for e: Array in V.edges: var A_ := N[int(e[0])]; var B_ := N[int(e[1])]; var c := Geometry3D.get_closest_point_to_segment(Vector3(q.x, A_.y, q.z), A_, B_); var d: float = Vector2(c.x - q.x, c.z - q.z).length() - float(e[2]) * 0.4; if d < b: b = d; n = e[3]
		if n != "": return n
	var r := pres(q); return R[r.id].nom if r.has("id") and r.id != "" and r.d < 45.0 else ""
static func lisse(p: PackedVector3Array, pas: float, boucle := false) -> PackedVector3Array: ## points régulièrement espacés
	var o := PackedVector3Array(); var n := p.size(); var reste := 0.0
	for i in (n if boucle else n - 1):
		var a := p[i]; var b := p[(i + 1) % n]; var l := a.distance_to(b); if l < 0.01: continue
		while reste < l: o.append(a.lerp(b, reste / l)); reste += pas
		reste -= l
	if not boucle: o.append(p[-1])
	return o
