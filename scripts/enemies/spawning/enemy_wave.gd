extends Node3D
## Allocate routes by wave index/total, shuffle departure order, then move.
signal enemy_spawned(enemy: Node3D)
signal enemy_leaked(enemy: Node3D)
signal enemy_killed(enemy: Node3D)
signal wave_finished
signal wave_started
signal boss_approaching
signal routes_changed
const EnemyScene = preload("res://scenes/enemies/enemy.tscn")
const VisualBatch = preload("res://scripts/enemies/rendering/enemy_multimesh.gd")
const Controls = preload("res://scenes/enemies/components/enemy_wave_controls.tscn")
const Waypoints = preload("res://scripts/enemies/spawning/route_waypoints.gd")
@export var auto_start := true
@export_range(1, 200, 1, "or_greater") var enemy_count := EnemyConstants.WAVE_SIZE
## Enemies emitted together per interval; the last batch is capped by the total.
@export_range(1, 64, 1, "or_greater") var batch_size := EnemyConstants.BATCH_SIZE
@export_range(0.0, 2.0, 0.05, "or_greater") var spawn_interval := EnemyConstants.SPAWN_INTERVAL
@export_range(0.1, 20.0, 0.1, "or_greater") var move_speed := EnemyConstants.MOVE_SPEED
@export_range(0.1, 40.0, 0.1, "or_greater") var turn_sharpness := EnemyRenderConstants.TURN_SHARPNESS
## Null uses the map's current troop; -1 uses its currently selected origin.
@export var troop: Troop
@export var available_troops: Array[Troop] = TroopCatalog.all()
@export var start_index := -1
@export var show_button := true
## Optional scene-authored action; otherwise controls create a standalone button.
@export var start_button: Button
@export var definition: WaveDefinition
var start_allowed := true
var start_rule: Callable
## Runtime ACT entrances join each group's authored entrance without changing its count/ticks.
var additional_start_indices := PackedInt32Array()
var controller: Node
var active := false
var spawned := 0
var alive := 0
var completed := 0
var killed := 0
var pool_size := 0
var _auto_started := false
var _pending: Array[Dictionary] = []
var _living := {}
var _countdown := 0.0
var _scheduled := false
var _schedule_elapsed := 0.0
var elapsed_tick := 0
var _next_enemy_id := 0
var controls: CanvasLayer
var _wave_troop: Troop
var _wave_health := EnemyConstants.MAX_HEALTH
var _wave_shield := 0.0
var _wave_speed := EnemyConstants.MOVE_SPEED
var total := 0
@export var spawn_seed := 91573
var spawn_rng := RandomNumberGenerator.new()
var damage_received := 0.0
var _committed_routes: Array[Dictionary] = []
var visuals: MultiMeshInstance3D
var _boss_ground: Node3D
var _boss_tiles := {}
var _boss_cues: Array[Dictionary] = []
var _framed_enemy_id := -1
var _arrival_camera: Camera3D
const BOSS_LEAD_SECONDS := 1.1
## Global bound includes rats whose collector has already died.
const MAX_SUMMONED_ALIVE := 30

func _ready() -> void:
	spawn_rng.seed = spawn_seed
	visuals = VisualBatch.new()
	visuals.name = "EnemyMultiMesh"
	add_child(visuals)
	controller = get_node_or_null("../PortalMap")
	# Geometry-only fixtures deliberately remove the map controller.
	if controller == null:
		set_process(false)
		return
	visuals.map = controller.map
	var tiles := get_node_or_null("../TileVisuals")
	if tiles != null: visuals.road_surface = tiles.surface
	visuals.turn_sharpness = turn_sharpness
	if definition != null:
		apply_definition(definition)
	if troop != null:
		controller.select_troop(troop)
	if show_button:
		controls = Controls.instantiate()
		add_child(controls)
		controls.configure(available_troops, start_button)
		controls.spawn_requested.connect(start_wave)
	controller.plan_changed.connect(_on_plan_ready)
	_on_plan_ready()

func _on_plan_ready() -> void:
	_update_button()
	if auto_start and not _auto_started and controller.plan.get("routes", 0) > 0:
		start_wave.call_deferred()

