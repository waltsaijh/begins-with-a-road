extends Node
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
class TestViewport extends SubViewport:
	signal mouse_entered
	signal mouse_exited
var failures: Array[String] = []
var checks := 0
var viewport: SubViewport
var session: Node3D
var cards: Node
var shop: Node
var director: Node
var wave: Node
var _began := 0

func _ready() -> void:
	_began = Time.get_ticks_msec()
	verify.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec()-_began > 90000:
		check(false,"90-second watchdog")
		finish()

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures.append(message)
		push_error(message)
	return ok

func frames(n := 3) -> void:
	for i in n: await get_tree().process_frame

func until(predicate: Callable, budget := 600) -> bool:
	for i in budget:
		if predicate.call(): return true
		await get_tree().process_frame
	return predicate.call()

func action(id: StringName) -> void:
	await frames(1)
	director._on_action(id)
	await frames(2)

func open_shop() -> void:
	shop.open_shop()
	shop.view.finish_animation()
	await frames()

func place_valid(card: BuildCard, excluded_turn := -1, new_site := false) -> Node3D:
	await until(func(): return not cards.controller.computing)
	cards.select_card(cards.cards.find(card),false)
	for turn in 4:
		if turn == excluded_turn or not card.allows_rotation(turn): continue
		cards.turns = turn
		for z in range(-3,10):
			for x in range(-2,15):
				var at := Vector3i(x,0,z)
				if new_site and cards.towers.upgrade_target(at,card) != null: continue
				if cards.towers.validate_card(card,at,turn).is_empty():
					var result: Node3D = cards.place_selected(at)
					await frames()
					return result
	check(false,"No legal placement for "+card.localized_name()+" in "+str(director.stage))
	return null

func finish() -> void:
	set_process(false)
	var output := {"checks":checks,"failures":failures,"elapsed_ms":Time.get_ticks_msec()-_began}
	var path := Artifacts.path("tutorial_campaign/run_%d.json" % Time.get_unix_time_from_system())
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(output,"\t"))
	print("CAMPAIGN_RESULT ",JSON.stringify(output))
	if is_instance_valid(session): session.queue_free()
	await frames(4)
	if is_instance_valid(viewport): viewport.queue_free()
	await frames(2)
	get_tree().quit(0 if failures.is_empty() else 1)

