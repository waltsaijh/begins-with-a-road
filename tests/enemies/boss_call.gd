extends Node
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
const Call = preload("res://scripts/enemies/abilities/roar_ability.gd")
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var saved := LevelProgress.save_path
	var previous := LevelProgress._encountered.duplicate()
	LevelProgress.save_path = Artifacts.path("enemies/call/progress.cfg")
	var scene: Node3D = preload("res://scenes/level.tscn").instantiate()
	scene.level = Fixture.level("")
	add_child(scene)
	for i in 120:
		await get_tree().process_frame
		if not scene.get_node("PortalMap").computing: break
	var wave: Node = scene.get_node("EnemyWave")
	var combat: Node = scene.get_node("TowerMap").combat
	var host: Node = combat.enemy_abilities
	var renderer: Node3D = wave.visuals
	for node in [scene,wave,combat,host,renderer]: node.set_process(false)
	wave.enemy_spawned.connect(func(unit: Node3D): unit.set_process(false))
	wave.active = true
	wave.total = 1
	wave._next_enemy_id = 2
	var cells := PackedVector2Array()
	var points := PackedVector3Array()
	for x in 8:
		cells.append(Vector2(x,0))
		points.append(combat.barracks.world(Vector2i(x,0)))
	var profile := TroopCatalog.find("ravager")
	check(profile.abilities[1].describe(true).contains("4 Elite Soldiers"), "Call description imported")
	check(profile.localized_ability_text().contains("4"), "Battlefield description includes the call")
	var data := {"id":0,"profile":profile,"health":profile.max_health,"speed":0.5,"route":{"cells":cells},"points":points}
	check(profile.max_health == 2400 and HardMode.adjust(data.duplicate()).health == 2400, "Both difficulties use 2400 HP")
	var boss: Node3D = wave._spawn_entry(data)
	boss._process(6.0)
	var origin := boss.global_position
	var camera: Camera3D = scene.get_node("Camera3D")
	camera.focus = origin + Vector3.UP*1.2
	camera.size = 6.4
	camera.azimuth = deg_to_rad(17)
	camera.elevation = deg_to_rad(24)
	camera.update_pose()
	scene.get_node("LevelHUD").hide()
	scene.get_node("CardPlacement").set_entry_selection(true)
	var capture := "--capture-call" in OS.get_cmdline_user_args()
	if capture:
		for i in 30: await get_tree().process_frame
	var call: EnemyAbility = boss.ability(Call)
	host.advance(5.9)
	check(not call.is_casting(), "No early call")
	host.advance(0.11)
	check(call.is_casting(), "Call starts after six seconds")
	var model: Node3D = renderer._appearances[0].instance
	var landings := {}
	for frame in 110:
		for unit in wave.living_enemies(): unit._process(1.0/60.0)
		host.advance(1.0/60.0)
		renderer._process(1.0/60.0)
		if frame == 28: check(wave.alive == 1, "No release during crouch")
		if frame == 34:
			check(wave.alive == 5 and wave.total == 5, "Four counted summons")
			check(model.get_node("Rig/Head").rotation.x > .3, "Blender neck lift at release")
			for unit in wave.living_enemies():
				if unit == boss: continue
				check(unit.troop.troop_name == "elite_soldier" and unit.kill_gold == 0, "Elite summoned without gold")
				check(unit.global_position.distance_to(origin) <= 5.001 and unit.waypoints[-1] == points[-1], "Landing on road within five cells")
				check(unit.summon_display_offset().y > 1.0, "Airborne")
				landings[unit.global_position] = true
		if frame == 66: check(boss.global_position.is_equal_approx(origin), "Boss plants feet")
		if capture:
			await RenderingServer.frame_post_draw
			if frame in [20,35,54,71,92]:
				get_viewport().get_texture().get_image().save_png(Artifacts.path("enemies/call/frame%d.png"%frame))
	check(landings.size() == 4, "Spread four landings")
	check(boss.global_position != origin and not call.is_casting(), "Resumes route")
	for unit in wave.living_enemies():
		if unit != boss: check(unit.travelled_distance > 0 and unit.summon_hop_remaining == 0, "Walk after landing")
	var mage: Node3D = wave._spawn_entry({"id":1,"profile":TroopCatalog.find("bloodmage"),"health":100.0,"speed":1.0,"route":{"cells":cells.slice(2)},"points":points.slice(2)})
	boss.take_damage(25)
	for unit in wave.living_enemies():
		if unit != boss and unit != mage: unit.take_damage(25)
	combat._index.rebuild(wave.living_enemies(),combat.map)
	mage.ability(HealAbility).update(host,1.1)
	check(boss.has_node("HealFlecks") and not mage.has_node("HealFlecks"), "Only healed targets emit red particles")
	if capture:
		await get_tree().create_timer(0.32).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(Artifacts.path("enemies/call/heal.png"))
	var before: int = wave.spawned
	call.update(host,4.3)
	call.update(host,0.7)
	check(wave.spawned == before + 4, "Repeated call")
	call.update(host, 0.5)
	call.update(host, 6.0)
	boss.take_damage(9999)
	call.update(host, 0.7)
	check(wave.spawned == before + 4 and wave.active, "Death cancels the call and preserves existing soldiers")
	wave.abort_wave()
	scene.queue_free()
	await get_tree().process_frame
	LevelProgress.save_path = saved
	LevelProgress._encountered = previous
	print("BOSS_CALL failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
