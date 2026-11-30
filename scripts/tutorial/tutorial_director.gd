extends Node
## Story orchestration only. Transactions remain in Shop/CardPlacement/LevelSession.
const Steps = preload("res://scripts/tutorial/tutorial_steps.gd")
const Demo = preload("res://scripts/tutorial/tower_demonstration.gd")
const Upgrades = preload("res://scripts/cards/definitions/base_upgrades.gd")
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
var _second_card: BuildCard
var _first_turn := 0
var _seen := {}
var _upgrade_seen := false
var _upgrade_id := ""
var _introduced_spell: CommanderSpell
var _spell_keys := {}
var _held_modes := {}
var _action_frame := -1
var demonstration: Node3D
var demo_index := 0
var _reviewing := false

func setup(host: Node3D, data: TutorialDefinition) -> void:
	session = host
	definition = data
	process_mode = Node.PROCESS_MODE_ALWAYS
	cards = session.get_node("CardPlacement")
	_spell_keys[_spell_key(cards.starting_spell)] = true
	shop = cards.get_node("Shop")
	wave = session.get_node("EnemyWave")
	camera = session.get_node("Camera3D")
	_camera_start = {"focus":camera.focus,"size":camera.size,"angle":camera.azimuth}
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
	_set_stage(&"mode")

func _process(_delta: float) -> void:
	if not is_instance_valid(session) or not is_instance_valid(overlay): return
	var active: bool = not session.finished and not get_tree().paused and not session._loading and not ScreenTransition.active
	overlay.visible = active and not stage in [&"relic_wait",&"event_wait"] and not (stage == &"free" and (wave.active or session.choosing_relic or session.choosing_start or session.choosing_event))
	focus_layer.visible = active
	if not active: return
	focus.follow(_focus_target())
	if stage == &"camera":
		camera_actions[0] = camera_actions[0] or camera.focus.distance_to(_camera_start.focus) > 0.1
		camera_actions[1] = camera_actions[1] or absf(camera.size-_camera_start.size) > 0.2
		camera_actions[2] = camera_actions[2] or absf(wrapf(camera.azimuth-_camera_start.angle,-PI,PI)) > deg_to_rad(5)
		var progress: Label = overlay.get_node("Panel/Margin/Rows/Progress")
		progress.show()
		progress.text = tr("tutorial.camera_progress").format({"pan":"✓" if camera_actions[0] else "○","zoom":"✓" if camera_actions[1] else "○","orbit":"✓" if camera_actions[2] else "○"})
		if not camera_actions.has(false): _set_stage(&"start")
	elif stage == &"watch" and wave.spawned >= wave.total and wave.alive > 0:
		_set_stage(&"shot_brief")
	elif stage == &"demo" and is_instance_valid(demonstration):
		overlay.set_action_enabled(&"continue",demonstration.observed)
		if demonstration.failed:
			overlay.get_node("Panel/Margin/Rows/Progress").show()
			overlay.get_node("Panel/Margin/Rows/Progress").text = tr("campaign.demo.retry")
	elif stage in [&"buy_first",&"buy_second"]:
		# Inventory is durable evidence; a new matching offer never resets progress.
		var recipe := definition.first_purchase if stage == &"buy_first" else definition.second_purchase
		var owned := _owned(recipe.tower)
		if owned != null: _on_purchased(owned)
	elif stage == &"build" and cards.milestone_counts.has(1):
		_set_stage(&"upgrade_brief")
	elif stage == &"free" and guided:
		if session.choosing_relic and not _seen.has(&"relic"): _set_stage(&"relic_brief")
		elif session.choosing_start and not _seen.has(&"entry"): _set_stage(&"entry_brief")
		elif session.choosing_event and not _seen.has(&"event"): _set_stage(&"event_brief")
		elif not wave.active and cards.milestone_counts.has(1) and not _upgrade_seen: _set_stage(&"upgrade_brief")
		elif wave.active and wave.alive > 0: _introduce_next_spell()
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
	elif stage == &"demo":
		if action == &"replay": _show_demo(demonstration.turns if is_instance_valid(demonstration) else 0)
		elif action == &"rotate": _show_demo((demonstration.turns+1)%4 if is_instance_valid(demonstration) else 1)
		elif action == &"continue" and is_instance_valid(demonstration) and demonstration.observed:
			demo_index += 1
			if demo_index < shop.catalog.size(): _show_demo()
			else:
				_close_demo()
				_set_stage(&"free" if _reviewing else &"buy_first")
		elif action == &"return" and _reviewing:
			_close_demo()
			_set_stage(&"free")
	elif action == &"review" and stage == &"free" and not wave.active and not session.choosing_start and not session.choosing_event and not session.choosing_relic:
		_reviewing = true
		demo_index = 0
		shop.close_shop()
		_set_stage(&"demo")
	elif action == &"later" and stage == &"new_spell_aim":
		_set_stage(&"free")