func verify() -> void:
	LevelProgress.load_progress(Artifacts.path("tutorial_campaign/test_progress.cfg"))
	LevelProgress._completed.clear()
	LevelProgress._encountered.clear()
	TranslationServer.set_locale("zh_TW")
	viewport = TestViewport.new()
	viewport.size = Vector2i(1280,800)
	add_child(viewport)
	session = preload("res://scenes/levels/first_campaign.tscn").instantiate()
	viewport.add_child(session)
	director = session.tutorial
	cards = session.get_node("CardPlacement")
	shop = cards.get_node("Shop")
	wave = session.get_node("EnemyWave")
	await until(func(): return not cards.controller.computing)
	check(session.level.configuration_error().is_empty() and session.level.wave_count() == 6,"Valid six-wave first level")
	check(director.stage == &"mode" and cards.cards.is_empty() and cards.towers.towers.is_empty(),"First level starts with an empty hand and no deployed towers")
	check(not wave.start_wave() and not shop.can_open(),"Mode choice guards real start and shop APIs")
	check(director.definition.first_purchase.make_card().price == director.definition.first_purchase.tower.card_price,"First purchase uses official price")
	check(director.definition.second_purchase.make_card().price == director.definition.second_purchase.tower.card_price,"Second purchase uses official price")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	viewport.push_input(space,true)
	await frames()
	check(director.stage == &"mode","Space leaves the opening choice to the player")
	await action(&"full")
	viewport.push_input(space,true)
	await frames()
	check(director.stage == &"road","Space advances exactly one spoken page")
	await action(&"continue")
	await action(&"continue")
	check(director.stage == &"camera","Opening explains base, entrance and integrity before camera practice")
	await until(func(): return not director._camera_motion.is_running())
	check(not director.camera_actions.has(true),"Automatic camera focus does not complete manual camera practice")
	var camera: Camera3D = session.get_node("Camera3D")
	camera.focus += Vector3(1,0,0)
	camera.size += 1
	camera.azimuth += 0.3
	camera.update_pose()
	await frames()
	check(director.stage == &"start","Actual camera changes complete practice")
	check(wave.start_wave(),"First real wave can start")
	if not check(await until(func(): return director.stage == &"shot_aim"),"First cohort triggers held aiming lesson"): finish(); return
	check(wave.living_enemies().any(func(rat): return rat.travelled_distance >= 3.0),"The first rats travel three tiles before the shooting prompt")
	check(cards.towers.combat.barracks.units.size() == 2,"Opening has two real temporary guards")
	check(director.overlay.actions.get_child_count() == 0 and not director.overlay.blocker.visible,"First shot accepts hand input without Continue")
	var shot_index: int = cards.cards.find_custom(func(c): return c.spell != null)
	var spell_card: BuildCard = cards.cards[shot_index]
	cards.select_card(shot_index,false)
	check(cards.selected == shot_index,"First shot can be selected")
	cards.select_card(-1)
	check(director.stage == &"shot_aim" and cards.cards.has(spell_card),"Cancelling aim retains card and lesson")
	cards.select_card(shot_index,false)
	check(cards.place_selected(Vector3i(30,0,30)) == null and cards.cards.has(spell_card),"Empty first shot preserves card for retry")
	check(spell_card.spell.valid_target(cards.towers.combat,Vector3i(30,0,30)),"Normal spell legality permits ground outside roads")
	var enemy: Node3D = wave.living_enemies()[0]
	var at: Vector3i = cards.placement.map.local_to_map(cards.placement.map.to_local(enemy.global_position))
	at.y = 0
	check(cards.place_selected(at) != null and director.stage in [&"combat",&"shot_report"],"Actual hit advances aiming and releases combat")
	if not check(await until(func(): return director.stage == &"shot_report",2400),"First wave can finish using shot and guards"): finish(); return
	await action(&"continue")
	check(director.stage == &"arrival","Spell replenishment is explained before the construction crew offers its showcase")
	check(wave.killed == 5 and session.total_leaks == 0,"Opening shot/guards defeat all five rats")
	await frames()
	check(cards.towers.combat.barracks.units.is_empty(),"First-wave guards leave after the wave")
	check(shop.coins >= director.definition.required_budget(shop.current_reroll_price()),"Story supplies fund both full-price purchases and refresh")
	check(cards.cards.filter(func(c): return c.tower != null).size() == 4,"Reserve sentry and three supply cards")
	var coins: int = shop.coins
	var count: int = cards.cards.size()
	director.grant_supplies()
	check(coins == shop.coins and count == cards.cards.size(),"Supplies are idempotent")
	var baseline := {"gold":shop.coins,"cards":cards.cards.duplicate(),"tiles":cards.placement.map.get_used_cells(),"wave":session.current_wave,"kills":session.total_kills,"progress":LevelProgress.snapshot()}
	await action(&"continue")
	for i in shop.catalog.size():
		if not check(director.stage == &"demo" and director.demo_index == i,"Demo order follows official shop catalog"): finish(); return
		if not check(await until(func(): return director.demonstration.observed or director.demonstration.failed,1800),"Bounded demo for "+shop.catalog[i].name_key): finish(); return
		if not check(director.demonstration.observed,"Real attack hits target for "+shop.catalog[i].name_key): finish(); return
		var old_demo: WeakRef = weakref(director.demonstration)
		if i == 2:
			check(director.overlay.actions.get_node_or_null("rotate") == null,"Demo uses normal camera orbit instead of a tower-rotation button")
			var arena_id: int = director.demonstration.arena.get_instance_id()
			check(not director.overlay.actions.has_node("replay"),"Looping display needs no replay button")
			check(director.demonstration.arena.get_instance_id() == arena_id,"Replay reuses the arena and its render resources")
		await action(&"continue")
		check(old_demo.get_ref() == null,"Previous demonstration is freed before continuing")
	check(shop.coins == baseline.gold and cards.cards == baseline.cards and session.current_wave == baseline.wave and session.total_kills == baseline.kills and LevelProgress.snapshot() == baseline.progress,"Demos leave economy, cards, progression and real kills unchanged")
	check(cards.placement.map.get_used_cells() == baseline.tiles and cards.towers.towers.is_empty() and cards.milestone_counts.is_empty() and cards.build_history.entries.is_empty(),"Demos leave terrain, tower milestones and undo history unchanged")
	check(camera.focus == director._camera_start.focus+Vector3(1,0,0),"Demonstration restores player's camera")
	await open_shop()
	check(shop.view.opened and not shop.reroll(),"Shop opens but early reroll is rejected")
	check(shop.buy(0),"Required first purchase succeeds at real price")
	var first: BuildCard = director._first_card
	check(director.stage == &"place_first" and not shop.buy(0) and not shop.reroll(),"First purchase advances once and closes extra purchases/refreshes")
	cards.select_card(cards.cards.find(first),false)
	var before_count: int = cards.cards.size()
	check(cards.place_selected(TileConstants.INVALID_CELL) == null and before_count == cards.cards.size(),"Failed placement keeps the card and current step")
	cards.select_card(-1)
	check(director.stage == &"place_first","Cancelling selection keeps placement step")
	if not check(await place_valid(first) != null and director.stage == &"undo","Valid first building triggers undo lesson"): finish(); return
	var first_turn: int = director._first_turn
	cards.build_history.undo()
	await frames()
	check(director.stage == &"replace" and cards.cards.has(first) and cards.towers.towers.is_empty(),"Undo returns exact purchased card and resets placement evidence")
	check(await place_valid(first,first_turn) != null and director.stage == &"tower_upgrade","Different facing immediately starts upgrade lesson")
	check(director.stage == &"tower_upgrade" and not director.can_start_wave(),"Mandatory upgrade waits for a real placement")
	var sentry := await place_valid(director._reserve_sentry)
	if not check(sentry != null and sentry.level == 2 and cards.towers.towers.size() == 1,"Stack the reserve sentry without changing tower count"): finish(); return
	cards.build_history.undo()
	await frames()
	check(sentry.level == 1 and cards.cards.has(director._reserve_sentry) and director.stage == &"redeploy","May undo the upgrade and freely redeploy")
	var second_sentry := await place_valid(director._reserve_sentry,-1,true)
	check(second_sentry != null and second_sentry != sentry and sentry.level == 1 and director.stage == &"reroll","Both sentries can defend separate positions")
	cards.build_history.undo()
	await frames()
	cards.select_card(cards.cards.find(director._reserve_sentry),false)
	check(cards.place_selected(Vector3i(sentry.grid_cell.x,0,sentry.grid_cell.y)) == sentry and sentry.level == 2,"Level two sentry restored before wave two")
	await open_shop()
	check(shop.reroll() and director.stage == &"buy_second","One successful reroll opens second purchase")
	shop.view.finish_animation()
	check(not shop.reroll(),"Repeated reroll is blocked before purchase")
	check(shop.buy(0),"Crossfire can be bought with the reserved funds")
	var second: BuildCard = director._owned(director.definition.second_purchase.tower)
	var spent: int = shop.coins
	shop.open_shop()
	check(not shop.reroll() and shop.coins == spent,"Regression: buy Crossfire and reroll before placement cannot spend money")
	shop.rerolled.emit()
	shop.purchased.emit(second)
	await frames()
	check(director.stage == &"build" and cards.cards.has(second),"Repeated offer/purchase notifications cannot return to buying")
	if not check(await place_valid(second) != null and director.stage == &"build","Owned Crossfire can finish placement"): finish(); return
	for card: BuildCard in cards.cards.duplicate():
		if card.tower != null and card != director._reserve_sentry:
			if not check(await place_valid(card) != null,"Supply card supports five-tower threshold"): finish(); return
	await frames()
	check(director.stage == &"free" and cards.milestone_counts.is_empty() and cards.participating_tower_count == 0,"Five new towers unlock wave two without granting base progress")
	await open_shop()
	check(not shop.begin_base_upgrade() and not shop.upgrade_base("wizard"),"Guided upgrade is held until wave two ends")
	shop.close_shop()
	var fifth: BuildCard = cards.build_history.entries.back().card
	cards.build_history.undo()
	await frames()
	check(director.stage == &"build" and director.can_start_wave() and cards.milestone_counts.is_empty(),"Wave two is available while construction cards remain in hand")
	if not check(await place_valid(fifth) != null and director.can_start_wave(),"Replacing the fifth tower restores the wave prompt"): finish(); return
	await complete_campaign()
	finish()

