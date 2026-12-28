class_name Reseau
## Réseau routier : tracés, graphe pour le GPS et la circulation.
static var R := {}
static var V := {}
static var N: PackedVector3Array
static var A := {} # nœud → [[voisin, longueur, route, i0, i1]]
static var gr := {}
static var ponts: Array = [] # [tracé vu de dessus, largeur, piste ?, centre, rayon] : ponts, digues et tunnels, absents de l’image des routes
static var interdit := {} # sens uniques : (de, vers) refusés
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
static func init() -> void:
	if not R.is_empty(): return
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/roads.json")):
		var p := PackedVector3Array(); var ou := PackedByteArray(); for q: Array in r.p: p.append(Vector3(q[0], q[1], q[2])); ou.append(1 if q.size() > 3 and q[3] else 0)
		R[r.id] = {"nom": r.name, "t": r.t, "w": r.w, "p": p, "o": ou}; _ouvrages(p, ou, r.w, r.t == "dirt")
	V = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/ville.json"))
	for n: Array in V.nodes: N.append(Vector3(n[0], V.y, n[1]))
	for e: Array in V.edges:
		_lien(int(e[0]), int(e[1]), "", 0, 0, N[int(e[0])].distance_to(N[int(e[1])]))
		if e.size() > 4: interdit[Vector2i(int(e[1]), int(e[0]))] = true
	for id: String in R: # points de rencontre entre routes : extrémités raccordées au plus proche
		var p: PackedVector3Array = R[id].p; var c: Array[int] = [0, p.size() - 1]
		for o: String in R:
			if o == id: continue
			for e: Vector3 in [R[o].p[0], R[o].p[-1]]: var k := proche(p, e); if p[k].distance_to(e) < 26.0: c.append(k)
		c.sort(); var pk := -1; var pn := -1
		for k in c:
			if k == pk: continue
			var n := _noeud(p[k]); if pk >= 0 and n != pn: _lien(pn, n, id, pk, k, longueur(p, pk, k) * (1.0 if R[id].t in ["hwy", "road"] else 1.6))
			pk = k; pn = n
static func _noeud(p: Vector3) -> int:
	for i in N.size(): if N[i].distance_to(p) < 30.0: return i
	N.append(p); return N.size() - 1
static func _lien(a: int, b: int, id: String, i: int, j: int, l: float) -> void:
	if not A.has(a): A[a] = []
	if not A.has(b): A[b] = []
	A[a].append([b, l, id, i, j]); A[b].append([a, l, id, j, i])
static func proche(p: PackedVector3Array, q: Vector3) -> int:
	var b := 0; var d := 1e18
	for i in p.size(): var e := p[i].distance_squared_to(q); if e < d: d = e; b = i
	return b
static func longueur(p: PackedVector3Array, i: int, j: int) -> float:
	var s := 0.0; for k in range(mini(i, j), maxi(i, j)): s += p[k].distance_to(p[k + 1])
	return s
static func pres(q: Vector3, types := ["hwy", "road", "track", "pave", "dirt"]) -> Dictionary: ## route la plus proche : {id, i, p, d, dir}
	var b := {"d": 1e9}
	for id: String in R:
		if not R[id].t in types: continue
		var p: PackedVector3Array = R[id].p
		for i in range(0, p.size(), 6): var d := p[i].distance_to(q); if d < b.d + 30.0: for k in range(maxi(0, i - 3), mini(p.size(), i + 4)): var e := p[k].distance_to(q); if e < b.d: b = {"d": e, "id": id, "i": k, "p": p[k], "dir": (p[mini(k + 1, p.size() - 1)] - p[maxi(k - 1, 0)]).normalized()}
	for i in N.size():
		if i >= V.nodes.size(): break
		for l: Array in A.get(i, []):
			if l[2] != "" or l[0] < i: continue
			var c := Geometry3D.get_closest_point_to_segment(q, N[i], N[l[0]]); var e := c.distance_to(q); if e < b.d: b = {"d": e, "id": "", "i": i, "p": c, "dir": (N[l[0]] - N[i]).normalized()}
	return b
static func chemin(a: Vector3, b: Vector3) -> PackedVector3Array: ## itinéraire GPS le long des routes
	var na := _pn(a); var nb := _pn(b); var D := {na: 0.0}; var P := {}; var Q: Array = [[0.0, na]]; var vu := {}
	while not Q.is_empty():
		var m := 0; for i in Q.size(): if Q[i][0] < Q[m][0]: m = i
		var c: Array = Q[m]; Q.remove_at(m); if vu.has(c[1]): continue
		vu[c[1]] = true; if c[1] == nb: break
		for l: Array in A.get(c[1], []): var d: float = c[0] + l[1]; if d < D.get(l[0], 1e18) and not (l[2] == "" and interdit.has(Vector2i(c[1], l[0]))): D[l[0]] = d; P[l[0]] = [c[1], l]; Q.append([d, l[0]])
	var S: Array[PackedVector3Array] = []; var n := nb
	while P.has(n):
		var l: Array = P[n][1]; var s := PackedVector3Array()
		if l[2] == "": s = [N[P[n][0]], N[n]]
		else: s = R[l[2]].p.slice(mini(l[3], l[4]), maxi(l[3], l[4]) + 1); if l[3] > l[4]: s.reverse()
		S.push_front(s); n = P[n][0]
	var o := PackedVector3Array(); for s in S: o.append_array(s)
	if o.size() > 3: # commence et finit au point le plus proche du départ et de l'arrivée
		var i := proche(o, a); var j := proche(o, b); if j > i: o = o.slice(i, j + 1)
	return o
static func _pn(q: Vector3) -> int:
	var b := 0; var d := 1e18
	for i in N.size(): var e := N[i].distance_squared_to(q); if e < d and A.has(i): d = e; b = i
	return b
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