func start_wave() -> bool:
	if start_rule.is_valid() and not start_rule.call(): return false
	if not start_allowed or active or controller == null or controller.computing:
		return false
	var cards := get_node_or_null("../CardPlacement")
	if cards != null and is_instance_valid(cards.construction) and not cards.construction.entries.is_empty(): return false
	_scheduled = definition != null
	if _scheduled:
		var schedule := WaveSpawnSchedule.build(definition, controller, _next_enemy_id, true, additional_start_indices,null,spawn_rng)
		if schedule.is_empty():
			_update_button()
			return false
		_pending.assign(schedule.pending)
		pool_size = schedule.pool_size
	else:
		if not _prepare_legacy_wave(): return false
	total = _pending.size()
	_assign_formation_slots()
	_next_enemy_id += total
	var population := {}
	_committed_routes.clear()
	_boss_cues.clear()
	for data: Dictionary in _pending:
		var profile: Troop = data.get("profile", _wave_troop)
		population[profile] = int(population.get(profile,0))+1
		_committed_routes.append({"troop": profile.troop_name, "color": profile.debug_color, "cells": data.route.cells})
		if data.route.has("connector") and (_boss_cues.is_empty() or _boss_cues.back().spawn_tick != data.spawn_tick):
			_boss_cues.append(data)
	visuals.reserve_population(population)
	spawned = 0
	alive = 0
	completed = 0
	killed = 0
	damage_received = 0.0
	active = true
	_auto_started = true
	_countdown = 0.0
	_schedule_elapsed = 0.0
	elapsed_tick = 0
	routes_changed.emit()
	wave_started.emit()
	if BalanceTrace.enabled: BalanceTrace.event("wave_start","wave",{"total":total,"pending":_pending.size()})
	_update_button()
	return true

## Group actual departures after the shuffle, independently for each entrance.
## x is the lateral lane, y the stagger and z the position in a narrow column.
func _assign_formation_slots() -> void:
	var departures := {}
	for index in _pending.size():
		var entry := _pending[index]
		var profile: Troop = entry.get("profile",_wave_troop)
		if profile.flight_height > 0.0 or profile.has_tag(&"boss"): continue
		var key := Vector2i(entry.get("spawn_tick",index/maxi(1,batch_size)),entry.get("start_index",0))
		if not departures.has(key): departures[key] = []
		departures[key].append(entry)
	for group: Array in departures.values():
		for i in group.size():
			var entry: Dictionary = group[i]
			var side := -1.0 if i%2 == 0 else 1.0
			var column := 0.38*(1.0-2.0*float(i)/maxi(1,group.size()-1))
			if group.size() == 1:
				side = -1.0 if int(entry.id)%2 == 0 else 1.0
				entry.formation = Vector3(side*0.09,0,0)
			else:
				entry.formation = Vector3(side*0.21,column*0.80,column)

func _prepare_legacy_wave() -> bool:
	var profile: Troop = troop if troop != null else controller.troop
	var origin: int = controller.active_start if start_index < 0 else start_index
	if profile.cohort_size > 1 or profile.has_tag(&"boss"):
		var recipe := _legacy_cohort_definition(profile,origin)
		var schedule := WaveSpawnSchedule.build(recipe,controller,_next_enemy_id,true)
		if schedule.is_empty(): return false
		_pending.assign(schedule.pending)
		pool_size = schedule.pool_size
		_scheduled = true
		return true
	var batch: Dictionary = controller.prepare_route_batch(profile, enemy_count, origin)
	pool_size = batch.get("pool_size", 0)
	if batch.is_empty():
		_update_button()
		return false
	_wave_troop = profile
	_wave_health = profile.max_health
	_wave_shield = profile.max_shield
	_wave_speed = move_speed*profile.speed_multiplier
	var map: GridMap = controller.map
	var waypoint_cache := {}
	_pending.clear()
	# Capture every path now. Later map/profile edits cannot redirect an enemy,
	# including those still waiting for their staggered spawn time.
	for i in enemy_count:
		var id := _next_enemy_id+i
		var route: Dictionary = batch.routes[i]
		var points := Waypoints.for_route(route, map, waypoint_cache, profile.flight_height)
		_pending.append({"id": id, "wave_index": i, "route": route, "points": points, "combat":profile.combat_snapshot()})
	# Randomness changes departure timing only; route quotas are already fixed.
	_pending.shuffle()
	return true

