@tool
class_name WaveDefinition
extends Resource
## A wave contains overlapping spawn groups; runtime progress belongs to EnemyWave.
@export var groups: Array[WaveSpawnGroup] = []
@export_range(0.1, 20.0, 0.1, "or_greater") var move_speed := EnemyConstants.MOVE_SPEED
@export_range(0, 100, 1, "or_greater") var reward := ShopConstants.WAVE_REWARD
## Share of a group sent to each entrance the player added, relative to its
## authored entrance (1 = an even split, 0.35 = new camps send about a third as many).
@export_range(0.0, 1.0, 0.05) var added_start_weight := 1.0
@export_group("Boss Arrival")
## Grid-space straight-line distance from the clearing center to the base.
@export_range(0, 64, 0.5) var boss_min_goal_distance := 6.0
## Steps from the clearing to the base, including the temporary approach.
@export_range(0, 64, 1) var boss_min_route_length := 8

func configuration_error() -> String:
	if groups.is_empty(): return "每波至少需要一個出生群組"
	for group in groups:
		if group == null: return "缺少出生群組"
		var error := group.configuration_error()
		if not error.is_empty(): return error
	if not is_finite(move_speed) or move_speed <= 0: return "Invalid move speed"
	if reward < 0: return "Invalid wave reward"
	if not is_finite(boss_min_goal_distance) or boss_min_goal_distance < 0 or boss_min_goal_distance > 64: return "Invalid boss distance"
	if boss_min_route_length < 0 or boss_min_route_length > 64: return "Invalid boss route length"
	return ""

func total_count() -> int:
	var result := 0
	for group in groups:
		if group != null: result += group.enemy_count
	return result

func last_spawn_tick() -> int:
	var result := 0
	for group in groups:
		if group != null: result = maxi(result, group.end_tick())
	return result
