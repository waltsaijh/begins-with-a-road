class_name DefenseTower
extends Node3D
## Common obstacle instance. A definition supplies its model, footprint and stats.
signal influence_changed
signal died(tower: Node3D)
signal stats_changed
@export var definition: TowerDefinition
var grid_cell := Vector2i.ZERO
var occupied_cells: Array[Vector2i] = []
var placement_preset: TilePreset
var placement_origin := Vector2i.ZERO
var geometry_turns := 0
var custom_garrison := Vector2i(2147483647,2147483647)
var _body_cells: Array[Vector2i] = []

func garrison_cell() -> Vector2i:
	return custom_garrison if custom_garrison.x != 2147483647 else grid_cell+BuildCard.rotate_cell(Vector2i.UP,rotation_steps)

var rotation_steps := 0:
	set(value):
		value = posmod(value, 4)
		if rotation_steps == value: return
		if is_inside_tree() and definition != null and not occupied_cells.is_empty():
			var rotated := definition.cells_at(grid_cell, value)
			for cell in rotated:
				if not cell in occupied_cells:
					push_warning("旋轉會改變防禦塔佔格，必須重新驗證放置")
					return
		var previous := rotation_steps
		rotation_steps = value
		if is_inside_tree(): rotate_object_local(Vector3.UP, -(value-previous)*PI/2)
		_invalidate_attack_area()
var max_health := TowerConstants.MAX_HEALTH
var health := TowerConstants.MAX_HEALTH
var damage := TowerConstants.DEFAULT_DAMAGE
var attack_interval := TowerConstants.ATTACK_INTERVAL
var attack: TowerAttack
var level := 1
var has_joined_wave := false
var unlimited_levels := false
var event_damage_multiplier := 1.0
var event_ceasefire := false
var deployment: BarracksDeployment
var relic_effects := {}
var support_bonus := 0.0
var geometry_damage_bonus := 0.0
var geometry_range_extension := 0
var isolated := true
var range_multiplier := 1.0
var relic_clocks := {}
var patrol_distance := 0.0
var rapid_remaining := 0
var rapid_next := 0.0
var mortar_shots := 0
var _gun_ready := {}
var _disables := {}
var disable_immunity := 0.0
var _disable_icon: Sprite3D
var _disable_bob: Tween
var _upgrade_fx: CPUParticles3D

## outlive_source: the disable stays after the source dies or leaves; the
## wave-end clear (EnemyAbilities) still removes it.
func apply_disable(source: Node3D, seconds: float, outlive_source := false) -> void:
	if disable_immunity > 0: return
	if not is_instance_valid(source) or not source.can_be_targeted() or not is_finite(seconds) or seconds <= 0: return
	var key := source.get_instance_id()
	var previous: Dictionary = _disables.get(key,{})
	_disables[key] = {"source":weakref(source),"remaining":maxf(seconds,float(previous.get("remaining",0.0))),"outlive":outlive_source or bool(previous.get("outlive",false))}
	if BalanceTrace.enabled: BalanceTrace.event("disable",BalanceTrace.tower_id(self),{"source":source.enemy_id,"duration":seconds})
	_refresh_disable_visual()

func is_disabled() -> bool:
	if event_ceasefire: return true
	for key in _disables.keys():
		var source: Node3D = _disables[key].source.get_ref()
		var gone: bool = not is_instance_valid(source) or not source.can_be_targeted()
		if (gone and not _disables[key].get("outlive",false)) or _disables[key].remaining <= 0: _disables.erase(key)
	return not _disables.is_empty()

func advance_disable(delta: float) -> void:
	disable_immunity = maxf(0.0, disable_immunity-delta)
	for state: Dictionary in _disables.values(): state.remaining -= delta
	_refresh_disable_visual()

func clear_disable() -> void:
	disable_immunity = 0.0
	_disables.clear()
	_refresh_disable_visual()

