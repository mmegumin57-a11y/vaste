class_name Donnees
## Accès aux données lourdes. Sur PC en développement : fichiers bruts. Dans les versions exportées et sur téléphone : fichiers compressés (.z, .vpz) et textures réduites (assets/m), fabriqués par tools/alleger.py.
static var leger := -1
static func est_leger() -> bool:
	if leger < 0: leger = 1 if (not World.hq or "--leger" in OS.get_cmdline_user_args()) and not "--brut" in OS.get_cmdline_user_args() else 0
	return leger == 1
static func lire(p: String) -> PackedByteArray:
	if (est_leger() or not FileAccess.file_exists(p)) and FileAccess.file_exists(p + ".z"):
		var b := FileAccess.get_file_as_bytes(p + ".z"); return b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_ZSTD)
	return FileAccess.get_file_as_bytes(p)
static func paquet(n: String) -> String: ## chemin du paquet de cellules : compressé cellule par cellule si possible
	var z := "res://assets/world/%s.vpz" % n; var p := "res://assets/world/%s.vpak" % n
	return z if (est_leger() or not FileAccess.file_exists(p)) and FileAccess.file_exists(z) else p
static func tex(p: String) -> Texture:
	return load(chemin(p))
static func texc(p: String) -> TextureLayered:
	return load(chemin(p))
static func chemin(p: String) -> String:
	if World.hq and not "--texm" in OS.get_cmdline_user_args(): return p
	var m := "res://assets/m/" + p.get_file(); return m if ResourceLoader.exists(m) else p
