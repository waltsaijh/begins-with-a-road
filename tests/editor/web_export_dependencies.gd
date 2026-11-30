extends SceneTree
## Guard the Web preset's explicit art exclusions, including dependencies inside binary .res files.
var excluded := {}
var scanned := 0
var failures := 0

func _initialize() -> void:
	var config := ConfigFile.new()
	if config.load("res://export_presets.cfg") != OK:
		push_error("Cannot read export_presets.cfg")
		quit(1)
		return
	for section in config.get_sections():
		if config.get_value(section, "name", "") == "Web" and config.get_value(section, "export_filter", "") == "exclude":
			for path: String in config.get_value(section, "export_files", PackedStringArray()):
				excluded[path] = true
	for folder in ["res://assets", "res://scenes", "res://scripts"]:
		_scan(folder)
	for profile: Troop in TroopCatalog.all():
		if profile.detail_model_path.is_empty(): continue
		var path := _path(profile.detail_model_path)
		if excluded.has(path) or not ResourceLoader.exists(path, "PackedScene"):
			_fail(profile.resource_path, path)
	print("WEB_EXPORT_DEPENDENCIES ", JSON.stringify({"resources":scanned, "excluded":excluded.size(), "failures":failures}))
	quit(int(failures > 0))

func _scan(folder: String) -> void:
	for name in DirAccess.get_files_at(folder):
		var file := folder.path_join(name)
		if excluded.has(file) or name.get_extension() not in ["res", "tres", "tscn", "scn", "gd", "gdshader", "gdshaderinc"]: continue
		scanned += 1
		for dependency in ResourceLoader.get_dependencies(file):
			# An entry can be a UID, a path, or UID::Type::fallback_path.
			for token in dependency.split("::"):
				var path := _path(token)
				if excluded.has(path):
					_fail(file, path)
					break
	for name in DirAccess.get_directories_at(folder):
		if not name.begins_with("."): _scan(folder.path_join(name))

func _path(token: String) -> String:
	if token.begins_with("uid://"):
		var uid := ResourceUID.text_to_id(token)
		if ResourceUID.has_id(uid): return ResourceUID.get_id_path(uid)
	return token

func _fail(owner_path: String, dependency: String) -> void:
	failures += 1
	push_error("%s requires missing or Web-excluded resource %s" % [owner_path, dependency])
