extends MultiMeshInstance3D
## Dense active slots. Removing one enemy moves only the last slot into its hole.
const Model = preload("res://assets/models/enemies/grunt_mesh.res")
const WalkShader = preload("res://assets/shaders/solid_color.gdshader")
const Separation = preload("res://scripts/enemies/rendering/enemy_visual_separation.gd")
const Pose = preload("res://scripts/enemies/rendering/enemy_pose.gd")
const StatusOverlay = preload("res://scenes/enemies/components/enemy_status_overlay.tscn")
const Appearance = preload("res://scripts/enemies/rendering/enemy_model.gd")
const MeshBatch = preload("res://scripts/enemies/rendering/enemy_mesh_batch.gd")
const RigidClip = preload("res://scripts/enemies/rendering/enemy_rigid_clip.gd")
const ActionVisual = preload("res://scripts/enemies/rendering/enemy_action_visual.gd")
@export var death_effects_scene: PackedScene = preload("res://scenes/effects/death_effects.tscn")
var turn_sharpness := EnemyRenderConstants.TURN_SHARPNESS
var units: Array[Node3D] = []
var _poses: Array[RefCounted] = []
var _appearances: Array[RefCounted] = []
var _slots := {}
var map: GridMap
var road_surface: RefCounted
var separation := Separation.new()
var _offsets := PackedVector2Array()
var _offset_velocities := PackedVector2Array()
var _targets := PackedFloat32Array()
var _countdown := 0.0
var head_positions := PackedVector3Array()
var status_overlay: Control
var death_effects: Node3D
var _batches := {}
const HIT_FLASH_SECONDS := 0.12
const HEAL_FLASH_SECONDS := 0.9
const HIT_PUSH := 0.05
const Flight := preload("res://assets/models/enemies/art_g/elite_flight.tres")
const HealFlecks := preload("res://scenes/enemies/components/heal_flecks.tscn")
const Lantern = preload("res://scripts/enemies/rendering/enemy_lantern.gd")
## Dusk / night: a warm pool of lantern light on the road under every enemy.
## Off for now: enemies are only lit from above. Set true to bring the pools back.
const LANTERN_POOLS := false
var _pools: MultiMeshInstance3D

func _ready() -> void:
	# Sample a coherent snapshot after all logical movement, then submit once/frame.
	process_priority = 100
	set_process(false)
	_batches[Appearance.DefaultGpu] = MeshBatch.new(self,Appearance.DefaultGpu)
	var status_layer := StatusOverlay.instantiate() as CanvasLayer
	status_overlay = status_layer.get_node("EnemyStatusOverlay")
	status_overlay.renderer = self
	add_child(status_layer)
	death_effects = death_effects_scene.instantiate() as Node3D
	add_child(death_effects)

func reserve(count: int) -> void:
	_batches[Appearance.DefaultGpu].reserve(count)

func reserve_population(counts: Dictionary) -> void:
	var models := {}
	for profile: Troop in counts:
		var model := Appearance.gpu_for(profile)
		if model != null: models[model] = int(models.get(model,0))+int(counts[profile])
	for model: EnemyGpuModel in models: _batch_for(model).reserve(models[model])

func _batch_for(model: EnemyGpuModel) -> RefCounted:
	if not _batches.has(model):
		var view := MultiMeshInstance3D.new()
		view.name = "GpuMesh%d" % _batches.size()
		add_child(view)
		_batches[model] = MeshBatch.new(view,model)
	return _batches[model]

func add_enemy(enemy: Node3D, formation := Vector3.ZERO) -> void:
	if _slots.has(enemy):
		return
	_slots[enemy] = units.size()
	units.append(enemy)
	_poses.append(Pose.new(enemy))
	var pose: RefCounted = _poses[-1]
	pose.formation = formation
	var appearance := Appearance.new(enemy.troop,self,_poses[-1].walk_phase)
	if is_instance_valid(appearance.instance) and appearance.instance.has_method("play_stomp_impact"):
		enemy.stomped.connect(appearance.instance.play_stomp_impact)
		enemy.roared.connect(appearance.instance.play_roar)
	if enemy.route.has("connector") and is_instance_valid(appearance.instance):
		var arrival := appearance.instance.get_node_or_null("Arrival") as AnimationPlayer
		if arrival != null:
			enemy.landed.connect(_play_boss_arrival.bind(arrival), CONNECT_ONE_SHOT)
	if appearance.gpu_model is RigidClip and not appearance.gpu_model.gesture.is_empty():
		appearance.action = ActionVisual.new(enemy,self,appearance.gpu_model.gesture)
	if appearance.gpu_model != null:
		appearance.batch = _batch_for(appearance.gpu_model)
		appearance.batch.add(enemy)
	_appearances.append(appearance)
	if formation != Vector3.ZERO and road_surface != null:
		pose.on_bridge = road_surface.wood_cells.has(map.local_to_map(map.to_local(enemy.global_position)))
	_offsets.append(_formation_offset(_normal(enemy),formation.x,pose))
	_offset_velocities.append(Vector2.ZERO)
	_targets.append(formation.x)
	head_positions.append(Vector3.ZERO)
	set_process(true)
	status_overlay.set_process(true)
	enemy.tree_exiting.connect(remove_enemy.bind(enemy), CONNECT_ONE_SHOT)
	enemy.arrived.connect(remove_enemy, CONNECT_ONE_SHOT)
	enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
	enemy.healed.connect(_show_heal.bind(enemy))
	update_enemy(enemy)

