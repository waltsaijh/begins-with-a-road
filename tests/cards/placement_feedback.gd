extends Node
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Snapshot = preload("res://scripts/navigation/road_graph_snapshot.gd")
var failures: Array[String] = []
var checks := 0

func _ready() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)
func frames(count := 3) -> void:
	for i in count: await get_tree().process_frame
func card(id := "sentry", roads: Array[Vector2i] = []) -> BuildCard:
	var preset := TilePreset.new()
	preset.road_offsets = roads
	return BuildCard.from_parts(load("res://assets/data/towers/"+id+".tres"),preset)
func rejected(cards: Node, build: BuildCard, cell: Vector3i, fragment: String) -> void:
	check(cards.add_card(build),"Add rejection fixture card")
	cards.select_card(cards.cards.size()-1,false)
	var count: int = cards.cards.size()
	check(cards.place_selected(cell) == null,"Invalid construction is rejected")
	check(cards.cards.size() == count and cards.selected == count-1,"Rejection retains the card and selection")
	check(cards.placement_notice.visible and cards.placement_notice.text.contains(fragment),"Player sees the specific failure reason: "+fragment)
	check(cards.placement_notice.mouse_filter == Control.MOUSE_FILTER_IGNORE,"Failure text cannot block the next placement")

func run() -> void:
	TranslationServer.set_locale("zh_TW")
	var level := Fixture.level("")
	level.opening_shop = true
	var terrain: GridMap = level.terrain.instantiate()
	Fixture.endpoint(terrain,Fixture.Start,Vector2i(2,0),"Start2")
	level.terrain = PackedScene.new()
	level.terrain.pack(terrain)
	terrain.free()
	var session := preload("res://scenes/level.tscn").instantiate()
	session.level = level
	add_child(session)
	await frames(40)
	var cards: Node = session.get_node("CardPlacement")
	var towers: Node = session.get_node("TowerMap")
	var map: GridMap = session.get_node("TileMap")
	var portal: Node = session.get_node("PortalMap")
	var starts: Array[Vector2i] = portal.terminal_cells().slice(1)
	check(starts.size() == 2,"Fixture loads two real entrances")
	rejected(cards,card(),Vector3i(4,0,0),"唯一道路")
	rejected(cards,card("barracks"),Vector3i(3,0,3),"兵營需要放在已有地塊")
	var support: Array[Vector3i] = [Vector3i(3,0,1)]
	cards.placement.add_cells(support)
	check(towers.place_tower(support[0]) != null,"Existing building fixture is valid")
	rejected(cards,card("ballista"),support[0],"重疊")
	cards.select_card(-1)
	check(not cards.placement_notice.visible,"Cancelling selection clears the old reason")
	for start in starts:
		var build := card("sentry",[Vector2i.UP])
		var at := Vector3i(start.x,0,start.y+1)
		var plan: Dictionary = towers.construction_plan([{"card":build,"anchor":at,"turns":0}])
		check(plan.ok,"Card ground may overlap an entrance: "+str(plan.error))
		check(not plan.ground.has(start) and not plan.ports.has(start),"Entrance covers the card ground without receiving its authored port overrides")
		cards.preview.show_at(map,build,at,0,true)
		check(not start in cards.preview.displayed_ground,"Preview leaves the entrance visible")
		check(cards.add_card(build),"Add entrance-overlap card")
		cards.select_card(cards.cards.size()-1,false)
		check(cards.place_selected(at) != null,"Entrance-overlap card commits through normal hand placement")
		check(not cards.placement_notice.visible and cards.selected == -1,"Successful placement clears failure feedback")
		check(not towers.blocked_occupancy().has(start) and Snapshot.connects_terminals(Snapshot.capture(map,towers.blocked_occupancy()),portal.terminal_cells()),"All entrances retain a route to the base")
	rejected(cards,card("ballista"),Vector3i.ZERO,"不能占用出生點")
	rejected(cards,card(),Vector3i(7,0,0),"不能占用出生點")
	cards.placement_notice._started_at -= 3000
	cards.placement_notice._process(0)
	check(not cards.placement_notice.visible and not cards.placement_notice.is_processing(),"Failure message expires without keeping a process loop")
	session.queue_free()
	await frames()
	print("PLACEMENT_FEEDBACK "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
