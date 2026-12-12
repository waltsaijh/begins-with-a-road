extends CardButton
## Keep layout, focus and pointer hits on the stationary button.
@onready var face: Control = $Face
@onready var cloth: Control = $Face/Cloth
const EDGE := 7.0
const TOP := 9.0
const TIP := 6.0
const BODY_RATIO := 0.78
var _state: StringName = &"normal"
var _reveal: Tween
var _progress := 1.0
var _motion: Tween
var _locked := false
var _held := false

func _ready() -> void:
	cloth.draw.connect(_draw_banner)
	resized.connect(_resize_banner)
	_resize_banner()
	mouse_entered.connect(func():
		if not disabled: GameAudio.play_effect(&"card_hover"))
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		event.connect(_update_pose)
	button_down.connect(_set_held.bind(true))
	button_up.connect(_set_held.bind(false))

func _set_held(value: bool) -> void:
	_held = value
	_update_pose()

func unfurl(delay: float) -> void:
	disabled = true
	mouse_filter = MOUSE_FILTER_IGNORE
	face.clip_contents = true
	_show_fraction(0.0)
	_reveal = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_reveal.tween_interval(delay)
	_reveal.tween_method(_show_fraction,0.0,1.0,0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_reveal.tween_callback(_open_banner)

func _open_banner() -> void:
	_show_fraction(1.0)
	face.clip_contents = false
	disabled = _locked
	mouse_filter = MOUSE_FILTER_STOP

func _show_fraction(value: float) -> void:
	_progress = value
	face.visible = value > 0
	face.offset_bottom = size.y*value

func _resize_banner() -> void:
	cloth.size = size
	face.pivot_offset = size*0.5
	_show_fraction(_progress)
	cloth.queue_redraw()

func shoulder_y(height: float) -> float:
	return TOP + (height-TOP-TIP)*BODY_RATIO

func _outline() -> PackedVector2Array:
	var right := size.x-EDGE
	var shoulder := shoulder_y(size.y)
	return PackedVector2Array([Vector2(EDGE,TOP),Vector2(right,TOP),Vector2(right,shoulder),
		Vector2(size.x/2,size.y-TIP),Vector2(EDGE,shoulder)])

func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point,_outline())

func _draw_banner() -> void:
	var style := get_theme_stylebox(_state) as StyleBoxFlat
	var ink := style.border_color
	var outline := _outline()
	var tip := outline[3]
	var rod := Color("745538")
	var gold := Color("e3bf78")
	cloth.draw_set_transform(Vector2(1,4))
	cloth.draw_colored_polygon(outline,Color(0.04,0.09,0.1,0.24))
	cloth.draw_set_transform(Vector2.ZERO)
	cloth.draw_colored_polygon(outline,style.bg_color)
	# A woven hem follows the point, with a small lozenge above it.
	cloth.draw_colored_polygon(PackedVector2Array([outline[4],outline[2],tip]),Color(ink,0.10))
	cloth.draw_polyline(PackedVector2Array([outline[1],outline[2],tip,outline[4],outline[0]]),ink,3.0,true)
	var inset := PackedVector2Array([outline[0]+Vector2(6,0),outline[4]+Vector2(6,-3),
		tip-Vector2(0,10),outline[2]+Vector2(-6,-3),outline[1]-Vector2(6,0)])
	cloth.draw_polyline(inset,Color(ink,0.78),1.5,true)
	var jewel := tip.lerp(outline[2].lerp(outline[4],0.5),0.55)
	cloth.draw_colored_polygon(PackedVector2Array([jewel+Vector2(0,-13),jewel+Vector2(8,0),
		jewel+Vector2(0,13),jewel+Vector2(-8,0)]),ink)
	cloth.draw_circle(jewel,3,gold,true,-1,true)
	var a := Vector2(5,TOP)
	var b := Vector2(size.x-5,TOP)
	cloth.draw_line(a,b,rod,8)
	cloth.draw_line(a-Vector2(0,2),b-Vector2(0,2),gold,2)
	for end in [a,b]:
		cloth.draw_circle(end,5,rod,true,-1,true)
		cloth.draw_circle(end,3.5,gold,true,-1,true)

func _begin_motion() -> Tween:
	if _motion: _motion.kill()
	_motion = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	return _motion

func _update_pose() -> void:
	if _locked or disabled: return
	var raised := is_hovered() or has_focus()
	var pressed_inside := _held and raised
	_state = &"pressed" if pressed_inside else (&"hover" if raised else &"normal")
	cloth.queue_redraw()
	z_index = int(raised)
	var target := 0.98 if pressed_inside else (1.035 if raised else 1.0)
	var motion := _begin_motion().set_parallel().set_ease(Tween.EASE_OUT)
	motion.set_trans(Tween.TRANS_QUAD if pressed_inside else Tween.TRANS_BACK)
	var duration := 0.07 if pressed_inside else 0.17
	motion.tween_property(face,"scale",Vector2.ONE*target,duration)
	motion.tween_property(face,"position:y",-4.0 if raised else 0.0,duration)

func finish_selection(chosen: bool) -> Tween:
	_locked = true
	if _reveal: _reveal.kill()
	_open_banner()
	z_index = int(chosen)
	var motion := _begin_motion().set_ease(Tween.EASE_OUT)
	_state = &"pressed" if chosen else &"disabled"
	cloth.queue_redraw()
	if chosen:
		motion.tween_property(face,"scale",Vector2.ONE*0.97,0.045)
		motion.tween_property(face,"scale",Vector2.ONE*1.055,0.13).set_trans(Tween.TRANS_BACK)
		motion.tween_property(face,"scale",Vector2.ONE*1.025,0.075).set_trans(Tween.TRANS_SINE)
	else:
		motion.set_parallel()
		motion.tween_property(face,"scale",Vector2.ONE*0.975,0.15)
		motion.tween_property(face,"modulate:a",0.35,0.15)
	return motion
