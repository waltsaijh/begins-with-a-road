extends Node
## Bounded integration regression: real LevelSession/EnemyWave/EnemyAbilities, manual clock.
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
const IDS := ["elite_soldier", "elite_heavy", "large_winged", "horn_player", "rat_collector", "large_rats"]
var failures: Array[String] = []
var checks := 0
var scene: Node3D
var saved_path := ""
var saved_encountered := {}

func _ready() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func verify() -> void:
	saved_path = LevelProgress.save_path
	saved_encountered = LevelProgress._encountered.duplicate()
	LevelProgress.save_path = Artifacts.path("enemies/elite/progress.cfg")
	for id in IDS:
		var profile := TroopCatalog.find(id)
		check(profile != null and profile.configuration_error().is_empty(), id+" is editable and valid")
		check(profile.icon != null and profile.model != null, id+" has presentation assets")
		var view: Node3D = profile.model.instantiate()
		add_child(view)
		check(view.find_children("*", "MeshInstance3D", true, false).size() <= 7, id+" keeps bounded rigid parts")
		if view.has_method("update_ability_pose"):
			view.advance_motion(.1, 1.0)
			view.update_ability_pose(.35)
			if id == "horn_player":
				check(view.get_node("Rig/HornPivot/Horn").scale != Vector3.ONE, "Horn breath deforms its own mesh")
			else: check(absf(view.get_node("Rig/DoorPivot").rotation.y) > 1.0, "Cage door really opens")
			view.update_ability_pose(-1.0)
			check(view.get_node("Rig/HornPivot/Horn").scale == Vector3.ONE if id == "horn_player" else is_zero_approx(view.get_node("Rig/DoorPivot").rotation.y), "Cancelled gesture resets")
		view.free()
	for pair in [["elite_soldier","soldier"], ["elite_heavy","heavy"], ["large_winged","winged"]]:
		var changed := 0
		var variant: Node3D = TroopCatalog.find(pair[0]).model.instantiate()
		var original: Node3D = TroopCatalog.find(pair[1]).model.instantiate()
		for mesh: MeshInstance3D in variant.find_children("*", "MeshInstance3D", true, false):
			var source: MeshInstance3D = original.get_node(variant.get_path_to(mesh))
			check(mesh.mesh.get_aabb().is_equal_approx(source.mesh.get_aabb()), "Recolor preserves "+pair[0]+" geometry")
			if mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != source.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]: changed += 1
		check(changed > 0, pair[0]+" palette is actually different")
		variant.free()
		original.free()
	var soldier := TroopCatalog.find("soldier")
	var elite := TroopCatalog.find("elite_soldier")
	check(elite.max_health == 200 and elite.speed_multiplier == soldier.speed_multiplier and elite.melee_damage == soldier.melee_damage and elite.route_selection == soldier.route_selection, "Elite Soldier retains soldier rules")
	var heavy := TroopCatalog.find("elite_heavy")
	check(heavy.max_health == 600 and heavy.max_shield == 200 and heavy.speed_multiplier == .45 and heavy.threat_weight == TroopCatalog.find("heavy").threat_weight, "Elite Heavy stats and routing")
	var flyer := TroopCatalog.find("large_winged")
	check(flyer.max_health == 180 and flyer.speed_multiplier == 1.0 and flyer.flight_height == TroopCatalog.find("winged").flight_height and flyer.has_tag(&"flying") and flyer.model_scale.x > 1.0, "Large flyer stats and altitude")
	check(TroopCatalog.find("rats").speed_multiplier == 1.125, "Rat movement multiplier")
	check(not HornAbility.new().describe(true).contains("enemy.ability"), "English ability translation imported")

	var level := Fixture.level("")
	var terrain := level.terrain.instantiate() as GridMap
	for x in range(8, 36): terrain.set_cell_item(Vector3i(x,0,0), 3)
	terrain.get_node("Goal").position.x = terrain.map_to_local(Vector3i(35,0,0)).x
	level.terrain = PackedScene.new()
	level.terrain.pack(terrain)
	terrain.free()
	var recipe := level.acts[0].waves[0]
	recipe.groups.clear()
	for id in ["rat_collector", "horn_player", "soldier"]:
		var group := WaveSpawnGroup.new()
		group.troop = TroopCatalog.find(id)
		group.enemy_count = 1
		group.interval_ticks = 0
		recipe.groups.append(group)
	scene = preload("res://scenes/level.tscn").instantiate()
	scene.level = level
	add_child(scene)
	for i in 180:
		if not scene.get_node("PortalMap").computing: break
		await frames(1)
	var wave: Node3D = scene.get_node("EnemyWave")
	var combat: Node = scene.get_node("TowerMap").combat
	var host: Node = combat.enemy_abilities
	scene.set_process(false)
	wave.set_process(false)
	combat.set_process(false)
	combat.enabled = false
	combat.barracks.set_process(false)
	host.set_process(false)
	wave.enemy_spawned.connect(func(enemy: Node3D): enemy.set_process(false))
	scene._begin_wave_start()
	scene._advance_wave_start(scene.WAVE_START_SECONDS)
	check(wave.active, "Official LevelSession can start the support wave")
	if not wave.active:
		finish()
		return
	wave._process(0.0)
	check(wave.alive == 3, "Authored wave emits three individuals")
	var collector: Node3D
	var horn: Node3D
	var ally: Node3D
	for enemy in wave.living_enemies():
		match enemy.troop.troop_name:
			"rat_collector": collector = enemy
			"horn_player": horn = enemy
			"soldier": ally = enemy
	var song: HornAbility = horn.ability(HornAbility)
	var cage: SummonRatsAbility = collector.ability(SummonRatsAbility)
	check(collector.health == 600, "Rat Collector starts at 600 HP")
	var start: Vector3 = horn.global_position
	collector.global_position += Vector3.RIGHT*6.0
	combat._index.rebuild(wave.living_enemies(), combat.map)
	song.update(host, song.interval)
	check(song.is_casting() and ally._haste_bonus == 0.0, "Horn has a real pre-pulse windup")
	horn._process(.2)
	check(horn.global_position == start, "Horn plants feet during its windup")
	horn.stun(.4)
	var remaining := song.remaining
	host.advance(.2)
	check(song.remaining == remaining, "Stun freezes the cast clock")
	horn.stun_remaining = 0.0
	song.update(host, remaining)
	check(is_equal_approx(ally._haste_bonus, .4) and is_equal_approx(ally._haste_remaining, 2.0), "Pulse applies the configured two-second haste")
	check(horn._haste_bonus == 0.0, "Horn never buffs itself")
	check(collector._haste_bonus == 0.0, "Horn does not buff enemies beyond its radius")
	var distant: Node3D = wave.spawn_summoned(collector, TroopCatalog.find("rats"), 10)
	check(distant != null and distant._haste_bonus == 0.0, "Late entrant does not receive an aura")
	for i in 22:
		ally.apply_haste(.25, .5)
		ally._speed_factor(.1)
	check(is_equal_approx(ally._haste_bonus, .25), "Scout trail cannot keep the horn buff alive")
	ally._speed_factor(1.0)
	check(ally._haste_bonus == 0.0, "Haste eventually expires entirely")
	distant.take_damage(9999)
	await frames(1)

	# Mid-segment spawn on the already chosen path, not a new entrance/path search.
	collector.global_position = collector.waypoints[6].lerp(collector.waypoints[7], .35)
	collector._next = 7
	wave.visuals.update_enemy(collector)
	var before_count: int = wave.spawned
	cage.start()
	cage.update(host, cage.interval)
	check(cage.is_casting(), "Collector begins opening the cage")
	start = collector.global_position
	collector._process(.2)
	check(collector.global_position == start, "Collector plants its feet")
	cage.update(host, cage.windup)
	check(wave.spawned == before_count+1, "First exit emits one rat, not a cohort of five")
	for i in 4: cage.update(host, cage.spacing)
	var children: Array[Node3D] = []
	for enemy in wave.living_enemies():
		if enemy.summoner_id == collector.enemy_id: children.append(enemy)
	check(children.size() == 5, "Five sequential releases")
	var ids := {}
	for rat in children:
		ids[rat.enemy_id] = true
		check(rat.waypoints[0] == start and rat.waypoints[1] == collector.waypoints[7] and rat.route.cells.size() == rat.waypoints.size(), "Summon inherits the exact remaining trip")
		check(rat.kill_gold == 0 and rat.health == 25 and is_equal_approx(rat.move_speed, wave.move_speed*1.125), "Summoned rats retain rat stats without kill gold")
		check(rat.summon_hop_remaining > 0.0 and rat.summon_display_offset().y > 0.0, "Rat starts its hop at the cage")
	check(ids.size() == children.size(), "Summons receive distinct IDs")
	var first: Node3D = children[0]
	first._process(first.SUMMON_HOP_SECONDS)
	check(first.global_position == start and first.summon_display_offset() == Vector3.ZERO, "Visual hop lands on the road before walking")
	first._process(.1)
	check(first.global_position.distance_to(start) > .1, "Rat resumes its inherited trip after landing")
	for i in 20: wave.spawn_summoned(collector, TroopCatalog.find("rats"), 10)
	check(not wave.can_summon(collector, 10) and wave.alive == 13, "Per-collector living cap is enforced")
	for i in 50: wave.spawn_summoned(horn, TroopCatalog.find("rats"), 30)
	check(wave.alive == 33 and not wave.can_summon(horn, 30), "Global living cap is enforced")
	var shop: Node = scene.get_node("CardPlacement/Shop")
	var gold: int = shop.coins
	children[1].take_damage(9999)
	check(shop.coins == gold, "Summoned kill emits no gold transaction")
	check(wave.can_summon(collector, 10), "Killing a rat releases its living slot")
	collector.take_damage(9999)
	check(shop.coins == gold+1, "Authored collector still awards normal kill gold")
	var after_death: int = wave.spawned
	cage.update(host, 10.0)
	check(wave.spawned == after_death, "Dead collector cannot complete a pending release")
	check(wave.active and wave.alive > 0, "Killing the collector does not erase its rats or finish the wave")
	var finish_count := [0]
	wave.wave_finished.connect(func(): finish_count[0] += 1)
	for enemy in wave.living_enemies(): enemy.take_damage(9999)
	check(not wave.active and wave.alive == 0 and finish_count[0] == 1, "Final summoned death completes the wave once")
	await frames(2)
	check(wave.visuals.units.is_empty(), "Models are removed after the last summon dies")
	# An interrupted fresh wave must discard the remaining cage sequence.
	wave.start_allowed = true
	check(wave.start_wave(), "A fresh wave can reuse the same enemy renderer")
	wave._process(0.0)
	for enemy in wave.living_enemies():
		if enemy.troop.troop_name == "rat_collector": collector = enemy
	cage = collector.ability(SummonRatsAbility)
	cage.update(host, cage.interval)
	cage.update(host, cage.windup)
	var before_abort: int = wave.spawned
	cage.update(host, 10.0)
	check(wave.spawned == before_abort+1, "A slow frame releases at most one additional rat")
	before_abort = wave.spawned
	wave.abort_wave()
	cage.update(host, 20.0)
	check(wave.spawned == before_abort and not wave.active, "Abort cancels pending summons")
	await frames(2)
	check(wave.alive == 0 and wave.visuals.units.is_empty() and finish_count[0] == 1, "Abort clears summons without completing another wave")
	verify_large_rats(wave, host)
	scene.queue_free()
	await frames(2)
	finish()

