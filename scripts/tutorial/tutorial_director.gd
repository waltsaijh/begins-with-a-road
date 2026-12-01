extends Node
## Story orchestration only. Transactions remain in Shop/CardPlacement/LevelSession.
const Steps = preload("res://scripts/tutorial/tutorial_steps.gd")
const Demo = preload("res://scripts/tutorial/tower_demonstration.gd")
var session: Node3D
var definition: TutorialDefinition
var cards: Node3D
var shop: Node
var wave: Node
var camera: Camera3D
var overlay: CanvasLayer
var focus_layer: CanvasLayer
var focus: Control
var stage: StringName = &"mode"
var guided := true
var supplies_granted := false
var supply_gold := 0
var camera_actions := [false,false,false]
var _camera_start := {}
var _first_card: BuildCard
var _reserve_sentry: BuildCard
var _first_turn := 0
var _seen := {}
var _held_modes := {}
var _action_frame := -1
var demonstration: Node3D
var demo_index := 0
var _text_step := ""
var _camera_motion: Tween
var _overview := {}

func setup(host: Node3D, data: TutorialDefinition) -> void:
	session = host
	definition = data
	process_mode = Node.PROCESS_MODE_ALWAYS
	cards = session.get_node("CardPlacement")
	shop = cards.get_node("Shop")
	wave = session.get_node("EnemyWave")
	camera = session.get_node("Camera3D")
	_camera_start = {"focus":camera.focus,"size":camera.size,"angle":camera.azimuth}
	_overview = _camera_start.duplicate()
	cards.tutorial_rule = allows_action
	cards.spell_rule = spell_error
	cards.towers.placement_rule = placement_error
	cards.card_placed.connect(_on_placed)
	cards.spell_cast.connect(_on_spell_cast)
	cards.base_upgraded.connect(_on_upgraded)
	cards.build_history.undone.connect(_on_undone)
	shop.deal_filter = filter_deal
	shop.purchased.connect(_on_purchased)
	shop.rerolled.connect(_on_rerolled)
	wave.start_rule = can_start_wave
	wave.wave_started.connect(_on_wave_started)
	session.run_finished.connect(func(_won): _set_stage(&"done"))
	session.relic_choice.choice_rule = func(): return can_resolve(&"relic")
	session.expansion.commit_rule = func(): return can_resolve(&"entry")
	session.special_events.choice_rule = func(): return can_resolve(&"event")
	overlay = preload("res://scenes/tutorial/tutorial_overlay.tscn").instantiate()
	add_child(overlay)
	overlay.action_requested.connect(_on_action)
	focus_layer = preload("res://scenes/tutorial/tutorial_focus.tscn").instantiate()
	focus_layer.layer = 20
	add_child(focus_layer)
	focus = focus_layer.get_node("Focus")
	focus.dialogue_panel = overlay.panel
	_set_stage(&"mode")

