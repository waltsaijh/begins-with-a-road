extends Node
## Castle art: a gate toward every road into the base (Bridge has two) and the base
## upgrade looks (Level<N> / Below<N> dressing plus the recoloured stone).
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func open_gates(visual: Node3D) -> Array[String]:
	var open: Array[String] = []
	for key in ["R", "L", "B"]:
		var gate := visual.find_child("Side%sGate" % key, true, false) as Node3D
		var wall := visual.find_child("Side%sWall" % key, true, false) as Node3D
		check(gate != null and wall != null and gate.visible != wall.visible, "Side %s shows exactly one of gate / wall" % key)
		if gate != null and gate.visible: open.append(key)
	return open

func roof_color(visual: Node3D, kind := "Roof") -> Color:
	var group := visual.find_child(kind + "*", true, false) as Node3D
	var piece := group.find_child("*", true, false) as MeshInstance3D if group != null else null
	if piece == null: return Color.TRANSPARENT
	var colors: PackedColorArray = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	return colors[0]

func session_for(id: String, shop := false) -> Node:
	var level: LevelDefinition = load("res://assets/data/levels/%s.tres" % id).duplicate(true)
	level.opening_shop = shop
	var session := preload("res://scenes/level.tscn").instantiate()
	session.level = level
	add_child(session)
	for i in 30: await get_tree().process_frame
	return session

func run() -> void:
	var bridge: Node = await session_for("bridge")
	var visual: Node3D = bridge.get_node("Goal/Visual")
	check(open_gates(visual).size() == 1, "Bridge castle opens a second gate toward its other road")
	var level1 := roof_color(visual)
	check(visual.find_child("Level2Dress", true, false).visible == false, "Level 1 hides the upgrade dressing")
	var corner1 := roof_color(visual, "Stone")
	visual.set_base_level(2)
	check(visual.find_child("Level2Dress", true, false).visible and not visual.find_child("Level3Dress", true, false).visible, "Level 2 shows its dressing only")
	check(roof_color(visual, "Stone").get_luminance() < corner1.get_luminance() - 0.2, "Level 2 darkens the corner towers like an upgraded tower")
	visual.set_base_level(3)
	check(roof_color(visual).is_equal_approx(level1), "Roofs keep their colour until level 4")
	visual.set_base_level(4)
	check(visual.find_child("Level4Dress", true, false).visible and not visual.find_child("Below3Dress", true, false).is_visible_in_tree(), "Level 4 shows the crown and drops the level 2 banners")
	check(not roof_color(visual).is_equal_approx(level1), "Level 4 recolours the roofs")
	visual.set_base_level(1)
	check(roof_color(visual).is_equal_approx(level1), "Returning to level 1 restores the original roofs")
	bridge.queue_free()
	await get_tree().process_frame
	var frontier: Node = await session_for("frontier", true)
	var castle: Node3D = frontier.get_node("Goal/Visual")
	check(open_gates(castle).is_empty(), "A castle with one road keeps a single gate")
	# The real shop flow: the look changes as the upgrade starts and stays after the choice.
	var cards: Node = frontier.get_node("CardPlacement")
	var shop: Node = cards.get_node("Shop")
	cards.milestone_counts[1] = {"mortar": 2, "crossfire": 1, "sentry": 1, "ballista": 1}
	shop.open_base_upgrades()
	for i in 10: await get_tree().process_frame
	check(shop.begin_base_upgrade(), "Start the level 2 upgrade from the shop")
	check(castle.base_level == 2, "The castle changes as the base levels up")
	check(shop.upgrade_base("heavy") and castle.base_level == 2, "The choice keeps the level 2 look")
	frontier.queue_free()
	await get_tree().process_frame
	print("CASTLE_LOOKS ", JSON.stringify({"failures": failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
