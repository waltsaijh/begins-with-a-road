extends Node3D
## Immutable route snapshot, health and temporary movement effects; no render state.
signal landed(point: Vector3)
signal stomped
signal roared
signal healed
var call_progress := -1.0
const DESCENT_SECONDS := 0.7
var _descent_remaining := 0.0
signal arrived(enemy: Node3D)
signal died(enemy: Node3D)
signal damaged(enemy: Node3D, amount: float)
var troop: Troop
var max_health := EnemyConstants.MAX_HEALTH
var health := EnemyConstants.MAX_HEALTH
var max_shield := 0.0
var shield := 0.0
## Negative hides the optional skill bar; 0..1 shows its progress.
var skill_progress := -1.0
## Insertion order is display order. Each effect type owns a single icon.
var effect_icons: Dictionary[StringName, Texture2D] = {}
@export_range(0.1, 20.0, 0.1, "or_greater") var move_speed := EnemyConstants.MOVE_SPEED
var move_direction := Vector3.FORWARD
var travelled_distance := 0.0
var enemy_id := -1
## Spawned rats remain real combat targets, but cannot generate infinite gold.
var kill_gold := 1
var summoner_id := -1
var summon_hop_remaining := 0.0
var summon_hop_origin := Vector3.ZERO
var throw_duration := 0.0
var throw_height := 0.0
var throw_swerve := Vector3.ZERO
const SUMMON_HOP_SECONDS := 0.32
var route: Dictionary = {}
var waypoints := PackedVector3Array()
var _next := 1
var _finished := false
var _slow_multiplier := 1.0
var _slow_remaining := 0.0
var stun_remaining := 0.0

func stun(seconds: float) -> void:
	stun_remaining = maxf(stun_remaining, seconds)
	set_effect_icon(&"stun", preload("res://assets/sprites/effects/disabled.svg"))
var _haste_bonus := 0.0
var _haste_remaining := 0.0
var _haste_effects: Dictionary[StringName, Dictionary] = {}
var _frost: Array[Dictionary] = []
## A friendly can pause this immutable trip; it never replaces route/waypoints.
var engaged_by: Node3D
var melee_damage := 0.0
var melee_interval := 1.0
## Per-enemy copies from Troop.combat_snapshot(); each owns its own state.
var abilities: Array[EnemyAbility] = []
var damage_reduction := 0.0
var base_damage := 1
var ability_visual: Node3D
## Display only: hit nudge and healing tint, faded by the enemy renderer.
var hit_flash := 0.0
var heal_flash := 0.0
var _snapshot_ready := false

## Spawn hands over the wave-start snapshot; follow() falls back to the troop.
func apply_snapshot(snapshot: Dictionary) -> void:
	damage_reduction = float(snapshot.get("damage_reduction",0.0))
	base_damage = int(snapshot.get("base_damage",1))
	abilities.assign(snapshot.get("abilities",[]))
	_snapshot_ready = true

## This enemy's ability of one type, or null.
func ability(type: Script) -> EnemyAbility:
	for entry in abilities:
		if entry.get_script() == type: return entry
	return null

func is_casting() -> bool:
	for entry in abilities:
		if entry.is_casting(): return true
	return false

func can_be_targeted() -> bool:
	return not _finished and not is_queued_for_deletion() and health > 0

func add_shield(amount: float) -> void:
	if can_be_targeted() and is_finite(amount) and amount > 0:
		shield += amount
		max_shield = maxf(max_shield, shield)

func take_damage(amount: float, source := "unattributed") -> void:
	if not can_be_targeted() or not is_finite(amount) or amount <= 0:
		return
	amount *= 1.0-damage_reduction
	if _guard_remaining > 0.0: amount *= 1.0-_guard_reduction
	var absorbed := minf(maxf(0.0, shield), amount)
	shield = maxf(0.0, shield-absorbed)
	var applied := minf(health, amount-absorbed)
	health -= applied
	if BalanceTrace.enabled: BalanceTrace.event("damage",str(enemy_id),{"amount":absorbed+applied,"hp":applied,"shield":absorbed,"overkill":maxf(0,amount-absorbed-applied),"remaining":health+shield,"source":source})
	if health <= 0:
		if is_instance_valid(engaged_by): engaged_by.release()
		_finished = true
		set_process(false)
		died.emit(self)
		queue_free()
	# Re-trigger only once the last flash has mostly faded, so rapid fire pulses.
	if absorbed+applied > 0 and hit_flash < 0.35: hit_flash = 1.0
	damaged.emit(self, absorbed+applied)

## overheal: how far above max_health this heal may lift health.
func heal(amount: float, overheal := 0.0) -> float:
	if not can_be_targeted() or not is_finite(amount) or amount <= 0: return 0.0
	var gained := maxf(0.0, minf(amount,max_health+maxf(0.0, overheal)-health))
	health += gained
	if gained > 0:
		heal_flash = 1.0
		healed.emit()
	if BalanceTrace.enabled and gained > 0: BalanceTrace.event("heal",str(enemy_id),{"amount":gained,"remaining":health+shield})
	return gained