func _process(_delta: float) -> void:
	if not is_instance_valid(session) or not is_instance_valid(overlay): return
	var active: bool = not session.finished and not get_tree().paused and not session._loading and not ScreenTransition.active
	overlay.visible = active and not stage in [&"relic_wait",&"event_wait"] and not (stage == &"free" and (session.current_wave > 0 or wave.active or session.choosing_relic or session.choosing_start or session.choosing_event))
	focus_layer.visible = active and Steps.TARGETS.has(stage)
	if not active: return
	if stage in [&"buy_first",&"buy_second",&"reroll",&"upgrade"]:
		var step := _shop_text_step()
		if step != _text_step: _update_text()
	focus.follow(_focus_target())
	overlay.avoid_target(focus.target_quad(16))
	if stage == &"camera" and (_camera_motion == null or not _camera_motion.is_running()):
		camera_actions[0] = camera_actions[0] or camera.focus.distance_to(_camera_start.focus) > 0.1
		camera_actions[1] = camera_actions[1] or absf(camera.size-_camera_start.size) > 0.2
		camera_actions[2] = camera_actions[2] or absf(wrapf(camera.azimuth-_camera_start.angle,-PI,PI)) > deg_to_rad(5)
		var progress: Label = overlay.get_node("Panel/Margin/Rows/Progress")
		progress.show()
		progress.text = tr("tutorial.camera_progress").format({"pan":"✓" if camera_actions[0] else "○","zoom":"✓" if camera_actions[1] else "○","orbit":"✓" if camera_actions[2] else "○"})
		if not camera_actions.has(false): _set_stage(&"start")
	elif stage == &"watch" and wave.spawned >= wave.total and wave.living_enemies().any(func(rat): return rat.travelled_distance >= 3.0 or is_instance_valid(rat.engaged_by)):
		_set_stage(&"shot_aim")
	elif stage == &"demo" and is_instance_valid(demonstration):
		overlay.set_action_enabled(&"continue",demonstration.observed)
		var progress: Label = overlay.get_node("Panel/Margin/Rows/Progress")
		progress.text = tr("campaign.demo.retry") if demonstration.failed else demonstration.status_text()
		progress.visible = not progress.text.is_empty()
	elif stage in [&"buy_first",&"buy_second"]:
		# Inventory is durable evidence; a new matching offer never resets progress.
		var recipe := definition.first_purchase if stage == &"buy_first" else definition.second_purchase
		var owned := _owned(recipe.tower, _reserve_sentry)
		if owned != null: _on_purchased(owned)
	elif stage == &"build" and _defense_ready():
		_set_stage(&"free")
	elif stage == &"free" and guided:
		if session.choosing_start and not _seen.has(&"entry"): _set_stage(&"entry_brief")
		elif session.current_wave >= 2 and not wave.active and not session.choosing_relic and not session.choosing_event and not session.choosing_start and cards.base_level == 1 and cards.milestone_counts.has(1):
			_set_stage(&"upgrade_brief")
	elif stage == &"relic_wait" and not session.choosing_relic:
		_seen[&"relic"] = true
		_set_stage(&"free")
	elif stage == &"entry_wait" and not session.choosing_start:
		_seen[&"entry"] = true
		_set_stage(&"entry_done")
	elif stage == &"event_wait" and not session.choosing_event:
		_seen[&"event"] = true
		_set_stage(&"free")

func _on_action(action: StringName, revision := -1) -> void:
	if revision >= 0 and revision != overlay.revision: return
	if get_tree().paused or ScreenTransition.active or _action_frame == Engine.get_process_frames(): return
	_action_frame = Engine.get_process_frames()
	if stage == &"mode" and action in [&"full",&"skip"]:
		guided = action == &"full"
		_set_stage(&"alarm" if guided else &"free")
	elif action == &"continue" and Steps.SPOKEN.has(stage):
		_set_stage(Steps.SPOKEN[stage])
		if stage == &"relic_wait":
			overlay.hide()
			session.present_relic_reward()
		elif stage == &"event_wait":
			overlay.hide()
			session.present_special_event()
	elif stage == &"arrival" and action == &"skip_demo":
		_set_stage(&"buy_first")
	elif stage == &"demo":
		if action == &"skip_demo":
			_close_demo()
			_set_stage(&"buy_first")
		elif action == &"continue" and is_instance_valid(demonstration) and demonstration.observed:
			demo_index += 1
			if demo_index < shop.catalog.size(): _show_demo()
			else:
				_close_demo()
				_set_stage(&"buy_first")

func can_start_wave() -> bool:
	return stage in [&"start",&"build",&"free"] and not is_instance_valid(demonstration)

func can_inspect() -> bool:
	return stage == &"free"

func can_resolve(kind: StringName) -> bool:
	return not guided or _seen.has(kind) or stage == StringName(str(kind)+"_wait")