func _legacy_cohort_definition(profile: Troop, origin: int) -> WaveDefinition:
	var recipe := WaveDefinition.new()
	recipe.move_speed = move_speed
	var group := WaveSpawnGroup.new()
	group.troop = profile
	group.enemy_count = enemy_count
	group.start_index = origin
	group.interval_ticks = maxi(1,roundi(spawn_interval/WaveSpawnGroup.TICK_SECONDS))
	recipe.groups = [group]
	return recipe

func has_committed_routes() -> bool:
	return not _committed_routes.is_empty()

## Same index/total allocation as combat; preview never shuffles departures.
func routes_for_display() -> Array[Dictionary]:
	if has_committed_routes(): return _committed_routes.duplicate(true)
	var result: Array[Dictionary] = []
	if controller == null or controller.computing: return result
	if definition != null:
		var schedule := WaveSpawnSchedule.build(definition, controller, _next_enemy_id, false, additional_start_indices)
		for data: Dictionary in schedule.get("pending", []):
			result.append({"troop": data.profile.troop_name, "color": data.profile.debug_color, "cells": data.route.cells})
	else:
		var profile: Troop = troop if troop != null else controller.troop
		var origin: int = controller.active_start if start_index < 0 else start_index
		if profile.cohort_size > 1 or profile.has_tag(&"boss"):
			var schedule := WaveSpawnSchedule.build(_legacy_cohort_definition(profile,origin),controller,_next_enemy_id,false)
			for data: Dictionary in schedule.get("pending",[]):
				result.append({"troop":profile.troop_name,"color":profile.debug_color,"cells":data.route.cells})
			return result
		var batch: Dictionary = controller.prepare_route_batch(profile, enemy_count, origin)
		if batch.is_empty(): return []
		for i in enemy_count:
			var route: Dictionary = batch.routes[i]
			result.append({"troop": profile.troop_name, "color": profile.debug_color, "cells": route.cells})
	return result

func apply_definition(value: WaveDefinition) -> bool:
	if active or value == null or not value.configuration_error().is_empty(): return false
	definition = value
	_committed_routes.clear()
	enemy_count = value.total_count()
	batch_size = value.groups[0].batch_size
	spawn_interval = value.groups[0].interval_ticks*WaveSpawnGroup.TICK_SECONDS
	move_speed = value.move_speed
	start_index = value.groups[0].start_index
	troop = value.groups[0].troop
	if controller != null: controller.select_troop(troop)
	_update_button()
	routes_changed.emit()
	return true

func _process(delta: float) -> void:
	var speed := CombatClock.speed(self)
	delta *= speed
	if BalanceTrace.enabled and BalanceTrace.context.get("kind","") == "interactive": BalanceTrace.time += maxf(0.0,delta)
	if not active or _pending.is_empty():
		return
	if _scheduled:
		_schedule_elapsed += maxf(0.0, delta)
		_update_boss_approach(speed)
		elapsed_tick = floori(_schedule_elapsed/WaveSpawnGroup.TICK_SECONDS+0.0000001)
		while active and not _pending.is_empty() and int(_pending[0].spawn_tick) <= elapsed_tick:
			_spawn_entry(_pending.pop_front())
		return
	_countdown -= delta
	if _countdown <= 0.0:
		for i in mini(maxi(1, batch_size), _pending.size()):
			_spawn_entry(_pending.pop_front())
		# Keep the interval after a slow frame; never catch up several batches at once.
		_countdown = maxf(0.0, spawn_interval)
	_update_button()

## "challenge" applies HardMode to every spawn (waves, summons, death bursts).
var difficulty := "standard"

func _update_boss_approach(speed: float) -> void:
	while not _boss_cues.is_empty():
		var cue: Dictionary = _boss_cues.front()
		var seconds_left := (float(cue.spawn_tick)*WaveSpawnGroup.TICK_SECONDS-_schedule_elapsed)/maxf(speed,0.001)
		if seconds_left > BOSS_LEAD_SECONDS: return
		_boss_cues.pop_front()
		boss_approaching.emit()
		var camera := get_node_or_null("../Camera3D") as Camera3D
		if camera != null and camera.current and camera.has_method("frame_boss_landing"):
			_arrival_camera = camera
			_framed_enemy_id = cue.id
			camera.frame_boss_landing(cue.points[0],clampf(seconds_left+0.12,0.12,0.85))

