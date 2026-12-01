extends Node
## Exercise the authored schedule and intermissions on the real map; fast-forward combat only.
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var level: LevelDefinition = preload("res://assets/data/levels/lantern_pass.tres").duplicate(false)
	level.level_id = ""
	check(level.configuration_error().is_empty(),level.configuration_error())
	var scene: Node = load("res://scenes/level.tscn").instantiate()
	scene.level = level
	add_child(scene)
	var wave: Node = scene.get_node("EnemyWave")
	var portal: Node = scene.get_node("PortalMap")
	var shop: Node = scene.get_node("CardPlacement/Shop")
	check(shop.coins == 400 and level.acts.size() == 1,"Showcase opens with 400 gold in one act")
	var timeline: WaveTimeline = scene.timeline
	check(timeline.reward_indices() == PackedInt32Array([0]) and timeline.expansion_indices() == PackedInt32Array([1]) and timeline.special_indices() == PackedInt32Array([2]),"HUD matches three intermissions")
	var roster := [["soldier","heavy","bomber","quickfeet"],["rook","rats","winged","scout"],["heavy","bloodmage","horn_player","scout","quickfeet"],["rat_collector","elite_soldier","elite_heavy","horn_player","large_winged","winged"]]
	var all_types := {}
	wave.enemy_spawned.connect(func(enemy): enemy.set_process(false))
	for index in 5:
		while portal.computing or scene.expansion.active: await get_tree().process_frame
		scene._on_start_requested()
		scene._advance_wave_start(1.5)
		check(wave.active,"Wave %d starts" % (index+1))
		if not wave.active: break
		wave._process(1000)
		var seen := {}
		var last_type := ""
		for enemy in wave.living_enemies():
			last_type = enemy.troop.troop_name
			seen[last_type] = true
			if index in [2,3]:
				var flank: Array = ["scout","quickfeet"] if index == 2 else ["large_winged","winged"]
				check((Vector2i(enemy.route.cells[0]) == portal.terminal_cells()[-1]) == flank.has(last_type),"Correct entrance for "+last_type)
		if index < 4:
			check(seen.size() == roster[index].size(),"Wave roster size")
			for id in roster[index]:
				check(seen.has(id),"Missing "+id)
				all_types[id] = true
		else:
			check(all_types.size() == 14 and seen.size() == 15 and last_type == "ravager","Final wave closes with the second level's boss")
			for id in all_types: check(seen.has(id),"Final wave missing "+str(id))
		for enemy in wave.living_enemies(): enemy.take_damage(1000000)
		check(scene.choosing_relic == (index == 0) and scene.choosing_start == (index == 1) and scene.choosing_event == (index == 2),"Correct intermission after wave %d" % (index+1))
		if scene.choosing_relic:
			scene.relic_choice.choose(scene.relic_choice.offers[0])
			await get_tree().create_timer(0.4).timeout
		if scene.choosing_start:
			var at: Vector2i = scene.expansion.choices[0].paths.keys()[0]
			check(scene.expansion.commit(Vector3i(at.x,0,at.y)),"New camp can be placed")
		if scene.choosing_event:
			var manager: SpecialEventManager = scene.special_events
			var previous := manager.active
			var before: int = shop.coins
			manager.choice.get_node("%Reroll").pressed.emit()
			check(manager.active != previous and scene.choosing_event and shop.coins == before,"Reroll replaces the event without resolving it")
			manager.choose(0 if manager.option_error(manager.active,0).is_empty() else 1)
		await get_tree().process_frame
	check(scene.finished and scene.victory,"Boss defeat ends the showcase")
	scene.queue_free()
	await get_tree().process_frame
	print("LANTERN_SHOWCASE failures=",failures)
	get_tree().quit(1 if failures else 0)
