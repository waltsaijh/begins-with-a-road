@tool
extends "res://scripts/enemies/rendering/miniature_enemy.gd"
## Small rigid gestures; sampled from ability progress, so pause/stun/speed agree.
@export_enum("horn", "cage") var gesture := "horn"

func update_ability_pose(progress: float) -> void:
	var t := clampf(progress, 0.0, 1.0)
	if gesture == "horn":
		var envelope := minf(1.0, minf(t/0.22, (1.0-t)/0.2)) if progress >= 0.0 else 0.0
		$Rig/HornPivot.rotation.x = deg_to_rad(-18.0+24.0*envelope)
		var beat := sin(t*TAU*4.0)*envelope
		$Rig/HornPivot/Horn.scale = Vector3(1.0-0.018*beat, 1.0-0.018*beat, 1.0+0.065*beat)
	else:
		var envelope := minf(1.0, minf(t/0.22, (1.0-t)/0.18)) if progress >= 0.0 else 0.0
		$Rig/DoorPivot.rotation.y = deg_to_rad(108.0)*maxf(0.0, envelope)
