@tool
extends "res://scripts/enemies/rendering/miniature_enemy.gd"

## Raise the hammer through the melee windup and bring it down at contact.
func update_melee_pose(progress: float) -> void:
	var arm := get_node("Rig/Arm-1") as Node3D
	if progress <= 0.0: return
	var windup := smoothstep(0.08,0.78,progress)
	var strike := smoothstep(0.78,1.0,progress)
	arm.rotation.x = -1.35*windup+1.85*strike
