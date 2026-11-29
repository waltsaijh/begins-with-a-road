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
	var changes := [0]
	towers.towers_changed.connect(func(): changes[0] += 1)
	var coins: int = shop.coins
	var count: int = cards.cards.size()
	await right_click(tower_point)
	check(is_instance_valid(tower) and towers.occupied.has(Vector2i(cell.x,cell.z)), "Unselected right click must not remove a tower")
	await right_click(ground_point)
	check(not towers.occupied.has(Vector2i(ground.x,ground.z)), "Unselected right click must not create a free sentry")
	check(changes[0] == 0 and cards.cards.size() == count and shop.coins == coins, "Idle right clicks do not change towers, cards or coins")
	cards.select_card(0)
	var turns: int = cards.turns
	await right_click(ground_point)
	check(cards.selected == 0 and cards.turns == posmod(turns+1,4), "Right click still rotates a held tower card once")
	cards.select_card(-1)
	# These transitions used to re-enable the legacy tower editing path.
	cards.set_pause_locked(true,0.0)
	cards.set_pause_locked(false,0.0)
	shop.open_shop()
	shop.close_shop()
	shop.view.finish_animation()
	await frames()
	var previous: int = changes[0]
	await right_click(ground_point)
	check(changes[0] == previous, "Cancelling a card, resuming and closing the shop cannot enable raw tower editing")
	var spell := BuildCard.new()
	spell.spell = load("res://assets/data/spells/shot.tres")
	cards._on_wave_started()
	cards.cards.append(spell)
	cards.hand.append_card(spell)
	cards.select_card(cards.cards.size()-1)
	check(cards.selected >= 0, "Spell can be selected for cancel verification")
	await right_click(ground_point)
	check(cards.selected == -1 and cards.cards.has(spell) and spell.quantity == 1, "Right click cancels a spell without consuming it")
	cards._on_wave_finished()
	previous = changes[0]
	await right_click(ground_point)
	check(changes[0] == previous, "Returning to preparation cannot enable raw tower editing")
	var angle: float = camera.azimuth
	previous = changes[0]
	var start := camera.unproject_position(camera.focus)+Vector2(160,0)
	var end := camera.unproject_position(camera.focus)+Vector2(0,160)
	button(start,true)
	var motion := InputEventMouseMotion.new()
	motion.position = end
	motion.relative = end-start
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	view.push_input(motion,true)
	camera._advance_orbit(.1)
	button(end,false)
	await frames()
	check(not is_equal_approx(camera.azimuth,angle) and changes[0] == previous, "Right drag still orbits without changing towers")
	session.queue_free()
	await frames()
	print("TOWER_POINTER_INPUT "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
