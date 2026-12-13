extends Node3D
## Instance-local friendly state. No enemy pathfinding and no navigation occupancy.
var manager: Node
var tower: DefenseTower
var settings: BarracksDeployment
var home := Vector2i.ZERO
var home_position := Vector3.ZERO
var health := 40.0
var dead := false
var respawn_timer := 0.0
var target: Node3D
var attack_timer := 0.0
var enemy_timer := 0.0
var pulse := 0.0
var flash := 0.0
var phase := 0.0
var model: Node3D
var landing_height := 0.0
var limbs: Array[Node3D] = []
var skin: MeshInstance3D
## Optional cloth hung from the shoulders: trails back while walking, flicks on a lunge.
var cape: Node3D
var _rest_yaw := 0.0
var _cape_angle := 0.0
var _cape_speed := 0.0
var _normal: Material
var _hit: StandardMaterial3D
var respawn_pulse := 0.0
var _max_health := 40.0
var ranged_timer := 0.0
var slot_index := 0
var temporary := false
var shield := 0.0
var shield_seconds := 0.0
static func post_offset(slot: int, facing: int) -> Vector2:
	if slot >= 2: return Vector2(BuildCard.rotate_cell(Vector2i.DOWN,facing))*0.18
	var right := Vector2(BuildCard.rotate_cell(Vector2i.RIGHT,facing))
	return right*(0.125 if slot == 1 else -0.125)

func initialize(owner_tower: DefenseTower, slot: int, owner_manager: Node, rally_cell := Vector2i.ZERO) -> void:
	slot_index = slot
	tower = owner_tower
	manager = owner_manager
	temporary = tower == null
	settings = preload("res://assets/data/towers/barracks.tres").deployment if temporary else tower.deployment
	health = settings.health
	_max_health = settings.health
	if not temporary: tower.stats_changed.connect(_refresh_stats)
	home = rally_cell if temporary else tower.garrison_cell()
	var facing := 0 if temporary else tower.rotation_steps
	var side := post_offset(slot,facing)
	home_position = manager.world(home)+manager.map.global_basis*Vector3(side.x*manager.map.cell_size.x,0,side.y*manager.map.cell_size.z)
	global_position = home_position
	rotation.y = -facing*PI/2
	# Rest facing: away from the barracks, looking out over the road it guards.
	if not temporary and is_instance_valid(tower):
		var out := home_position-tower.global_position
		if Vector2(out.x, out.z).length_squared() > 0.0001: rotation.y = atan2(-out.x, -out.z)
	_rest_yaw = rotation.y
	model = settings.unit_model.instantiate()
	add_child(model)
	for child in model.find_children("*","Node3D",true,false):
		if child.has_meta("gait_sign") or child.has_meta("arm_sign"): limbs.append(child)
		if child.has_meta("friendly_skin"): skin = child
		if child.has_meta("cape_sway"): cape = child
	if skin != null:
		_normal = skin.material_override
		_hit = SolidMaterials.opaque(Color("f7e8c6"))
	# The health bar is drawn by the enemy status overlay (same 2D bar as enemies).
	_bar_height = float(model.get_meta("bar_height", 0.8))
	add_to_group(&"friendly_status")
	_fill_ratio = -1.0
	_refresh_bar()
func release() -> void:
	if is_instance_valid(target) and target.engaged_by == self: target.engaged_by = null
	target = null
	attack_timer = 0
	enemy_timer = 0

func _refresh_stats() -> void:
	health = health/_max_health*settings.health
	_max_health = settings.health
	_refresh_bar()
func take_damage(amount: float) -> void:
	if dead: return
	var absorbed := minf(shield, amount)
	shield -= absorbed
	amount -= absorbed
	health = maxf(0,health-amount)
	_refresh_bar()
	flash = 0.15
	manager.effect(global_position,"hit")
	if health <= 0:
		dead = true
		shield = 0.0
		if temporary: hide()
		respawn_timer = settings.respawn_seconds
		release()
		manager.effect(global_position,"death")
