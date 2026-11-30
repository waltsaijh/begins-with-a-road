extends Node3D
## An isolated combat/navigation tree in the same world and light. No LevelSession,
## shop, inventory, progress or history listeners exist inside this arena.
signal demonstrated
var arena: Node3D
var tower: DefenseTower
var range_view: MeshInstance3D
var wave: Node
var controller: Node
var map: GridMap
var definition: TowerDefinition
var turns := 0
var observed := false
var failed := false
var _phase := 0
var _age := 0.0
var _camera: Camera3D
var _camera_state := {}

func setup(camera: Camera3D, data: TowerDefinition, facing := 0) -> void:
	_camera = camera
	definition = data
	turns = facing
	_camera_state = {"focus":camera.focus,"initial":camera._initial_focus,"size":camera.size,"angle":camera.azimuth}
	arena = preload("res://scenes/main.tscn").instantiate()
	arena.position = Vector3(0,0,50)
	for path in ["CardPlacement","PortalOverlay","CloudLayer","Sun","WorldEnvironment"]:
		arena.get_node(path).free()
	var unused_camera: Camera3D = arena.get_node("Camera3D")
	unused_camera.set_script(null)
	unused_camera.current = false
	map = arena.get_node("TileMap")
	map.transform = Transform3D.IDENTITY
	map.clear()
	for z in 7:
		for x in 10: map.set_cell_item(Vector3i(x,0,z),3)
	for x in [-2,-1,10,11]: map.set_cell_item(Vector3i(x,0,3),3)
	arena.get_node("Start").position = map.map_to_local(Vector3i(-2,0,3))
	arena.get_node("Goal").position = map.map_to_local(Vector3i(11,0,3))
	wave = arena.get_node("EnemyWave")
	wave.auto_start = false
	wave.show_button = false
	var group := WaveSpawnGroup.new()
	group.troop = preload("res://assets/data/troops/soldier.tres")
	group.enemy_count = 3
	group.batch_size = 3
	var flight := WaveSpawnGroup.new()
	flight.troop = preload("res://assets/data/troops/winged.tres")
	flight.enemy_count = 1
	var battle := WaveDefinition.new()
	battle.groups = [group,flight]
	wave.definition = battle
	add_child(arena)
	controller = arena.get_node("PortalMap")
	arena.get_node("TilePlacement").set_process_unhandled_input(false)
	var hover := arena.get_node("TowerMap").get_node_or_null("TowerHover")
	if hover != null: hover.process_mode = Node.PROCESS_MODE_DISABLED
	wave.enemy_spawned.connect(_position_target)
	range_view = preload("res://scripts/levels/presentation/unit_range.gd").new()
	add_child(range_view)
	camera.focus = arena.global_position+Vector3(3,0,3)
	camera._initial_focus = camera.focus
	camera.size = 13.5
	camera.update_pose()
	camera.make_current()

func _process(delta: float) -> void:
	if arena == null or failed: return
	_age += delta
	# A failed asset/navigation setup offers Replay instead of an infinite wait.
	if _age > 20.0 and not observed:
		failed = true
		return
	if controller.computing: return
	if _phase == 0:
		var card := BuildCard.from_parts(definition,TilePreset.new())
		tower = arena.get_node("TowerMap").place_card(card,Vector3i(4,0,3),turns)
		if tower == null:
			failed = true
			return
		_phase = 1
	elif _phase == 1:
		range_view.update_tower(tower,map)
		if wave.start_wave(): _phase = 2
	elif _phase == 2:
		range_view.update_tower(tower,map)
		if not observed and wave.damage_received > 0:
			observed = true
			demonstrated.emit()

func _position_target(enemy: Node3D) -> void:
	# Training targets hold their place, retaining real HP, tags and combat rules.
	# Position derives from the same geometry rendered by UnitRange.
	range_view.update_tower(tower,map)
	var point := map.map_to_local(Vector3i(4,0,1))
	if tower.deployment != null:
		var home := tower.garrison_cell()
		point = map.map_to_local(Vector3i(home.x,0,home.y))
	elif not range_view.gun_segments.is_empty():
		var segment: Array = range_view.gun_segments[enemy.enemy_id%range_view.gun_segments.size()]
		point = (segment[0] as Vector3).lerp(segment[1],0.4)*map.cell_size
	elif not range_view.cells.is_empty():
		for at: Vector2i in range_view.cells:
			if not arena.get_node("TowerMap").occupied.has(at) and map.get_cell_item(Vector3i(at.x,0,at.y)) > 0:
				point = map.map_to_local(Vector3i(at.x,0,at.y))
				break
	point += Vector3(0.12*(enemy.enemy_id%3),EnemyConstants.GROUND_OFFSET,0)
	if enemy.troop.has_tag(&"flying"): point.y += 0.9
	enemy.global_position = map.to_global(point)
	enemy.set_process(false)

func close() -> void:
	set_process(false)
	if is_instance_valid(arena):
		wave.abort_wave()
		arena.get_node("TowerMap").combat.projectiles.clear()
		remove_child(arena)
		arena.queue_free()
		arena = null
	if is_instance_valid(_camera) and not _camera_state.is_empty():
		_camera.focus = _camera_state.focus
		_camera._initial_focus = _camera_state.initial
		_camera.size = _camera_state.size
		_camera.azimuth = _camera_state.angle
		_camera.update_pose()
		_camera.make_current()
		_camera_state.clear()

func _exit_tree() -> void:
	close()
