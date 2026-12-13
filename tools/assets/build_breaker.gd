extends SceneTree

const Art = preload("res://tools/assets/build_enemy_art_g.gd")
const BASE = "res://assets/models/enemies/elite/breaker"

func _initialize() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(BASE + ".glb", state)
	assert(err == OK)
	var model := doc.generate_scene(state)
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	assert(parts.size() == 5)
	for part: MeshInstance3D in parts:
		var path := BASE + "_" + str(part.name).to_lower().replace("-", "m") + ".res"
		print(path, " ", part.position)
		err = ResourceSaver.save(Art.graded(part.mesh), path, ResourceSaver.FLAG_COMPRESS)
		assert(err == OK)
	model.free()
	quit()