func allows_action(action: StringName, value: Variant = null) -> bool:
	if stage == &"free": return action != &"upgrade" or not guided or session.current_wave >= 2
	match action:
		&"shop": return stage in [&"buy_first",&"reroll",&"buy_second",&"upgrade"]
		&"buy":
			if not value is BuildCard or value.tower == null: return false
			return (stage == &"buy_first" and value.tower == definition.first_purchase.tower and _owned(value.tower,_reserve_sentry) == null) or (stage == &"buy_second" and value.tower == definition.second_purchase.tower and _owned(value.tower) == null)
		&"reroll": return stage == &"reroll"
		&"undo": return stage in [&"undo",&"build",&"reroll"]
		&"upgrade": return stage == &"upgrade"
		&"rotate": return stage in [&"place_first",&"replace",&"build",&"redeploy"]
		&"select", &"place":
			if not value is BuildCard: return false
			if stage == &"shot_aim": return value.spell != null and value.spell.kind == &"shot"
			if stage in [&"combat"]: return value.spell != null
			if value.spell != null: return false
			if stage in [&"place_first",&"replace"]: return value == _first_card
			if stage in [&"tower_upgrade",&"redeploy"]: return value == _reserve_sentry
			return stage == &"build"
	return false

func placement_error(card: BuildCard, cell: Vector3i, turns: int) -> String:
	if not allows_action(&"place",card): return tr("tutorial.follow_step")
	if stage == &"replace" and posmod(turns,4) == _first_turn: return tr("campaign.rotate_required")
	if stage == &"tower_upgrade" and cards.towers.upgrade_target(cell,card) == null: return tr("campaign.tower_upgrade.target")
	if stage in [&"place_first",&"replace",&"build"] and cards.towers.upgrade_target(cell,card) != null:
		return tr("campaign.new_tower_required")
	return ""

func spell_error(spell: CommanderSpell, cell: Vector3i) -> String:
	if stage == &"shot_aim" and spell.targets_in(cards.towers.combat,cell).is_empty(): return tr("campaign.aim_retry")
	return ""

func filter_deal(next: Array[BuildCard]) -> Array[BuildCard]:
	var result := next.duplicate()
	var recipe := definition.second_purchase if stage == &"reroll" else definition.first_purchase
	if not result.is_empty(): result[0] = recipe.make_card()
	return result

func _owned(tower: TowerDefinition, excluded: BuildCard = null) -> BuildCard:
	for card: BuildCard in cards.cards:
		if card != excluded and card.tower == tower: return card
	return null

func _on_purchased(card: BuildCard) -> void:
	if stage == &"buy_first" and card.tower == definition.first_purchase.tower:
		_first_card = card
		shop.close_shop()
		_set_stage(&"place_first")
	elif stage == &"buy_second" and card.tower == definition.second_purchase.tower:
		shop.deal_filter = Callable()
		shop.close_shop()
		_set_stage(&"build")

func _on_rerolled() -> void:
	if stage == &"reroll": _set_stage(&"buy_second")

func _on_placed(card: BuildCard, _tower: Node3D, _cell: Vector3i, turns: int) -> void:
	if stage == &"place_first" and card == _first_card:
		_first_turn = posmod(turns,4)
		_set_stage(&"undo")
	elif stage == &"replace" and card == _first_card: _set_stage(&"tower_upgrade")
	elif stage in [&"tower_upgrade",&"redeploy"] and card == _reserve_sentry:
		_set_stage(&"reroll")

func _defense_ready() -> bool:
	var types := {}
	for tower: DefenseTower in cards.towers.towers.values(): types[tower.definition] = true
	return types.size() >= 5

func _on_undone(card: BuildCard) -> void:
	if stage == &"undo" and card == _first_card: _set_stage(&"replace")
	elif stage == &"reroll" and card == _reserve_sentry: _set_stage(&"redeploy")
	elif guided and stage == &"free" and session.current_wave == 1 and not _defense_ready():
		_set_stage(&"build")

func _on_upgraded(_id: String) -> void:
	if stage == &"upgrade": _set_stage(&"free")

func _on_spell_cast(spell: CommanderSpell, _cell: Vector3i, targets: int) -> void:
	if stage == &"shot_aim" and spell.kind == &"shot" and targets > 0: _set_stage(&"combat")

