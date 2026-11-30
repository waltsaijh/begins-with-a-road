extends "res://tests/tutorial/intro.gd"

func new_run() -> void:
	if is_instance_valid(session):
		session.queue_free()
		await frames(4)
	session = preload("res://scenes/levels/first_campaign.tscn").instantiate()
	viewport.add_child(session)
	director = session.tutorial
	cards = session.get_node("CardPlacement")
	shop = cards.get_node("Shop")
	wave = session.get_node("EnemyWave")
	await until(func(): return not cards.controller.computing)

func key(code: Key, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.ctrl_pressed = ctrl
	event.pressed = true
	viewport.push_input(event,true)
	event.pressed = false
	viewport.push_input(event,true)

func click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	viewport.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		viewport.push_input(event,true)
	await frames()

func verify() -> void:
	LevelProgress.load_progress(Artifacts.path("tutorial_campaign/variants_progress.cfg"))
	viewport = TestViewport.new()
	viewport.size = Vector2i(1280,800)
	add_child(viewport)
	await new_run()
	await action(&"skip")
	check(not director.guided and wave.start_wave(),"Skipped mode starts the same first wave")
	await until(func(): return wave.spawned == 5)
	check(director.stage == &"free" and director._held_modes.is_empty(),"Skipped mode never freezes first aiming")
	check(cards.cards[0].spell.damage == 70 and cards.towers.combat.barracks.units.size() == 2,"Skipped mode receives official Shot and the same guards")
	for unit: Node3D in wave.living_enemies(): unit.take_damage(10000,"variant_fixture")
	await until(func(): return session.current_wave == 1)
	check(director.supplies_granted and shop.coins == director.definition.required_budget(shop.reroll_price),"Skipped mode receives the same required budget")
	check(cards.cards.filter(func(c): return c.tower != null).size() == 3,"Skipped mode receives all construction supply cards")
	await action(&"review")
	check(director.stage == &"demo" and is_instance_valid(director.demonstration),"Skipped mode can reopen tower demonstrations")
	var old_demo: WeakRef = weakref(director.demonstration)
	await action(&"return")
	check(old_demo.get_ref() == null and director.stage == &"free" and director._held_modes.is_empty(),"Leaving review cleans arena and restores gameplay")
	# A transaction fixture begins after supplies; no demo shortcuts reach product UI.
	director.guided = true
	director._set_stage(&"arrival")
	cards.hand.finish_animation()
	var inventory: Array = cards.cards.duplicate()
	key(KEY_1)
	cards._on_card_drag_started(0)
	cards._on_card_dropped(0,Vector2(900,400))
	check(cards.selected == -1 and cards.cards == inventory,"Keyboard/drag actions respect the same mandatory-step policy")
	check(not shop.can_open() and not wave.start_wave(),"Introduction blocks authoritative shop and combat calls")
	var old_revision: int = director.overlay.revision
	director._set_stage(&"buy_first")
	director._on_action(&"continue",old_revision)
	check(director.stage == &"buy_first","Late callbacks from a previous dialogue cannot advance current step")
	var camera: Camera3D = session.get_node("Camera3D")
	await click_at(camera.unproject_position(session.get_node("Goal").global_position+Vector3.UP*1.4))
	shop.view.finish_animation()
	check(shop.view.opened,"Actual world click on base opens guided shop")
	check(shop.view.slots[0].get_node("Face/Back").disabled,"Reroll has visible disabled state during purchase")
	check(not shop.view.slots[1].get_node("Face/Card").disabled,"Required offer stays clickable")
	check(shop.buy(0),"Input fixture buys required offer")
	cards.hand.finish_animation()
	await frames()
	var wrong: Button = cards.hand.views[0]
	check(wrong.disabled,"Unrelated construction cards visibly disabled")
	await click_at(wrong.get_global_transform_with_canvas()*(wrong.size*0.5))
	check(cards.selected == -1,"Clicking an unrelated disabled hand card cannot select it")
	var wanted: BuildCard = director._first_card
	var index: int = cards.cards.find(wanted)
	key(KEY_1+index)
	check(cards.selected == index,"Number shortcut can select the required card")
	key(KEY_R)
	check(cards.turns != cards._initial_turns,"Rotation shortcut remains usable during placement")
	cards.select_card(-1)
	if check(await place_valid(wanted) != null,"Undo fixture places a real tower"):
		var history_size: int = cards.build_history.entries.size()
		key(KEY_Z,true)
		await frames()
		check(director.stage == &"replace" and cards.build_history.entries.size() == history_size-1,"Ctrl+Z performs the same successful undo lesson as the toolbar")
	# UI geometry checks, using actual fonts/layout but no GPU rendering.
	director._upgrade_id = "heavy"
	director._introduced_spell = load("res://assets/data/spells/cannon.tres")
	for locale in ["zh_TW","en"]:
		TranslationServer.set_locale(locale)
		for size in [Vector2i(1280,800),Vector2i(960,540),Vector2i(800,600)]:
			viewport.size = size
			for step in [&"mode",&"alarm",&"shot_brief",&"arrival",&"build",&"upgrade_done",&"new_spell_brief",&"entry_brief"]:
				director.stage = step
				director._update_text()
				await frames(3)
				var rect: Rect2 = director.overlay.panel.get_global_rect()
				check(Rect2(Vector2.ZERO,Vector2(size)).encloses(rect),"Dialogue fits %s %s %s" % [locale,size,step])
			for tower_index in shop.catalog.size():
				director.stage = &"demo"
				director.demo_index = tower_index
				director._update_text()
				await frames(3)
				check(Rect2(Vector2.ZERO,Vector2(size)).encloses(director.overlay.panel.get_global_rect()),"Tower description fits %s %s %s" % [locale,size,shop.catalog[tower_index].name_key])
	viewport.size = Vector2i(1280,800)
	# Unit fixtures for all five legitimate Lv2 snapshots, including combinations
	# not offered by the first guided deck. Formal five-tower capture is in intro.
	var snapshots := {
		"heavy":{"mortar":2,"sentry":3},"wizard":{"sentry":1,"mortar":1,"ballista":1,"crossfire":1,"barracks":1},
		"marksman":{"sentry":4,"mortar":1},"station":{"barracks":2,"sentry":3},"supply":{"sentry":5}}
	var kinds := {"heavy":&"cannon","wizard":&"lightning","marksman":&"shot","station":&"reinforce","supply":&"support"}
	for id: String in snapshots:
		await new_run()
		director.guided = true
		cards.milestone_counts[1] = snapshots[id]
		shop.prepare_opening_shop()
		director._set_stage(&"upgrade")
		await open_shop()
		check(shop.upgrade_base(id),"Actual upgrade accepts eligible "+id+" snapshot")
		await action(&"continue")
		session.current_wave = 1
		session.refresh_event_wave()
		check(wave.start_wave(),"Post-upgrade wave starts for "+id)
		if not check(await until(func(): return director.stage == &"new_spell_brief",600),"Introduces actual new spell for "+id): continue
		check(director._introduced_spell.kind == kinds[id],"Lesson matches selected "+id+" spell")
		if id == "marksman": check(director._introduced_spell.damage == 90,"Marksman introduces the modified Shot value")
		await action(&"continue")
		var owned: BuildCard = cards.cards.filter(func(card): return card.spell == director._introduced_spell)[0]
		cards.select_card(cards.cards.find(owned),false)
		var at := Vector3i(6,0,2) if id == "station" else Vector3i(30,0,30)
		check(cards.place_selected(at) != null and director.stage == &"free","Each selected spell can finish its own action lesson: "+id)
		check(director._held_modes.is_empty(),"Every upgrade branch releases combat")
		if id == "station": check(cards.towers.combat.barracks.units.size() == 2,"Reinforcement lesson really summons soldiers")
	# Leaving a review while its navigation or attack is pending also owns cleanup.
	await new_run()
	director.guided = false
	director._set_stage(&"free")
	session.current_wave = 1
	await action(&"review")
	old_demo = weakref(director.demonstration)
	session.queue_free()
	await frames(5)
	check(old_demo.get_ref() == null,"Scene exit frees an unfinished demonstration")
	finish()
