extends SceneTree
## Base relics (shockbase / rebuild / focus_beam) in the formal Frontier level:
## catalog and offer slot, card presentation and both-locale descriptions, max
## integrity, leak shockwave radius, wave-held healing, the one-shot focus beam
## (click picking, 60 ticks, retargeting, spent state) and relic bar dimming.
## Rendered run saves .godot/test-results/relics/base_relics_*.png.
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
const Waypoints = preload("res://scripts/enemies/spawning/route_waypoints.gd")
const IDS: Array[StringName] = [&"shockbase", &"rebuild", &"focus_beam"]
var failures := 0
var checks := 0

func _initialize() -> void:
	verify.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func frames(count := 1) -> void:
	for i in count: await process_frame

func spawn(scene: Node, id: String, health: float) -> Node3D:
	var wave: Node = scene.get_node("EnemyWave")
	var profile := TroopCatalog.find(id)
	var batch: Dictionary = scene.get_node("PortalMap").prepare_route_batch(profile, 1)
	var route: Dictionary = batch.routes[0]
	var points: PackedVector3Array = Waypoints.for_route(route, scene.get_node("TileMap"), {}, 0)
	var before: Array = wave.living_enemies()
	wave._spawn_entry({"id": 20000+wave.spawned, "profile": profile, "route": route, "points": points, "health": health, "shield": 0.0, "speed": 0.0001})
	for enemy in wave.living_enemies():
		if not before.has(enemy): return enemy
	return null

## Park an enemy at a map-local cell offset from the goal (still on its route data).
func park(enemy: Node3D, scene: Node, offset: Vector2) -> void:
	var map: GridMap = scene.get_node("TileMap")
	var goal: Node3D = scene.get_node("Goal")
	var local := map.to_local(goal.global_position)+Vector3(offset.x, 0, offset.y)*map.cell_size
	enemy.set_process(false)
	enemy.global_position = map.to_global(local)