func set_effect_icon(id: StringName, icon: Texture2D) -> void:
	if icon == null:
		effect_icons.erase(id)
	else:
		effect_icons[id] = icon

func apply_slow(multiplier: float, duration: float, icon: Texture2D = null) -> void:
	if not can_be_targeted() or not is_finite(multiplier) or not is_finite(duration) or multiplier <= 0 or multiplier > 1 or duration <= 0:
		return
	# Merge strength and remaining lifetime independently; neither stacks.
	if _slow_remaining <= 0 or multiplier < _slow_multiplier:
		set_effect_icon(&"slow", icon)
	elif multiplier == _slow_multiplier and icon != null:
		set_effect_icon(&"slow", icon)
	_slow_multiplier = minf(_slow_multiplier, multiplier)
	_slow_remaining = maxf(_slow_remaining, duration)
	if BalanceTrace.enabled: BalanceTrace.event("debuff",str(enemy_id),{"kind":"slow","multiplier":_slow_multiplier,"seconds":_slow_remaining})

## Strongest active speed-up wins. Trail refreshes cannot prolong a horn pulse.
func apply_haste(bonus: float, duration: float, icon: Texture2D = null, source: StringName = &"trail") -> void:
	if not can_be_targeted() or not is_finite(bonus) or not is_finite(duration) or bonus <= 0 or duration <= 0:
		return
	if not _haste_effects.has(source): _haste_effects[source] = {"bonus":0.0, "remaining":0.0, "icon":icon}
	var effect: Dictionary = _haste_effects[source]
	if bonus >= float(effect.bonus): effect.icon = icon
	effect.bonus = maxf(effect.bonus, bonus)
	effect.remaining = maxf(effect.remaining, duration)
	_refresh_haste()

func _refresh_haste() -> void:
	_haste_bonus = 0.0
	_haste_remaining = 0.0
	var icon: Texture2D
	for effect: Dictionary in _haste_effects.values():
		if float(effect.bonus) >= _haste_bonus:
			_haste_bonus = effect.bonus
			_haste_remaining = effect.remaining
			icon = effect.icon
	set_effect_icon(&"haste", icon)

## Temporary extra damage reduction from a shielded guardian (strongest wins).
var _guard_reduction := 0.0
var _guard_remaining := 0.0
const GUARD_ICON: Texture2D = preload("res://assets/sprites/effects/guarded.svg")

func apply_guard(reduction: float, duration: float) -> void:
	if not can_be_targeted() or not is_finite(reduction) or not is_finite(duration) or reduction <= 0 or duration <= 0: return
	_guard_reduction = maxf(_guard_reduction if _guard_remaining > 0.0 else 0.0, clampf(reduction, 0.0, 0.95))
	_guard_remaining = maxf(_guard_remaining, duration)
	set_effect_icon(&"guard", GUARD_ICON)

func _speed_factor(delta: float) -> float:
	if _guard_remaining > 0.0:
		_guard_remaining = maxf(0.0, _guard_remaining-delta)
		if _guard_remaining <= 0.0:
			_guard_reduction = 0.0
			set_effect_icon(&"guard", null)
	var factor := _slow_multiplier*(1.0+_haste_bonus)
	if not _haste_effects.is_empty():
		for source: StringName in _haste_effects.keys():
			_haste_effects[source].remaining -= delta
			if _haste_effects[source].remaining <= 0.0: _haste_effects.erase(source)
		_refresh_haste()
	var intensity := 0.0
	var cap := 0.0
	for i in range(_frost.size()-1,-1,-1):
		intensity += float(_frost[i].strength)
		cap = maxf(cap, float(_frost[i].cap))
		_frost[i].remaining -= delta
		if _frost[i].remaining <= 0: _frost.remove_at(i)
	if cap > 0: factor *= 1.0-cap*(1.0-exp(-intensity/cap))
	if _frost.is_empty(): set_effect_icon(&"frost",null)
	_slow_remaining = maxf(0.0, _slow_remaining-delta)
	if _slow_remaining <= 0:
		_slow_multiplier = 1.0
		set_effect_icon(&"slow", null)
	return factor

func apply_frost(strength: float, duration: float, cap: float) -> void:
	if not can_be_targeted() or not is_finite(strength) or not is_finite(duration) or strength <= 0 or duration <= 0 or not is_finite(cap) or cap <= 0 or cap >= 1: return
	_frost.append({"strength":strength,"remaining":duration,"cap":cap})
	if BalanceTrace.enabled: BalanceTrace.event("debuff",str(enemy_id),{"kind":"frost","strength":strength,"seconds":duration})
	set_effect_icon(&"frost",preload("res://assets/sprites/effects/slowness.png"))

