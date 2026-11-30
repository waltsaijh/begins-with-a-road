extends SceneTree
## 3×3 terrain mountains behave like pre-built towers. The formal Frontier has no
## mountains (removed on request); a test copy of its terrain with the original two
## pillars (tests/levels/fixtures/frontier_mountains.tscn) checks that both register,
## towers cannot overlap them, card roads crossing them are clipped, they are not
## towers (no upgrade/removal), expansion paths avoid them, authoring errors are
## reported, and other levels sharing the base TileMap stay mountain-free.
## Rendered run saves .godot/test-results/levels/mountains/frontier.png.
const FIXTURE := "res://tests/levels/fixtures/frontier_mountains.tscn"
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
const Layout = preload("res://scripts/map/terrain/terrain_layout.gd")
const Planner = preload("res://scripts/levels/expansion/spawn_expansion_planner.gd")
const Search = preload("res://scripts/map/tile/road_construction_search.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	verify.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func open(level: LevelDefinition) -> Node:
	var scene: Node = load("res://scenes/level.tscn").instantiate()
	scene.level = level
	root.add_child(scene)
	current_scene = scene
	for i in 40: await process_frame
	return scene

func close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	await process_frame

func verify() -> void:
	root.size = Vector2i(1152, 648)
	var formal: LevelDefinition = load("res://assets/data/levels/frontier.tres")
	check(formal.endpoint_layout().mountains.is_empty(), "The formal Frontier terrain has no mountains")
	var frontier: LevelDefinition = formal.duplicate()
	frontier.terrain = load(FIXTURE)
	var layout := frontier.endpoint_layout()
	check(frontier.configuration_error().is_empty() and layout.mountains.size() == 2, "Fixture terrain authors two mountains without errors")
	var scene := await open(frontier)
	var towers: Node = scene.get_node("TowerMap")
	var portal: Node = scene.get_node("PortalMap")
	var mountain_cells: Array[Vector2i] = []
	for item: Dictionary in layout.mountains: mountain_cells.append_array(item.cells)
	check(mountain_cells.size() == 18 and towers.obstacles.size() == 18, "Each mountain occupies exactly 3×3 cells")
	var all_blocked := true
	for pos in mountain_cells:
		if not towers.occupied.has(pos) or towers.occupied[pos] is DefenseTower or not portal.blocked_cells.has(pos): all_blocked = false
	check(all_blocked, "Mountain cells are occupied and blocked like a tower, but are not DefenseTowers")
	check(scene.get_node_or_null("Mountain1") != null and scene.get_node_or_null("Mountain2") != null, "Both mountain models are placed in the level")
	check(towers.towers.is_empty(), "Mountains do not count as towers (relics, sabotage, hover)")
	var centre: Vector2i = layout.mountains[0].cells[4]
	check(towers.upgrade_target(Vector3i(centre.x, 0, centre.y)) == null and not towers.remove_tower(Vector3i(centre.x, 0, centre.y)), "A mountain cannot be upgraded or removed")
	# Every real tower card: a footprint on the mountain is rejected; roads over it are clipped.
	var rejected := false
	var clipped := false
	for id in ["sentry", "ballista", "mortar", "crossfire", "broadside", "barracks"]:
		var definition: TowerDefinition = load("res://assets/data/towers/%s.tres" % id)
		for candidate in definition.preset_candidates():
			var card := BuildCard.from_parts(definition, candidate.resolve_preset())
			for turns in 4:
				for dz in range(-4, 5):
					for dx in range(-4, 5):
						var anchor := centre+Vector2i(dx, dz)
						var on_body := card.tower_cells(anchor, turns).any(func(p): return p in mountain_cells)
						if on_body and not rejected:
							var error: String = towers.validate_card(card, Vector3i(anchor.x, 0, anchor.y), turns)
							rejected = error.contains("山")
						var road_hits: Array = card.road_cells(anchor, turns).filter(func(p): return p in mountain_cells and not p in card.tower_cells(anchor, turns))
						if not on_body and not road_hits.is_empty() and not clipped:
							var ground: Array[Vector2i] = towers.card_ground(card, anchor, turns)
							clipped = road_hits.all(func(p): return not p in ground)
	check(rejected, "A tower body over a mountain is rejected with the mountain message")
	check(clipped, "Card road cells over a mountain are clipped away")
	# Entrance expansion never routes a new road through a mountain.
	var routes := Planner.generate(portal, 12, 6)
	var crosses := false
	var path_count := 0
	for route: Dictionary in routes:
		for cell: Vector2i in route.paths:
			path_count += 1
			if cell in mountain_cells: crosses = true
			for point: Vector2i in route.paths[cell]:
				if point in mountain_cells: crosses = true
	check(path_count > 0 and not crosses, "Spawn expansion paths avoid mountain cells (%d candidate paths)" % path_count)
	# The reservation itself: entrance searches treat every mountain cell as protected.
	var context: Dictionary = Search.capture(portal, 12)
	check(mountain_cells.all(func(c): return context.protected.has(c)), "Entrance road search reserves every mountain cell")
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(Artifacts.path("levels/mountains/frontier.png"))
	await close(scene)
	# Other levels share the base TileMap and must not inherit the fixture's mountains.
	var tutorial := await open(load("res://assets/data/levels/tutorial.tres"))
	check(tutorial.get_node("TowerMap").obstacles.is_empty() and tutorial.find_children("*", "TerrainMountain", true, false).is_empty(), "Tutorial has no mountains")
	await close(tutorial)
	# Authoring errors: a mountain over an existing tile, and overlapping mountains.
	var map := load(FIXTURE).instantiate() as GridMap
	map.set_cell_item(Vector3i(centre.x, 0, centre.y), 1)
	check(Layout.read(map).error.contains("空格"), "A mountain over a tile is reported")
	map.free()
	map = load(FIXTURE).instantiate() as GridMap
	var extra := load("res://assets/models/environment/stone_pillar_tall.tscn").instantiate() as Node3D
	extra.position = map.map_to_local(Vector3i(centre.x+1, 0, centre.y))
	map.add_child(extra)
	check(Layout.read(map).error.contains("重疊"), "Overlapping mountains are reported")
	map.free()
	# Palette painting: a pillar MeshLibrary item on the formal Frontier GridMap is
	# read as a mountain (cell cleared, rotation kept) and blocks like the node form.
	var painted_map := (formal.terrain as PackedScene).instantiate() as GridMap
	check(painted_map.mesh_library.get_item_name(14) == "stone_pillar_tall" and painted_map.mesh_library.get_item_mesh(16) != null, "Pillars are in the GridMap palette")
	painted_map.set_cell_item(Vector3i(centre.x, 0, centre.y), 15, painted_map.get_orthogonal_index_from_basis(Basis(Vector3.UP, PI*0.5)))
	var packed := PackedScene.new()
	packed.pack(painted_map)
	var painted_layout := Layout.read(painted_map)
	check(painted_layout.error.is_empty() and painted_layout.mountains.size() == 1 and painted_map.get_cell_item(Vector3i(centre.x, 0, centre.y)) == GridMap.INVALID_CELL_ITEM, "A painted pillar becomes one mountain and leaves no cell")
	painted_map.free()
	var painted_level: LevelDefinition = formal.duplicate()
	painted_level.terrain = packed
	var painted := await open(painted_level)
	var painted_towers: Node = painted.get_node("TowerMap")
	var pillar_nodes := painted.find_children("Mountain*", "", false, false)
	check(painted_towers.obstacles.size() == 9 and painted_towers.obstacles.has(centre+Vector2i(1, 1)) and not painted.get_node("TileMap").get_used_cells().has(Vector3i(centre.x, 0, centre.y)), "Painted pillar blocks its 3×3 in the live level and never reaches the live map")
	check(pillar_nodes.size() == 1 and (pillar_nodes[0] as Node3D).get_child(0).mesh.resource_path.ends_with("stone_pillar_grove.res"), "Painted pillar uses the grove model")
	await close(painted)
	print("TERRAIN_MOUNTAINS %s %d/%d" % ["PASS" if failures == 0 else "FAIL", checks-failures, checks])
	quit(1 if failures else 0)
