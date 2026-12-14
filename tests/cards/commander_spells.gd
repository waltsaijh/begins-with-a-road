extends Node

const Fixture = preload("res://tests/fixtures/level_fixture.gd")
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _ready() -> void:
	run.call_deferred()

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		get_viewport().push_input(event, true)
	for i in 3: await get_tree().process_frame

func run() -> void:
	TranslationServer.set_locale("zh_TW")
	check(tr("spell.shot.name") == "射擊", "Localized spell card name")
	check(tr("spell.area_damage").contains("{damage}"), "Localized card effect")
	var level := Fixture.level("")
	level.opening_shop = true
	level.starting_gold = 40
	var recipe := level.acts[0].waves[0]
	recipe.groups[0].enemy_count = 3
	recipe.groups[0].troop = TroopCatalog.find("heavy")
	recipe.move_speed = 0.1
	level.acts[0].waves.append(recipe)
	var mixed: WaveDefinition = recipe.duplicate(true)
	var flying := WaveSpawnGroup.new()
	flying.troop = TroopCatalog.find("winged")
	flying.enemy_count = 1
	mixed.groups.append(flying)
	level.acts[0].waves.append(mixed)
	var session := preload("res://scenes/level.tscn").instantiate()
	session.level = level
	add_child(session)
	var cards: Node = session.get_node("CardPlacement")
	var shop: Node = cards.get_node("Shop")
	var wave: Node = session.get_node("EnemyWave")
	var map: GridMap = session.get_node("TileMap")
	for i in 40: await get_tree().process_frame
	get_tree().root.propagate_notification(NOTIFICATION_WM_WINDOW_FOCUS_IN)
	get_viewport().mouse_entered.emit()
	var starting_count: int = cards.cards.size()
	shop.open_base_upgrades()
	var towers: Node = cards.towers
	for i in 5:
		check(not shop.begin_base_upgrade(), "Fresh towers cannot upgrade the base")
		var where := Vector3i(15+i,0,5)
		var support: Array[Vector3i] = [where]
		cards.placement.add_cells(support)
		check(towers.place_tower(where) != null, "Deploy tower for upgrade")
	check(not shop.begin_base_upgrade() and cards.milestone_counts.is_empty(), "Five placements grant no upgrade before combat")
	check(towers.remove_tower(Vector3i(19,0,5)) and cards.participating_tower_count == 0, "Withdrawing a fresh tower leaves no credit")
	check(towers.place_tower(Vector3i(19,0,5)) != null, "Redeploy fifth tower")
	shop.close_shop()
	for i in 90:
		if not session.get_node("PortalMap").computing: break
		await get_tree().process_frame
	check(wave.start_wave(), "Start first wave")
	for i in 3: await get_tree().process_frame
	check(cards.cards.size() == starting_count + 1 and not cards.hand.stowed, "One shot in the shared hand")
	cards.hand._idle_since = Time.get_ticks_msec()-2000
	cards.hand._process(0.0)
	check(cards.hand.folded and not cards.hand.stowed, "Idle combat hand folds into an accessible pile")
	cards.deal_commander_spells(0)
	check(cards.cards.size() == starting_count + 1, "Repeated start notification cannot deal again")
	cards.select_card(0)
	check(cards.selected == -1 and cards.hand.views[0].disabled, "Construction stays locked during combat")
	for enemy in wave.living_enemies(): enemy.take_damage(1000)
	for i in 4: await get_tree().process_frame
	cards.select_card(starting_count)
	check(cards.selected == -1, "Saved spell cannot be cast during preparation")
	shop.open_base_upgrades()
	var coins: int = shop.coins
	check(not shop.upgrade_base("wizard"), "Tower composition checked")
	check(not shop.view.has_node("BaseUpgrades/Options/wizard"), "Ineligible upgrades are hidden")
	shop.view.finish_animation()
	check(shop.view.get_node("BaseUpgrades").visible and shop.view.get_node("Root").visible, "Base coins coexist with the shop")
	check(cards.participating_tower_count == 5,"All five towers receive service credit")
	var arc: Control = shop.view.get_node("BaseUpgrades")
	check(arc.compact_entry.visible and arc.coins.is_empty() and not shop.upgrade_base("marksman"), "Milestone offers the level coin first")
	arc.compact_entry.pressed.emit()
	check(cards.base_level == 2 and not shop.begin_base_upgrade() and not shop.view.get_node("Root").visible, "Level gained once before choosing a spell")
	shop.close_shop()
	shop.open_base_upgrades()
	check(not arc.compact_entry.visible and arc.focused, "Reopening resumes the pending choice")
	check(not shop.view.get_node("BaseUpgrades/Options/marksman").disabled, "Recorded options survive tower loss")
	shop.view.get_node("BaseUpgrades/Options/marksman").pressed.emit()
	for i in range(5,15):
		var where := Vector3i(15+i,0,5)
		var support: Array[Vector3i] = [where]
		cards.placement.add_cells(support)
		check(towers.place_tower(where) != null, "Deploy additional tower")
	check(not cards.milestone_counts.has(2), "Additional towers await the next wave")
	check(cards.base_level == 2 and shop.coins == coins and not shop.upgrade_base("marksman"), "Select exactly one upgrade without gold")
	for i in 90:
		if not session.get_node("PortalMap").computing: break
		await get_tree().process_frame
	shop.close_shop()
	check(wave.start_wave(), "Start second wave")
	check(cards.participating_tower_count == 15 and cards.milestone_counts[1].sentry == 5, "Returning towers earn no duplicate credit and the first snapshot stays fixed")
	for i in 3: await get_tree().process_frame
	check(cards.cards.size() == starting_count + 2 and cards.cards.back().quantity == 2, "Two upgraded shots stack apart from the carried base shot")
	check(cards.hand.views.back().get_node("Visuals/Content/Layout/Header/StackCount").text == "×2", "Face shows the stack count")
	check(cards.cards.back().spell.damage == 90, "New marksman shots deal 90")
	cards.hand.finish_animation()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(preload("res://tests/fixtures/test_artifacts.gd").path("cards/commander_hand.png"))
	await click(cards.hand.views[starting_count].get_global_rect().get_center())
	check(cards.selected == starting_count, "Click the spell in the shared hand")
	check(cards.place_selected(TileConstants.INVALID_CELL) == null and cards.selected == starting_count, "Invalid shot retains selection")
	var hud: Node = session.get_node("LevelHUD")
	hud.set_paused(true)
	check(cards.place_selected(Vector3i.ZERO) == null, "Pause blocks casting")
	hud.set_paused(false)
	check(cards.hand._interaction_enabled, "Resume restores spell input")
	var enemies: Array[Node3D] = wave.living_enemies()
	if enemies.size() == 3:
		var center := map.to_global(map.map_to_local(Vector3i.ZERO))
		enemies[0].global_position = center
		enemies[1].global_position = center + Vector3(1, 2, 0)
		enemies[2].global_position = center + Vector3(1.01, 0, 0)
		check(cards.place_selected(Vector3i.ZERO) != null, "Cast on road")
		check(enemies[0].shield == 150 and towers.combat.projectiles.any(func(s): return s.has("spell")), "The shot flies out of the castle before it hits")
		towers.combat.land_spells()
		check(enemies[0].shield == 80 and enemies[1].shield == 80 and enemies[2].shield == 150, "Saved shot deals 70 within radius")
		check(cards.selected == -1 and cards.cards.size() == starting_count + 1 and cards.cards.back().quantity == 2, "Consuming the single basic shot preserves the upgraded stack")
		cards._append_spell(cards.cards.back().spell)
		cards.hand.finish_animation()
		await click(cards.hand.views[starting_count].get_global_rect().get_center())
		var camera: Camera3D = session.get_node("Camera3D")
		await click(camera.unproject_position(map.to_global(map.map_to_local(Vector3i(3, 0, 0)))))
		check(cards.selected == starting_count and cards.cards.back().quantity == 2, "World click keeps the remaining spell aimed")
		await click(camera.unproject_position(map.to_global(map.map_to_local(Vector3i(4, 0, 0)))))
		check(cards.selected == starting_count and cards.cards.back().quantity == 1, "Second world click spends the next charge without reselecting")
		cards.hand.finish_animation()
		var from: Vector2 = cards.hand.views[starting_count].get_global_rect().get_center()
		var to := camera.unproject_position(map.to_global(map.map_to_local(Vector3i(4, 0, 0))))
		var press := InputEventMouseButton.new()
		press.position = from
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(press, true)
		var drag := InputEventMouseMotion.new()
		drag.position = to
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(drag, true)
		await get_tree().process_frame
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.position = to
		get_viewport().push_input(release, true)
		check(cards.cards.size() == starting_count and cards.hand.stowed, "Dragging consumes the last spell and stows the hand")
	else: check(false, "Expected three enemies")
	for enemy in wave.living_enemies(): enemy.take_damage(1000)
	for i in 4: await get_tree().process_frame
	shop.open_base_upgrades()
	check(shop.begin_base_upgrade() and shop.upgrade_base("response"), "Ten participating towers unlock Rapid Response")
	shop.open_base_upgrades()
	check(shop.begin_base_upgrade() and shop.upgrade_base("last") and cards.base_level == 4, "Fifteen towers grant one final spell")
	check(cards.cards.back().spell.kind == &"last" and not shop.upgrade_base("last"), "Only one final reward")
	shop.close_shop()
	for i in 90:
		if not session.get_node("PortalMap").computing: break
		await get_tree().process_frame
	check(wave.start_wave(), "Start final wave")
	for i in 3: await get_tree().process_frame
	var rally := Vector3i(2,0,0)
	check(cards.cards.back().spell.kind == &"reinforce", "Response deals Reinforcements")
	cards.select_card(cards.cards.size()-1)
	cards.place_selected(rally)
	var combat: Node = towers.combat
	check(combat.barracks.units.size() == 2, "Summon two soldiers without a barracks")
	check(combat.barracks.units.all(func(unit): return unit.landing_height > 0), "Both reinforcement models enter above their road positions")
	var outside := Vector3i(20,0,20)
	var shot: CommanderSpell = preload("res://assets/data/spells/shot.tres")
	check(map.get_cell_item(outside) == GridMap.INVALID_CELL_ITEM and shot.valid_target(combat,outside), "Area spells accept an empty cell beyond the island")
	check(not preload("res://assets/data/spells/reinforce.tres").valid_target(combat,outside), "Reinforcements still require a road")
	var victim: Node3D = wave.living_enemies()[0]
	var original: Vector3 = victim.global_position
	victim.global_position = map.to_global(map.map_to_local(outside))
	victim.shield = 100
	var expected := shot.targets_in(combat,outside)
	cards._spell_ring.show()
	cards._spell_ring.aim(shot,combat,outside,true)
	check(cards._spell_ring.ring.material_override.no_depth_test and cards._spell_ring.center.material_override.no_depth_test, "Terrain and buildings leave the spell footprint and aim point readable")
	check(expected == [victim] and cards._spell_ring.markers[0].visible, "Outside aim marks the same enemy as the damage query")
	cards._append_spell(shot)
	cards.select_card(cards.cards.size()-1)
	var count: int = cards.cards.back().quantity
	var stack: BuildCard = cards.cards.back()
	check(cards.place_selected(outside) != null, "Outside cast consumes a spell")
	var launch: Variant = shot.launch_origin(combat)
	var flights: Array = combat.projectiles.filter(func(s): return s.has("spell"))
	check(launch != null and flights.size() == 1 and flights[0].start == launch, "Attack spells launch from the castle keep")
	var goal: Node3D = session.get_node("Goal")
	check(launch != null and launch.y > goal.global_position.y, "Launch point sits on top of the castle")
	check(victim.shield == 100, "Damage waits for the arrows to land")
	combat.land_spells()
	check(victim.shield == 30, "Outside shot deals 70 damage on landing")
	check((stack.quantity == count-1) if count > 1 else not stack in cards.cards, "Outside cast spends exactly one charge")
	check(cards.selected == -1 and not cards._spell_ring.visible, "Successful outside cast clears targeting")
	var feedback: Node3D = combat.visuals
	check(feedback.spell_arrows.size() >= 6, "Shooting presents a volley beyond the island")
	for arrow: Dictionary in feedback.spell_arrows.slice(-6):
		check(arrow.start.distance_to(launch) < map.cell_size.x and arrow.arc > 0, "Each spell arrow arcs out of the castle")
		check(arrow.outline > 0 and arrow.width >= 0.06*map.cell_size.x, "Spell arrows are thick with a dark rim")
	check(feedback._spell_players.any(func(voice): return voice.stream == feedback.SPELL_SHOOTING and voice.playing), "Shooting sounds the moment the arrows leave the castle")
	var cannon: CommanderSpell = preload("res://assets/data/spells/cannon.tres")
	victim.shield = 300
	cards._append_spell(cannon)
	cards.select_card(cards.cards.size()-1)
	check(cards.place_selected(outside) != null and victim.shield == 300, "Cannon casts outside the island and waits to land")
	var shell: Dictionary = feedback.spell_shells.back()
	check(not feedback._spell_players.any(func(voice): return voice.stream == feedback.SPELL_CANNON and voice.playing), "Cannon is silent until the shell lands")
	check(feedback.spell_shells.size() == 1 and shell.start == launch and shell.ground_radius > 0 and combat.projectiles.size() == 1, "Cannon shell is lobbed from the castle like a mortar shell, as one damaging flight")
	check(is_equal_approx(combat.projectiles[0].duration, shell.duration), "Cannon damage lands with the shell")
	var bursts_before: int = feedback.restored_bursts.bursts.size()
	combat.land_spells()
	check(victim.shield == 100, "Cannon deals 200 once on landing")
	check(feedback.restored_bursts.bursts.size() > bursts_before, "Cannon lands with the mortar blast")
	var blast_sound: Array = feedback._pending_sounds.filter(func(p): return p.stream == feedback.SPELL_CANNON)
	check(blast_sound.size() == 1 and is_equal_approx(blast_sound[0].delay, shell.duration - feedback.AUDIO_LEAD) and is_equal_approx(blast_sound[0].from, feedback.BLAST_SKIP), "The whole cannon blast is timed to the landing")
	feedback._process(shell.duration)
	check(feedback.spell_shells.is_empty(), "Landed shells are released")
	check(feedback._spell_players.any(func(voice): return voice.stream == feedback.SPELL_CANNON), "Cannon impact uses the dedicated sound")
	var voice_cursor: int = feedback._spell_voice
	feedback._process(0.02)
	check(feedback._spell_voice == voice_cursor and victim.shield == 100, "Cannon impact sound and damage do not repeat")
	remaining_feedback(cards,combat,map,victim,outside)
	victim.global_position = original
	var air := 0
	var ground := 0
	for enemy in wave.living_enemies():
		enemy.global_position = map.to_global(map.map_to_local(rally))
		enemy.shield = 200
		if enemy.troop.has_tag(&"flying"):
			air += 1
			var floor_point: Vector3 = enemy.global_position
			enemy.global_position.y += 3.0
			var camera := map.get_viewport().get_camera_3d()
			var screen := camera.unproject_position(shot.aim_position(combat,enemy))
			var under_cursor: Vector3i = session.get_node("TilePlacement").pick_cell(screen)
			check(enemy in shot.targets_in(combat,under_cursor) and not enemy in shot.targets_in(combat,rally),"Flying target follows its visible body instead of its shadow")
			enemy.global_position = floor_point
		else: ground += 1
	preload("res://assets/data/spells/volley.tres").resolve(combat,rally)
	combat.land_spells()
	check(air == 1 and ground == 3 and wave.living_enemies().all(func(e): return e.shield == 60), "Volley hits air and ground for 140")
	preload("res://assets/data/spells/lightning.tres").resolve(combat,rally)
	check(wave.living_enemies().all(func(e): return e.stun_remaining == 1), "Lightning stuns all surviving targets")
	var bolt: Dictionary = feedback.lightning_bolts.back() if feedback.lightning_bolts.size() == 1 else {}
	check(not bolt.is_empty() and bolt.main.size() > 32 and bolt.branches.size() >= 2 and bolt.main[-1] == bolt.center, "Lightning is a jagged forked channel that reaches the target")
	check(feedback._bolt_flash(0.07) < feedback._bolt_flash(0.12), "Lightning flickers with a return stroke")
	check(feedback._spell_players.any(func(voice): return voice.stream == feedback.SPELL_THUNDER), "Lightning uses its dedicated sound")
	feedback._process(2.0)
	var before_delay: float = wave.living_enemies()[0].health
	preload("res://assets/data/spells/delayed.tres").resolve(combat,rally)
	check(combat.projectiles.size() > 0, "Delayed spell creates a live flight")
	check(wave.living_enemies()[0].health == before_delay and feedback.spell_patterns.active.any(func(e): return e.kind == &"charge"), "Delayed shell shows a countdown without an early hit")
	await get_tree().create_timer(1.0).timeout
	await get_tree().process_frame
	check(not wave.active and combat.barracks.units.is_empty(), "Reinforcements leave at wave end")
	# Delayed shell impacts at 0.8 s, then its cosmetic blast lasts another 0.46 s.
	await get_tree().create_timer(0.5).timeout
	check(feedback.spell_arrows.is_empty() and feedback.lightning_bolts.is_empty() and feedback.cannon_blasts.is_empty() and feedback.spell_shells.is_empty(), "Short-lived spell geometry is released after casting")
	check(feedback.spell_patterns.active.is_empty() and feedback.spell_patterns.anchor.is_empty(), "Glyphs and the first-area marker are released")
	check(feedback._spell_players.any(func(v): return v.stream == feedback.SPELL_SOUNDS[&"delayed"]), "Delayed shell plays its explosion at the real hit")
	for i in 30: feedback.spell_patterns.add(&"bind",Vector3.ZERO,1,map,Vector3.RIGHT)
	check(feedback.spell_patterns.active.size() == feedback.spell_patterns.LIMIT, "Rapid effect additions respect the glyph cap")
	feedback._process(0.1)
	feedback._process(0.7)
	check(feedback.spell_patterns.active.is_empty(), "Capped effects still expire")
	print("Commander spells failures=", failures)
	session.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)

