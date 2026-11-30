class_name CombatClock
extends RefCounted
## Each battle viewport owns its multiplier. Menus and independent previews use real time.
const KEY := &"combat_speed"

static func set_speed(viewport: Viewport, speed: float) -> void:
	viewport.set_meta(KEY,speed)

static func speed(node: Node) -> float:
	var viewport := node.get_viewport() if node.is_inside_tree() else null
	return float(viewport.get_meta(KEY,1.0)) if viewport != null else 1.0