func advance(delta: float) -> void:
	shield_seconds = maxf(0.0, shield_seconds-delta)
	if shield_seconds <= 0: shield = 0.0
	if not temporary and (not is_instance_valid(tower) or tower.is_queued_for_deletion()):
		release()
		queue_free()
		return
	if not temporary and tower.is_disabled():
		release()
		return
	if dead:
		if temporary: return
		respawn_timer = maxf(0,respawn_timer-delta)
		visible = respawn_timer > settings.respawn_seconds-0.2
		scale = Vector3.ONE*maxf(0.01,(respawn_timer-settings.respawn_seconds+0.2)/0.2)
		if respawn_timer == 0 and manager.road(home):
			dead = false
			health = settings.health
			_refresh_bar()
			global_position = home_position
			visible = true
			scale = Vector3.ONE
			respawn_pulse = 1
			manager.effect(global_position,"respawn")
			tower.present_deployment()
		return
	flash = maxf(0,flash-delta)
	if skin != null: skin.material_override = _hit if flash > 0 else _normal
	respawn_pulse = maxf(0,respawn_pulse-delta*3)
	scale = Vector3.ONE*(1+respawn_pulse*0.1)
	pulse = maxf(0,pulse-delta*5)
	ranged_timer = maxf(0,ranged_timer-delta)
	if is_instance_valid(target):
		if not target.can_be_targeted() or manager.distance(target.global_position,home_position) > settings.engage_radius or (is_instance_valid(target.engaged_by) and target.engaged_by != self): release()
	else: target = null
	if target == null:
		var candidates: Array[Node3D] = manager.combat._index.targets_near(home_position,settings.engage_radius)
		candidates.sort_custom(func(a,b): return a.enemy_id < b.enemy_id)
		var eligible: Array[Node3D] = []
		for enemy in candidates:
			if enemy.troop != null and (enemy.troop.has_tag(&"flying") or enemy.troop.has_tag(&"unblockable")): continue
			if is_instance_valid(enemy.engaged_by) or manager.path(home,manager.cell(enemy.global_position),home,settings.local_radius).is_empty(): continue
			eligible.append(enemy)
		var preferred: Node3D = null if temporary else manager.combat.enemy_abilities.preferred(tower,eligible)
		if preferred != null:
			target = preferred
		elif not eligible.is_empty(): target = eligible[0]
	var previous := global_position
	if target == null: manager.walk(self,home_position,delta)
	elif manager.distance(global_position,target.global_position) > settings.melee_distance:
		manager.walk(self,target.global_position,delta)
	else:
		if target.troop != null and target.troop.has_tag(&"crusher"):
			# Stomped on contact: the soldier dies before it can engage.
			release()
			take_damage(health)
			return
		if not is_instance_valid(target.engaged_by):
			target.engaged_by = self
			if BalanceTrace.enabled and not temporary: BalanceTrace.event("intercept",BalanceTrace.tower_id(tower),{"target":target.enemy_id,"slot":slot_index})
			attack_timer = settings.interval
			enemy_timer = target.melee_interval
		attack_timer -= delta
		if target.troop == null or not target.troop.lethal_stomp or (target.stun_remaining <= 0 and target.call_progress < 0.0):
			enemy_timer -= delta
		if BalanceTrace.enabled and not temporary: BalanceTrace.sample(tower,"interception_unit_seconds",delta)
		if attack_timer <= 0:
			attack_timer += settings.interval
			pulse = 1
			target.take_damage(settings.damage,"reinforcement" if temporary else (BalanceTrace.tower_id(tower) if BalanceTrace.enabled else "barracks"))
		if is_instance_valid(target) and target.can_be_targeted() and target.stun_remaining <= 0 and enemy_timer <= 0:
			enemy_timer += target.melee_interval
			manager.strike_guard(target,self)
	if not temporary and not dead and tower.has_relic(&"sharpshooter") and (not is_instance_valid(target) or target.engaged_by != self) and ranged_timer <= 0:
		var ranged: Array[Node3D] = manager.combat._index.targets_near(global_position,tower.relic_value(&"sharpshooter", &"range"))
		ranged.sort_custom(func(a,b): return a.enemy_id < b.enemy_id)
		var preferred: Node3D = manager.combat.enemy_abilities.preferred(tower,ranged)
		if preferred != null:
			ranged.erase(preferred)
			ranged.push_front(preferred)
		if not ranged.is_empty():
			var victim: Node3D = ranged[0]
			manager.combat.visuals.add_beam(global_position+Vector3.UP*0.5,victim.global_position+Vector3.UP*0.25,Color("ead5a2"),0.035,0.18)
			victim.take_damage(settings.damage,BalanceTrace.tower_id(tower) if BalanceTrace.enabled else "sharpshooter")
			ranged_timer = tower.relic_value(&"sharpshooter", &"interval")*settings.interval/tower.definition.deployment.interval
			pulse = 1.0
	var motion := global_position-previous
	if motion.length_squared() > 0.000001: look_at(global_position+Vector3(motion.x,0,motion.z))
	elif is_instance_valid(target):
		var direction := target.global_position-global_position
		if Vector2(direction.x,direction.z).length_squared() > 0.000001: look_at(global_position+Vector3(direction.x,0,direction.z))
	else:
		# Back at the post with nothing to fight: turn to face out again, instead of
		# keeping the last walking direction (which points at the barracks).
		rotation.y = lerp_angle(rotation.y, _rest_yaw, 1.0-exp(-6.0*delta))
	phase += manager.distance(global_position,previous)*13.0
	# Attack: a spear thrust (wind back, lunge, recover) with the shield raised.
	if pulse >= 1.0: _strike = 0.0
	elif _strike >= 0.0:
		_strike += delta
		if _strike >= STRIKE_SECONDS: _strike = -1.0
	var thrust := _thrust_pose(_strike/STRIKE_SECONDS) if _strike >= 0.0 else Vector3.ZERO
	for limb in limbs:
		limb.rotation.x = sin(phase)*0.48*float(limb.get_meta("gait_sign",limb.get_meta("arm_sign",0.0))) if motion.length_squared() > 0.000001 else 0.0
		if limb.has_meta("arm_sign"): limb.rotation.x += thrust.x if float(limb.get_meta("arm_sign")) < 0.0 else thrust.y
	model.position = Vector3(0,absf(sin(phase))*0.012, thrust.z)
	model.position.y += landing_height
	if cape != null:
		# A damped spring toward a target lean: back while moving (negative tips the hem
		# backward), trailing behind the body as it lunges, and a faint idle drift.
		var moving := motion.length_squared() > 0.000001
		var goal := (-0.32+sin(phase*2.0)*0.06 if moving else sin(Time.get_ticks_msec()*0.0021+slot_index)*0.03)+thrust.z*2.2
		_cape_speed += ((goal-_cape_angle)*90.0-_cape_speed*12.0)*delta
		_cape_angle = clampf(_cape_angle+_cape_speed*delta, -0.7, 0.35)
		cape.rotation.x = _cape_angle
	_refresh_bar()
