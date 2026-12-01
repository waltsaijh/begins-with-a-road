extends Node3D
## Real, bounded combat in an isolated arena, without economy/progress listeners.
signal demonstrated
var arena: Node3D
var tower: DefenseTower
var range_view: MeshInstance3D
var inspection: Node3D
var wave: Node
var controller: Node
var map: GridMap
var definition: TowerDefinition
var observed := false
var failed := false
var cycles := 0
var _phase := 0
var _age := 0.0
var _gap := 0.0
var _camera: Camera3D
var _camera_state := {}
var _road_ports := {}
var recipe: TilePreset
var extra_tower: DefenseTower
var extra_range: MeshInstance3D
var _starts: Array[Vector2i]
var _body := Rect2i()
var _tower_turns := 0
const CROSSWISE_BALLISTA_TURNS := 3

func setup(camera: Camera3D, data: TowerDefinition, allow_paused := false) -> void:
	_camera = camera
	definition = data
	_camera_state = {"focus":camera.focus,"initial":camera._initial_focus,"size":camera.size,"angle":camera.azimuth}
	arena = preload("res://scenes/main.tscn").instantiate()
	arena.position = Vector3(0,0,50)
	for endpoint in ["Start","Goal"]:
		arena.get_node(endpoint).free()
		var scene: PackedScene = preload("res://scenes/maps/components/start_point.tscn") if endpoint == "Start" else preload("res://scenes/maps/components/goal_point.tscn")
		var marker := scene.instantiate()
		marker.name = endpoint
		arena.add_child(marker)
	recipe = data.first_tile_preset().duplicate(true)
	# Keep the production body, facing and visual offsets; the arena authors its roads.
	recipe.road_offsets.clear()
	recipe.occupied_offsets.clear()
	recipe.explicit_road_ports.clear()
	recipe.manual_ports = false
	_tower_turns = 1 if data.name_key == "tower.broadside.name" else 0
	_body = TowerBodyGeometry.bounds(BuildCard.from_parts(data,recipe).tower_cells(Vector2i.ZERO,_tower_turns))
	for path in ["CardPlacement","PortalOverlay","CloudLayer","Sun","WorldEnvironment"]:
		arena.get_node(path).free()
	var unused_camera: Camera3D = arena.get_node("Camera3D")
	unused_camera.set_script(null)
	unused_camera.current = false
	map = arena.get_node("TileMap")
	map.transform = Transform3D.IDENTITY
	map.clear()
	controller = arena.get_node("PortalMap")
	var starts := _lay_road()
	arena.get_node("TilePlacement").port_overrides = _road_ports.duplicate()
	controller.start_paths.clear()
	for i in starts.size():
		var marker: Node3D = arena.get_node("Start") if i == 0 else arena.get_node("Start").duplicate()
		if i > 0:
			marker.name = "Start%d" % i
			arena.add_child(marker)
		marker.position = map.map_to_local(Vector3i(starts[i].x,0,starts[i].y))
		controller.start_paths.append(NodePath("../"+marker.name))
	wave = arena.get_node("EnemyWave")
	wave.auto_start = false
	wave.show_button = false
	_starts = starts
	wave.definition = _battle(0)
	add_child(arena)
	arena.get_node("TilePlacement").set_process_unhandled_input(false)
	for hover in arena.get_node("TowerMap").find_children("TowerHover","",true,false):
		hover.process_mode = Node.PROCESS_MODE_DISABLED
	range_view = preload("res://scripts/levels/presentation/unit_range.gd").new()
	add_child(range_view)
	inspection = preload("res://scenes/levels/unit_inspection.tscn").instantiate()
	add_child(inspection)
	inspection.setup_sources(arena.get_node("TowerMap"),wave,allow_paused)
	camera.focus = arena.global_position+Vector3(1,0,-1)
	camera._initial_focus = camera.focus
	camera.size = 17.5
	camera.update_pose()
	camera.make_current()

func _line(a: Vector2i, b: Vector2i) -> void:
	var step := Vector2i(signi(b.x-a.x),signi(b.y-a.y))
	var at := a
	while true:
		map.set_cell_item(Vector3i(at.x,0,at.y),3)
		if at == b: break
		var next := at+step
		var direction: int = TileConstants.DIRECTIONS.find(Vector3i(step.x,0,step.y))
		_road_ports[at] = int(_road_ports.get(at,0)) | (1 << direction)
		_road_ports[next] = int(_road_ports.get(next,0)) | (1 << ((direction+2)%4))
		at += step

