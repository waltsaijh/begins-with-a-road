@tool
class_name SummonRatsAbility
extends EnemyAbility
## Owns only cast timing. EnemyWave owns the spawned units and their lifecycle.
@export var summoned_troop: Troop
@export var death_only := false
@export_range(0.1, 30.0, 0.1, "or_greater") var interval := 6.0
@export_range(0.1, 5.0, 0.05) var windup := 0.4
@export_range(1, 10, 1) var count := 5
@export_range(0.05, 1.0, 0.05) var spacing := 0.16
@export_range(0.1, 2.0, 0.05) var recovery := 0.3
@export_range(1, 30, 1) var max_alive := 10
## Rats released when the collector dies; ignores the alive limits.
@export_range(0, 10, 1) var death_burst := 5
var clock := 0.0
var remaining := 0.0
var emitted := 0

func cast_duration() -> float:
	return windup+maxi(0, count-1)*spacing+recovery

func start() -> void:
	clock = interval
	remaining = 0.0
	emitted = 0

func is_casting() -> bool:
	return remaining > 0.0

func movement_hold_remaining() -> float:
	return remaining

func update(host: Node, delta: float) -> void:
	if death_only: return
	clock -= delta
	if remaining > 0.0:
		remaining = maxf(0.0, remaining-delta)
		var elapsed := cast_duration()-remaining
		# At most one rat per update; slow frames do not turn the sequence into a burst.
		if emitted < count and elapsed+0.00001 >= windup+emitted*spacing:
			host.summon_rat(enemy, summoned_troop, max_alive)
			emitted += 1
			# Keep the door open until the next release even after a long frame.
			remaining = maxf(remaining, (count-emitted)*spacing+recovery)
		enemy.skill_progress = 1.0-remaining/cast_duration()
		if remaining <= 0.0: enemy.skill_progress = -1.0
		return
	if clock > 0.0: return
	clock = interval
	if not host.can_summon_rat(enemy, max_alive): return
	emitted = 0
	remaining = cast_duration()
	enemy.skill_progress = 0.0

func stop() -> void:
	remaining = 0.0
	emitted = 0
	if is_instance_valid(enemy): enemy.skill_progress = -1.0

func describe(english: bool) -> String:
	if death_only:
		return GameText.text("enemy.ability.rats_on_death", {"count":death_burst}, english)
	return GameText.text("enemy.ability.summon_rats", {"interval":interval,
		"count":count, "max_alive":max_alive, "death_burst":death_burst}, english)

func configuration_error() -> String:
	if summoned_troop == null or summoned_troop.troop_name != "rats": return "召喚能力必須指定鼠群資源"
	if death_only: return "" if death_burst in range(1, 11) else "死亡召喚數量必須為 1 至 10"
	for value in [interval, windup, spacing, recovery]:
		if not is_finite(value) or value <= 0.0: return "召喚時間必須為正有限數值"
	if count < 1 or count > 10 or max_alive < 1 or max_alive > 30: return "召喚數量或存活上限不合法"
	return ""
