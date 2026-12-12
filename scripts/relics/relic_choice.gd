extends CanvasLayer
signal selected(relic: RelicDefinition)
var choice_rule: Callable
const Card = preload("res://scenes/relics/components/relic_card.tscn")
const IconMask = preload("res://assets/shaders/ui_icon_mask.gdshader")
## Held-relic stack count text; HudTextPalette switches it for night skies.
var count_color := Color("244c52")
var relics: RunRelics
var offers: Array[RelicDefinition] = []
var choosing := false
var _committing := false
var _unshown := false
var collapsed := false
var _bar_limit := 206.0
var _narrow_open := false
var _bar_motion: Tween
var _bar_progress := 1.0:
	set(value):
		_bar_progress = value
		_layout_bar()
var _previous_total := 0
var _inspected: RelicDefinition
var _inspection_hud: Node
@onready var modal: Control = $Modal
@onready var peek := $Modal/Peek
@onready var row: HBoxContainer = $Modal/Center/Layout/Cards
@onready var title: Label = $Modal/Center/Layout/Title
@onready var divider: ColorRect = $Modal/Center/Layout/Divider
var _intro: Tween

func _ready() -> void:
	peek.setup(row, $Modal/Backdrop, $Modal/Center)
	get_viewport().size_changed.connect(_layout_cards)
	$RelicBar/Toggle.pressed.connect(func(): set_collapsed((not collapsed if _narrow_open else false) if _bar_limit < 98 else not collapsed))

func _process(_delta: float) -> void:
	# Keep the normal HUD pause control reachable; the pause menu owns its overlay.
	visible = not get_tree().paused or $Collection.visible

func setup(manager: RunRelics) -> void:
	relics = manager
	relics.changed.connect(_refresh_collection)
	$Collection.close_requested.connect(close_collection)
	$Collection/Paper/Details/Close.pressed.connect(close_collection)
	_refresh_collection()

func begin() -> bool:
	if choosing: return true
	offers = relics.options()
	if offers.is_empty(): return false
	choosing = true
	_committing = false
	$Collection.hide()
	$RelicBar.hide()
	# The offers are final now; their widgets are built on the next frame so this
	# one only carries the wave-end transition.
	_unshown = true
	get_tree().process_frame.connect(_show_offers,CONNECT_ONE_SHOT)
	return true

func _show_offers() -> void:
	if not _unshown or not choosing: return
	_unshown = false
	modal.show()
	peek.reset_view()
	title.modulate.a = 0.0
	divider.modulate.a = 0.0
	_intro = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_intro.tween_property(title,"modulate:a",1.0,0.18)
	_intro.tween_property(divider,"modulate:a",1.0,0.12)
	_rebuild_cards()
	for card in row.get_children():
		card.unfurl(0.30 + card.get_index()*0.11)

func _rebuild_cards() -> void:
	for child in row.get_children(): child.free()
	for relic in offers:
		var card: Button = Card.instantiate()
		row.add_child(card)
		card.get_node("Face/Contents/Icon").texture = relic.icon
		card.get_node("Face/Contents/Heading/Title").text = tr(relic.name_key)
		card.get_node("Face/Contents/Heading/Usage").text = relic.usage_text()
		_color_card(card,relic)
		card.pressed.connect(choose.bind(relic))
	_layout_cards.call_deferred()

func _refresh_card_text() -> void:
	for i in mini(offers.size(),row.get_child_count()):
		var card: Button = row.get_child(i)
		card.get_node("Face/Contents/Heading/Title").text = tr(offers[i].name_key)
		card.get_node("Face/Contents/Heading/Usage").text = offers[i].usage_text()
	_layout_cards.call_deferred()

func _layout_cards() -> void:
	if not choosing or row.get_child_count() == 0: return
	var viewport := get_viewport().get_visible_rect().size
	var gaps := row.get_theme_constant("separation")*(row.get_child_count()-1)
	var width := floorf(minf(248.0,(viewport.x-40.0-gaps)/row.get_child_count()))
	var height := clampf(viewport.y-216.0,378.0,450.0)
	var icon_height := 72 if height >= 420 else 56
	for card: Button in row.get_children():
		card.custom_minimum_size = Vector2(width,height)
		var description: Label = card.get_node("Face/Contents/Description")
		var text := offers[card.get_index()].localized_description()
		var font_size := 14
		var font := description.get_theme_font("font")
		var available: float = card.shoulder_y(height)-icon_height-110.0
		# Close paragraph gaps before shrinking the text on longer relics.
		while font_size >= 12:
			var measured := font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,width-42,font_size,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
			if measured.y+text.count("\n")*3 <= available: break
			if text.contains("\n\n"):
				text = text.replace("\n\n","\n")
			elif font_size > 12:
				font_size -= 1
			else:
				break
		description.text = text
		if description.get_theme_font_size("font_size") != font_size: description.add_theme_font_size_override("font_size",font_size)
	for card in row.get_children():
		card.get_node("Face/Contents/Icon").custom_minimum_size.y = icon_height