func _lay_road() -> Array[Vector2i]:
	var starts: Array[Vector2i]
	var lo := _body.position-Vector2i.ONE
	var hi := _body.end
	var goal := Vector2i(8,lo.y)
	match definition.name_key.get_slice(".",1):
		"crossfire":
			_line(lo,Vector2i(hi.x,lo.y))
			_line(Vector2i(lo.x,hi.y),hi)
			_line(lo,Vector2i(lo.x,hi.y))
			_line(Vector2i(hi.x,lo.y),hi)
			starts.assign([Vector2i(-7,0),Vector2i(0,-7),Vector2i(7,0),Vector2i(0,7)])
			_line(starts[0],Vector2i(lo.x,0))
			_line(starts[1],Vector2i(0,lo.y))
			_line(starts[2],Vector2i(hi.x,0))
			_line(starts[3],Vector2i(0,hi.y))
			goal = Vector2i(8,hi.y+3)
			_line(hi,Vector2i(8,hi.y))
			_line(Vector2i(8,hi.y),goal)
		"broadside":
			# Approach along the port and starboard firing lines before turning away.
			starts.assign([Vector2i(0,-7),Vector2i(0,7)])
			goal = Vector2i(7,0)
			for start in starts:
				var bend := Vector2i(start.x,lo.y if start.y < 0 else hi.y)
				_line(start,bend)
				_line(bend,Vector2i(5,bend.y))
				_line(Vector2i(5,bend.y),Vector2i(5,0))
			_line(Vector2i(5,0),goal)
		"ballista":
			starts.assign([Vector2i(0,-8),Vector2i(3,-8)])
			_line(starts[0],Vector2i(0,-1))
			_line(Vector2i(0,-1),Vector2i(-2,-1))
			_line(Vector2i(-2,-1),Vector2i(-2,4))
			_line(starts[1],Vector2i(3,4))
			goal = Vector2i(8,4)
			_line(Vector2i(-2,4),goal)
		_:
			starts.assign([Vector2i(-7,lo.y)])
			_line(starts[0],goal)
	var card := BuildCard.from_parts(definition,recipe)
	for cell in card.tower_cells(Vector2i.ZERO,_tower_turns): map.set_cell_item(Vector3i(cell.x,0,cell.y),3)
	if definition.name_key == "tower.ballista.name":
		for cell in card.tower_cells(Vector2i(5,0),CROSSWISE_BALLISTA_TURNS): map.set_cell_item(Vector3i(cell.x,0,cell.y),3)
	arena.get_node("Goal").position = map.map_to_local(Vector3i(goal.x,0,goal.y))
	return starts

func _battle(index: int) -> WaveDefinition:
	var battle := WaveDefinition.new()
	var mortar := definition.name_key == "tower.mortar.name"
	for i in _starts.size():
		var group := WaveSpawnGroup.new()
		group.troop = preload("res://assets/data/troops/soldier.tres")
		group.enemy_count = 3 if _starts.size() > 1 else 5
		group.interval_ticks = 3
		group.start_index = i
		group.fixed_start = true
		if mortar:
			group.troop = [preload("res://assets/data/troops/soldier.tres"),preload("res://assets/data/troops/quickfeet.tres"),preload("res://assets/data/troops/winged.tres")][index%3]
			group.enemy_count = 6 if index%3 == 0 else 4
			group.batch_size = 2 if index%3 == 0 else 1
			group.interval_ticks = 1 if index%3 == 0 else 3
		battle.groups.append(group)
	if not mortar:
		var flight := WaveSpawnGroup.new()
		flight.troop = preload("res://assets/data/troops/winged.tres")
		flight.enemy_count = 2
		flight.start_tick = 40 if definition.name_key == "tower.sentry.name" else 12
		battle.groups.append(flight)
	return battle

static func description(data: TowerDefinition) -> String:
	var key := "campaign.tower."+data.name_key.get_slice(".",1)
	var lines := PackedStringArray([TranslationServer.translate(key).format({"range":str(data.attack_radius).trim_suffix(".0")})])
	var stats := {"price":data.card_price}
	var stat_key := "campaign.tower.stats"
	if data.deployment != null:
		stat_key = "campaign.barracks.stats"
		stats["respawn"] = str(data.deployment.respawn_seconds).trim_suffix(".0")
	else:
		stats["damage"] = str(data.default_damage*data.attack.damage_multiplier).trim_suffix(".0")
		stats["interval"] = str(data.attack_interval).trim_suffix(".0")
	lines.append(TranslationServer.translate(stat_key).format(stats))
	lines.append(TranslationServer.translate(key+".tip"))
	lines.append(TranslationServer.translate("campaign.demo.controls"))
	return "\n\n".join(lines)

func status_text() -> String:
	if definition.name_key == "tower.mortar.name":
		return tr("campaign.demo.mortar_phase_%d" % (maxi(0,cycles-1)%3))
	return ""
func _process(delta: float) -> void:
	if arena == null or failed: return
	_age += delta
	if _age > 25.0 and not observed:
		failed = true
		return
	if controller.computing: return
	if _phase == 0:
		var card := BuildCard.from_parts(definition,recipe)
		tower = arena.get_node("TowerMap").place_card(card,Vector3i.ZERO,_tower_turns)
		if tower == null:
			failed = true
			return
		if definition.name_key == "tower.ballista.name":
			extra_tower = arena.get_node("TowerMap").place_card(card,Vector3i(5,0,0),CROSSWISE_BALLISTA_TURNS)
			if extra_tower == null:
				failed = true
				return
			extra_range = preload("res://scripts/levels/presentation/unit_range.gd").new()
			add_child(extra_range)
		_phase = 1
	elif _phase == 1:
		wave.apply_definition(_battle(cycles))
		if wave.start_wave():
			cycles += 1
			_phase = 2
	elif _phase == 2:
		if not observed and wave.damage_received > 0:
			observed = true
			demonstrated.emit()
		if not wave.active and arena.get_node("TowerMap").combat.projectiles.is_empty():
			_gap += delta
			if _gap >= 1.5:
				_gap = 0
				_phase = 1
	if is_instance_valid(tower): range_view.update_tower(tower,map)
	if is_instance_valid(extra_tower): extra_range.update_tower(extra_tower,map)

func close() -> void:
	set_process(false)
	if is_instance_valid(inspection): inspection.cancel_selection(false)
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
