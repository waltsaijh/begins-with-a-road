extends "res://tests/tutorial/variants.gd"
const Sparks = preload("res://scripts/combat/rendering/hit_sparks.gd")
const Flow = preload("res://scripts/navigation/visualization/road_flow_renderer.gd")

func verify() -> void:
	LevelProgress.load_progress(Artifacts.path("tutorial_campaign/demonstrations_progress.cfg"))
	viewport = TestViewport.new()
	viewport.size = Vector2i(1280,800)
	add_child(viewport)
	await new_run()
	var camera: Camera3D = session.get_node("Camera3D")
	await camera_and_dialogue(camera)
	var original := LevelProgress.snapshot()
	var warmups := camera.get_child_count()
	var initial_scopes := Sparks._scopes.size()
	for index in shop.catalog.size():
		director.demo_index = index
		director._set_stage(&"demo")
		var demo: Node = director.demonstration
		var approaches := {}
		var damaged_routes := {}
		var spawned_types := {}
		var hits := {}
		demo.wave.enemy_spawned.connect(func(unit: Node3D):
			var troop: String = unit.troop.resource_path.get_file()
			spawned_types[troop] = true
			unit.damaged.connect(func(victim: Node3D, amount: float):
				if amount <= 0: return
				damaged_routes[victim.route.cells[0]] = true
				var key := str([troop,Engine.get_process_frames()])
				hits[key] = int(hits.get(key,0))+1))
		if demo.definition.name_key == "tower.crossfire.name":
			demo.wave.enemy_spawned.connect(func(unit: Node3D):
				if unit.troop.has_tag(&"flying"): return
				var cells: PackedVector2Array = unit.route.cells
				var reaches_tower := false
				for cell in cells:
					if Vector2(cell).distance_to(TowerBodyGeometry.origin(demo.definition,demo.tower.body_cells())) <= demo.tower.attack_radius: reaches_tower = true
				approaches[cells[0]] = reaches_tower)
		if not check(await until(func(): return demo.wave.alive > 0 or demo.failed,900),"Demo starts: "+demo.definition.name_key): continue
		if not check(not demo.failed,"Valid narrow-road construction: "+demo.definition.name_key): continue
		check(demo.tower._visual.scene_file_path == demo.definition.visual_model.resource_path,"Uses production multi-cell tower model: "+demo.definition.name_key)
		check(demo.tower.body_cells().size() == demo.recipe.tower_footprint.size(),"Production tower footprint is retained")
		check(demo.arena.get_node("Start/Visual").scene_file_path == "res://assets/models/endpoints/camp.tscn" and demo.arena.get_node("Goal/Visual").scene_file_path == "res://assets/models/endpoints/castle.tscn","Uses current camp and castle models")
		if demo.definition.name_key == "tower.ballista.name":
			check(demo.extra_tower != null and demo.extra_tower._visual.scene_file_path == demo.definition.visual_model.resource_path,"Both ballista facings use the production model")
			var aligned := 0
			var crossing := 0
			for z in range(-8,5):
				if Vector2i(0,z) in demo.range_view.cells: aligned += 1
				if Vector2i(3,z) in demo.extra_range.cells: crossing += 1
			var full_range: int = demo.definition.attack_area.offsets.size()
			check(absi(demo.tower.rotation_steps-demo.extra_tower.rotation_steps)%2 == 1 and aligned == full_range and aligned > crossing and crossing == 1,"Aligned ballista covers its full firing line while the perpendicular one covers a single crossing")
		var enemy: Node3D = demo.wave.living_enemies()[0]
		var position := enemy.global_position
		await frames(15)
		check(is_instance_valid(enemy) and enemy.global_position.distance_to(position) > 0.01,"Actual movement: "+demo.definition.name_key)
		check(demo.map.get_used_cells().size() < 60,"No rectangular showcase floor")
		if demo.definition.name_key == "tower.crossfire.name":
			check(demo.controller.start_paths.size() == 4,"Crossfire has four enemy approaches")
		elif demo.definition.name_key in ["tower.ballista.name","tower.broadside.name"]:
			check(demo.controller.start_paths.size() == 2,"Directional showcase has two road approaches")
		else: check(demo.controller.start_paths.size() == 1,"Single-lane showcase uses one approach")
		# The actual camera deferred-click path, not just select_unit().
		await click_at(camera.unproject_position(demo.tower.global_position+Vector3.UP*0.35))
		check(demo.inspection.target == demo.tower,"Tower detail picking works in demo")
		if is_instance_valid(enemy):
			var point := Vector2(-100,-100)
			# Choose an exposed model; GUI panels intentionally consume clicks above roads.
			for candidate: Node3D in demo.wave.living_enemies():
				for part: Dictionary in demo.wave.visuals.inspection_parts(candidate):
					var at: Vector2 = camera.unproject_position(part.transform*part.bounds.get_center())
					if director.overlay.panel.get_global_rect().has_point(at) or demo.inspection.panel.get_global_rect().has_point(at): continue
					if preload("res://scripts/levels/presentation/unit_pick.gd").pick(camera,at,demo.arena.get_node("TowerMap"),demo.wave.visuals) == candidate:
						point = at
						enemy = candidate
						break
				if point.x >= 0: break
			check(point.x >= 0,"Enemy's visible model can be picked")
			await click_at(point)
			check(demo.inspection.target == enemy,"Actual deferred enemy click opens live details")
			var before: int = demo.inspection.updates
			enemy.take_damage(1,"inspection_test")
			await frames(2)
			check(demo.inspection.updates > before,"Enemy health detail follows real damage")
		check(await until(func(): return demo.observed,1500),"Real attack damage: "+demo.definition.name_key)
		var first_arena: int = demo.arena.get_instance_id()
		var geometry: RID = demo.arena.get_node("TowerMap").combat.visuals._geometry.get_rid()
		var settled: Array[Dictionary] = []
		if demo.definition.name_key == "tower.mortar.name":
			check(await until(func(): return demo.cycles >= 3 and not demo.wave.active and demo._gap > 0.5,4800),"Warm every mortar troop before sampling resource plateau")
		for cycle in 4:
			var current: int = demo.cycles
			check(await until(func(): return demo.cycles > current and not demo.wave.active and demo._gap > 0.5,2400),"Bounded repeat ends with no living enemies")
			settled.append({"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"ram":Performance.get_monitor(Performance.MEMORY_STATIC)})
			check(demo.wave.alive == 0 and demo.arena.get_node("TowerMap").combat.projectiles.is_empty(),"Cycle drains enemies and projectiles before restart")
		check(demo.arena.get_instance_id() == first_arena and demo.arena.get_node("TowerMap").combat.visuals._geometry.get_rid() == geometry,"Continuous demo reuses arena and attack mesh RID")
		if demo.definition.name_key == "tower.sentry.name":
			check(hits.keys().any(func(key): return "winged.tres" in key),"Sentry hits the later flying cohort")
		if demo.definition.name_key == "tower.broadside.name":
			check(demo.tower.rotation_steps == 1 and absf(demo.tower.gun_direction(0).z) > 0.9,"Rotated ship points its guns along the approach roads")
			check(damaged_routes.has(Vector2(demo._starts[0])) and damaged_routes.has(Vector2(demo._starts[1])),"Actual broadside damage reaches both road lanes")
		if demo.definition.name_key == "tower.mortar.name":
			check(spawned_types.has_all(["soldier.tres","quickfeet.tres","winged.tres"]),"Mortar cycles soldiers, hounds and flying beasts")
			var splash := false
			var aerial_hit := false
			for key: String in hits:
				if "soldier.tres" in key and hits[key] > 1: splash = true
				if "winged.tres" in key: aerial_hit = true
			check(splash,"A real mortar blast damages multiple packed soldiers in the same frame")
			check(not aerial_hit,"Mortar flying group crosses without taking damage")
		if demo.definition.name_key == "tower.barracks.name":
			check(spawned_types.has("winged.tres"),"Barracks includes flying beasts")
			check(hits.keys().all(func(key): return not "winged.tres" in key),"Guards cannot damage the flying group")
		if demo.definition.name_key == "tower.crossfire.name":
			check(approaches.size() == 4 and not approaches.values().has(false),"Every crossfire approach enters real firing range without shortcutting to the exit")
		check(settled.back().nodes <= settled[1].nodes+2 and settled.back().resources <= settled[1].resources+2,"Post-warmup nodes/resources plateau")
		print("DEMO_SAMPLES ",demo.definition.name_key," ",JSON.stringify(settled))
		var main_sparks: Node = Sparks._scopes[session.get_instance_id()].get_ref()
		var demo_sparks: Node = Sparks._scopes[demo.arena.get_instance_id()].get_ref()
		var main_count: int = main_sparks._age.size()
		Sparks.hit(demo.tower.global_position,Vector3.ZERO,"arrow",demo.tower)
		check(demo_sparks._age.size() > 0 and main_sparks._age.size() == main_count,"Effects stay in their own combat world")
		director._close_demo()
		await frames(5)
		check(Sparks._scopes.size() == initial_scopes,"Closing demo restores original effect scopes")
		check(camera.get_child_count() == warmups,"Demo leaves no warmup nodes on the real camera")
	check(LevelProgress.snapshot() == original and cards.towers.towers.is_empty(),"Repeated demos preserve formal world and progression")
	director._set_stage(&"free")
	await codex_viewer(camera)
	await broadside_build()
	await warmup_lifetime(camera)
	finish()

func camera_and_dialogue(camera: Camera3D) -> void:
	for stage: StringName in [&"alarm",&"road",&"integrity"]:
		director._set_stage(stage)
		await frames(45)
		if stage == &"integrity":
			check(director.focus_layer.visible and director.focus.target == session.run_status.get_node("Integrity") and not director.focus.draw_veil,"Shield uses an outline without a dark veil")
		else:
			check(not director.focus_layer.visible and director._focus_target() == null,"Spoken Continue has no world spotlight: "+str(stage))
			var marker: Node3D = session.get_node("Goal" if stage == &"alarm" else "Start")
			check(camera.focus.distance_to(marker.global_position) < 0.1 and camera.size < director._overview.size,"Camera frames the spoken subject")
	director._set_stage(&"camera")
	await frames(45)
	check(not director.camera_actions.has(true),"Cinematic movement is excluded from camera lesson")
	var pane: Control = director.overlay.panel
	director._set_stage(&"arrival")
	await frames(20)
	check(pane.position.y == 96 and pane.size.x == 460,"Story dialogue changes placement and width")
	director.overlay.set_context(&"demo")
	director.overlay._fit()
	check(pane.custom_minimum_size.x == 345 and pane.size.x < 460,"Action panel can shrink after a wider story panel")
	director.overlay.avoid_target(PackedVector2Array([Vector2(0,80),Vector2(500,80),Vector2(500,800),Vector2(0,800)]))
	check(not pane.get_global_rect().intersects(Rect2(0,80,500,720)),"Dialogue immediately clears a clickable target")

func codex_viewer(camera: Camera3D) -> void:
	var hud: Node = session.get_node("LevelHUD")
	hud.open_progress()
	var page: Control = hud.progress_page
	page.focus_entry(ProgressCatalog.sections()[0].entries[0].id)
	check(page.demonstrate_button.visible,"Towers page offers attack demonstration")
	var focus_before: Vector3 = camera.focus
	var gold: int = shop.coins
	var combat_time: float = cards.towers.combat.elapsed
	for i in 3:
		page.demonstrate_button.pressed.emit()
		var viewer: Node = page.showcase
		check(get_tree().paused and viewer.viewport.own_world_3d,"Codex viewer keeps the game paused in a separate world")
		check(await until(func(): return viewer.demo.observed,1500),"Codex demonstration attacks while main level is paused")
		var demo_camera: Camera3D = viewer.viewport.get_camera_3d()
		var tower_point := demo_camera.unproject_position(viewer.demo.tower.global_position+Vector3.UP*0.35)
		await click_at(viewer.get_global_transform_with_canvas()*tower_point)
		check(viewer.demo.inspection.target == viewer.demo.tower,"Codex container forwards actual clicks to its own camera and inspector")
		await frames(18)
		check(viewer.demo.inspection.panel.visible and viewer.demo.inspection.panel.modulate.a > 0.9,"Details fade in while the underlying level is paused")
		check(cards.towers.combat.elapsed == combat_time and shop.coins == gold,"Paused codex cannot advance real combat or economy")
		var old: WeakRef = weakref(viewer)
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE; escape.pressed = true
		page._input(escape)
		await frames(4)
		check(old.get_ref() == null and page.visible and get_tree().paused and Engine.time_scale == 0,"Escape closes only demo and restores paused time scale")
		check(camera.focus == focus_before,"Codex preserves real camera")
	page._show_detail(ProgressCatalog.sections()[2].entries[0])
	check(not page.demonstrate_button.visible,"Non-tower entry has no tower demo action")
	page.focus_entry(ProgressCatalog.sections()[0].entries[0].id)
	page._open_showcase()
	page.hide()
	await frames(4)
	check(not is_instance_valid(page.showcase) and Engine.time_scale == 0,"Hiding progress during setup releases viewer immediately")
	hud.set_paused(false)
	check(not get_tree().paused and Engine.time_scale == 1,"Normal resume restores game speed")

func broadside_build() -> void:
	session.current_wave = 1
	director.guided = false
	director._set_stage(&"free")
	# Follow the real skipped-wave transition, including clearing its forced offer.
	director.after_wave()
	for supplied: BuildCard in cards.cards.duplicate():
		if supplied.tower != null: check(await place_valid(supplied) != null,"Preparation fixture deploys its supplied cards before shopping")
	shop.prepare_opening_shop()
	shop.grant_gold(240,"broadside_repetition_fixture")
	var definition: TowerDefinition = preload("res://assets/data/towers/broadside.tres")
	for i in 6:
		var card := BuildCard.from_parts(definition,definition.first_tile_preset())
		var offers: Array[BuildCard] = shop.offers.duplicate()
		offers[0] = card
		shop._accept_deal(offers)
		await open_shop()
		var gold: int = shop.coins
		check(shop.buy(0) and shop.coins == gold-card.price,"Broadside is bought through the real shop at its official price")
		shop.close_shop()
		var tower := await place_valid(card)
		check(tower != null,"Second-wave preparation places a real broadside recipe")
		check(cards.build_history.available(),"Broadside placement can be undone")
		cards.build_history.undo()
		await until(func(): return not cards.controller.computing)
		cards.cards.erase(card)
		cards._dirty = true

func warmup_lifetime(camera: Camera3D) -> void:
	var before := camera.get_child_count()
	for i in 6:
		var renderer := Flow.new()
		renderer.material_override = ShaderMaterial.new()
		renderer.material_override.shader = preload("res://assets/shaders/road_flow.gdshader")
		viewport.add_child(renderer)
		await frames(2)
		check(camera.get_child_count() == before+1,"Renderer owns exactly one warmup resident")
		check(not renderer._resident.visible,"A prepared route shader stops submitting its warmup mesh")
		check(renderer._resident.material_override != renderer.material_override and not renderer._resident.material_override.get_shader_parameter("data_ready"),"Warmup never samples mutable route data")
		renderer.queue_free()
		await frames(3)
		check(camera.get_child_count() == before,"Warmup dies with renderer even on an external camera")