func _refresh_disable_visual() -> void:
	var disabled := is_disabled()
	if disabled and not is_instance_valid(_disable_icon):
		_disable_icon = Sprite3D.new()
		_disable_icon.texture = EffectIcons.DISABLED
		_disable_icon.pixel_size = EffectIcons.TOWER_ICON_WIDTH / _disable_icon.texture.get_width()
		_disable_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_disable_icon.no_depth_test = true
		_disable_icon.hide()
		add_child(_disable_icon)
	if is_instance_valid(_disable_icon) and _disable_icon.visible != disabled:
		_disable_icon.visible = disabled
		if _disable_bob != null: _disable_bob.kill()
		if disabled:
			var bounds := preload("res://scripts/towers/body_visual.gd").visible_bounds(_visual,self) if _visual != null else AABB()
			_disable_icon.position = Vector3(bounds.get_center().x, maxf(1.4, bounds.end.y + .46), bounds.get_center().z)
			var base_y := _disable_icon.position.y
			_disable_bob = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_disable_bob.tween_property(_disable_icon, "position:y", base_y + .055, .8)
			_disable_bob.tween_property(_disable_icon, "position:y", base_y, .8)
	if disabled != _dimmed:
		_fade_dim(disabled)
		_apply_wave_motion()

const DISABLED_DIM := 0.45
const DIM_SECONDS := 0.2
const SolidShader = preload("res://assets/shaders/solid_color.gdshader")
var _dimmed := false
var _dim_motion: Tween
## This tower's copy of the shared solid_color material, used only while dimmed.
var _dim_material: ShaderMaterial
## Mesh -> its own material_override before dimming, restored afterwards.
var _dim_meshes := {}

## Darkens the whole model while disabled. Meshes drawn with the shared
## solid_color material switch to this tower's own copy of it (same shader, so
## no new program) whose `dim` fades; they switch back once fully restored.
func _fade_dim(disabled: bool) -> void:
	_dimmed = disabled
	if _dim_motion != null: _dim_motion.kill()
	if disabled:
		if _dim_material == null:
			_dim_material = ShaderMaterial.new()
			_dim_material.shader = SolidShader
			_dim_material.set_shader_parameter(&"dim", 0.0)
		for node in find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if _dim_meshes.has(mesh) or mesh.mesh == null: continue
			var solid := true
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as ShaderMaterial
				if material == null or material.shader != SolidShader: solid = false
			if not solid: continue
			_dim_meshes[mesh] = mesh.material_override
			mesh.material_override = _dim_material
	elif _dim_material == null: return
	var from := float(_dim_material.get_shader_parameter(&"dim"))
	_dim_motion = create_tween()
	_dim_motion.tween_method(func(value: float): _dim_material.set_shader_parameter(&"dim", value), from, DISABLED_DIM if disabled else 0.0, DIM_SECONDS)
	if not disabled: _dim_motion.tween_callback(_restore_materials)

func _restore_materials() -> void:
	for mesh: Variant in _dim_meshes:
		if is_instance_valid(mesh) and mesh.material_override == _dim_material: mesh.material_override = _dim_meshes[mesh]
	_dim_meshes.clear()

func effect(id: StringName) -> Dictionary: return relic_effects.get(id,{})
func has_relic(id: StringName) -> bool: return relic_effects.has(id)
func relic_value(id: StringName, key: StringName, fallback := 0.0) -> float: return float(effect(id).get(key,fallback))

func combat_origin() -> Vector3:
	var center := TowerBodyGeometry.origin(definition,body_cells()) if definition != null else Vector2.ZERO
	var offset := Vector3(center.x,0,center.y)
	if has_relic(&"departure") and _visual != null: return patrol_visual().to_global(offset)
	return to_global(offset)

func body_cells() -> Array[Vector2i]:
	return _body_cells

func patrol_visual() -> Node3D:
	return _visual.motion_root() if _visual != null and _visual.has_method("motion_root") else _visual

func set_patrol_offset(offset: float) -> void:
	if _visual == null: return
	if _visual.has_method("set_patrol_offset"): _visual.set_patrol_offset(offset)
	else: _visual.position.x = offset

