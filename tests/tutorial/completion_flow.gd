extends SceneTree
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
var failures: Array[String] = []
var checks := 0
var _start := 0

func _initialize() -> void:
	_start = Time.get_ticks_msec()
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message); push_error(message)

func frames(count := 3) -> void:
	for i in count: await process_frame

func until(predicate: Callable, budget := 1200) -> bool:
	for i in budget:
		if predicate.call(): return true
		await process_frame
	return predicate.call()

func click(button: Control) -> void:
	var point := button.get_global_transform_with_canvas()*(button.size*0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)
	await frames()

func complete(level: Node) -> void:
	# This file isolates real result actions and transitions; intro.gd covers all waves.
	level.current_wave = level.level.wave_count()
	level._end_run(true)
	await frames()
	check(level.finished and not level.tutorial.overlay.visible,"First-level victory hides guidance")
	check(level.run_status.next_map != null and level.run_status.next_map.id == "frontier","First-level next action targets Frontier")
	check(level.run_status.column.get_node("NextLevel").visible and level.run_status.column.get_node("Restart").visible,"First level uses ordinary next/restart result actions")

func verify() -> void:
	root.size = Vector2i(1280,800)
	root.get_node("LevelProgress").load_progress(Artifacts.path("tutorial_campaign/completion_flow.cfg"))
	root.get_node("LevelProgress")._completed.clear()
	LevelLaunch.select(load("res://assets/data/levels/tutorial.tres"))
	change_scene_to_file("res://scenes/level.tscn")
	await frames(15)
	check(current_scene.tutorial.stage == &"mode","Formal catalog launch offers guidance choice")
	await click(current_scene.tutorial.overlay.actions.get_node("skip"))
	check(not current_scene.tutorial.guided and current_scene.tutorial.can_start_wave(),"Actual mode button skips guidance")
	await complete(current_scene)
	var old: WeakRef = weakref(current_scene)
	await click(current_scene.run_status.column.get_node("Restart"))
	await frames(15)
	check(old.get_ref() == null and current_scene.level.progress_id() == "tutorial","Restart replaces the old scene with first level")
	check(current_scene.current_wave == 0 and current_scene.tutorial.stage == &"mode" and not current_scene.tutorial.supplies_granted and current_scene.get_node("CardPlacement").cards.is_empty(),"Restart restores the empty opening hand and full/skip choice")
	await click(current_scene.tutorial.overlay.actions.get_node("full"))
	check(current_scene.tutorial.stage == &"alarm","Replay can choose full guidance after skipped run")
	await complete(current_scene)
	old = weakref(current_scene)
	await click(current_scene.run_status.column.get_node("NextLevel"))
	check(await until(func(): return current_scene != null and current_scene.get("level") != null and current_scene.level.progress_id() == "frontier" and not root.get_node("ScreenTransition").active),"Actual next button enters the unlocked second level")
	check(old.get_ref() == null and current_scene.get("tutorial") == null,"Next level has no first-level director or locks")
	current_scene.get_node("LevelHUD").set_paused(true)
	current_scene.get_node("LevelHUD").request_return_home()
	check(await until(func(): return current_scene != null and current_scene.scene_file_path == "res://scenes/menus/main_menu.tscn" and not root.get_node("ScreenTransition").active),"Pause return-home completes after first-to-second transition")
	LevelLaunch.select(load("res://assets/data/levels/tutorial.tres"))
	change_scene_to_file("res://scenes/level.tscn")
	await frames(15)
	check(current_scene.tutorial.stage == &"mode" and current_scene.get_node("TowerMap").towers.is_empty() and not paused,"Reentering first level resets mode and gameplay state")
	var output := {"checks":checks,"failures":failures,"elapsed_ms":Time.get_ticks_msec()-_start}
	FileAccess.open(Artifacts.path("tutorial_campaign/completion_%d.json" % Time.get_unix_time_from_system()),FileAccess.WRITE).store_string(JSON.stringify(output,"\t"))
	print("COMPLETION_RESULT ",JSON.stringify(output))
	current_scene.queue_free()
	await frames()
	quit(0 if failures.is_empty() else 1)
