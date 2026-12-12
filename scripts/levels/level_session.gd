extends Node3D
## Loads terrain before gameplay children become ready; owns finite progression.
signal level_finished
signal run_finished(victory: bool)
signal preparation_changed(available: bool)
const TIMELINE_ADVANCE_SECONDS := 1.0
const WAVE_START_SECONDS := 1.5
const TerrainLayout = preload("res://scripts/map/terrain/terrain_layout.gd")
@export var level: LevelDefinition
var current_wave := 0
var finished := false
var timeline: WaveTimeline
var _waves: Array[WaveDefinition] = []
var _valid := false
var _wave: Node
var _wave_starting := false
var _wave_start_elapsed := 0.0
var _opening_shop_available := false
var _balance: Label
var _hud: CanvasLayer
var choosing_start := false
var _loading := false
var _presentation_prepared := false
var choosing_relic := false
var choosing_event := false
var special_events: SpecialEventManager
var _event_completed_at := -1
var _settling_wave := false
var relic_choice: CanvasLayer
var enemy_intelligence: CanvasLayer
var tutorial: Node
var base_health := 0
var total_leaks := 0
var total_kills := 0
var victory := false
var run_status: CanvasLayer
var unit_inspection: Node3D
## Base relic effects (shockbase / rebuild / focus_beam); added after
## unit_inspection so its base click is handled before unit picking.
var base_relics: BaseRelics
var _owns_balance_trace := false
## Terrain mountains copied from the level terrain: [{node, cells}].
var _mountains: Array[Dictionary] = []
var _balance_seed := -1
@onready var expansion: Node3D = $SpawnExpansion

func _enter_tree() -> void:
	level = LevelLaunch.take(level)
	get_node("EnemyWave").difficulty = LevelLaunch.difficulty
	var trace_path := ""
	var trace_detailed := true
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--balance-trace="): trace_path = argument.trim_prefix("--balance-trace=")
		if argument.begins_with("--balance-seed="): _balance_seed = int(argument.trim_prefix("--balance-seed="))
		if argument == "--balance-summary": trace_detailed = false
	if not trace_path.is_empty() and not BalanceTrace.enabled:
		if FileAccess.file_exists(trace_path): trace_path = trace_path.get_basename()+"_"+str(Time.get_ticks_usec())+".jsonl"
		BalanceTrace.begin(trace_path,{"run_id":"interactive_"+str(Time.get_unix_time_from_system()),"kind":"interactive","config":"working_tree","seed":_balance_seed},trace_detailed)
		_owns_balance_trace = BalanceTrace.enabled
	if _balance_seed >= 0:
		get_node("CardPlacement/Shop").random_seed = _balance_seed+1000
		get_node("EnemyWave").spawn_seed = _balance_seed+2000
	get_node("EnemyWave").auto_start = false
	if level == null: return
	get_node("SpawnExpansion").blocked_goal_sides = level.expansion_blocked_goal_sides
	var error := level.configuration_error()
	if not error.is_empty():
		push_error(error)
		return
	if level.tutorial != null:
		get_node("CardPlacement").cards.clear()
		get_node("CardPlacement").initial_card_count = 0
	var source_node := level.terrain.instantiate()
	if not source_node is GridMap:
		source_node.free()
		push_error("Level terrain must have a GridMap root")
		return
	var source := source_node as GridMap
	var map: GridMap = get_node("TileMap")
	map.clear()
	map.mesh_library = source.mesh_library
	map.transform = source.transform
	map.cell_size = source.cell_size
	map.cell_center_x = source.cell_center_x
	map.cell_center_y = source.cell_center_y
	map.cell_center_z = source.cell_center_z
	# Palette-painted pillars become nodes before any cell reaches the live map.
	TerrainLayout.extract_mountain_cells(source)
	for cell in source.get_used_cells():
		map.set_cell_item(cell, source.get_cell_item(cell), source.get_cell_item_orientation(cell))
	var layout := level.endpoint_layout(source)
	var paths: Array[NodePath] = []
	for i in layout.starts.size():
		var marker_name := "Start" if i == 0 else "Start%d" % (i+1)
		var marker := _install_endpoint(source, layout.starts[i], marker_name, map)
		paths.append(NodePath("../"+str(marker.name)))
	_install_endpoint(source, layout.goal, "Goal", map)
	for i in layout.mountains.size():
		var item: Dictionary = layout.mountains[i]
		var mountain := source.get_node(item.path).duplicate() as Node3D
		mountain.name = "Mountain%d" % (i+1)
		mountain.transform = map.transform*item.transform
		add_child(mountain)
		_mountains.append({"node": mountain, "cells": item.cells})
	get_node("TileVisuals").opening_drop = true
	source.free()
	get_node("PortalMap").start_paths = paths
	for act in level.acts:
		_waves.append_array(act.waves)
	_valid = true
	get_node("CardPlacement").commander_enabled = true
	TimeOfDayPreset.claim(self, level.time_of_day, get_node_or_null("Sun") as DirectionalLight3D, get_node_or_null("WorldEnvironment") as WorldEnvironment)
	add_child(preload("res://scripts/map/road_lamps.gd").new())   # night street lamps (idle by day)
	if level.opening_shop or level.starting_gold > 0: get_node("CardPlacement/Shop").initial_coins = level.starting_gold

