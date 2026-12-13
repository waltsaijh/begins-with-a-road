class_name WaveSpawnSchedule
extends RefCounted
const Waypoints = preload("res://scripts/enemies/spawning/route_waypoints.gd")
## Freeze routes/stats at wave start. Shuffle assignments only within each group.
static func origins_for(group: WaveSpawnGroup, additional_starts: PackedInt32Array) -> PackedInt32Array:
	if group.added_start_number > 0:
		var slot := group.added_start_number - 1
		return PackedInt32Array([additional_starts[slot] if slot < additional_starts.size() else group.start_index])
	if group.latest_added_start and not additional_starts.is_empty():
		return PackedInt32Array([additional_starts[-1]])
	var origins := PackedInt32Array([group.start_index])
	if group.fixed_start: return origins
	for index in additional_starts:
		if not index in origins: origins.append(index)
	return origins

static func build(definition: WaveDefinition, controller: Node, first_id: int, shuffle_departures := true, additional_starts: PackedInt32Array = PackedInt32Array(), modifiers: Variant = null, rng: RandomNumberGenerator = null) -> Dictionary:
	if not definition.configuration_error().is_empty(): return {}
	# Allocate entrances by troop + authored origin across the whole wave first.
	# IDs never seed either entrance or route choice; only departures are shuffled.
	var assignments := _assigned_origins(definition,additional_starts)
	var quotas := {}
	var sources := {}
	var used := {}
	var pool_size := 0
	for group_index in definition.groups.size():
		var group := definition.groups[group_index]
		for i in range(0, group.enemy_count, group.troop.cohort_size):
			var origin: int = assignments[group_index][i]
			var key := "%d:%d" % [group.troop.get_instance_id(), origin]
			if not quotas.has(key):
				quotas[key] = 0
				used[key] = 0
				sources[key] = {"profile": group.troop, "origin": origin}
			quotas[key] += 1
	var batches := {}
	# Troops that weigh traffic plan second, against the first pass's routes.
	var followers: Array[Troop] = []
	var boss_approach := {}
	for key: String in quotas:
		var profile: Troop = sources[key].profile
		if profile.has_tag(&"boss"):
			if boss_approach.is_empty(): boss_approach = preload("res://scripts/enemies/spawning/boss_approach.gd").plan(controller,definition.boss_min_goal_distance,definition.boss_min_route_length)
			if boss_approach.is_empty(): return {}
			var trips: Array[Dictionary] = []
			trips.resize(quotas[key])
			trips.fill(boss_approach)
			batches[key] = trips
			pool_size += 1
			continue
		if profile.road_traffic_weight != 0:
			if not profile in followers: followers.append(profile)
			continue
		var batch: Dictionary = controller.prepare_route_batch(profile, quotas[key], sources[key].origin, modifiers)
		if batch.is_empty(): return {}
		batches[key] = batch.routes
		pool_size += int(batch.pool_size)
	if not followers.is_empty():
		controller.tile_parameters.set_road_traffic(_traffic_shares(definition,batches,sources),followers)
		for key: String in quotas:
			if batches.has(key): continue
			var batch: Dictionary = controller.prepare_route_batch(sources[key].profile, quotas[key], sources[key].origin, modifiers)
			if batch.is_empty(): return {}
			batches[key] = batch.routes
			pool_size += int(batch.pool_size)
	var pending: Array[Dictionary] = []
	var offset := 0
	var map: GridMap = controller.map
	var waypoint_cache := {}
	var junctions := {}
	if definition.groups.any(func(group: WaveSpawnGroup): return group.troop.flight_height > 0.0):
		junctions = Waypoints.junctions(controller.route_history.current)
	for group_index in definition.groups.size():
		var group := definition.groups[group_index]
		var profile := group.troop
		var cohorts: Array[Array] = []
		for first in range(0, group.enemy_count, profile.cohort_size):
			var origin: int = assignments[group_index][first]
			var key := "%d:%d" % [profile.get_instance_id(), origin]
			var allocation_index := int(used[key])
			used[key] += 1
			var route: Dictionary = batches[key][allocation_index]
			var points := Waypoints.for_route(route, map, waypoint_cache, profile.flight_height, junctions)
			var members: Array[Dictionary] = []
			for i in range(first, mini(first+profile.cohort_size, group.enemy_count)):
				members.append({"id": first_id+offset+i, "wave_index": offset+i, "route": route.duplicate(), "points": points,
					"profile": profile, "health": profile.max_health, "shield": profile.max_shield, "combat":profile.combat_snapshot(),
					"speed": definition.move_speed*profile.speed_multiplier, "group_index": group_index, "cohort_id":offset+first,
					"allocation_index": allocation_index, "allocation_total": int(quotas[key]), "start_index": origin})
			cohorts.append(members)
		# A short final cohort stays last: member counts/ticks never move across boundaries.
		var tail: Array = []
		if not cohorts.is_empty() and cohorts.back().size() < profile.cohort_size: tail = cohorts.pop_back()
		if shuffle_departures:
			if rng == null: cohorts.shuffle()
			else:
				for j in range(cohorts.size()-1,0,-1):
					var index := rng.randi_range(0,j)
					var swap: Array = cohorts[j]
					cohorts[j] = cohorts[index]
					cohorts[index] = swap
		if not tail.is_empty(): cohorts.append(tail)
		var slot := 0
		for members in cohorts:
			for member: Dictionary in members:
				member["spawn_tick"] = group.spawn_tick(slot)
				member["slot"] = offset+slot
				pending.append(member)
				slot += 1
		offset += group.enemy_count
	pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.spawn_tick < b.spawn_tick if a.spawn_tick != b.spawn_tick else a.slot < b.slot)
	return {"pending": pending, "pool_size": pool_size, "waypoint_paths": waypoint_cache.size()}

