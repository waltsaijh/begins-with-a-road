class_name BaseRelics
extends Node3D
## Run-time effects of the base relics (RelicDefinition.base_relic), owned by the
## formal LevelSession. Integrity stays in LevelSession; this node only decides
## the maximum, reacts to leaks / held waves and drives the one-shot focus beam.
##   shockbase:  max integrity −max_health_penalty; every leak releases a
##               crossfire-style shockwave (damage to all enemies within radius).
##   rebuild:    +heal integrity after each wave that ends without defeat.
##   focus_beam: while enemies are alive, clicking the base fires a beam for
##               `duration` seconds of game time, `ticks` hits of `damage` on the
##               enemy nearest the base. The beam is a line from the base to an
##               end point: when the target dies the end point slides to the next
##               nearest enemy over SLEW_TICKS ticks, which deal no damage.
##               Usable once per run (RunRelics.spend), then the relic is inert.
const BEAM_COLOR := Color(0.68, 0.92, 1.0, 0.92)
const BEAM_WIDTH := 0.5
## Click tolerance around the base, in cells (world-scale independent).
const PICK_RADIUS := 0.85
## Ticks (of the beam's 60) spent sliding the end point to a new target; no damage.
const SLEW_TICKS := 6
## While the beam fires the base crystal turns white regardless of light or
## shadow: same opaque vertex-colour+emission material, only values change
## (white albedo + white emission saturates every lit/shadowed pixel).
const GLOW_EMISSION_ENERGY := 1.2
const GLOW_IN_SECONDS := 0.08
const GLOW_OUT_SECONDS := 0.3
var session: Node
var relics: RunRelics
var wave: Node
var combat: Node
var map: GridMap
var goal: Node3D
var beam_ticks_left := 0
var beam_target: Node3D
var _tick_clock := 0.0
## Slide state: end point moves from _slew_from to the target over SLEW_TICKS.
var slew_ticks_left := 0
var _slew_from := Vector3.ZERO
## Last end point (world), kept so a slide starts where a dead target stood.
var beam_end := Vector3.ZERO
var _has_end := false
var _hint: Label3D
## 0..1 crystal whiteness; the override exists only while above zero.
var glow := 0.0
var _crystals: Array[MeshInstance3D] = []
var _crystal_base: StandardMaterial3D
var _glow_material: StandardMaterial3D

func setup(level_session: Node) -> void:
	session = level_session
	var towers: Node = session.get_node("TowerMap")
	relics = towers.relics
	combat = towers.combat
	wave = session.get_node("EnemyWave")
	map = session.get_node("TileMap")
	goal = session.get_node_or_null("Goal")
	relics.acquired.connect(_on_acquired)
	_hint = Label3D.new()
	_hint.name = "FocusBeamHint"
	_hint.font = preload("res://assets/fonts/NotoSansTC-Light.ttf")
	# Same Label3D style as the card preview's upgrade label (world-sized, billboard).
	_hint.font_size = 46
	_hint.pixel_size = 0.011
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	_hint.modulate = Color(0.86, 0.96, 1.0)
	_hint.outline_modulate = Color(0.13, 0.32, 0.44)
	_hint.outline_size = 6
	_hint.visible = false
	add_child(_hint)
	_find_crystals()

## Crystal parts of the goal model: the meshes using its emissive cyan material.
func _find_crystals() -> void:
	if goal == null: return
	for node in goal.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		var material := mesh.surface_get_material(0) as StandardMaterial3D if mesh != null and mesh.get_surface_count() > 0 else null
		if material == null or not material.emission_enabled or mesh is ArrayMesh: continue
		if _crystal_base == null: _crystal_base = material
		if material == _crystal_base: _crystals.append(node)
	if _crystal_base != null:
		_glow_material = _crystal_base.duplicate()

func _apply_glow() -> void:
	if _glow_material == null: return
	var base := _crystal_base
	_glow_material.albedo_color = base.albedo_color.lerp(Color.WHITE, glow)
	_glow_material.emission = base.emission.lerp(Color.WHITE, glow)
	_glow_material.emission_energy_multiplier = lerpf(base.emission_energy_multiplier, GLOW_EMISSION_ENERGY, glow)
	for crystal in _crystals:
		crystal.material_override = _glow_material if glow > 0.0 else null

func _relic(id: StringName) -> RelicDefinition:
	return relics.catalog.find(id) if relics.held.has(id) else null

## Maximum integrity after shockbase penalties; at least 1 when the level has one.
func max_health() -> int:
	var base: int = session.level.base_health
	if base <= 0: return base
	var shock := _relic(&"shockbase")
	if shock == null: return base
	return maxi(1, base-int(shock.parameters.get("max_health_penalty", 0))*relics.stacks(&"shockbase"))

func _on_acquired(relic: RelicDefinition) -> void:
	if relic.id == &"shockbase" and session.level.base_health > 0:
		session.base_health = mini(session.base_health, max_health())
		session.run_status.refresh()

