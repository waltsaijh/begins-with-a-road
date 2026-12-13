extends Node
var failures: Array[String] = []
var cues := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

var showcase := false

func _ready() -> void:
	showcase = DisplayServer.get_name() != "headless" or "--verify-showcase" in OS.get_cmdline_user_args()
	if showcase: run_showcase.call_deferred()
	else: run.call_deferred()

func _input(event: InputEvent) -> void:
	if showcase and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene.call_deferred()

func _exit_tree() -> void:
	if showcase: GameAudio.play_default()

func run_showcase() -> void:
	var cells: Array[Vector2i] = []
	for x in 17:
		for row in [0,6,12]: cells.append(Vector2i(x,row))
	for z in range(1,6):
		cells.append(Vector2i(16,z))
		cells.append(Vector2i(0,z+6))
	var sentries := [Vector2i(4,-1),Vector2i(15,3),Vector2i(9,7),Vector2i(3,11)]
	cells.append_array(sentries)
	var scene := preload("res://tests/fixtures/portal_fixture.gd").scene_for(cells,Vector2i.ZERO,Vector2i(16,12))
	var wave: Node = scene.get_node("EnemyWave")
	wave.auto_start = false
	wave.show_button = false
	var boss := WaveSpawnGroup.new()
	boss.troop = preload("res://assets/data/troops/ravager.tres")
	boss.start_tick = 8
	boss.enemy_count = 1
	var recipe := WaveDefinition.new()
	recipe.groups = [boss]
	recipe.boss_min_route_length = 50
	wave.definition = recipe
	scene.get_node("Camera3D").size = 24.0
	add_child(scene)
	for layer in scene.get_node("CardPlacement").find_children("*","CanvasLayer",true,false): layer.hide()
	var towers: Node = scene.get_node("TowerMap")
	towers.combat.enabled = false
	for pad: Vector2i in sentries:
		while scene.get_node("PortalMap").computing: await get_tree().process_frame
		check(towers.place_tower(Vector3i(pad.x,0,pad.y)) != null,"Showcase sentry placement")
		await get_tree().process_frame
	wave.wave_started.connect(GameAudio.begin_wave)
	wave.boss_approaching.connect(GameAudio.play_boss)
	wave.wave_finished.connect(GameAudio.play_default)
	var laps := 0
	while is_inside_tree():
		while not wave.start_wave(): await get_tree().process_frame
		var enemy: Node3D = await wave.enemy_spawned
		check(enemy.route.length >= 50,"Showcase route provides a long march")
		if laps == 1 and "--verify-showcase" in OS.get_cmdline_user_args():
			print("BOSS_SHOWCASE route=",enemy.route.length," second appearance, failures=",failures)
			get_tree().quit(0 if failures.is_empty() else 1)
			return
		await wave.wave_finished
		await get_tree().process_frame
		check(wave.completed == wave.spawned and wave.completed > 1,"Showcase boss and its summoned soldiers reach the castle")
		laps += 1
		await get_tree().create_timer(2.5).timeout

