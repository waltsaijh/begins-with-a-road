extends Node3D
## Explicit presentation-only startup scene, before the interactive main menu.
@onready var renderer: MultiMeshInstance3D = $EnemyDisplay
@onready var display: Control = $Interface/Loading
@onready var logos: Control = $Interface/Logos
## Matches the web shell's CSS fade, which already played before this scene.
@export_range(0.1, 3.0, 0.05) var logo_fade_in := 0.8
## World materials that only appear inside levels, drawn once here so their
## programs compile behind the logos instead of on the first level frame.
## Overlay-style materials are taken from the scenes that own them.
const OVERLAY_SCENES := [
	"res://scenes/environment/cloud_layer.tscn",
	"res://scenes/navigation/road_flow_renderer.tscn",
	"res://scenes/cards/components/card_preview.tscn",
]
const HOLOGRAM := preload("res://assets/shaders/tutorial_hologram.gdshader")
const TOWER_RANGE := preload("res://assets/materials/tower_range.tres")
const TILE_LIBRARY := preload("res://assets/models/mesh_library.tres")
const SOLID_COLOR := preload("res://assets/materials/solid_color.tres")
const PILLAR := preload("res://assets/models/environment/stone_pillar_tall.tscn")
var completed := 0
var total := 0
var prepared := false

func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	if not OS.has_feature("web"):
		logos.modulate.a = 0.0
		create_tween().tween_property(logos, "modulate:a", 1.0, logo_fade_in)
	display.compact = true
	display.report(0, 0, &"ui.loading.catalog")
	await _present()
	var profiles := DisplayWarmup.representatives(TroopCatalog.all(), renderer)
	total = profiles.size()+2
	# Same material as enemies, but exercise the ordinary MeshInstance path too.
	# Geometry type/render flags can still produce different engine programs.
	display.report(0,total,&"ui.loading.materials")
	await _present()
	DisplayWarmup.retain_resources([$CommonGeometry.mesh])
	if DisplayServer.get_name() != "headless":
		$CommonGeometry.show()
		await _present()
		await get_tree().process_frame
		$CommonGeometry.hide()
	completed += 1
	display.report(completed, total, &"ui.loading.visuals")
	await _present()
	await _warm_world()
	GameAudio.prepare_samples()
	completed += 1
	display.report(completed, total, &"ui.loading.visuals")
	await _present()
	var error: int = await DisplayWarmup.prepare(renderer, profiles, func():
		completed += 1
		display.report(completed, total, &"ui.loading.visuals"))
	prepared = error == OK
	# A failed warmup is retried by the level; do not strand startup behind a cover.
	if error != OK: push_warning("Startup display preparation failed: "+error_string(error))
	await _present()
	if ScreenTransition.change_scene("res://scenes/menus/main_menu.tscn", &"", &"ui.loading.menu", true):
		display.hide()