func _install_endpoint(source: GridMap, point: Dictionary, marker_name: String, map: GridMap) -> Node3D:
	var previous := get_node_or_null(NodePath(marker_name))
	if previous != null:
		remove_child(previous)
		previous.free()
	var marker := source.get_node(point.path).duplicate() as Node3D
	marker.name = marker_name
	marker.transform = map.transform*point.transform
	add_child(marker)
	return marker

func _ready() -> void:
	_wave = get_node("EnemyWave")
	if _balance_seed >= 0:
		get_node("TowerMap").relics._rng.seed = _balance_seed+3000
	if not _valid:
		_wave.start_allowed = false
		_wave._update_button()
		get_node("CardPlacement").set_entry_selection(true)
		set_process(false)
		return
	_hud = get_node("LevelHUD")
	for mountain: Dictionary in _mountains: get_node("TowerMap").add_obstacle(mountain.node, mountain.cells)
	base_health = level.base_health
	run_status = preload("res://scenes/levels/run_status.tscn").instantiate()
	add_child(run_status)
	run_status.setup(self)
	relic_choice = preload("res://scenes/relics/relic_choice.tscn").instantiate()
	add_child(relic_choice)
	relic_choice.setup(get_node("TowerMap").relics)
	relic_choice.selected.connect(_on_relic_selected)
	enemy_intelligence = preload("res://scenes/enemies/components/enemy_intelligence.tscn").instantiate()
	add_child(enemy_intelligence)
	enemy_intelligence.setup(self)
	timeline = get_node("LevelHUD/Header/WaveTimeline")
	timeline.configure(level)
	if level.time_of_day != null and level.time_of_day.hud_light_text: _apply_light_hud()
	var shop: Node = get_node("CardPlacement/Shop")
	_balance = get_node("LevelHUD/Header/Balance/Amount")
	shop.balance_changed.connect(_on_balance_changed)
	_on_balance_changed(shop.coins)
	_wave.wave_started.connect(_on_wave_started)
	_wave.boss_approaching.connect(GameAudio.play_boss)
	_wave.enemy_spawned.connect(_hud.on_enemy_spawned)
	_wave.wave_finished.connect(_on_wave_finished)
	_wave.enemy_leaked.connect(_on_enemy_leaked)
	_wave.enemy_killed.connect(_on_enemy_killed)
	$LevelHUD/CoinFeedback.setup(shop, _balance)
	unit_inspection = preload("res://scenes/levels/unit_inspection.tscn").instantiate()
	add_child(unit_inspection)
	unit_inspection.setup(self)
	base_relics = BaseRelics.new()
	base_relics.name = "BaseRelics"
	add_child(base_relics)
	base_relics.setup(self)
	expansion.completed.connect(_on_start_added)
	if _wave.controls != null:
		# Formal levels own the opening transition; standalone maps start immediately.
		_wave.controls.spawn_requested.disconnect(_wave.start_wave)
		_wave.controls.spawn_requested.connect(_on_start_requested)
	special_events = SpecialEventManager.new()
	special_events.name = "SpecialEvents"
	add_child(special_events)
	special_events.setup(self)
	special_events.resolved.connect(_on_event_resolved)
	_prepare_wave()
	if level.tutorial != null:
		tutorial = preload("res://scripts/tutorial/tutorial_director.gd").new()
		tutorial.name = "TutorialDirector"
		add_child(tutorial)
		tutorial.setup(self,level.tutorial)
	if level.opening_shop: shop.prepare_opening_shop()

func _on_balance_changed(coins: int) -> void:
	_balance.text = str(coins)

func _on_enemy_killed(enemy: Node3D) -> void:
	if finished or is_queued_for_deletion(): return
	total_kills += 1
	if enemy.kill_gold > 0:
		get_node("CardPlacement/Shop").grant_gold(enemy.kill_gold, "enemy_kill", _wave.visuals.death_position(enemy))