func _spawn_entry(data: Dictionary) -> Node3D:
	if difficulty == "challenge": data = HardMode.adjust(data)
	var enemy := EnemyScene.instantiate()
	enemy.troop = data.get("profile", _wave_troop)
	enemy.max_health = data.get("health", _wave_health)
	enemy.health = enemy.max_health
	enemy.max_shield = data.get("shield", _wave_shield)
	enemy.shield = enemy.max_shield
	enemy.move_speed = data.get("speed", _wave_speed)
	enemy.kill_gold = int(data.get("kill_gold", 1))
	enemy.summoner_id = int(data.get("summoner_id", -1))
	enemy.apply_snapshot(data["combat"] if data.has("combat") else enemy.troop.combat_snapshot())
	enemy.arrived.connect(_on_arrived)
	enemy.died.connect(_on_enemy_died)
	enemy.damaged.connect(func(_enemy, amount: float): damage_received += amount)
	enemy.tree_exiting.connect(_on_enemy_exiting.bind(enemy), CONNECT_ONE_SHOT)
	add_child(enemy)
	_living[enemy] = true
	enemy.follow(data.id, data.route, data.points, true)
	if data.has("hop_origin"): enemy.begin_summon_hop(data.hop_origin)
	if data.has("throw_index"):
		var index: int = data.throw_index
		enemy.throw_duration = 0.82 + index * 0.06
		enemy.summon_hop_remaining = enemy.throw_duration
		enemy.throw_height = 1.4 + index * 0.23
		enemy.throw_swerve = data.throw_side * [-0.85, 0.65, -0.55, 0.9][index]
	if data.route.has("connector"):
		_show_boss_ground(data.route)
		enemy.landed.connect(_boss_impact.bind(enemy.enemy_id), CONNECT_ONE_SHOT)
		enemy.begin_descent()
	visuals.add_enemy(enemy,data.get("formation",Vector3.ZERO))
	spawned += 1
	alive += 1
	enemy_spawned.emit(enemy)
	if BalanceTrace.enabled: BalanceTrace.event("spawn",str(enemy.enemy_id),{"troop":enemy.troop.troop_name,"hp":enemy.health,"shield":enemy.shield,"route":str(data.route.cells),"start":data.get("start_index",0)},"spawn")
	return enemy

func can_summon(caster: Node3D, per_caster_limit: int) -> bool:
	if not active or not is_instance_valid(caster) or not _living.has(caster): return false
	if not caster.can_be_targeted() or caster._next >= caster.waypoints.size(): return false
	var own := 0
	var all := 0
	for unit in living_enemies():
		if unit.summoner_id < 0 or unit.troop.troop_name != "rats": continue
		all += 1
		if unit.summoner_id == caster.enemy_id: own += 1
	return own < per_caster_limit and all < MAX_SUMMONED_ALIVE

## Spawn one individual (not another cohort) on the summoner's immutable trip.
## No delayed callbacks survive death/abort, and ordinary wave accounting owns it.
func spawn_summoned(caster: Node3D, profile: Troop, per_caster_limit: int) -> Node3D:
	if profile == null or profile.troop_name != "rats" or not can_summon(caster, per_caster_limit): return null
	return _summon_from(caster, profile)

## Spread landings along the committed road, including the stretch behind
## the boss. Never skip ahead across a hairpin or land on the goal itself.
func throw_elites(caster: Node3D, profile: Troop, radius: int) -> void:
	if not active or not _living.has(caster) or not caster.can_be_targeted(): return
	var points: PackedVector3Array = caster.waypoints
	if points.size() < 2 or caster._next >= points.size(): return
	var map: GridMap = controller.map
	var limit := radius * map.cell_size.x * map.global_basis.x.length()
	var candidates: Array[int] = []
	for direction in [-1, 1]:
		var index: int = caster._next - 1 if direction < 0 else caster._next
		var last := caster.global_position
		var distance := 0.0
		while index >= 0 and index < points.size()-1:
			distance += last.distance_to(points[index])
			if distance > limit + 0.0001: break
			candidates.append(index)
			last = points[index]
			index += direction
	if candidates.is_empty(): return
	var forward: Vector3 = caster.move_direction.normalized()
	var origin := caster.global_position + Vector3.UP*1.95 + forward*0.85
	var occupied: Array[Vector3] = [caster.global_position]
	for i in 4:
		var best := -1
		var clearance := -1.0
		for index in candidates:
			var nearest := INF
			for point in occupied:
				nearest = minf(nearest, points[index].distance_squared_to(point))
			if nearest > clearance:
				clearance = nearest
				best = index
		occupied.append(points[best])
		_spawn_reinforcement(caster, profile, best, points.slice(best), origin, i)

