extends CanvasLayer
## Presentation only; action IDs are interpreted by the lesson controller.
signal action_requested(id: StringName, revision: int)
var revision := 0
var blocker: Control
var actions: HFlowContainer
var _motion: Tween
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
	rows.get_node("Body").text = body
	rows.get_node("Keys").hide()
	rows.get_node("Progress").hide()
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	for entry: Dictionary in buttons:
		var button := Button.new()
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

func set_action_enabled(id: StringName, enabled: bool) -> void:
	# The final/first button is always the step's Continue action.
	if id == &"continue" and actions.get_child_count() > 0:
		actions.get_child(0).disabled = not enabled

func _fit() -> void:
	if not is_node_ready(): return
	var viewport_size := get_viewport().get_visible_rect().size
	panel.scale = Vector2.ONE*minf(0.9,maxf(0.65,viewport_size.y/680.0))
	panel.position = Vector2(24,96)
	panel.size = Vector2(minf(420,(viewport_size.x-48)/panel.scale.x),0)
	panel.custom_minimum_size.x = panel.size.x
