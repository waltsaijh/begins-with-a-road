@tool
class_name CommanderSpell
extends Resource

@export var name_key := "spell.shot.name"
@export var icon: Texture2D
@export var accent_color := Color("c68b50")
@export var kind: StringName = &"shot"
@export_range(0, 1000, 1, "or_greater") var damage := 70
@export_range(0.25, 5.0, 0.25) var radius := 1.0

## Attack spells fly out of the castle and deal their damage when they land.
const LAUNCHED: Array[StringName] = [&"shot", &"support", &"volley", &"snipe", &"cannon", &"double"]
## Height of the castle keep above the goal cell, in tiles.
const LAUNCH_HEIGHT := 1.15

func localized_name() -> String:
	return tr(name_key)

func stacks_with(other: CommanderSpell) -> bool:
	return other != null and kind == other.kind and name_key == other.name_key and damage == other.damage and radius == other.radius

func description() -> String:
	if kind not in [&"shot", &"cannon", &"support", &"volley"]:
		return tr("spell.%s.effect" % kind)
	return tr("spell.area_damage").format({"damage": damage, "radius": str(radius).trim_suffix(".0")})

func can_target(_map: GridMap, cell: Vector3i) -> bool:
	return cell.y == 0 and cell != TileConstants.INVALID_CELL and abs(cell.x) < 32767 and abs(cell.z) < 32767

func valid_target(combat: Node, cell: Vector3i) -> bool:
	if not can_target(combat.map, cell): return false
	var at := Vector2i(cell.x, cell.z)
	if kind == &"fortify":
		var tower: DefenseTower = combat.tower_map.occupied.get(at)
		return tower != null and tower.deployment != null
	if kind == &"reinforce": return combat.barracks.road(at)
	if kind == &"rally" and combat.tower_map.occupied.has(at): return true
	return can_target(combat.map, cell)

func resolve(combat: Node, cell: Vector3i) -> void:
	var map: GridMap = combat.map
	var visuals: Node3D = combat.visuals
	var center := map.map_to_local(cell)
	var impact := map.to_global(center + Vector3.UP * 0.12)
	var feedback_impact := impact
	var locked: Node3D
	if kind == &"snipe":
		var targets := targets_in(combat,cell)
		if not targets.is_empty():
			locked = targets[0]
			feedback_impact = aim_position(combat,locked) + Vector3.UP*0.12
	var origin: Variant = launch_origin(combat)
	if kind in LAUNCHED and origin != null:
		var flight: float = visuals.spell_launch(origin, feedback_impact, radius, kind, accent_color, map, locked)
		combat.projectiles.append({"spell":self,"cell":cell,"aim_direction":_aim_direction(map),"start":origin,"end":feedback_impact,"age":0.0,"duration":flight,"hidden":true,"radius":radius,"color":accent_color,"target":locked})
		return
	if kind != &"delayed":
		visuals.spell_feedback(feedback_impact, radius, kind, accent_color, map)
	match kind:
		&"reinforce":
			combat.barracks.summon(Vector2i(cell.x,cell.z))
			return
		&"fortify":
			var tower: DefenseTower = combat.tower_map.occupied[Vector2i(cell.x,cell.z)]
			for unit in combat.barracks.units:
				if unit.temporary or unit.dead or not is_instance_valid(unit.tower): continue
				if combat.barracks.distance(unit.tower.combat_origin(),tower.combat_origin()) <= radius:
					unit.shield = 30
					unit.shield_seconds = 6
			return
		&"rally":
			for tower: DefenseTower in combat.tower_map.towers.values():
				if combat.barracks.distance(tower.combat_origin(),impact) <= radius:
					tower.clear_disable()
					tower.disable_immunity = 4
			return
		&"delayed":
			visuals.spell_charge(impact,radius,map)
			combat.projectiles.append({"spell":self,"cell":cell,"aim_direction":_aim_direction(map),"start":impact+Vector3.UP*3,"end":impact,"age":0.0,"duration":0.8,"arc":0.4,"visual_size":0.14,"color":accent_color,"radius":radius})
			return
	hit_enemies(combat, cell)

## Top of the castle keep, or null when the level has no castle (spells then fall from the sky).
func launch_origin(combat: Node) -> Variant:
	if kind not in LAUNCHED or combat.tower_map == null: return null
	var goal := combat.tower_map.get_node_or_null("../Goal") as Node3D
	if goal == null or not goal.is_inside_tree(): return null
	var map: GridMap = combat.map
	return goal.global_position + map.global_basis.y * map.cell_size.y * LAUNCH_HEIGHT

## A launched spell reaches its target: show the landing and resolve the damage now.
func land(combat: Node, shot: Dictionary) -> void:
	if not shot.has("hidden"):
		hit_enemies(combat, shot.cell, shot.aim_direction)
		return
	var end: Vector3 = shot.end
	var target: Variant = shot.get("target")
	if target != null and not is_instance_valid(target): target = null
	if kind == &"snipe" and target != null:
		end = aim_position(combat,target) + Vector3.UP*0.12
	combat.visuals.spell_landed(end, radius, kind, accent_color, combat.map)
	if kind == &"snipe":
		if target != null and target.can_be_targeted():
			target.take_damage(damage, "commander_snipe")
			return
	hit_enemies(combat, shot.cell, shot.aim_direction)

func aim_position(combat: Node, enemy: Node3D) -> Vector3:
	if enemy.troop != null and enemy.troop.flight_height > 0:
		return combat.wave.visuals.airborne_center(enemy)
	return enemy.global_position

## Map-local viewing ray of the orthographic battlefield camera.
func _aim_direction(map: GridMap) -> Vector3:
	var camera := map.get_viewport().get_camera_3d()
	return map.global_basis.inverse() * -camera.global_basis.z if camera != null else Vector3.DOWN

func targets_in(combat: Node, cell: Vector3i, direction := Vector3.ZERO) -> Array[Node3D]:
	var targets: Array[Node3D] = []
	if kind in [&"reinforce", &"fortify", &"rally"]: return targets
	var map: GridMap = combat.map
	var center := map.map_to_local(cell)
	var nearest: Node3D
	var nearest_distance := INF
	if direction == Vector3.ZERO: direction = _aim_direction(map)
	for enemy in combat.wave.living_enemies():
		var point := map.to_local(aim_position(combat,enemy))
		if enemy.troop != null and enemy.troop.flight_height > 0 and not is_zero_approx(direction.y):
			point -= direction * (point.y / direction.y)
		var offset := (point - center) / map.cell_size
		var distance := Vector2(offset.x, offset.z).length_squared()
		if distance > radius * radius: continue
		if kind == &"snipe":
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = enemy
			continue
		targets.append(enemy)
	if nearest != null: targets.append(nearest)
	return targets

func hit_enemies(combat: Node, cell: Vector3i, direction := Vector3.ZERO) -> void:
	if kind == &"delayed":
		var map: GridMap = combat.map
		combat.visuals.spell_feedback(map.to_global(map.map_to_local(cell) + Vector3.UP * 0.12), radius, kind, accent_color, map)
	for enemy in targets_in(combat, cell, direction):
		if damage > 0: enemy.take_damage(damage, "commander_"+str(kind))
		if not enemy.can_be_targeted(): continue
		match kind:
			&"lightning": enemy.stun(1)
			&"last": enemy.stun(2)
			&"bind": enemy.apply_slow(0.7,3,preload("res://assets/sprites/effects/slowness.png"))