func can_start_wave() -> bool:
	return stage in [&"start",&"free"] and not is_instance_valid(demonstration)

func can_inspect() -> bool:
	return stage == &"free"

func can_resolve(kind: StringName) -> bool:
	return not guided or _seen.has(kind) or stage == StringName(str(kind)+"_wait")

func allows_action(action: StringName, value: Variant = null) -> bool:
	if stage == &"free": return true
	match action:
		&"shop": return stage in [&"buy_first",&"reroll",&"buy_second",&"upgrade"]
		&"buy":
			if not value is BuildCard or value.tower == null: return false
			return (stage == &"buy_first" and value.tower == definition.first_purchase.tower and _owned(value.tower) == null) or (stage == &"buy_second" and value.tower == definition.second_purchase.tower and _owned(value.tower) == null)
		&"reroll": return stage == &"reroll"
		&"undo": return stage in [&"undo",&"build"]
		&"upgrade": return stage == &"upgrade"
		&"rotate": return stage in [&"place_first",&"replace",&"place_second",&"build"]
		&"select", &"place":
			if not value is BuildCard: return false
			if stage in [&"shot_aim",&"new_spell_aim"]: return value.spell != null and (value.spell.kind == &"shot" if stage == &"shot_aim" else value.spell == _introduced_spell)
			if stage in [&"combat"]: return value.spell != null
			if value.spell != null: return false
			if stage in [&"place_first",&"replace"]: return value == _first_card
			if stage == &"place_second": return value == _second_card
			return stage == &"build"
	return false

func placement_error(card: BuildCard, cell: Vector3i, turns: int) -> String:
	if not allows_action(&"place",card): return tr("tutorial.follow_step")
	if stage == &"replace" and posmod(turns,4) == _first_turn: return tr("campaign.rotate_required")
	if stage in [&"place_first",&"replace",&"place_second",&"build"] and cards.towers.upgrade_target(cell,card) != null:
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

func _owned(tower: TowerDefinition) -> BuildCard:
	for card: BuildCard in cards.cards:
		if card.tower == tower: return card
	return null

func _on_purchased(card: BuildCard) -> void:
	if stage == &"buy_first" and card.tower == definition.first_purchase.tower:
		_first_card = card
		shop.close_shop()
		_set_stage(&"place_first")
	elif stage == &"buy_second" and card.tower == definition.second_purchase.tower:
		_second_card = card
		shop.deal_filter = Callable()
		shop.close_shop()
		_set_stage(&"place_second")

func _on_rerolled() -> void:
	if stage == &"reroll": _set_stage(&"buy_second")

func _on_placed(card: BuildCard, _tower: Node3D, _cell: Vector3i, turns: int) -> void:
	if stage == &"place_first" and card == _first_card:
		_first_turn = posmod(turns,4)
		_set_stage(&"undo")
	elif stage == &"replace" and card == _first_card: _set_stage(&"reroll")
	elif stage == &"place_second" and card == _second_card: _set_stage(&"build")

func _on_undone(card: BuildCard) -> void:
	if stage == &"undo" and card == _first_card: _set_stage(&"replace")

func _on_upgraded(id: String) -> void:
	_upgrade_id = id
	_upgrade_seen = true
	if guided and stage == &"upgrade": _set_stage(&"upgrade_done")

func _on_spell_cast(spell: CommanderSpell, _cell: Vector3i, targets: int) -> void:
	if stage == &"shot_aim" and spell.kind == &"shot" and targets > 0: _set_stage(&"combat")
	elif stage == &"new_spell_aim" and spell == _introduced_spell: _set_stage(&"free")

func _on_wave_started() -> void:
	if session.current_wave == 0:
		cards.towers.combat.barracks.summon(definition.guard_cell)
		if guided: _set_stage(&"watch")

## Called after real projectiles settle, before the ordinary ACT/event sequence.
func after_wave() -> bool:
	if session.current_wave == 1:
		grant_supplies()
		if guided: _set_stage(&"arrival")
		else:
			shop.deal_filter = Callable()
			_set_stage(&"free")
	return false

func grant_supplies() -> void:
	if supplies_granted: return
	supplies_granted = true
	supply_gold = maxi(0,definition.required_budget(shop.current_reroll_price())-shop.coins)
	shop.grant_gold(supply_gold,"first_level_supply")
	for recipe in definition.supplies: cards.add_card(recipe.make_card())

func _introduce_next_spell() -> void:
	for card: BuildCard in cards.cards:
		if card.spell == null: continue
		var key := _spell_key(card.spell)
		if _spell_keys.has(key): continue
		_spell_keys[key] = true
		_introduced_spell = card.spell
		_set_stage(&"new_spell_brief")
		return