## Called by LevelSession for every leak (before defeat is decided).
func on_enemy_leaked(enemy: Node3D) -> void:
	var shock := _relic(&"shockbase")
	if shock == null or goal == null: return
	var radius := float(shock.parameters.get("radius", 4.0))
	var tile := map.cell_size.x*map.global_basis.x.length()
	combat.visuals.restored_bursts.mortar_impact(goal.global_position, radius*tile, false)
	var centre := map.to_local(goal.global_position)
	for victim: Node3D in wave.living_enemies():
		if victim == enemy or not victim.can_be_targeted(): continue
		var offset := (map.to_local(victim.global_position)-centre)/map.cell_size
		if Vector2(offset.x, offset.z).length_squared() <= radius*radius:
			victim.take_damage(float(shock.parameters.get("damage", 0.0)), "relic_shockbase")

## Called by LevelSession when a wave ends and the run continues.
func on_wave_held() -> void:
	var rebuild := _relic(&"rebuild")
	if rebuild == null or session.level.base_health <= 0: return
	var heal := int(rebuild.parameters.get("heal", 0))*relics.stacks(&"rebuild")
	session.base_health = mini(max_health(), session.base_health+heal)
	session.run_status.refresh()

func beam_ready() -> bool:
	return goal != null and relics.held.has(&"focus_beam") and not relics.spent.has(&"focus_beam") \
		and beam_ticks_left == 0 and not session.finished and wave.alive > 0 and not get_tree().paused

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	if event.button_mask & (MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE): return
	if not beam_ready() or not hits_base(event.position): return
	fire_beam()
	get_viewport().set_input_as_handled()

## Mouse ray against the base's surface plane, within PICK_RADIUS cells.
func hits_base(screen: Vector2) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or goal == null: return false
	var plane := Plane(map.global_basis.y.normalized(), goal.global_position)
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit == null: return false
	var offset := (map.to_local(hit)-map.to_local(goal.global_position))/map.cell_size
	return Vector2(offset.x, offset.z).length() <= PICK_RADIUS

func fire_beam() -> bool:
	if not beam_ready() or not relics.spend(&"focus_beam"): return false
	beam_ticks_left = int(_relic(&"focus_beam").parameters.get("ticks", 60))
	_tick_clock = 0.0
	beam_target = null
	slew_ticks_left = 0
	_has_end = false
	return true

func _process(delta: float) -> void:
	delta *= CombatClock.speed(self)
	if session == null: return
	_hint.visible = beam_ready()
	if _hint.visible:
		_hint.text = tr("relic.focus_beam.ready")
		_hint.global_position = goal.global_position+map.global_basis.y.normalized()*1.25
	var target_glow := 1.0 if beam_ticks_left > 0 else 0.0
	if glow != target_glow:
		var rate := 1.0/(GLOW_IN_SECONDS if target_glow > glow else GLOW_OUT_SECONDS)
		glow = move_toward(glow, target_glow, maxf(0.0, delta)*rate)
		_apply_glow()
	if beam_ticks_left <= 0: return
	var beam := _relic(&"focus_beam")
	if beam == null:
		beam_ticks_left = 0
		return
	var interval := float(beam.parameters.get("duration", 1.0))/maxf(1.0, float(beam.parameters.get("ticks", 60)))
	_tick_clock += maxf(0.0, delta)
	while _tick_clock >= interval and beam_ticks_left > 0:
		_tick_clock -= interval
		beam_ticks_left -= 1
		_tick(float(beam.parameters.get("damage", 0.0)))
	if _target_valid():
		beam_end = end_point(_tick_clock/interval)
		var start := goal.global_position+map.global_basis.y.normalized()*0.9
		combat.visuals.add_beam(start, beam_end, BEAM_COLOR, BEAM_WIDTH, maxf(0.12, delta*3.0))

func _target_valid() -> bool:
	return is_instance_valid(beam_target) and beam_target.can_be_targeted()

func _aim_point(enemy: Node3D) -> Vector3:
	return enemy.global_position+map.global_basis*Vector3(0, 0.3, 0)

## Current end point; `fraction` is the progress into the next tick.
func end_point(fraction := 0.0) -> Vector3:
	var aim := _aim_point(beam_target)
	if slew_ticks_left <= 0: return aim
	var progress := clampf((SLEW_TICKS-slew_ticks_left+fraction)/float(SLEW_TICKS), 0.0, 1.0)
	return _slew_from.lerp(aim, progress)

## One tick. A fallen target is replaced by the enemy nearest the base; the end
## point then slides there and the sliding ticks deal no damage.
func _tick(damage: float) -> void:
	if not _target_valid():
		var next := nearest_enemy()
		if next == null:
			beam_target = null
			return
		if _has_end:
			_slew_from = beam_end
			slew_ticks_left = SLEW_TICKS
		beam_target = next
	if slew_ticks_left > 0:
		slew_ticks_left -= 1
		beam_end = end_point()
		return
	beam_end = _aim_point(beam_target)
	_has_end = true
	beam_target.take_damage(damage, "relic_focus_beam")

func nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	var centre := goal.global_position
	for enemy: Node3D in wave.living_enemies():
		if not enemy.can_be_targeted(): continue
		var distance := enemy.global_position.distance_squared_to(centre)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best
