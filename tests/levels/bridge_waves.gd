extends Node

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var level: LevelDefinition = preload("res://assets/data/levels/bridge.tres").duplicate(false)
	level.level_id = ""
	var scene: Node = load("res://scenes/level.tscn").instantiate()
	scene.level = level
	add_child(scene)
	var portal: Node = scene.get_node("PortalMap")
	var wave: Node = scene.get_node("EnemyWave")
	var hud: Node = scene.get_node("LevelHUD")
	var placement: Node = scene.get_node("CardPlacement")
	var camps := 0
	scene.special_events.catalog.assign([preload("res://assets/data/events/event_03.tres")])
	wave.enemy_spawned.connect(func(enemy): enemy.set_process(false))
	for n in range(1,16):
		while portal.computing or scene.expansion.active: await get_tree().process_frame
		var preview: Node = scene.get_node("WaveFlowPreview")
		for frame in 120:
			await get_tree().process_frame
			if preview.preparation and not preview._dirty: break
		check(preview.preparation and not preview._dirty,"Wave forecast is ready")
		var counts := WaveSpawnSchedule.counts_by_origin(wave.definition,wave.additional_start_indices)
		var heavy_origin := 0 if n < 10 else 1
		for origin in hud.start_callouts.size():
			var action: Button = hud.start_callouts[origin]
			var active := counts.has(origin)
			check(action.has_departures == active,"Wave %d: callout matches actual origin %d" % [n,origin])
			if n < 7: check(active == (origin == (n-1)%2),"Alternate single origin")
			elif origin < 2: check(active,"Both bridge ends send troops")
			if not active:
				check(not action.visible,"Idle camp has no clickable marker")
				continue
			check(action.get_node("Role").text == ("ui.entrance.heavy" if origin == heavy_origin else "ui.entrance.swarm"),"Wave %d: correct role at camp %d" % [n,origin])
			if n < 10: check(not counts[origin].has(TroopCatalog.find("rat_collector")),"No collector before Act IV")
		if n == 10: check(counts[0].has(TroopCatalog.find("rat_collector")),"Collector debuts with the left swarm")
		hud.start_callouts[0 if counts.has(0) else 1].pressed.emit()
		scene._advance_wave_start(1.5)
		check(wave.active,"Wave %d starts from its active camp" % n)
		if not wave.active: break
		wave._process(1000)
		for enemy in wave.living_enemies(): enemy.take_damage(1000000)
		if scene.choosing_relic:
			scene.relic_choice.choose(scene.relic_choice.offers[0])
			await get_tree().create_timer(0.4).timeout
		if scene.choosing_start:
			var before: int = placement.cards.size()
			var at: Vector2i = scene.expansion.choices[0].paths.keys()[0]
			check(scene.expansion.commit(Vector3i(at.x,0,at.y)),"Place expansion camp")
			while scene.expansion.active: await get_tree().process_frame
			camps += 1
			check(placement.cards.size() == before+2 and placement.cards[-1].special.id == &"wood_bridge" and placement.cards[-2].special.id == &"wood_bridge","Expansion grants two wooden bridges")
		if scene.choosing_event: scene.special_events.choose(0)
	check(camps == 2 and scene.victory,"Both bridge deliveries and final victory")
	scene.queue_free()
	await get_tree().process_frame
	print("BRIDGE_WAVES failures=",failures)
	get_tree().quit(1 if failures else 0)
