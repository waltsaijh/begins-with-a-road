@tool
class_name TerrainMountain
extends Node3D
## Scene-authored 3×3 mountain obstacle placed on a terrain GridMap. It behaves like
## a pre-built tower: its cells join TowerMap.occupied, so towers cannot overlap it,
## card roads crossing it are clipped, and spawn expansion routes avoid it. It is
## not a DefenseTower (no attack, upgrade, relic adjacency or sabotage target).
## The node sits on the centre cell; the footprint is that cell ±1.
const HALF := 1
@export var snap_to_grid := true:
	set(value):
		snap_to_grid = value
		_queue_snap()
var _snap_queued := false

static func footprint(centre: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z in range(-HALF, HALF+1):
		for x in range(-HALF, HALF+1):
			cells.append(centre+Vector2i(x, z))
	return cells

func _enter_tree() -> void:
	set_notify_local_transform(Engine.is_editor_hint())
	_queue_snap()

func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED: _queue_snap()

func _queue_snap() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree() or _snap_queued: return
	_snap_queued = true
	snap.call_deferred()

## Editor only: keep the centre on a cell centre at the surface; rotation is free.
func snap() -> void:
	_snap_queued = false
	var map := get_parent() as GridMap
	if not snap_to_grid or map == null: return
	var cell := map.local_to_map(position)
	cell.y = 0
	var target := map.map_to_local(cell)
	if not position.is_equal_approx(target): position = target
