@tool
extends "res://scripts/enemies/rendering/miniature_enemy.gd"

const Dust := preload("res://scenes/enemies/stomp_dust.tscn")
const CONTACT := 1.0
@onready var stomp: AnimationPlayer = $Stomp
var _recovery := -1.0
var _attacking := false
var _calling := false

func _ready() -> void:
	super()
	stomp.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func advance_motion(delta: float, blend: float) -> void:
	super(delta,blend)
	if _recovery >= 0.0:
		_recovery += delta

func play_roar() -> void:
	$Stomp/Roar.play()

func update_melee_pose(progress: float, call_progress := -1.0) -> void:
	if call_progress >= 0.0:
		if not _calling:
			$Arrival.stop(true)
			_recovery = -1.0
			_attacking = false
			stomp.play(&"call")
			_calling = true
		stomp.seek(call_progress*stomp.get_animation(&"call").length, true)
		return
	if _calling:
		stomp.seek(0.0, true)
		stomp.stop(true)
		_calling = false
	# Walk motion updates the same rig first. Sample the authored pose last,
	# using the simulation's interception timer rather than a second windup.
	if _recovery >= 0.0:
		var end := stomp.get_animation(&"stomp").length
		stomp.seek(minf(_recovery,end),true)
		if _recovery >= end:
			_recovery = -1.0
			stomp.stop(true)
	elif progress > 0.0:
		if not _attacking:
			stomp.play(&"stomp")
			_attacking = true
		stomp.seek(progress*CONTACT,true)
	elif _attacking:
		stomp.seek(0.0,true)
		stomp.stop(true)
		_attacking = false

func play_stomp_impact() -> void:
	_attacking = false
	_recovery = CONTACT
	stomp.play(&"stomp")
	stomp.seek(CONTACT,true)
	var dust := Dust.instantiate() as CPUParticles3D
	get_parent().add_child(dust)
	dust.global_transform = global_transform.translated_local(Vector3(0,0.035,-0.42))
	dust.speed_scale = CombatClock.speed(self)
	dust.finished.connect(dust.queue_free)
	dust.restart()
	dust.emitting = true
