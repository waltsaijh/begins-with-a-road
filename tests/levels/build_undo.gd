extends Node
## Replays real viewport input through the camera's deferred click arbitration.
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Cards = preload("res://tests/fixtures/card_fixture.gd")
class TestViewport extends SubViewport:
	signal mouse_entered
	signal mouse_exited
var view: SubViewport
var checks := 0
var failures: Array[String] = []

func _ready() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)

func frames(count := 3) -> void:
	for i in count: await get_tree().process_frame

func button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_RIGHT
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if pressed else 0
	event.pressed = pressed
	view.push_input(event, true)

func right_click(point: Vector2) -> void:
	button(point, true)
	button(point, false)
	await frames()

func verify() -> void:
	view = TestViewport.new()
	view.size = Vector2i(1152, 648)
	add_child(view)
	var level := Fixture.level("")
	var terrain := level.terrain.instantiate() as GridMap
	for x in 9:
		for z in 9: terrain.set_cell_item(Vector3i(x,0,z),3)
	terrain.get_node("Goal").position = terrain.map_to_local(Vector3i(8,0,8))
	level.terrain = PackedScene.new()
	level.terrain.pack(terrain)
	terrain.free()
	var session := preload("res://scenes/level.tscn").instantiate()
	session.level = level
	session.get_node("CardPlacement").cards = Cards.starting_hand()
	view.add_child(session)
	await frames(12)
	for i in 180:
		if not session.get_node("PortalMap").computing: break
		await frames(1)
	var towers: Node = session.get_node("TowerMap")
	var cards: Node = session.get_node("CardPlacement")
	var camera: Camera3D = session.get_node("Camera3D")
	var map: GridMap = session.get_node("TileMap")
	var shop: Node = cards.get_node("Shop")
	var cell := Vector3i(3,0,3)
	var ground := Vector3i(5,0,4)
	var tower: Node3D = towers.place_tower(cell)
	check(tower != null, "Fixture has an existing tower on a valid alternate road")
	if tower == null:
		get_tree().quit(1)
		return
	await frames()
	var tower_point := camera.unproject_position(map.to_global(map.map_to_local(cell)))
	var ground_point := camera.unproject_position(map.to_global(map.map_to_local(ground)))
	check(cards.placement.pick_cell(tower_point) == cell and cards.placement.pick_cell(ground_point) == ground, "Camera picks the intended tower and ground cells")
	var history: Node = cards.build_history
	check(not history.available(), "Empty history")
	var original: Dictionary = history.capture().ground
	var coins: int = shop.coins
	var reinforcement := Cards.card("corner")
	cards.add_card(reinforcement)
	cards.select_card(cards.cards.find(reinforcement))
	check(cards.place_selected(cell) == tower and tower.level == 2,"Upgrade an existing tower as the only action this round")
	await frames()
	check(history.button.visible and history.available(),"A standalone upgrade exposes Undo")
	history.undo()
	check(tower.level == 1 and cards.cards.has(reinforcement) and history.capture().ground == original,"Undo keeps the tower in place and returns the exact upgrade card")
	cards.cards.erase(reinforcement)
	cards.hand.set_cards(cards.cards)
	cards.select_card(0)
	var placed: Node3D = cards.place_selected(Vector3i(9,0,4))
	check(placed != null, "Place card")
	await frames()
	check(history.available() and history.button.visible, "Undo shown")
	history.undo()
	await frames()
	check(not is_instance_valid(placed) and towers.towers.size() == 1, "Remove only new tower")
	check(history.capture().ground == original and shop.coins == coins and cards.cards.size() == 3, "Restore terrain and card")
	check(not history.available() and not history.button.visible, "Hide empty history")
	var events: Node = session.get_node("SpecialEvents")
	var gem := BuildCard.new()
	gem.special = load("res://assets/data/events/cards/large_gem.tres")
	gem.event_batch = 999
	events.batches[999] = {"remaining":1,"damage_bonus":0.2,"wave_gold":2,"incomplete_multiplier":1.0}
	cards.add_card(gem)
	cards.select_card(cards.cards.size()-1)
	check(cards.place_selected(Vector3i(3,0,5)) != null, "Place special terrain card")
	check(events.batches[999].remaining == 0 and events.wave_gold_bonus == 2, "Batch reward applied")
	history.undo()
	await frames()
	check(events.batches[999].remaining == 1 and events.wave_gold_bonus == 0 and is_zero_approx(events._gem_bonus), "Undo reverses batch reward")
	check(towers.special_occupied.is_empty() and history.capture().ground == original, "Undo special occupancy and terrain")
	# Remove the returned fixture gem before the tower-only sequence.
	cards.cards.erase(gem)
	cards.hand.set_cards(cards.cards)
	cards.select_card(0)
	check(cards.place_selected(Vector3i(4,0,4)) != null, "First placement")
	cards.select_card(0)
	check(cards.place_selected(Vector3i(6,0,4)) != null, "Second placement")
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.ctrl_pressed = true
	key.pressed = true
	view.push_input(key,true)
	await frames()
	check(history.entries.size() == 1 and towers.towers.size() == 2, "Ctrl Z undoes latest")
	history.undo()
	await frames()
	check(history.capture().ground == original and cards.cards.size() == 3, "LIFO restores original")
	cards.select_card(0)
	check(cards.place_selected(Vector3i(4,0,4)) != null, "Placement before wave")
	cards._on_wave_started()
	check(not history.available() and history.entries.is_empty(), "Combat clears history")
	cards._on_wave_finished()
	history.undo()
	check(towers.towers.size() == 2 and not history.available(), "Cannot undo previous wave")
	session.queue_free()
	await frames()
	print("BUILD_UNDO "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