## Generic transition contract; reports completed work, never an estimated time.
func prepare_for_play(report: Callable) -> int:
	if not report.is_valid(): return ERR_INVALID_PARAMETER
	if not _valid: return ERR_INVALID_DATA
	if _presentation_prepared: return OK
	if _loading or _wave.active: return ERR_BUSY
	_loading = true
	var previous_allowed: bool = _wave.start_allowed
	_wave.start_allowed = false
	_update_start_callout()
	var profiles: Array[Troop] = []
	for definition in _waves:
		for group in definition.groups:
			if not profiles.has(group.troop): profiles.append(group.troop)
	profiles = DisplayWarmup.representatives(profiles, _wave.visuals)
	var plans: Array[Dictionary] = []
	for group in _waves[0].groups:
		var exists := false
		for plan in plans:
			if plan.profile == group.troop and plan.origin == group.start_index: exists = true
		if not exists: plans.append({"profile": group.troop, "origin": group.start_index})
	var state := {"done": 0, "total": 1+plans.size()+profiles.size()}
	report.call(0, state.total, &"ui.loading.navigation")
	await _loading_frame()
	var controller: Node = get_node("PortalMap")
	while controller.computing: await get_tree().process_frame
	var error := OK if controller.plan.get("reachable", false) else ERR_INVALID_DATA
	if error == OK:
		state.done += 1
		report.call(state.done, state.total, &"ui.loading.navigation")
		for plan in plans:
			await _loading_frame()
			var result: Dictionary = controller.plan_for(plan.profile, plan.origin)
			if not result.get("reachable", false):
				error = ERR_INVALID_DATA
				break
			state.done += 1
			report.call(state.done, state.total, &"ui.loading.navigation")
	if error == OK:
		report.call(state.done, state.total, &"ui.loading.visuals")
		error = await DisplayWarmup.prepare(_wave.visuals, profiles, func():
			state.done += 1
			report.call(state.done, state.total, &"ui.loading.visuals"))
	_loading = false
	_presentation_prepared = error == OK
	_wave.start_allowed = previous_allowed if error == OK else false
	_wave._update_button()
	_update_start_callout()
	return error

func _loading_frame() -> void:
	if DisplayServer.get_name() == "headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw

func _prepare_wave() -> void:
	get_node("PortalMap").route_history.wave = current_wave+1
	_wave_starting = false
	_wave_start_elapsed = 0.0
	if _wave.controls != null: _wave.controls.start_pending = false
	refresh_event_wave()
	timeline.set_state(current_wave, 0.0, false)
	_update_start_callout()
	set_process(false)

func _update_start_callout() -> void:
	var available: bool = not _loading and not finished and not choosing_start and not choosing_relic and not choosing_event and not _settling_wave and not _wave.active and not _wave_starting
	if tutorial != null: available = available and tutorial.can_start_wave()
	_hud.set_start_available(available)
	preparation_changed.emit(available)

func _on_start_requested() -> void:
	if choosing_start or choosing_relic or choosing_event or get_tree().paused or _hud.pause_requested: return
	_begin_wave_start()

func _begin_wave_start() -> void:
	if tutorial != null and not tutorial.can_start_wave(): return
	if _loading or finished or choosing_start or choosing_relic or choosing_event or _wave.active or _wave_starting or not _wave.start_allowed: return
	var construction: Node = get_node("CardPlacement").construction
	if is_instance_valid(construction) and not construction.commit().ok: return
	refresh_event_wave()
	if _owns_balance_trace: BalanceTrace.wave = current_wave+1
	_wave_starting = true
	GameAudio.begin_wave()
	_wave_start_elapsed = 0.0
	if _wave.controls != null: _wave.controls.start_pending = true
	_opening_shop_available = get_node("CardPlacement/Shop").available
	get_node("CardPlacement").prepare_wave_start()
	_update_start_callout()
	set_process(true)

func _on_wave_started() -> void:
	get_node("CardPlacement").deal_commander_spells(current_wave)
	GameAudio.begin_wave()
	_wave_starting = false
	if _wave.controls != null: _wave.controls.start_pending = false
	timeline.set_state(current_wave, 1.0, true)
	_update_start_callout()
	set_process(false)

func _process(delta: float) -> void:
	if _settling_wave:
		if get_node("TowerMap").combat.projectiles.is_empty(): _finish_wave_transition()
		return
	if not _valid or finished or choosing_start or _wave.active: return
	if _wave_starting:
		_advance_wave_start(maxf(0.0, delta))

