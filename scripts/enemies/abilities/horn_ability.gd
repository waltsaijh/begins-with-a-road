@tool
class_name HornAbility
extends EnemyAbility
## A timed pulse at the end of a planted-foot windup, never a persistent aura.
@export_range(0.1, 30.0, 0.1, "or_greater") var interval := 5.0
@export_range(0.1, 5.0, 0.05) var windup := 0.8
@export_range(0.1, 10.0, 0.1) var radius := 2.5
@export_range(0.0, 2.0, 0.05) var speed_bonus := 0.4
@export_range(0.1, 10.0, 0.1) var duration := 2.0
@export var icon: Texture2D = preload("res://assets/sprites/effects/agile.png")
var clock := 0.0
var remaining := 0.0

func start() -> void:
	clock = interval
	remaining = 0.0

func is_casting() -> bool:
	return remaining > 0.0

func movement_hold_remaining() -> float:
	return remaining

func update(host: Node, delta: float) -> void:
	clock -= delta
	if remaining > 0.0:
		remaining = maxf(0.0, remaining-delta)
		enemy.skill_progress = 1.0-remaining/windup
		if remaining > 0.0: return
		for ally in host.enemies_near(enemy.global_position, radius):
			if ally != enemy and is_instance_valid(ally) and ally.can_be_targeted():
				ally.apply_haste(speed_bonus, duration, icon, &"horn")
		host.visual(enemy).horn_pulse(radius)
		enemy.skill_progress = -1.0
		return
	if clock > 0.0: return
	clock = interval
	remaining = windup
	enemy.skill_progress = 0.0

func stop() -> void:
	remaining = 0.0
	if is_instance_valid(enemy): enemy.skill_progress = -1.0

func describe(english: bool) -> String:
	return GameText.text("enemy.ability.horn", {"interval":interval, "windup":windup,
		"radius":radius, "bonus":snappedf(speed_bonus*100, 0.1), "duration":duration}, english)

func configuration_error() -> String:
	for value in [interval, windup, radius, duration]:
		if not is_finite(value) or value <= 0.0: return "號角時間與半徑必須為正有限數值"
	if not is_finite(speed_bonus) or speed_bonus < 0.0: return "號角加速必須非負且有限"
	return ""
