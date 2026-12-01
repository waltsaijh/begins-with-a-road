extends SubViewportContainer
## Codex owns this viewport. The paused level keeps its own world and camera.
signal closed
var viewport: SubViewport
var demo: Node3D
var dialogue: CanvasLayer
var _saved_scale := 1.0
var _open := false

func setup(definition: TowerDefinition) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	_saved_scale = Engine.time_scale
	_open = true
	# The tree remains paused. Only this ALWAYS subtree runs the demonstration.
	Engine.time_scale = 1.0
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.handle_input_locally = true
	viewport.size = Vector2i(size)
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	var camera := Camera3D.new()
	camera.set_script(preload("res://scripts/camera/map_camera.gd"))
	camera.size = 13.5
	viewport.add_child(camera)
	var sky := WorldEnvironment.new()
	sky.environment = preload("res://assets/data/rendering/level_environment.tres")
	viewport.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-25,0)
	sun.light_color = Color(1,0.94,0.85)
	sun.light_energy = 0.8
	viewport.add_child(sun)
	demo = preload("res://scripts/tutorial/tower_demonstration.gd").new()
	viewport.add_child(demo)
	demo.setup(camera,definition,true)
	dialogue = preload("res://scenes/tutorial/tutorial_overlay.tscn").instantiate()
	viewport.add_child(dialogue)
	dialogue.set_context(&"demo")
	dialogue.present(definition.localized_name(),tr("campaign.tower."+definition.name_key.get_slice(".",1))+"\n\n"+tr("campaign.demo.controls"),[
		{"id":&"return","label":"campaign.demo.return"},
		{"id":&"replay","label":"campaign.demo.replay"}],false)
	dialogue.action_requested.connect(func(id: StringName,_revision: int):
		if id == &"return": close()
		elif id == &"replay": demo.replay())

func _process(_delta: float) -> void:
	if not _open or not is_instance_valid(dialogue): return
	var progress: Label = dialogue.get_node("Panel/Margin/Rows/Progress")
	progress.text = tr("campaign.demo.retry") if demo.failed else demo.status_text()
	progress.visible = not progress.text.is_empty()

func close() -> void:
	if not _open: return
	_shutdown()
	closed.emit()

func _shutdown() -> void:
	if not _open: return
	_open = false
	Engine.time_scale = _saved_scale
	if is_instance_valid(viewport): viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(demo): demo.close()
	process_mode = Node.PROCESS_MODE_DISABLED
	hide()

func _exit_tree() -> void:
	_shutdown()
