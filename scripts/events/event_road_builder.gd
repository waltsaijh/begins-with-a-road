extends RefCounted
## Scout events reuse construction geometry while preserving their alternate-road rule.
const Search = preload("res://scripts/map/tile/road_construction_search.gd")

static func propose(towers: Node3D, margin := 8, max_nodes := 12000) -> Dictionary:
	var job := start(towers,margin,max_nodes)
	while not step(towers,job): pass
	return job.result

## The same search as propose(), one entrance per step().
static func start(towers: Node3D, margin := 8, max_nodes := 12000) -> Dictionary:
	var context := Search.capture(towers.controller,margin,max_nodes)
	return {"context":context,"origins":[] if context.is_empty() else context.terminals.slice(1),"alternate":{},"result":{},"done":context.is_empty()}

## True once job.result is final. Entrances are tried one per call; the branch
## fallback (grown from the existing routes) runs in the last call.
static func step(towers: Node3D, job: Dictionary) -> bool:
	if job.done: return true
	if not job.origins.is_empty():
		var origin: Vector2i = job.origins.pop_front()
		var route := Search.path(Search.tree(job.context,origin),origin)
		var proposed := Search.proposal(job.context,route)
		if not (proposed.is_empty() or proposed.fresh == 0) and not Search.validate(towers.controller,proposed).is_empty():
			if proposed.fresh >= 4 and proposed.separated >= maxi(2,proposed.fresh/3):
				job.result = proposed
				job.origins = []
				job.done = true
				return true
			if job.alternate.is_empty(): job.alternate = proposed
		if not job.origins.is_empty(): return false
	job.result = job.alternate if not job.alternate.is_empty() else _branch(towers.controller,job.context)
	job.done = true
	return true

## Grow outward from the existing routes. Where two fronts meet, the new
## branch can use the existing approach and exit on either side.
static func _branch(controller: Node, context: Dictionary) -> Dictionary:
	var queue: Array[Vector2i] = []
	queue.assign(context.roads.keys())
	var roots := {}
	var parents := {}
	for cell in queue: roots[cell] = cell
	var guard: RefCounted = ClassDB.instantiate("RoadEditGuard")
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for step: Vector2i in Search.STEPS:
			var next := at+step
			if next != next.clamp(context.low,context.high) or context.protected.has(next): continue
			if absi(next.x) >= 32767 or absi(next.y) >= 32767 or context.map.get_cell_item(Vector3i(next.x,0,next.y)) == 0: continue
			if not roots.has(next):
				roots[next] = roots[at]
				parents[next] = at
				queue.append(next)
				continue
			if roots[next] == roots[at] or (not parents.has(at) and not parents.has(next)): continue
			var path := _to_root(at,parents)
			path.reverse()
			path.append_array(_to_root(next,parents))
			var proposed := Search.proposal(context,path,false)
			var layout := Search.validate(controller,proposed)
			if layout.is_empty(): continue
			var graph: Dictionary = layout.snapshot
			var legal: PackedInt32Array = guard.prepare(graph.cells,graph.ports,PackedVector2Array(context.terminals)).route_cells
			var branch_cell := path[1]
			for i in range(0,legal.size(),2):
				if Vector2i(legal[i],legal[i+1]) == branch_cell: return proposed
	return {}

static func _to_root(cell: Vector2i, parents: Dictionary) -> Array[Vector2i]:
	var route: Array[Vector2i] = [cell]
	while parents.has(cell):
		cell = parents[cell]
		route.append(cell)
	return route

static func commit(towers: Node3D, proposed: Dictionary) -> bool:
	return Search.commit(towers.controller,proposed).ok