func can_attack_target(target: Node3D) -> bool:
	if attack is VolleyAttack and attack.mortar_visual and target.troop != null and target.troop.has_tag(&"flying") and not has_relic(&"air_strike"): return false
	if has_relic(&"crew_concentration"):
		var origin := patrol_visual() if _visual != null else self
		if origin.to_local(target.global_position).x <= TowerBodyGeometry.origin(definition,body_cells()).x: return false
	return true
var next_attack_time := 0.0
var _visual: Node3D
var _aim_pivot: Node3D
var _muzzle: Marker3D
var _attack_offsets: Array[Vector2i] = []
var _attack_lookup := {}
var _attack_area_dirty := true
var attack_radius := TowerConstants.ATTACK_RADIUS:
	set(value):
		if is_finite(value) and attack_radius != maxf(0.0, value):
			attack_radius = maxf(0.0, value)
			_invalidate_attack_area()
var threat := TowerConstants.THREAT:
	set(value):
		if is_finite(value) and threat != maxf(0.0, value):
			threat = maxf(0.0, value)
			influence_changed.emit()

func footprint_at(cell: Vector2i) -> Array[Vector2i]:
	if placement_preset != null:
		var result: Array[Vector2i] = []
		for pos in occupied_cells: result.append(pos-grid_cell+cell)
		return result
	return definition.cells_at(cell, rotation_steps) if definition != null else []

func _ready() -> void:
	if definition == null:
		return
	_body_cells = TowerBodyGeometry.local_cells(placement_preset)
	definition.changed.connect(_invalidate_attack_area)
	attack_radius = definition.attack_radius
	threat = definition.threat
	max_health = definition.max_health
	health = max_health
	damage = definition.default_damage
	attack_interval = definition.attack_interval
	attack = definition.attack.duplicate(true) if definition.attack != null else null
	deployment = definition.deployment.duplicate(true) if definition.deployment != null else null
	if definition.model != null:
		_visual = preload("res://scripts/towers/body_visual.gd").create(definition,body_cells())
		_visual.name = "Visual"
		add_child(_visual)
		if placement_preset != null: _visual.position += placement_preset.model_offset
		if _visual.has_method("aim_pivot"):
			_aim_pivot = _visual.aim_pivot()
		elif not definition.aim_pivot_path.is_empty():
			_aim_pivot = _visual.get_node(definition.aim_pivot_path) as Node3D
		if not _visual.has_method("muzzle_position") and not definition.muzzle_path.is_empty():
			_muzzle = _visual.get_node(definition.muzzle_path) as Marker3D
	# The complete footprint already has a flush foundation in TileVisuals.

func upgrade_error(ignore_limit := false) -> String:
	if definition == null or health <= 0 or is_queued_for_deletion(): return tr("tower.upgrade.gone")
	if not ignore_limit and not unlimited_levels and level >= definition.growth.max_level: return tr("tower.upgrade.max_level") % level
	if level == 9223372036854775807: return tr("tower.upgrade.level_overflow")
	for value in growth_values(level+1):
		if not is_finite(value) or value <= 0: return tr("tower.upgrade.growth_overflow")
	for value in effective_values(level+1).values():
		if not is_finite(value) or value < 0: return tr("tower.upgrade.growth_overflow")
	if effective_values(level+1).interval <= 0: return tr("tower.upgrade.interval_overflow")
	return ""

func growth_values(at_level: int) -> Array[float]:
	var curve := definition.growth
	return [maxf(definition.default_damage, 0.000001)*curve.multiplier(curve.damage, at_level), definition.attack_interval*curve.multiplier(curve.interval, at_level), definition.max_health*curve.multiplier(curve.health, at_level), curve.multiplier(curve.friendly_health, at_level), curve.multiplier(curve.friendly_damage, at_level)]

func upgrade(ignore_limit := false) -> bool:
	if not upgrade_error(ignore_limit).is_empty(): return false
	level += 1
	if _visual != null:
		preload("res://scripts/towers/body_visual.gd").set_level(_visual,level)
		if not is_instance_valid(_upgrade_fx) or _upgrade_fx.is_queued_for_deletion():
			_upgrade_fx = preload("res://scenes/towers/components/upgrade_feedback.tscn").instantiate()
			add_child(_upgrade_fx)
		_upgrade_fx.play(_visual)
	refresh_stats()
	return true

