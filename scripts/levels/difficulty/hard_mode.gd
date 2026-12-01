class_name HardMode
extends RefCounted
## "Challenge" difficulty. Adjusts one spawn's data (health, speed and its own
## ability copies) right before EnemyWave creates the enemy. Shared Troop
## Resources are never modified, so codex text keeps showing standard values.

## Absolute maximum health per troop.
const HEALTH := {
	"soldier": 125.0, "quickfeet": 75.0, "rats": 40.0, "winged": 75.0,
	"scout": 100.0, "elite_soldier": 250.0, "ravager": 1800.0,
}
## Absolute speed multiplier per troop (replaces Troop.speed_multiplier).
const SPEED := {
	"heavy": 0.8, "rats": 1.5, "elite_heavy": 0.6, "rat_collector": 0.4,
}

static func adjust(data: Dictionary) -> Dictionary:
	var profile: Troop = data.get("profile")
	if profile == null: return data
	var id := profile.troop_name
	if HEALTH.has(id): data["health"] = HEALTH[id]
	if SPEED.has(id) and data.has("speed") and profile.speed_multiplier > 0.0:
		data["speed"] = float(data["speed"])/profile.speed_multiplier*SPEED[id]
	if not data.has("combat"): data["combat"] = profile.combat_snapshot()
	var combat: Dictionary = data["combat"]
	var abilities: Array[EnemyAbility] = combat.get("abilities", [] as Array[EnemyAbility])
	for ability in abilities:
		if ability is HealAbility and id == "bloodmage": ability.overheal = 50.0
		elif ability is TrailAbility and id == "scout": ability.speed_bonus = 0.4
		elif ability is SabotageAbility and id == "bomber": ability.windup = 0.5
		elif ability is HornAbility and id == "horn_player":
			ability.speed_bonus = 1.0
			ability.duration = 1.0
	if id == "rook":
		# While its shield holds, the guardian also shields allies around it.
		var aura := GuardAuraAbility.new()
		aura.radius = 3.5
		aura.interval = 1.0
		aura.reduction = 0.25
		aura.duration = 1.0
		abilities.append(aura)
		combat["abilities"] = abilities
	return data
