extends "res://scripts/levels/presentation/victory_confetti.gd"
## Reuse result-screen paper shapes; a taller, bounded 48-piece base burst.
const BURST_DURATION := 2.6
var _base: WeakRef
var _sound: AudioStreamPlayer

func _ready() -> void:
	super._ready()
	_sound = AudioStreamPlayer.new()
	_sound.stream = preload("res://assets/audio/ui/easter_egg.mp3")
	_sound.bus = &"Combat"
	_sound.volume_db = -8
	_sound.max_polyphony = 1
	add_child(_sound)

func burst_from_base(base: Node3D) -> void:
	if is_processing(): return
	_base = weakref(base)
	_started = true
	_elapsed = 0.0
	_last_usec = Time.get_ticks_usec()
	_particles.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	for side in [-1,1]:
		for i in 24:
			_particles.append({"side":side,"delay":rng.randf_range(0.04,0.18),
				"life":rng.randf_range(2.1,2.35),"velocity":Vector2(side*rng.randf_range(90,180),rng.randf_range(-360,-280)),
				"x":rng.randf_range(-5,5),"y":rng.randf_range(-8,8),"angle":rng.randf_range(-PI,PI),"spin":rng.randf_range(-4,4),
				"kind":i%4,"color":COLORS[i%COLORS.size()]})
	_sound.play()
	set_process(true)

func clear() -> void:
	_base = null
	_particles.clear()
	if is_instance_valid(_sound): _sound.stop()
	set_process(false)
	queue_redraw()

func _process(_delta: float) -> void:
	var base: Node3D = _base.get_ref() if _base != null else null
	if not is_instance_valid(base) or not base.is_inside_tree() or base.is_queued_for_deletion():
		clear()
		return
	var now := Time.get_ticks_usec()
	_elapsed += float(now-_last_usec)/1000000.0
	_last_usec = now
	if _elapsed >= BURST_DURATION: clear()
	else: queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED: _last_usec = Time.get_ticks_usec()

func particle_pose(particle: Dictionary) -> Dictionary:
	var age: float = _elapsed-particle.delay
	var base: Node3D = _base.get_ref() if _base != null else null
	var camera := get_viewport().get_camera_3d()
	if age < 0 or age >= particle.life or not is_instance_valid(base) or camera == null: return {}
	var source := base.to_global(Vector3(0,2.6,0))
	if camera.is_position_behind(source): return {}
	var origin := camera.unproject_position(source)+Vector2(particle.x,particle.y)*0.4
	var travel := (1.0-exp(-DRAG*age))/DRAG
	return {"position":origin+Vector2(particle.velocity.x*travel,particle.velocity.y*age+175.0*age*age),
		"rotation":particle.angle+particle.spin*travel,
		"alpha":0.82*smoothstep(0.0,0.035,age)*(1.0-smoothstep(1.6,particle.life,age)),
		"scale":1.0-0.12*age/particle.life}
