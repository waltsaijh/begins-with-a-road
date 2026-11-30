extends SceneTree
## Only rebuilds the five new appearances. Source GLBs and existing Art G stay intact.
const DIR := "res://assets/models/enemies/elite/"
const ART := "res://assets/models/enemies/art_g/"
const ArtG = preload("res://tools/assets/build_enemy_art_g.gd")
## Same baked grade and shared material as the Art G enemies.
const MATERIAL = ArtG.SolidColor
const SUPPORT = preload("res://scripts/enemies/rendering/support_enemy.gd")

func _initialize() -> void:
	build.call_deferred()

func build() -> void:
	for id in ["horn_player", "rat_collector"]: support(id)
	for entry in [["elite_soldier", "soldier"], ["elite_heavy", "heavy"], ["large_winged", "winged"]]:
		variant(entry[0], entry[1], "")
		variant(entry[0], entry[1], "_detail")
	print("ELITE_APPEARANCES_BUILT")
	quit()

func save(root: Node3D, path: String) -> void:
	for child in root.find_children("*", "Node", true, false): child.owner = root
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed, path) == OK)
	root.free()

func support(id: String) -> void:
	var imported := (load(DIR+id+".glb") as PackedScene).instantiate()
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	root.set_script(SUPPORT)
	root.set("gesture", "horn" if id == "horn_player" else "cage")
	root.set("style", "walk")
	root.set("rate", 9.0 if id == "horn_player" else 8.0)
	root.set("bob", 0.022)
	root.set("sway", 0.025)
	var prefix := "BWAR_ELITE_"+id+"_"
	var source := imported.find_child(prefix+"Root", true, false) as Node3D
	if source == null and String(imported.name) == prefix+"Root": source = imported
	assert(source != null, "Expected one isolated source root: "+id)
	copy_parts(source, root, id, prefix)
	var marker := Marker3D.new()
	marker.name = "SummonOrigin"
	marker.position = Vector3(.39, .26, -.44)
	if id == "rat_collector": root.get_node("Rig").add_child(marker)
	else: marker.free()
	imported.free()
	save(root, DIR+id+".tscn")

func copy_parts(source: Node3D, target: Node3D, id: String, prefix: String) -> void:
	for child in source.get_children():
		if not child is Node3D: continue
		var label := String(child.name).trim_prefix(prefix)
		var part: Node3D
		if child is MeshInstance3D:
			var view := MeshInstance3D.new()
			var mesh := palette_mesh(child.mesh, "")
			var path := DIR+id+"_"+label.to_lower().replace("-", "m")+".res"
			assert(ResourceSaver.save(ArtG.graded(mesh), path, ResourceSaver.FLAG_COMPRESS) == OK)
			view.mesh = load(path)
			view.material_override = MATERIAL
			part = view
		else: part = Node3D.new()
		part.name = label
		part.transform = child.transform
		if label in ["Leg1", "Leg-1"]: part.set_meta("gait", 1 if label == "Leg1" else -1)
		target.add_child(part)
		copy_parts(child, part, id, prefix)

func variant(id: String, original: String, suffix: String) -> void:
	var root := (load(ART+original+suffix+".tscn") as PackedScene).instantiate() as Node3D
	root.name = (id+suffix).to_pascal_case()
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var path := DIR+id+suffix+"_"+String(part.name).to_lower().replace("-", "m")+".res"
		assert(ResourceSaver.save(ArtG.graded(palette_mesh(part.mesh, id)), path, ResourceSaver.FLAG_COMPRESS) == OK)
		part.mesh = load(path)
	save(root, DIR+id+suffix+".tscn")

func palette_mesh(source: Mesh, variant_id: String) -> ArrayMesh:
	# The current enemy shader consumes COLOR, unlike the tower solid-color baker.
	# Merge imported constant PBR palettes into one vertex-colored surface per part.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(MATERIAL)
	for i in source.get_surface_count():
		var data := source.surface_get_arrays(i)
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var material := source.surface_get_material(i)
		var tint: Color = material.albedo_color if material is StandardMaterial3D else Color.WHITE
		if colors.is_empty():
			colors.resize(data[Mesh.ARRAY_VERTEX].size())
			colors.fill(Color.WHITE)
		for j in colors.size():
			var c: Color = (colors[j]*tint).linear_to_srgb()
			var spread := maxf(c.r, maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))
			if variant_id == "elite_soldier":
				if c.r > .6 and c.b > .5 and spread < .25 and c.r >= c.b: c = Color("315e91")
			elif variant_id == "elite_heavy":
				if c.b >= c.r and spread < .16 and c.b > .25: c = Color("684954")
			elif variant_id == "large_winged": c *= Color(.53, .60, .68, 1.0)
			colors[j] = c.srgb_to_linear()
		data[Mesh.ARRAY_COLOR] = colors
		# Strip unused GLB tangents; preserve only the vertex channels in this shader.
		data[Mesh.ARRAY_TANGENT] = null
		var part := ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		surface.append_from(part, 0, Transform3D.IDENTITY)
	return surface.commit()