func _on_wave_started() -> void:
	if session.current_wave == 1 and stage == &"build": _set_stage(&"free")
	if session.current_wave == 0:
		cards.towers.combat.barracks.summon(definition.guard_cell)
		if guided: _set_stage(&"watch")

## Called after real projectiles settle, before the ordinary ACT/event sequence.
func after_wave() -> bool:
	if session.current_wave == 1:
		grant_supplies()
		if guided: _set_stage(&"shot_report")
		else:
			shop.deal_filter = Callable()
			_set_stage(&"free")
	elif guided and session.current_wave == 2 and cards.base_level == 1 and cards.milestone_counts.has(1):
		_set_stage(&"upgrade_brief")
	return false

func introduce_relic() -> bool:
	if not guided or _seen.has(&"relic"): return false
	_set_stage(&"relic_brief")
	return true

func introduce_event() -> bool:
	if not guided or _seen.has(&"event"): return false
	_set_stage(&"event_brief")
	return true

func grant_supplies() -> void:
	if supplies_granted: return
	supplies_granted = true
	_reserve_sentry = definition.first_purchase.make_card()
	cards.add_card(_reserve_sentry)
	supply_gold = maxi(0,definition.required_budget(shop.current_reroll_price())-shop.coins)
	shop.grant_gold(supply_gold,"first_level_supply")
	for recipe in definition.supplies: cards.add_card(recipe.make_card())

func _hold_combat(hold: bool) -> void:
	if hold and _held_modes.is_empty():
		for node: Node in [wave,cards.towers.combat]:
			_held_modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	elif not hold:
		for node: Node in _held_modes:
			if is_instance_valid(node): node.process_mode = _held_modes[node]
		_held_modes.clear()

func _set_stage(next: StringName) -> void:
	stage = next
	if is_instance_valid(focus_layer):
		focus.draw_veil = stage != &"integrity"
		focus_layer.visible = Steps.TARGETS.has(stage) and not get_tree().paused
		if not Steps.TARGETS.has(stage): focus.follow(null)
	_focus_camera()
	if cards.selected >= 0 and not allows_action(&"select",cards.cards[cards.selected]): cards.select_card(-1)
	_hold_combat(stage in [&"shot_aim",&"demo"])
	if stage == &"demo": _show_demo()
	if stage == &"done":
		_close_demo()
		overlay.hide()
		focus_layer.hide()
		focus.follow(null)
		return
	cards.refresh_policy()
	cards._dirty = true
	wave._update_button()
	session._update_start_callout()
	_update_text()

func _show_demo() -> void:
	_close_demo()
	demonstration = Demo.new()
	demonstration.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(demonstration)
	demonstration.setup(camera,shop.catalog[demo_index])
	_update_text()

func _close_demo() -> void:
	if not is_instance_valid(demonstration): return
	demonstration.close()
	remove_child(demonstration)
	demonstration.queue_free()
	demonstration = null

func _focus_target() -> Node:
	var target: StringName = Steps.TARGETS.get(stage,&"")
	if stage in [&"tower_upgrade",&"redeploy"]:
		if cards.selected >= 0:
			if stage == &"redeploy": return null
			for tower: DefenseTower in cards.towers.towers.values():
				if tower.definition == _reserve_sentry.tower: return tower
		elif cards.hand._entering.is_empty():
			var index: int = cards.cards.find(_reserve_sentry)
			if index >= 0: return cards.hand.views[index]
		return null
	if target == &"base": return session.get_node("Goal")
	if target == &"entrance": return session.get_node("Start")
	if target == &"integrity": return session.run_status.get_node("Integrity")
	if target == &"start": return session.get_node("LevelHUD").early_start
	if target == &"undo": return cards.build_history.button
	if target in [&"purchase",&"reroll",&"upgrade"]:
		if not shop.view.opened: return session.get_node("Goal")
		if shop.view._animating: return null
		if target == &"upgrade":
			var arc: Control = shop.view.get_node("BaseUpgrades")
			if arc.compact_entry.visible: return arc.compact_entry
			return arc if not arc.coins.is_empty() else session.get_node("Goal")
		if target == &"reroll": return shop.view.slots[0].get_node("Face/Back")
		var wanted := definition.first_purchase.tower if stage == &"buy_first" else definition.second_purchase.tower
		for i in shop.offers.size():
			if shop.offers[i].tower == wanted and not shop.sold[i]: return shop.view.slots[i+1].get_node("Face/Card")
	if target in [&"card",&"spell"]:
		if cards.selected >= 0 or not cards.hand._entering.is_empty(): return null
		for i in cards.cards.size():
			var card: BuildCard = cards.cards[i]
			if target == &"spell" and card.spell != null and card.spell.kind == &"shot": return cards.hand.views[i]
			if target == &"card" and card == _first_card: return cards.hand.views[i]
	return null