func remaining_feedback(cards: Node, combat: Node, map: GridMap, victim: Node3D, outside: Vector3i) -> void:
	var feedback: Node3D = combat.visuals
	for id in ["support","bind","last"]:
		var spell: CommanderSpell = load("res://assets/data/spells/"+id+".tres")
		victim.shield = 1000
		cards._append_spell(spell)
		cards.select_card(cards.cards.find_custom(func(card): return card.spell != null and card.spell.stacks_with(spell)))
		check(cards.place_selected(outside) != null, "Cast "+id+" through the hand")
		combat.land_spells()
		check(victim.shield == 1000-spell.damage, id+" retains its damage rule")
		check(feedback._spell_players.any(func(v): return v.stream == feedback.SPELL_SOUNDS[spell.kind]), id+" uses its own sound")
		if id == "bind": check(victim._slow_multiplier == 0.7 and victim._slow_remaining == 3, "Bind keeps its 30 percent slow for three seconds")
		if id == "last": check(victim.stun_remaining == 2, "Last Stand keeps its two-second stun")
	var second: Node3D = combat.wave.living_enemies()[1]
	var second_original: Vector3 = second.global_position
	var center := map.to_global(map.map_to_local(outside))
	victim.global_position = center+Vector3(0.2,0,0)
	second.global_position = center+Vector3(0.8,0,0)
	victim.shield = 1000
	second.shield = 1000
	cards._append_spell(preload("res://assets/data/spells/snipe.tres"))
	cards.select_card(cards.cards.size()-1)
	check(cards.place_selected(outside) != null, "Cast snipe")
	check(feedback.spell_arrows.back().end.is_equal_approx(victim.global_position+Vector3.UP*0.12), "Snipe arrow ends on the actual target")
	victim.global_position += Vector3(1.5,0,0)
	combat.land_spells()
	check(victim.shield == 600 and second.shield == 1000, "Snipe still hits only the nearest enemy, even after it walks on")
	victim.global_position -= Vector3(1.5,0,0)
	var twin: CommanderSpell = preload("res://assets/data/spells/double.tres")
	cards._append_spell(twin)
	cards._append_spell(twin)
	var index: int = cards.cards.size()-1
	cards.select_card(index)
	var count: int = cards.cards.size()
	check(cards.place_selected(outside) == null and not feedback.spell_patterns.anchor.is_empty(), "First barrage area stays visibly marked")
	cards.select_card(-1)
	check(cards.cards.size() == count and feedback.spell_patterns.anchor.is_empty(), "Cancelling the first area keeps the card and clears its marker")
	cards.select_card(index)
	cards.place_selected(outside)
	var other := outside+Vector3i(4,0,0)
	second.global_position = map.to_global(map.map_to_local(other))
	victim.shield = 500
	second.shield = 500
	var blasts_before: int = feedback.spell_shells.size()
	check(cards.place_selected(other) != null and cards.selected == index and cards.cards[index].quantity == 1 and feedback.spell_patterns.anchor.is_empty(), "Completing both areas readies the next barrage")
	combat.land_spells()
	check(victim.shield == 280 and second.shield == 280 and feedback.spell_shells.size() == blasts_before+2, "Both barrage areas receive 220 damage and their own shell")
	check(cards.place_selected(outside) == null and not feedback.spell_patterns.anchor.is_empty(), "Next barrage can start at the previous first area")
	check(cards.place_selected(other) != null and cards.selected == -1 and cards.cards.size() == count-1, "Last barrage exits targeting")
	second.global_position = second_original
	var tower: DefenseTower = combat.tower_map.towers.values()[0]
	var old_deployment := tower.deployment
	tower.deployment = preload("res://assets/data/towers/barracks.tres").deployment
	var unit: Node3D = combat.barracks.units[0]
	unit.temporary = false
	unit.tower = tower
	var tower_cell := Vector3i(tower.grid_cell.x,0,tower.grid_cell.y)
	cards._append_spell(preload("res://assets/data/spells/fortify.tres"))
	cards.select_card(cards.cards.size()-1)
	check(cards.place_selected(tower_cell) != null and unit.shield == 30 and unit.shield_seconds == 6, "Hold Fast preserves the barracks shield rule")
	check(combat.barracks.units[1].shield == 0, "Hold Fast does not shield temporary reinforcements")
	unit.temporary = true
	unit.tower = null
	unit.shield = 0
	unit.shield_seconds = 0
	tower.deployment = old_deployment
	tower.apply_disable(victim,3)
	cards._append_spell(preload("res://assets/data/spells/rally.tres"))
	cards.select_card(cards.cards.size()-1)
	check(cards.place_selected(tower_cell) != null and not tower.is_disabled() and tower.disable_immunity == 4, "Battle Stations cleanses and grants four seconds of immunity")
	feedback._process(0.2)
	check(feedback.spell_patterns.active.size() <= feedback.spell_patterns.LIMIT, "Glyph budget stays bounded")
	victim.stun_remaining = 0
	victim._slow_remaining = 0
	victim._slow_multiplier = 1.0