const STRIKE_SECONDS := 0.42
var _strike := -1.0

## (weapon arm angle, shield arm angle, body forward offset) at strike progress t.
## Negative arm angles tip the held weapon forward; -Z is forward for the model.
static func _thrust_pose(t: float) -> Vector3:
	var shield := -0.55*sin(PI*clampf(t, 0.0, 1.0))
	if t < 0.3:
		var w := t/0.3
		return Vector3(0.45*w, shield, 0.03*w)
	if t < 0.5:
		var k := ease((t-0.3)/0.2, 0.4)
		return Vector3(lerpf(0.45, -1.15, k), shield, lerpf(0.03, -0.14, k))
	var r := ease((t-0.5)/0.5, 2.0)
	return Vector3(lerpf(-1.15, 0.0, r), shield, lerpf(-0.14, 0.0, r))

var _fill_ratio := -1.0
var _bar_height := 0.8

func health_ratio() -> float:
	return clampf(health/settings.health, 0.0, 1.0) if settings != null and settings.health > 0.0 else 0.0

## World point the overlay projects; the bar sits just above it on screen.
func bar_anchor() -> Vector3:
	return to_global(Vector3(0.0, _bar_height, 0.0))

## Wakes the shared status overlay when the health ratio changes.
func _refresh_bar() -> void:
	if settings == null: return
	var ratio := health_ratio()
	if is_equal_approx(ratio, _fill_ratio): return
	_fill_ratio = ratio
	if is_inside_tree(): get_tree().call_group(&"enemy_status_overlay", &"wake")

func _exit_tree() -> void: release()
