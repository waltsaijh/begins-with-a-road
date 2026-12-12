extends Button
## Keep the choice and its input blocker alive while the player looks around.
var _panel: Control
var _shade: Control
var _center: Control

func setup(panel: Control, shade: Control, center: Control) -> void:
	_panel = panel
	_shade = shade
	_center = center
	toggle_mode = true
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	size = Vector2(44,44)
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	toggled.connect(_set_view)
	get_parent().resized.connect(_place)
	_panel.resized.connect(_place)
	hide()

func reset_view() -> void:
	set_pressed_no_signal(false)
	_set_view(false)
	show()
	_place()

func _place() -> void:
	var bounds: Vector2 = get_parent().size
	var x := (bounds.x+_panel.size.x)*0.5+20.0
	position = Vector2(x,(bounds.y-size.y)*0.5).floor()
	if x+size.x+12 > bounds.x:
		position = Vector2(bounds.x-size.x-16, maxf(8,(bounds.y-_panel.size.y)*0.5-size.y-12)).floor()

func _set_view(viewing: bool) -> void:
	_center.visible = not viewing
	_shade.visible = not viewing
	tooltip_text = "choice.return" if viewing else "choice.view_field"
	set_process_input(viewing)
	queue_redraw()

func _input(event: InputEvent) -> void:
	# Drag navigation already runs before GUI dispatch. Pass wheel zoom through
	# the modal blocker without exposing the hand or map to gameplay clicks.
	if not is_visible_in_tree() or get_tree().paused: return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var camera := get_viewport().get_camera_3d()
		if camera and camera.has_method("handle_navigation_input") and camera.handle_navigation_input(event):
			get_viewport().set_input_as_handled()

func _draw() -> void:
	var center := size*0.5
	var ink := Color("284e50")
	var paper := Color("faf6e6")
	var active := button_pressed or is_hovered()
	var line := paper if active else ink
	draw_circle(center+Vector2(0,2),21,Color(0,0,0,0.18),true,-1,true)
	draw_circle(center,21,ink if active else paper,true,-1,true)
	draw_circle(center,20,line,false,1.5,true)
	if has_focus(): draw_circle(center,21,Color("edc480"),false,2,true)
	for side in [-1,1]:
		var arc := PackedVector2Array()
		for i in 25:
			arc.append(center+Vector2(i-12,side*7.5*sin(PI*i/24.0)))
		draw_polyline(arc,line,2,true)
	draw_circle(center,4,line,true,-1,true)
	if button_pressed:
		draw_line(center-Vector2(10,10),center+Vector2(10,10),ink,5,true)
		draw_line(center-Vector2(10,10),center+Vector2(10,10),line,2,true)
