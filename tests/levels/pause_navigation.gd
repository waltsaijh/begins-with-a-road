extends Node
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
class TestViewport extends SubViewport:
	signal mouse_entered
	signal mouse_exited

var failures := 0
var _viewport: SubViewport

func _ready() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count := 2) -> void:
	for i in count: await get_tree().process_frame

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	_viewport.push_input(event, true)

func click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	_viewport.push_input(motion, true)
	var click := InputEventMouseButton.new()
	click.position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_viewport.push_input(click, true)
	click.pressed = false
	_viewport.push_input(click, true)

func left(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	_viewport.push_input(event, true)

func finish_pause(hud: CanvasLayer) -> void:
	check(get_tree().paused and Engine.time_scale == 0.0, "Pause did not immediately freeze simulation")
	if hud._pause_menu_motion != null and hud._pause_menu_motion.is_running(): await hud._pause_menu_motion.finished
	if hud._cards._pause_card_motion != null and hud._cards._pause_card_motion.is_running(): await hud._cards._pause_card_motion.finished
	await frames(1)

func shield_sample(camera: Camera3D, head: Vector3, bar_size: Vector2) -> Vector2i:
	var origin := (camera.unproject_position(head)-bar_size*Vector2(0.5, 1.0)).round()
	return Vector2i(origin+Vector2(8, bar_size.y*0.5))

func is_shield_pixel(image: Image, point: Vector2i, color: Color) -> bool:
	if not Rect2i(Vector2i.ZERO, image.get_size()).has_point(point): return false
	var pixel := image.get_pixelv(point)
	return absf(pixel.r-color.r) < 0.01 and absf(pixel.g-color.g) < 0.01 and absf(pixel.b-color.b) < 0.01

func verify() -> void:
	_viewport = TestViewport.new()
	_viewport.size = Vector2i(1152, 648)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var scene := load("res://scenes/level.tscn").instantiate() as Node3D
	scene.level = scene.level.duplicate(true)
	# Projection needs an enemy immediately, independent of editable wave delays.
	scene.level.acts[0].waves[0].groups[0].start_tick = 0
	_viewport.add_child(scene)
	await frames(15)
	while scene.get_node("PortalMap").computing: await frames(1)
	var hud: CanvasLayer = scene.get_node("LevelHUD")
	var cards: Node3D = scene.get_node("CardPlacement")
	var shop: Node = cards.get_node("Shop")
	var camera: Camera3D = scene.get_node("Camera3D")
	var wave: Node = scene.get_node("EnemyWave")
	cards.select_card(0)
	var selected: int = cards.selected
	var original_hand_color: Color = cards.hand.get_node("Cards").modulate
	for speed: float in [1.0, 2.0, 4.0]:
		while hud.SPEEDS[hud.speed_index] != speed: hud.cycle_speed()
		var remaining: float = scene.timeline.progress
		hud.set_paused(true)
		check(hud.pause_requested and cards.pause_locked and not cards.towers.input_enabled and get_tree().paused and Engine.time_scale == 0.0, "Pause did not immediately freeze simulation and lock input")
		key(KEY_R)
		key(KEY_2)
		check(cards.selected == selected and cards.turns == 0, "Gameplay keys changed selection while paused")
		check(cards.place_selected(Vector3i(5, 0, 2)) == null, "Placement was allowed while paused")
		await frames(3)
		check(hud.pause_menu.modulate.a > 0.0 and hud.pause_menu.modulate.a < 1.0 and cards._pause_retraction > 0.0 and cards._pause_retraction < 1.0, "Pause presentation snapped instead of animating while simulation was frozen")
		await finish_pause(hud)
		check(get_tree().paused and Engine.time_scale == 0.0 and scene.timeline.progress == remaining, "Pause did not freeze at zero delta while preserving manual preparation")
		check(is_equal_approx(hud.pause_menu.modulate.a, 1.0), "Pause menu did not fade in while simulation was frozen")
		check(is_equal_approx(cards._pause_retraction, 1.0), "Cards did not finish retracting while paused")
		for view: Control in cards.hand.views:
			check(view.get_global_transform_with_canvas().origin.y > _viewport.size.y, "Paused hand remained visible")
		var veil: ColorRect = hud.pause_menu.get_node("WhiteVeil")
		check(veil.color.r == 1.0 and veil.color.g == 1.0 and veil.color.b == 1.0 and veil.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Authored pause veil is not a non-interactive white overlay")
		var frozen: float = scene.timeline.progress
		var size_before := camera.size
		var wheel := InputEventMouseButton.new()
		wheel.position = Vector2(500, 300)
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		_viewport.push_input(wheel, true)
		check(is_equal_approx(camera.size, size_before/pow(1.12, wheel.factor)), "Paused camera could not zoom or handled one wheel event twice")
		var focus_before: Vector3 = camera.focus
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.position = Vector2(560, 320)
		drag.relative = Vector2(60, 20)
		left(drag.position-drag.relative, true)
		_viewport.push_input(drag, true)
		left(drag.position, false)
		check(not camera.focus.is_equal_approx(focus_before), "Paused camera could not pan")
		click_at(cards.hand.views[1].get_global_transform_with_canvas()*(cards.hand.views[1].size*0.5))
		wave.controls.spawn_requested.emit()
		await frames(3)
		check(scene.timeline.progress == frozen and cards.selected == selected and not scene._wave_starting, "Camera/input during pause changed gameplay")
		hud.set_paused(false)
		check(not get_tree().paused and Engine.time_scale == 1 and CombatClock.speed(hud) == speed and not cards.pause_locked and cards.selected == selected, "Resume did not restore speed and the previous card selection")
		check(cards.hand.get_node("Cards").modulate == original_hand_color, "Resume did not restore card opacity")
		check(hud.pause_menu.visible and hud.resume_button.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Resume did not start a non-interactive menu fade-out")
		await frames(3)
		check(hud.pause_menu.modulate.a > 0.0 and hud.pause_menu.modulate.a < 1.0, "Menu fade-out snapped or used scaled game time")
		if hud._pause_menu_motion.is_running(): await hud._pause_menu_motion.finished
		check(not hud.pause_menu.visible and is_zero_approx(hud.pause_menu.modulate.a), "Pause menu did not hide at the end of its fade-out")
		check(is_zero_approx(cards._pause_retraction) and is_zero_approx(cards.hand.get_node("Cards").position.y), "Resume did not restore hand position")
	# Build an affordable shop state so transaction rejection exercises the pause lock.
	shop.available = shop._deal()
	shop.coins = 1000
	shop._refresh()
	shop.view.set_available(true)
	shop.open_shop()
	shop.view.finish_animation()
	check(shop.view.opened,"Shop is open before requesting pause")
	var coins: int = shop.coins
	var deals: int = shop.deals
	hud.set_paused(true)
	check(not shop.buy(0) and not shop.reroll() and shop.coins == coins and shop.deals == deals, "Shop changed immediately after pausing")
	await finish_pause(hud)
	check(not shop.buy(0) and not shop.reroll() and not shop.view.opened, "Pause closes the base shop and blocks transactions")
	for slot: Control in shop.view.slots:
		check(slot.get_global_transform_with_canvas().origin.y > _viewport.size.y, "Paused shop remained visible")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_viewport.get_texture().get_image().save_png(Artifacts.path("levels/pause_navigation.png"))
	var chosen: int = hud.speed_index
	hud.cycle_speed()
	check(Engine.time_scale == 0.0 and get_tree().paused and hud.speed_index == chosen, "Paused speed selection was not locked")
	key(KEY_ESCAPE)
	check(not hud.pause_requested and not get_tree().paused and Engine.time_scale == 1 and CombatClock.speed(hud) == hud.SPEEDS[hud.speed_index], "Escape failed to resume from zero delta")
	shop.close_shop()
	# Resuming during the presentation transition must stay resumed afterwards.
	hud.set_paused(true)
	await frames(1)
	hud.set_paused(false)
	await get_tree().create_timer(0.45, true, false, true).timeout
	check(not get_tree().paused and not hud.pause_requested and Engine.time_scale == 1 and CombatClock.speed(hud) == hud.SPEEDS[hud.speed_index], "Presentation transition froze a resumed game")
	# Freeze real enemies, then inspect rendered shield pixels after actual navigation.
	scene.get_node("TowerMap").combat.enabled = false
	scene._begin_wave_start()
	scene._process(2.0)
	wave._process(0.0)
	check(wave.active and not wave.living_enemies().is_empty(), "Could not prepare enemies for paused shield projection")
	var unit: Node3D = wave.living_enemies()[0]
	unit.add_shield(20.0)
	var frozen_position := unit.global_position
	var spawned: int = wave.spawned
	var walk_phase: float = wave.visuals._poses[0].walk_phase
	hud.set_paused(true)
	await finish_pause(hud)
	check(wave.spawned == spawned and unit.global_position == frozen_position and wave.visuals._poses[0].walk_phase == walk_phase, "Spawning, movement or animation advanced after the pause request")
	var slot: int = wave.visuals._slots[unit]
	var head: Vector3 = wave.visuals.head_positions[slot]
	camera.focus = head
	camera.size = 8.0
	camera.update_pose()
	var overlay: Control = wave.visuals.status_overlay
	check(overlay.can_process(), "Status overlay stopped projecting while gameplay was paused")
	var bar_size: Vector2 = overlay.appearance.size
	var shield_color: Color = overlay.appearance.get_node("Shield").color
	shield_color = shield_color.lerp(Color.WHITE, hud.pause_menu.get_node("WhiteVeil").color.a)
	await frames(3)
	check(overlay.batch.multimesh.visible_instance_count > 0, "The frozen shielded enemy submitted status geometry")
	var old_pixel := shield_sample(camera, head, bar_size)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(is_shield_pixel(_viewport.get_texture().get_image(), old_pixel, shield_color), "Shield bar did not appear above the frozen enemy")
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = Vector2(620, 340)
	motion.relative = Vector2(120, 40)
	left(motion.position-motion.relative, true)
	_viewport.push_input(motion, true)
	left(motion.position, false)
	await frames(3)
	var moved_pixel := shield_sample(camera, head, bar_size)
	check(moved_pixel.distance_to(old_pixel) > 50, "Camera pan did not move the shield projection")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := _viewport.get_texture().get_image()
		check(is_shield_pixel(image, moved_pixel, shield_color) and not is_shield_pixel(image, old_pixel, shield_color), "Paused shield bar stayed at its old screen position after panning")
	var zoom := InputEventMouseButton.new()
	zoom.position = motion.position
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	_viewport.push_input(zoom, true)
	await frames(3)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := _viewport.get_texture().get_image()
		check(is_shield_pixel(image, shield_sample(camera, head, bar_size), shield_color), "Paused shield bar did not follow zoom")
		image.save_png(Artifacts.path("levels/paused_enemy_navigation.png"))
	check(unit.global_position == frozen_position and get_tree().paused and Engine.time_scale == 0, "Reprojecting shield bars advanced gameplay")
	hud.set_paused(false)
	print("PAUSE_NAVIGATION_CHECK:"+JSON.stringify({"failures": failures, "immediate_pause_at_1x_2x_4x": true, "immediate_input_lock": true, "paused_zoom_and_pan": true, "shield_pixels_checked": DisplayServer.get_name() != "headless", "menu_fades": true, "shop_locked": true, "resume_selection": true, "rapid_toggle": true}))
	get_tree().quit(1 if failures else 0)
