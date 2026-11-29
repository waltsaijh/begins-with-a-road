extends Control
## One batch of newly discovered enemies; shares the catalog's data and preview.
signal closed
signal entry_viewed(id: String)
var profiles: Array[Troop] = []
var selected := 0
@onready var panel: PanelContainer = $Panel
@onready var preview: SubViewportContainer = $Panel/Margin/Layout/Body/Preview
@onready var column: VBoxContainer = $Panel/Margin/Layout/Body/Text/Column
@onready var previous: Button = $Panel/Margin/Layout/Footer/Previous
@onready var next: Button = $Panel/Margin/Layout/Footer/Next
@onready var close_button: Button = $Panel/Margin/Layout/Header/Close

func _ready() -> void:
	close_button.pressed.connect(close)
	previous.pressed.connect(change.bind(-1))
	next.pressed.connect(change.bind(1))
	$Shade.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			$Shade.accept_event()
			close())
	resized.connect(_fit)
	hide()

func open(entries: Array[Troop]) -> void:
	if entries.is_empty(): return
	profiles.assign(entries)
	selected = 0
	show()
	_fit()
	_show_current()
	close_button.grab_focus()

func close() -> void:
	if not visible: return
	hide()
	preview.display_node(null)
	profiles.clear()
	closed.emit()

func change(direction: int) -> void:
	if profiles.size() < 2: return
	selected = posmod(selected+direction,profiles.size())
	_show_current()

func _show_current(replace_model := true) -> void:
	if profiles.is_empty(): return
	var entry := ProgressCatalog.enemy_entry(profiles[selected])
	for part: String in ["Name","Stats","Traits","Description"]:
		var value: String = entry.name if part == "Name" else (entry.detail if part == "Description" else "  ·  ".join(entry[part.to_lower()]))
		column.get_node(part).text = value
		column.get_node(part).visible = not value.is_empty()
	if replace_model: preview.display(profiles[selected])
	$Panel/Margin/Layout/Body/Text.scroll_vertical = 0
	$Panel/Margin/Layout/Footer/Count.text = "%d / %d" % [selected+1,profiles.size()]
	$Panel/Margin/Layout/Footer.visible = profiles.size() > 1
	previous.tooltip_text = tr("ui.intelligence.previous")
	next.tooltip_text = tr("ui.intelligence.next")
	entry_viewed.emit(profiles[selected].troop_name)

func _fit() -> void:
	preview.custom_minimum_size.x = 240 if size.x >= 760 else 180
	panel.size = (size-Vector2(32,48)).min(Vector2(760,510)).max(Vector2(320,240))
	panel.position = ((size-panel.size)*0.5).floor()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible: _show_current(false)

func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey:
		if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
			var buttons: Array[Button] = [close_button]
			if profiles.size() > 1: buttons.append_array([previous,next])
			var index := buttons.find(get_viewport().gui_get_focus_owner())
			buttons[posmod(index+(-1 if event.is_action_pressed("ui_focus_prev") else 1),buttons.size())].grab_focus()
		elif event.is_action_pressed("ui_left"): change(-1)
		elif event.is_action_pressed("ui_right"): change(1)
		elif event.is_action("ui_accept"): return
		get_viewport().set_input_as_handled()

func _unhandled_input(_event: InputEvent) -> void:
	if visible: get_viewport().set_input_as_handled()