func _show_heal(enemy: Node3D) -> void:
	if not _slots.has(enemy): return
	var flecks := enemy.get_node_or_null("HealFlecks") as CPUParticles3D
	if flecks == null:
		flecks = HealFlecks.instantiate()
		enemy.add_child(flecks)
		flecks.finished.connect(flecks.queue_free)
	var height: float = _appearances[_slots[enemy]].head.y
	var size := clampf(height, 0.65, 2.0)
	flecks.scale = Vector3.ONE * size
	flecks.global_position = death_position(enemy) + Vector3.UP * (height * 0.42)
	flecks.speed_scale = CombatClock.speed(enemy)
	flecks.restart()
	flecks.emitting = true

func _play_boss_arrival(_point: Vector3, arrival: AnimationPlayer) -> void:
	arrival.play(&"landing_roar")
	arrival.advance(0.0)
	var clip := arrival.get_animation(&"landing_roar")
	var voice := clip.find_track(^"Arrival/Voice",Animation.TYPE_AUDIO)
	var head := arrival.get_node("../Rig/Head") as Node3D
	var cue := arrival.create_tween()
	cue.tween_interval(clip.track_get_key_time(voice,0))
	cue.tween_callback(func():
		var camera := head.get_viewport().get_camera_3d()
		if camera != null and camera.has_method("shake_roar"): camera.shake_roar(head))

func update_enemy(enemy: Node3D) -> void:
	var slot: int = _slots.get(enemy, -1)
	if slot < 0 or not is_inside_tree() or not enemy.is_inside_tree():
		return
	var offset := _offsets[slot]
	var shift := Vector3(offset.x, 0, offset.y)
	if map != null:
		shift = map.global_basis*Vector3(offset.x*map.cell_size.x, 0, offset.y*map.cell_size.z)
	var display := enemy.global_transform
	var pose: RefCounted = _poses[slot]
	display.basis = Basis(Vector3.UP, pose.yaw).scaled(display.basis.get_scale())
	display.origin += shift
	# Hit reaction: rock back a touch against the walk direction.
	# The status anchor (head) stays on the unshifted pose so bars do not jitter.
	var flash: float = clampf(enemy.hit_flash, 0.0, 1.0)
	var push := Vector3.ZERO
	if flash > 0.0:
		var back: Vector3 = -enemy.move_direction
		back.y = 0.0
		if back.length_squared() > 0.0001: push = back.normalized()*HIT_PUSH*flash*flash*display.basis.get_scale().x
	display.origin += enemy.summon_display_offset()
	if enemy.throw_duration > 0.0 and enemy.summon_hop_remaining > 0.0:
		var t: float = 1.0 - enemy.summon_hop_remaining / enemy.throw_duration
		var roll := Basis(Flight.rotation_track_interpolate(0, t*Flight.length))
		var pivot := Vector3.UP * 0.5
		display.origin += display.basis * (pivot - roll*pivot)
		display.basis = display.basis * roll
	var appearance: RefCounted = _appearances[slot]
	var model_transform: Transform3D = appearance.transform_for(display)
	if is_instance_valid(appearance.instance) and appearance.instance.has_method("update_ability_pose"):
		appearance.instance.update_ability_pose(enemy.skill_progress)
	if is_instance_valid(appearance.instance) and appearance.instance.has_method("update_melee_pose"):
		var progress := 0.0
		if is_instance_valid(enemy.engaged_by):
			progress = clampf(1.0-enemy.engaged_by.enemy_timer/enemy.melee_interval,0.0,1.0)
		appearance.instance.update_melee_pose(progress, enemy.call_progress)
	head_positions[slot] = model_transform*appearance.head
	if push != Vector3.ZERO:
		model_transform.origin += push
		if appearance.instance != null: appearance.instance.global_transform = model_transform
	if appearance.action != null:
		var was_active: bool = appearance.action.active
		if appearance.action.update(model_transform):
			if not was_active: appearance.batch.remove(enemy)
			appearance.clip_phase = 0.0
			return
		if was_active: appearance.batch.add(enemy)
	if appearance.batch != null:
		appearance.batch.update(enemy,global_transform.affine_inverse()*model_transform,appearance.custom_data(pose))

