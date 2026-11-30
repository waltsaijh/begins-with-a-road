@tool
extends RefCounted
## Read scene-local endpoint transforms without entering the SceneTree.
const Endpoint = preload("res://scripts/map/terrain/terrain_endpoint.gd")
const Mountain = preload("res://scripts/map/terrain/terrain_mountain.gd")

static func empty(error: String) -> Dictionary:
	return {"error": error, "starts": [], "goal": {}, "start_cells": [], "goal_cell": Vector2i.ZERO, "mountains": []}

## Pillars painted from the GridMap palette (TileConstants.MOUNTAIN_SCENES) become
## TerrainMountain children at their centre cell, keeping the cell's rotation, and
## the cell is cleared. Only call on a private terrain instance (it edits the map).
static func extract_mountain_cells(map: GridMap) -> void:
	for cell in map.get_used_cells():
		var item := map.get_cell_item(cell)
		if not TileConstants.MOUNTAIN_SCENES.has(item): continue
		var pillar := (load(TileConstants.MOUNTAIN_SCENES[item]) as PackedScene).instantiate() as Node3D
		pillar.name = "PaintedPillar_%d_%d" % [cell.x, cell.z]
		pillar.transform = Transform3D(map.get_cell_item_basis(cell), map.map_to_local(Vector3i(cell.x, 0, cell.z)))
		map.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
		map.add_child(pillar)

static func read(map: GridMap) -> Dictionary:
	extract_mountain_cells(map)
	var points: Array[Dictionary] = []
	var mountains: Array[Dictionary] = []
	_collect(map, map, Transform3D.IDENTITY, points, mountains)
	var result := empty("")
	var goals := 0
	var occupied := {}
	for point in points:
		var marker: Node3D = map.get_node(point.path)
		var cell := map.local_to_map(point.transform.origin)
		cell.y = 0
		point.cell = Vector2i(cell.x, cell.z)
		point.transform.origin = map.map_to_local(cell)+Vector3.UP*marker.height_offset
		if map.get_cell_item(cell) <= 0:
			result.error = "起終點 %s 必須放在道路地塊上" % point.path
			return result
		if occupied.has(point.cell):
			result.error = "起終點不可重疊：%s" % point.cell
			return result
		occupied[point.cell] = true
		if marker.role == Endpoint.Role.START:
			result.starts.append(point)
		else:
			goals += 1
			result.goal = point
	if result.starts.is_empty() or goals != 1:
		result.error = "地形場景需要至少一個 Start，以及剛好一個 Goal"
		return result
	for point: Dictionary in result.starts: result.start_cells.append(point.cell)
	result.goal_cell = result.goal.cell
	# Mountains stand on empty sky cells, like a pre-built 3×3 tower.
	var taken := {}
	for mountain in mountains:
		var cell := map.local_to_map(mountain.transform.origin)
		mountain.transform.origin = map.map_to_local(Vector3i(cell.x, 0, cell.z))
		mountain.cells = Mountain.footprint(Vector2i(cell.x, cell.z))
		for pos: Vector2i in mountain.cells:
			if map.get_cell_item(Vector3i(pos.x, 0, pos.y)) != GridMap.INVALID_CELL_ITEM or occupied.has(pos):
				result.error = "山 %s 的 3×3 範圍必須是空格，不能蓋住地塊或起終點" % mountain.path
				return result
			if taken.has(pos):
				result.error = "山不可重疊：%s" % pos
				return result
			taken[pos] = true
		result.mountains.append(mountain)
	if not _connected(map, result.start_cells, result.goal_cell):
		result.error = "地形場景中有入口無法沿道路通往終點"
	return result

static func _collect(map: GridMap, parent: Node, relative: Transform3D, result: Array[Dictionary], mountains: Array[Dictionary]) -> void:
	for child in parent.get_children():
		var transform := relative
		if child is Node3D: transform *= child.transform
		if child is Endpoint:
			result.append({"path": map.get_path_to(child), "transform": transform})
		elif child is Mountain:
			mountains.append({"path": map.get_path_to(child), "transform": transform, "cells": []})
		else:
			_collect(map, child, transform, result, mountains)

static func _connected(map: GridMap, starts: Array, goal: Vector2i) -> bool:
	var visited := {goal: true}
	var queue: Array[Vector2i] = [goal]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for direction in TileConstants.DIRECTIONS:
			var next := cell+Vector2i(direction.x, direction.z)
			if not visited.has(next) and map.get_cell_item(Vector3i(next.x, 0, next.y)) > 0:
				visited[next] = true
				queue.append(next)
	for start: Vector2i in starts:
		if not visited.has(start): return false
	return true