func downgrade() -> bool:
	if level <= 1 or health <= 0 or is_queued_for_deletion(): return false
	level -= 1
	if _visual != null: preload("res://scripts/towers/body_visual.gd").set_level(_visual,level)
	refresh_stats()
	_invalidate_attack_area()
	return true

func refresh_stats() -> void:
	var ratio := health/max_health
	var values := effective_values(level)
	damage = values.damage
	attack_interval = values.interval
	max_health = values.health
	health = max_health*ratio
	if deployment != null:
		deployment.health = values.friendly_health
		deployment.damage = values.friendly_damage
		deployment.interval = values.friendly_interval
		deployment.count = definition.deployment.count+int(relic_value(&"reinforcements", &"extra_units"))
	stats_changed.emit()

func effective_values(at_level: int) -> Dictionary:
	var base := growth_values(at_level)
	var bonus := 1.0+relic_value(&"global_damage", &"bonus")*relic_value(&"global_damage", &"stacks")+support_bonus+geometry_damage_bonus
	var haste := 1.0+relic_value(&"global_haste", &"bonus")*relic_value(&"global_haste", &"stacks")
	var result := {"damage":definition.default_damage*definition.growth.multiplier(definition.growth.damage,at_level)*bonus,"interval":base[1]/haste,"health":base[2]}
	if has_relic(&"assembled_cannon"):
		result.damage *= relic_value(&"assembled_cannon", &"damage_multiplier")
		result.interval *= relic_value(&"assembled_cannon", &"interval_multiplier")
	if has_relic(&"crew_concentration"): result.damage *= relic_value(&"crew_concentration", &"damage_multiplier")
	if has_relic(&"secret_mission") and isolated: result.damage *= relic_value(&"secret_mission", &"damage_multiplier")
	result.damage *= event_damage_multiplier
	if definition.deployment != null:
		result.friendly_health = definition.deployment.health*base[3]
		result.friendly_damage = definition.deployment.damage*base[4]*bonus*event_damage_multiplier
		result.friendly_interval = definition.deployment.interval/haste
	return result

func _invalidate_attack_area() -> void:
	_attack_area_dirty = true
	influence_changed.emit()

func set_geometry_bonus(extension: int, bonus: float) -> void:
	if extension == geometry_range_extension and is_equal_approx(bonus,geometry_damage_bonus): return
	geometry_range_extension = extension
	geometry_damage_bonus = bonus
	refresh_stats()
	_invalidate_attack_area()

func attack_offsets() -> Array[Vector2i]:
	if _attack_area_dirty:
		_attack_offsets = definition.effective_attack_cells(Vector2i.ZERO, rotation_steps, range_multiplier, has_relic(&"crew_concentration"), attack_radius,body_cells()) if definition != null else TowerAttackArea.circle_cells(Vector2i.ZERO, attack_radius)
		if geometry_range_extension > 0:
			_attack_offsets = preload("res://scripts/construction/geometry_bonus_calculator.gd").extend(_attack_offsets,Vector2i.ZERO,rotation_steps,geometry_range_extension)
		_attack_lookup.clear()
		for offset in _attack_offsets: _attack_lookup[offset] = true
		_attack_area_dirty = false
	return _attack_offsets

func covers_cell(cell: Vector2i) -> bool:
	attack_offsets()
	return _attack_lookup.has(cell-grid_cell)

func influence_offsets() -> Array[Vector2i]:
	if has_relic(&"departure"):
		return definition.patrol_attack_cells(Vector2i.ZERO,rotation_steps,range_multiplier,has_relic(&"crew_concentration"),body_cells())
	return attack_offsets()

## Override for troop-specific damage rules without changing delivery strategies.
func damage_against(_target: Node3D) -> float:
	return damage