func death_position(enemy: Node3D) -> Vector3:
	var slot: int = _slots.get(enemy, -1)
	if slot < 0: return enemy.global_position
	var offset := _offsets[slot]
	var shift := Vector3(offset.x,0,offset.y)
	if map != null: shift = map.global_basis*Basis.from_scale(map.cell_size)*shift
	return enemy.global_position+shift

func summon_origin(enemy: Node3D) -> Vector3:
	var slot: int = _slots.get(enemy, -1)
	if slot >= 0:
		var view: Node3D = _appearances[slot].instance
		if is_instance_valid(view):
			var marker := view.find_child("SummonOrigin", true, false) as Node3D
			if marker != null: return marker.global_position
	return enemy.global_position+Vector3.UP*0.3

func airborne_center(enemy: Node3D) -> Vector3:
	var slot: int = _slots.get(enemy,-1)
	if slot < 0: return enemy.global_position
	var appearance: RefCounted = _appearances[slot]
	var body: Vector3 = Vector3.UP * (appearance.head.y - EnemyStatusConstants.HEAD_MARGIN) * 0.5
	return death_position(enemy) + enemy.global_basis * (appearance.adjustment * appearance.imported_transform * body)

## Read the same rendered pose/avoidance/model transforms without GPU readback.
func inspection_parts(enemy: Node3D) -> Array[Dictionary]:
	var slot: int = _slots.get(enemy,-1)
	if slot < 0: return []
	var appearance: RefCounted = _appearances[slot]
	if appearance.action != null and appearance.action.active:
		return preload("res://scripts/levels/presentation/unit_pick.gd").mesh_parts(appearance.action.model)
	if appearance.gpu_model == null:
		var result: Array[Dictionary] = []
		if not is_instance_valid(appearance.instance): return result
		var meshes: Array[Node] = appearance.instance.find_children("*","MeshInstance3D",true,false)
		if appearance.instance is MeshInstance3D: meshes.append(appearance.instance)
		for view: MeshInstance3D in meshes:
			if view.is_visible_in_tree() and view.mesh != null: result.append({"transform":view.global_transform,"bounds":view.get_aabb()})
		return result
	var display := enemy.global_transform
	display.origin = death_position(enemy)
	display.basis = Basis(Vector3.UP,_poses[slot].yaw).scaled(display.basis.get_scale())
	var transform_for_pick: Transform3D = display*appearance.adjustment*appearance.imported_transform
	if appearance.gpu_model.has_method("inspection_parts"):
		return appearance.gpu_model.inspection_parts(transform_for_pick, appearance.clip_phase)
	return [{"transform":transform_for_pick,"bounds":appearance.gpu_model.mesh.get_aabb()}]

func _on_enemy_died(enemy: Node3D) -> void:
	var slot: int = _slots.get(enemy, -1)
	if slot < 0: return
	var offset := _offsets[slot]
	var shift := Vector3(offset.x, 0, offset.y)
	var basis := Basis.IDENTITY
	if map != null:
		basis = map.global_basis*Basis.from_scale(map.cell_size)
		shift = basis*shift
	# Keep the last visual avoidance offset when logical death removes the model.
	death_effects.emit_at(enemy.global_position+shift+enemy.summon_display_offset(), basis)
	remove_enemy(enemy)

func remove_enemy(enemy: Node3D) -> void:
	var slot: int = _slots.get(enemy, -1)
	if slot < 0:
		return
	_slots.erase(enemy)
	if _appearances[slot].batch != null and _appearances[slot].batch.slots.has(enemy):
		_appearances[slot].batch.remove(enemy)
	_appearances[slot].dispose()
	var last: Node3D = units.pop_back()
	if slot < units.size():
		units[slot] = last
		_slots[last] = slot
		_poses[slot] = _poses[-1]
		_appearances[slot] = _appearances[-1]
		_offsets[slot] = _offsets[-1]
		_offset_velocities[slot] = _offset_velocities[-1]
		_targets[slot] = _targets[-1]
		update_enemy(last)
	_offsets.resize(units.size())
	_offset_velocities.resize(units.size())
	_targets.resize(units.size())
	_poses.resize(units.size())
	_appearances.resize(units.size())
	head_positions.resize(units.size())
	# Instance buffers persist without _draw; explicitly remove departed slots.
	if units.is_empty(): status_overlay.clear()
	else: status_overlay.request_update()
	if units.is_empty():
		if _pools != null: _pools.multimesh.visible_instance_count = 0
		set_process(false)
		status_overlay.set_process(false)
		# One redraw: the overlay resumes itself if injured barracks soldiers remain.
		status_overlay.request_update()
		_countdown = 0.0