func complete_campaign() -> void:
	for number in range(1,6):
		await until(func(): return not cards.controller.computing)
		check(wave.start_wave(),"Start formal wave %d" % (number+1))
		if number == 1:
			check(cards.participating_tower_count == 5 and cards.milestone_counts.has(1),"Five towers enter service together at wave start")
			check(not cards.build_history.available() and cards.build_history.entries.is_empty(),"Opening combat clears previous build history")
		if number == 2:
			await until(func(): return wave.alive > 0)
			var lightning: Array = cards.cards.filter(func(card): return card.spell != null and card.spell.kind == &"lightning")
			check(lightning.size() == 1 and director.stage == &"free" and director._held_modes.is_empty(),"New ability is dealt with combat running")
			check(cards.cards.any(func(card): return card.spell != null and card.spell.kind == &"shot" and card.quantity >= 2),"Unused Shot carries over and stacks with the next wave's card")
		# Progression verification uses bounded real spawn/death events, not _end_run.
		for frame in 2400:
			if not wave.active: break
			for unit: Node3D in wave.living_enemies(): unit.take_damage(10000,"campaign_test")
			await frames(1)
		await until(func(): return not session._settling_wave)
		await frames()
		if number == 1:
			check(director.stage == &"upgrade_brief","Commander upgrade is introduced after wave two settles")
			await action(&"continue")
			await open_shop()
			var arc: Control = shop.view.get_node("BaseUpgrades")
			check(arc.visible and arc.towers_filled == 5 and arc.tower_goal == 5,"Base displays the filled five-tower progress")
			check(shop.begin_base_upgrade(),"Level-up coin opens spell choices")
			await frames()
			var quad: PackedVector2Array = director.focus.target_quad(3)
			check(arc.coins.size() > 1 and quad.size() == 4,"One spotlight covers the available spell choices")
			for coin in arc.coins:
				var transform: Transform2D = director.focus.get_global_transform_with_canvas().affine_inverse()*coin.get_global_transform_with_canvas()
				for corner in [Vector2.ZERO,Vector2(coin.size.x,0),coin.size,Vector2(0,coin.size.y)]:
					check(Geometry2D.is_point_in_polygon(transform*corner,quad),"Every option stays inside the spotlight")
			check(shop.upgrade_base("wizard") and cards.base_level == 2 and director.stage == &"free","Upgrade returns control immediately")
		if number == 2:
			check(session.choosing_relic and director.stage == &"relic_brief","First ACT introduces relic before new entrance")
			check(not session.relic_choice.choosing and not session.relic_choice.modal.visible and session.relic_choice.offers.is_empty(),"Relic choices wait until the briefing is dismissed")
			await action(&"continue")
			check(not director.overlay.visible and session.relic_choice.modal.visible,"Only the choice window is visible after the briefing")
			check(session.relic_choice.choose(session.relic_choice.offers[0]),"Player can select actual offered relic")
			await until(func(): return director.stage == &"entry_brief",1200)
			check(session.choosing_start and not session.expansion.choices.is_empty(),"First level provides real new-entrance candidates")
			await action(&"continue")
			check(not session.expansion.commit(TileConstants.INVALID_CELL) and director.stage == &"entry_wait","Invalid new entrance keeps lesson waiting")
			var at: Vector2i = session.expansion.choices[0].paths.keys()[0]
			check(session.expansion.commit(Vector3i(at.x,0,at.y)),"New entrance requires player's actual valid commit")
			check(await until(func(): return director.stage == &"entry_done",1200),"Committed road completion prompts reinforcement")
			for upcoming in session.level.acts[1].waves:
				var soldiers_allowed := false
				for group in upcoming.groups:
					if 1 in WaveSpawnSchedule.origins_for(group,PackedInt32Array([1])):
						check(group.troop.troop_name == "soldier","Only soldiers use the second camp")
						soldiers_allowed = soldiers_allowed or group.troop.troop_name == "soldier"
				check(soldiers_allowed,"Second camp receives a soldier group each wave")
			await action(&"continue")
			check(director.stage == &"free","Reinforcement reminder releases preparation")
		if number == 4:
			check(session.choosing_event and director.stage == &"event_brief","First special event follows wave five")
			check(session.special_events.active == null,"Event options are generated only after the briefing")
			check(not session.special_events.choose(0),"Special event API honors introduction lock")
			await action(&"continue")
			for option in 2:
				if session.special_events.option_error(session.special_events.active,option).is_empty():
					session.special_events.choose(option)
					if session.special_events._target_option >= 0:
						for tower: DefenseTower in cards.towers.towers.values():
							if session.special_events.select_target(tower): break
					break
			check(await until(func(): return director.stage == &"free",1200),"Event resolves through original manager")
	check(session.finished and session.victory and LevelProgress.snapshot().has("tutorial"),"All six real wave completions reach saved victory")
	check(not director.overlay.visible and not director.focus_layer.visible and director._held_modes.is_empty(),"Victory removes lesson UI and simulation holds")
	check(session.run_status.next_map != null and session.run_status.column.get_node("NextLevel").visible,"First-level result offers the next campaign level")