func verify_large_rats(wave: Node3D, host: Node) -> void:
	var profile := TroopCatalog.find("large_rats")
	var rats := TroopCatalog.find("rats")
	check(profile.cohort_size == 3 and profile.route_selection == rats.route_selection, "Three large rats use rat routing")
	check(profile.model_scale.x > rats.model_scale.x and profile.has_tag(&"armored"), "Larger armored model")
	var group := WaveSpawnGroup.new()
	group.troop = profile
	group.enemy_count = 3
	var recipe := WaveDefinition.new()
	recipe.groups.assign([group])
	wave.start_allowed = true
	check(wave.apply_definition(recipe) and wave.start_wave(), "Start large rat cohort")
	wave._process(2.0)
	var pack: Array = wave.living_enemies().duplicate()
	check(pack.size() == 3, "Spawn exactly three large rats")
	for rat in pack:
		check(rat.health == 200 and is_equal_approx(rat.move_speed, wave.move_speed*1.13), "Individual large rat stats")
		check(rat.waypoints == pack[0].waypoints, "Shared trip")
		var skill: SummonRatsAbility = rat.ability(SummonRatsAbility)
		check(skill.describe(true).contains("3 rats") and not skill.describe(true).contains("cage"), "Large rats describe only the death burst")
		skill.update(host, 30.0)
		check(not skill.is_casting(), "Never pauses to summon")
		var before: int = wave.spawned
		rat.take_damage(200)
		check(wave.spawned == before+3, "Death releases three rats")
	check(wave.active and wave.alive == 9, "Nine summons keep wave alive")
	for child in wave.living_enemies():
		check(child.troop == rats and child.kill_gold == 0, "Ordinary rat with no bonus gold")
		child.take_damage(999)
	check(not wave.active, "Summons do not split again")

func finish() -> void:
	print("ELITE_ENEMIES "+JSON.stringify({"checks":checks, "failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)

func _exit_tree() -> void:
	if saved_path.is_empty(): return
	LevelProgress.save_path = saved_path
	LevelProgress._encountered = saved_encountered
