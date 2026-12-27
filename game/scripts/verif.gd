extends Node
func _ready() -> void: ## charge tous les scripts pour repérer les erreurs de syntaxe
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd") and f != "verif.gd": load("res://scripts/" + f)
	for f in DirAccess.get_files_at("res://scripts/ui") if DirAccess.dir_exists_absolute("res://scripts/ui") else PackedStringArray(): if f.ends_with(".gd"): load("res://scripts/ui/" + f)
	get_tree().quit()
