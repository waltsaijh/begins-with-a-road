extends CardButton
## Circular hit area stays fixed while its stamped face lifts on hover.
var emblem: Texture2D
var title := ""
var detail := ""
var tint := Color("648c88")
var _hover := 0.0
var flip_angle := 0.0
var _last_usec := 0

func _ready() -> void:
	custom_minimum_size = Vector2(68,68)
	size = custom_minimum_size
	text = ""
	for style in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(style,StyleBoxEmpty.new())
	add_theme_color_override("font_color",Color.TRANSPARENT)
	_last_usec = Time.get_ticks_usec()
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited]: event.connect(_animate)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	set_process(false)

func _animate() -> void:
	_last_usec = Time.get_ticks_usec()
	set_process(is_visible_in_tree())

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_hover = 0.0
		set_process(false)

func configure(data: Dictionary) -> void:
	title = data.title
	detail = data.detail
	emblem = data.icon
	tint = data.color
	tooltip_text = title+"\n"+detail
	queue_redraw()

func _has_point(point: Vector2) -> bool:
	return point.distance_squared_to(size*0.5) <= pow(size.x*0.5,2)

func _make_custom_tooltip(for_text: String) -> Object:
	var label := Label.new()
	label.text = for_text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 280
	label.add_theme_font_size_override("font_size",14)
	return label

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var step := minf(0.1,float(now-_last_usec)/1000000.0)
	_last_usec = now
	_hover = move_toward(_hover,1.0 if is_hovered() or has_focus() else 0.0,step*9)
	queue_redraw()
	if is_equal_approx(_hover,1.0 if is_hovered() or has_focus() else 0.0): set_process(false)

func _draw() -> void:
	var center := size*0.5 + Vector2.UP*_hover*3
	var radius := (30.0+_hover*2.0)*(0.95 if is_pressed() else 1.0)
	if flip_angle != 0.0:
		var width := maxf(0.012,absf(cos(flip_angle)))
		var half_edge := 3.6*sin(flip_angle)
		var edge := Vector2(half_edge,0)
		draw_set_transform(center-edge,0,Vector2(width,1))
		draw_circle(Vector2.ZERO,radius,Color("80532d"))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		draw_rect(Rect2(center-Vector2(absf(half_edge),radius),Vector2(2*absf(half_edge),2*radius)),Color("aa7842"))
		draw_set_transform(center+edge,0,Vector2(width,1))
		center = Vector2.ZERO
	draw_circle(center+Vector2(0,4),radius,Color(0.08,0.1,0.11,0.22))
	draw_circle(center,radius,Color("ac7942"))
	draw_circle(center-Vector2(0,1.5),radius-2,Color("e7c88a").lightened(_hover*0.12))
	draw_arc(center-Vector2(0,1.5),radius-5,0,TAU,48,Color("fff0bd"),1.4,true)
	draw_arc(center-Vector2(0,1.5),radius-8,0,TAU,48,Color(0.45,0.29,0.14,0.5),1.0,true)
	for i in 20:
		var radial := Vector2.from_angle(TAU*i/20)
		draw_line(center+radial*(radius-3),center+radial*(radius-1),Color(0.57,0.36,0.17,0.65),1,true)
	if emblem != null:
		draw_texture_rect(emblem,Rect2(center-Vector2(16,17),Vector2(32,32)),false,Color(0.45,0.38,0.27,0.75))
		draw_texture_rect(emblem,Rect2(center-Vector2(16,19),Vector2(32,32)),false,Color.WHITE.lerp(tint,0.25))
	if has_focus(): draw_arc(center,radius+3,0,TAU,48,Color("fff4ce"),2,true)