## Called every combat frame, including cooldown and the extra tile of lookahead.
## Returns true once the weapon is close enough to fire without snapping.
func aim_at(target: Vector3, delta: float) -> bool:
	if attack is VolleyAttack and attack.mortar_visual and _visual != null and _visual.has_method("aim_ballistic"):
		return _visual.aim_ballistic(target,attack.shell_arc_height,delta)
	if _aim_pivot == null:
		return true
	var direction := _aim_pivot.get_parent_node_3d().to_local(target)-_aim_pivot.position
	if direction.length_squared() <= 0.000001:
		return false
	if _visual.has_method("aim_pitch_limits"):
		# The weapon stops short of its mount; shots still fly from the muzzle to the target.
		var limits: Vector2 = _visual.aim_pitch_limits()
		var flat := Vector2(direction.x,direction.z).length()
		direction.y = flat*tan(clampf(atan2(direction.y,flat),limits.x,limits.y))
	var up := Vector3.UP
	if absf(direction.normalized().dot(up)) > 0.999:
		up = Vector3.RIGHT
	var desired := Basis.looking_at(direction, up).get_rotation_quaternion()
	var current := _aim_pivot.quaternion
	var angle := current.angle_to(desired)
	if angle > 0.000001:
		# A speed limit smooths large turns while catching small target movements
		# exactly, so a moving enemy cannot keep the tower perpetually unaligned.
		var blend := minf(1.0, TowerConstants.AIM_TURN_SPEED*maxf(0.0, delta)/angle)
		_aim_pivot.quaternion = current.slerp(desired, blend)
	return _aim_pivot.quaternion.angle_to(desired) <= TowerConstants.AIM_TOLERANCE

var _wave_motion := false
func set_wave_motion(active: bool) -> void:
	_wave_motion = active
	_apply_wave_motion()

## A disabled tower stops its idle motion (the crossfire rotor stops spinning).
func _apply_wave_motion() -> void:
	if _visual != null and _visual.has_method("set_wave_motion"): _visual.set_wave_motion(_wave_motion and not is_disabled())

func has_gun_lines() -> bool:
	return _visual != null and _visual.has_method("gun_count") and _visual.gun_count() > 0

func gun_count() -> int: return _visual.gun_count()
func gun_position(gun: int) -> Vector3: return _visual.gun_position(gun)
func gun_direction(gun: int) -> Vector3: return _visual.gun_direction(gun)
func gun_ready_time(gun: int) -> float: return float(_gun_ready.get(gun,0.0))
func set_gun_ready_time(gun: int, time: float) -> void: _gun_ready[gun] = time
func present_gun_shot(gun: int, effects: Node) -> void: _visual.fire_gun(gun,effects)

func prepare_shot(target: Node3D) -> void:
	if _visual != null and _visual.has_method("prepare_target"): _visual.prepare_target(target)

func prepare_attack_visual(remaining: float) -> void:
	if _visual != null and _visual.has_method("wind_up"): _visual.wind_up(remaining,attack_interval)

func present_deployment() -> void:
	if _visual != null and _visual.has_method("deploy"): _visual.deploy()

## Query only: firing must never rotate the model or bypass smooth aiming.
func muzzle_position() -> Vector3:
	if _visual != null and _visual.has_method("muzzle_position"): return _visual.muzzle_position()
	if _muzzle != null:
		return _muzzle.global_position
	var origin := _aim_pivot if _aim_pivot != null else (_visual if _visual != null else self)
	return origin.to_global(definition.muzzle_offset if definition != null else TowerConstants.MUZZLE_OFFSET)

func present_shot(target: Node3D,effects: Node = null) -> void:
	if _visual == null: return
	if _visual.has_method("fire_event"): _visual.fire_event(target,effects,attack_interval)
	elif _visual.has_method("fire"): _visual.fire(target,effects)

func take_damage(amount: float) -> void:
	if is_queued_for_deletion() or health <= 0 or not is_finite(amount) or amount <= 0:
		return
	health = maxf(0.0, health-amount)
	if health == 0:
		died.emit(self)
		queue_free()

func _exit_tree() -> void:
	if definition != null and definition.changed.is_connected(_invalidate_attack_area):
		definition.changed.disconnect(_invalidate_attack_area)
