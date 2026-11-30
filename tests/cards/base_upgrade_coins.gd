extends Node
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
var failures: Array[String] = []
var checks := 0

func _ready() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)
func frames(count := 3) -> void:
	for i in count: await get_tree().process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	get_viewport().push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event,true)
	await frames()

func run() -> void:
	var session := preload("res://scenes/level.tscn").instantiate()
	session.level = Fixture.level("")
	session.level.opening_shop = true
	add_child(session)
	await frames(40)
	var cards: Node = session.get_node("CardPlacement")
	var towers: Node = session.get_node("TowerMap")
	var shop: Node = cards.get_node("Shop")
	var goal: Node3D = session.get_node("Goal")
	var camera: Camera3D = session.get_node("Camera3D")
	var arc: Control = shop.view.get_node("BaseUpgrades")
	check(towers.base_reserved_cells().size() == 9,"Formal level reserves nine base cells")
	check(goal.get_node("Visual").scene_file_path == "res://assets/models/endpoints/castle.tscn","City uses the campaign castle")
	var support: Array[Vector3i] = []
	for cell: Vector2i in towers.base_reserved_cells(): support.append(Vector3i(cell.x,0,cell.y))
	cards.placement.add_cells(support)
	for cell in support:
		check(towers.place_tower(cell) == null,"Direct tower placement cannot occupy base at "+str(cell))
	check(towers.blocked_occupancy().is_empty(),"Base reservation does not block navigation to its center")
	var preset := TilePreset.new()
	var card := BuildCard.from_parts(load("res://assets/data/towers/sentry.tres"),preset)
	var plan: Dictionary = towers.construction_plan([{"card":card,"anchor":Vector3i(7,0,1)}])
	check(not plan.ok and plan.error.contains("基地"),"Staged tower placement also protects the base")
	var outside := Vector3i(7,0,2)
	var extra: Array[Vector3i] = [outside]
	cards.placement.add_cells(extra)
	check(towers.place_tower(outside) != null,"Tower just outside the base remains buildable")
	shop.open_base_upgrades()
	var source := camera.unproject_position(goal.to_global(Vector3(0,1.4,0)))
	for slot: Control in shop.view.slots:
		check((slot.get_global_transform_with_canvas()*(slot.size*0.5)).distance_to(source) < 1,"Each shop card starts at the projected base")
	await get_tree().create_timer(0.12).timeout
	check(shop.view.slots[1].scale.x > shop.view.slots[0].scale.x,"Offers leave the base before the reroll card")
	await get_tree().create_timer(0.65).timeout
	check(not shop.view._animating and shop.view.get_node("Root").visible,"Dealing finishes naturally without hiding the shop")
	shop.view.finish_animation()
	check(arc.tower_goal == 5 and arc.towers_filled == 0,"New construction leaves the service track empty")
	shop.grant_gold(100,"test")
	var inventory: int = cards.cards.size()
	var purchase_balance: int = shop.coins
	var price: int = shop.prices[0]
	await click(shop.view.slots[1].get_node("Face/Card").get_global_rect().get_center())
	check(cards.cards.size() == inventory+1 and shop.coins == purchase_balance-price,"Actual shop purchase works while base progress is visible")
	shop.view.finish_animation()
	var deals: int = shop.deals
	var reroll_balance: int = shop.coins
	var reroll_cost: int = shop.current_reroll_price()
	await click(shop.view.slots[0].get_node("Face/Back").get_global_rect().get_center())
	check(shop.deals == deals+1 and shop.coins == reroll_balance-reroll_cost,"Actual reroll works alongside the base menu")
	shop.view.finish_animation()
	check(arc.visible and arc.coins.is_empty(),"Below threshold shows progress without locked upgrade coins")
	await click(Vector2(12,180))
	check(not shop.view.opened and not arc.is_processing(),"Clicking empty space closes and stops the arc")
	# Realistic five-tower snapshot: two heavy towers and the universal supply option.
	cards.milestone_counts[1] = {"mortar":2,"sentry":3}
	shop._refresh_upgrades()
	shop.open_base_upgrades()
	shop.view.finish_animation()
	check(arc.compact_entry.visible and arc.coins.is_empty() and arc.towers_filled == 5,"Full milestone shows one level coin")
	arc._process(0.14)
	check(arc._lit_cells == 1,"First new tower lights individually")
	shop.close_shop()
	shop.open_base_upgrades()
	check(arc._lit_cells == 5,"Reopening skips the already announced batch")
	await click(arc.compact_entry.get_global_rect().get_center())
	shop.view.finish_animation()
	check(arc.coins.size() == 2,"Only eligible options become coins")
	var description: String = arc.coins[0].detail
	check(description.contains("200") and description.contains("1.5") and not description.contains("≥") and not description.contains("mortar"),"Upgrade tooltip shows actual spell values without tower prerequisites")
	check(arc.get_children().filter(func(child): return child is Label).size() == 1 and arc.tower_goal == 10,"New level shows progress toward ten towers")
	check(is_equal_approx(arc.coins[1].position.y-arc.coins[0].position.y,58),"Two choices keep compact spacing instead of filling a semicircle")
	check(arc.coins[0].get_global_rect().size.x < 48,"Coins are smaller than the original 68 pixel targets")
	for coin: Button in arc.coins:
		check(coin._has_point(coin.size*0.5) and not coin._has_point(Vector2.ONE),"Coin hit area is circular")
		check(not coin.tooltip_text.is_empty(),"Upgrade details remain available on hover")
	var money: int = shop.coins
	get_tree().root.propagate_notification(NOTIFICATION_WM_WINDOW_FOCUS_IN)
	get_viewport().mouse_entered.emit()
	var chosen: Button = arc.coins[0]
	await click(chosen.get_global_rect().get_center())
	check(chosen.get_parent() == shop.view and chosen.mouse_filter == Control.MOUSE_FILTER_IGNORE,"Accepted coin flips outside the closed menu without capturing input")
	check(cards.base_level == 2 and shop.coins == money,"Actual coin click upgrades exactly once without spending gold")
	check(not arc.visible and not shop.view.opened,"Successful choice collapses the upgrade arc")
	# Camera-routed clicks must continue reaching the base while its menu is open.
	var base_point := camera.unproject_position(goal.to_global(Vector3(0,2.4,0)))
	shop._base_clicks.assign([Time.get_ticks_msec()-5100])
	for i in 4: await click(base_point)
	check(shop._base_confetti._particles.is_empty(),"Expired clicks do not contribute to the five-click secret")
	await click(base_point)
	check(shop._base_confetti._particles.size() == 48 and shop.view.opened,"Five real clicks emit 48 pieces without closing the menu")
	check(shop._base_confetti._sound.stream.resource_path == "res://assets/audio/ui/easter_egg.mp3" and shop._base_confetti._sound.bus == &"Combat" and shop._base_confetti._sound.max_polyphony == 1,"Secret uses the supplied sound through one Combat voice")
	print("EASTER_EGG_AUDIO_SECONDS ",shop._base_confetti._sound.stream.get_length())
	var paper: Dictionary = shop._base_confetti._particles[0]
	var confetti: Control = shop._base_confetti
	var saved_age: float = confetti._elapsed
	confetti._elapsed = paper.delay+0.05
	var initial_pose: Dictionary = confetti.particle_pose(paper)
	confetti._elapsed = paper.delay+0.9
	var high_pose: Dictionary = confetti.particle_pose(paper)
	confetti._elapsed = paper.delay+2.0
	var falling_pose: Dictionary = confetti.particle_pose(paper)
	check(high_pose.position.y < initial_pose.position.y-80 and falling_pose.position.y > high_pose.position.y+80,"Paper rises high before visibly falling")
	confetti._elapsed = saved_age
	var ready_at: int = shop._base_burst_ready
	for i in 5: await click(base_point)
	check(shop._base_burst_ready == ready_at and shop._base_confetti._particles.size() == 48,"Continued clicking cannot stack or restart bursts during cooldown")
	check(shop.coins == money and cards.base_level == 2,"Secret changes neither gold nor upgrades")
	await get_tree().create_timer(2.8).timeout
	check(shop._base_confetti._particles.is_empty() and not shop._base_confetti.is_processing(),"Base confetti cleans itself up after one short burst")
	shop._base_clicks.assign([Time.get_ticks_msec()-4000,Time.get_ticks_msec()-3000,Time.get_ticks_msec()-2000,Time.get_ticks_msec()-1000])
	await click(base_point)
	check(shop._base_confetti._particles.size() == 48,"Clicks spread across five seconds still trigger the secret")
	shop._base_confetti.clear()
	shop.close_shop()
	# Presentation stress fixture: five choices, independent of gameplay eligibility.
	var options: Array[Dictionary] = []
	for i in 5:
		options.append({"id":str(i),"title":"Upgrade option "+str(i),"detail":"Effect description","icon":null,"color":Color.WHITE})
	var window := get_tree().root
	var old_size := window.size
	var old_scale := window.content_scale_size
	window.content_scale_size = Vector2i(800,600)
	window.size = Vector2i(800,600)
	await frames()
	arc.set_options(options,4,15)
	check(arc.tower_goal == 0 and arc.towers_filled == 0,"Maximum level hides the completed build requirement")
	arc.set_options(options,2,5,false,true)
	check(arc.tower_goal == 10 and arc.towers_filled == 5,"Second milestone displays ten silhouettes with five filled")
	arc.open_for(goal)
	arc.finish_animation()
	var bounds := Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size)
	for i in arc.coins.size():
		var rect: Rect2 = arc.coins[i].get_global_rect()
		check(bounds.encloses(rect),"Coin fits narrow viewport")
		for j in range(i+1,arc.coins.size()):
			check(not rect.intersects(arc.coins[j].get_global_rect()),"Coin targets do not overlap")
	check(arc.coins[2].position.x > arc.coins[0].position.x and arc.coins[2].position.x-arc.coins[0].position.x <= 13,"Top-to-bottom options have only a slight bow")
	var anchor := goal.to_global(Vector3(0,0.6,0))
	var relative: Vector2 = arc.coins[2].position-camera.unproject_position(anchor)
	var original_size: float = camera.size
	for angle in [0.0,PI*0.5,PI,PI*1.5]:
		camera.azimuth = angle
		for zoom in [0.6,1.0,1.5]:
			camera.size = original_size*zoom
			camera.update_pose()
			await frames()
			check((arc.coins[2].position-camera.unproject_position(anchor)).is_equal_approx(relative),"Orbit and zoom preserve menu offset from the base")
	var before: Vector2 = arc.coins[2].position
	camera.focus += Vector3(10,0,0)
	camera.update_pose()
	await frames()
	check(not arc.coins[2].position.is_equal_approx(before),"Open coins follow camera movement")
	arc.dismiss()
	options.clear()
	arc.set_options(options,3,15)
	arc.open_for(goal)
	check(arc._reveal_end-arc._lit_cells == 5,"A large backlog animates only the latest five cells")
	arc.dismiss()
	var tower: DefenseTower = towers.towers.values()[0]
	check(tower.upgrade(),"Tower upgrade succeeds")
	check(tower.find_children("*","Label3D",true,false).any(func(label): return label.text == tr("upgrade.level_up") and label.modulate == Color("64bdff")),"Tower upgrade displays the shared blue level-up text")
	window.size = old_size
	window.content_scale_size = old_scale
	session.queue_free()
	await frames()
	print("BASE_UPGRADE_COINS "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