func verify() -> void:
	root.size = Vector2i(1152, 648)
	var headless := DisplayServer.get_name() == "headless"
	var catalog: RelicCatalog = load("res://assets/data/relics/catalog.tres")
	check(catalog.entries.size() == 24, "Catalog has 17 exclusive, 4 generic and 3 base relics")
	for id in IDS:
		var relic := catalog.find(id)
		check(relic != null and relic.base_relic and relic.tower == null and relic.masked_icon() and relic.configuration_error().is_empty(), "%s is a valid base relic" % id)
		for locale in ["en", "zh_TW"]:
			TranslationServer.set_locale(locale)
			var text := relic.localized_description()
			check(not text.contains("{") and not text.is_empty() and tr(relic.name_key) != relic.name_key, "%s has a formatted %s name/description" % [id, locale])
			check(relic.usage_text() == tr("ui.relic.usage.base") and tr("ui.relic.usage.base") != "ui.relic.usage.base", "%s shows the Base usage label in %s" % [id, locale])
	TranslationServer.set_locale("zh_TW")
	check(catalog.find(&"gold").presentation_color() != catalog.find(&"shockbase").presentation_color(), "Base cards use their own colour, not the generic one")

	var scene: Node = load("res://scenes/level.tscn").instantiate()
	scene.level = load("res://assets/data/levels/frontier.tres")
	root.add_child(scene)
	current_scene = scene
	await frames(40)
	var relics: RunRelics = scene.get_node("TowerMap").relics
	var base: BaseRelics = scene.base_relics
	check(base != null and base.get_index() > scene.unit_inspection.get_index(), "Base relics handle clicks before unit inspection")
	# Offer slots: base relics only ever appear in the generic first slot.
	var seen_base := false
	for i in 300:
		var options := relics.options()
		for slot in options.size():
			if options[slot].base_relic:
				seen_base = true
				check(slot == 0, "Base relic offered outside the generic slot")
	check(seen_base, "Base relics are offered in the generic slot")

	# shockbase: max integrity −5 and the current value is clamped.
	check(scene.max_base_health() == 20 and scene.base_health == 20, "Frontier starts at 20/20")
	check(relics.acquire(catalog.find(&"shockbase")), "Acquire shockbase")
	check(scene.max_base_health() == 15 and scene.base_health == 15, "shockbase lowers max and current integrity to 15")
	check(scene.run_status.get_node("Integrity").tooltip_text.contains("15"), "Integrity tooltip shows the new maximum")
	var near := await spawn(scene, "soldier", 100.0)
	var far := await spawn(scene, "soldier", 100.0)
	var leaker := await spawn(scene, "soldier", 100.0)
	check(near != null and far != null and leaker != null, "Spawned test enemies")
	park(near, scene, Vector2(3.0, 1.5))
	park(far, scene, Vector2(4.6, 0.0))
	park(leaker, scene, Vector2(0.0, 0.0))
	base.on_enemy_leaked(leaker)
	check(is_equal_approx(near.health, 100.0-20.0*(1.0-near.damage_reduction)), "Shockwave hits an enemy 3.35 tiles away for 20")
	check(is_equal_approx(far.health, 100.0) and is_equal_approx(leaker.health, 100.0), "Shockwave spares enemies beyond 4 tiles and the leaking enemy")

	# rebuild: +2 per held wave, capped at the maximum.
	check(relics.acquire(catalog.find(&"rebuild")), "Acquire rebuild")
	scene.base_health = 12
	base.on_wave_held()
	check(scene.base_health == 14, "rebuild restores 2 integrity after a held wave")
	base.on_wave_held()
	check(scene.base_health == 15, "rebuild never exceeds the maximum")

	# focus_beam: clickable only while enemies live; 60 ticks over 1 s; once per run.
	check(not base.beam_ready(), "focus_beam not ready before it is held")
	check(relics.acquire(catalog.find(&"focus_beam")), "Acquire focus_beam")
	check(base.beam_ready(), "focus_beam ready while enemies are alive")
	var camera := root.get_camera_3d()
	var goal: Node3D = scene.get_node("Goal")
	check(base.hits_base(camera.unproject_position(goal.global_position)), "Clicking the base hits it")
	check(not base.hits_base(camera.unproject_position(goal.global_position)+Vector2(240, 0)), "Clicking far from the base misses")
	await frames(2)
	var hint: Label3D = base.get_node("FocusBeamHint")
	check(hint.visible and hint.text == tr("relic.focus_beam.ready"), "Ready hint shows above the base")
	check(base._crystals.size() == 3 and base._crystals.all(func(c): return c.material_override == null), "Goal crystal (prism + two cones) found and unlit before the beam")
	if not headless:
		root.get_texture().get_image().save_png(Artifacts.path("relics/base_relics_ready.png"))
	leaker.take_damage(1000.0, "test")
	var weak := await spawn(scene, "soldier", 25.0)
	park(weak, scene, Vector2(0.6, 0.0))
	var tank := await spawn(scene, "soldier", 1000.0)
	park(tank, scene, Vector2(6.0, 0.0))
	near.health = 100.0
	var total_before: float = 0.0
	for enemy in scene.get_node("EnemyWave").living_enemies(): total_before += enemy.health
	check(base.fire_beam(), "Beam fires")
	check(relics.spent.has(&"focus_beam") and not base.beam_ready() and not base.fire_beam(), "Beam is spent after one use")
	base._process(1.0/60.0*3.0+0.0001)
	check(not is_instance_valid(weak) or not weak.can_be_targeted(), "Nearest (weak) enemy dies within three ticks")
	var weak_end := base.beam_end
	base._process(1.0/60.0*2.0)
	var near_aim := base._aim_point(near)
	check(base.beam_target == near and base.slew_ticks_left > 0 and is_equal_approx(near.health, 100.0), "End point slides to the next enemy without damage")
	check(base.beam_end.distance_to(weak_end) > 0.01 and base.beam_end.distance_to(near_aim) > 0.01 and is_equal_approx(base.beam_end.distance_to(weak_end)+base.beam_end.distance_to(near_aim), weak_end.distance_to(near_aim)), "Sliding end point lies between the old and new targets")
	base._process(0.1)
	var glow_material: StandardMaterial3D = base._crystals[0].material_override
	check(is_equal_approx(base.glow, 1.0) and glow_material != null and glow_material.albedo_color.is_equal_approx(Color.WHITE) and glow_material.emission.is_equal_approx(Color.WHITE) and glow_material.emission_enabled and glow_material.vertex_color_use_as_albedo and glow_material.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and glow_material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "Crystal turns white with the same opaque emission material flags while firing")
	check(base._crystals.all(func(c): return c.material_override == glow_material), "All crystal parts share the glow override")
	if not headless:
		# Real frames keep consuming the same 60 ticks; the beam now reaches the next target.
		await frames(2)
		var beam_image := root.get_texture().get_image()
		beam_image.save_png(Artifacts.path("relics/base_relics_beam.png"))
		# The beam itself is light cyan (r≈0.7); only the glowing crystal renders pure white.
		var centre := Vector2i(camera.unproject_position(base._crystals[1].global_position))
		var white := 0
		for y in range(-6, 7):
			for x in range(-6, 7):
				var c := beam_image.get_pixelv((centre+Vector2i(x, y)).clamp(Vector2i.ZERO, beam_image.get_size()-Vector2i.ONE))
				if c.r > 0.95 and c.g > 0.95 and c.b > 0.95: white += 1
		check(white >= 6, "Rendered crystal is pure white while firing (%d white pixels)" % white)
	base._process(1.0)
	check(base.beam_ticks_left == 0, "All 60 ticks resolved within the 1 s duration")
	base._process(0.15)
	check(base.glow > 0.0 and base.glow < 1.0, "Crystal glow fades out after the beam")
	base._process(0.5)
	check(base.glow == 0.0 and base._crystals.all(func(c): return c.material_override == null), "Crystal returns to its original material")
	var total_after: float = 0.0
	for enemy in scene.get_node("EnemyWave").living_enemies(): total_after += enemy.health
	# weak 3 hits, slide 6, near 10, slide 6, far 10, slide 6, tank the other 19 ticks.
	check(is_equal_approx(total_before-total_after, 415.0), "60 ticks: 41 hits × 10 across every enemy, 3 slides × 6 ticks without damage (%.1f, expected 415)" % (total_before-total_after))
	await frames(2)
	var bar_icon: TextureRect = null
	for button in scene.relic_choice.get_node("RelicBar/Scroll/Items").get_children():
		if button.tooltip_text.begins_with(tr("relic.focus_beam.name")): bar_icon = button.get_child(0)
	check(bar_icon != null and bar_icon.modulate.a < 0.5 and bar_icon.material != null, "Spent focus_beam icon is masked and dimmed on the relic bar")
	if not headless:
		root.get_texture().get_image().save_png(Artifacts.path("relics/base_relics_bar.png"))
		# Card presentation: three base relic offers side by side, plus a generic one.
		var choice: Node = scene.relic_choice
		choice.offers.assign([catalog.find(&"shockbase"), catalog.find(&"rebuild"), catalog.find(&"focus_beam")])
		choice._rebuild_cards()
		choice.modal.show()
		await frames(6)
		root.get_texture().get_image().save_png(Artifacts.path("relics/base_relics_cards.png"))
		for locale in ["en"]:
			TranslationServer.set_locale(locale)
			await frames(6)
			root.get_texture().get_image().save_png(Artifacts.path("relics/base_relics_cards_en.png"))
		TranslationServer.set_locale("zh_TW")
		choice.offers.assign([catalog.find(&"gold"), catalog.find(&"shockbase"), catalog.find(&"frost_ray")])
		choice._rebuild_cards()
		await frames(6)
		root.get_texture().get_image().save_png(Artifacts.path("relics/base_relics_compare.png"))
	root.remove_child(scene)
	scene.free()
	print("BASE_RELICS %s %d/%d" % ["PASS" if failures == 0 else "FAIL", checks-failures, checks])
	quit(1 if failures else 0)
