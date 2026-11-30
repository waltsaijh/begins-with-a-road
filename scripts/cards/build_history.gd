extends Node
signal undone(card: BuildCard)
## Preparation-only LIFO transactions. Snapshots are captured only on placement.
var cards: Node
var entries: Array[Dictionary] = []
var button: Button

func _ready() -> void:
	cards = get_parent()
	install_button.call_deferred()

func install_button() -> void:
	var hud := cards.get_node_or_null("../LevelHUD")
	if hud == null: return
	button = Button.new()
	button.name = "UndoBuild"
	var image := Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M9 4 L4 9 L9 14 M4 9 H14 A6 6 0 0 1 14 21 H10" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>')
	button.icon = ImageTexture.create_from_image(image)
	button.tooltip_text = tr("build.undo")
	button.custom_minimum_size = Vector2(32,32)
	button.add_theme_font_size_override("font_size",28)
	button.focus_mode = Control.FOCUS_NONE
	button.hide()
	hud.get_node("Header/Actions").add_child(button)
	for key in ["icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color", "icon_disabled_color"]:
		button.add_theme_color_override(key,hud.speed_button.get_theme_color(key))
	button.pressed.connect(undo)
	button.visibility_changed.connect(hud._layout_status_row)

func available() -> bool:
	return entries.any(func(entry: Dictionary): return entry.new_placement) and cards.allows_action(&"undo") and not cards.input_suspended and not cards._wave_active and not cards._wave_start_pending and not get_tree().paused and not ScreenTransition.active and not is_instance_valid(cards.construction)

func _process(_delta: float) -> void:
	if is_instance_valid(button): button.visible = available()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode == KEY_Z and available():
		undo()
		get_viewport().set_input_as_handled()

func capture() -> Dictionary:
	var ground := {}
	for cell in cards.placement.map.get_used_cells():
		ground[cell] = Vector2i(cards.placement.map.get_cell_item(cell),cards.placement.map.get_cell_item_orientation(cell))
	return {"ground":ground,"ports":cards.placement.port_overrides.duplicate(),"towers":cards.towers.towers.values()}

func record(before: Dictionary, card: BuildCard, instance: Node3D) -> void:
	before.card = card
	before.instance = instance
	before.new_placement = not instance in before.towers
	entries.append(before)

func undo() -> void:
	if not available(): return
	var entry: Dictionary = entries.back()
	var instance: Node3D = entry.instance if is_instance_valid(entry.instance) else null
	if instance == null or instance.is_queued_for_deletion():
		entries.clear()
		return
	cards.select_card(-1)
	var towers: Node = cards.towers
	if instance is DefenseTower:
		if instance in entry.towers:
			if not instance.downgrade(): return
		else:
			towers.remove_tower(Vector3i(instance.grid_cell.x,0,instance.grid_cell.y))
	elif instance is TrafficStructure:
		towers.traffic.remove(instance)
	else:
		for cell in towers.special_occupied.keys():
			if towers.special_occupied[cell] == instance: towers.special_occupied.erase(cell)
		instance.queue_free()
	var map: GridMap = cards.placement.map
	for cell in map.get_used_cells():
		if not entry.ground.has(cell): map.set_cell_item(cell,GridMap.INVALID_CELL_ITEM)
	for cell: Vector3i in entry.ground:
		var tile: Vector2i = entry.ground[cell]
		map.set_cell_item(cell,tile.x,tile.y)
	cards.placement.port_overrides = entry.ports.duplicate()
	towers.controller.set_blocked_cells(towers.blocked_occupancy())
	var events := cards.get_node_or_null("../SpecialEvents")
	if events != null: events.undo_card_placed(entry.card)
	entries.pop_back()
	cards.add_card(entry.card)
	cards._dirty = true
	undone.emit(entry.card)

func _exit_tree() -> void:
	entries.clear()
