extends CardButton
## Keep layout, focus and pointer hits on the stationary button.
@onready var face: Panel = $Face
var _motion: Tween
var _locked := false
var _held := false

func _ready() -> void:
	face.resized.connect(_center_pivot)
	_center_pivot()
	mouse_entered.connect(func():
		if not disabled: GameAudio.play_effect(&"card_hover"))
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		event.connect(_update_pose)
	button_down.connect(_set_held.bind(true))
	button_up.connect(_set_held.bind(false))

func _set_held(value: bool) -> void:
	_held = value
	_update_pose()

func _center_pivot() -> void:
	face.pivot_offset = face.size*0.5

func _begin_motion() -> Tween:
	if _motion: _motion.kill()
	_motion = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	return _motion

func _update_pose() -> void:
	if _locked: return
	var raised := is_hovered() or has_focus()
	var pressed_inside := _held and raised
	face.add_theme_stylebox_override("panel",get_theme_stylebox("pressed" if pressed_inside else ("hover" if raised else "normal")))
	z_index = int(raised)
	var target := 0.98 if pressed_inside else (1.035 if raised else 1.0)
	var motion := _begin_motion().set_parallel().set_ease(Tween.EASE_OUT)
	motion.set_trans(Tween.TRANS_QUAD if pressed_inside else Tween.TRANS_BACK)
	var duration := 0.07 if pressed_inside else 0.17
	motion.tween_property(face,"scale",Vector2.ONE*target,duration)
	motion.tween_property(face,"position:y",-4.0 if raised else 0.0,duration)

func finish_selection(chosen: bool) -> Tween:
	_locked = true
	disabled = true
	z_index = int(chosen)
	var motion := _begin_motion().set_ease(Tween.EASE_OUT)
	face.add_theme_stylebox_override("panel",get_theme_stylebox("pressed" if chosen else "disabled"))
	if chosen:
		motion.tween_property(face,"scale",Vector2.ONE*0.97,0.045)
		motion.tween_property(face,"scale",Vector2.ONE*1.055,0.13).set_trans(Tween.TRANS_BACK)
		motion.tween_property(face,"scale",Vector2.ONE*1.025,0.075).set_trans(Tween.TRANS_SINE)
	else:
		motion.set_parallel()
		motion.tween_property(face,"scale",Vector2.ONE*0.975,0.15)
		motion.tween_property(face,"modulate:a",0.35,0.15)
	return motion
