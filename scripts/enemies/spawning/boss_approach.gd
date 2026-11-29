extends RefCounted
## Select a defended complete walk, with hard clearing-to-base distance limits.
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

static func plan(controller: Node, min_goal_distance := 6.0, min_route_length := 8) -> Dictionary:
	var graph: Dictionary = controller.route_history.current
	if graph.is_empty(): return {}
	if not is_finite(min_goal_distance) or min_goal_distance < 0 or min_goal_distance > 64 or min_route_length < 0 or min_route_length > 64: return {}
	var goal: Vector2i = graph.goal
	var ports := {}
	for i in graph.ports.size():
		ports[Vector2i(graph.cells[2*i],graph.cells[2*i+1])] = graph.ports[i]
	if not ports.has(goal): return {}
	var distance := {goal:0}
	var road: Array[Vector2i] = [goal]
	var head := 0
	while head < road.size():
		var cell := road[head]
		head += 1
		for d in 4:
			var next: Vector2i = cell+STEPS[d]
			if distance.has(next): continue
			if int(ports[cell]) & (1<<d) and int(ports.get(next,0)) & (1<<((d+2)%4)):
				distance[next] = int(distance[cell])+1
				road.append(next)
	# BFS order is a DAG of strictly decreasing distance. Among equal-length
	# walks, choose the greatest cumulative exposure, without loops or detours.
	var toward_goal := {goal:goal}
	var exposure := {goal:[0.0,0]}
	for cell in road:
		if cell == goal: continue
		var best_exposure := []
		var next_cell := goal
		for d in 4:
			var next: Vector2i = cell+STEPS[d]
			if int(distance.get(next,-1)) != int(distance[cell])-1: continue
			if not (int(ports[cell]) & (1<<d) and int(ports.get(next,0)) & (1<<((d+2)%4))): continue
			if best_exposure.is_empty() or best_exposure < exposure[next]:
				best_exposure = exposure[next]
				next_cell = next
		var tile = controller.tile_parameters.get_tile(cell)
		exposure[cell] = [float(best_exposure[0])+(tile.threat if tile != null else 0.0),int(best_exposure[1])+(tile.num_towers_around if tile != null else 0)]
		toward_goal[cell] = next_cell
	# Keep the normal three-cell approach whenever it can satisfy both limits.
	# Small maps get a longer connector, never a silently relaxed minimum.
	var chosen := {}
	var max_extension := maxi(3,maxi(min_route_length,ceili(min_goal_distance))+3)
	for extension in range(3,max_extension+1):
		chosen = _choose(controller,road,distance,toward_goal,exposure,goal,extension,min_goal_distance,min_route_length)
		if not chosen.is_empty(): break
	if chosen.is_empty(): return {}
	var join: Vector2i = chosen.join
	var direction: Vector2i = chosen.direction
	var extension: int = chosen.extension
	var cells := PackedVector2Array()
	for n in range(extension,0,-1): cells.append(join+direction*n)
	var cursor := join
	while cursor != goal:
		cells.append(cursor)
		cursor = toward_goal[cursor]
	cells.append(goal)
	var connectors: Array[Vector2i] = []
	for n in range(1,extension-1): connectors.append(join+direction*n)
	return {"length":cells.size()-1,"cells":cells,"center":join+direction*extension,"connector":join+direction,"connectors":connectors,"join":join,"route_threat":exposure[join][0],"route_tower_exposure":exposure[join][1]}

static func _choose(controller: Node, road: Array[Vector2i], distance: Dictionary, toward_goal: Dictionary, exposure: Dictionary, goal: Vector2i, extension: int, min_goal_distance: float, min_route_length: int) -> Dictionary:
	var terminals: Array[Vector2i] = controller.terminal_cells()
	var active_roads: Dictionary = controller.route_history.tile_ages()
	var best := []
	var result := {}
	for cell in road:
		if int(distance[cell])+extension < min_route_length: continue
		for step: Vector2i in STEPS:
			var center := cell+extension*step
			if center.distance_squared_to(goal) < min_goal_distance*min_goal_distance: continue
			var blocked := 0
			var open := 0
			var approach := {}
			var valid := true
			for n in range(1,extension+1):
				var at := cell+step*n
				if at in terminals:
					valid = false
					break
				approach[at] = true
				if controller.blocked_cells.has(at): blocked += 1
				if controller.map.get_cell_item(Vector3i(at.x,0,at.y)) < 0: open += 1
			if not valid: continue
			# Do not walk across a later route cell and then backtrack over it.
			var cursor: Vector2i = toward_goal[cell]
			while cursor != goal:
				if approach.has(cursor):
					valid = false
					break
				cursor = toward_goal[cursor]
			if not valid: continue
			var score := [-blocked,int(not cell in terminals),int(active_roads.has(cell)),exposure[cell][0],exposure[cell][1],open,center.distance_squared_to(goal)]
			if best.is_empty() or best < score:
				best = score
				result = {"join":cell,"direction":step,"extension":extension}
	return result