func knock_back(distance: float) -> void:
	if not can_be_targeted() or not is_finite(distance) or distance <= 0 or waypoints.size() < 2: return
	if is_instance_valid(engaged_by): engaged_by.release()
	var remaining := distance
	# Rewind the existing polyline cursor, including corners. Never mutate its data.
	while remaining > 0 and _next > 0:
		var previous := waypoints[_next-1]
		var offset := previous-global_position
		var length := offset.length()
		var step := minf(length,remaining)
		if length > 0.000001: global_position += offset*(step/length)
		travelled_distance = maxf(0,travelled_distance-step)
		remaining -= step
		if step < length or _next == 1: break
		_next -= 1
	if _next < waypoints.size(): move_direction = (waypoints[_next]-global_position).normalized()

func follow(id: int, selected_route: Dictionary, points: PackedVector3Array, shared_snapshot := false) -> void:
	if is_instance_valid(engaged_by): engaged_by.release()
	melee_damage = troop.melee_damage if troop != null else 0.0
	melee_interval = troop.melee_interval if troop != null else 1.0
	if not _snapshot_ready and troop != null: apply_snapshot(troop.combat_snapshot())
	enemy_id = id
	route = selected_route
	# Spawn scheduling owns immutable packed snapshots; external callers keep
	# the defensive copy. Movement reads waypoints and changes only _next.
	waypoints = points if shared_snapshot else points.duplicate()
	_next = 1
	_finished = false
	summon_hop_remaining = 0.0
	throw_duration = 0.0
	travelled_distance = 0.0
	_slow_multiplier = 1.0
	_slow_remaining = 0.0
	_haste_bonus = 0.0
	_haste_remaining = 0.0
	_haste_effects.clear()
	_frost.clear()
	effect_icons.clear()
	skill_progress = -1.0
	for entry in abilities:
		entry.enemy = self
		entry.start()
	if not waypoints.is_empty():
		global_position = waypoints[0]
	set_process(not waypoints.is_empty())
	if waypoints.size() > 1:
		move_direction = (waypoints[1]-waypoints[0]).normalized()

func begin_descent() -> void:
	_descent_remaining = DESCENT_SECONDS
	global_position = waypoints[0]+Vector3.UP*4.5

func begin_summon_hop(origin: Vector3) -> void:
	summon_hop_origin = origin
	summon_hop_remaining = SUMMON_HOP_SECONDS

## Rendering only: logic remains on the committed road, with feet planted during exit.
func summon_display_offset() -> Vector3:
	if summon_hop_remaining <= 0.0: return Vector3.ZERO
	if throw_duration > 0.0:
		var progress := 1.0 - summon_hop_remaining / throw_duration
		return (summon_hop_origin-global_position)*(1.0-progress) + (throw_swerve+Vector3.UP*throw_height)*4.0*progress*(1.0-progress)
	var t := 1.0-summon_hop_remaining/SUMMON_HOP_SECONDS
	return (summon_hop_origin-global_position)*(1.0-t)+Vector3.UP*(0.22*4.0*t*(1.0-t))

func _process(delta: float) -> void:
	delta *= CombatClock.speed(self)
	if _finished or waypoints.is_empty():
		return
	var effect_delta := delta
	if summon_hop_remaining > 0.0:
		var step := minf(delta, summon_hop_remaining)
		summon_hop_remaining -= step
		delta -= step
	if _descent_remaining > 0.0:
		var step := minf(delta,_descent_remaining)
		_descent_remaining -= step
		delta -= step
		var t := 1.0-_descent_remaining/DESCENT_SECONDS
		global_position = waypoints[0]+Vector3.UP*4.5*(1.0-t*t)
		if _descent_remaining > 0.0: return
		landed.emit(global_position)
	# Spend leftover distance on the next segment, preserving speed at corners
	# and even when one slow frame crosses several tiles.
	var hold := stun_remaining
	for entry in abilities:
		hold = maxf(hold, entry.movement_hold_remaining())
	var remaining := maxf(0.0, delta-hold)*move_speed*_speed_factor(maxf(0.0, effect_delta))
	if is_instance_valid(engaged_by):
		move_direction = (engaged_by.global_position-global_position).normalized()
		return
	var travelled := 0.0
	while _next < waypoints.size():
		var offset := waypoints[_next]-global_position
		var distance := offset.length()
		if distance > 0.000001:
			move_direction = offset/distance
		if distance > remaining:
			global_position += offset*(remaining/distance)
			travelled_distance += travelled+remaining
			return
		global_position = waypoints[_next]
		remaining -= distance
		travelled += distance
		_next += 1
	_finished = true
	travelled_distance += travelled
	set_process(false)
	arrived.emit(self)
	queue_free()