func _color_card(card: Button, relic: RelicDefinition) -> void:
	var accent := relic.presentation_color()
	accent.a = 1.0
	var paper: Color = card.get_theme_stylebox("normal").bg_color
	# Each offer owns its StyleBoxes, retaining the scene-authored shape/margins.
	# Also tint disabled, since selection feedback disables all three cards.
	for state: StringName in [&"normal",&"hover",&"pressed",&"disabled"]:
		var style: StyleBoxFlat = card.get_theme_stylebox("hover" if state in [&"hover",&"pressed"] else "normal").duplicate()
		var strength := 0.38 if state == &"pressed" else (0.30 if state == &"hover" else 0.18)
		style.bg_color = paper.lerp(accent,strength)
		style.border_color = accent.darkened(0.18)
		card.add_theme_stylebox_override(state,style)
	var focus: StyleBoxFlat = card.get_theme_stylebox("normal").duplicate()
	focus.bg_color = Color.TRANSPARENT
	card.add_theme_stylebox_override("focus",focus)
	card.get_node("Face/Contents/Heading/Title").add_theme_color_override("font_color",accent.darkened(0.65))
	card.get_node("Face/Contents/Heading/Usage").add_theme_color_override("font_color",relic.icon_color())
	var icon: TextureRect = card.get_node("Face/Contents/Icon")
	if relic.masked_icon():
		# Tower/base art is an alpha mask; use the same tint as hand/shop tower icons.
		var material := ShaderMaterial.new()
		material.shader = IconMask
		icon.material = material
		icon.self_modulate = relic.icon_color()

func choose(relic: RelicDefinition) -> bool:
	if choice_rule.is_valid() and not choice_rule.call(): return false
	if not choosing or peek.button_pressed or _committing or get_tree().paused or not offers.has(relic): return false
	_show_offers()
	_committing = true
	if not relics.acquire(relic):
		_committing = false
		return false
	peek.hide()
	_intro.kill()
	title.modulate.a = 1.0
	divider.modulate.a = 1.0
	var chosen := offers.find(relic)
	for i in row.get_child_count():
		var button: Button = row.get_child(i)
		var motion: Tween = button.finish_selection(i == chosen)
		if i == chosen: motion.tween_callback(_finish_choice.bind(relic))
	return true

func _finish_choice(relic: RelicDefinition) -> void:
	modal.hide()
	choosing = false
	_committing = false
	$RelicBar.visible = not relics.held.is_empty()
	selected.emit(relic)

