extends Node3D
const RoadSurface = preload("res://scripts/map/tile/appearance/road_surface.gd")
## One lazily populated terrain preview. No LevelSession is loaded.
@export_range(0.0, 400.0, 1.0) var top_clearance := 135.0
@export_range(0.0, 400.0, 1.0) var bottom_clearance := 280.0
@export_range(0.3, 1.0, 0.01) var horizontal_fraction := 0.85
@export_range(0.5, 2.0, 0.05) var zoom := 1.0
@onready var camera: Camera3D = $Camera3D
var definition: MenuMapDefinition
var terrain: GridMap
## Render-only copy of the in-game road surface (the terrain's own MeshLibrary is
## an editor aid; gameplay hides it behind TileVisuals' RoadSurface meshes).
var surface_tiles: GridMap
var _center := Vector3.ZERO
var _span := Vector2.ONE

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)

func configure(value: MenuMapDefinition) -> bool:
	if definition == value and is_instance_valid(terrain): return true
	if is_instance_valid(terrain):
		remove_child(terrain)
		terrain.queue_free()
	terrain = null
	if is_instance_valid(surface_tiles): surface_tiles.queue_free()
	surface_tiles = null
	definition = value
	if value == null or value.level == null or value.level.terrain == null: return false
	var source := value.level.terrain.instantiate()
	if not source is GridMap:
		source.free()
		return false
	terrain = source
	# Endpoints decide which roads are live (grey dead ends), as in gameplay.
	var layout: Dictionary = value.level.endpoint_layout(terrain)
	# Sanitize the private instance before gameplay tree callbacks can run.
	_sanitize(terrain)
	terrain.process_mode = Node.PROCESS_MODE_DISABLED
	terrain.collision_layer = 0
	terrain.collision_mask = 0
	add_child(terrain)
	_build_surface(layout)
	_measure()
	_fit()
	return true

func _build_surface(layout: Dictionary) -> void:
	var terminals: Array[Vector2i] = []
	if layout.get("error", "") == "":
		terminals.append(layout.goal_cell)
		terminals.append_array(layout.start_cells)
	var surface: RefCounted = RoadSurface.new()
	surface.prepare(terrain, {}, terminals)
	surface_tiles = GridMap.new()
	surface_tiles.name = "SurfaceTiles"
	surface_tiles.mesh_library = surface.library
	surface_tiles.cell_size = terrain.cell_size
	surface_tiles.cell_center_x = terrain.cell_center_x
	surface_tiles.cell_center_y = terrain.cell_center_y
	surface_tiles.cell_center_z = terrain.cell_center_z
	surface_tiles.collision_layer = 0
	surface_tiles.collision_mask = 0
	for cell in terrain.get_used_cells():
		surface_tiles.set_cell_item(cell, surface.item(terrain, cell, terrain.get_cell_item(cell)), 0)
	# Hide the editor tiles only; endpoints and mountains stay as terrain children.
	terrain.add_child(surface_tiles)
	terrain.mesh_library = null

func _sanitize(node: Node) -> void:
	if node.get_script() != null: node.set_script(null)
	if node is Camera3D: node.current = false
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children(): _sanitize(child)

func activate() -> void:
	show()
	_fit()
	camera.make_current()

func _measure() -> void:
	var cells := terrain.get_used_cells()
	if cells.is_empty():
		_center = terrain.global_position
		_span = Vector2(4,5)
		return
	var points: Array[Vector3] = []
	for cell in cells: points.append(terrain.to_global(terrain.map_to_local(cell)))
	# Scene-authored models (terrain mountains, endpoints) count above the clouds,
	# so a tall mountain beside the road is framed instead of covering the UI.
	var floor_y := terrain.to_global(Vector3.ZERO).y-1.0
	for visual: VisualInstance3D in terrain.find_children("*", "VisualInstance3D", true, false):
		var box := visual.global_transform*visual.get_aabb()
		for i in 8:
			var corner := box.get_endpoint(i)
			if corner.y >= floor_y: points.append(corner)
	var bounds := AABB(points[0], Vector3.ZERO)
	for point in points: bounds = bounds.expand(point)
	# Keep long Z-oriented terrain horizontal too, without changing its data.
	camera.rotation_degrees = Vector3(-45,-90 if bounds.size.z > bounds.size.x else 0,0)
	_center = bounds.get_center()
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for world in points:
		var point := world-_center
		var projected := Vector2(point.dot(camera.global_basis.x), point.dot(camera.global_basis.y))
		minimum = minimum.min(projected)
		maximum = maximum.max(projected)
	_span = maximum-minimum+Vector2(4,5)

func _fit() -> void:
	if not is_inside_tree() or not is_instance_valid(camera) or not is_instance_valid(terrain): return
	camera.global_position = _center+camera.global_basis.z*40.0
	var extent := get_viewport().get_visible_rect().size
	var usable_height := maxf(120, extent.y-top_clearance-bottom_clearance)
	camera.size = maxf(_span.y*extent.y/usable_height, _span.x*extent.y/(extent.x*horizontal_fraction))/zoom
	camera.v_offset = camera.size*(top_clearance-bottom_clearance)*0.5/extent.y
