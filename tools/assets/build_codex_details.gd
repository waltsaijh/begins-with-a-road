extends SceneTree
## Codex (圖鑑) detail models for enemies outside the Art G set: wraps
## assets/models/enemies/<dir>/<id>_detail.glb (from tools/assets/blender/codex_details.py)
## into <id>_detail.tscn / .res the same way build_enemy_art_g.gd does for its troops, and
## points the troop's detail_model_path at it. The game models are not touched.
## Run: godot --headless --path . --script res://tools/assets/build_codex_details.gd
## large_rats is an Art G troop: build_enemy_art_g.gd -- --only=large_rats builds the same detail
## scene, but only its --use pass links it, so this script links it too.
const ArtG = preload("res://tools/assets/build_enemy_art_g.gd")
const MODELS := {"breaker": "res://assets/models/enemies/elite/", "horn_player": "res://assets/models/enemies/elite/",
	"rat_collector": "res://assets/models/enemies/elite/", "large_rats": "res://assets/models/enemies/art_g/"}

func _initialize() -> void: build.call_deferred()

func build() -> void:
	for troop: String in MODELS:
		var dir: String = MODELS[troop]
		var source := load(dir+troop+"_detail.glb") as PackedScene
		assert(source != null, "Missing "+dir+troop+"_detail.glb")
		var imported := source.instantiate()
		var root := Node3D.new()
		root.name = ArtG.root_name(troop)+"Detail"
		for mesh: MeshInstance3D in imported.find_children("*", "MeshInstance3D", true, false):
			var part := MeshInstance3D.new()
			part.name = "Detail"
			part.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)*mesh.transform  # catalog camera sits on +Z: face it
			var mesh_path := dir+troop+"_detail.res"
			assert(ResourceSaver.save(ArtG.graded(mesh.mesh), mesh_path, ResourceSaver.FLAG_COMPRESS) == OK)
			part.mesh = load(mesh_path)
			part.material_override = ArtG.SolidColor
			root.add_child(part)
			part.owner = root
		imported.free()
		var packed := PackedScene.new()
		assert(packed.pack(root) == OK)
		assert(ResourceSaver.save(packed, dir+troop+"_detail.tscn") == OK)
		root.free()
		link_detail("res://assets/data/troops/%s.tres" % troop, dir+troop+"_detail.tscn")
		print("CODEX_DETAIL_BUILT ", troop)
	quit()

## Adds (or replaces) detail_model_path in the troop resource, keeping every other line.
static func link_detail(troop_path: String, scene_path: String) -> void:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path(troop_path))
	var lines := text.split("\n")
	var kept: PackedStringArray = []
	var placed := false
	for line in lines:
		if line.begins_with("detail_model_path = "): continue
		kept.append(line)
		if not placed and line.begins_with("model = "):
			kept.append("detail_model_path = \"%s\"" % scene_path)
			placed = true
	assert(placed, "No model line in "+troop_path)
	var file := FileAccess.open(ProjectSettings.globalize_path(troop_path), FileAccess.WRITE)
	file.store_string("\n".join(kept))
	file.close()
