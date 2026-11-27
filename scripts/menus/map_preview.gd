extends Node3D
## One lazily populated terrain preview. No LevelSession is loaded.
@export_range(0.0, 400.0, 1.0) var top_clearance := 135.0
@export_range(0.0, 400.0, 1.0) var bottom_clearance := 280.0
@export_range(0.3, 1.0, 0.01) var horizontal_fraction := 0.85
@export_range(0.5, 2.0, 0.05) var zoom := 1.0
@onready var camera: Camera3D = $Camera3D
var definition: MenuMapDefinition
var terrain: GridMap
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
	definition = value
	if value == null or value.level == null or value.level.terrain == null: return false
	var source := value.level.terrain.instantiate()
	if not source is GridMap:
		source.free()
		return false
	terrain = source
	# Sanitize the private instance before gameplay tree callbacks can run.
	_sanitize(terrain)
	terrain.process_mode = Node.PROCESS_MODE_DISABLED
	terrain.collision_layer = 0
	terrain.collision_mask = 0
	add_child(terrain)
	_measure()
	_fit()
	return true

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