func _summon_from(caster: Node3D, profile: Troop) -> Node3D:
	if not active or profile == null or not is_instance_valid(caster) or caster._next >= caster.waypoints.size(): return null
	var points := PackedVector3Array([caster.global_position])
	points.append_array(caster.waypoints.slice(caster._next))
	return _spawn_reinforcement(caster, profile, maxi(0, caster._next-1), points, visuals.summon_origin(caster))

func _spawn_reinforcement(caster: Node3D, profile: Troop, first: int, points: PackedVector3Array, origin: Vector3, throw_index := -1) -> Node3D:
	var selected: Dictionary = caster.route.duplicate()
	selected.cells = caster.route.cells.slice(first)
	selected.erase("connector")
	var id := _next_enemy_id
	_next_enemy_id += 1
	total += 1
	var data := {"id":id, "profile":profile, "health":profile.max_health,
		"shield":profile.max_shield, "speed":move_speed*profile.speed_multiplier,
		"combat":profile.combat_snapshot(), "route":selected, "points":points,
		"kill_gold":0, "summoner_id":caster.enemy_id, "hop_origin":origin}
	if throw_index >= 0:
		data.throw_index = throw_index
		data.throw_side = caster.move_direction.cross(Vector3.UP).normalized()
	return _spawn_entry(data)

func _show_boss_ground(route: Dictionary) -> void:
	var map: GridMap = controller.map
	if not is_instance_valid(_boss_ground):
		_boss_ground = Node3D.new()
		_boss_ground.name = "BossClearing"
		add_child(_boss_ground)
		_boss_ground.global_transform = map.global_transform
	var center: Vector2i = route.center
	var cells: Array[Vector2i] = []
	cells.assign(route.get("connectors",[route.connector]))
	for x in range(-1,2):
		for z in range(-1,2): cells.append(center+Vector2i(x,z))
	var farthest := 1.0
	for at in cells: farthest = maxf(farthest,at.distance_to(route.connector))
	# Even an extended approach must land before the boss finishes descending.
	var stagger := minf(0.045,0.26/farthest)
	for at in cells:
		var cell := Vector3i(at.x,0,at.y)
		if _boss_tiles.has(at) or map.get_cell_item(cell) >= 0: continue
		_boss_tiles[at] = true
		var slab := MeshInstance3D.new()
		slab.mesh = map.mesh_library.get_item_mesh(0)
		_boss_ground.add_child(slab)
		var rest := map.map_to_local(cell)
		slab.position = rest+Vector3.UP*1.2
		slab.hide()
		var drop := slab.create_tween()
		drop.tween_interval(at.distance_to(route.connector)*stagger)
		drop.tween_callback(slab.show)
		drop.tween_method(func(t: float): slab.position = rest+Vector3.UP*TileAppearanceConstants.drop_offset(t,1.2),0.0,1.0,0.34)
		drop.parallel().tween_callback(GameAudio.play_tile_landing).set_delay(0.34*TileAppearanceConstants.IMPACT)

func _boss_impact(point: Vector3, enemy_id: int) -> void:
	var dust := preload("res://scenes/enemies/boss_impact.tscn").instantiate() as CPUParticles3D
	add_child(dust)
	dust.global_position = point
	dust.finished.connect(dust.queue_free)
	dust.restart()
	dust.emitting = true
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.has_method("shake_landing"): camera.shake_landing()
	if enemy_id == _framed_enemy_id: _release_boss_frame(1.65)

func _release_boss_frame(hold_seconds := 0.0) -> void:
	if is_instance_valid(_arrival_camera) and _arrival_camera.is_inside_tree():
		_arrival_camera.release_boss_frame(hold_seconds)
	_framed_enemy_id = -1

