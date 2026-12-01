extends CanvasLayer
## Presentation only; action IDs are interpreted by the lesson controller.
signal action_requested(id: StringName, revision: int)
var revision := 0
var blocker: Control
var actions: HFlowContainer
var _motion: Tween
var _layout_motion: Tween
var _context: StringName
var _avoid := Rect2()
var _destination := Vector2(-1,-1)
var _body_text := ""
@onready var panel: PanelContainer = $Panel
@onready var rows: VBoxContainer = $Panel/Margin/Rows

func _ready() -> void:
	blocker = Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Keep pause/settings/exit reachable during every spoken introduction.
	blocker.offset_top = 84
	add_child(blocker)
	move_child(blocker,0)
	actions = HFlowContainer.new()
	rows.add_child(actions)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	rows.get_node("Heading").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_viewport().size_changed.connect(_fit)
	_fit()

func present(heading: String, body: String, buttons: Array, modal: bool) -> void:
	revision += 1
	var current_revision := revision
	rows.get_node("Title").text = tr("campaign.adjutant")
	rows.get_node("Heading").text = heading
	_body_text = body
	rows.get_node("Keys").hide()
	rows.get_node("Progress").hide()
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	for entry: Dictionary in buttons:
		var button := preload("res://scripts/settings/settings_button.gd").new()
		button.flat = true
		button.hover_darkens = false
		button.underline_inset = 1.0
		var text_style := StyleBoxEmpty.new()
		text_style.content_margin_top = 4.0
		text_style.content_margin_bottom = 4.0
		for state in ["normal","hover","pressed","focus","disabled"]:
			button.add_theme_stylebox_override(state,text_style)
		for color in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
			button.add_theme_color_override(color,Color(0.125,0.243,0.278))
		button.underline_on_hover = true
		button.name = str(entry.id)
		button.text = tr(entry.label)
		button.disabled = entry.get("disabled",false)
		button.pressed.connect(func(): action_requested.emit(entry.id,current_revision))
		actions.add_child(button)
	blocker.visible = modal
	if _motion != null: _motion.kill()
	panel.modulate.a = 0
	_motion = create_tween().set_ignore_time_scale(true)
	_motion.tween_property(panel,"modulate:a",1.0,0.18)
	_fit()

func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused or ScreenTransition.active or not event is InputEventKey: return
	if event.keycode != KEY_SPACE: return
	if actions.get_child_count() == 0: return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo: return
	var next := actions.get_node_or_null("continue") as Button
	if next != null and not next.disabled and (_context == &"demo" or actions.get_child_count() == 1):
		action_requested.emit(&"continue",revision)

func set_action_enabled(id: StringName, enabled: bool) -> void:
	var button := actions.get_node_or_null(NodePath(str(id))) as Button
	if button != null: button.disabled = not enabled

func set_context(value: StringName) -> void:
	_context = value
	_avoid = Rect2()

func avoid_target(quad: PackedVector2Array) -> void:
	var bounds := Rect2()
	if not quad.is_empty():
		bounds = Rect2(quad[0],Vector2.ZERO)
		for point in quad: bounds = bounds.expand(point)
	if bounds == _avoid: return
	_avoid = bounds
	_fit()

func _fit() -> void:
	if not is_node_ready(): return
	var viewport_size := get_viewport().get_visible_rect().size
	var story := _context in [&"mode",&"alarm",&"road",&"integrity",&"arrival"]
	var factor := minf(0.95,maxf(0.8,viewport_size.y/800.0))
	var width := 460.0 if story else (430.0 if _context == &"demo" else 390.0)
	var target_width := minf(width,(viewport_size.x-48)/factor)
	var body: Label = rows.get_node("Body")
	var margin: MarginContainer = $Panel/Margin
	var line_width := target_width-margin.get_theme_constant("margin_left")-margin.get_theme_constant("margin_right")-4
	var formatted := _body_text
	if TranslationServer.get_locale().begins_with("zh"):
		var font := body.get_theme_font("font")
		var font_size := body.get_theme_font_size("font_size")
		var lines := PackedStringArray()
		for paragraph in _body_text.split("\n"):
			var line := ""
			var phrase := ""
			for character in paragraph:
				phrase += character
				if character in "，。！？；：":
					if not line.is_empty() and font.get_string_size(line+phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > line_width:
						lines.append(line)
						line = ""
					line += phrase
					phrase = ""
			if not line.is_empty() and font.get_string_size(line+phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > line_width:
				lines.append(line)
				line = ""
			lines.append(line+phrase)
		formatted = "\n".join(lines)
	if body.text != formatted: body.text = formatted
	# Lower the old minimum before resizing, otherwise a story panel can never shrink.
	panel.custom_minimum_size.x = target_width
	panel.size = Vector2(target_width,0)
	# Container height settles after wrapping; refit on minimum-size changes too.
	if not panel.minimum_size_changed.is_connected(_fit): panel.minimum_size_changed.connect(_fit)
	var height := panel.get_combined_minimum_size().y
	panel.size.y = height
	factor = minf(factor,(viewport_size.y-112)/maxf(1,height))
	panel.scale = Vector2.ONE*factor
	var extent := Vector2(panel.size.x,height)*factor
	var top := 96.0
	var lower := maxf(top,viewport_size.y-extent.y-32)
	var right := viewport_size.x-extent.x-24
	var preferred := Vector2(24,lower) if story else Vector2(24,top)
	if _context in [&"arrival",&"shot_report",&"road",&"shot_aim",&"place_first",&"replace",&"demo"]: preferred = Vector2(right,top)
	var choices := [preferred,Vector2(24,top),Vector2(right,top),Vector2(24,lower),Vector2(right,lower)]
	var destination: Vector2 = preferred
	var best := INF
	for at: Vector2 in choices:
		var overlap := Rect2(at,extent).intersection(_avoid).get_area()
		var score := overlap*1000+at.distance_squared_to(preferred)
		if score < best:
			best = score
			destination = at
	var must_snap := _context == &"arrival" or Rect2(panel.position,extent).intersects(_avoid) or not Rect2(Vector2.ZERO,viewport_size).encloses(Rect2(panel.position,extent))
	if destination.is_equal_approx(_destination):
		if must_snap:
			if _layout_motion != null: _layout_motion.kill()
			panel.position = destination
		return
	_destination = destination
	if _layout_motion != null: _layout_motion.kill()
	# A newly highlighted target must be clickable immediately, even mid-transition.
	if must_snap: panel.position = destination
	else:
		_layout_motion = create_tween().set_ignore_time_scale(true)
		_layout_motion.tween_property(panel,"position",destination,0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
