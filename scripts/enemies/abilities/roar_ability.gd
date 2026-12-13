@tool
extends EnemyAbility
## Simulation owns the cue and the pause. The renderer samples the Blender clip.
const DURATION := 1.2
const RELEASE := 16.0 / 30.0
@export var summoned_troop: Troop
@export_range(2.0, 60.0, 0.5) var interval := 6.0
@export_range(1, 10, 1) var radius := 5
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
	if not is_casting():
		if clock > 0.0 or enemy.is_casting() or is_instance_valid(enemy.engaged_by): return
		remaining = DURATION
		clock = interval
		enemy.call_progress = 0.0
		return
	var previous := remaining
	remaining = maxf(0.0, remaining - delta)
	enemy.call_progress = 1.0 - remaining / DURATION if remaining > 0.0 else -1.0
	if previous > DURATION - RELEASE and remaining <= DURATION - RELEASE and enemy.can_be_targeted():
		enemy.roared.emit()
		host.combat.wave.throw_elites(enemy, summoned_troop, radius)

func stop() -> void:
	remaining = 0.0
	if is_instance_valid(enemy): enemy.call_progress = -1.0

func describe(english: bool) -> String:
	return GameText.text("enemy.ability.ravager_call", {"interval":interval, "radius":radius}, english)

func configuration_error() -> String:
	if summoned_troop == null or summoned_troop.troop_name != "elite_soldier": return "大吼必須指定精銳士兵"
	if not is_finite(interval) or interval <= DURATION or radius < 1: return "大吼間隔或範圍無效"
	return ""