func _spell_key(spell: CommanderSpell) -> String:
	return "%s:%d:%.3f" % [spell.kind,spell.damage,spell.radius]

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
	if cards.selected >= 0 and not allows_action(&"select",cards.cards[cards.selected]): cards.select_card(-1)
	_hold_combat(stage in [&"shot_brief",&"shot_aim",&"new_spell_brief",&"new_spell_aim",&"demo"])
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

func _show_demo(facing := 0) -> void:
	_close_demo()
	demonstration = Demo.new()
	demonstration.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(demonstration)
	demonstration.setup(camera,shop.catalog[demo_index],facing)
	_update_text()

func _close_demo() -> void:
	if not is_instance_valid(demonstration): return
	demonstration.close()
	remove_child(demonstration)
	demonstration.queue_free()
	demonstration = null

func _focus_target() -> Node:
	var target: StringName = Steps.TARGETS.get(stage,&"")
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
			return arc.coins[0] if not arc.coins.is_empty() else session.get_node("Goal")
		if target == &"reroll": return shop.view.slots[0].get_node("Face/Back")
		var wanted := definition.first_purchase.tower if stage == &"buy_first" else definition.second_purchase.tower
		for i in shop.offers.size():
			if shop.offers[i].tower == wanted and not shop.sold[i]: return shop.view.slots[i+1].get_node("Face/Card")
	if target in [&"card",&"spell"]:
		if cards.selected >= 0 or not cards.hand._entering.is_empty(): return null
		for i in cards.cards.size():
			var card: BuildCard = cards.cards[i]
			if target == &"spell" and card.spell != null and (card.spell.kind == &"shot" if stage in [&"shot_brief",&"shot_aim"] else card.spell == _introduced_spell): return cards.hand.views[i]
			if target == &"card" and card == (_second_card if stage == &"place_second" else _first_card): return cards.hand.views[i]
	return null

func _update_text() -> void:
	if not is_instance_valid(overlay): return
	var buttons: Array = []
	var heading := tr("campaign."+str(stage)+".title")
	var body := tr("campaign."+str(stage)+".body")
	if stage == &"free" and session.current_wave == 0: body = tr("campaign.free.opening")
	if stage == &"mode": buttons = [{"id":&"full","label":"campaign.full"},{"id":&"skip","label":"campaign.skip"}]
	elif Steps.SPOKEN.has(stage): buttons = [{"id":&"continue","label":"campaign.continue"}]
	elif stage == &"free" and session.current_wave > 0: buttons = [{"id":&"review","label":"campaign.review"}]
	elif stage == &"new_spell_aim": buttons = [{"id":&"later","label":"campaign.later"}]
	if stage == &"demo":
		var tower: TowerDefinition = shop.catalog[demo_index]
		heading = "%d / %d　%s" % [demo_index+1,shop.catalog.size(),tower.localized_name()]
		body = tr("campaign.tower."+tower.name_key.get_slice(".",1))
		var damage := tower.deployment.damage if tower.deployment != null else tower.default_damage*(tower.attack.damage_multiplier if tower.attack != null else 1.0)
		var interval := tower.deployment.interval if tower.deployment != null else tower.attack_interval
		body += "\n\n"+tr("campaign.tower.stats").format({"price":tower.card_price,"damage":str(damage).trim_suffix(".0"),"interval":str(interval)})
		buttons = [{"id":&"continue","label":"campaign.continue","disabled":not is_instance_valid(demonstration) or not demonstration.observed},{"id":&"rotate","label":"campaign.demo.rotate"},{"id":&"replay","label":"campaign.demo.replay"}]
		if _reviewing: buttons.append({"id":&"return","label":"campaign.demo.return"})
	if stage == &"upgrade_done": body = tr("campaign.upgrade_done.body").format({"effect":Upgrades.description(_upgrade_id,cards.starting_spell)})
	if stage in [&"new_spell_brief",&"new_spell_aim"] and _introduced_spell != null:
		body = body.format({"spell":_introduced_spell.localized_name(),"effect":_introduced_spell.description(),"cadence":Upgrades.description(_upgrade_id,cards.starting_spell)})
	body = body.format({"shot_damage":cards.starting_spell.damage,"rat_health":int(preload("res://assets/data/troops/rats.tres").max_health),"gold":supply_gold,"budget":definition.required_budget(shop.current_reroll_price()),"first":definition.first_purchase.tower.localized_name(),"first_price":definition.first_purchase.tower.card_price,"second":definition.second_purchase.tower.localized_name(),"second_price":definition.second_purchase.tower.card_price,"reroll":shop.current_reroll_price()})
	overlay.present(heading,body,buttons,Steps.SPOKEN.has(stage) or stage == &"mode")

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(overlay): _update_text()

func _exit_tree() -> void:
	_hold_combat(false)
	_close_demo()