func _normal(enemy: Node3D) -> Vector2:
	var direction: Vector3 = enemy.move_direction
	if map != null:
		direction = map.global_basis.inverse()*direction
		direction.x /= map.cell_size.x
		direction.z /= map.cell_size.z
	var forward := Vector2(direction.x, direction.z).normalized()
	return Vector2(-forward.y, forward.x)

func _formation_offset(normal: Vector2, lane: float, pose: RefCounted) -> Vector2:
	var forward := Vector2(normal.y,-normal.x)
	if pose.on_bridge: return normal*lane*0.24+forward*pose.formation.z
	return normal*lane+forward*pose.formation.y

func _process(delta: float) -> void:
	delta *= CombatClock.speed(self)
	# Turning state must be current before taking the separation snapshot.
	var fade := maxf(0.0, delta)
	for i in units.size():
		var unit := units[i]
		if unit.hit_flash > 0.0: unit.hit_flash = maxf(0.0, unit.hit_flash-fade/HIT_FLASH_SECONDS)
		if unit.heal_flash > 0.0: unit.heal_flash = maxf(0.0, unit.heal_flash-fade/HEAL_FLASH_SECONDS)
		_poses[i].advance(units[i], delta, turn_sharpness)
		_appearances[i].advance(delta, _poses[i].walk_blend)
	_countdown -= maxf(0.0, delta)
	if _countdown <= 0.0:
		var positions := PackedVector2Array()
		var normals := PackedVector2Array()
		var ids := PackedInt64Array()
		var ignored := PackedByteArray()
		positions.resize(units.size())
		normals.resize(units.size())
		ids.resize(units.size())
		ignored.resize(units.size())
		for i in units.size():
			var point := map.to_local(units[i].global_position) if map != null else units[i].global_position
			positions[i] = Vector2(point.x/map.cell_size.x, point.z/map.cell_size.z) if map != null else Vector2(point.x, point.z)
			normals[i] = _normal(units[i])
			var pose := _poses[i]
			if pose.formation != Vector3.ZERO:
				if road_surface != null: pose.on_bridge = road_surface.wood_cells.has(map.local_to_map(point))
				positions[i] += _formation_offset(normals[i],0.0,pose)
			ids[i] = units[i].enemy_id
			ignored[i] = int(_poses[i].turning)
		_targets = separation.solve(positions, normals, ids, _targets, ignored)
		_countdown = EnemyRenderConstants.VISUAL_SEPARATION_INTERVAL
	var elapsed := maxf(0.0, delta)
	var frequency := 2.0/EnemyRenderConstants.VISUAL_OFFSET_SMOOTH_TIME
	var decay := exp(-frequency*elapsed)
	for i in units.size():
		# Keep the existing lane offset while turning, instead of continually
		# rotating it into the straight neighbor and triggering another push.
		if not _poses[i].turning:
			var target := _formation_offset(_normal(units[i]),_targets[i],_poses[i])
			var displacement := _offsets[i]-target
			var step := (_offset_velocities[i]+frequency*displacement)*elapsed
			_offset_velocities[i] = (_offset_velocities[i]-frequency*step)*decay
			_offsets[i] = target+(displacement+step)*decay
		else:
			_offset_velocities[i] = Vector2.ZERO
		update_enemy(units[i])
	_update_lantern_pools()

func _update_lantern_pools() -> void:
	var lit := LANTERN_POOLS and TimeOfDayPreset.current_lanterns > 0.0
	if _pools == null:
		if not lit: return
		_pools = MultiMeshInstance3D.new()
		_pools.name = "LanternPools"
		_pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pools.multimesh = MultiMesh.new()
		_pools.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_pools.multimesh.mesh = Lantern.pool_mesh()
		add_child(_pools)
	var pools := _pools.multimesh
	if not lit:
		pools.visible_instance_count = 0
		return
	if pools.instance_count < units.size(): pools.instance_count = maxi(16, maxi(units.size(), pools.instance_count*2))
	pools.visible_instance_count = units.size()
	var to_local := global_transform.affine_inverse()
	for i in units.size():
		var unit := units[i]
		var shift := Vector3(_offsets[i].x, 0, _offsets[i].y)
		if map != null: shift = map.global_basis*Vector3(_offsets[i].x*map.cell_size.x, 0, _offsets[i].y*map.cell_size.z)
		var ground: Vector3 = unit.global_position + shift + Vector3.UP*0.02
		# The light from above falls on a patch a little wider than the enemy itself.
		var reach := clampf((head_positions[i].y - unit.global_position.y) * 0.9, 0.35, 1.2)
		pools.set_instance_transform(i, to_local * Transform3D(Basis.from_scale(Vector3(reach, 1.0, reach)), ground))