func _advance_wave_start(delta: float) -> void:
	_wave_start_elapsed = minf(WAVE_START_SECONDS, _wave_start_elapsed+delta)
	var progress: float = Tween.interpolate_value(0.0, 1.0, minf(_wave_start_elapsed, TIMELINE_ADVANCE_SECONDS), TIMELINE_ADVANCE_SECONDS, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	timeline.set_state(current_wave, progress, false)
	_prepare_wave_end_ahead()
	if _wave_start_elapsed >= WAVE_START_SECONDS:
		if not _wave.start_wave():
			GameAudio.play_default()
			_wave_starting = false
			if _wave.controls != null: _wave.controls.start_pending = false
			get_node("CardPlacement")._wave_start_pending = false
			get_node("CardPlacement")._refresh_input_state()
			get_node("CardPlacement/Shop").restore_after_failed_start(_opening_shop_available)
			timeline.set_state(current_wave,0.0,false)
			_update_start_callout()
			set_process(false)

## Searches the next wave end needs, done while the map is locked and no enemy
## is on it yet.
func _prepare_wave_end_ahead() -> void:
	var completed := current_wave+1
	if completed >= _waves.size(): return
	if _should_expand_after(completed): expansion.prepare_ahead()
	elif special_events != null and level.has_event_after(completed): special_events.prepare_ahead()

func _on_wave_finished() -> void:
	# Enemy tree_exiting callbacks also run while the level is being removed,
	# after later siblings such as the HUD have already left the tree.
	if finished or not is_inside_tree() or is_queued_for_deletion(): return
	if not is_instance_valid(_hud) or not _hud.is_inside_tree(): return
	if _settling_wave: return
	_settling_wave = true
	_wave.start_allowed = false
	get_node("CardPlacement").set_entry_selection(true)
	_update_start_callout()
	if not get_node("TowerMap").combat.projectiles.is_empty():
		set_process(true)
		return
	_finish_wave_transition()

## Maximum integrity, after base relic penalties.
func max_base_health() -> int:
	return base_relics.max_health() if is_instance_valid(base_relics) else level.base_health

func _finish_wave_transition() -> void:
	if is_instance_valid(base_relics): base_relics.on_wave_held()
	if current_wave+1 < _waves.size() or level.reward_final_act: GameAudio.play_default()
	_settling_wave = false
	set_process(false)
	current_wave += 1
	_shift_sky_for_next_act()
	if tutorial != null and tutorial.after_wave():
		get_node("CardPlacement").set_entry_selection(false)
		_prepare_wave()
		return
	if level.awards_relic_after(current_wave):
		choosing_relic = true
		timeline.set_reward_active(true)
		_wave.start_allowed = false
		get_node("CardPlacement").set_entry_selection(true)
		_update_start_callout()
		_wave._update_button()
		if tutorial != null and tutorial.introduce_relic(): return
		present_relic_reward()
		return
	timeline.set_reward_active(false)
	_continue_after_reward()

## Resume the pending ACT reward after the tutorial briefing, or immediately in regular play.
func present_relic_reward() -> void:
	if not choosing_relic or finished: return
	if not relic_choice.begin():
		choosing_relic = false
		timeline.set_reward_active(false)
		_continue_after_reward()

func _on_relic_selected(_relic: RelicDefinition) -> void:
	if not choosing_relic or is_queued_for_deletion(): return
	choosing_relic = false
	timeline.set_reward_active(false)
	_continue_after_reward()

func _continue_after_reward() -> void:
	if current_wave == _waves.size():
		timeline.set_state(current_wave, 0.0, false)
		_end_run(true)
		return
	if _should_expand_after(current_wave):
		get_node("PortalMap").route_history.wave = current_wave+1
		choosing_start = true
		# Expansion timeline refers to the upcoming wave index.
		timeline.set_state(current_wave,0.0,false)
		timeline.set_expansion_active(true)
		_wave.start_allowed = false
		get_node("CardPlacement").set_entry_selection(true)
		_update_start_callout()
		_wave._update_button()
		var intro := level.expansion_intro_key if _wave.additional_start_indices.is_empty() else ""
		if not expansion.begin(intro): _on_start_added(-1)
		return
	_continue_after_expansion()

func _continue_after_expansion() -> void:
	get_node("PortalMap").route_history.wave = current_wave+1
	if level.has_event_after(current_wave) and _event_completed_at != current_wave:
		choosing_event = true
		_wave.start_allowed = false
		get_node("CardPlacement").set_entry_selection(true)
		_update_start_callout()
		_wave._update_button()
		timeline.set_special_active(true,current_wave-1)
		if tutorial != null and tutorial.introduce_event(): return
		present_special_event()
		return
	_wave.start_allowed = true
	get_node("CardPlacement").set_entry_selection(false)
	_prepare_wave()
	_wave._update_button()

func present_special_event() -> void:
	if not choosing_event or finished: return
	if not special_events.begin(): _on_event_resolved()

func _on_event_resolved() -> void:
	if not choosing_event: return
	_event_completed_at = current_wave
	choosing_event = false
	timeline.set_special_active(false)
	_continue_after_expansion()

func refresh_event_wave() -> void:
	if current_wave >= _waves.size() or _wave.active: return
	var definition := special_events.effective_wave(_waves[current_wave]) if special_events != null else _waves[current_wave]
	_wave.apply_definition(definition)
	get_node("CardPlacement/Shop").wave_reward = definition.reward

## An ACT with its own time_of_day takes over the sky once the previous ACT is
## cleared, so the relic choice and the next preparation already sit under it.
func _shift_sky_for_next_act() -> void:
	var count := 0
	for act in level.acts:
		if count == current_wave and count > 0:
			if act.time_of_day != null:
				TimeOfDayPreset.blend_to(self, act.time_of_day, get_node_or_null("Sun") as DirectionalLight3D, get_node_or_null("WorldEnvironment") as WorldEnvironment)
				if act.time_of_day.hud_light_text and not _light_hud: _apply_light_hud()
			return
		count += act.waves.size()

var _light_hud := false
func _apply_light_hud() -> void:
	_light_hud = true
	HudTextPalette.apply_light(self)

func _should_expand_after(index: int) -> bool:
	return level.expands_after(index)

func restart_level() -> int:
	LevelLaunch.select(level)
	var error := get_tree().reload_current_scene()
	if error != OK: LevelLaunch.clear()
	return error

func _on_start_added(index: int) -> void:
	if index >= 0:
		_wave.additional_start_indices.append(index)
		_wave.routes_changed.emit()
		if special_events != null:
			var counts := {}
			for card in level.expansion_cards:
				if card != null: counts[card] = int(counts.get(card, 0))+1
			for card: SpecialCardDefinition in counts: special_events.give_cards(card, counts[card])
	choosing_start = false
	timeline.set_expansion_active(false)
	_continue_after_expansion()

func _on_enemy_leaked(enemy: Node3D) -> void:
	if finished: return
	total_leaks += 1
	if is_instance_valid(base_relics): base_relics.on_enemy_leaked(enemy)
	if level.base_health <= 0: return
	lose_base_health(enemy.base_damage)
	if base_health == 0 or enemy.troop.has_tag(&"boss"): _end_run(false)

func lose_base_health(amount: int) -> void:
	var lost := clampi(amount,0,base_health)
	if lost == 0: return
	base_health -= lost
	run_status.refresh()
	run_status.show_base_damage(lost)

func _end_run(won: bool) -> void:
	if finished: return
	if not won: GameAudio.play_default()
	finished = true
	victory = won
	_wave_starting = false
	_settling_wave = false
	_wave.start_allowed = false
	get_node("CardPlacement").set_entry_selection(true)
	get_node("CardPlacement/Shop").hide_for_wave_start()
	if not won:
		_wave.abort_wave()
		get_node("TowerMap").combat.projectiles.clear()
	get_node("TowerMap").combat.enemy_abilities.clear()
	get_node("TowerMap").combat.set_wave_motion(false)
	get_node("TowerMap").combat.barracks._process(0.0)
	_update_start_callout()
	set_process(false)
	# Saved first: the result screen offers whatever this win just unlocked.
	if won and not level.progress_id().is_empty(): LevelProgress.mark_completed(level.progress_id())
	run_status.finish(won)
	if BalanceTrace.enabled: BalanceTrace.event("victory" if won else "defeat","run",{"base_health":base_health,"kills":total_kills,"leaks":total_leaks,"completed_waves":current_wave})
	if won: level_finished.emit()
	run_finished.emit(won)
	if _owns_balance_trace:
		BalanceTrace.end({"gold":get_node("CardPlacement/Shop").coins,"total_killed":total_kills,"outcome":"victory" if won else "defeat","base_health":base_health,"completed_waves":current_wave})

func _exit_tree() -> void:
	GameAudio.play_default()
	# Cloud colours are project globals; menus and map previews keep the defaults.
	TimeOfDayPreset.release(self)
	if _owns_balance_trace and BalanceTrace.enabled:
		BalanceTrace.end({"gold":get_node("CardPlacement/Shop").coins,"total_killed":total_kills,"outcome":"interrupted","completed_waves":current_wave})