func _shop_text_step() -> String:
	if stage == &"upgrade" and cards.pending_upgrade_tier > 0: return "upgrade_choose"
	if stage in [&"buy_first",&"buy_second",&"reroll",&"upgrade"] and not shop.view.opened: return str(stage)+"_open"
	return str(stage)

func _update_text() -> void:
	if not is_instance_valid(overlay): return
	var buttons: Array = []
	var heading := tr("campaign."+str(stage)+".title")
	_text_step = _shop_text_step()
	var body := tr("campaign."+_text_step+".body")
	if stage == &"free" and session.current_wave == 0: body = tr("campaign.free.opening")
	if stage == &"mode": buttons = [{"id":&"full","label":"campaign.full"},{"id":&"skip","label":"campaign.skip"}]
	elif stage == &"arrival": buttons = [{"id":&"continue","label":"campaign.demo.watch"},{"id":&"skip_demo","label":"campaign.demo.skip"}]
	elif Steps.SPOKEN.has(stage): buttons = [{"id":&"continue","label":"campaign.continue"}]
	if stage == &"demo":
		var tower: TowerDefinition = shop.catalog[demo_index]
		heading = "%d / %d　%s" % [demo_index+1,shop.catalog.size(),tower.localized_name()]
		body = Demo.description(tower)
		buttons = [{"id":&"continue","label":"campaign.continue","disabled":not is_instance_valid(demonstration) or not demonstration.observed},{"id":&"skip_demo","label":"campaign.demo.skip_rest"}]
	body = body.format({"shot_damage":cards.starting_spell.damage,"rat_health":int(preload("res://assets/data/troops/rats.tres").max_health),"gold":supply_gold,"budget":definition.required_budget(shop.current_reroll_price()),"first":definition.first_purchase.tower.localized_name(),"first_price":definition.first_purchase.tower.card_price,"second":definition.second_purchase.tower.localized_name(),"second_price":definition.second_purchase.tower.card_price,"reroll":shop.current_reroll_price()})
	overlay.set_context(stage)
	overlay.present(heading,body,buttons,Steps.SPOKEN.has(stage) or stage == &"mode")

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(overlay): _update_text()

func _exit_tree() -> void:
	if _camera_motion != null: _camera_motion.kill()
	_hold_combat(false)
	_close_demo()

func _focus_camera() -> void:
	if _camera_motion != null: _camera_motion.kill()
	camera.set_navigation_locked(false)
	if not stage in [&"alarm",&"road",&"integrity",&"camera"]: return
	var next_focus: Vector3 = _overview.focus
	var next_size: float = _overview.size
	if stage in [&"alarm",&"road"]:
		next_focus = session.get_node("Goal" if stage == &"alarm" else "Start").global_position
		next_size = 9.5 if stage == &"alarm" else 11.0
	camera.set_navigation_locked(true)
	var start_focus: Vector3 = camera.focus
	var start_size: float = camera.size
	_camera_motion = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_camera_motion.tween_method(func(t: float):
		camera.focus = start_focus.lerp(next_focus,t)
		camera.size = lerpf(start_size,next_size,t)
		camera.update_pose(),0.0,1.0,0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_motion.tween_callback(func():
		camera.set_navigation_locked(false)
		_camera_start = {"focus":camera.focus,"size":camera.size,"angle":camera.azimuth})
