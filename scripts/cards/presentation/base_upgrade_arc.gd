extends Control
## Compact screen-space list anchored to one fixed point on the base.
signal upgrade_requested(id: String)
signal level_requested
signal close_requested
const Coin = preload("res://scripts/cards/presentation/base_upgrade_coin.gd")
var coins: Array[Button] = []

var _goal: WeakRef
var _opened_usec := 0
var _ids: Array[String] = []
var _progress: Label
var tower_goal := 0
var towers_filled := 0
var _seen_cells := 0
var _lit_cells := 0
var _reveal_end := 0
var _next_tick := 0.0
var _pulse_age := 1.0
const CELL_INTERVAL := 0.13
var _options: Control
const COIN_SCALE := 0.68
const ROW_GAP := 58.0
const BEND := 12.0
var _arc_anchor := Vector2.ZERO
var _layout_scale := 1.0
var _side := 1
var focused := false
var compact_entry: Button

func option_bounds(canvas_to_focus: Transform2D) -> Rect2:
	var bounds := Rect2()
	for coin in coins:
		if not coin.is_visible_in_tree(): continue
		var rect := canvas_to_focus * coin.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,coin.size)
		bounds = rect if not bounds.has_area() else bounds.merge(rect)
	return bounds

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_options = Control.new()
	_options.name = "Options"
	_options.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_options)
	_progress = _label(13)
	compact_entry = Coin.new()
	compact_entry.name = "UpgradeEntry"
	add_child(compact_entry)
	compact_entry.configure({"title":tr("upgrade.level_up"),"detail":"","icon":preload("res://assets/sprites/interface/level_up.svg"),"color":Color("c4a35b")})
	compact_entry.hide()
	compact_entry.pressed.connect(func(): level_requested.emit())
	_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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

func set_options(options: Array[Dictionary], level: int, count: int, milestone_reached := false, choosing := false) -> void:
	if choosing and not focused: _opened_usec = Time.get_ticks_usec()
	focused = choosing
	compact_entry.visible = milestone_reached and not choosing
	_options.visible = choosing
	if visible: get_parent().get_node("Root").visible = not choosing
	_progress.text = tr("spell.base_level").format({"level":level})
	tower_goal = level*5 if level < 4 else 0
	towers_filled = tower_goal if milestone_reached else clampi(count,0,tower_goal)
	if visible and towers_filled != _reveal_end:
		# A tier change updates the open panel without starting a second sequence.
		_reveal_end = towers_filled
		_lit_cells = towers_filled
		_seen_cells = maxi(_seen_cells,towers_filled)
		_pulse_age = 1.0
	var ids: Array[String] = []
	for option in options: ids.append(option.id)
	if ids != _ids:
		for coin in coins:
			_options.remove_child(coin)
			coin.queue_free()
		coins.clear()
		_ids = ids
		for option in options:
			var coin := Coin.new()
			coin.name = option.id
			_options.add_child(coin)
			coin.pressed.connect(func(): upgrade_requested.emit(str(coin.name)))
			coin.mouse_entered.connect(func(): GameAudio.play_effect(&"hover"))
			coins.append(coin)
	for i in options.size():
		coins[i].configure(options[i])
	if visible: _process(0)

func open_for(goal: Node3D, left_side := false) -> void:
	if not visible:
		_reveal_end = towers_filled
		_lit_cells = clampi(_seen_cells,maxi(0,towers_filled-5),towers_filled)
		_seen_cells = maxi(_seen_cells,towers_filled)
		_next_tick = 0.08
		_pulse_age = 1.0
	_side = -1 if left_side else 1
	_goal = weakref(goal)
	_opened_usec = Time.get_ticks_usec()
	show()
	get_parent().get_node("Root").visible = not focused
	set_process(true)
	_process(0)

func dismiss() -> void:
	if focused: get_parent().get_node("Root").show()
	focused = false
	hide()
	set_process(false)
	_goal = null
	for coin in coins: coin.release_focus()

func finish_animation() -> void:
	_opened_usec = Time.get_ticks_usec()-1000000
	if visible: _process(0)

func play_choice_feedback(id: String) -> void:
	var index := _ids.find(id)
	if index < 0: return
	var coin := coins[index]
	coins.remove_at(index)
	_ids.remove_at(index)
	# Keep the selected face above the closing shop until the flip finishes.
	coin.reparent(get_parent(),true)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.focus_mode = Control.FOCUS_NONE
	coin.disabled = true
	coin.release_focus()
	var original_scale := coin.scale
	var center := coin.position + coin.size*original_scale*0.5
	coin.pivot_offset = coin.size*0.5
	coin.position = center-coin.pivot_offset
	var flip := coin.create_tween()
	flip.tween_method(func(t: float):
		coin.flip_angle = TAU*t
		coin.queue_redraw()
		coin.position.y = center.y-coin.pivot_offset.y-48.0*(1.0-pow(1.0-t,2))
		coin.modulate.a = 1.0-smoothstep(0.48,1.0,t),0.0,1.0,0.52)
	flip.tween_callback(coin.queue_free)

