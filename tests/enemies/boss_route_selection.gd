extends RefCounted
const Planner = preload("res://scripts/enemies/spawning/boss_approach.gd")

class History extends RefCounted:
	var current := {}
	func tile_ages() -> Dictionary:
		var result := {}
		for i in current.ports.size(): result[Vector2i(current.cells[2*i],current.cells[2*i+1])] = 0
		return result

class Tiles extends RefCounted:
	var values := {}
	func get_tile(at: Vector2i): return values.get(at)

class Map extends RefCounted:
	var cells := {}
	func get_cell_item(at: Vector3i) -> int: return 0 if cells.has(Vector2i(at.x,at.z)) else -1

class Controller extends Node:
	var route_history := History.new()
	var tile_parameters := Tiles.new()
	var map := Map.new()
	var blocked_cells := {}
	var terminals: Array[Vector2i] = []
	func terminal_cells() -> Array[Vector2i]: return terminals

static func fixture(paths: Array) -> Controller:
	var c := Controller.new()
	var ports := {}
	c.terminals.append(paths[0].back())
	for path: Array in paths:
		c.terminals.append(path.front())
		for at: Vector2i in path:
			ports[at] = int(ports.get(at,0))
			c.map.cells[at] = true
		for i in path.size()-1:
			var direction: int = Planner.STEPS.find(path[i+1]-path[i])
			ports[path[i]] |= 1<<direction
			ports[path[i+1]] |= 1<<((direction+2)%4)
	var cells := PackedInt32Array()
	var masks := PackedByteArray()
	for at: Vector2i in ports:
		cells.append_array(PackedInt32Array([at.x,at.y]))
		masks.append(ports[at])
	c.route_history.current = {"goal":c.terminals[0],"cells":cells,"ports":masks}
	return c

static func run() -> Array[String]:
	var failures: Array[String] = []
	# A locally dense join loses to a road that exposes the boss for many cells.
	var local: Array = [Vector2i(1,5),Vector2i(1,4),Vector2i(1,3),Vector2i(1,2),Vector2i(1,1),Vector2i(0,1),Vector2i.ZERO]
	var defended: Array = []
	for x in range(7,-1,-1): defended.append(Vector2i(x,-1))
	defended.append(Vector2i.ZERO)
	var c := fixture([local,defended])
	c.tile_parameters.values[Vector2i(1,4)] = {"threat":10.0,"num_towers_around":8}
	for x in range(1,7): c.tile_parameters.values[Vector2i(x,-1)] = {"threat":3.0,"num_towers_around":1}
	var route: Dictionary = Planner.plan(c,0.0,0)
	if route.is_empty() or route.join != Vector2i(6,-1) or route.route_threat != 18.0:
		failures.append("Full-road exposure must beat local tower density")
	# The returned metrics describe the walk actually used, not another candidate.
	if not route.is_empty():
		var total := 0.0
		for value in route.cells:
			var tile = c.tile_parameters.get_tile(Vector2i(value))
			if tile != null: total += float(tile.threat)
		if total != route.route_threat: failures.append("Threat score differs from committed route")
	var repeated: Dictionary = Planner.plan(c,0.0,0)
	if route != repeated: failures.append("Boss planning must be deterministic")
	c.tile_parameters.values[Vector2i(1,4)] = {"threat":18.0,"num_towers_around":8}
	for x in range(1,7): c.tile_parameters.values[Vector2i(x,-1)].num_towers_around = 2
	route = Planner.plan(c,0.0,0)
	if route.is_empty() or route.join != Vector2i(6,-1) or route.route_tower_exposure != 12:
		failures.append("Equal threat must compare full-road tower exposure, not local count")
	c.free()
	# Same-length forks choose the defended branch, rather than BFS direction order.
	var upper: Array = [Vector2i(4,0),Vector2i(3,0)]
	var lower: Array = upper.duplicate()
	for x in range(3,-1,-1):
		upper.append(Vector2i(x,-1))
		lower.append(Vector2i(x,1))
	upper.append(Vector2i.ZERO)
	lower.append(Vector2i.ZERO)
	c = fixture([upper,lower])
	for x in range(1,4): c.tile_parameters.values[Vector2i(x,1)] = {"threat":4.0,"num_towers_around":1}
	# A small shared contribution makes the non-terminal fork the best full route.
	c.tile_parameters.values[Vector2i(3,0)] = {"threat":1.0,"num_towers_around":0}
	route = Planner.plan(c,0.0,0)
	if route.is_empty() or route.join != Vector2i(3,0) or not route.cells.has(Vector2(2,1)) or route.cells.has(Vector2(2,-1)):
		failures.append("Equal-length fork must follow higher full-route threat")
	c.free()
	# A small map must extend its approach, without relaxing either distance limit.
	c = fixture([[Vector2i(3,0),Vector2i(2,0),Vector2i(1,0),Vector2i.ZERO]])
	for limits: Array in [[6.0,8],[9.0,12]]:
		route = Planner.plan(c,limits[0],limits[1])
		if route.is_empty():
			failures.append("Small map requires a safe longer approach")
			continue
		if Vector2(route.center).length() < limits[0] or route.length < limits[1]: failures.append("Boss violates a hard base-distance limit")
		if route.connectors.size() <= 1: failures.append("Long approach must expose every connector tile")
		var seen := {}
		for i in route.cells.size():
			var at := Vector2i(route.cells[i])
			if seen.has(at): failures.append("Boss walk repeats a tile")
			seen[at] = true
			if i > 0 and Vector2(at).distance_to(route.cells[i-1]) != 1: failures.append("Boss walk contains a gap")
	if not Planner.plan(c,NAN,8).is_empty(): failures.append("Invalid distance must be rejected")
	c.free()
	return failures