## Each tile's share of first-pass individuals whose route crosses it, so the
## weight keeps its meaning whatever the wave's size.
static func _traffic_shares(definition: WaveDefinition, batches: Dictionary, sources: Dictionary) -> Dictionary:
	var counts := {}
	var total := 0.0
	for key: String in batches:
		var profile: Troop = sources[key].profile
		for route: Dictionary in batches[key]:
			for cell: Vector2 in route.cells: counts[Vector2i(cell)] = float(counts.get(Vector2i(cell),0.0))+profile.cohort_size
			total += profile.cohort_size
	if total > 0:
		for cell: Vector2i in counts: counts[cell] /= total
	return counts

## The same deterministic entrance assignment used by combat, without route queries.
static func _assigned_origins(definition: WaveDefinition, additional_starts: PackedInt32Array) -> Array[PackedInt32Array]:
	var source_totals := {}
	var source_used := {}
	for group in definition.groups:
		var profile := group.troop
		var key := [profile,group.start_index,group.fixed_start,group.latest_added_start,group.added_start_number]
		source_totals[key] = int(source_totals.get(key,0))+ceili(float(group.enemy_count)/profile.cohort_size)
		source_used[key] = 0
	var assignments: Array[PackedInt32Array] = []
	for group in definition.groups:
		var profile := group.troop
		var key := [profile,group.start_index,group.fixed_start,group.latest_added_start,group.added_start_number]
		var origins := origins_for(group,additional_starts)
		# The authored entrance weighs 1; entrances the player added weigh added_start_weight.
		var weights := PackedFloat32Array()
		var weight_total := 0.0
		for o in origins.size():
			var w := 1.0 if o == 0 else definition.added_start_weight
			weights.append(w)
			weight_total += w
		var assigned := PackedInt32Array()
		for first in range(0, group.enemy_count, profile.cohort_size):
			var fraction := (int(source_used[key])+0.5)/int(source_totals[key])
			var origin := origins[origins.size()-1]
			var reach := fraction*weight_total
			for o in origins.size():
				reach -= weights[o]
				if reach < 0.0:
					origin = origins[o]
					break
			for i in mini(profile.cohort_size,group.enemy_count-first): assigned.append(origin)
			source_used[key] += 1
		assignments.append(assigned)
	return assignments

static func counts_by_origin(definition: WaveDefinition, additional_starts: PackedInt32Array = PackedInt32Array(), through_tick := -1) -> Dictionary:
	var result := {}
	if definition == null or not definition.configuration_error().is_empty(): return result
	var assignments := _assigned_origins(definition,additional_starts)
	for i in definition.groups.size():
		var profile := definition.groups[i].troop
		var count := assignments[i].size() if through_tick < 0 else definition.groups[i].count_at(through_tick)
		for j in count:
			var origin := assignments[i][j]
			if not result.has(origin): result[origin] = {}
			result[origin][profile] = int(result[origin].get(profile,0))+1
	return result