func _process(delta: float) -> void:
	var goal: Node3D = _goal.get_ref() if _goal != null else null
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(goal) or goal.is_queued_for_deletion() or camera == null or camera.is_position_behind(goal.global_position):
		close_requested.emit()
		return
	_pulse_age += delta
	if _lit_cells < _reveal_end:
		_next_tick -= delta
		if _next_tick <= 0:
			_lit_cells += 1
			_next_tick = CELL_INTERVAL
			_pulse_age = 0.0
			GameAudio.play_progress_tick((_lit_cells-1)%5)
	var viewport := get_viewport_rect().size
	# No changing model bounds or edge clamping that slides the list away.
	_layout_scale = minf(1.0,minf(viewport.x/800.0,viewport.y/600.0))
	var base := get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(goal.to_global(Vector3(0,0.6,0)))
	var offset := Vector2(100,0)*_layout_scale
	_arc_anchor = base+offset*_side
	var scale_margin := 50*_layout_scale
	if not focused: _arc_anchor.x = clampf(_arc_anchor.x,scale_margin,viewport.x-scale_margin)
	var half_rows := maxf(0,coins.size()-1)*ROW_GAP*0.5
	var top := (half_rows+48+ceili(tower_goal/5.0)*18)*_layout_scale
	var bottom := viewport.y-26*_layout_scale
	if not focused and get_parent().opened:
		var reserved: Rect2 = get_parent().get_node("Root/ShopArea").get_rect().grow(12)
		if _arc_anchor.x+scale_margin >= reserved.position.x and _arc_anchor.x-scale_margin <= reserved.end.x:
			bottom = minf(bottom,reserved.position.y-26*_layout_scale)
	if not focused: _arc_anchor.y = clampf(base.y,top,bottom-half_rows*_layout_scale)
	compact_entry.scale = Vector2.ONE*COIN_SCALE*_layout_scale
	compact_entry.position = _arc_anchor-compact_entry.size*compact_entry.scale*0.5
	var elapsed := float(Time.get_ticks_usec()-_opened_usec)/1000000.0
	for i in coins.size():
		var reveal := clampf((elapsed-i*0.045)/0.18,0,1)
		var ease := 1.0-pow(1.0-reveal,3)
		var center := _arc_anchor+(_row_offset(float(i))+Vector2(-6*(1.0-ease),0))*_layout_scale
		coins[i].scale = Vector2.ONE*COIN_SCALE*_layout_scale
		coins[i].position = center-coins[i].size*0.5*coins[i].scale
		coins[i].modulate.a = reveal
		coins[i].mouse_filter = Control.MOUSE_FILTER_STOP if reveal >= 0.6 else Control.MOUSE_FILTER_IGNORE
	var half_height := maxf(0,coins.size()-1)*ROW_GAP*0.5
	var rows := ceili(tower_goal/5.0)
	_progress.position = _arc_anchor+Vector2(-50,-half_height-48-rows*18)*_layout_scale
	_progress.size = Vector2(100,24)
	_progress.scale = Vector2.ONE*_layout_scale
	queue_redraw()

func _row_offset(index: float) -> Vector2:
	var half := maxf(0,coins.size()-1)*0.5
	var y := (index-half)*ROW_GAP
	var bend := BEND*(1.0-pow((index-half)/half,2)) if half > 0 else 0.0
	return Vector2(bend*_side,y)

func _draw() -> void:
	# One silhouette per real tower; five per row makes each milestone readable.
	var half_height := maxf(0,coins.size()-1)*ROW_GAP*0.5
	var rows := ceili(tower_goal/5.0)
	for i in tower_goal:
		var origin := _arc_anchor+Vector2((i%5-2)*18-6,-half_height-22-rows*18+(i/5)*18)*_layout_scale
		var points := PackedVector2Array([Vector2(0,0),Vector2(3,0),Vector2(3,3),Vector2(5,3),Vector2(5,0),Vector2(8,0),Vector2(8,3),Vector2(10,3),Vector2(10,0),Vector2(13,0),Vector2(13,13),Vector2(0,13)])
		var stretch := Vector2.ONE
		if i == _lit_cells-1 and _pulse_age < CELL_INTERVAL:
			var pulse := sin(PI*_pulse_age/CELL_INTERVAL)
			stretch += Vector2(-0.08,0.19)*pulse
		var pivot := Vector2(6.5,13)
		for j in points.size(): points[j] = origin+(pivot+(points[j]-pivot)*stretch)*_layout_scale
		draw_colored_polygon(points,Color("edcb82") if i < _lit_cells else Color(0.13,0.18,0.19,0.65))
		points.append(points[0])
		draw_polyline(points,Color("fff0bd") if i < _lit_cells else Color(0.9,0.86,0.73,0.65),1.0,true)
	if coins.size() < 2: return
	var points := PackedVector2Array()
	for i in 25:
		points.append(_arc_anchor+_row_offset(float(i)/24*(coins.size()-1))*_layout_scale)
	draw_polyline(points,Color(0.95,0.83,0.57,0.18),1.0,true)
