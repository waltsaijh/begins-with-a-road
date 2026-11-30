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
const TILE_LIBRARY := preload("res://assets/models/mesh_library.tres")
const PILLAR := preload("res://assets/models/environment/stone_pillar_tall.tscn")
const ISLAND := preload("res://assets/models/environment/distant_island_0.res")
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

## Instanced GridMap roads (solid_color + pillar_fade), a stone pillar, a distant
## island and quads carrying the cloud / road-flow / placement / hologram shaders.
## Everything faces the camera for two frames, then is freed; the resources stay
## retained so the shaders are not released and relinked later.
func _warm_world() -> void:
	var stage := Node3D.new()
	stage.name = "WorldWarmup"
	stage.position = Vector3(0, 1, 0)
	stage.rotation_degrees = Vector3(35, 25, 0)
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
	var island := MeshInstance3D.new()
	island.mesh = ISLAND
	island.position = Vector3(2, 0, 0)
	island.scale = Vector3.ONE*0.4
	# Match the game: distant islands, clouds and overlay effects never cast
	# shadows, so warming their shadow-pass programs would only add work.
	island.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(island)
	var retained: Array[Resource] = [TILE_LIBRARY, ISLAND]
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
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.8)
	for i in materials.size():
		var view := MeshInstance3D.new()
		view.mesh = quad
		view.material_override = materials[i]
		view.position = Vector3(-3+i*1.0, 2, 0.5)
		view.rotation_degrees = Vector3(-35, 0, 0)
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
	stage.queue_free()

func _present() -> void:
	if DisplayServer.get_name() == "headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw

func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