func run() -> void:
	for failure in preload("res://tests/enemies/boss_route_selection.gd").run(): check(false,failure)
	var cells: Array[Vector2i] = []
	for x in 14: cells.append(Vector2i(x,0))
	var terrain := cells.duplicate()
	terrain.append_array([Vector2i(4,-1),Vector2i(9,-1)])
	var scene := preload("res://tests/fixtures/portal_fixture.gd").scene_for(terrain,cells.front(),cells.back())
	var wave: Node = scene.get_node("EnemyWave")
	var camera: Camera3D = scene.get_node("Camera3D")
	var visual: Node = scene.get_node("TileVisuals")
	visual.opening_drop = true
	wave.auto_start = false
	wave.show_button = false
	var boss := WaveSpawnGroup.new()
	boss.troop = preload("res://assets/data/troops/ravager.tres")
	boss.enemy_count = 1
	boss.start_tick = 8
	var soldier := WaveSpawnGroup.new()
	soldier.troop = TroopCatalog.find("soldier")
	soldier.enemy_count = 1
	soldier.start_tick = 40
	var definition := WaveDefinition.new()
	definition.groups = [boss,soldier]
	wave.definition = definition
	add_child(scene)
	for layer in scene.get_node("CardPlacement").find_children("*","CanvasLayer",true,false): layer.hide()
	for i in 5: await get_tree().process_frame
	var start := Vector3i.ZERO
	var goal := Vector3i(13,0,0)
	check(visual.jobs.has(start) and visual.jobs.has(goal) and visual.jobs[start].age < visual.jobs[goal].age,"Opening tiles fall outward from base")
	check(preload("res://tests/maps/tile_enclosure.gd").sealed(visual.jobs[goal].model.mesh),"Opening drop uses an enclosed foundation")
	visual.finish()
	var controller: Node = scene.get_node("PortalMap")
	var towers: Node = scene.get_node("TowerMap")
	check(towers.place_tower(Vector3i(4,0,-1)) != null and towers.place_tower(Vector3i(9,0,-1)) != null,"Two sentries flank the approach")
	for i in 5: await get_tree().process_frame
	var defended := Vector2i(6,0)
	controller.tile_parameters.get_tile(defended).num_towers_around = 4
	var original_focus: Vector3 = camera.focus
	var original_size := camera.size
	wave.wave_started.connect(GameAudio.begin_wave)
	wave.boss_approaching.connect(func():
		cues += 1
		GameAudio.play_boss())
	wave.wave_finished.connect(GameAudio.play_default)
	check(wave.start_wave(),"Boss wave starts")
	var route: Dictionary = wave._pending[0].route
	check(route.cells.has(Vector2(defended)) and Vector2i(route.cells[-1]) == cells.back(),"Boss traverses the defended road and reaches goal")
	check(route.length >= definition.boss_min_route_length and Vector2(route.center).distance_to(Vector2(cells.back())) >= definition.boss_min_goal_distance,"Boss spawn respects both base-distance limits")
	check(Vector2i(wave._pending[1].route.cells[0]) == cells.front() and wave._pending[1].spawn_tick == soldier.start_tick,"Ordinary group retains its entrance and timing")
	var original_tiles: int = controller.map.get_used_cells().size()
	await wave.boss_approaching
	check(wave.spawned == 0 and cues == 1 and GameAudio._desired.resource_path == GameAudio.BOSS_THEME,"The approach and its music precede the scheduled spawn")
	var enemy: Node3D = await wave.enemy_spawned
	check(camera.size < original_size and camera.focus.distance_to(enemy.waypoints[0]+Vector3.UP*0.9) < 0.1,"Camera has moved into a close shot of the committed clearing before the descent")
	var model: Node3D = wave.visuals._appearances[0].instance
	var arrival := model.get_node("Arrival") as AnimationPlayer
	var head := model.get_node("Rig/Head") as Node3D
	check(not arrival.is_playing(),"The head and sound are held during the drop")
	check(enemy.global_position.y > enemy.waypoints[0].y+4.0 and enemy.waypoints[0] != scene.get_node("Start").global_position,"Boss starts above the clearing")
	check(wave._boss_ground.get_child_count() == 10 and controller.map.get_used_cells().size() == original_tiles,"Connector and nine tiles leave ordinary navigation intact")
	check(preload("res://tests/maps/tile_enclosure.gd").sealed(wave._boss_ground.get_child(0).mesh),"Boss clearing also falls as an enclosed tile")
	await enemy.landed
	check(enemy.global_position.distance_to(enemy.waypoints[0]) < 0.1 and wave.has_node("ImpactDebris"),"Landing emits debris at the clearing")
	check(camera._shake != null,"Landing triggers camera shake")
	check(arrival.current_animation == &"landing_roar" and arrival.is_playing(),"Touchdown starts the authored landing animation")
	var clip := arrival.get_animation(&"landing_roar")
	var thud := clip.find_track(^"Arrival/Impact",Animation.TYPE_AUDIO)
	var voice := clip.find_track(^"Arrival/Voice",Animation.TYPE_AUDIO)
	check(thud >= 0 and is_zero_approx(clip.track_get_key_time(thud,0)) and clip.audio_track_get_key_stream(thud,0).get_length() > 1.0,"Heavy impact plays on the touchdown frame")
	check(voice >= 0 and is_equal_approx(clip.track_get_key_time(voice,0),0.375) and clip.audio_track_get_key_stream(voice,0).get_length() > 3.0,"Roar follows the impact with room for the attack")
	await get_tree().create_timer(0.20).timeout
	check(camera._roar_screen == null or not camera._roar_screen.visible,"The blur waits for the roar after impact")
	await get_tree().create_timer(0.68).timeout
	check(camera._roar_screen != null and camera._roar_screen.visible,"Voice triggers the visible wave")
	check(head.quaternion.angle_to(Quaternion.IDENTITY) > deg_to_rad(20.0) and camera.size < original_size,"The raised head swings while the shot is still close")
	await arrival.animation_finished
	check(not camera._roar_screen.visible and is_zero_approx(camera.h_offset) and is_zero_approx(camera.v_offset),"Voice leaves no blur or camera offset")
	check(head.quaternion.angle_to(Quaternion.IDENTITY) < 0.01 and camera.focus.is_equal_approx(original_focus) and is_equal_approx(camera.size,original_size),"The head settles and the player's original view is restored")
	enemy.take_damage(999999.0)
	check(wave.active and wave._pending.size() == 1,"Boss death preserves later regular group")
	wave._process(float(soldier.start_tick)*WaveSpawnGroup.TICK_SECONDS)
	wave.visuals.units[0].take_damage(999999.0)
	check(not wave.active and wave._boss_ground == null,"Clearing leaves with the completed wave")
	definition.boss_min_goal_distance = 20.0
	boss.start_tick = 20
	CombatClock.set_speed(get_viewport(),4.0)
	check(wave.start_wave(),"Wave supports a larger authored base-distance limit")
	var extended: Dictionary = wave._pending[0].route
	check(extended.connectors.size() > 1 and Vector2(extended.center).distance_to(Vector2(cells.back())) >= 20.0,"Larger minimum extends the approach without relaxing distance")
	wave._process(0.1)
	check(cues == 1,"Fast forward waits until the boss enters the advance warning window")
	wave._process(0.13)
	check(cues == 2 and wave.spawned == 0,"Fast forward still gives a real-time lead before spawn")
	get_tree().paused = true
	var paused_focus: Vector3 = camera.focus
	for i in 3: await get_tree().process_frame
	check(camera.focus.is_equal_approx(paused_focus) and wave.spawned == 0,"Pausing also freezes the camera move")
	get_tree().paused = false
	wave._process(1.25)
	for cell: Vector2i in extended.connectors:
		check(controller.map.get_cell_item(Vector3i(cell.x,0,cell.y)) >= 0 or wave._boss_tiles.has(cell),"Every missing extended connector gets a visible tile")
	check(controller.map.get_used_cells().size() == original_tiles,"Extended approach does not rewrite ordinary navigation")
	wave.abort_wave()
	CombatClock.set_speed(get_viewport(),1.0)
	await get_tree().create_timer(0.7).timeout
	check(wave._boss_ground == null and camera.focus.is_equal_approx(original_focus) and is_equal_approx(camera.size,original_size),"Aborting the drop clears the approach and restores the camera")
	camera.size = 4.0
	camera.frame_boss_landing(original_focus+Vector3.RIGHT,0.1)
	await get_tree().create_timer(0.15).timeout
	check(camera.size <= 4.0,"A player already in close never gets pushed out for the entrance")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	camera.handle_navigation_input(wheel)
	var manual_size := camera.size
	camera.release_boss_frame()
	check(camera._boss_frame == null and manual_size < 4.0,"A player zoom gesture takes ownership of the shot")
	await finish(scene)

func finish(scene: Node) -> void:
	GameAudio.play_default()
	scene.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("BOSS_ARRIVAL failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
