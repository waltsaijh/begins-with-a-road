extends "res://tests/tutorial/variants.gd"
var battles: Array[Dictionary] = []
var placements: Array[Dictionary] = []

func score_position(card: BuildCard, cell: Vector3i, turns: int) -> float:
	var origin := card.tower_anchor(Vector2i(cell.x,cell.z),turns)
	var coverage: Array[Vector2i] = card.tower.attack_cells_at(origin,card.tower_facing(turns))
	if card.tower.deployment != null:
		coverage.clear()
		var home := card.home_cell(Vector2i(cell.x,cell.z),turns)
		for z in range(-2,3):
			for x in range(-2,3):
				if Vector2(x,z).length() <= 2.1: coverage.append(home+Vector2i(x,z))
	var score := 0.0
	var footprint := card.tower_cells(Vector2i(cell.x,cell.z),turns)
	for at in coverage:
		if at in footprint or cards.towers.occupied.has(at): continue
		if cards.placement.map.get_cell_item(Vector3i(at.x,0,at.y)) > 0:
			var defenses := 0
			for built: DefenseTower in cards.towers.towers.values():
				if at-built.grid_cell in built.attack_offsets(): defenses += 1
			score += 10.0/(1.0+defenses*3.0)
	# Prefer covering the authored road over expanding a remote island.
	for at in card.ground_cells(Vector2i(cell.x,cell.z),turns):
		if cards.placement.map.get_cell_item(Vector3i(at.x,0,at.y)) < 0: score -= 0.2
	return score

func build_defense(card: BuildCard) -> bool:
	await until(func(): return not cards.controller.computing)
	var best := -INF
	var chosen := TileConstants.INVALID_CELL
	var facing := 0
	for turn in 4:
		if not card.allows_rotation(turn): continue
		for z in range(-2,9):
			for x in range(-1,14):
				var at := Vector3i(x,0,z)
				var value := score_position(card,at,turn)
				if value <= best or cards.towers.upgrade_target(at,card) != null: continue
				if not cards.towers.validate_card(card,at,turn).is_empty(): continue
				best = value
				chosen = at
				facing = turn
	if chosen == TileConstants.INVALID_CELL: return false
	cards.select_card(cards.cards.find(card),false)
	cards.turns = facing
	var placed: Node3D = cards.place_selected(chosen)
	placements.append({"tower":card.tower.name_key,"cell":[chosen.x,chosen.z],"turns":facing})
	await frames()
	return placed != null

func cast_support() -> void:
	if not wave.active: return
	for card: BuildCard in cards.cards.duplicate():
		if card.spell == null: continue
		var best := TileConstants.INVALID_CELL
		var hits := 0
		for enemy: Node3D in wave.living_enemies():
			var at: Vector3i = cards.placement.map.local_to_map(cards.placement.map.to_local(enemy.global_position))
			at.y = 0
			var targets := card.spell.targets_in(cards.towers.combat,at)
			if targets.size() > hits:
				hits = targets.size()
				best = at
		if hits > 1 or (hits > 0 and wave.spawned == wave.total):
			cards.select_card(cards.cards.find(card),false)
			cards.place_selected(best)
			return

func fight() -> void:
	await until(func(): return not cards.controller.computing)
	check(wave.start_wave(),"Natural battle starts wave %d" % (session.current_wave+1))
	for frame in 5400:
		if session.finished or not wave.active: break
		if frame%15 == 0 and (session.current_wave > 0 or wave.spawned == wave.total): cast_support()
		await frames(1)
	check(not wave.active or session.finished,"Natural wave finishes within 90 simulation seconds")
	await until(func(): return not session._settling_wave)
	battles.append({"completed_wave":session.current_wave,"hp":session.base_health,"kills":session.total_kills,"leaks":session.total_leaks,"gold":shop.coins})

func reinvest() -> void:
	await open_shop()
	var purchases: Array[BuildCard] = []
	for i in shop.offers.size():
		var card: BuildCard = shop.offers[i]
		if card.tower == null or card.price > shop.coins or shop.sold[i]: continue
		if shop.buy(i): purchases.append(card)
		if purchases.size() == 2: break
	shop.close_shop()
	for card in purchases:
		check(await build_defense(card),"Reinvests earned gold in a legal additional defense")

func verify() -> void:
	LevelProgress.load_progress(Artifacts.path("tutorial_campaign/balance_progress.cfg"))
	viewport = TestViewport.new()
	viewport.size = Vector2i(1280,800)
	add_child(viewport)
	await new_run()
	shop._rng.seed = 53130
	wave.spawn_rng.seed = 53131
	cards.towers.relics._rng.seed = 53132
	session.special_events._rng.seed = 53133
	await action(&"skip")
	await fight()
	check(session.current_wave == 1 and director.supplies_granted,"Natural opening delivers construction supplies")
	await open_shop()
	check(shop.buy(0),"Natural budget buys Sentry")
	shop.deal_filter = func(next: Array[BuildCard]):
		next[0] = director.definition.second_purchase.make_card()
		return next
	check(shop.reroll() and shop.buy(0),"Natural budget funds the same guided refresh and Crossfire")
	shop.deal_filter = Callable()
	shop.close_shop()
	for definition: TowerDefinition in [director.definition.first_purchase.tower,director.definition.second_purchase.tower,load("res://assets/data/towers/mortar.tres"),load("res://assets/data/towers/ballista.tres"),load("res://assets/data/towers/barracks.tres")]:
		var card: BuildCard = director._owned(definition)
		if not check(card != null and await build_defense(card),"Constructs actual defense for "+definition.name_key): finish(); return
	await open_shop()
	check(not shop.begin_base_upgrade(),"New towers await their first wave")
	shop.close_shop()
	for number in range(1,6):
		if session.finished: break
		await fight()
		if number == 1:
			await open_shop()
			check(shop.begin_base_upgrade() and shop.upgrade_base("wizard"),"Five participating kinds unlock wizard after wave two")
		if session.choosing_relic:
			check(session.relic_choice.choose(session.relic_choice.offers[0]),"Natural run selects actual relic")
			await until(func(): return not session.choosing_relic)
		if session.choosing_start:
			var at: Vector2i = session.expansion.choices[0].paths.keys()[0]
			check(session.expansion.commit(Vector3i(at.x,0,at.y)),"Natural run commits actual entrance")
			await until(func(): return not session.choosing_start)
		if session.choosing_event:
			for option in 2:
				if session.special_events.option_error(session.special_events.active,option).is_empty():
					session.special_events.choose(option)
					if session.special_events._target_option >= 0:
						for tower: DefenseTower in cards.towers.towers.values():
							if session.special_events.select_target(tower): break
					break
			await until(func(): return not session.choosing_event)
		if not session.finished: await reinvest()
	check(session.victory,"The real opening budget, earned income and commander spells support victory without injected damage or extra gold")
	var result := {"seeds":[53130,53131,53132,53133],"placements":placements,"waves":battles,"victory":session.victory,"relics":cards.towers.relics.held.keys(),"failures":failures}
	FileAccess.open(Artifacts.path("tutorial_campaign/balance_%d.json" % Time.get_unix_time_from_system()),FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print("NATURAL_BATTLE ",JSON.stringify(result))
	finish()