## Instanced GridMap roads (solid_color + pillar_fade), a stone pillar (pillar_fade,
## which distant islands share too) and quads carrying the cloud / road-flow /
## placement / hologram shaders.
## Everything faces the camera for two frames, then is freed; the resources stay
## retained so the shaders are not released and relinked later.
func _warm_world() -> void:
	var stage := Node3D.new()
	stage.name = "WorldWarmup"
	stage.position = Vector3(0, 1, 0)
	stage.rotation_degrees = Vector3(35, 25, 0)
	# The boot camera keeps its width (see boot.tscn), so a narrow window
	# (devtools docked) cannot cull the stage's left/right ends and skip
	# their programs.
	var tiles := GridMap.new()
	tiles.mesh_library = TILE_LIBRARY
	tiles.cell_size = Vector3.ONE
	tiles.cell_center_y = false
	tiles.position = Vector3(-3, 0, 0)
	tiles.set_cell_item(Vector3i(0, 0, 0), 1) # road (solid_color)
	tiles.set_cell_item(Vector3i(1, 0, 0), TileConstants.item_for(1, TileConstants.Appearance.PILLAR)) # road + pillar_fade support
	stage.add_child(tiles)
	var pillar := PILLAR.instantiate() as Node3D
	pillar.position = Vector3(0, -1, 0)
	pillar.scale = Vector3.ONE*0.4
	stage.add_child(pillar)
	# Point-lit variants: the mortar blast (and night torches) add an OmniLight,
	# which needs its own solid_color programs, plain and instanced. Without
	# this they compiled on the first mortar hit (Web freeze in wave 1).
	# Lit: a plain mesh, a box and a MultiMesh in the enemy format. The unlit
	# versions come from the GridMap and the enemy warmup (light freed first).
	var lit := MeshInstance3D.new()
	lit.mesh = $CommonGeometry.mesh
	lit.material_override = SOLID_COLOR
	lit.position = Vector3(1.8, 0.3, 0.5)
	lit.scale = Vector3.ONE*0.4
	stage.add_child(lit)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = SOLID_COLOR
	box.position = Vector3(2.2, 0.3, 0.5)
	box.scale = Vector3.ONE*0.3
	stage.add_child(box)
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = MultiMesh.new()
	crowd.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crowd.multimesh.use_colors = true
	crowd.multimesh.use_custom_data = true
	crowd.multimesh.mesh = $CommonGeometry.mesh
	crowd.multimesh.instance_count = 1
	crowd.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY*0.4, Vector3(1.4, 0.3, 0.5)))
	crowd.material_override = SOLID_COLOR
	stage.add_child(crowd)
	# The two SolidMaterials combos and pillar roads also get point-lit
	# versions (Web probe: compiled mid-wave on the first mortar blast near
	# them, 200–780 ms each). Plain and instanced, opaque casting shadows so
	# its instanced shadow/depth passes compile too.
	var lit_meshes: Array[Resource] = []
	var pillar_lit := GridMap.new()
	pillar_lit.mesh_library = TILE_LIBRARY
	pillar_lit.cell_size = Vector3.ONE
	pillar_lit.cell_center_y = false
	pillar_lit.position = Vector3(1.3, 0, 0.3)
	pillar_lit.scale = Vector3.ONE*0.4
	pillar_lit.set_cell_item(Vector3i.ZERO, TileConstants.item_for(1, TileConstants.Appearance.PILLAR))
	stage.add_child(pillar_lit)
	var offset := 0
	for material: StandardMaterial3D in [SolidMaterials.opaque(), SolidMaterials.transparent(Color(1, 1, 1, 0.5))]:
		var plain := MeshInstance3D.new()
		plain.mesh = box.mesh
		plain.material_override = material
		plain.position = Vector3(1.6+offset*0.25, 0.5, 0.9)
		plain.scale = Vector3.ONE*0.2
		stage.add_child(plain)
		for colored in [false, true]:
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = MultiMesh.new()
			batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			batch.multimesh.use_colors = colored
			batch.multimesh.use_custom_data = colored
			batch.multimesh.mesh = box.mesh
			batch.multimesh.instance_count = 1
			batch.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY*0.2, Vector3(2.0+offset*0.25, 0.5+(0.25 if colored else 0.0), 0.9)))
			batch.material_override = material
			stage.add_child(batch)
			lit_meshes.append(batch.multimesh)
		# Unlit instanced copy away from the light (wave 3 compiled it late).
		var unlit := MultiMeshInstance3D.new()
		unlit.multimesh = MultiMesh.new()
		unlit.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		unlit.multimesh.mesh = box.mesh
		unlit.multimesh.instance_count = 1
		unlit.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY*0.2, Vector3(-1.2+offset*0.25, 0.5, 0.9)))
		unlit.material_override = material
		stage.add_child(unlit)
		lit_meshes.append(unlit.multimesh)
		lit_meshes.append(material)
		offset += 1
	# The tower "disabled" icon (Sprite3D: billboard, no depth test) has its own
	# StandardMaterial3D code; the first bomber hit compiled it mid-wave.
	for at in [Vector3(1.8, 0.9, 0.6), Vector3(-1.6, 0.9, 0.6)]:
		var icon := Sprite3D.new()
		icon.texture = EffectIcons.DISABLED
		icon.pixel_size = EffectIcons.TOWER_ICON_WIDTH / icon.texture.get_width()
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		icon.position = at
		stage.add_child(icon)
	var point := OmniLight3D.new()
	point.light_color = Color(1.0, 0.68, 0.32)
	# Small range away from the GridMap: the roads must stay unlit so the
	# plain instanced version compiles too.
	point.omni_range = 1.2
	point.position = Vector3(1.8, 0.8, 0.8)
	stage.add_child(point)
	var retained: Array[Resource] = [TILE_LIBRARY, crowd.multimesh, box.mesh]
	retained.append_array(lit_meshes)
	var materials: Array[Material] = []
	for path: String in OVERLAY_SCENES:
		var source := (load(path) as PackedScene).instantiate()
		for node in [source]+source.find_children("*", "GeometryInstance3D", true, false):
			if node is GeometryInstance3D and node.material_override is ShaderMaterial and not materials.has(node.material_override):
				materials.append(node.material_override)
		source.free()
	var hologram := ShaderMaterial.new()
	hologram.shader = HOLOGRAM
	materials.append(hologram)
	# Unit inspection's range overlay (first selected tower would compile it).
	materials.append(TOWER_RANGE)
	materials.append(preload("res://scripts/cards/presentation/spell_aim.gd").targeting_material())
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.8)
	for i in materials.size():
		var view := MeshInstance3D.new()
		view.mesh = quad
		view.material_override = materials[i]
		view.position = Vector3(-3+i*1.0, 2, 0.5)
		view.rotation_degrees = Vector3(-35, 0, 0)
		# Match the game: clouds and overlay effects never cast shadows, so
		# warming their shadow-pass programs would only add work.
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(view)
		retained.append(materials[i])
	retained.append(quad)
	for mesh: MeshInstance3D in pillar.find_children("*", "MeshInstance3D", true, false): retained.append(mesh.mesh)
	DisplayWarmup.retain_resources(retained)
	add_child(stage)
	if DisplayServer.get_name() != "headless":
		await _present()
		await get_tree().process_frame
		await _present()
	# Free now, not at frame end: the light must not reach the enemy warmup.
	remove_child(stage)
	stage.free()

func _present() -> void:
	if DisplayServer.get_name() == "headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw

func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
