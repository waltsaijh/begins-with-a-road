extends Node
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var save_path := LevelProgress.save_path
	var encountered := LevelProgress._encountered.duplicate()
	LevelProgress.save_path = Artifacts.path("enemies/stomp/progress.cfg")
	var scene: Node3D = preload("res://scenes/level.tscn").instantiate()
	scene.level = Fixture.level("")
	add_child(scene)
	for i in 120:
		await get_tree().process_frame
		if not scene.get_node("PortalMap").computing: break
	var wave: Node = scene.get_node("EnemyWave")
	var hud: CanvasLayer = scene.get_node("LevelHUD")
	var guards: Node3D = scene.get_node("TowerMap").combat.barracks
	var renderer: Node3D = wave.visuals
	scene.set_process(false)
	wave.set_process(false)
	guards.set_process(false)
	renderer.set_process(false)
	var origin: Vector3 = guards.world(Vector2i(3,0))
	hud.cycle_speed()
	hud.cycle_speed()
	check(CombatClock.speed(scene) == 4.0,"Test starts at 4x")
	var boss: Node3D = wave._spawn_entry({"id":1,"profile":TroopCatalog.find("ravager"),"health":1200.0,
		"speed":0.5,"route":{"cells":[Vector2(3,0),Vector2(4,0)]},"points":PackedVector3Array([origin,origin+Vector3.RIGHT])})
	boss.set_process(false)
	check(CombatClock.speed(scene) == 1.0 and hud.speed_index == 0,"Boss spawn resets clock and HUD")
	hud.cycle_speed()
	check(CombatClock.speed(scene) == 2.0,"Speed remains adjustable")
	hud.cycle_speed()
	hud.cycle_speed()
	check(boss.troop.localized_ability_text().contains(GameText.text("enemy.stomp")) and GameText.text("enemy.stomp") != "enemy.stomp","Enemy intelligence explains the stomp")
	var model: Node3D = renderer._appearances[0].instance
	for i in 3: guards.summon(Vector2i(3,0))
	var positions := [Vector3(0.3,0,0),Vector3(0.55,0,0.25),Vector3(0.7,0,-0.25),
		Vector3(-0.3,0,0),Vector3(1.1,0,0),Vector3(0.45,0,-0.05)]
	for i in positions.size():
		var unit: Node3D = guards.units[i]
		unit.global_position = origin+positions[i]
		unit.model.position.y = 0
		unit.landing_height = 0
	guards.units[1].shield = 1000
	guards.units[1].shield_seconds = 10
	var defender: Node3D = guards.units[0]
	defender.target = boss
	var camera: Camera3D = scene.get_node("Camera3D")
	camera.focus = origin + Vector3.UP*1.15
	camera.size = 6.0
	camera.azimuth = deg_to_rad(17)
	camera.elevation = deg_to_rad(23)
	camera.update_pose()
	scene.get_node("CardPlacement").set_entry_selection(true)
	hud.hide()
	var preview := "--capture-stomp" in OS.get_cmdline_user_args()
	if preview:
		for i in 90: await get_tree().process_frame
	for i in 102:
		if i == 20:
			var remaining: float = defender.enemy_timer
			boss.stun_remaining = 0.5
			defender.advance(0.1)
			check(is_equal_approx(defender.enemy_timer,remaining),"Stun freezes the windup")
			boss.stun_remaining = 0.0
		if i < 60: defender.advance(1.0/60.0)
		renderer._process(1.0/60.0)
		if i == 44:
			check(not defender.dead and model.get_node("LegFL").position.y > 1.4 and is_equal_approx(model.get_node("LegBL").position.y,0.86),"Rear legs planted throughout the windup")
		if i == 58: check(not defender.dead,"No early damage")
		if i == 59:
			check(guards.units[0].dead and guards.units[1].dead and guards.units[2].dead and guards.units[5].dead,"Stomp defeats every front guard including shielded units")
			check(not guards.units[3].dead and not guards.units[4].dead,"Rear and out-of-range units survive")
			check(renderer.has_node("StompDust") and boss.engaged_by == null,"Impact emits dust and releases the boss")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if preview and i%2 == 0:
				var frame := get_viewport().get_texture().get_image()
				frame.convert(Image.FORMAT_RGB8)
				frame.save_webp(Artifacts.path("enemies/stomp/clip%d.webp"%i),false,0.9)
			if i in [44,67]:
				get_viewport().get_texture().get_image().save_png(Artifacts.path("enemies/stomp/frame%d.png"%i))
	check(model.get_node("Rig").transform.is_equal_approx(Transform3D.IDENTITY),"Walk pose restored after impact")
	wave.abort_wave()
	scene.queue_free()
	await get_tree().process_frame
	LevelProgress.save_path = save_path
	LevelProgress._encountered = encountered
	print("BOSS_STOMP failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
