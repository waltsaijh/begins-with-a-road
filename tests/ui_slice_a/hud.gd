extends Node
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
var failures: Array[String] = []
var checks := 0
var scene: Node3D
func _ready() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)
func frames(count := 4) -> void:
	for i in count: await get_tree().process_frame
func wait_real(seconds: float) -> void:
	await get_tree().create_timer(seconds,true,false,true).timeout
func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Artifacts.path("ui_slice_a/"+name+".png"))
func click(button: Control) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	get_viewport().push_input(motion,true)
	await frames(2)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event,true)
		await frames(2)

func hover_capture(control: Control, local_point: Vector2, name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var motion := InputEventMouseMotion.new()
	motion.position = control.get_global_transform_with_canvas()*local_point
	get_viewport().push_input(motion,true)
	await wait_real(0.8)
	await capture(name)
func run() -> void:
	var old_path: String = LevelProgress.save_path
	var old_completed: Dictionary = LevelProgress._completed.duplicate()
	var old_enemies: Dictionary = LevelProgress._encountered.duplicate()
	var path := Artifacts.path("ui_slice_a/progress.cfg")
	# A v1 save without a codex must stay readable, including unknown sections.
	var legacy := ConfigFile.new()
	legacy.set_value("progress","version",1)
	legacy.set_value("progress","completed",PackedStringArray(["older_level"]))
	legacy.set_value("future","keep","yes")
	legacy.save(path)
	check(LevelProgress.load_progress(path) == OK and LevelProgress.snapshot().has("older_level") and not LevelProgress.enemy_unlocked("quickfeet"),"v1 save loads with empty codex")
	legacy.set_value("codex","encountered",PackedStringArray(LevelProgress.ENEMY_ALIASES.keys()))
	legacy.save(path)
	check(LevelProgress.load_progress(path) == OK,"legacy enemy IDs load")
	for old_id: String in LevelProgress.ENEMY_ALIASES:
		check(LevelProgress.enemy_unlocked(old_id) and LevelProgress.enemy_unlocked(LevelProgress.ENEMY_ALIASES[old_id]),"renamed enemy retains its persistent unlock: "+old_id)
	check(LevelProgress._save() == OK and LevelProgress.load_progress(path) == OK and LevelProgress.snapshot().has("older_level"),"migrated codex roundtrips without losing completion")
	scene = load("res://scenes/level.tscn").instantiate()
	add_child(scene)
	await frames(12)
	var shop: Node = scene.get_node("CardPlacement/Shop")
	var hud: Node = scene.get_node("LevelHUD")
	var wave: Node = scene.get_node("EnemyWave")
	var guide: Node = scene.enemy_intelligence
	var timeline: Control = hud.get_node("Header/WaveTimeline")
	var choice: Node = scene.relic_choice
	var relics: RunRelics = scene.get_node("TowerMap").relics
	var integrity: Button = scene.run_status.get_node("Integrity")
	check(integrity.icon != null and integrity.text == "20" and integrity.tooltip_text.contains("20 / 20"),"defense uses an icon and number with full health on hover")
	var header_y: float = hud.speed_button.get_global_rect().get_center().y
	for control: Control in [integrity,hud.get_node("Header/Balance"),guide.toggle,choice.get_node("RelicBar")]:
		check(absf(control.get_global_rect().get_center().y-header_y) <= 3,"status control shares the top row: "+str(control.name))
	check(absf(timeline.global_position.y+43-header_y) <= 3,"timeline markers share the status row: marker=%s status=%s" % [timeline.global_position.y+43,header_y])
	check(is_equal_approx(hud.status_row_rect.get_center().x,get_viewport().get_visible_rect().size.x*0.5),"compact status group is centered")
	check(not hud.get_node("Header/Balance").tooltip_text.is_empty() and not hud.speed_button.tooltip_text.is_empty() and not hud.pause_button.tooltip_text.is_empty(),"gold/speed/pause expose hover explanations")
	check(timeline.reward_indices() == PackedInt32Array([2,5,7,10]),"formal timeline marks exactly four relic choices")
	var final_reward_level: LevelDefinition = scene.level.duplicate(true)
	final_reward_level.relic_waves = PackedInt32Array()
	final_reward_level.reward_final_act = true
	timeline.configure(final_reward_level)
	check(timeline.reward_indices() == PackedInt32Array([2,5,8,11,12]) and is_equal_approx(timeline.reward_fraction(12),1.0),"optional final ACT reward has its own final milestone")
	timeline.configure(scene.level)
	check(timeline._get_tooltip(timeline.event_position("wave",0)).contains("1 / 13"),"wave node explains global progress")
	check(timeline._get_tooltip(timeline.event_position("relic",2)).contains("ACT I"),"relic node explains its ACT reward")
	check(scene.level.wave_count() == 13 and scene.level.acts.size() == 5,"formal five ACT/thirteen waves")
	check(guide.seen.is_empty() and guide.pending.is_empty() and not guide.toggle.visible,"No permanent intelligence button before discovery")
	check(not choice.get_node("RelicBar").visible,"empty relic bar has no empty slots")
	check(shop.offers.size() == 4 and shop.view.slots.size() == 5,"opening shop four offers plus reroll")
	for i in 20:
		var offers: Array = shop.roll_offers()
		check(offers.size() == 4 and offers.all(func(card): return card.tower != null and card.traffic == null),"normal deals contain only four towers")
	var towers: Array = shop.catalog.duplicate()
	shop.catalog.clear()
	check(shop.roll_offers().is_empty() and not shop.traffic_catalog.is_empty(),"support cannot rescue an invalid tower pool")
	shop.catalog.assign(towers)
	var relic: RelicDefinition = relics.catalog.find(&"global_damage")
	var state: int = relics._rng.state
	check(relics.acquire(relic) and relics.acquire(relic),"repeatable relic can stack")
	check(relics.held[relic.id] == 2 and choice.get_node("RelicBar/Scroll/Items").get_child_count() == 1,"one icon reflects stacked count")
	check(choice.get_node("RelicBar/Scroll/Items").get_child(0).tooltip_text.contains(relic.localized_description()),"tooltip includes effect")
	check(relics._rng.state == state,"relic UI consumes no reward RNG")
	var held_before := relics.held.duplicate()
	choice.set_collapsed(true)
	await choice._bar_motion.finished
	await frames(2)
	check(choice.collapsed and not choice.get_node("RelicBar/Scroll").visible and choice.get_node("RelicBar/Toggle").text == "2","Collapsed relics show one icon and total stacks: p=%s count=%s" % [choice._bar_progress,choice.get_node("RelicBar/Toggle").text])
	check(relics.held == held_before and is_equal_approx(choice.bar_width(),56),"Collapsing releases header width without affecting relics: width=%s" % choice.bar_width())
	await capture("relics_collapsed")
	check(relics.acquire(relic) and choice.collapsed and choice.get_node("RelicBar/Toggle").text == "3","New relic updates collapsed count without forcing expansion")
	# Restore the gameplay fixture, then exercise the real narrow header layout.
	relics.held = held_before.duplicate()
	choice._refresh_collection()
	var window := get_tree().root
	var original_size := window.size
	var original_scale := window.content_scale_size
	window.content_scale_size = Vector2i(800,600)
	window.size = Vector2i(800,600)
	await frames(8)
	check(choice._bar_limit < 98 and is_equal_approx(choice.bar_width(),56),"Narrow header keeps the compact relic control")
	choice.get_node("RelicBar/Toggle").pressed.emit()
	await choice._bar_motion.finished
	await frames(2)
	check(choice.get_node("RelicBar/Scroll").visible and choice._narrow_open,"Narrow header expands the original relic row")
	check(choice.get_node("RelicBar/Scroll").get_global_rect().position.y >= choice.get_node("RelicBar/Toggle").get_global_rect().end.y,"Narrow relic row opens below the header")
	await capture("relics_narrow_expanded")
	choice.get_node("RelicBar/Toggle").pressed.emit()
	await choice._bar_motion.finished
	check(not choice.get_node("RelicBar/Scroll").visible,"Narrow relic row closes again")
	window.content_scale_size = original_scale
	window.size = original_size
	await frames(8)
	choice.set_collapsed(false)
	await choice._bar_motion.finished
	await frames(2)
	check(choice.get_node("RelicBar/Scroll").visible,"Relic icons expand again")
	shop.open_shop()
	shop.view.finish_animation()
	await wait_real(0.4)
	await capture("shop_relics")
	await hover_capture(integrity,integrity.size*0.5,"health_tooltip")
	var wallet: int = shop.coins
	var fee: int = shop.reroll_price
	check(shop.reroll() and shop.coins == wallet-fee and shop.offers.size() == 4,"reroll four cards charges original fee")
	check(not shop.reroll(),"reroll animation blocks duplicate charge")
	shop.view._stop_reroll_animation()
	shop.view.finish_animation()
	shop.close_shop()
	check(timeline.size.x > 300 and timeline.get_node("Track").visible and timeline.get_node("Acts").visible,"timeline retains its ACT label")
	check(is_equal_approx(hud.status_row_rect.get_center().x,get_viewport().get_visible_rect().size.x*0.5),"status group remains centered")
	check(absf(hud.get_node("Header/Actions").position.x-timeline.get_global_rect().end.x-(70.0 if guide.toggle.visible else 16.0)) < 0.1,"actions keep their gap beside the timeline")
	check(timeline.reward_indices().size() == 4 and timeline._get_tooltip(timeline.event_position("relic",2)).contains("ACT I"),"timeline has four relic icons with hover details")
	await capture("timeline")
	var width: float = timeline.size.x
	if DisplayServer.get_name() != "headless": await click(timeline)
	check(timeline.size.x == width,"clicking the timeline does not change it")
	await hover_capture(timeline,timeline.event_position("relic",2),"relic_node_tooltip")
	var anchor: Vector2 = timeline.position
	timeline.set_state(6,0.5,true)
	check(timeline.position == anchor and scene.current_wave == 0,"progress display does not move HUD or advance simulation")
	timeline.set_state(0,0,false)
	timeline.set_state(2,1,true)
	scene.choosing_relic = true
	timeline.set_reward_active(true)
	check(timeline.reward_active,"current relic choice stays marked")
	await capture("relic_milestone_active")
	scene.choosing_relic = false
	timeline.set_reward_active(false)
	timeline.set_state(0,0,false)
	# Opening an icon from gameplay and from an already-paused HUD restores each state.
	Engine.time_scale = 2.0
	choice.open_collection(relic)
	check(get_tree().paused and hud.inspection_owner == choice,"relic detail uses HUD pause ownership")
	await capture("relic_detail")
	check(not hud.begin_inspection(guide),"another detail panel cannot steal the pause lease")
	hud.open_progress()
	hud.open_settings()
	check(not hud.progress_page.visible and not hud.settings_page.visible and hud.inspection_owner == choice,"catalog/settings cannot steal an inspection pause")
	choice.close_collection()
	check(not get_tree().paused and not hud.pause_requested and Engine.time_scale == 2.0,"detail restores gameplay and speed")
	hud.set_paused(true)
	await wait_real(0.4)
	await capture("pause_menu")
	check(hud.get_node_or_null("PauseBlocker/Menu/Margin/Actions/Codex") == null,"the progress page is the only catalog")
	hud.open_progress()
	hud.progress_page._select(1)
	check(hud.progress_page.rows.get_child(0).get_node("Text/Name").text == "???","catalog conceals undiscovered enemies")
	hud.progress_page.close()
	check(get_tree().paused and hud.pause_requested and hud.pause_menu.get_node("Menu").visible,"closing the catalog restores prior pause menu")
	hud.set_paused(false)
	# Also preserve a pause requested outside the HUD.
	get_tree().paused = true
	Engine.time_scale = 4.0
	choice.open_collection(relic)
	choice.close_collection()
	check(get_tree().paused and Engine.time_scale == 4.0 and not hud.pause_requested,"external pause is preserved")
	get_tree().paused = false
	Engine.time_scale = 1.0
	# Actual formal first-wave spawn, not the preview/recipe, triggers discovery.
	scene._on_start_requested()
	scene._advance_wave_start(1.5)
	wave._process(6.1)
	check(wave.active and guide.seen.has("quickfeet") and guide.pending.size() == 1 and not get_tree().paused,"actual spawn queues a single nonblocking notice")
	var spawned: int = wave.spawned
	var focus := get_viewport().gui_get_focus_owner()
	guide._on_enemy_spawned(wave.living_enemies()[0])
	check(guide.pending.size() == 1 and get_viewport().gui_get_focus_owner() == focus,"repeated enemy neither duplicates nor steals focus")
	# Spawn two additional real enemy instances on existing frozen test routes.
	for id in ["soldier","heavy"]:
		var profile := TroopCatalog.find(id)
		var batch: Dictionary = scene.get_node("PortalMap").prepare_route_batch(profile,1)
		var route: Dictionary = batch.routes[0]
		var points: PackedVector3Array = preload("res://scripts/enemies/spawning/route_waypoints.gd").for_route(route,scene.get_node("TileMap"),{},0)
		wave._spawn_entry({"id":10000+wave.spawned,"profile":profile,"route":route,"points":points,"health":profile.max_health,"shield":profile.max_shield,"speed":0.1})
	check(guide.pending.size() == 3 and guide.read.is_empty(),"multiple actual enemy types queue separately from read state")
	check(guide.toggle.text.is_empty() and guide.toggle.icon != null and guide.toggle.get_node("Badge/Count").text == "3","One icon carries the unread count without permanent text")
	check(guide.toggle.get_node("Badge").position.x < 0 and guide.toggle.get_node("Badge").position.y < 0,"Unread badge sits at the top left of the icon")
	await frames(4)
	await capture("discovery_notice")
	if DisplayServer.get_name() == "headless": guide.open_notifications()
	else: await click(guide.toggle)
	var page: Control = guide.detail
	check(page.visible and not hud.progress_page.visible and get_tree().paused and hud.inspection_owner == guide,"Notification opens only the local enemy window and pauses combat")
	var shown := TroopCatalog.find("quickfeet").localized_name()
	check(page.column.get_node("Name").text == shown and page.preview.model != null,"The first new enemy uses the catalog model and text")
	check(guide.pending.is_empty() and guide.read.size() == 1 and not guide.toggle.visible,"Click consumes the notification batch without marking unseen pages read")
	var preview_rotation: float = page.preview._pivot.rotation.y
	await wait_real(0.12)
	check(not is_equal_approx(preview_rotation,page.preview._pivot.rotation.y),"Enemy model keeps rotating while gameplay is paused")
	await click(page.next)
	check(page.profiles[page.selected].troop_name == "soldier" and guide.read.size() == 2,"Next button shows the second newly discovered enemy")
	await click(page.next)
	check(page.profiles[page.selected].troop_name == "heavy" and guide.read.size() == 3,"Next button shows the last newly discovered enemy")
	for i in 5:
		var tab := InputEventKey.new()
		tab.keycode = KEY_TAB
		tab.pressed = true
		get_viewport().push_input(tab,true)
		check(page.is_ancestor_of(get_viewport().gui_get_focus_owner()),"Keyboard focus stays in the intelligence window")
	var intel_window := get_tree().root
	var intel_original_size := intel_window.size
	var intel_original_scale := intel_window.content_scale_size
	var intel_original_locale := TranslationServer.get_locale()
	for locale in ["en","zh_TW"]:
		TranslationServer.set_locale(locale)
		intel_window.content_scale_size = Vector2i(640,480)
		intel_window.size = Vector2i(640,480)
		await frames(4)
		check(Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size).encloses(page.panel.get_global_rect()),"Intelligence panel fits a 640x480 viewport in "+locale)
		check(page.column.size.x > 200 and page.preview.size.x >= 180,"Narrow view preserves room for model and scrollable text")
	intel_window.size = intel_original_size
	intel_window.content_scale_size = intel_original_scale
	TranslationServer.set_locale(intel_original_locale)
	await frames(4)
	await capture("new_enemy_detail")
	var close_key := InputEventKey.new()
	close_key.keycode = KEY_ESCAPE
	close_key.pressed = true
	get_viewport().push_input(close_key,true)
	await frames()
	check(not page.visible and not get_tree().paused and page.preview.model == null and hud.inspection_owner == null,"Escape closes intelligence, releases preview, and restores gameplay")
	check(not guide.toggle.visible,"Reading the batch removes the notification button")
	check(wave.spawned >= spawned+2,"UI keeps real spawned enemy instances")
	guide._on_enemy_spawned(wave.living_enemies()[0])
	check(guide.pending.is_empty(),"Later appearance does not notify again")
	# A different previously unknown profile causes a new notification after dismissal.
	var scout_profile := TroopCatalog.find("scout")
	var scout_batch: Dictionary = scene.get_node("PortalMap").prepare_route_batch(scout_profile,1)
	var scout_route: Dictionary = scout_batch.routes[0]
	var scout_points: PackedVector3Array = preload("res://scripts/enemies/spawning/route_waypoints.gd").for_route(scout_route,scene.get_node("TileMap"),{},0)
	wave._spawn_entry({"id":20000,"profile":scout_profile,"route":scout_route,"points":scout_points,"health":scout_profile.max_health,"shield":scout_profile.max_shield,"speed":0.1})
	check(guide.pending.size() == 1 and guide.toggle.visible,"Another unknown enemy brings the notification back")
	await click(guide.toggle)
	check(page.visible and page.profiles.size() == 1 and not page.get_node("Panel/Margin/Layout/Footer").visible,"One new enemy has no redundant page controls")
	page.close()
	check(not guide.toggle.visible,"Closing the next batch also dismisses its notification")
	hud.set_paused(true)
	hud.open_progress()
	hud.progress_page._select(1)
	for i in 6:
		var tab := InputEventKey.new()
		tab.keycode = KEY_TAB
		tab.pressed = true
		get_viewport().push_input(tab,true)
		check(hud.progress_page.is_ancestor_of(get_viewport().gui_get_focus_owner()),"Tab focus remains inside the catalog")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	get_viewport().push_input(escape,true)
	await frames()
	check(not hud.progress_page.visible and get_tree().paused,"Escape closes the catalog back to the pause menu")
	hud.set_paused(false)
	await frames()
	for profile in TroopCatalog.all():
		LevelProgress.encounter_enemy(profile.troop_name)
		check(not profile.route_description().contains("Softmax"),"route text contains no developer algorithm terms")
	check(LevelProgress.mark_completed("new_level") == OK,"level completion can still save")
	var saved := ConfigFile.new()
	saved.load(path)
	check(saved.get_value("future","keep") == "yes" and saved.get_value("progress","completed").has("older_level"),"codex save preserves old completion and unknown sections")
	check(LevelProgress.load_progress(path) == OK and LevelProgress.enemy_unlocked("heavy"),"codex reload preserves unlocks")
	scene.free()
	await frames()
	scene = load("res://scenes/level.tscn").instantiate()
	add_child(scene)
	await frames(8)
	guide = scene.enemy_intelligence
	check(guide.seen.is_empty() and guide.pending.is_empty() and LevelProgress.enemy_unlocked("heavy"),"New run retains discovered enemies without restoring old notifications")
	var known := preload("res://scenes/enemies/enemy.tscn").instantiate()
	known.troop = TroopCatalog.find("heavy")
	guide._on_enemy_spawned(known)
	check(guide.pending.is_empty() and not guide.toggle.visible,"Known enemies do not notify again in another run")
	known.free()
	scene.free()
	LevelProgress.save_path = old_path
	LevelProgress._completed = old_completed
	LevelProgress._encountered = old_enemies
	get_tree().paused = false
	Engine.time_scale = 1.0
	var result := {"checks":checks,"failures":failures,"rendered":DisplayServer.get_name() != "headless"}
	FileAccess.open(Artifacts.path("ui_slice_a/results.json"),FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
	print("UI_SLICE_A ",JSON.stringify(result))
	if not OS.has_feature("web"): get_tree().quit(0 if failures.is_empty() else 1)
