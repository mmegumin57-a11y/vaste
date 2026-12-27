class_name Vmsh
## Lecteur du format maillage maison (.vmsh) avec cache.
static var cache := {}
static func load_mesh(n: String, dir := "models") -> ArrayMesh:
	var key := dir + "/" + n
	if cache.has(key): return cache[key]
	var m := parse(Donnees.lire("res://assets/%s/%s.vmsh" % [dir, n])); cache[key] = m; return m
static func parse(b: PackedByteArray, at := 0) -> ArrayMesh:
	var m := ArrayMesh.new(); var ns := b.decode_u32(at + 4); var o := at + 8
	for s in ns:
		var nm := b.slice(o, o + 32).get_string_from_ascii(); var nv := b.decode_u32(o + 32); var ni := b.decode_u32(o + 36); var fl := b.decode_u32(o + 40); o += 44; var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8
		if fl & 1: a[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8
		var c := PackedColorArray(); c.resize(nv); var raw := b.slice(o, o + nv * 4); o += nv * 4
		for i in nv: var k := i * 4; c[i] = Color(raw[k] / 255.0, raw[k + 1] / 255.0, raw[k + 2] / 255.0, raw[k + 3] / 255.0)
		a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array(); o += ni * 4
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(s, nm)
	return m
