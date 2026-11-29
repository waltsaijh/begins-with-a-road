extends Control
## Compact screen-space list anchored to one fixed point on the base.
signal upgrade_requested(id: String)
signal close_requested
const Coin = preload("res://scripts/cards/presentation/base_upgrade_coin.gd")
var coins: Array[Button] = []
var _goal: WeakRef
var _opened_usec := 0
var _ids: Array[String] = []
var _progress: Label
var _hint: Label
var _names: Array[Label] = []
var _options: Control
const COIN_SCALE := 0.68
const ROW_GAP := 58.0
const BEND := 12.0
var _arc_anchor := Vector2.ZERO
var _layout_scale := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_options = Control.new()
	_options.name = "Options"
	_options.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_options)
	_progress = _label(13)
	_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(11)
	hide()
	set_process(false)

func _label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("fff2d8"))
	label.add_theme_color_override("font_outline_color",Color(0.11,0.14,0.15,0.9))
	label.add_theme_constant_override("outline_size",4)
	add_child(label)
	return label

func set_options(options: Array[Dictionary], progress: String, hint: String) -> void:
	_progress.text = progress
	_hint.text = hint
	var ids: Array[String] = []
	for option in options: ids.append(option.id)
	if ids != _ids:
		for coin in coins:
			_options.remove_child(coin)
			coin.queue_free()
		for label in _names:
			remove_child(label)
			label.queue_free()
		coins.clear()
		_names.clear()
		_ids = ids
		for option in options:
			var coin := Coin.new()
			coin.name = option.id
			_options.add_child(coin)
			coin.pressed.connect(func(): upgrade_requested.emit(str(coin.name)))
			coin.mouse_entered.connect(func(): GameAudio.play_effect(&"hover"))
			coins.append(coin)
			var label := _label(13)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size = Vector2(132,40)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_names.append(label)
	for i in options.size():
		coins[i].configure(options[i])
		_names[i].text = options[i].title
	if visible: _process(0)

func open_for(goal: Node3D) -> void:
	_goal = weakref(goal)
	_opened_usec = Time.get_ticks_usec()
	show()
	set_process(true)
	_process(0)

func dismiss() -> void:
	hide()
	set_process(false)
	_goal = null
	for coin in coins: coin.release_focus()

func finish_animation() -> void:
	_opened_usec = Time.get_ticks_usec()-1000000
	if visible: _process(0)

func _process(_delta: float) -> void:
	var goal: Node3D = _goal.get_ref() if _goal != null else null
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(goal) or goal.is_queued_for_deletion() or camera == null or camera.is_position_behind(goal.global_position):
		close_requested.emit()
		return
	var viewport := get_viewport_rect().size
	# No changing model bounds or edge clamping that slides the list away.
	_layout_scale = minf(1.0,minf(viewport.x/800.0,viewport.y/600.0))
	_arc_anchor = camera.unproject_position(goal.to_global(Vector3(0,0.6,0)))+Vector2(100,0)*_layout_scale
	var elapsed := float(Time.get_ticks_usec()-_opened_usec)/1000000.0
	for i in coins.size():
		var reveal := clampf((elapsed-i*0.045)/0.18,0,1)
		var ease := 1.0-pow(1.0-reveal,3)
		var center := _arc_anchor+(_row_offset(float(i))+Vector2(-6*(1.0-ease),0))*_layout_scale
		coins[i].scale = Vector2.ONE*COIN_SCALE*_layout_scale
		coins[i].position = center-coins[i].size*0.5*coins[i].scale
		coins[i].modulate.a = reveal
		coins[i].mouse_filter = Control.MOUSE_FILTER_STOP if reveal >= 0.6 else Control.MOUSE_FILTER_IGNORE
		_names[i].position = center+Vector2(29,-20)*_layout_scale
		_names[i].scale = Vector2.ONE*_layout_scale
		_names[i].modulate.a = reveal
	var half_height := maxf(0,coins.size()-1)*ROW_GAP*0.5
	_progress.position = _arc_anchor+Vector2(-24,-half_height-66)*_layout_scale
	_progress.size = Vector2(196,40)
	_progress.scale = Vector2.ONE*_layout_scale
	_hint.position = _arc_anchor+Vector2(-24,half_height+30)*_layout_scale
	_hint.size = Vector2(196,64)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.scale = Vector2.ONE*_layout_scale
	queue_redraw()

func _row_offset(index: float) -> Vector2:
	var half := maxf(0,coins.size()-1)*0.5
	var y := (index-half)*ROW_GAP
	var bend := BEND*(1.0-pow((index-half)/half,2)) if half > 0 else 0.0
	return Vector2(bend,y)

func _draw() -> void:
	if coins.size() < 2: return
	var points := PackedVector2Array()
	for i in 25:
		points.append(_arc_anchor+_row_offset(float(i)/24*(coins.size()-1))*_layout_scale)
	draw_polyline(points,Color(0.95,0.83,0.57,0.18),1.0,true)