func _clear_boss_ground() -> void:
	_boss_cues.clear()
	_release_boss_frame()
	_arrival_camera = null
	if is_instance_valid(_boss_ground): _boss_ground.queue_free()
	_boss_ground = null
	_boss_tiles.clear()

func _on_arrived(enemy: Node3D) -> void:
	if BalanceTrace.enabled: BalanceTrace.event("leak",str(enemy.enemy_id),{"troop":enemy.troop.troop_name,"remaining":enemy.health+enemy.shield})
	enemy_leaked.emit(enemy)
	_release_enemy(enemy, true)

func _on_enemy_died(enemy: Node3D) -> void:
	killed += 1
	for ability in enemy.abilities:
		if ability is SummonRatsAbility and ability.death_burst > 0:
			for i in ability.death_burst: _summon_from(enemy, ability.summoned_troop)
	if BalanceTrace.enabled: BalanceTrace.event("death",str(enemy.enemy_id),{"troop":enemy.troop.troop_name})
	enemy_killed.emit(enemy)
	_release_enemy(enemy, false)

func living_enemies() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for enemy: Node3D in _living:
		if is_instance_valid(enemy) and enemy.can_be_targeted():
			result.append(enemy)
	return result

func _on_enemy_exiting(enemy: Node3D) -> void:
	_release_enemy(enemy, false)

func _release_enemy(enemy: Node3D, reached_goal: bool) -> void:
	if not _living.erase(enemy):
		return
	if enemy.enemy_id == _framed_enemy_id: _release_boss_frame()
	alive -= 1
	if reached_goal:
		completed += 1
	if active and _pending.is_empty() and alive == 0:
		active = false
		if BalanceTrace.enabled: BalanceTrace.event("wave_end","wave",{"spawned":spawned,"killed":killed,"leaked":completed})
		_clear_boss_ground()
		wave_finished.emit()
	_update_button()

func abort_wave() -> void:
	# Set inactive before clearing children; teardown must never finish a wave.
	active = false
	start_allowed = false
	_clear_boss_ground()
	_pending.clear()
	for enemy in _living.keys():
		if is_instance_valid(enemy):
			enemy.set_process(false)
			enemy.queue_free()
	_update_button()

## Do not let construction invalidate an enemy's already committed remaining trip.
func reserves_cells(cells: Dictionary) -> bool:
	for data: Dictionary in _pending:
		for cell: Vector2 in data.route.cells:
			if cells.has(Vector2i(cell)):
				return true
	for enemy: Node3D in _living:
		var path: PackedVector2Array = enemy.route.cells
		for i in range(maxi(0, enemy._next - 1), path.size()):
			if cells.has(Vector2i(path[i])):
				return true
	return false

func _update_button() -> void:
	if not is_instance_valid(controls) or not is_instance_valid(controller):
		return
	var profile: Troop = troop if troop != null else controller.troop
	var origin: int = controller.active_start if start_index < 0 else start_index
	var ready := false
	if start_allowed and not active and not controller.computing and (not start_rule.is_valid() or start_rule.call()):
		if definition != null:
			ready = definition.configuration_error().is_empty()
			if ready:
				for group in definition.groups:
					for index in WaveSpawnSchedule.origins_for(group, additional_start_indices):
						var entry: Dictionary = controller.plan_for(group.troop, index)
						ready = ready and entry.get("valid", false) and entry.get("routes", 0) > 0
		else:
			var entry: Dictionary = controller.plan_for(profile, origin)
			ready = entry.get("valid", false) and entry.get("routes", 0) > 0
	controls.refresh(self, profile, ready)

func select_route_selection(selection: int) -> void:
	if active or controller == null or controller.computing:
		return
	if selection not in [Troop.RouteSelection.UNIFORM, Troop.RouteSelection.SOFTMAX]:
		return
	var profile: Troop = troop if troop != null else controller.troop
	if profile == null: return
	profile.route_selection = selection
	_update_button()

func select_troop(index: int) -> void:
	if active or index < 0 or index >= available_troops.size() or available_troops[index] == null:
		return
	troop = available_troops[index]
	controller.select_troop(troop)
	_update_button()