func _refresh_collection() -> void:
	for child in $RelicBar/Scroll/Items.get_children(): child.free()
	$RelicBar.visible = not choosing and not relics.held.is_empty()
	for id: StringName in relics.held:
		var relic := relics.catalog.find(id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(38,38)
		button.set_meta("relic_id",id)
		button.tooltip_text = "%s ×%d\n%s" % [tr(relic.name_key),relics.held[id],relic.localized_description()]
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(relic.presentation_color(),0.12)
		normal.border_color = Color(relic.presentation_color().darkened(0.2),0.65)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(3)
		button.add_theme_stylebox_override("normal",normal)
		var hover := normal.duplicate()
		hover.bg_color.a = 0.28
		for state in ["hover","pressed","focus"]: button.add_theme_stylebox_override(state,hover)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = relic.icon
		icon.position = Vector2(5,5)
		icon.size = Vector2(28,28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if relic.masked_icon():
			var material := ShaderMaterial.new()
			material.shader = IconMask
			icon.material = material
			icon.self_modulate = relic.icon_color()
		if relics.spent.has(id): icon.modulate.a = 0.35
		button.add_child(icon)
		if relics.held[id] > 1:
			var count := Label.new()
			count.text = "×%d" % relics.held[id]
			count.position = Vector2(18,20)
			count.add_theme_font_size_override("font_size",12)
			count.add_theme_color_override("font_color",count_color)
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(count)
		button.pressed.connect(open_collection.bind(relic))
		$RelicBar/Scroll/Items.add_child(button)
	_layout_bar()
	var total := held_count()
	if total > _previous_total and collapsed:
		var glow := create_tween().set_ignore_time_scale(true)
		$RelicBar/Toggle.modulate = Color("badacc")
		glow.tween_property($RelicBar/Toggle,"modulate",Color.WHITE,0.35)
	_previous_total = total
	if $Collection.visible and _inspected != null: _show_relic()

func open_collection(relic: RelicDefinition) -> void:
	if choosing or relic == null or not relics.held.has(relic.id): return
	_inspection_hud = get_parent().get_node_or_null("LevelHUD")
	if _inspection_hud == null or not _inspection_hud.begin_inspection(self): return
	_inspected = relic
	_show_relic()
	$Collection.show()
	$Collection/Paper/Details/Close.grab_focus()

func _show_relic() -> void:
	$Collection/Paper/Details/Title.text = "%s ×%d" % [tr(_inspected.name_key),relics.held.get(_inspected.id,0)]
	var icon: TextureRect = $Collection/Paper/Details/Icon
	icon.texture = _inspected.icon
	icon.material = null
	icon.self_modulate = Color.WHITE
	if _inspected.masked_icon():
		var material := ShaderMaterial.new()
		material.shader = IconMask
		icon.material = material
		icon.self_modulate = _inspected.icon_color()
	$Collection/Paper/Details/Description.text = _inspected.usage_text()+"\n\n"+_inspected.localized_description()
	$Collection/Paper/Details/Close.text = GameText.text("text.relic_choice.global_1")

func close_collection() -> void:
	$Collection.hide()
	if is_instance_valid(_inspection_hud): _inspection_hud.end_inspection(self)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and relics != null:
		_refresh_collection()
		if choosing: _refresh_card_text()

func _exit_tree() -> void:
	if is_instance_valid(_inspection_hud) and _inspection_hud.is_inside_tree(): _inspection_hud.end_inspection(self)

func held_count() -> int:
	var total := 0
	if relics != null:
		for count: int in relics.held.values(): total += count
	return total

func set_collapsed(value: bool) -> void:
	if _bar_limit < 98 and not value:
		if not _narrow_open: _bar_progress = 0.0
		_narrow_open = true
	collapsed = value
	if _bar_motion != null: _bar_motion.kill()
	_bar_motion = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_bar_motion.tween_property(self,"_bar_progress",0.0 if value else 1.0,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if value: _bar_motion.tween_callback(func():
		if collapsed: _narrow_open = false)

func set_bar_width_limit(value: float) -> void:
	_bar_limit = maxf(56,value)
	_layout_bar()

func bar_width() -> float:
	if _bar_limit < 98: return 56.0
	var progress := _bar_progress
	var list_width := minf(176,$RelicBar/Scroll/Items.get_combined_minimum_size().x)
	return lerpf(56,24,progress)+(minf(list_width,_bar_limit-30)+6)*progress

func _layout_bar() -> void:
	if not is_node_ready(): return
	var progress := _bar_progress if _bar_limit >= 98 else 0.0
	var toggle: Button = $RelicBar/Toggle
	var scroll: ScrollContainer = $RelicBar/Scroll
	var width := lerpf(56,24,progress)
	toggle.position = Vector2.ZERO
	toggle.size = Vector2(width,38)
	var compact := progress < 0.5 or _bar_limit < 98
	toggle.text = str(held_count()) if compact else "‹"
	toggle.icon = preload("res://assets/sprites/interface/relic_choice.svg") if compact else null
	toggle.tooltip_text = tr("ui.relics.expand") if (compact and not _narrow_open) else tr("ui.relics.collapse")
	scroll.position = Vector2(width+6*progress,0)
	scroll.size = Vector2(maxf(0,bar_width()-scroll.position.x),38)
	if _bar_limit < 98:
		toggle.size.x = 56
		scroll.position = Vector2(0,42)
		scroll.size = Vector2(minf(176,$RelicBar/Scroll/Items.get_combined_minimum_size().x),38)
		scroll.visible = _narrow_open and _bar_progress > 0.001
		scroll.modulate.a = _bar_progress
	else:
		scroll.visible = progress > 0.001
		scroll.modulate.a = progress
