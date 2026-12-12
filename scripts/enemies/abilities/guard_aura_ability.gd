@tool
class_name GuardAuraAbility
extends EnemyAbility
## While this enemy still has shield, it periodically grants nearby allies
## (not itself) temporary extra damage reduction. Strongest active value wins;
## pulses refresh the duration instead of stacking.
@export_range(0.1, 10.0, 0.1, "or_greater") var radius := 3.5
@export_range(0.1, 10.0, 0.1, "or_greater") var interval := 1.0
@export_range(0.0, 0.95, 0.05) var reduction := 0.25
@export_range(0.1, 10.0, 0.1, "or_greater") var duration := 1.0
var clock := 0.0

func start() -> void:
	clock = 0.0

func update(host: Node, delta: float) -> void:
	clock -= delta
	if clock > 0.0: return
	clock = interval
	if enemy.shield <= 0.0: return
	for ally in host.enemies_near(enemy.global_position, radius):
		if ally != enemy: ally.apply_guard(reduction, duration)

func describe(english: bool) -> String:
	return GameText.text("enemy.ability.guard_aura", {"interval":interval, "radius":radius,
		"reduction":roundi(reduction*100.0), "duration":duration}, english)

func configuration_error() -> String:
	for value in [radius, interval, duration]:
		if not is_finite(value) or value <= 0.0: return "護衛光環的半徑與時間必須為正有限數值"
	if not is_finite(reduction) or reduction < 0.0 or reduction > 0.95: return "護衛減傷必須在 0–95%"
	return ""
